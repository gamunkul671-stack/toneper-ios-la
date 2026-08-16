(function () {
  const STORAGE_KEY = "tonkeeper_pwa_install_dismissed";
  const isIOS =
    /iPad|iPhone|iPod/.test(navigator.userAgent) ||
    (navigator.platform === "MacIntel" && navigator.maxTouchPoints > 1);
  const isStandalone =
    window.navigator.standalone === true ||
    window.matchMedia("(display-mode: standalone)").matches ||
    window.matchMedia("(display-mode: fullscreen)").matches;

  const banner = document.getElementById("iosInstall");
  const arrow = document.getElementById("iosArrow");

  if (isStandalone) {
    document.body.classList.add("standalone");
  }

  function showInstallHelp() {
    if (!banner) return;
    banner.classList.add("show");
    if (arrow) arrow.classList.add("show");
  }

  function dismissInstallHelp() {
    if (!banner) return;
    banner.classList.remove("show");
    if (arrow) arrow.classList.remove("show");
    try {
      localStorage.setItem(STORAGE_KEY, "1");
    } catch (e) {}
  }

  window.showInstallHelp = showInstallHelp;
  window.dismissInstallHelp = dismissInstallHelp;

  if ("serviceWorker" in navigator) {
    navigator.serviceWorker.getRegistrations().then((regs) => regs.forEach((r) => r.unregister()));
    if (window.caches) {
      caches.keys().then((keys) => keys.forEach((k) => caches.delete(k)));
    }
  }

  if (isIOS && !isStandalone) {
    let dismissed = false;
    try {
      dismissed = localStorage.getItem(STORAGE_KEY) === "1";
    } catch (e) {}
    if (!dismissed) {
      setTimeout(showInstallHelp, 800);
    }
  }
})();
