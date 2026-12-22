/* jhappto — tiny, dependency-free interactions.
   The page works without JS; this only adds the mom. */
(function () {
  "use strict";

  var reduceMotion = window.matchMedia && window.matchMedia("(prefers-reduced-motion: reduce)").matches;

  function rand(list) {
    return list[Math.floor(Math.random() * list.length)];
  }

  /* ── roasts ──────────────────────────────────────── */

  var ROASTS = {
    uber: [
      "Uber Eats can wait. The stove cannot.",
      "You are not being delivered anywhere useful.",
      "The only thing arriving late is your self-control."
    ],
    doordash: [
      "DoorDash? More like DoorClosed.",
      "Dash to the kitchen. It’s closer.",
      "That delivery fee is a subscription to disappointment."
    ],
    swiggy: [
      "Swiggy will survive without your order.",
      "Swiggy is not a personality.",
      "The app has a cart. You have a pan."
    ],
    zomato: [
      "Zomato has enough customers. Go be a chef.",
      "The restaurant is not your mother. Mom is your mother.",
      "Those reviews are not about your dinner. Cook."
    ],
    talabat: [
      "Talabat is not a food group.",
      "The rider knows your address better than your fridge does.",
      "Talabat can wait. The onion will not chop itself."
    ],
    deliveroo: [
      "Deliveroo is not your personal chef.",
      "The kangaroo is fast. Your regret is faster.",
      "You are one pan away from not needing them."
    ],
    glovo: [
      "Glovo is not a verb. Cooking is.",
      "The courier is not a family member.",
      "Ordering again would be a bold choice. Bold is not always good."
    ],
    wolt: [
      "Wolt is not a food group.",
      "That delivery is a short trip to a long regret.",
      "The app is warm. The stove is warmer."
    ],
    grab: [
      "Grab a pan instead.",
      "The ride is going to your kitchen. Take it.",
      "GrabFood is not a coping mechanism."
    ],
    gojek: [
      "Gojek, go cook.",
      "The green app is not a vegetable.",
      "Your driver is not coming to save you from dinner."
    ],
    rappi: [
      "Rappi is not a food group.",
      "The delivery is fast. The guilt is faster.",
      "You can rappi yourself to the kitchen."
    ],
    careem: [
      "Careem the kitchen instead.",
      "The app is not your mom. I am.",
      "That order is a small fee and a large look from me."
    ],
    grubhub: [
      "Grubhub? Grub’s right there in the fridge.",
      "The hub is not your home. The kitchen is.",
      "Ordering again would be a choice. Make a better one."
    ]
  };

  var GENERIC = [
    function (app) { return app + " can wait. The stove cannot."; },
    function (app) { return "You do not need " + app + ". You need a pan."; },
    function (app) { return "Mom saw you open " + app + "."; },
    function (app) { return "That " + app + " order costs more than groceries."; },
    function (app) { return app + " is not a food group."; },
    function (app) { return "The delivery rider is not your mom. Cook it yourself."; },
    function (app) { return "Put " + app + " down. The fridge is right there."; },
    function (app) { return "Mom is not angry. Mom is calculating."; }
  ];

  function cleanApp(value) {
    var app = (value || "").trim().replace(/\s+/g, " ");
    if (!app) return "that app";
    return app.length > 28 ? app.slice(0, 28) : app;
  }

  function roastFor(value) {
    var app = cleanApp(value);
    var key = app.toLowerCase();
    var foundKey = Object.keys(ROASTS).find(function (candidate) {
      return key.indexOf(candidate) !== -1;
    });
    if (foundKey) return rand(ROASTS[foundKey]);
    return rand(GENERIC)(app);
  }

  /* ── roast generator ─────────────────────────────── */

  var roastForm = document.querySelector("[data-roast-form]");
  var roastInput = document.querySelector("[data-roast-input]");
  var roastLine = document.querySelector("[data-roast-line]");
  var copyButton = document.querySelector("[data-copy-roast]");
  var copyStatus = document.querySelector("[data-copy-status]");

  function showRoast(value) {
    if (!roastLine) return;
    roastLine.textContent = "“" + roastFor(value) + "”";
    if (copyStatus) copyStatus.textContent = "";
  }

  if (roastForm) {
    roastForm.addEventListener("submit", function (event) {
      event.preventDefault();
      showRoast(roastInput ? roastInput.value : "");
    });
  }

  if (copyButton) {
    copyButton.addEventListener("click", function () {
      var text = roastLine ? roastLine.textContent.replace(/^“|”$/g, "") : "";
      copyText(text + " — Mom").then(function (ok) {
        if (copyStatus) copyStatus.textContent = ok ? "Copied." : "Select it manually.";
        if (ok) toast("Roast copied. Mom is proud-ish.");
      });
    });
  }

  function copyText(text) {
    if (navigator.clipboard && navigator.clipboard.writeText) {
      return navigator.clipboard.writeText(text).then(function () { return true; }).catch(function () { return false; });
    }
    try {
      var area = document.createElement("textarea");
      area.value = text;
      area.setAttribute("readonly", "");
      area.style.position = "fixed";
      area.style.opacity = "0";
      document.body.appendChild(area);
      area.select();
      var ok = document.execCommand("copy");
      document.body.removeChild(area);
      return Promise.resolve(ok);
    } catch (error) {
      return Promise.resolve(false);
    }
  }

  /* ── guilt calculator ────────────────────────────── */

  var ordersInput = document.querySelector("[data-orders]");
  var ordersOut = document.querySelector("[data-orders-out]");
  var costInput = document.querySelector("[data-cost]");
  var currencyInput = document.querySelector("[data-currency]");

  function money(value, currency) {
    try {
      return new Intl.NumberFormat(undefined, {
        style: "currency",
        currency: currency,
        maximumFractionDigits: 0
      }).format(value);
    } catch (error) {
      return Math.round(value).toLocaleString() + " " + currency;
    }
  }

  function number(value) {
    return Math.round(value).toLocaleString();
  }

  function updateCalc() {
    if (!ordersInput || !costInput || !currencyInput) return;

    var orders = Math.max(1, Number(ordersInput.value) || 1);
    var cost = Math.max(1, Number(costInput.value) || 1);
    var currency = currencyInput.value;
    var week = orders * cost;
    var year = week * 52;
    var meals = orders * 52;
    var pans = meals * 2;

    setText("[data-r-orders]", String(orders));
    setText("[data-r-week]", money(week, currency));
    setText("[data-r-year]", money(year, currency));
    setText("[data-r-meals]", number(meals));
    setText("[data-r-pans]", number(pans));
    setText("[data-r-total]", money(year, currency));
    setText("[data-r-aside]", "That’s " + number(pans) + " pans. You need one.");
    if (ordersOut) ordersOut.textContent = String(orders);
  }

  function setText(selector, text) {
    var node = document.querySelector(selector);
    if (node) node.textContent = text;
  }

  function setAllText(selector, text) {
    Array.prototype.forEach.call(document.querySelectorAll(selector), function (node) {
      node.textContent = text;
    });
  }

  if (ordersInput) ordersInput.addEventListener("input", updateCalc);
  if (costInput) costInput.addEventListener("input", updateCalc);
  if (currencyInput) currencyInput.addEventListener("change", updateCalc);
  updateCalc();

  /* ── the intervention ────────────────────────────── */

  var overlay = document.getElementById("intervention");
  var warningPanel = document.getElementById("warning-panel");
  var bypassPanel = document.getElementById("bypass-panel");
  var bypassTimer = document.querySelector("[data-bypass-timer]");
  var warningApp = document.querySelector("[data-warning-app]");
  var warningLine = document.querySelector("[data-warning-line]");
  var heroVideo = document.getElementById("hero-warning-video");
  var heroStage = document.querySelector(".hero-stage");
  var heroWarning = document.getElementById("hero-warning");
  var muteButton = document.querySelector("[data-mute-toggle]");
  var soundHint = document.querySelector("[data-sound-hint]");
  var overlayVideo = document.getElementById("overlay-warning-video");
  var overlayMuteButton = document.querySelector("[data-overlay-mute-toggle]");
  var overlaySoundHint = document.querySelector("[data-overlay-sound-hint]");
  var lastFocus = null;
  var bypassInterval = null;
  var heroTimer = null;
  var heroCyclePaused = false;
  var HERO_HOME_MS = 2000;
  var MUTE_KEY = "jhappto_warning_muted";
  var UNLOCK_KEY = "jhappto_sound_unlocked";

  function prefersMuted() {
    try { return localStorage.getItem(MUTE_KEY) === "1"; } catch (error) { return false; }
  }

  function soundUnlocked() {
    try { return localStorage.getItem(UNLOCK_KEY) === "1"; } catch (error) { return false; }
  }

  function updateMuteButton() {
    if (heroVideo) {
      var muted = heroVideo.muted;
      if (muteButton) {
        muteButton.classList.toggle("is-muted", muted);
        muteButton.setAttribute("aria-pressed", muted ? "true" : "false");
        muteButton.setAttribute("aria-label", muted ? "Unmute warning sound" : "Mute warning sound");
        muteButton.title = muted ? "Unmute warning sound" : "Mute warning sound";
      }
      if (soundHint) soundHint.hidden = !muted;
    }
    if (overlayVideo) {
      var overlayMuted = overlayVideo.muted;
      if (overlayMuteButton) {
        overlayMuteButton.classList.toggle("is-muted", overlayMuted);
        overlayMuteButton.setAttribute("aria-pressed", overlayMuted ? "true" : "false");
        overlayMuteButton.setAttribute("aria-label", overlayMuted ? "Unmute warning sound" : "Mute warning sound");
        overlayMuteButton.title = overlayMuted ? "Unmute warning sound" : "Mute warning sound";
      }
      if (overlaySoundHint) overlaySoundHint.hidden = !overlayMuted;
    }
  }

  function setMuted(muted, persist) {
    if (heroVideo) heroVideo.muted = muted;
    if (overlayVideo) overlayVideo.muted = muted;
    if (persist) {
      try {
        localStorage.setItem(MUTE_KEY, muted ? "1" : "0");
        if (!muted) localStorage.setItem(UNLOCK_KEY, "1");
      } catch (error) { /* ignore */ }
    }
    updateMuteButton();
  }

  function playOverlayVideo() {
    if (!overlayVideo) return;
    // Opening the overlay from the button is a user gesture, so sound is
    // allowed unless the visitor muted it earlier.
    overlayVideo.muted = prefersMuted();
    updateMuteButton();
    try { overlayVideo.currentTime = 0; } catch (error) { /* ignore */ }
    var attempt = overlayVideo.play();
    if (!attempt || typeof attempt.catch !== "function") return;
    attempt.catch(function () {
      if (overlayVideo.muted) return;
      overlayVideo.muted = true;
      updateMuteButton();
      var retry = overlayVideo.play();
      if (retry && typeof retry.catch === "function") {
        retry.catch(function () { /* leave the poster visible */ });
      }
    });
  }

  function pauseOverlayVideo() {
    if (!overlayVideo) return;
    overlayVideo.pause();
    try { overlayVideo.currentTime = 0; } catch (error) { /* ignore */ }
  }

  function clearHeroTimer() {
    if (heroTimer) {
      clearTimeout(heroTimer);
      heroTimer = null;
    }
  }

  function scheduleHeroCycle() {
    clearHeroTimer();
    if (heroCyclePaused || !heroVideo || !heroWarning) return;
    heroTimer = setTimeout(function () { startHeroIntercept(false); }, HERO_HOME_MS);
  }

  function startHeroIntercept(userGesture) {
    if (!heroWarning || !heroVideo) return;
    clearHeroTimer();
    if (heroCyclePaused || (overlay && overlay.classList.contains("is-open"))) return;
    if (userGesture) bumpMommed();
    heroWarning.hidden = false;
    if (heroStage) heroStage.classList.add("is-warning");
    heroVideo.loop = false;
    // Browsers only allow sound after a user gesture. A tap unlocks it; the
    // automatic cycle starts muted until the visitor taps once.
    if (userGesture && !prefersMuted()) {
      try { localStorage.setItem(UNLOCK_KEY, "1"); } catch (error) { /* ignore */ }
    }
    var wantsSound = !prefersMuted() && (userGesture || soundUnlocked());
    heroVideo.muted = !wantsSound;
    updateMuteButton();
    try { heroVideo.currentTime = 0; } catch (error) { /* ignore */ }
    var attempt = heroVideo.play();
    if (!attempt || typeof attempt.catch !== "function") return;
    attempt.catch(function () {
      if (heroVideo.muted) {
        finishHeroIntercept();
        return;
      }
      heroVideo.muted = true;
      updateMuteButton();
      var retry = heroVideo.play();
      if (retry && typeof retry.catch === "function") {
        retry.catch(function () { finishHeroIntercept(); });
      }
    });
  }

  function finishHeroIntercept() {
    if (heroWarning) heroWarning.hidden = true;
    if (heroStage) heroStage.classList.remove("is-warning");
    if (!heroVideo) return;
    try { heroVideo.currentTime = 0; } catch (error) { /* ignore */ }
    updateMuteButton();
    scheduleHeroCycle();
  }

  function resumeHeroVideo() {
    if (!heroVideo || !heroWarning || heroWarning.hidden) {
      scheduleHeroCycle();
      return;
    }
    var attempt = heroVideo.play();
    if (attempt && typeof attempt.catch === "function") {
      attempt.catch(function () { scheduleHeroCycle(); });
    }
  }

  function openWarning(trigger) {
    if (!overlay) return;

    var app = cleanApp(trigger && trigger.getAttribute("data-app") ? trigger.getAttribute("data-app") : "Delivery App");
    if (warningApp) warningApp.textContent = app;
    if (warningLine) warningLine.textContent = "“" + roastFor(app) + "”";
    if (warningPanel) warningPanel.hidden = false;
    if (bypassPanel) bypassPanel.hidden = true;
    clearBypassTimer();
    heroCyclePaused = true;
    clearHeroTimer();
    if (heroVideo) heroVideo.pause();

    lastFocus = document.activeElement;
    document.body.classList.add("is-locked");
    overlay.removeAttribute("inert");
    overlay.setAttribute("aria-hidden", "false");
    overlay.classList.add("is-open");
    playOverlayVideo();

    requestAnimationFrame(function () {
      overlay.classList.add("is-impact");
      setTimeout(function () { overlay.classList.remove("is-impact"); }, 800);
    });

    if (!reduceMotion && navigator.vibrate) {
      try { navigator.vibrate([30, 45, 70]); } catch (error) { /* ignore */ }
    }

    var primary = overlay.querySelector("[data-dismiss]");
    if (primary) primary.focus({ preventScroll: true });
    document.addEventListener("keydown", onOverlayKeydown);
    bumpMommed();
  }

  function closeWarning() {
    if (!overlay) return;

    overlay.classList.remove("is-open", "is-impact");
    overlay.setAttribute("aria-hidden", "true");
    overlay.setAttribute("inert", "");
    document.body.classList.remove("is-locked");
    if (warningPanel) warningPanel.hidden = false;
    if (bypassPanel) bypassPanel.hidden = true;
    clearBypassTimer();
    document.removeEventListener("keydown", onOverlayKeydown);
    pauseOverlayVideo();
    heroCyclePaused = false;
    resumeHeroVideo();

    if (lastFocus && typeof lastFocus.focus === "function") {
      lastFocus.focus({ preventScroll: true });
    }
    showMommedStamp();
    toast("You have been mommed. Mom has logged it.");
  }

  function onOverlayKeydown(event) {
    if (!overlay) return;
    if (event.key === "Escape") {
      event.preventDefault();
      closeWarning();
      return;
    }
    if (event.key !== "Tab") return;

    var focusable = Array.prototype.slice.call(
      overlay.querySelectorAll("button:not([hidden]), [href], input, select, [tabindex]:not([tabindex='-1'])")
    ).filter(function (node) {
      return node.getClientRects().length > 0 && !node.disabled;
    });
    if (!focusable.length) return;

    var first = focusable[0];
    var last = focusable[focusable.length - 1];
    if (event.shiftKey && document.activeElement === first) {
      event.preventDefault();
      last.focus();
    } else if (!event.shiftKey && document.activeElement === last) {
      event.preventDefault();
      first.focus();
    }
  }

  Array.prototype.forEach.call(document.querySelectorAll("[data-open-warning]"), function (button) {
    button.addEventListener("click", function () { openWarning(button); });
  });

  Array.prototype.forEach.call(document.querySelectorAll("[data-dismiss]"), function (button) {
    button.addEventListener("click", closeWarning);
  });

  var bypassButton = document.querySelector("[data-bypass]");
  if (bypassButton) {
    bypassButton.addEventListener("click", function () {
      pauseOverlayVideo();
      if (warningPanel) warningPanel.hidden = true;
      if (bypassPanel) bypassPanel.hidden = false;
      startBypassTimer();
      var back = bypassPanel ? bypassPanel.querySelector("[data-dismiss]") : null;
      if (back) back.focus({ preventScroll: true });
    });
  }

  if (muteButton) {
    muteButton.addEventListener("click", function () {
      if (!heroVideo) return;
      setMuted(!heroVideo.muted, true);
    });
  }
  if (soundHint) {
    soundHint.addEventListener("click", function () { setMuted(false, true); });
  }
  if (overlayMuteButton) {
    overlayMuteButton.addEventListener("click", function () {
      if (!overlayVideo) return;
      setMuted(!overlayVideo.muted, true);
    });
  }
  if (overlaySoundHint) {
    overlaySoundHint.addEventListener("click", function () { setMuted(false, true); });
  }
  if (overlayVideo) {
    overlayVideo.addEventListener("click", function () {
      if (overlayVideo.muted) setMuted(false, true);
    });
  }
  var heroIntercept = document.querySelector("[data-hero-intercept]");
  if (heroIntercept) {
    heroIntercept.addEventListener("click", function () { startHeroIntercept(true); });
  }
  if (heroVideo) {
    heroVideo.muted = prefersMuted() || !soundUnlocked();
    heroVideo.addEventListener("click", function () {
      if (heroVideo.muted) setMuted(false, true);
    });
    heroVideo.addEventListener("ended", finishHeroIntercept);
    updateMuteButton();
  }
  scheduleHeroCycle();

  function startBypassTimer() {
    clearBypassTimer();
    var seconds = 15 * 60;
    renderBypass(seconds);
    bypassInterval = setInterval(function () {
      seconds -= 1;
      if (seconds < 0) {
        clearBypassTimer();
        renderBypass(0);
        return;
      }
      renderBypass(seconds);
    }, 1000);
  }

  function renderBypass(total) {
    if (!bypassTimer) return;
    var minutes = Math.floor(total / 60);
    var seconds = total % 60;
    bypassTimer.textContent = String(minutes).padStart(2, "0") + ":" + String(seconds).padStart(2, "0");
  }

  function clearBypassTimer() {
    if (bypassInterval) {
      clearInterval(bypassInterval);
      bypassInterval = null;
    }
    renderBypass(15 * 60);
  }

  /* ── mommed counter + toast ──────────────────────── */

  function mommedCount() {
    try { return parseInt(localStorage.getItem("jhappto_mommed") || "0", 10) || 0; }
    catch (error) { return 0; }
  }

  function bumpMommed() {
    try { localStorage.setItem("jhappto_mommed", String(mommedCount() + 1)); }
    catch (error) { /* storage is optional */ }
    updateMommedStamp();
  }

  function updateMommedStamp() {
    var count = mommedCount();
    var stamp = document.querySelector("[data-mommed]");
    var value = document.querySelector("[data-mommed-count]");
    var unit = document.querySelector("[data-mommed-unit]");
    if (value) value.textContent = String(count);
    if (unit) unit.textContent = count === 1 ? "time" : "times";
    if (stamp && count > 0) stamp.hidden = false;
  }

  function showMommedStamp() {
    updateMommedStamp();
  }

  function toast(message) {
    var node = document.createElement("div");
    node.className = "toast";
    node.textContent = message;
    node.setAttribute("role", "status");
    document.body.appendChild(node);
    requestAnimationFrame(function () { node.classList.add("is-visible"); });
    setTimeout(function () {
      node.classList.remove("is-visible");
      setTimeout(function () { node.remove(); }, 300);
    }, 2600);
  }

  updateMommedStamp();

  /* ── GitHub releases + download links ───────────── */

  var APP_RELEASES_API = "https://api.github.com/repos/KashifKhn/jhappto/releases?per_page=30";
  var APP_TAG_RE = /^v\d+\.\d+\.\d+$/;
  var releasesList = document.querySelector("[data-releases-list]");
  var latestAssets = document.querySelector("[data-latest-assets]");
  var hasDownloadHooks = document.querySelector("[data-latest-apk], [data-latest-release]") || releasesList || latestAssets;

  function safeHttpsUrl(url) {
    return typeof url === "string" && url.indexOf("https://") === 0 ? url : null;
  }

  function formatBytes(bytes) {
    if (!bytes || isNaN(bytes)) return "";
    if (bytes >= 1048576) return (bytes / 1048576).toFixed(1).replace(/\.0$/, "") + " MB";
    if (bytes >= 1024) return Math.round(bytes / 1024) + " KB";
    return bytes + " B";
  }

  function formatReleaseDate(value) {
    var date = new Date(value);
    if (isNaN(date.getTime())) return "";
    try {
      return new Intl.DateTimeFormat("en-GB", { day: "numeric", month: "long", year: "numeric" }).format(date);
    } catch (error) {
      return date.toDateString();
    }
  }

  function findReleaseAsset(release, patterns) {
    var assets = Array.isArray(release.assets) ? release.assets : [];
    for (var i = 0; i < patterns.length; i += 1) {
      for (var j = 0; j < assets.length; j += 1) {
        if (patterns[i].test(assets[j].name || "")) return assets[j];
      }
    }
    return null;
  }

  function universalApk(release) {
    var version = (release.tag_name || "").replace(/^v/, "").replace(/\./g, "\\.");
    return findReleaseAsset(release, [
      new RegExp("^jhappto-" + version + "\\.apk$"),
      /^jhappto-[\d.]+\.apk$/,
      /\.apk$/
    ]);
  }

  function assetDescription(name, version) {
    if (name === "jhappto-" + version + ".apk") return "Universal APK";
    if (/\.apk$/.test(name)) {
      var abi = name.replace(/^jhappto-[\d.]+-/, "").replace(/\.apk$/, "");
      return "Split APK · " + abi;
    }
    if (/\.aab$/.test(name)) return "Google Play App Bundle";
    if (name === "SHA256SUMS.txt") return "SHA-256 checksums";
    return "Release asset";
  }

  function assetRank(name) {
    if (/^jhappto-[\d.]+\.apk$/.test(name)) return 0;
    if (/\.apk$/.test(name)) return 1;
    if (/\.aab$/.test(name)) return 2;
    if (name === "SHA256SUMS.txt") return 3;
    return 9;
  }

  function updateJsonLd(release, version, apk, published) {
    var scripts = document.querySelectorAll('script[type="application/ld+json"]');
    if (!scripts.length) return;
    var day = published ? published.slice(0, 10) : "";

    Array.prototype.forEach.call(scripts, function (script) {
      var data;
      try {
        data = JSON.parse(script.textContent || "");
      } catch (_) {
        return;
      }
      var changed = false;

      function visit(node) {
        if (!node || typeof node !== "object") return;
        if (Array.isArray(node)) {
          node.forEach(visit);
          return;
        }
        var type = node["@type"];
        var types = Array.isArray(type) ? type : (type ? [type] : []);
        if (types.indexOf("SoftwareApplication") !== -1) {
          if (typeof node.softwareVersion === "string") {
            node.softwareVersion = version;
            changed = true;
          }
          if (typeof node.name === "string" && node.name.indexOf("jhappto") === 0) {
            node.name = "jhappto " + version;
            changed = true;
          }
          if (apk && safeHttpsUrl(apk.browser_download_url) && node.downloadUrl) {
            node.downloadUrl = apk.browser_download_url;
            changed = true;
          }
          if (safeHttpsUrl(release.html_url) && node.releaseNotes) {
            node.releaseNotes = release.html_url;
            changed = true;
          }
          if (day && node.datePublished) {
            node.datePublished = day;
            changed = true;
          }
          if (apk && apk.size && node.fileSize) {
            node.fileSize = formatBytes(apk.size);
            changed = true;
          }
          if (typeof node["@id"] === "string") {
            var nextId = node["@id"].replace(/#v\d+\.\d+\.\d+$/, "#v" + version);
            if (nextId !== node["@id"]) {
              node["@id"] = nextId;
              changed = true;
            }
          }
        } else if (types.indexOf("MobileApplication") !== -1) {
          if (typeof node.softwareVersion === "string") {
            node.softwareVersion = version;
            changed = true;
          }
          if (apk && safeHttpsUrl(apk.browser_download_url) && node.downloadUrl) {
            node.downloadUrl = apk.browser_download_url;
            changed = true;
          }
        }
        Object.keys(node).forEach(function (key) {
          visit(node[key]);
        });
      }

      visit(data);
      if (changed) script.textContent = JSON.stringify(data);
    });
  }

  function updateLatestRelease(release) {
    var version = (release.tag_name || "").replace(/^v/, "");
    var apk = universalApk(release);
    var aab = findReleaseAsset(release, [/\.aab$/]);
    var sums = findReleaseAsset(release, [/^SHA256SUMS\.txt$/]);
    var body = typeof release.body === "string" ? release.body : "";
    var published = release.published_at || release.created_at || "";
    var buildMatch = body.match(/\*\*Version code:\*\*\s*`?([0-9]+)`?/);
    var build = buildMatch ? buildMatch[1] : "";
    if (!build) {
      var parts = version.split(".");
      if (parts.length === 3) {
        var major = parseInt(parts[0], 10);
        var minor = parseInt(parts[1], 10);
        var patch = parseInt(parts[2], 10);
        if (!isNaN(major) && !isNaN(minor) && !isNaN(patch)) {
          build = String(major * 1000000 + minor * 1000 + patch);
        }
      }
    }

    setAllText("[data-latest-version]", version);
    setAllText("[data-latest-build]", build);
    if (published) {
      var dateNode = document.querySelector("[data-latest-date]");
      if (dateNode) {
        dateNode.setAttribute("datetime", published.slice(0, 10));
        dateNode.textContent = formatReleaseDate(published);
      }
    }

    if (apk && safeHttpsUrl(apk.browser_download_url)) {
      Array.prototype.forEach.call(document.querySelectorAll("[data-latest-apk]"), function (node) {
        node.href = apk.browser_download_url;
      });
      setAllText("[data-latest-apk-name]", apk.name);
      setAllText("[data-latest-size]", formatBytes(apk.size));
    }
    if (aab && safeHttpsUrl(aab.browser_download_url)) {
      Array.prototype.forEach.call(document.querySelectorAll("[data-latest-aab]"), function (node) {
        node.href = aab.browser_download_url;
      });
    }
    if (sums && safeHttpsUrl(sums.browser_download_url)) {
      Array.prototype.forEach.call(document.querySelectorAll("[data-latest-checksums]"), function (node) {
        node.href = sums.browser_download_url;
      });
    }
    if (safeHttpsUrl(release.html_url)) {
      Array.prototype.forEach.call(document.querySelectorAll("[data-latest-release-link]"), function (node) {
        node.href = release.html_url;
      });
    }

    if (latestAssets) {
      var assets = (Array.isArray(release.assets) ? release.assets : [])
        .filter(function (asset) {
          return asset && asset.name && !/^mapping-/.test(asset.name) && safeHttpsUrl(asset.browser_download_url);
        })
        .sort(function (a, b) {
          return assetRank(a.name) - assetRank(b.name) || a.name.localeCompare(b.name);
        });
      if (assets.length) {
        latestAssets.textContent = "";
        assets.forEach(function (asset) {
          var item = document.createElement("li");
          var link = document.createElement("a");
          link.href = asset.browser_download_url;
          link.rel = "noopener";
          link.textContent = asset.name;
          var meta = document.createElement("span");
          meta.textContent = assetDescription(asset.name, version) + (asset.size ? " · " + formatBytes(asset.size) : "");
          item.appendChild(link);
          item.appendChild(meta);
          latestAssets.appendChild(item);
        });
      }
    }

    updateJsonLd(release, version, apk, published);
  }

  function renderReleaseList(releases, latestVersion) {
    if (!releasesList) return;
    var fragment = document.createDocumentFragment();
    releases.forEach(function (release) {
      var version = (release.tag_name || "").replace(/^v/, "");
      var apk = universalApk(release);
      var aab = findReleaseAsset(release, [/\.aab$/]);
      var sums = findReleaseAsset(release, [/^SHA256SUMS\.txt$/]);

      var item = document.createElement("article");
      item.className = "release-item";

      var head = document.createElement("div");
      head.className = "release-item-head";
      var title = document.createElement("h3");
      title.textContent = "v" + version;
      var badgeText = release.prerelease ? "Pre-release" : (version === latestVersion ? "Latest" : "");
      if (badgeText) {
        var badge = document.createElement("span");
        badge.className = "release-badge";
        badge.textContent = badgeText;
        title.appendChild(badge);
      }
      head.appendChild(title);

      var dateNode = document.createElement("time");
      var published = release.published_at || release.created_at || "";
      dateNode.setAttribute("datetime", published);
      dateNode.textContent = formatReleaseDate(published);
      head.appendChild(dateNode);
      item.appendChild(head);

      var summary = document.createElement("p");
      var assetCount = Array.isArray(release.assets) ? release.assets.length : 0;
      summary.textContent = release.prerelease
        ? "Pre-release build for testing. Signed Android package for Android 7.0+."
        : "Signed Android release built and published from GitHub Actions for Android 7.0+. " + assetCount + " downloadable files.";
      item.appendChild(summary);

      var links = document.createElement("div");
      links.className = "release-links";
      function addLink(label, asset) {
        if (!asset || !safeHttpsUrl(asset.browser_download_url)) return;
        var link = document.createElement("a");
        link.href = asset.browser_download_url;
        link.rel = "noopener";
        link.textContent = label;
        links.appendChild(link);
      }
      addLink("Universal APK", apk);
      addLink("App Bundle", aab);
      addLink("Checksums", sums);
      if (safeHttpsUrl(release.html_url)) {
        var source = document.createElement("a");
        source.href = release.html_url;
        source.rel = "noopener";
        source.textContent = "GitHub release";
        links.appendChild(source);
      }
      item.appendChild(links);
      fragment.appendChild(item);
    });
    releasesList.textContent = "";
    releasesList.appendChild(fragment);
  }

  if (hasDownloadHooks && "fetch" in window) {
    fetch(APP_RELEASES_API, {
      headers: { "Accept": "application/vnd.github+json" },
      cache: "no-store"
    })
      .then(function (response) {
        if (!response.ok) throw new Error("GitHub API " + response.status);
        return response.json();
      })
      .then(function (releases) {
        var appReleases = (Array.isArray(releases) ? releases : []).filter(function (release) {
          return release && !release.draft && APP_TAG_RE.test(release.tag_name || "");
        });
        if (!appReleases.length) return;
        var latest = appReleases.filter(function (release) { return !release.prerelease; })[0] || appReleases[0];
        updateLatestRelease(latest);
        var latestVersion = (latest.tag_name || "").replace(/^v/, "");
        renderReleaseList(appReleases, latestVersion);
      })
      .catch(function () { /* static release links remain as fallback */ });
  }

  /* ── reveal on scroll ────────────────────────────── */

  var reveals = document.querySelectorAll(".reveal");
  if (!reveals.length) return;

  if (reduceMotion || !("IntersectionObserver" in window)) {
    Array.prototype.forEach.call(reveals, function (node) { node.classList.add("is-in"); });
    return;
  }

  var observer = new IntersectionObserver(function (entries) {
    entries.forEach(function (entry) {
      if (!entry.isIntersecting) return;
      entry.target.classList.add("is-in");
      observer.unobserve(entry.target);
    });
  }, { rootMargin: "0px 0px -8% 0px" });

  Array.prototype.forEach.call(reveals, function (node) { observer.observe(node); });

  requestAnimationFrame(function () {
    Array.prototype.forEach.call(reveals, function (node) {
      if (node.getBoundingClientRect().top < window.innerHeight) {
        node.classList.add("is-in");
      }
    });
  });

  /* Shareable demo: /#demo drops you straight into the intervention. */
  if (window.location.hash === "#demo") {
    setTimeout(function () { openWarning(null); }, 350);
  }
})();
