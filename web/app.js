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
  var lastFocus = null;
  var bypassInterval = null;

  function openWarning(trigger) {
    if (!overlay) return;

    var app = cleanApp(trigger && trigger.getAttribute("data-app") ? trigger.getAttribute("data-app") : "Delivery App");
    if (warningApp) warningApp.textContent = app;
    if (warningLine) warningLine.textContent = "“" + roastFor(app) + "”";
    if (warningPanel) warningPanel.hidden = false;
    if (bypassPanel) bypassPanel.hidden = true;
    clearBypassTimer();

    lastFocus = document.activeElement;
    document.body.classList.add("is-locked");
    overlay.removeAttribute("inert");
    overlay.setAttribute("aria-hidden", "false");
    overlay.classList.add("is-open");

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
      if (warningPanel) warningPanel.hidden = true;
      if (bypassPanel) bypassPanel.hidden = false;
      startBypassTimer();
      var back = bypassPanel ? bypassPanel.querySelector("[data-dismiss]") : null;
      if (back) back.focus({ preventScroll: true });
    });
  }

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
