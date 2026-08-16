/**
 * Live GRAM / USDT prices — same TonAPI call as iOS KeeperCore API.getRates().
 * @see LocalPackages/KeeperCore/Sources/KeeperCore/API/API.swift (Rates extension)
 */

const TONAPI_PUBLIC_CONFIG = "/generated/config/tonapi.public.json";
const RATES_REFRESH_MS = 120_000;
const GRAM_DECIMALS = 9;
const USDT_DECIMALS = 6;

let ratesTimer = null;
let lastMarketData = null;

function formatFiat(amount, currency) {
  const code = currency || "USD";
  try {
    return new Intl.NumberFormat("en-US", {
      style: "currency",
      currency: code,
      minimumFractionDigits: 2,
      maximumFractionDigits: 2,
    }).format(amount);
  } catch {
    return `${code} ${amount.toFixed(2)}`;
  }
}

function formatCrypto(amount, maxFraction = 4) {
  if (!Number.isFinite(amount)) return "0";
  const rounded = amount.toFixed(maxFraction).replace(/\.?0+$/, "");
  return rounded;
}

function formatChange(diff24h) {
  if (!diff24h) return { text: "", positive: true, negative: false };
  const trimmed = String(diff24h).trim();
  const negative = trimmed.startsWith("-") || trimmed.startsWith("−");
  const positive = !negative && (trimmed.startsWith("+") || trimmed.startsWith("＋"));
  let text = trimmed;
  if (/^[+-]/.test(trimmed)) {
    text = `${trimmed[0]} ${trimmed.slice(1)}`;
  }
  return { text, positive, negative };
}

function pickTokenRates(ratesBody, names) {
  const rates = ratesBody?.rates || {};
  for (const name of names) {
    if (rates[name]) return rates[name];
    const found = Object.keys(rates).find((k) => k.toLowerCase() === name.toLowerCase());
    if (found) return rates[found];
  }
  return null;
}

function rateForCurrency(tokenRates, currency) {
  if (!tokenRates?.prices) return null;
  const price = tokenRates.prices[currency];
  if (price == null) return null;
  const diffMap = tokenRates.diff24h || tokenRates.diff_24h;
  const diff24h = diffMap?.[currency];
  return { price: Number(price), diff24h };
}

async function tonapiFetch(path, params = {}) {
  const qs = new URLSearchParams(params).toString();
  const url = `/api/tonapi${path}${qs ? `?${qs}` : ""}`;
  const res = await fetch(url, { cache: "no-store" });
  const text = await res.text();
  if (res.status === 429) {
    throw new Error("TonAPI 429: too many requests — wait a minute and refresh");
  }
  if (!res.ok) throw new Error(`TonAPI ${res.status}: ${text.slice(0, 120)}`);
  try {
    return JSON.parse(text);
  } catch {
    throw new Error("TonAPI returned non-JSON (is python server.py running?)");
  }
}

async function loadPublicConfig() {
  try {
    const res = await fetch(TONAPI_PUBLIC_CONFIG, { cache: "no-store" });
    if (!res.ok) throw new Error(String(res.status));
    return await res.json();
  } catch {
    return { ratesTokens: ["GRAM", "USDT"], ratesPath: "/v2/rates" };
  }
}

async function fetchRates(currency) {
  const cfg = await loadPublicConfig();
  const tokens = (cfg.ratesTokens || ["GRAM", "USDT"]).join(",");
  return tonapiFetch("/v2/rates", { tokens, currencies: currency });
}

async function fetchAccountTonBalance(address) {
  const data = await tonapiFetch(`/v2/accounts/${encodeURIComponent(address)}`);
  const nano = BigInt(data.balance ?? 0);
  return Number(nano) / 10 ** GRAM_DECIMALS;
}

async function fetchAccountJettons(address, currency) {
  const data = await tonapiFetch(`/v2/accounts/${encodeURIComponent(address)}/jettons`, {
    currencies: currency,
  });
  return data.balances || [];
}

function setText(id, text) {
  const el = document.getElementById(id);
  if (el) el.textContent = text;
}

function setChangeEl(id, diff24h) {
  const el = document.getElementById(id);
  if (!el) return;
  const { text, positive, negative } = formatChange(diff24h);
  el.textContent = text;
  el.classList.remove("positive", "negative");
  if (positive) el.classList.add("positive");
  if (negative) el.classList.add("negative");
}

