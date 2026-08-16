"""Resolve Tonkeeper iOS source assets for the web PWA."""

from __future__ import annotations

import json
from pathlib import Path

IOS_ROOT = Path(__file__).resolve().parent.parent
TKUIKIT = IOS_ROOT / "LocalPackages/TKUIKit/TKUIKit/Sources/TKUIKit/Resources"
ICONS_28 = TKUIKIT / "Assets.xcassets/Icons/28"
ICONS_16 = TKUIKIT / "Assets.xcassets/Icons/16"
LOTTIE_DIR = TKUIKIT / "Lottie"
TONKEEPER_RES = IOS_ROOT / "Tonkeeper/Resources"
CRYPTO_DIR = TONKEEPER_RES / "Assets.xcassets/Images/CryptoAssets"
APP_ICON_DIR = TONKEEPER_RES / "Assets.xcassets/AppIcon.appiconset"
LOGO_DIR = TONKEEPER_RES / "Assets.xcassets/ic-logo-128.imageset"

WALLET_ICONS = {
    "scan": "ic-qr-viewfinder-thin-28",
    "history": "ic-clock-outline-28",
    "history_fallback": "ic-clock-28",
    "settings": "ic-gear-outline-28",
    "send": "ic-arrow-up-outline-28",
    "receive": "ic-arrow-down-outline-28",
    "swap": "ic-swap-horizontal-outline-28",
    "stake": "ic-staking-outline-28",
}

TAB_LOTTIE = {
    "wallet": "wallet_tab_bar_item_lottie.json",
    "trade": "trade_tab_bar_item_lottie.json",
    "browser": "browser_tab_bar_item_lottie.json",
    "collectibles": "collectibles_tab_bar_item_lottie.json",
}

TAB_STATIC_ICONS = {
    "wallet": "ic-wallet-28",
    "trade": "ic-trade-28",
    "browser": "ic-explore-28",
    "collectibles": "ic-purchases-28",
}

SETTINGS_ICONS = {
    "key": "ic-key-28",
    "notification": "ic-notification-28",
    "wallet": "ic-wallet-28",
    "battery": "ic-battery-28",
    "apps": "ic-apps-28",
    "lock": "ic-lock-28",
    "question": "ic-question-28",
    "telegram": "ic-telegram-28",
    "message": "ic-message-bubble-28",
    "star": "ic-star-28",
    "trash": "ic-trash-bin-28",
    "doc": "ic-doc-28",
    "door": "ic-door-28",
}

UI_ICONS = {
    "sliders": ("16", "ic-sliders-16"),
    "chevron-left": ("16", "ic-chevron-left-16"),
    "chevron-down": ("16", "ic-chevron-down-16"),
    "xmark": ("28", "ic-xmark-28"),
    "copy": ("28", "ic-copy-28"),
    "share": ("16", "ic-share-16"),
    "qr-code": ("28", "ic-qr-code-28"),
    "donemark": ("28", "ic-donemark-otline-28"),
    "link-square": ("28", "ic-link-square-28"),
    "plus-circle": ("28", "ic-plus-circle-28"),
    "magnifying-glass": ("28", "ic-magnifying-glass-28"),
}

CRYPTO_ASSETS = {
    "TON": "TON.imageset",
    "USDT": "USDT.imageset",
    "GRAM": "TON.imageset",
}

TAB_ACTIVE_RGB = (69, 174, 245)
TAB_INACTIVE_RGB = (137, 148, 163)


def _read_imageset_file(imageset_dir: Path) -> Path | None:
    contents = imageset_dir / "Contents.json"
    if contents.is_file():
        data = json.loads(contents.read_text(encoding="utf-8"))
        for item in data.get("images", []):
            filename = item.get("filename")
            if filename:
                candidate = imageset_dir / filename
                if candidate.is_file():
                    return candidate
    for ext in (".pdf", ".svg", ".png", ".jpg", ".jpeg", ".webp"):
        for path in sorted(imageset_dir.glob(f"*{ext}")):
            return path
    return None


def resolve_icon(name: str, size: str = "28") -> Path | None:
    base = ICONS_16 if size == "16" else ICONS_28
    imageset = base / f"{name}.imageset"
    if not imageset.is_dir():
        return None
    return _read_imageset_file(imageset)


def resolve_wallet_icon(key: str) -> Path | None:
    primary = WALLET_ICONS.get(key)
    if not primary:
        return None
    found = resolve_icon(primary)
    if found:
        return found
    fallback_key = f"{key}_fallback"
    fallback = WALLET_ICONS.get(fallback_key)
    if fallback:
        return resolve_icon(fallback)
    return None


def resolve_ui_icon(key: str) -> Path | None:
    spec = UI_ICONS.get(key)
    if not spec:
        return None
    size, name = spec
    return resolve_icon(name, size=size)


def resolve_settings_icon(key: str) -> Path | None:
    name = SETTINGS_ICONS.get(key)
    if not name:
        return None
    return resolve_icon(name)


def resolve_lottie(name: str) -> Path | None:
    path = LOTTIE_DIR / name
    return path if path.is_file() else None


def resolve_crypto(symbol: str) -> Path | None:
    folder_name = CRYPTO_ASSETS.get(symbol)
    if not folder_name:
        return None
    imageset = CRYPTO_DIR / folder_name
    if not imageset.is_dir():
        return None
    return _read_imageset_file(imageset)


def resolve_app_icon() -> Path | None:
    for candidate in (
        _read_imageset_file(APP_ICON_DIR) if APP_ICON_DIR.is_dir() else None,
        _read_imageset_file(LOGO_DIR) if LOGO_DIR.is_dir() else None,
        TONKEEPER_RES / "Assets.xcassets/ic-logo-128.imageset/ic-logo-128.pdf",
    ):
        if candidate and candidate.is_file():
            return candidate
    return None


def resolve_logo() -> Path | None:
    return _read_imageset_file(LOGO_DIR) if LOGO_DIR.is_dir() else None


def resolve_gram_icon() -> Path | None:
    vector_dir = TKUIKIT / "Assets.xcassets/Icons/Vector"
    for name in ("gram", "gram_symbol", "ic-gram"):
        imageset = vector_dir / f"{name}.imageset"
        if imageset.is_dir():
            found = _read_imageset_file(imageset)
            if found:
                return found
    ton = resolve_crypto("TON")
    return ton
