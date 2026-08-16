/**
 * GRAM chart — KeeperCore API.getChart() + Period enum.
 */

const CHART_TOKEN = "GRAM";
const CHART_WIDTH = 430;
const CHART_HEIGHT = 290;
const CHART_PAD_TOP = 20;
const CHART_PAD_BOTTOM = 36;

const CHART_PERIOD_META = {
  H: { label: "Last hour", add: { hour: -1 } },
  D: { label: "Last day", add: { day: -1 } },
  W: { label: "Last week", add: { day: -7 } },
  M: { label: "Last month", add: { month: -1 } },
  "6M": { label: "Last 6 months", add: { month: -6 } },
  Y: { label: "Last year", add: { year: -1 } },
};

let chartPeriod = "D";
window.TK_chartPeriod = chartPeriod;
let chartLoading = false;
let chartSeries = [];
let chartScrubBound = false;
let chartScrubbing = false;

function periodDateRange(periodKey) {
  const meta = CHART_PERIOD_META[periodKey] || CHART_PERIOD_META.D;
  const end = new Date();
  const start = new Date(end);
  const add = meta.add;
  if (add.hour) start.setHours(start.getHours() + add.hour);
  if (add.day) start.setDate(start.getDate() + add.day);
  if (add.month) start.setMonth(start.getMonth() + add.month);
  if (add.year) start.setFullYear(start.getFullYear() + add.year);
  return {
    startDate: Math.floor(start.getTime() / 1000),
    endDate: Math.floor(end.getTime() / 1000),
    label: meta.label,
  };
}

function parseChartPoints(body) {
  const raw = body?.points || [];
  return raw
    .filter((row) => Array.isArray(row) && row.length >= 2)
    .map((row) => ({ x: Number(row[0]), y: Number(row[1]) }))
    .reverse();
}

function buildChartPaths(points) {
  if (!points.length) return null;

  const prices = points.map((p) => p.y);
  const min = Math.min(...prices);
  const max = Math.max(...prices);
  const span = max - min || 1;
  const chartH = CHART_HEIGHT - CHART_PAD_TOP - CHART_PAD_BOTTOM;
  const lastIndex = points.length - 1;

  const xy = points.map((p, i) => {
    const x = lastIndex === 0 ? 0 : (i / lastIndex) * CHART_WIDTH;
    const y = CHART_PAD_TOP + chartH * (1 - (p.y - min) / span);
    return { x, y };
  });

  let lineD = `M${xy[0].x.toFixed(1)} ${xy[0].y.toFixed(1)}`;
  for (let i = 1; i < xy.length; i++) {
    lineD += ` L${xy[i].x.toFixed(1)} ${xy[i].y.toFixed(1)}`;
  }
  return {
    lineD,
    areaD: `${lineD} V${CHART_HEIGHT} H0 Z`,
    min,
    max,
    first: points[0].y,
    last: points[points.length - 1].y,
  };
}

function formatChartPrice(value, currency) {
  const fmt = window.TK_formatFiat;
  if (fmt) {
    return fmt(value, currency).replace(/^([^\d\s-]+)/, "$ ");
  }
  return `$ ${value.toFixed(2)}`;
}

function formatPeriodChangeFromStart(first, last) {
  if (!Number.isFinite(first) || !Number.isFinite(last) || first === 0) {
    return { pctText: "—", absText: "", positive: false, negative: false };
  }
  const diff = last - first;
  const pct = (diff / first) * 100;
  const negative = diff < 0;
  const positive = diff > 0;
  const sign = negative ? "-" : "+";
  return {
    pctText: `${sign} ${Math.abs(pct).toFixed(2)}%`,
    absText: `${sign} ${Math.abs(diff).toFixed(2)}`,
    positive,
    negative,
  };
}

function formatChartDate(timestamp, periodKey) {
  const d = new Date(timestamp * 1000);
  if (periodKey === "H" || periodKey === "D") {
    return d.toLocaleTimeString([], { hour: "2-digit", minute: "2-digit" });
  }
  return d.toLocaleDateString([], { month: "short", day: "numeric", hour: "2-digit", minute: "2-digit" });
}

function applyChartHeader(point, dateLabel) {
  const currency = window.TK_STATE?.currency || "USD";
  const first = chartSeries[0]?.y;
  const change = formatPeriodChangeFromStart(first, point.y);

  setText("gramDetailPrice", formatChartPrice(point.y, currency));

  const changeRoot = document.getElementById("gramDetailChange");
  if (changeRoot) {
    const bold = changeRoot.querySelector("b");
    const abs = document.getElementById("gramDetailChangeAbs");
    const period = document.getElementById("gramDetailChangePeriod");
    if (bold) {
      bold.textContent = change.pctText;
      bold.style.color = change.negative
        ? "var(--accent-red)"
        : change.positive
          ? "var(--accent-green)"
          : "";
    }
    if (abs) abs.textContent = change.absText;
    if (period) period.textContent = dateLabel;
  }
}

function restoreChartHeaderDefault() {
  if (!chartSeries.length) return;
  const last = chartSeries[chartSeries.length - 1];
  const label = CHART_PERIOD_META[chartPeriod]?.label || "Last day";
  applyChartHeader(last, label);
}

