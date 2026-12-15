#!/usr/bin/env python3
"""Lightweight local HTTP server for Godot 4 Web exports."""

from __future__ import annotations

import argparse
import functools
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path


class GodotWebHandler(SimpleHTTPRequestHandler):
    extensions_map = {
        **SimpleHTTPRequestHandler.extensions_map,
        ".wasm": "application/wasm",
        ".pck": "application/octet-stream",
        ".js": "application/javascript",
    }

    def __init__(self, *args, enable_coop: bool = False, **kwargs):
        self._enable_coop = enable_coop
        super().__init__(*args, **kwargs)

    def end_headers(self) -> None:
        self.send_header("Cache-Control", "no-store")
        if self._enable_coop:
            self.send_header("Cross-Origin-Opener-Policy", "same-origin")
            self.send_header("Cross-Origin-Embedder-Policy", "require-corp")
        super().end_headers()


def main() -> None:
    parser = argparse.ArgumentParser(description="Serve Godot 4 Web export build.")
    parser.add_argument("--dir", default="build/web", help="Directory to serve (default: build/web)")
    parser.add_argument("--host", default="127.0.0.1", help="Bind host (default: 127.0.0.1)")
    parser.add_argument("--port", type=int, default=8080, help="Bind port (default: 8080)")
    parser.add_argument(
        "--coop",
        action="store_true",
        help="Add COOP/COEP headers (needed if Godot Web thread_support is enabled)",
    )
    args = parser.parse_args()

    serve_dir = Path(args.dir).resolve()
    if not serve_dir.is_dir():
        raise SystemExit(f"Build directory not found: {serve_dir} (run `make export-web` first)")

    handler = functools.partial(
        GodotWebHandler,
        directory=str(serve_dir),
        enable_coop=args.coop,
    )
    server = ThreadingHTTPServer((args.host, args.port), handler)
    print(f"Serving {serve_dir} at http://{args.host}:{args.port}/ (COOP/COEP={args.coop})")
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print("\nServer stopped.")


if __name__ == "__main__":
    main()
