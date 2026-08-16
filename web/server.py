#!/usr/bin/env python3
"""Serve Tonkeeper web PWA with assets generated from ios-main sources."""

from __future__ import annotations

import argparse
import http.server
import json
import socketserver
import subprocess
import sys
import urllib.error
import urllib.parse
import urllib.request
import webbrowser
from pathlib import Path

ROOT = Path(__file__).resolve().parent
GENERATED = ROOT / "generated"
TONAPI_CONFIG = GENERATED / "config" / "tonapi.json"


def load_tonapi_config() -> dict:
    if not TONAPI_CONFIG.is_file():
        return {}
    return json.loads(TONAPI_CONFIG.read_text(encoding="utf-8"))


def proxy_tonapi(handler: http.server.SimpleHTTPRequestHandler, parsed: urllib.parse.ParseResult) -> None:
    config = load_tonapi_config()
    endpoint = (config.get("endpoint") or "https://keeper.tonapi.io").rstrip("/")
    api_key = config.get("apiKey") or ""
    rel = parsed.path.removeprefix("/api/tonapi")
    url = f"{endpoint}{rel}"
    if parsed.query:
        url = f"{url}?{parsed.query}"

    req = urllib.request.Request(url, method="GET")
    if api_key:
        req.add_header("Authorization", f"Bearer {api_key}")

    try:
        with urllib.request.urlopen(req, timeout=20) as resp:
            body = resp.read()
            handler.send_response(resp.status)
            handler.send_header("Content-Type", resp.headers.get("Content-Type", "application/json"))
            handler.send_header("Cache-Control", "no-store")
            handler.end_headers()
            handler.wfile.write(body)
    except urllib.error.HTTPError as err:
        payload = err.read()
        handler.send_response(err.code)
        handler.send_header("Content-Type", err.headers.get("Content-Type", "application/json"))
        handler.end_headers()
        handler.wfile.write(payload)
    except Exception as exc:
        msg = json.dumps({"error": str(exc)}).encode("utf-8")
        handler.send_response(502)
        handler.send_header("Content-Type", "application/json")
        handler.end_headers()
        handler.wfile.write(msg)


class Handler(http.server.SimpleHTTPRequestHandler):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=str(ROOT), **kwargs)

    def do_GET(self) -> None:
        parsed = urllib.parse.urlparse(self.path)
        if parsed.path.startswith("/api/tonapi/"):
            proxy_tonapi(self, parsed)
            return
        super().do_GET()

    def translate_path(self, path: str) -> str:
        parsed = urllib.parse.urlparse(path)
        if parsed.path.startswith("/generated/"):
            rel = parsed.path.removeprefix("/generated/")
            target = GENERATED / rel
            if target.is_file():
                return str(target)
        return super().translate_path(path)

    def end_headers(self) -> None:
        if self.path.startswith("/generated/"):
            self.send_header("Cache-Control", "public, max-age=3600")
        else:
            self.send_header("Cache-Control", "no-cache")
        super().end_headers()

    def log_message(self, fmt: str, *args) -> None:
        print(f"[tonkeeper-web] {self.address_string()} {fmt % args}")


def ensure_generated() -> None:
    manifest = GENERATED / "manifest.json"
    tonapi_public = GENERATED / "config" / "tonapi.public.json"
    tonapi = GENERATED / "config" / "tonapi.json"
    if manifest.is_file() and tonapi_public.is_file() and tonapi.is_file():
        return

    bootstrap = ROOT / "bootstrap_minimal.py"
    if bootstrap.is_file():
        print("[tonkeeper-web] bootstrapping minimal generated assets...")
        subprocess.run([sys.executable, str(bootstrap)], cwd=ROOT, check=True)
        if manifest.is_file() and tonapi_public.is_file() and tonapi.is_file():
            return

    prepare = ROOT / "prepare_assets.py"
    print("[tonkeeper-web] generating assets from ios-main sources...")
    subprocess.run([sys.executable, str(prepare)], cwd=ROOT, check=True)


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--host", default="0.0.0.0")
    parser.add_argument("--port", type=int, default=8080)
    parser.add_argument("--no-browser", action="store_true")
    parser.add_argument("--skip-prepare", action="store_true")
    args = parser.parse_args()

    if not args.skip_prepare:
        ensure_generated()

    manifest_path = GENERATED / "manifest.json"
    if manifest_path.is_file():
        manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
        missing = [k for k, v in manifest.get("icons", {}).items() if not v]
        if missing:
            print(f"[tonkeeper-web] warning: missing icons {missing}")

    if not TONAPI_CONFIG.is_file():
        print("[tonkeeper-web] warning: missing generated/config/tonapi.json — run prepare_assets.py")

    with socketserver.TCPServer((args.host, args.port), Handler) as server:
        url = f"http://127.0.0.1:{args.port}/"
        print(f"[tonkeeper-web] Local:  {url}")
        print(f"[tonkeeper-web] iPhone: http://<your-pc-ip>:{args.port}/")
        print("[tonkeeper-web] TonAPI proxy: /api/tonapi/* -> keeper.tonapi.io (from ios-main config)")
        if not args.no_browser:
            webbrowser.open(url)
        server.serve_forever()


if __name__ == "__main__":
    main()
