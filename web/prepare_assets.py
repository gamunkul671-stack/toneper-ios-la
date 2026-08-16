#!/usr/bin/env python3
"""Generate web-ready PNG/SVG assets from Tonkeeper iOS source files."""

from __future__ import annotations

import json
import shutil
import struct
import sys
import zlib
from pathlib import Path

from ios_assets import (
    CRYPTO_ASSETS,
    SETTINGS_ICONS,
    TAB_ACTIVE_RGB,
    TAB_INACTIVE_RGB,
    TAB_LOTTIE,
    TAB_STATIC_ICONS,
    resolve_app_icon,
    resolve_crypto,
    resolve_gram_icon,
    resolve_icon,
    resolve_logo,
    resolve_lottie,
    resolve_settings_icon,
    resolve_ui_icon,
    resolve_wallet_icon,
)

ROOT = Path(__file__).resolve().parent
OUT = ROOT / "generated"


def _chunk(tag: bytes, data: bytes) -> bytes:
    block = tag + data
    return struct.pack(">I", len(data)) + block + struct.pack(">I", zlib.crc32(block) & 0xFFFFFFFF)


def _write_png_rgba(path: Path, width: int, height: int, rgba: bytes) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    row = bytearray()
    for y in range(height):
        row.append(0)
        offset = y * width * 4
        row.extend(rgba[offset : offset + width * 4])
    compressed = zlib.compress(bytes(row), 9)
    ihdr = struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)
    png = (
        b"\x89PNG\r\n\x1a\n"
        + _chunk(b"IHDR", ihdr)
        + _chunk(b"IDAT", compressed)
        + _chunk(b"IEND", b"")
    )
    path.write_bytes(png)


def _tint_pixmap(samples: bytes, width: int, height: int, rgb: tuple[int, int, int]) -> bytes:
    out = bytearray(width * height * 4)
    r, g, b = rgb
    for i in range(width * height):
        sr, sg, sb, sa = samples[i * 4], samples[i * 4 + 1], samples[i * 4 + 2], samples[i * 4 + 3]
        alpha = max(sa, sr, sg, sb)
        if alpha == 0:
            continue
        out[i * 4] = r
        out[i * 4 + 1] = g
        out[i * 4 + 2] = b
        out[i * 4 + 3] = alpha
    return bytes(out)


def convert_with_pymupdf(
    src: Path,
    dst_primary: Path,
    dst_secondary: Path,
    size: int = 56,
    primary_rgb: tuple[int, int, int] = (255, 255, 255),
    secondary_rgb: tuple[int, int, int] = (137, 148, 163),
) -> bool:
    try:
        import fitz  # type: ignore
    except ImportError:
        return False

    doc = fitz.open(str(src))
    page = doc[0]
    scale = size / 28.0
    pix = page.get_pixmap(matrix=fitz.Matrix(scale, scale), alpha=True)
    samples = pix.samples
    _write_png_rgba(
        dst_primary,
        pix.width,
        pix.height,
        _tint_pixmap(samples, pix.width, pix.height, primary_rgb),
    )
    _write_png_rgba(
        dst_secondary,
        pix.width,
        pix.height,
        _tint_pixmap(samples, pix.width, pix.height, secondary_rgb),
    )
    return True


def pdf_to_png(src: Path, dst: Path, size: int) -> bool:
    try:
        import fitz  # type: ignore
    except ImportError:
        return False

    doc = fitz.open(str(src))
    page = doc[0]
    scale = size / max(page.rect.width, page.rect.height, 1)
    pix = page.get_pixmap(matrix=fitz.Matrix(scale, scale), alpha=True)
    _write_png_rgba(dst, pix.width, pix.height, pix.samples)
    return True


def copy_svg(src: Path, dst: Path) -> None:
    dst.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(src, dst)


def copy_binary(src: Path, dst: Path) -> None:
    dst.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(src, dst)


def prepare_tab_icons() -> dict[str, str]:
    manifest: dict[str, str] = {}
    for key, name in TAB_STATIC_ICONS.items():
        src = resolve_icon(name)
        if not src:
            continue
        primary = OUT / "icons" / f"{key}.primary.png"
        secondary = OUT / "icons" / f"{key}.secondary.png"
        if src.suffix.lower() == ".svg":
            copy_svg(src, OUT / "icons" / f"{key}.svg")
            manifest[key] = f"/generated/icons/{key}.svg"
            continue
        if convert_with_pymupdf(
            src,
            primary,
            secondary,
            primary_rgb=TAB_ACTIVE_RGB,
            secondary_rgb=TAB_INACTIVE_RGB,
        ):
            manifest[f"{key}_primary"] = f"/generated/icons/{key}.primary.png"
            manifest[f"{key}_secondary"] = f"/generated/icons/{key}.secondary.png"
    return manifest


