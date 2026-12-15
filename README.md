# Initial AGY Game (Godot 4.8 Web Starter)

A headless-friendly **Godot 4.8 (GDScript)** 2D game starter configured for:
- **Single-threaded Web (HTML5/WASM) export** (`GL Compatibility` renderer)
- **Automated unit & scene testing** via [GUT](https://github.com/bitwes/Gut) (`v9.7.1`)
- **GDScript linting & formatting** via `gdtoolkit` (`gdlint`, `gdformat`)
- **Offscreen screenshot verification** via `xvfb-run` + Mesa software OpenGL
- **GitHub Actions CI & GitHub Pages auto-deployment**

## Controls (Starter Arena)
- **WASD / Arrow Keys** (or **Click & Drag**): Move ship
- **Space**: Dash
- **R**: Reset round (preserves best score)

## Quick Commands

```bash
make check         # Run lint, format-check, GUT tests, and Web export
make test          # Install GUT if needed and run headless GUT test suite
make lint          # Run gdlint on scripts/ and tests/
make format        # Format GDScript files with gdformat
make export-web    # Export release Web build to build/web/
make serve         # Serve build/web/ locally at http://127.0.0.1:8080/
make screenshot    # Render scenes/main.tscn offscreen to screenshots/preview.png
```

## Enabling GitHub Pages Auto-Deploy

The workflow in `.github/workflows/ci-and-deploy.yml` builds, tests, and publishes `build/web/` automatically on pushes to the default branch. To activate the live URL once:

1. Open your repository on GitHub → **Settings** → **Pages**.
2. Under **Build and deployment → Source**, choose **GitHub Actions**.
3. Push a commit (or manually trigger **CI & Deploy Web Build** in the **Actions** tab).

## Project Structure

- `project.godot` / `export_presets.cfg`: Godot 4.8 GL Compatibility & Web export configuration
- `scenes/main.tscn`: Playable starter arena scene and HUD
- `scripts/game_state.gd`: Pure scoring, bounds clamping, and spawn logic
- `scripts/player.gd` / `scripts/star_pickup.gd` / `scripts/main.gd`: Gameplay controllers
- `scripts/tools/`: GUT installer, local Web preview server, and offscreen screenshot tool
- `tests/`: GUT unit and scene integration tests
- `.agents/`: Cloud environment setup config (`environment.json` & `setup-godot.sh`)
