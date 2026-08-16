/**
 * Customize Wallet — mirrors iOS CustomizeWalletView + WalletIconPickerView.
 * Emojis from TKCore emoji_list.json (Apple Color Emoji font).
 */

const EMOJI_LIST_URL = "/generated/emoji_list.json";
const MAX_EMOJI_MAJOR = 15;

let customizeMounted = false;
let selectedColorId = "SteelGray";
let selectedIcon = { type: "emoji", value: "🤧" };

function getTintHex(id) {
  const found = window.TK_WALLET_TINT_COLORS?.find((c) => c.id === id);
  return found?.hex || "#556170";
}

function updateBadgePreview() {
  const badge = document.getElementById("walletBadgePreview") || document.querySelector(".wallet-emoji-display");
  if (!badge) return;
  badge.style.background = getTintHex(selectedColorId);
  badge.style.borderRadius = "8px";
  badge.style.width = "48px";
  badge.style.height = "48px";
  badge.style.fontSize = "32px";
  if (selectedIcon.type === "emoji") {
    badge.textContent = selectedIcon.value;
    badge.innerHTML = selectedIcon.value;
  } else {
    badge.innerHTML = `<img src="${selectedIcon.value}" alt="" width="32" height="32" />`;
  }
}

function mountColorPicker() {
  const root = document.getElementById("walletColorPicker");
  if (!root || !window.TK_WALLET_TINT_COLORS) return;
  root.innerHTML = window.TK_WALLET_TINT_COLORS
    .map(
      (c) =>
        `<button type="button" class="wallet-color-swatch${c.id === selectedColorId ? " selected" : ""}" data-color-id="${c.id}" style="--swatch:${c.hex}" aria-label="${c.id}"></button>`
    )
    .join("");
  root.querySelectorAll("[data-color-id]").forEach((btn) => {
    btn.addEventListener("click", () => {
      selectedColorId = btn.dataset.colorId;
      root.querySelectorAll(".wallet-color-swatch").forEach((el) => el.classList.remove("selected"));
      btn.classList.add("selected");
      updateBadgePreview();
    });
  });
}

function mountSystemIcons(root) {
  const icons = window.TK_WALLET_SYSTEM_ICONS || [];
  icons.forEach((icon) => {
    const btn = document.createElement("button");
    btn.type = "button";
    btn.className = "wallet-icon-pick system";
    btn.dataset.iconType = "system";
    btn.dataset.iconValue = icon.src;
    btn.innerHTML = `<img src="${icon.src}" alt="" width="32" height="32" />`;
    btn.addEventListener("click", () => selectIcon(btn, { type: "system", value: icon.src }));
    root.appendChild(btn);
  });
}

function emojiVersionOk(version) {
  if (!version) return true;
  const parts = String(version).split(".");
  const major = Number(parts[0]);
  return Number.isFinite(major) && major <= MAX_EMOJI_MAJOR;
}

async function loadEmojis() {
  try {
    const res = await fetch(EMOJI_LIST_URL, { cache: "no-store" });
    if (!res.ok) throw new Error(String(res.status));
    const groups = await res.json();
    const emojis = [];
    for (const group of groups) {
      for (const item of group.emojis || []) {
        if (!item.emoji) continue;
        if (!emojiVersionOk(item.emoji_version)) continue;
        emojis.push(item.emoji);
      }
    }
    return emojis;
  } catch (err) {
    console.warn("[wallet-customize] emoji list", err);
    return ["🤧", "😀", "😎", "🤑", "🚀", "💎", "🔥", "⭐"];
  }
}

function selectIcon(btn, icon) {
  selectedIcon = icon;
  document.querySelectorAll(".wallet-icon-pick").forEach((el) => el.classList.remove("selected"));
  btn.classList.add("selected");
  updateBadgePreview();
}

async function mountIconPicker() {
  const root = document.getElementById("walletIconPicker");
  if (!root) return;
  root.innerHTML = "";
  mountSystemIcons(root);
  const emojis = await loadEmojis();
  emojis.forEach((emoji) => {
    const btn = document.createElement("button");
    btn.type = "button";
    btn.className = "wallet-icon-pick apple-emoji";
    btn.dataset.iconType = "emoji";
    btn.dataset.iconValue = emoji;
    btn.textContent = emoji;
    if (emoji === selectedIcon.value && selectedIcon.type === "emoji") {
      btn.classList.add("selected");
    }
    btn.addEventListener("click", () => selectIcon(btn, { type: "emoji", value: emoji }));
    root.appendChild(btn);
  });
}

function syncFromState() {
  const state = window.TK_STATE || {};
  selectedColorId = state.walletTintColor || "SteelGray";
  if (state.walletIconType === "system" && state.walletIconSrc) {
    selectedIcon = { type: "system", value: state.walletIconSrc };
  } else {
    selectedIcon = { type: "emoji", value: state.walletEmoji || "🤧" };
  }
  const input = document.getElementById("walletNameInput");
  if (input && state.walletName) input.value = state.walletName;
}

function applyWalletRowBadge() {
  const hex = getTintHex(window.TK_STATE.walletTintColor || "SteelGray");
  document.querySelectorAll(".tk-row-icon.wallet-emoji").forEach((el) => {
    el.style.background = hex;
    el.style.borderRadius = "12px";
    if (window.TK_STATE.walletIconType === "system" && window.TK_STATE.walletIconSrc) {
      el.innerHTML = `<img src="${window.TK_STATE.walletIconSrc}" alt="" width="28" height="28" />`;
    } else {
      el.textContent = window.TK_STATE.walletEmoji;
    }
  });
}

async function mountCustomizeWallet() {
  if (customizeMounted) {
    syncFromState();
    mountColorPicker();
    updateBadgePreview();
    return;
  }
  customizeMounted = true;
  syncFromState();
  mountColorPicker();
  await mountIconPicker();
  updateBadgePreview();

  document.getElementById("saveWalletCustomize")?.addEventListener("click", () => {
    const name = document.getElementById("walletNameInput")?.value?.trim();
    if (name) window.TK_STATE.walletName = name;
    window.TK_STATE.walletTintColor = selectedColorId;
    if (selectedIcon.type === "emoji") {
      window.TK_STATE.walletEmoji = selectedIcon.value;
      window.TK_STATE.walletIconType = "emoji";
      window.TK_STATE.walletIconSrc = "";
    } else {
      window.TK_STATE.walletIconType = "system";
      window.TK_STATE.walletIconSrc = selectedIcon.value;
      window.TK_STATE.walletEmoji = "";
    }
    window.TK_refreshSettings?.();
    applyWalletRowBadge();
    document.querySelectorAll(".wallet-emoji-display").forEach((el) => {
      if (selectedIcon.type === "emoji") el.textContent = selectedIcon.value;
    });
    window.TK_goBack?.() || document.querySelector("[data-action='close']")?.click();
  });
}

document.addEventListener("DOMContentLoaded", () => {
  applyWalletRowBadge();
});

window.TK_mountCustomizeWallet = mountCustomizeWallet;
window.TK_applyWalletRowBadge = applyWalletRowBadge;
