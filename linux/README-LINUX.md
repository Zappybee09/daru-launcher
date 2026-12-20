# Daru Launcher v1.0.0 — Linux (Proton / Wine)

- **AMER shader cache import is intentionally excluded on Linux** because AMER is Windows-only. Use `./linux/daru.sh preload` once to build native Linux/Proton driver shaders cleanly.
- **Quick Start:**
  ```bash
  chmod +x linux/daru.sh
  ./linux/daru.sh set-game "/path/to/game"
  ./linux/daru.sh preset 4gb   # or: 6gb
  ./linux/daru.sh preload
  ./linux/daru.sh play
  ```
- **Mouse Fix (AMER #56 / #50):**
  ```bash
  ./linux/daru.sh set-mouse mnk direct   # forces MnK if a pad/Steam Input steals focus
  ./linux/daru.sh set-mouse mnk stick    # fallback if FPS drops below 10 FPS on stock larp.exe
  ```
- **Import Saves (VODKA / larp):**
  ```bash
  ./linux/daru.sh import-saves "/path/to/vodka-or-larp-folder"
  ```
  Existing saves in `data/7952987A/saves` are automatically backed up first.
- **Low & 16:10 Resolutions:** `./linux/daru.sh set-res 640x368` (or `800x448`, `848x480`, `1280x800`, `1600x900`, `1280x720`, etc.; custom `larp.exe` build required for sizes outside upstream's original 7).
- **Reflex / Reflex 2:** `./linux/daru.sh set-reflex boost` sets standard Reflex (`off`/`on`/`boost`). Reflex 2 Frame Warp (`nvngx_latewarp.dll`) is not publicly hosted by NVIDIA and is not yet hooked in `larp.exe` (AMER #52 / #38).
