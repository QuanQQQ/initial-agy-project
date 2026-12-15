#!/usr/bin/env bash
set -euo pipefail

CI_MODE=0
if [[ "${1:-}" == "--ci" ]]; then
  CI_MODE=1
fi

GODOT_VERSION="4.8-stable"
GODOT_TEMPLATE_VERSION="4.8.stable"
GODOT_RELEASE_BASE="https://github.com/godotengine/godot/releases/download/${GODOT_VERSION}"

# Ensure ~/.bashrc runs in non-interactive shells (via BASH_ENV) and exports ~/.local/bin
mkdir -p "$HOME/.local/bin" "$HOME/.local/share/godot/export_templates"
touch "$HOME/.bashrc"
sed -i '/case \$- in/,/esac/d' "$HOME/.bashrc" 2>/dev/null || true
grep -qxF 'export PATH="$HOME/.local/bin:$PATH"' "$HOME/.bashrc" || echo 'export PATH="$HOME/.local/bin:$PATH"' >> "$HOME/.bashrc"
export PATH="$HOME/.local/bin:$PATH"
if [[ -n "${GITHUB_PATH:-}" ]]; then
  echo "$HOME/.local/bin" >> "$GITHUB_PATH"
fi

# 1. Install system libraries (Godot headless runtime) and optional asset processing tools
APT_PACKAGES=(
  ca-certificates
  curl
  unzip
  libfontconfig1
  libxcursor1
  libxinerama1
  libxrandr2
  libxi6
  libgl1
  libasound2t64
  libpulse0
)

if (( CI_MODE == 0 )); then
  APT_PACKAGES+=(
    ffmpeg
    imagemagick
    optipng
    pngquant
    sox
    libsox-fmt-all
  )
fi

MISSING_PACKAGES=()
for pkg in "${APT_PACKAGES[@]}"; do
  if ! dpkg -s "$pkg" >/dev/null 2>&1; then
    MISSING_PACKAGES+=("$pkg")
  fi
done

if (( ${#MISSING_PACKAGES[@]} > 0 )); then
  echo "Installing apt packages: ${MISSING_PACKAGES[*]}"
  sudo DEBIAN_FRONTEND=noninteractive apt-get update -qq
  sudo DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends "${MISSING_PACKAGES[@]}"
fi

# 2. Install Godot 4 CLI binary (Linux x86_64 / arm64)
ARCH="$(uname -m)"
case "$ARCH" in
  x86_64)  GODOT_ARCH="linux.x86_64" ;;
  aarch64) GODOT_ARCH="linux.arm64" ;;
  *)
    echo "Unsupported architecture: $ARCH" >&2
    exit 1
    ;;
esac

GODOT_BIN="$HOME/.local/bin/godot"
CURRENT_GODOT_VERSION=""
if [[ -x "$GODOT_BIN" ]]; then
  CURRENT_GODOT_VERSION="$("$GODOT_BIN" --headless --version 2>/dev/null || true)"
fi

if [[ "$CURRENT_GODOT_VERSION" != "${GODOT_TEMPLATE_VERSION}."* ]]; then
  echo "Installing Godot ${GODOT_VERSION} (${GODOT_ARCH})..."
  TMP_DIR="$(mktemp -d)"
  trap 'rm -rf "$TMP_DIR"' EXIT
  GODOT_ARCHIVE="Godot_v${GODOT_VERSION}_${GODOT_ARCH}.zip"
  curl -fsSL "${GODOT_RELEASE_BASE}/${GODOT_ARCHIVE}" -o "${TMP_DIR}/${GODOT_ARCHIVE}"
  unzip -q -o "${TMP_DIR}/${GODOT_ARCHIVE}" -d "$TMP_DIR"
  mv -f "${TMP_DIR}/Godot_v${GODOT_VERSION}_${GODOT_ARCH}" "$GODOT_BIN"
  chmod +x "$GODOT_BIN"
  rm -rf "$TMP_DIR"
  trap - EXIT
fi

# 3. Install Godot Web export templates via HTTP Range requests (avoids downloading the full 1.35 GB archive)
TEMPLATE_DIR="$HOME/.local/share/godot/export_templates/${GODOT_TEMPLATE_VERSION}"
mkdir -p "$TEMPLATE_DIR"

REQUIRED_TEMPLATES=(
  "version.txt"
  "icudt_godot.dat"
  "web_debug.zip"
  "web_release.zip"
  "web_nothreads_debug.zip"
  "web_nothreads_release.zip"
  "web_dlink_debug.zip"
  "web_dlink_release.zip"
  "web_dlink_nothreads_debug.zip"
  "web_dlink_nothreads_release.zip"
)

NEED_TEMPLATES=0
for tpl in "${REQUIRED_TEMPLATES[@]}"; do
  if [[ ! -s "${TEMPLATE_DIR}/${tpl}" ]]; then
    NEED_TEMPLATES=1
    break
  fi
done

