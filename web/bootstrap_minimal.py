#!/usr/bin/env python3
"""Create minimal generated assets when full prepare_assets.py cannot run."""

from __future__ import annotations

import json
import shutil
import struct
import sys
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parent
IOS_ROOT = ROOT.parent
OUT = ROOT / "generated"
CONFIG_DIR = OUT / "config"
ICONS_DIR = OUT / "icons"


def _chunk(tag: bytes, data: bytes) -> bytes:
    block = tag + data
    return struct.pack(">I", len(data)) + block + struct.pack(">I", zlib.crc32(block) & 0xFFFFFFFF)


def write_png(path: Path, width: int, height: int, rgba: bytes) -> None:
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


def blue_icon_rgba(size: int) -> bytes:
    rgba = bytearray(size * size * 4)
    cx, cy = size / 2, size / 2
    radius = size * 0.42
    for y in range(size):
        for x in range(size):
            i = (y * size + x) * 4
            dist = ((x - cx) ** 2 + (y - cy) ** 2) ** 0.5
            if dist <= radius:
                rgba[i] = 48
                rgba[i + 1] = 174
                rgba[i + 2] = 245
                rgba[i + 3] = 255
    return bytes(rgba)


def write_tonapi_config() -> None:
    boot_path = (
        ROOT.parent
        / "LocalPackages/KeeperCore/Sources/KeeperCore/PackageResources/DefaultBootConfiguration.json"
    )
    endpoint = "https://keeper.tonapi.io"
    api_key = ""
    if boot_path.is_file():
        boot = json.loads(boot_path.read_text(encoding="utf-8"))
        mainnet = boot.get("mainnet", {})
        endpoint = mainnet.get("tonapiV2Endpoint", endpoint).rstrip("/")
        api_key = mainnet.get("tonApiV2Key", "")

    CONFIG_DIR.mkdir(parents=True, exist_ok=True)
    public = {"ratesTokens": ["GRAM", "USDT"], "ratesPath": "/v2/rates"}
    (CONFIG_DIR / "tonapi.public.json").write_text(json.dumps(public, indent=2), encoding="utf-8")
    (CONFIG_DIR / "tonapi.json").write_text(
        json.dumps({**public, "endpoint": endpoint, "apiKey": api_key}, indent=2),
        encoding="utf-8",
    )
    print(f"[bootstrap] tonapi -> {endpoint}")


def write_icons() -> None:
    for size, name in ((180, "apple-touch-icon.png"), (192, "icon-192.png"), (512, "icon-512.png")):
        rgba = blue_icon_rgba(size)
        write_png(ICONS_DIR / name, size, size, rgba)
    write_png(ICONS_DIR / "logo-128.png", 128, 128, blue_icon_rgba(128))
    print("[bootstrap] placeholder icons")


def write_manifest() -> None:
    manifest = {
        "icons": {
            "icon-192.png": "/generated/icons/icon-192.png",
            "icon-512.png": "/generated/icons/icon-512.png",
            "apple-touch-icon.png": "/generated/icons/apple-touch-icon.png",
        },
        "tonapi": "/generated/config/tonapi.public.json",
    }
    (OUT / "manifest.json").write_text(json.dumps(manifest, indent=2), encoding="utf-8")


def copy_emoji_list() -> None:
    src = IOS_ROOT / "LocalPackages/TKCore/Sources/TKCore/Resources/emoji_list.json"
    dst = OUT / "emoji_list.json"
    if not src.is_file():
        print("[bootstrap] missing emoji_list.json source", file=sys.stderr)
        return
    shutil.copy2(src, dst)
    print(f"[bootstrap] emoji_list -> {dst}")


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    write_tonapi_config()
    write_icons()
    copy_emoji_list()
    write_manifest()
    print(f"[bootstrap] done -> {OUT}")


if __name__ == "__main__":
    main()