def prepare_icons() -> dict[str, str]:
    manifest: dict[str, str] = {}
    for key in ("scan", "history", "settings", "send", "receive", "swap", "stake"):
        src = resolve_wallet_icon(key)
        if not src:
            print(f"[prepare] missing source icon for {key}", file=sys.stderr)
            continue
        base = OUT / "icons" / key
        if src.suffix.lower() == ".svg":
            copy_svg(src, base.with_suffix(".svg"))
            manifest[key] = f"/generated/icons/{key}.svg"
            print(f"[prepare] copied {src.name} -> {key}.svg")
            continue
        primary = base.with_name(f"{key}.primary.png")
        secondary = base.with_name(f"{key}.secondary.png")
        if convert_with_pymupdf(src, primary, secondary):
            manifest[f"{key}_primary"] = f"/generated/icons/{key}.primary.png"
            manifest[f"{key}_secondary"] = f"/generated/icons/{key}.secondary.png"
            print(f"[prepare] converted {src.name} -> {key}.primary/secondary.png")
        else:
            copy_binary(src, base.with_suffix(src.suffix.lower()))
            manifest[key] = f"/generated/icons/{key}{src.suffix.lower()}"
            print(f"[prepare] copied {src.name} (install pymupdf for PNG conversion)")
    return manifest


def prepare_lottie() -> dict[str, str]:
    manifest: dict[str, str] = {}
    lottie_out = OUT / "lottie"
    lottie_out.mkdir(parents=True, exist_ok=True)
    for tab, filename in TAB_LOTTIE.items():
        src = resolve_lottie(filename)
        if not src:
            print(f"[prepare] missing lottie {filename}", file=sys.stderr)
            continue
        dst = lottie_out / filename
        shutil.copy2(src, dst)
        manifest[tab] = f"/generated/lottie/{filename}"
        print(f"[prepare] copied lottie {filename}")
    return manifest


def prepare_crypto() -> dict[str, str]:
    manifest: dict[str, str] = {}

    def write_crypto(symbol: str, src: Path) -> None:
        ext = src.suffix.lower()
        dst = OUT / "crypto" / f"{symbol}{ext}"
        copy_binary(src, dst)
        manifest[symbol] = f"/generated/crypto/{symbol}{ext}"
        print(f"[prepare] copied crypto {symbol}{ext}")

    for symbol in CRYPTO_ASSETS:
        if symbol == "GRAM":
            continue
        src = resolve_crypto(symbol)
        if not src:
            print(f"[prepare] missing crypto asset {symbol} (png likely gitignored)", file=sys.stderr)
            continue
        write_crypto(symbol, src)

    gram_src = resolve_gram_icon()
    if gram_src:
        write_crypto("GRAM", gram_src)
    else:
        print("[prepare] missing GRAM icon source", file=sys.stderr)

    return manifest


def prepare_tinted_icon(src: Path, dst: Path, rgb: tuple[int, int, int], size: int = 56) -> bool:
    try:
        import fitz  # type: ignore
    except ImportError:
        return False
    doc = fitz.open(str(src))
    page = doc[0]
    scale = size / 28.0
    pix = page.get_pixmap(matrix=fitz.Matrix(scale, scale), alpha=True)
    _write_png_rgba(dst, pix.width, pix.height, _tint_pixmap(pix.samples, pix.width, pix.height, rgb))
    return True


def prepare_settings_icons() -> dict[str, str]:
    manifest: dict[str, str] = {}
    accent = (69, 174, 245)
    muted = (137, 148, 163)
    for key in SETTINGS_ICONS:
        src = resolve_settings_icon(key)
        if not src:
            continue
        accent_dst = OUT / "icons" / "settings" / f"{key}.blue.png"
        muted_dst = OUT / "icons" / "settings" / f"{key}.muted.png"
        if prepare_tinted_icon(src, accent_dst, accent):
            manifest[f"{key}_blue"] = f"/generated/icons/settings/{key}.blue.png"
        if prepare_tinted_icon(src, muted_dst, muted):
            manifest[f"{key}_muted"] = f"/generated/icons/settings/{key}.muted.png"
        print(f"[prepare] settings icon {key}")
    return manifest


def prepare_ui_icons() -> dict[str, str]:
    manifest: dict[str, str] = {}
    variants = {
        "white": (255, 255, 255),
        "secondary": (137, 148, 163),
        "blue": (69, 174, 245),
    }
    for key in (
        "sliders",
        "chevron-left",
        "chevron-down",
        "xmark",
        "copy",
        "share",
        "qr-code",
        "donemark",
        "link-square",
        "plus-circle",
        "magnifying-glass",
    ):
        src = resolve_ui_icon(key)
        if not src:
            continue
        for variant, rgb in variants.items():
            dst = OUT / "icons" / "ui" / f"{key}.{variant}.png"
            if prepare_tinted_icon(src, dst, rgb, size=48 if key in ("sliders", "chevron-left", "chevron-down") else 56):
                manifest[f"{key}_{variant}"] = f"/generated/icons/ui/{key}.{variant}.png"
        print(f"[prepare] ui icon {key}")
    return manifest


