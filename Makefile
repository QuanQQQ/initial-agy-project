.PHONY: help install-gut lint format format-check import test export-web serve screenshot check clean

GODOT ?= godot
WEB_OUT ?= build/web/index.html
SCREENSHOT_OUT ?= screenshots/preview.png
PORT ?= 8080
GD_DIRS := scripts tests

help:
	@echo "Available targets:"
	@echo "  make install-gut   - Install pinned GUT test addon into addons/gut/"
	@echo "  make lint          - Run gdlint on scripts/ and tests/"
	@echo "  make format        - Format GDScript files with gdformat"
	@echo "  make format-check  - Verify GDScript formatting without modifying files"
	@echo "  make import        - Refresh Godot headless asset & class cache"
	@echo "  make test          - Run GUT unit & scene tests headlessly"
	@echo "  make export-web    - Export release Web (HTML5/WASM) build to build/web/"
	@echo "  make serve         - Serve build/web/ locally on PORT=$(PORT)"
	@echo "  make screenshot    - Render scene offscreen via Xvfb + software OpenGL"
	@echo "  make check         - Run lint, format-check, test, and export-web"
	@echo "  make clean         - Remove build/ and screenshots/"

install-gut:
	@bash scripts/tools/install_gut.sh

lint:
	gdlint $(GD_DIRS)

format:
	gdformat $(GD_DIRS)

format-check:
	gdformat --check $(GD_DIRS)

import: install-gut
	$(GODOT) --headless --path . --import

test: import
	$(GODOT) --headless --path . -s addons/gut/gut_cmdln.gd -gexit

export-web: import
	@mkdir -p "$(dir $(WEB_OUT))"
	@touch build/.gdignore
	$(GODOT) --headless --path . --export-release "Web" "$(WEB_OUT)"

serve:
	python3 scripts/tools/serve_web.py --dir "$(dir $(WEB_OUT))" --port "$(PORT)"

screenshot: import
	@mkdir -p "$(dir $(SCREENSHOT_OUT))"
	@touch screenshots/.gdignore
	LIBGL_ALWAYS_SOFTWARE=1 xvfb-run -a -s "-screen 0 1280x720x24" \
		$(GODOT) --rendering-driver opengl3 --audio-driver Dummy --windowed --resolution 1280x720 \
		--path . --script res://scripts/tools/capture_screenshot.gd -- "$(SCREENSHOT_OUT)"

check: lint format-check test export-web

clean:
	rm -rf build screenshots