function applyMarketData(data) {
  lastMarketData = { ...data };

  const {
    currency,
    gramPrice,
    gramDiff,
    gramAmount: rawLiveGramAmount,
    usdtPrice,
    usdtDiff,
    usdtAmount,
  } = data;
  const liveGramAmount = Number(rawLiveGramAmount) || 0;
  const larpGramAmount = Number(window.TK_getLarpGramAmount?.() ?? window.TK_STATE?.larpGramAmount) || 0;
  const gramAmount = liveGramAmount + larpGramAmount;
  const gramFiat = gramAmount * gramPrice;
  const usdtFiat = usdtAmount * usdtPrice;
  const totalFiat = gramFiat + usdtFiat;

  window.TK_STATE.balanceFiat = formatFiat(totalFiat, currency);
  window.TK_STATE.liveGramAmount = liveGramAmount;
  window.TK_STATE.larpGramAmount = larpGramAmount;
  window.TK_STATE.gramAmount = gramAmount;
  window.TK_STATE.gramPrice = gramPrice;
  window.TK_STATE.gramDiff = gramDiff;
  window.TK_STATE.usdtPrice = usdtPrice;
  window.TK_STATE.usdtDiff = usdtDiff;
  window.TK_STATE.usdtAmount = usdtAmount;

  setText("balanceAmount", formatFiat(totalFiat, currency));
  setText("gramTokenPrice", formatFiat(gramPrice, currency));
  setChangeEl("gramTokenChange", gramDiff);
  setText("gramTokenAmount", formatCrypto(gramAmount));
  setText("gramTokenFiat", formatFiat(gramFiat, currency));

  setText("usdtTokenPrice", formatFiat(usdtPrice, currency));
  setChangeEl("usdtTokenChange", usdtDiff);
  setText("usdtTokenAmount", formatCrypto(usdtAmount, 2));
  setText("usdtTokenFiat", formatFiat(usdtFiat, currency));

  setText("gramBalanceAmount", `${formatCrypto(gramAmount)} GRAM`);
  setText("gramBalanceFiat", formatFiat(gramFiat, currency));

  const onGramDetail = document.getElementById("view-token-ton")?.classList.contains("view-active");
  if (!onGramDetail) {
    setText("gramDetailPrice", formatFiat(gramPrice, currency));
    const changeMeta = formatChange(gramDiff);
    const gramDetailChange = document.getElementById("gramDetailChange");
    if (gramDetailChange) {
      const b = gramDetailChange.querySelector("b") || gramDetailChange;
      if (b.tagName === "B") {
        b.textContent = changeMeta.text || "—";
        b.style.color = changeMeta.negative ? "var(--accent-red)" : changeMeta.positive ? "var(--accent-green)" : "";
      }
    }
  }

  document.querySelectorAll(".wallet-row .tk-caption").forEach((el) => {
    el.textContent = formatFiat(totalFiat, currency);
  });

  const maxBtn = document.getElementById("maxAmountBtn");
  if (maxBtn) {
    maxBtn.dataset.maxAmount = String(gramAmount);
  }

  window.TK_renderLarp?.();
}

function rerenderMarketData() {
  if (lastMarketData) {
    applyMarketData(lastMarketData);
    return;
  }

  const state = window.TK_STATE || {};
  applyMarketData({
    currency: state.currency || "USD",
    gramPrice: Number(state.gramPrice) || 0,
    gramDiff: state.gramDiff || "",
    gramAmount: Number(state.liveGramAmount) || 0,
    usdtPrice: Number(state.usdtPrice) || 1,
    usdtDiff: state.usdtDiff || "",
    usdtAmount: Number(state.usdtAmount) || 0,
  });
}

async function refreshMarketData() {
  const state = window.TK_STATE || {};
  const currency = state.currency || "USD";
  const address = state.address;
  if (!address) return;

  let gram = { price: 0, diff24h: "" };
  let usdt = { price: 1, diff24h: "" };
  let gramAmount = 0;
  let usdtAmount = 0;

  try {
    const ratesBody = await fetchRates(currency);
    const gramRates = pickTokenRates(ratesBody, ["GRAM", "TON"]);
    const usdtRates = pickTokenRates(ratesBody, ["USDT"]);
    gram = rateForCurrency(gramRates, currency) || gram;
    usdt = rateForCurrency(usdtRates, currency) || usdt;
  } catch (err) {
    console.warn("[market-data] rates", err);
  }

  try {
    gramAmount = await fetchAccountTonBalance(address);
  } catch (err) {
    console.warn("[market-data] balance", err);
  }

  try {
    const jettons = await fetchAccountJettons(address, currency);
    for (const row of jettons) {
      const symbol = row.jetton?.symbol || row.jetton?.name || "";
      if (symbol.toUpperCase() === "USDT") {
        const raw = BigInt(row.balance ?? 0);
        const decimals = Number(row.jetton?.decimals ?? USDT_DECIMALS);
        usdtAmount = Number(raw) / 10 ** decimals;
        break;
      }
    }
  } catch (err) {
    console.warn("[market-data] jettons", err);
  }

  applyMarketData({
    currency,
    gramPrice: gram.price,
    gramDiff: gram.diff24h,
    gramAmount,
    usdtPrice: usdt.price,
    usdtDiff: usdt.diff24h,
    usdtAmount,
  });
}

function startMarketDataPolling() {
  refreshMarketData();
  if (ratesTimer) clearInterval(ratesTimer);
  ratesTimer = setInterval(refreshMarketData, RATES_REFRESH_MS);
}

document.addEventListener("DOMContentLoaded", () => {
  startMarketDataPolling();
});

window.TK_refreshMarketData = refreshMarketData;
window.TK_rerenderMarketData = rerenderMarketData;
window.TK_tonapiFetch = tonapiFetch;
window.TK_formatFiat = formatFiat;
