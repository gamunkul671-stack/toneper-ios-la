/** Settings + demo wallet state from iOS localizable strings */

window.TK_STATE = {
  walletName: "Wallet",
  walletEmoji: "🤧",
  walletIconType: "emoji",
  walletIconSrc: "",
  walletTintColor: "SteelGray",
  walletVersion: "W5",
  address: "UQCRj3NEgSM_vvye0wJ1JSKKwuw9cfFHq63qq5G1sTSYDSpU",
  balanceFiat: "—",
  balanceGram: "—",
  liveGramAmount: 0,
  larpGramAmount: 0,
  larpBalanceLabel: "0 GRAM",
  gramAmount: 0,
  gramPrice: 0,
  usdtPrice: 0,
  currency: "USD",
  theme: "Deep Blue",
  searchEngine: "DuckDuckGo",
  language: "English",
  appVersion: "Version 26.07.1(508)",
};

window.TK_SCREENS = {
  settings: {
    sections: [
      {
        rows: [
          {
            titleKey: "wallet",
            caption: "Edit name and color",
            accessory: "chevron",
            icon: "wallet-emoji",
            action: "customize-wallet",
          },
        ],
      },
      {
        rows: [
          { title: "Backup", accessory: "icon", iconName: "key", dot: true, action: "settings-backup" },
          { title: "Notifications", accessory: "icon", iconName: "notification", action: "settings-notifications" },
          { title: "Currency", accessoryKey: "currency", accessoryType: "text", action: "settings-currency" },
          { title: "Wallet v4R2", accessory: "icon", iconName: "wallet", action: "settings-w5" },
          { title: "Battery", tag: "BETA", accessory: "icon", iconName: "battery", action: "battery" },
          { title: "Connected Apps", accessory: "icon", iconName: "apps", action: "settings-connected-apps" },
        ],
      },
      {
        rows: [
          {
            title: "LARP",
            tag: "LOCAL",
            caption: "Issue local demo GRAM",
            accessoryKey: "larpBalanceLabel",
            accessoryType: "text",
            action: "settings-larp",
          },
        ],
      },
      {
        rows: [
          {
            title: "USDT",
            tag: "TRC20",
            caption: "Use USDT TRC20 without TRX. Fees are covered by Tonkeeper Battery.",
            accessory: "switch",
            switchOn: true,
          },
        ],
      },
      {
        rows: [
          { title: "Security", accessory: "icon", iconName: "lock", action: "settings-security" },
          { title: "Theme", accessoryKey: "theme", accessoryType: "text", action: "theme-menu" },
          { title: "Search", accessoryKey: "searchEngine", accessoryType: "text", action: "search-menu" },
          { title: "Language", accessoryKey: "language", accessoryType: "text", action: "settings-language" },
        ],
      },
      {
        rows: [
          { title: "FAQ", accessory: "icon", iconName: "question", muted: true, action: "open-faq" },
          { title: "Support", accessory: "icon", iconName: "telegram", action: "settings-support" },
          { title: "Tonkeeper news", accessory: "icon", iconName: "telegram", muted: true, action: "open-news" },
          { title: "Contact us", accessory: "icon", iconName: "message", muted: true, action: "open-contact" },
          { title: "Rate Tonkeeper", accessory: "icon", iconName: "star", muted: true, action: "rate-app" },
          { title: "Delete Account", accessory: "icon", iconName: "trash", muted: true, action: "delete-account" },
          { title: "Legal", accessory: "icon", iconName: "doc", muted: true, action: "settings-legal" },
        ],
      },
      {
        rows: [
          { titleKey: "signOut", accessory: "icon", iconName: "door", action: "sign-out" },
        ],
      },
    ],
  },

  currencies: [
    ["JPY", "Japanese Yen"],
    ["USD", "United States Dollar"],
    ["EUR", "Euro"],
    ["RUB", "Russian Ruble"],
    ["AED", "United Arab Emirates Dirham"],
    ["KZT", "Kazakhstani Tenge"],
    ["UAH", "Ukrainian hryvnian"],
    ["GBP", "Great Britain Pound"],
    ["CHF", "Swiss Franc"],
    ["CNY", "China Yuan"],
    ["KRW", "South Korean Won"],
    ["IDR", "Indonesian Rupiah"],
    ["INR", "Indian Rupee"],
    ["UZS", "Uzbekistani sum"],
  ],

  themes: ["Deep Blue", "Dark", "Light", "System"],
  searchEngines: ["DuckDuckGo", "Google"],
};

function settingsIcon(name, muted) {
  const variant = muted ? "muted" : "blue";
  return `/generated/icons/settings/${name}.${variant}.png`;
}

function renderListSections(sections) {
  return sections
    .map((section) => `<div class="tk-section">${section.rows.map((row) => renderListRow(row)).join("")}</div>`)
    .join("");
}

