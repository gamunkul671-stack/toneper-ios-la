/**
 * Tonkeeper web navigation — mirrors iOS MainCoordinator + WalletCoordinator.
 */

const TAB_CONFIG = [
  { id: "wallet", label: "Wallet", lottie: "/generated/lottie/wallet_tab_bar_item_lottie.json" },
  { id: "trade", label: "Trade", lottie: "/generated/lottie/trade_tab_bar_item_lottie.json" },
  { id: "browser", label: "Browser", lottie: "/generated/lottie/browser_tab_bar_item_lottie.json" },
  { id: "collectibles", label: "Collectibles", lottie: "/generated/lottie/collectibles_tab_bar_item_lottie.json" },
];

const TAB_MASK_ICON = {
  wallet: "/generated/icons/wallet.secondary.png",
  trade: "/generated/icons/trade.secondary.png",
  browser: "/generated/icons/browser.secondary.png",
  collectibles: "/generated/icons/collectibles.secondary.png",
};

const GRAM_ICON = "/user-assets/crypto/GRAM.svg";

const ACTION_ROUTES = {
  scan: { view: "scan" },
  "wallet-picker": { view: "wallet-picker", overlay: true },
  "history-top": { view: "history" },
  settings: { view: "settings" },
  battery: { view: "battery" },
  send: { view: "modal-withdraw", overlay: true },
  receive: { view: "modal-add-funds", overlay: true },
  "add-funds-receive": { view: "receive-address" },
  "add-funds-apple": { view: "buy-apple" },
  "add-funds-gram": { view: "buy-gram" },
  "add-funds-usdt": { view: "buy-usdt" },
  "withdraw-send": { view: "send-form" },
  "withdraw-sell": { view: "sell-card" },
  "withdraw-stable": { view: "withdraw-stable" },
  swap: { view: "swap" },
  stake: { view: "stake" },
  manage: { view: "manage" },
  "crypto-tab": { view: "trade", tab: "trade" },
  "token-ton": { view: "token-ton" },
  "token-usdt": { view: "token-usdt" },
  "token-usde": { view: "token-usde" },
  "collectibles-settings": { view: "collectibles-settings" },
  "customize-wallet": { view: "modal-customize", overlay: true },
  "settings-currency": { view: "settings-currency" },
  "settings-larp": { view: "settings-larp" },
  "settings-backup": { view: "settings-backup" },
  "settings-notifications": { view: "settings-notifications" },
  "settings-security": { view: "settings-security" },
  "settings-connected-apps": { view: "settings-connected-apps" },
  "settings-language": { view: "settings-language" },
  "settings-support": { view: "settings-support" },
  "settings-legal": { view: "settings-legal" },
  "settings-w5": { view: "settings-w5" },
  "open-faq": { url: "https://tonkeeper.com/faq" },
  "open-news": { url: "https://t.me/tonkeeper" },
  "open-contact": { url: "https://tonkeeper.com/contact-us" },
  back: { back: true },
  close: { back: true },
};

const SETTINGS_MENU_ACTIONS = {
  "theme-menu": { type: "menu", key: "themes", stateKey: "theme" },
  "search-menu": { type: "menu", key: "searchEngines", stateKey: "searchEngine" },
  "rate-app": { type: "toast", message: "Thanks for rating Tonkeeper!" },
  "delete-account": { type: "toast", message: "Delete Account requires passcode on device." },
  "sign-out": { type: "toast", message: "Sign out requires passcode on device." },
};

const lottieInstances = new Map();
let activeTab = "wallet";
let stack = [];
let receiveNetwork = "TON";

function $(id) {
  return document.getElementById(id);
}

function ui(path) {
  return `/generated/icons/ui/${path}`;
}

function refreshTabIcons() {
  document.querySelectorAll(".tab-item").forEach((el) => {
    el.classList.toggle("active", el.dataset.tab === activeTab);
  });
}

function showView(viewId, { pushStack = false, switchTab = null } = {}) {
  if (switchTab) {
    activeTab = switchTab;
    refreshTabIcons();
  }

  const target = $(`view-${viewId}`);
  if (!target) return;

  const isOverlay = target.classList.contains("view-overlay");

  if (!isOverlay) {
    document.querySelectorAll(".view-overlay").forEach((v) => v.classList.remove("view-active"));
    const current = document.querySelector(".view.view-active:not(.view-overlay)");
    if (pushStack && current && current.id !== target.id) {
      stack.push(current.id.replace("view-", ""));
    }
    document.querySelectorAll(".view:not(.view-overlay)").forEach((v) => v.classList.remove("view-active"));
    document.querySelectorAll(".view-overlay").forEach((v) => v.classList.remove("view-active"));
    target.classList.add("view-active");
  } else {
    document.querySelectorAll(".view-overlay").forEach((v) => v.classList.remove("view-active"));
    target.classList.add("view-active");
  }
  target.classList.remove("view-enter");
  void target.offsetWidth;
  target.classList.add("view-enter");
  window.setTimeout(() => target.classList.remove("view-enter"), 260);

  const tabBar = $("tabBar");
  if (tabBar) {
    const hideTabBar = target.dataset.stack === "true" && !isOverlay;
    tabBar.style.display = hideTabBar ? "none" : "";
  }

  if (viewId === "receive-address") {
    renderQrCode();
  }

  if (viewId === "token-ton") {
    window.TK_refreshChart?.(window.TK_chartPeriod || "D");
    window.TK_refreshMarketData?.();
  }

  if (viewId === "modal-customize") {
    window.TK_mountCustomizeWallet?.();
  }

  if (viewId === "settings-larp") {
    window.TK_renderLarp?.();
  }

  if (switchTab) playTabLottie(switchTab);
}

