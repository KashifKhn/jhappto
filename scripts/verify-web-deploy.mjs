#!/usr/bin/env node
/**
 * Waits until the live Vercel deployment matches the committed web/ files.
 * This makes the GitHub release step depend on a successful production deploy
 * without storing a Vercel token in GitHub Actions.
 */
import { createHash } from "node:crypto";
import { readFile, readdir, stat } from "node:fs/promises";
import path from "node:path";

const ROOT = path.resolve("web");
const BASE = (process.env.DEPLOY_URL || "https://jhappto.kashifkhan.dev").replace(/\/$/, "");
const BUILD = process.env.GITHUB_SHA || process.env.VERCEL_GIT_COMMIT_SHA || "local";
const MAX_ATTEMPTS = Number(process.env.VERIFY_ATTEMPTS || 40);
const DELAY_MS = Number(process.env.VERIFY_DELAY_MS || 10000);

const IGNORED_DIRS = new Set([".vercel", ".playwright-cli", "node_modules"]);
// vercel.json is deployment config, not a public asset. 404.html has its own
// status code and is validated separately.
const IGNORED_FILES = new Set([".gitignore", "vercel.json", "404.html"]);

function isIgnoredFile(name) {
  return IGNORED_FILES.has(name) || name.startsWith(".env");
}

async function walk(dir) {
  const entries = await readdir(dir, { withFileTypes: true });
  const files = [];
  for (const entry of entries) {
    const full = path.join(dir, entry.name);
    if (entry.isDirectory()) {
      if (!IGNORED_DIRS.has(entry.name)) files.push(...(await walk(full)));
      continue;
    }
    if (isIgnoredFile(entry.name)) continue;
    files.push(full);
  }
  return files;
}

function livePath(relative) {
  if (relative.endsWith(".html")) {
    const base = relative.slice(0, -5).split(path.sep).join("/");
    return base === "index" ? "/" : "/" + base;
  }
  return "/" + relative.split(path.sep).join("/");
}

function sha256(buffer) {
  return createHash("sha256").update(buffer).digest("hex");
}

async function fetchWithTimeout(url) {
  const response = await fetch(url, {
    cache: "no-store",
    signal: AbortSignal.timeout(20000),
    headers: { "user-agent": "jhappto-deploy-verifier" }
  });
  if (!response.ok) {
    throw new Error(`${response.status} ${response.statusText}`);
  }
  return Buffer.from(await response.arrayBuffer());
}

async function verifyOnce(files) {
  const failures = [];

  for (const file of files) {
    const relative = path.relative(ROOT, file);
    const local = await readFile(file);
    const url = `${BASE}${livePath(relative)}${livePath(relative).includes("?") ? "&" : "?"}deploy=${encodeURIComponent(BUILD)}`;

    try {
      const remote = await fetchWithTimeout(url);
      if (sha256(local) !== sha256(remote)) {
        failures.push(`${relative}: content mismatch`);
      }
    } catch (error) {
      failures.push(`${relative}: ${error.message}`);
    }
  }

  return failures;
}

const allFiles = await walk(ROOT);
if (!allFiles.length) {
  throw new Error("No web files found");
}

console.log(`Verifying ${allFiles.length} files against ${BASE} (build ${BUILD.slice(0, 12)})`);

for (let attempt = 1; attempt <= MAX_ATTEMPTS; attempt += 1) {
  const failures = await verifyOnce(allFiles);
  if (!failures.length) {
    console.log(`Deployment verified on attempt ${attempt}.`);
    process.exit(0);
  }

  console.warn(`Attempt ${attempt}/${MAX_ATTEMPTS}: ${failures.length} file(s) not live yet.`);
  for (const failure of failures.slice(0, 8)) console.warn(`  - ${failure}`);

  if (attempt < MAX_ATTEMPTS) {
    await new Promise((resolve) => setTimeout(resolve, DELAY_MS));
  }
}

console.error("Deployment did not match the committed web files in time.");
process.exit(1);