function renderListRow(row) {
  const state = window.TK_STATE;
  let title = row.title;
  if (row.titleKey === "wallet") {
    title = `${state.walletEmoji} ${state.walletName}`;
  } else if (row.titleKey === "signOut") {
    title = `Sign Out ${state.walletEmoji} ${state.walletName}`;
  }

  let acc = "";
  if (row.accessoryType === "text") {
    const val = row.accessoryKey ? state[row.accessoryKey] : row.accessory;
    acc = `<span class="tk-accessory text">${val}</span>`;
  } else if (row.accessory === "chevron") {
    acc = `<span class="tk-accessory chevron" aria-hidden="true"></span>`;
  } else if (row.accessory === "switch") {
    acc = `<label class="tk-switch" onclick="event.stopPropagation()"><input type="checkbox"${row.switchOn ? " checked" : ""} /><span></span></label>`;
  } else if (row.accessory === "icon") {
    acc = `<img class="tk-accessory-icon" src="${settingsIcon(row.iconName, row.muted)}" alt="" width="28" height="28" />`;
  }

  const tag = row.tag ? `<span class="tk-tag">${row.tag}</span>` : "";
  const dot = row.dot ? `<span class="tk-dot" aria-label="Action required"></span>` : "";
  const caption = row.caption ? `<div class="tk-caption">${row.caption}</div>` : "";

  let icon = "";
  if (row.icon === "wallet-emoji") {
    icon = `<div class="tk-row-icon wallet-emoji apple-emoji">${state.walletEmoji}</div>`;
    if (state.walletVersion) {
      title += `<span class="tk-badge-w5">${state.walletVersion}</span>`;
    }
  }

  const action = row.action ? ` data-settings-action="${row.action}"` : "";
  const rowClass = icon ? "tk-row" : "tk-row tk-row-no-icon";

  return `
    <button class="${rowClass}" type="button"${action}>
      ${icon}
      <div class="tk-row-body">
        <div class="tk-title">${title}${tag}${dot}</div>
        ${caption}
      </div>
      ${acc}
    </button>`;
}

function mountSettingsScreen() {
  const root = document.getElementById("settings-sections");
  if (!root || !window.TK_SCREENS) return;
  root.innerHTML = renderListSections(window.TK_SCREENS.settings.sections);
  const footer = document.getElementById("settings-footer");
  if (footer) {
    footer.innerHTML = `
      <img class="tk-footer-logo" src="/generated/icons/logo-128.png" alt="Tonkeeper" width="48" height="48" />
      <div class="tk-footer-app">Tonkeeper</div>
      <div class="tk-footer-version">${window.TK_STATE.appVersion}</div>`;
  }
}

function mountCurrencyScreen() {
  const root = document.getElementById("currency-list");
  if (!root) return;
  root.innerHTML = window.TK_SCREENS.currencies
    .map(
      ([code, name]) => `
      <button class="currency-row" type="button" data-currency="${code}">
        <span class="currency-code">${code}</span>
        <span class="currency-name">${name}</span>
        <img class="currency-check" src="/generated/icons/ui/donemark.blue.png" alt="" width="28" height="28" hidden />
      </button>`
    )
    .join("");
  updateCurrencySelection();
}

function updateCurrencySelection() {
  document.querySelectorAll(".currency-row").forEach((row) => {
    const selected = row.dataset.currency === window.TK_STATE.currency;
    row.classList.toggle("selected", selected);
    const check = row.querySelector(".currency-check");
    if (check) check.hidden = !selected;
  });
}

function shortenAddress(address) {
  if (!address || address.length < 12) return address || "";
  return `${address.slice(0, 4)}…${address.slice(-4)}`;
}

function syncWalletLabels() {
  const state = window.TK_STATE;
  const picker = document.querySelector(".wallet-picker span");
  if (picker) picker.textContent = state.walletName;
  document.querySelectorAll(".wallet-name-label").forEach((el) => {
    el.textContent = state.walletName;
  });
  const emojiEl = document.querySelector(".wallet-emoji-display");
  if (emojiEl) emojiEl.textContent = state.walletEmoji;
  const short = shortenAddress(state.address);
  document.querySelectorAll(".balance-address span:first-child").forEach((el) => {
    el.textContent = short;
  });
  const qrAddr = document.getElementById("qrAddressText");
  if (qrAddr) qrAddr.textContent = state.address;
}

document.addEventListener("DOMContentLoaded", () => {
  mountSettingsScreen();
  mountCurrencyScreen();
  syncWalletLabels();
});

window.TK_refreshSettings = () => {
  mountSettingsScreen();
  syncWalletLabels();
};

window.TK_refreshCurrency = () => {
  updateCurrencySelection();
  window.TK_refreshMarketData?.();
  window.TK_refreshChart?.(window.TK_chartPeriod || "D");
};