function goBack() {
  hidePopupMenu();
  const overlay = document.querySelector(".view-overlay.view-active");
  if (overlay) {
    overlay.classList.remove("view-active");
    return;
  }
  const prev = stack.pop();
  if (prev) {
    showView(prev);
    return;
  }
  showView(activeTab, { switchTab: activeTab });
}

window.TK_goBack = goBack;

function navigate(action) {
  const route = ACTION_ROUTES[action];
  if (route) {
    if (route.back || action === "close") {
      goBack();
      return;
    }
    if (route.url) {
      window.open(route.url, "_blank", "noopener");
      return;
    }
    if (route.tab) {
      stack = [];
      showView(route.view, { switchTab: route.tab });
      return;
    }
    showView(route.view, { pushStack: !route.overlay });
    return;
  }

  const menuAction = SETTINGS_MENU_ACTIONS[action];
  if (menuAction) {
    handleSettingsMenuAction(action, menuAction);
  }
}

function handleSettingsMenuAction(action, config) {
  if (config.type === "toast") {
    showToast(config.message);
    return;
  }
  if (config.type === "menu") {
    showPopupMenu(action, config);
  }
}

function showPopupMenu(anchorAction, config) {
  hidePopupMenu();
  const items = window.TK_SCREENS[config.key];
  const menu = document.createElement("div");
  menu.className = "popup-menu";
  menu.id = "popupMenu";
  menu.innerHTML = items
    .map((item) => {
      const selected = window.TK_STATE[config.stateKey] === item;
      return `<button type="button" class="popup-item${selected ? " selected" : ""}" data-popup-value="${item}">${item}${selected ? '<img src="' + ui("donemark.blue.png") + '" alt="" width="20" height="20" />' : ""}</button>`;
    })
    .join("");

  document.body.appendChild(menu);

  const row = document.querySelector(`[data-settings-action="${anchorAction}"]`);
  if (row) {
    const rect = row.getBoundingClientRect();
    menu.style.top = `${rect.bottom + 4}px`;
    menu.style.right = `${window.innerWidth - rect.right}px`;
  }

  menu.querySelectorAll("[data-popup-value]").forEach((btn) => {
    btn.addEventListener("click", () => {
      window.TK_STATE[config.stateKey] = btn.dataset.popupValue;
      hidePopupMenu();
      window.TK_refreshSettings?.();
    });
  });

  setTimeout(() => {
    document.addEventListener("click", hidePopupMenuOnOutside, { once: true });
  }, 0);
}

function hidePopupMenuOnOutside(e) {
  const menu = $("popupMenu");
  if (menu && !menu.contains(e.target)) hidePopupMenu();
}

function hidePopupMenu() {
  $("popupMenu")?.remove();
}

function showToast(message) {
  let toast = $("toast");
  if (!toast) {
    toast = document.createElement("div");
    toast.id = "toast";
    toast.className = "toast";
    document.body.appendChild(toast);
  }
  toast.textContent = message;
  toast.classList.add("show");
  clearTimeout(showToast._timer);
  showToast._timer = setTimeout(() => toast.classList.remove("show"), 2200);
}

function renderQrCode() {
  const el = $("qrCode");
  if (!el || typeof QRCode === "undefined") return;
  el.innerHTML = "";
  new QRCode(el, {
    text: window.TK_STATE.address,
    width: 220,
    height: 220,
    colorDark: "#000000",
    colorLight: "#ffffff",
    correctLevel: QRCode.CorrectLevel.M,
  });
}

function copyAddress() {
  navigator.clipboard?.writeText(window.TK_STATE.address).then(() => {
    showToast("Address copied");
  });
}

function shareAddress() {
  if (navigator.share) {
    navigator.share({ title: "Tonkeeper", text: window.TK_STATE.address }).catch(() => {});
  } else {
    copyAddress();
  }
}

function playTabLottie(tabId) {
  lottieInstances.forEach(({ animation, button }, id) => {
    button.classList.remove("playing");
    animation.goToAndStop(0, true);
    if (id !== tabId) return;
    button.classList.add("playing");
    const complete = () => {
      button.classList.remove("playing");
      animation.goToAndStop(0, true);
      animation.removeEventListener("complete", complete);
      refreshTabIcons();
    };
    animation.addEventListener("complete", complete);
    animation.goToAndPlay(0, true);
  });
}

