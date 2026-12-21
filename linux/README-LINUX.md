# Daru Launcher v1.0.1 — Linux (Proton / Wine)

- **How `daru-linux.tar.gz` works:** Extract `daru-linux.tar.gz` into the same folder where you extracted `DaruLauncher-v1.0.1-Win64.zip`'s `bin/` directory (`bin/larp.exe`, `bin/legacy/larp-legacy.exe`, etc.).
- **AMER shader cache import is intentionally excluded on Linux** because AMER is Windows-only. Use `./linux/daru.sh preload` once to build native Linux/Proton driver shaders cleanly.
- **Quick Start:**
  ```bash
  chmod +x linux/daru.sh
  ./linux/daru.sh set-game "/path/to/game"
  ./linux/daru.sh preset 4gb   # or: 6gb, 8gb
  ./linux/daru.sh preload
  ./linux/daru.sh play
  ```
- **Optional GTX Cards Mode (`bin/legacy/larp-legacy.exe` + `meshemu`):**
  Default always runs `bin/larp.exe`. If you own a GTX 16xx / 10xx card:
  ```bash
  ./linux/daru.sh gtx 1650 4gb   # or: 1650s / 1660 / 1050 / 1060 / 1070 / 1080 + 4gb|6gb|8gb
  ./linux/daru.sh gtx off        # switch back to default bin/larp.exe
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
