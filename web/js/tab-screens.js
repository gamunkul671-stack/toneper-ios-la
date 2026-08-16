/* Static seed data follows TradingAPI shelves and PopularAppsResponseData.
   iOS loads these images remotely through Kingfisher as well. */
const TK_TRADE_SHELVES = [
  ["Most traded", true, [
    ["UTYA", "-4.04%", "https://cache.tonapi.io/imgproxy/W_W-CXNANOFhdcQRNb-CE-OJ-ZHkEFv0cdWx3SPWFno/rs:fill:200:200:1/g:no/aHR0cHM6Ly94LXhveG94LmdpdGh1Yi5pby91dHlhLzI1Ni5wbmc.webp"],
    ["REDO", "-14.63%", "https://cache.tonapi.io/imgproxy/R-9iv8csp1jZ9ymWn4dvcnYC_z3seU2dCrDdU2whQn4/rs:fill:200:200:1/g:no/aHR0cHM6Ly9yYXcuZ2l0aHVidXNlcmNvbnRlbnQuY29tL1Jlc2lzdGFuY2UtRG9nL3Jlc2lzdGFuY2UtZG9nL21haW4vcmVzaXN0YW5jZS1kb2cud2VicA.webp"],
    ["GROYP", "+0.75%", "https://cache.tonapi.io/imgproxy/ERo4wE06pA_tMgYenWYCzMHg4edahM-emm_RIy8Bi_Q/rs:fill:200:200:1/g:no/aHR0cHM6Ly9pbWFnZTJ1cmwuY29tL2ltYWdlcy8xNzYzNzQwNDIwNTc0LWUyMWRjNmQyLTdiOTktNGFmNi1hNTQ1LTczZDk4ZmNiODk3ZC5qcGc.webp"],
    ["MAJOR", "+0.10%", "https://cache.tonapi.io/imgproxy/GK24g2FMJyJr7v24O2WX2rO02tsJ7_72ZqxlexuXmrc/rs:fill:200:200:1/g:no/aHR0cHM6Ly9tYWpvci5ib3QvaW1hZ2VzL3Rhc2tzL21ham9yX2xvZ28uc3Zn.webp"],
    ["NOT", "+1.14%", "https://cache.tonapi.io/imgproxy/4KCMNm34jZLXt0rqeFm4rH-BK4FoK76EVX9r0cCIGDg/rs:fill:200:200:1/g:no/aHR0cHM6Ly9jZG4uam9pbmNvbW11bml0eS54eXovY2xpY2tlci9ub3RfbG9nby5wbmc.webp"],
    ["MY", "+7.32%", "https://cache.tonapi.io/imgproxy/Qy038wCBKISofJ0hYMlj6COWma330cx3Ju1ZSPM2LRU/rs:fill:200:200:1/g:no/aHR0cHM6Ly9teXRvbndhbGxldC5pby9sb2dvLTI1Ni1ibHVlLnBuZw.webp"],
    ["STON", "-0.78%", "https://cache.tonapi.io/imgproxy/u6g-Eo01CQbP5ugIlzQUZEzM3DsU6ixZ7Z8wwJ2r_4g/rs:fill:200:200:1/g:no/aHR0cHM6Ly9zdGF0aWMuc3Rvbi5maS9sb2dvL3N0b25fc3ltYm9sLnBuZw.webp"],
    ["SP", "+0.83%", "https://cache.tonapi.io/imgproxy/1n6JgCgUl5OVenawa4IQnTuZCDwSxpB3gXkW_1kEdGc/rs:fill:200:200:1/g:no/aHR0cHM6Ly9zdGF0aWMueW91c3BhY2UuZGV2L3RvbmNvaW4uanBn.webp"],
  ]],
  ["Real world assets", false, [
    ["TSLAx", "+1.70%", "https://cache.tonapi.io/imgproxy/oGlozCcAx29tOO3hYwhcT6uuwKZRuV0eFvogFe827QM/rs:fill:200:200:1/g:no/aHR0cHM6Ly94c3RvY2tzLW1ldGFkYXRhLmJhY2tlZC5maS9sb2dvcy90b2tlbnMvVFNMQXgucG5n.webp"],
    ["NVDAx", "+2.04%", "https://cache.tonapi.io/imgproxy/6Fye4wVTuWz7I0W0Hb-iw2XjnNoRDAjiM-xn73d2X7g/rs:fill:200:200:1/g:no/aHR0cHM6Ly94c3RvY2tzLW1ldGFkYXRhLmJhY2tlZC5maS9sb2dvcy90b2tlbnMvTlZEQXgucG5n.webp"],
    ["GOOGLx", "+2.46%", "https://cache.tonapi.io/imgproxy/yV1toNbCsKMJwiUYJ694BgyX5AMyzvR2_rpk2l9kvA0/rs:fill:200:200:1/g:no/aHR0cHM6Ly94c3RvY2tzLW1ldGFkYXRhLmJhY2tlZC5maS9sb2dvcy90b2tlbnMvR09PR0x4LnBuZw.webp"],
    ["COINx", "+3.60%", "https://cache.tonapi.io/imgproxy/p8F-0hpoejaF1EPyeGpMX-KahfNkbrAbSU2oTOF0NlQ/rs:fill:200:200:1/g:no/aHR0cHM6Ly94c3RvY2tzLW1ldGFkYXRhLmJhY2tlZC5maS9sb2dvcy90b2tlbnMvQ09JTngucG5n.webp"],
  ]],
];

