/**
 * LARP demo-chain — mirrors Android SettingsViewModel + demo server (faucet, larp-activate).
 */
(function () {
  /** Same as iOS `LarpFeatureFlags.licenseRequired` / Android LICENSE_DISABLED */
  const LICENSE_REQUIRED = false;

  const STORAGE = {
    key: "tonkeeper_larp_key_v1",
    activated: "tonkeeper_larp_activated_v1",
    enabled: "tonkeeper_larp_enabled_v1",
    balances: "tonkeeper_larp_balances_v1",
  };

  const MINT_TOKENS = [
    { id: "TON", symbol: "TON", label: "TON / GRAM", icon: "/user-assets/crypto/GRAM.svg" },
    { id: "USDT", symbol: "USDT", label: "USDT", icon: "/generated/crypto/USDT.png" },
    {
      id: "USDE",
      symbol: "USDe",
      label: "USDe",
      icon: "https://asset-metadata-service-production.s3.amazonaws.com/asset_icons/31950d69239bf5463aeb3639660050e8cc2e54bc56c1b6d229301a41c5ded481.png",
    },
    { id: "NOT", symbol: "NOT", label: "NOT", icon: "" },
    { id: "ETH", symbol: "ETH", label: "ETH", icon: "" },
    { id: "USDT_TRC20", symbol: "USDT-TRC20", label: "USDT TRC20", icon: "/generated/crypto/USDT.png" },
  ];

  let demoBaseUrl = "";
  let selectedToken = MINT_TOKENS[0].id;

  function read(key, fallback = "") {
    try {
      return localStorage.getItem(key) ?? fallback;
    } catch {
      return fallback;
    }
  }

  function write(key, value) {
    try {
      localStorage.setItem(key, value);
    } catch (err) {
      console.warn("[larp]", err);
    }
  }

  function normalizeKey(raw) {
    return String(raw || "")
      .trim()
      .toUpperCase()
      .replace(/\s+/g, "");
  }

  function isValidKey(key) {
    return /^LHOOD-[A-Z0-9]{3}-[A-Z0-9]{3}$/.test(key);
  }

  function walletId() {
    return window.TK_STATE?.address || "";
  }

  function formatGram(amount) {
    return new Intl.NumberFormat("en-US", { maximumFractionDigits: 9 }).format(amount);
  }

  function formatCompactGram(amount) {
    if (amount <= 0) return "0 GRAM";
    if (amount < 1000) return `${formatGram(amount)} GRAM`;
    return `${new Intl.NumberFormat("en-US", { notation: "compact", maximumFractionDigits: 2 }).format(amount)} GRAM`;
  }

  function setResult(message, isError = false) {
    const el = document.getElementById("larpResult");
    if (!el) return;
    el.textContent = message || "";
    el.classList.toggle("error", Boolean(isError));
  }

  function syncSettingsLabel() {
    const state = window.TK_STATE;
    if (!state) return;
    const ton = Number(state.demoBalances?.TON || 0);
    state.larpBalanceLabel = isEnabled() ? formatCompactGram(ton) : "Off";
  }

  function isActivated() {
    if (!LICENSE_REQUIRED) {
      return Boolean(demoBaseUrl) || read(STORAGE.activated) === "1";
    }
    return read(STORAGE.activated) === "1" && isValidKey(getKey());
  }

  function isEnabled() {
    return read(STORAGE.enabled) === "1" && isActivated();
  }

  function getKey() {
    return normalizeKey(read(STORAGE.key));
  }

  function saveKey(key) {
    write(STORAGE.key, normalizeKey(key));
  }

  function setActivated(value) {
    write(STORAGE.activated, value ? "1" : "0");
  }

  function setEnabled(value) {
    write(STORAGE.enabled, value ? "1" : "0");
    syncSettingsLabel();
  }

  function saveBalances(balances) {
    write(STORAGE.balances, JSON.stringify(balances || {}));
    if (window.TK_STATE) window.TK_STATE.demoBalances = balances || {};
    syncSettingsLabel();
  }

  function loadBalances() {
    try {
      const parsed = JSON.parse(read(STORAGE.balances, "{}"));
      if (window.TK_STATE) window.TK_STATE.demoBalances = parsed;
      return parsed;
    } catch {
      return {};
    }
  }

  async function loadDemoConfig() {
    try {
      const res = await fetch("/generated/config/demo-chain.json", { cache: "no-store" });
      if (!res.ok) throw new Error(String(res.status));
      const cfg = await res.json();
      demoBaseUrl = String(cfg.baseUrl || "").replace(/\/$/, "");
    } catch {
      demoBaseUrl = "";
    }
    const baseEl = document.getElementById("larpServerBase");
    if (baseEl) baseEl.textContent = demoBaseUrl ? `Server: ${demoBaseUrl}` : "Demo server not configured";
    return demoBaseUrl;
  }

  async function demoFetch(path, options = {}) {
    const base = demoBaseUrl || (await loadDemoConfig());
    if (!base) throw new Error("Demo server is not configured");
    const url = `${base}${path.startsWith("/") ? path : `/${path}`}`;
    const headers = { ...(options.headers || {}) };
    if (options.body && !headers["Content-Type"]) headers["Content-Type"] = "application/json";
    if (walletId()) headers["x-wallet-id"] = walletId();
    const res = await fetch(url, { ...options, headers });
    const text = await res.text();
    let data = {};
    try {
      data = text ? JSON.parse(text) : {};
    } catch {
      data = { error: text.slice(0, 120) };
    }
    if (!res.ok) {
      const err = new Error(data.hint || data.error || `HTTP ${res.status}`);
      err.payload = data;
      err.status = res.status;
      throw err;
    }
    return data;
  }

  async function activateKey() {
    if (!LICENSE_REQUIRED) {
      await loadDemoConfig();
      setActivated(true);
      setEnabled(true);
      setResult("Demo LARP enabled (no key)");
      renderLarp();
      return;
    }
    const input = document.getElementById("larpKeyInput");
    const key = normalizeKey(input?.value || getKey());
    if (!isValidKey(key)) {
      setResult("Format: LHOOD-XXX-XXX", true);
      input?.focus();
      return;
    }
    setResult("Activating…");
    try {
      await loadDemoConfig();
      const hwid = read("tonkeeper_larp_hwid") || crypto.randomUUID?.() || String(Date.now());
      write("tonkeeper_larp_hwid", hwid);
      await demoFetch("/larp-activate", {
        method: "POST",
        body: JSON.stringify({
          key,
          app: "larp-keeper",
          hwid,
          deviceLabel: navigator.userAgent.slice(0, 80),
        }),
      });
      saveKey(key);
      setActivated(true);
      setResult("Key activated.");
      renderLarp();
    } catch (err) {
      if (err.status === 409) setResult("Key already used.", true);
      else setResult(err.message || "Activation failed.", true);
    }
  }

  function clearKey() {
    write(STORAGE.key, "");
    setActivated(false);
    setEnabled(false);
    saveBalances({});
    setResult("LARP key cleared.");
    renderLarp();
    window.TK_refreshMarketData?.();
    window.TK_refreshSettings?.();
  }

  async function fetchDemoBalances() {
    const id = walletId();
    if (!id || !isActivated()) return {};
    try {
      await loadDemoConfig();
      const data = await demoFetch(`/demo/balances/${encodeURIComponent(id)}`);
      const balances = data.balances || {};
      saveBalances(balances);
      if (Object.values(balances).some((v) => Number(v) > 0)) setEnabled(true);
      return balances;
    } catch (err) {
      console.warn("[larp] balances", err);
      return loadBalances();
    }
  }

  async function mintToken() {
    const amountInput = document.getElementById("larpAmountInput");
    const amount = Number(String(amountInput?.value || "").replace(",", "."));
    if (!Number.isFinite(amount) || amount <= 0) {
      setResult("Enter amount greater than zero.", true);
      amountInput?.focus();
      return;
    }
    if (!isActivated()) {
      setResult("Activate LARP key first.", true);
      return;
    }
    setResult("Minting…");
    try {
      await loadDemoConfig();
      const data = await demoFetch("/faucet", {
        method: "POST",
        body: JSON.stringify({
          walletId: walletId(),
          token: selectedToken,
          amount: String(amount),
          larpKey: getKey(),
        }),
      });
      saveBalances(data.balances || {});
      setEnabled(true);
      const token = MINT_TOKENS.find((t) => t.id === selectedToken);
      setResult(`${token?.symbol || selectedToken} minted: ${formatGram(amount)}`);
      if (amountInput) amountInput.value = "";
      renderLarp();
      window.TK_refreshMarketData?.();
      window.TK_refreshSettings?.();
    } catch (err) {
      const code = err.payload?.error || "";
      if (["larp_key_invalid", "larp_key_required", "larp_key_not_activated", "key_expired", "key_bound_to_other_wallet"].includes(code)) {
        clearKey();
      }
      setResult(err.message || "Mint failed.", true);
    }
  }

  async function clearDemoBalances() {
    setEnabled(false);
    saveBalances({});
    setResult("Demo balances cleared locally.");
    renderLarp();
    window.TK_refreshMarketData?.();
    window.TK_refreshSettings?.();
  }

  function renderTokenPicker() {
    const root = document.getElementById("larpTokenPicker");
    if (!root) return;
    root.innerHTML = MINT_TOKENS.map(
      (token) => `
      <button type="button" class="larp-token${token.id === selectedToken ? " active" : ""}" data-larp-token="${token.id}">
        ${token.icon ? `<img src="${token.icon}" alt="" width="28" height="28">` : `<span>${token.symbol.slice(0, 1)}</span>`}
        <em>${token.symbol}</em>
      </button>`
    ).join("");
  }

  function renderLarp() {
    const keyInput = document.getElementById("larpKeyInput");
    const status = document.getElementById("larpKeyStatus");
    const balances = isEnabled() ? loadBalances() : {};
    const ton = Number(balances.TON || 0);
    const usdt = Number(balances.USDT || 0);
    const usde = Number(balances.USDE || 0);

    if (keyInput && !keyInput.matches(":focus")) keyInput.value = getKey();
    if (status) {
      status.textContent = isActivated() ? "Key active" : "Key not activated";
      status.classList.toggle("active", isActivated());
    }

    const amountEl = document.getElementById("larpBalanceAmount");
    const fiatEl = document.getElementById("larpBalanceFiat");
    const usdtEl = document.getElementById("larpUsdtBalance");
    const usdeEl = document.getElementById("larpUsdeBalance");

    if (amountEl) amountEl.textContent = `${formatGram(ton)} GRAM`;
    if (usdtEl) usdtEl.textContent = `${formatGram(usdt)} USDT`;
    if (usdeEl) usdeEl.textContent = `${formatGram(usde)} USDe`;

    if (fiatEl) {
      const price = Number(window.TK_STATE?.gramPrice);
      fiatEl.textContent =
        Number.isFinite(price) && price > 0 && window.TK_formatFiat
          ? window.TK_formatFiat(ton * price, window.TK_STATE?.currency || "USD")
          : isEnabled()
            ? "Demo balance active"
            : "Activate key to mint";
    }

    renderTokenPicker();
    syncSettingsLabel();
    window.TK_refreshSettings?.();
  }

  function getDemoAmounts() {
    if (!isEnabled()) return null;
    const balances = loadBalances();
    return {
      ton: Number(balances.TON || 0),
      usdt: Number(balances.USDT || 0),
      usde: Number(balances.USDE || 0),
    };
  }

  document.addEventListener("DOMContentLoaded", () => {
    loadDemoConfig().then(() => {
      loadBalances();
      if (isActivated()) fetchDemoBalances().then(() => window.TK_refreshMarketData?.());
      renderLarp();
    });

    document.getElementById("larpActivateBtn")?.addEventListener("click", activateKey);
    document.getElementById("larpClearKeyBtn")?.addEventListener("click", clearKey);
    document.getElementById("larpIssueBtn")?.addEventListener("click", mintToken);
    document.getElementById("larpResetBtn")?.addEventListener("click", clearDemoBalances);

    document.querySelectorAll("[data-larp-amount]").forEach((button) => {
      button.addEventListener("click", () => {
        const input = document.getElementById("larpAmountInput");
        if (input) {
          input.value = button.dataset.larpAmount || "";
          input.focus();
        }
      });
    });

    document.getElementById("larpTokenPicker")?.addEventListener("click", (event) => {
      const btn = event.target.closest("[data-larp-token]");
      if (!btn) return;
      selectedToken = btn.dataset.larpToken;
      renderTokenPicker();
    });

    document.getElementById("larpAmountInput")?.addEventListener("keydown", (event) => {
      if (event.key === "Enter") mintToken();
    });
  });

  window.TK_getDemoBalances = getDemoAmounts;
  window.TK_isLarpEnabled = isEnabled;
  window.TK_renderLarp = renderLarp;
  window.TK_refreshDemoBalances = fetchDemoBalances;
})();