function mountTabBar() {
  const bar = $("tabBar");
  if (!bar) return;

  TAB_CONFIG.forEach((tab, index) => {
    const btn = document.createElement("button");
    btn.type = "button";
    btn.className = "tab-item" + (index === 0 ? " active" : "");
    btn.dataset.tab = tab.id;

    const holder = document.createElement("div");
    holder.className = "lottie";
    const mask = TAB_MASK_ICON[tab.id];
    holder.innerHTML = `<span class="tab-static" style="-webkit-mask-image:url('${mask}');mask-image:url('${mask}')"></span><span class="tab-lottie" aria-hidden="true"></span>`;

    const label = document.createElement("span");
    label.textContent = tab.label;

    btn.appendChild(holder);
    btn.appendChild(label);
    btn.addEventListener("click", () => {
      stack = [];
      hidePopupMenu();
      showView(tab.id, { switchTab: tab.id });
    });
    bar.appendChild(btn);

    if (typeof lottie !== "undefined") {
      fetch(tab.lottie, { method: "HEAD" })
        .then((res) => {
          if (!res.ok) throw new Error("missing");
          const animation = lottie.loadAnimation({
            container: holder.querySelector(".tab-lottie"),
            renderer: "svg",
            loop: false,
            autoplay: false,
            path: tab.lottie,
          });
          lottieInstances.set(tab.id, { animation, button: btn });
        })
        .catch(() => {});
    }
  });
}

function bindSegmentedControls() {
  document.querySelectorAll("[data-history-tab]").forEach((btn) => {
    btn.addEventListener("click", () => {
      btn.parentElement.querySelectorAll(".segmented-item").forEach((el) => el.classList.remove("active"));
      btn.classList.add("active");
    });
  });

  document.querySelectorAll("[data-browser-tab]").forEach((btn) => {
    btn.addEventListener("click", () => {
      const tab = btn.dataset.browserTab;
      btn.parentElement.querySelectorAll(".segmented-item").forEach((el) => el.classList.remove("active"));
      btn.classList.add("active");
      $("browser-explore")?.classList.toggle("hidden", tab !== "explore");
      $("browser-connected")?.classList.toggle("hidden", tab !== "connected");
    });
  });

  document.querySelectorAll("[data-receive-network]").forEach((btn) => {
    btn.addEventListener("click", () => {
      receiveNetwork = btn.dataset.receiveNetwork;
      btn.parentElement.querySelectorAll(".segmented-item").forEach((el) => el.classList.remove("active"));
      btn.classList.add("active");
      const hint = $("receive-hint");
      if (hint) {
        hint.textContent =
          receiveNetwork === "TON"
            ? "Send only Gram (prev. Toncoin) and tokens in TON network to this address, or you might lose your funds."
            : "Send only USDT TRC20 to this address, or you might lose your funds.";
      }
    });
  });
}

function bindSettingsRows() {
  document.body.addEventListener("click", (event) => {
    const row = event.target.closest("[data-settings-action]");
    if (!row || event.target.closest(".tk-switch")) return;
    navigate(row.dataset.settingsAction);
  });
}

function bindCurrencyRows() {
  document.body.addEventListener("click", (event) => {
    const row = event.target.closest("[data-currency]");
    if (!row) return;
    window.TK_STATE.currency = row.dataset.currency;
    window.TK_refreshCurrency?.();
    window.TK_refreshSettings?.();
    setTimeout(goBack, 200);
  });
}

function bindCustomizeWallet() {
  /* handled by wallet-customize.js */
}

function bindActions() {
  document.body.addEventListener("click", (event) => {
    const el = event.target.closest("[data-action]");
    if (!el) return;
    event.preventDefault();
    navigate(el.dataset.action);
  });

  $("copyAddressBtn")?.addEventListener("click", copyAddress);
  $("shareAddressBtn")?.addEventListener("click", shareAddress);
  $("pasteAddressBtn")?.addEventListener("click", () => {
    navigator.clipboard?.readText().then((text) => {
      const input = $("sendAddressInput");
      if (input) input.value = text;
    });
  });
  $("maxAmountBtn")?.addEventListener("click", () => {
    const input = $("sendAmountInput");
    const max = $("maxAmountBtn")?.dataset.maxAmount || window.TK_STATE?.gramAmount;
    if (input && max) input.value = String(max);
  });
}

document.addEventListener("DOMContentLoaded", () => {
  document.querySelectorAll('img[src="/generated/crypto/GRAM.png"]').forEach((img) => {
    img.src = GRAM_ICON;
  });
  bindActions();
  bindSegmentedControls();
  bindSettingsRows();
  bindCurrencyRows();
  bindCustomizeWallet();
  mountTabBar();
  refreshTabIcons();
});