function tradeTile([symbol, change, image]) {
  const action = symbol === "GRAM" ? ' data-action="token-ton"' : "";
  return `<button class="trade-asset" type="button"${action}><img src="${image}" alt="" width="48" height="48"><span>${symbol}</span><em class="${change.startsWith("-") ? "negative" : ""}">${change}</em></button>`;
}

function mountTradeShelves() {
  const root = document.getElementById("trade-shelves");
  if (!root) return;
  root.innerHTML = TK_TRADE_SHELVES.map(([title, all, items]) =>
    `<section class="trade-shelf"><header><h2>${title}</h2>${all ? "<button type=\"button\">Show all</button>" : ""}</header><div class="trade-grid">${items.map(tradeTile).join("")}</div></section>`
  ).join("");
}

function appIcon(name, image) {
  return `<img class="browser-app-icon" src="${image}" alt="${name}" width="64" height="64">`;
}

function mountBrowserExplore() {
  const root = document.getElementById("browser-explore-content");
  if (!root) return;
  const apps = [
    ["Tokenstore", "https://tonkeeper.com/assets/apps/tokenstore_v2.png"],
    ["TonMobile", "https://tonkeeper.com/assets/apps/tonmobile2.png"],
    ["Bitrefill", "https://tonkeeper.com/assets/apps/bitrefill.png"],
    ["STON.fi", "https://tonkeeper.com/assets/apps/stonfi.png"],
    ["Storm Trade", "https://tonkeeper.com/assets/apps/stormtrade3.png"],
    ["swap.coffee", "https://tonkeeper.com/assets/apps/swapcoffee.png"],
    ["Upscale", "https://tonkeeper.com/assets/apps/upscale.png"],
  ];
  root.innerHTML = `
    <a class="browser-featured" href="https://polymarket.com" target="_blank" rel="noopener">
      <img class="browser-poster" src="https://tonkeeper.com/assets/apps/posters/polymarket.png" alt="">
      <span>${appIcon("Polymarket", "https://tonkeeper.com/assets/apps/polymarket.png")}<b>Polymarket</b><small>Predict who wins the World Cup semif...</small></span>
    </a>
    <a class="browser-ad" href="https://bitrefill.com" target="_blank" rel="noopener">${appIcon("Bitrefill", apps[2][1])}<span><b>Bitrefill</b><small>Gift cards with GRAM</small></span><strong>Open</strong></a>
    <div class="browser-apps-grid">${apps.slice(0, 3).map(([name, image]) => `<a class="browser-app" href="#" onclick="return false">${appIcon(name, image)}<span>${name}</span></a>`).join("")}</div>
    <header class="browser-category"><b>DeFi</b><button type="button">All</button></header>
    <div class="browser-apps-grid">${apps.slice(3).map(([name, image]) => `<a class="browser-app" href="#" onclick="return false">${appIcon(name, image)}<span>${name}</span></a>`).join("")}</div>`;
}

document.addEventListener("DOMContentLoaded", () => {
  mountTradeShelves();
  mountBrowserExplore();
});
