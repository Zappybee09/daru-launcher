#!/usr/bin/env bash
# Daru Launcher v1.0.0 - Linux Runner (Proton / Wine)
# Bloodborne x GTA 6 Edition (isolated from Windows AMER; no AMER shader cache import on Linux).
set -euo pipefail

DARU_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CFG_FILE="${DARU_ROOT}/daru-linux.conf"

# Defaults (tuned from RTX 3050 Ti 4 GB / RTX 3050 6 GB logs)
VRAM_PRESET="4gb"
RESOLUTION="1280x720"
UPSCALER="dlss"
UPSCALER_SCALE="0.58"
DLSS_PRESET="K"
FRAME_GEN="2x"
FRAME_GENERATOR="xess"
REFLEX="boost"
REFLEX2="0"
FPS_CAP="60"
CONSOLE="series-s"
CONTROLS="auto"
MOUSE_CAMERA="direct"
MAP_MOUSE="full"
GAME_DIR=""
RUNNER=""
WINEPREFIX="${DARU_ROOT}/prefix"

if [ -f "${CFG_FILE}" ]; then
    # shellcheck disable=SC1090
    source "${CFG_FILE}"
fi

save_config() {
    cat > "${CFG_FILE}" <<EOF
VRAM_PRESET="${VRAM_PRESET}"
RESOLUTION="${RESOLUTION}"
UPSCALER="${UPSCALER}"
UPSCALER_SCALE="${UPSCALER_SCALE}"
DLSS_PRESET="${DLSS_PRESET}"
FRAME_GEN="${FRAME_GEN}"
FRAME_GENERATOR="${FRAME_GENERATOR}"
REFLEX="${REFLEX}"
REFLEX2="${REFLEX2}"
FPS_CAP="${FPS_CAP}"
CONSOLE="${CONSOLE}"
CONTROLS="${CONTROLS}"
MOUSE_CAMERA="${MOUSE_CAMERA}"
MAP_MOUSE="${MAP_MOUSE}"
GAME_DIR="${GAME_DIR}"
RUNNER="${RUNNER}"
WINEPREFIX="${WINEPREFIX}"
EOF
}

write_settings_ini() {
    local ini_dir="${DARU_ROOT}/data/7952987A"
    local ini_file="${ini_dir}/settings.ini"
    mkdir -p "${ini_dir}"
    if [ "${VRAM_PRESET}" = "4gb" ]; then
        cat > "${ini_file}" <<'EOF'
# Managed by Daru Launcher Linux (4 GB Preset)
texture_detail = 1 level down
object_detail_distance = 0.5
grass_lod = 0.5
motion_blur = off
directional_shadow_quality = low
local_shadow_quality = low
global_illumination_quality = medium
volumetrics_quality = low
bvh_quality = low
rt_directional_shadows = low
rt_local_shadows = low
rt_lod_light_shadows = off
EOF
    elif [ "${VRAM_PRESET}" = "6gb" ]; then
        cat > "${ini_file}" <<'EOF'
# Managed by Daru Launcher Linux (6 GB Preset)
texture_detail = full
object_detail_distance = 0.5
grass_lod = 0.5
motion_blur = off
directional_shadow_quality = medium
local_shadow_quality = low
global_illumination_quality = medium
volumetrics_quality = low
bvh_quality = low
rt_directional_shadows = low
rt_local_shadows = low
rt_lod_light_shadows = off
EOF
    fi
}

apply_preset() {
    case "${1}" in
        4gb)
            VRAM_PRESET="4gb"
            RESOLUTION="1280x720"
            UPSCALER_SCALE="0.58"
            DLSS_PRESET="K"
            FRAME_GEN="2x"
            FRAME_GENERATOR="xess"
            REFLEX="boost"
            FPS_CAP="60"
            CONSOLE="series-s"
            write_settings_ini
            save_config
            echo "Applied 4 GB VRAM preset (Series S, 1280x720, scale 0.58, DLSS K, GI medium, texture 1 level down)."
            ;;
        6gb)
            VRAM_PRESET="6gb"
            RESOLUTION="1280x720"
            UPSCALER_SCALE="0.667"
            DLSS_PRESET="K"
            FRAME_GEN="2x"
            FRAME_GENERATOR="xess"
            REFLEX="boost"
            FPS_CAP="60"
            CONSOLE="series-s"
            write_settings_ini
            save_config
            echo "Applied 6 GB VRAM preset (Series S, 1280x720, scale 0.667, texture full)."
            ;;
        *)
            echo "Usage: $0 preset <4gb|6gb>" >&2
            exit 1
            ;;
    esac
}