function indexAtChartX(clientX) {
  const touch = document.getElementById("gramChartTouch");
  if (!touch || !chartSeries.length) return 0;
  const rect = touch.getBoundingClientRect();
  const ratio = Math.max(0, Math.min(1, (clientX - rect.left) / rect.width));
  return Math.round(ratio * (chartSeries.length - 1));
}

function updateChartScrub(clientX) {
  const idx = indexAtChartX(clientX);
  const point = chartSeries[idx];
  if (!point) return;
  const touch = document.getElementById("gramChartTouch");
  const cross = document.getElementById("gramChartCrosshair");
  if (touch && cross) {
    const rect = touch.getBoundingClientRect();
    const x = ((idx / Math.max(chartSeries.length - 1, 1)) * rect.width);
    cross.style.left = `${x}px`;
    cross.hidden = false;
  }
  applyChartHeader(point, formatChartDate(point.x, chartPeriod));
}

function bindChartScrub() {
  if (chartScrubBound) return;
  const layer = document.getElementById("gramChartTouch");
  const wrap = document.querySelector(".gram-chart-wrap");
  if (!layer || !wrap) return;
  chartScrubBound = true;

  const start = (x) => {
    chartScrubbing = true;
    wrap.classList.add("scrubbing");
    updateChartScrub(x);
  };
  const move = (x) => {
    if (!chartScrubbing) return;
    updateChartScrub(x);
  };
  const end = () => {
    if (!chartScrubbing) return;
    chartScrubbing = false;
    wrap.classList.remove("scrubbing");
    const cross = document.getElementById("gramChartCrosshair");
    if (cross) cross.hidden = true;
    restoreChartHeaderDefault();
  };

  layer.addEventListener("pointerdown", (e) => {
    layer.setPointerCapture(e.pointerId);
    start(e.clientX);
  });
  layer.addEventListener("pointermove", (e) => move(e.clientX));
  layer.addEventListener("pointerup", end);
  layer.addEventListener("pointercancel", end);
}

function formatPeriodChange(first, last) {
  if (!Number.isFinite(first) || !Number.isFinite(last) || first === 0) {
    return { pctText: "—", absText: "", positive: false, negative: false };
  }
  const diff = last - first;
  const pct = (diff / first) * 100;
  const negative = diff < 0;
  const positive = diff > 0;
  const sign = negative ? "-" : "+";
  return {
    pctText: `${sign} ${Math.abs(pct).toFixed(2)}%`,
    absText: `${sign} ${Math.abs(diff).toFixed(2)}`,
    positive,
    negative,
  };
}

function setText(id, text) {
  const el = document.getElementById(id);
  if (el) el.textContent = text;
}

function applyChartPaths(model, points) {
  const area = document.getElementById("gramChartArea");
  const line = document.getElementById("gramChartLine");
  if (!area || !line || !model) return;

  area.setAttribute("d", model.areaD);
  line.setAttribute("d", model.lineD);

  const currency = window.TK_STATE?.currency || "USD";
  const maxEl = document.getElementById("chartMax");
  const minEl = document.getElementById("chartMin");
  if (maxEl) maxEl.textContent = formatChartPrice(model.max, currency);
  if (minEl) minEl.textContent = formatChartPrice(model.min, currency);

  chartSeries = points;
  bindChartScrub();
  restoreChartHeaderDefault();
}

function setChartPeriodActive(periodKey) {
  document.querySelectorAll(".chart-periods [data-period]").forEach((btn) => {
    btn.classList.toggle("active", btn.dataset.period === periodKey);
  });
}

async function fetchChart(periodKey) {
  const fetchApi = window.TK_tonapiFetch;
  if (!fetchApi) throw new Error("TonAPI helper missing");

  const currency = window.TK_STATE?.currency || "USD";
  const { startDate, endDate } = periodDateRange(periodKey);
  return fetchApi("/v2/rates/chart", {
    token: CHART_TOKEN,
    currency,
    start_date: String(startDate),
    end_date: String(endDate),
  });
}

async function refreshChart(periodKey = chartPeriod) {
  if (chartLoading) return;
  chartLoading = true;
  chartPeriod = periodKey;
  window.TK_chartPeriod = periodKey;
  setChartPeriodActive(periodKey);

  try {
    const body = await fetchChart(periodKey);
    const points = parseChartPoints(body);
    if (!points.length) {
      console.warn("[chart-data] no points for period", periodKey);
      return;
    }
    const model = buildChartPaths(points);
    if (model) applyChartPaths(model, points);
  } catch (err) {
    console.warn("[chart-data]", err);
  } finally {
    chartLoading = false;
  }
}

function bindChartPeriodButtons() {
  const nav = document.querySelector(".chart-periods");
  if (!nav) return;

  nav.addEventListener("click", (event) => {
    const btn = event.target.closest("[data-period]");
    if (!btn) return;
    event.preventDefault();
    event.stopPropagation();
    const period = btn.dataset.period;
    if (!period) return;
    refreshChart(period);
  });
}

document.addEventListener("DOMContentLoaded", () => {
  bindChartPeriodButtons();
});

window.TK_refreshChart = refreshChart;
window.TK_chartScrubbing = () => chartScrubbing;