if (( NEED_TEMPLATES == 1 )); then
  echo "Downloading Godot ${GODOT_VERSION} Web export templates..."
  GODOT_TPZ_URL="${GODOT_RELEASE_BASE}/Godot_v${GODOT_VERSION}_export_templates.tpz" \
  TEMPLATE_DIR="$TEMPLATE_DIR" \
  python3 -u - <<'PYEOF'
import io
import os
import urllib.request
import zipfile


class BufferedHTTPRangeFile(io.IOBase):
    def __init__(self, url: str, chunk_size: int = 16 * 1024 * 1024):
        req = urllib.request.Request(url, method="HEAD")
        with urllib.request.urlopen(req) as resp:
            self.url = resp.geturl()
            self.size = int(resp.headers["Content-Length"])
        self.pos = 0
        self.chunk_size = chunk_size
        self.buf = b""
        self.buf_start = 0
        self.fetch_cap = None

    def readable(self) -> bool:
        return True

    def seekable(self) -> bool:
        return True

    def seek(self, offset: int, whence: int = io.SEEK_SET) -> int:
        if whence == io.SEEK_SET:
            self.pos = offset
        elif whence == io.SEEK_CUR:
            self.pos += offset
        elif whence == io.SEEK_END:
            self.pos = self.size + offset
        return self.pos

    def tell(self) -> int:
        return self.pos

    def read(self, size: int = -1) -> bytes:
        if self.pos >= self.size or size == 0:
            return b""
        if size < 0:
            size = self.size - self.pos
        end_needed = min(self.pos + size, self.size)
        if not (self.buf_start <= self.pos and end_needed <= self.buf_start + len(self.buf)):
            cap = self.fetch_cap if (self.fetch_cap and self.fetch_cap >= end_needed) else self.size
            fetch_end = min(max(end_needed, self.pos + self.chunk_size), cap)
            req = urllib.request.Request(
                self.url,
                headers={"Range": f"bytes={self.pos}-{fetch_end - 1}"},
            )
            with urllib.request.urlopen(req) as resp:
                self.buf = resp.read()
            self.buf_start = self.pos
        start = self.pos - self.buf_start
        data = self.buf[start : start + (end_needed - self.pos)]
        self.pos += len(data)
        return data


url = os.environ["GODOT_TPZ_URL"]
dest_dir = os.environ["TEMPLATE_DIR"]
os.makedirs(dest_dir, exist_ok=True)

rf = BufferedHTTPRangeFile(url)
with zipfile.ZipFile(rf) as zf:
    for info in zf.infolist():
        name = os.path.basename(info.filename)
        if not (name == "version.txt" or name == "icudt_godot.dat" or name.startswith("web_")):
            continue
        out_path = os.path.join(dest_dir, name)
        if os.path.exists(out_path) and os.path.getsize(out_path) == info.file_size and info.file_size > 0:
            continue
        print(f"Fetching {name} ({info.compress_size / 1024 / 1024:.2f} MB)...")
        rf.fetch_cap = min(rf.size, info.header_offset + info.compress_size + 4096)
        data = zf.read(info)
        tmp_path = out_path + ".tmp"
        with open(tmp_path, "wb") as dst:
            dst.write(data)
        os.replace(tmp_path, out_path)
PYEOF
fi

# 4. Install GDScript linter/formatter (gdtoolkit)
if ! command -v gdlint >/dev/null 2>&1 || ! command -v gdformat >/dev/null 2>&1; then
  echo "Installing gdtoolkit..."
  if command -v uv >/dev/null 2>&1; then
    uv tool install --force gdtoolkit
  elif command -v pipx >/dev/null 2>&1; then
    pipx install --force gdtoolkit
  else
    python3 -m pip install --quiet --upgrade gdtoolkit
  fi
fi

# 5. Install Pillow for programmatic sprite/texture processing (dev mode)
if (( CI_MODE == 0 )) && ! python3 -c "import PIL" >/dev/null 2>&1; then
  echo "Installing Pillow..."
  python3 -m pip install --quiet --upgrade pillow
fi

# 6. Install project GUT test addon when present in repository
if [[ -f "scripts/tools/install_gut.sh" ]]; then
  bash scripts/tools/install_gut.sh
fi

# 7. Verify installed tools
echo "Godot environment ready:"
echo "  godot:       $(godot --headless --version)"
echo "  gdlint:      $(gdlint --version)"
echo "  gdformat:    $(gdformat --version)"
if (( CI_MODE == 0 )); then
  echo "  ffmpeg:      $(ffmpeg -version | head -n 1)"
  echo "  imagemagick: $(convert -version | head -n 1)"
  echo "  optipng:     $(optipng -version | head -n 1)"
  echo "  pngquant:    $(pngquant --version)"
  echo "  sox:         $(sox --version)"
  echo "  pillow:      $(python3 -c 'import PIL; print(PIL.__version__)')"
fi
echo "  templates:   ${TEMPLATE_DIR}"