find_runner() {
    if [ -n "${RUNNER}" ] && [ -x "${RUNNER}" ]; then
        echo "${RUNNER}"
        return 0
    fi
    local candidate
    for candidate in \
        "${HOME}/.steam/steam/compatibilitytools.d"/*/proton \
        "${HOME}/.local/share/Steam/compatibilitytools.d"/*/proton \
        "${HOME}/.local/share/Steam/steamapps/common/Proton - Experimental/proton" \
        "${HOME}/.local/share/Steam/steamapps/common"/Proton*/proton; do
        if [ -x "${candidate}" ]; then
            echo "${candidate}"
            return 0
        fi
    done
    if command -v wine64 >/dev/null 2>&1; then
        command -v wine64
        return 0
    fi
    if command -v wine >/dev/null 2>&1; then
        command -v wine
        return 0
    fi
    return 1
}

import_saves() {
    local src="${1:-}"
    if [ -z "${src}" ] || [ ! -d "${src}" ]; then
        echo "Usage: $0 import-saves <folder containing 7952987A/saves or saves>" >&2
        exit 1
    fi
    local found=""
    for c in "${src}/data/7952987A/saves" "${src}/7952987A/saves" "${src}/saves" "${src}"; do
        if [ -d "${c}" ] && [ -n "$(ls -A "${c}" 2>/dev/null || true)" ]; then
            found="${c}"
            break
        fi
    done
    if [ -z "${found}" ]; then
        echo "No save files found in: ${src}" >&2
        exit 1
    fi
    local dst="${DARU_ROOT}/data/7952987A/saves"
    if [ -d "${dst}" ] && [ -n "$(ls -A "${dst}" 2>/dev/null || true)" ]; then
        local bak="${DARU_ROOT}/data/7952987A/saves.before-import-$(date +%Y%m%d-%H%M%S).bak"
        cp -a "${dst}" "${bak}"
        echo "Backed up existing saves to: ${bak}"
    fi
    mkdir -p "${dst}"
    cp -a "${found}/." "${dst}/"
    echo "Imported saves from: ${found} -> ${dst}"
}

launch_game() {
    local precompile="${1:-0}"
    local larp_exe="${DARU_ROOT}/bin/larp.exe"
    if [ ! -f "${larp_exe}" ]; then
        echo "Missing ${larp_exe}. Extract Daru release bin/ folder into ${DARU_ROOT}/bin/." >&2
        exit 1
    fi
    if [ -z "${GAME_DIR}" ] || [ ! -f "${GAME_DIR}/game_scarlett_master.exe" ]; then
        echo "GAME_DIR missing or invalid. Set it with: $0 set-game /path/to/game" >&2
        exit 1
    fi
    local run_bin
    if ! run_bin="$(find_runner)"; then
        echo "No Proton or Wine found. Install Proton-GE / Steam Proton or Wine 9+." >&2
        exit 1
    fi

    mkdir -p "${DARU_ROOT}/cache" "${DARU_ROOT}/data" "${DARU_ROOT}/logs" "${WINEPREFIX}"
    export LARP_GAME_DIR="${GAME_DIR}"
    export LARP_CACHE_DIR="${DARU_ROOT}/cache"
    export LARP_DATA_DIR="${DARU_ROOT}/data"
    export LARP_DLSS_PATH="${DARU_ROOT}/bin/dlss"
    export LARP_FSR_PATH="${DARU_ROOT}/bin/fsr"
    export LARP_XESS_PATH="${DARU_ROOT}/bin/xess"
    export LARP_STREAMLINE_DIR="${DARU_ROOT}/bin/streamline"
    export LARP_SDL_PATH="${DARU_ROOT}/bin"
    if [ -d "${DARU_ROOT}/bin/shader-replace" ]; then
        export LARP_SHADER_REPLACE="${DARU_ROOT}/bin/shader-replace"
    fi

    export LARP_RESOLUTION="${RESOLUTION}"
    export LARP_UPSCALER="${UPSCALER}"
    export LARP_UPSCALER_SCALE="${UPSCALER_SCALE}"
    export LARP_DLSS_PRESET="${DLSS_PRESET}"
    export LARP_FRAME_RATE="${FPS_CAP}"
    export LARP_FRAME_GENERATION="${FRAME_GEN}"
    export LARP_FRAME_GENERATOR="${FRAME_GENERATOR}"
    export LARP_REFLEX="${REFLEX}"
    export LARP_FG_TURN_RESET="8"
    export LARP_FORCE_AF="8"
    export LARP_SHARPENING="0.4"
    export LARP_CONTROLS="${CONTROLS}"
    export LARP_MOUSE_CAMERA="${MOUSE_CAMERA}"
    export LARP_TITLE_WATCHDOG="0"
    export LARP_DRIVER_CACHE_QUIET="1"
    export LARP_ASYNC_RESIDENT="1"
    export LARP_KEEP_WORLD_LOAD="1"
    if [ "${MAP_MOUSE}" = "wheel" ] || [ "${MAP_MOUSE}" = "0" ]; then
        export LARP_MAP_MOUSE="${MAP_MOUSE}"
    fi
    if [ "${REFLEX2}" = "1" ]; then
        export LARP_REFLEX2="1"
    fi
    if [ "${FRAME_GENERATOR}" = "xess" ]; then
        export LARP_XESS_FG="${FRAME_GEN%x}"
        export LARP_MFG_UNLOCKER="0"
    fi
    if [ "${VRAM_PRESET}" = "4gb" ]; then
        export LARP_TIER_A_TUNE="1"
        export LARP_UI_HALF="1"
    elif [ "${VRAM_PRESET}" = "6gb" ]; then
        export LARP_TIER_A_TUNE="1"
        export LARP_UI_HALF="1"
    fi

    local extra_args=()
    if [ "${precompile}" = "1" ]; then
        export LARP_PRELOAD="1"
        extra_args+=("--preload")
    fi

    echo "Launching Daru v1.0.0 via ${run_bin} (${VRAM_PRESET}, ${RESOLUTION}, ${UPSCALER} ${UPSCALER_SCALE}, ${FRAME_GENERATOR} ${FRAME_GEN})..."
    if [[ "${run_bin}" == */proton ]]; then
        export STEAM_COMPAT_DATA_PATH="${WINEPREFIX}"
        export STEAM_COMPAT_CLIENT_INSTALL_PATH="${STEAM_COMPAT_CLIENT_INSTALL_PATH:-${HOME}/.local/share/Steam}"
        exec "${run_bin}" run "${larp_exe}" run "${GAME_DIR}/game_scarlett_master.exe" --console "${CONSOLE}" --execute "${extra_args[@]}"
    else
        export WINEPREFIX
        exec "${run_bin}" "${larp_exe}" run "${GAME_DIR}/game_scarlett_master.exe" --console "${CONSOLE}" --execute "${extra_args[@]}"
    fi
}