def prepare_logo() -> dict[str, str]:
    manifest: dict[str, str] = {}
    src = resolve_logo()
    if not src:
        return manifest
    dst = OUT / "icons" / "logo-128.png"
    if src.suffix.lower() == ".pdf":
        if pdf_to_png(src, dst, size=128):
            manifest["logo"] = "/generated/icons/logo-128.png"
    else:
        copy_binary(src, dst)
        manifest["logo"] = "/generated/icons/logo-128.png"
    print(f"[prepare] logo from {src.name}")
    return manifest


def prepare_app_icons() -> dict[str, str]:
    manifest: dict[str, str] = {}
    src = resolve_app_icon()
    if not src:
        print("[prepare] missing app icon source", file=sys.stderr)
        return manifest
    icons_out = OUT / "icons"
    if src.suffix.lower() == ".pdf":
        for size, name in ((180, "apple-touch-icon.png"), (192, "icon-192.png"), (512, "icon-512.png")):
            dst = icons_out / name
            if pdf_to_png(src, dst, size=size):
                manifest[name] = f"/generated/icons/{name}"
        if not manifest:
            copy_binary(src, icons_out / "app-icon.pdf")
            manifest["app-icon"] = "/generated/icons/app-icon.pdf"
    else:
        copy_binary(src, icons_out / src.name)
        manifest["app-icon"] = f"/generated/icons/{src.name}"
    print(f"[prepare] app icon from {src}")
    return manifest


def prepare_tonapi_config() -> dict[str, str]:
    """Tonkeeper iOS: API.getRates + DefaultBootConfiguration mainnet hosts."""
    manifest: dict[str, str] = {}
    src = (
        IOS_ROOT
        / "LocalPackages/KeeperCore/Sources/KeeperCore/PackageResources/DefaultBootConfiguration.json"
    )
    if not src.is_file():
        print("[prepare] missing DefaultBootConfiguration.json", file=sys.stderr)
        return manifest

    boot = json.loads(src.read_text(encoding="utf-8"))
    mainnet = boot.get("mainnet", {})
    endpoint = mainnet.get("tonapiV2Endpoint", "https://keeper.tonapi.io").rstrip("/")
    api_key = mainnet.get("tonApiV2Key", "")
    config = {
        "endpoint": endpoint,
        "ratesTokens": ["GRAM", "USDT"],
        "ratesPath": "/v2/rates",
    }
    out_dir = OUT / "config"
    out_dir.mkdir(parents=True, exist_ok=True)
    (out_dir / "tonapi.public.json").write_text(
        json.dumps({"ratesTokens": config["ratesTokens"], "ratesPath": config["ratesPath"]}, indent=2),
        encoding="utf-8",
    )
    (out_dir / "tonapi.json").write_text(
        json.dumps({**config, "apiKey": api_key}, indent=2),
        encoding="utf-8",
    )
    manifest["tonapi_public"] = "/generated/config/tonapi.public.json"
    print(f"[prepare] tonapi config -> {endpoint}")
    return manifest


def prepare_user_assets() -> dict[str, str]:
    """Copy user-provided SVGs (not overwritten by iOS export)."""
    manifest: dict[str, str] = {}
    user_root = ROOT / "user-assets"
    for rel in ("crypto/GRAM.svg", "icons/battery.svg"):
        src = user_root / rel
        if not src.is_file():
            continue
        dst = OUT / rel
        copy_binary(src, dst)
        manifest[rel.replace("/", "_").replace(".", "_")] = f"/generated/{rel}"
        print(f"[prepare] user asset {rel}")
    return manifest


def main() -> None:
    if OUT.exists():
        shutil.rmtree(OUT)
    OUT.mkdir(parents=True, exist_ok=True)

    manifest = {
        "icons": prepare_icons(),
        "tabs": prepare_tab_icons(),
        "settings": prepare_settings_icons(),
        "ui": prepare_ui_icons(),
        "logo": prepare_logo(),
        "lottie": prepare_lottie(),
        "crypto": prepare_crypto(),
        "app": prepare_app_icons(),
        "user": prepare_user_assets(),
        "tonapi": prepare_tonapi_config(),
    }
    (OUT / "manifest.json").write_text(json.dumps(manifest, indent=2), encoding="utf-8")
    print(f"[prepare] done -> {OUT}")


if __name__ == "__main__":
    main()