menu_cli() {
    echo "=== Daru Launcher v1.0.0 (Linux / Proton-Wine) ==="
    echo "Note: AMER shader cache import is disabled on Linux (AMER is Windows-only)."
    echo "1) Play (${VRAM_PRESET}, ${RESOLUTION})"
    echo "2) Precompile Shaders"
    echo "3) Apply 4 GB VRAM Preset"
    echo "4) Apply 6 GB VRAM Preset"
    echo "5) Set Game Directory"
    echo "6) Import Saves (VODKA / larp)"
    echo "7) Toggle Mouse Fix (Input=${CONTROLS}, Camera=${MOUSE_CAMERA})"
    echo "8) Set Reflex (Current=${REFLEX})"
    echo "9) Quit"
    read -r -p "Select [1-9]: " choice
    case "${choice}" in
        1) launch_game 0 ;;
        2) launch_game 1 ;;
        3) apply_preset 4gb ;;
        4) apply_preset 6gb ;;
        5) read -r -p "Game folder path: " GAME_DIR; save_config ;;
        6) read -r -p "Saves/VODKA folder path: " sdir; import_saves "${sdir}" ;;
        7)
            CONTROLS=$([ "${CONTROLS}" = "mnk" ] && echo "auto" || echo "mnk")
            MOUSE_CAMERA=$([ "${MOUSE_CAMERA}" = "direct" ] && echo "stick" || echo "direct")
            save_config
            echo "Mouse updated: LARP_CONTROLS=${CONTROLS}, LARP_MOUSE_CAMERA=${MOUSE_CAMERA}"
            ;;
        8)
            read -r -p "Reflex (off/on/boost): " REFLEX
            save_config
            ;;
        *) exit 0 ;;
    esac
}

case "${1:-menu}" in
    play) launch_game 0 ;;
    preload) launch_game 1 ;;
    preset) apply_preset "${2:-}" ;;
    set-game) GAME_DIR="${2:-}"; save_config; echo "GAME_DIR=${GAME_DIR}" ;;
    set-res) RESOLUTION="${2:-1280x720}"; save_config; echo "RESOLUTION=${RESOLUTION}" ;;
    set-reflex) REFLEX="${2:-boost}"; save_config; echo "REFLEX=${REFLEX}" ;;
    set-mouse) CONTROLS="${2:-mnk}"; MOUSE_CAMERA="${3:-direct}"; save_config; echo "CONTROLS=${CONTROLS} MOUSE_CAMERA=${MOUSE_CAMERA}" ;;
    import-saves) import_saves "${2:-}" ;;
    menu) menu_cli ;;
    *)
        echo "Usage: $0 [menu|play|preload|preset <4gb|6gb>|set-game <dir>|set-res <WxH>|set-reflex <off|on|boost>|set-mouse <auto|mnk|pad> <direct|stick>|import-saves <dir>]"
        exit 1
        ;;
esac
