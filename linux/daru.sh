#!/usr/bin/env bash
# Daru Launcher v1.0.1 - Linux Runner (Proton / Wine)
# Bloodborne x GTA 6 Edition (isolated from Windows AMER; no AMER shader cache import on Linux).
set -euo pipefail

DARU_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CFG_FILE="${DARU_ROOT}/daru-linux.conf"

# Defaults (tuned from RTX 3050 Ti 4 GB / RTX 3050 6 GB logs; default uses bin/larp.exe)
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
GTX_MODE="0"
GTX_CARD="1650"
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
GTX_MODE="${GTX_MODE}"
GTX_CARD="${GTX_CARD}"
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
    else
        cat > "${ini_file}" <<'EOF'
# Managed by Daru Launcher Linux (8 GB+ Preset)
texture_detail = full
object_detail_distance = 0.75
grass_lod = 0.75
motion_blur = off
directional_shadow_quality = medium
local_shadow_quality = medium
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
            FRAME_GENERATOR="$([ "${GTX_MODE}" = "1" ] && echo "fsr" || echo "xess")"
            REFLEX="boost"
            FPS_CAP="60"
            CONSOLE="series-s"
            write_settings_ini
            save_config
            echo "Applied 4 GB VRAM preset (Series S, 1280x720, scale 0.58, texture 1 level down)."
            ;;
        6gb)
            VRAM_PRESET="6gb"
            RESOLUTION="1280x720"
            UPSCALER_SCALE="0.667"
            DLSS_PRESET="K"
            FRAME_GEN="2x"
            FRAME_GENERATOR="$([ "${GTX_MODE}" = "1" ] && echo "fsr" || echo "xess")"
            REFLEX="boost"
            FPS_CAP="60"
            CONSOLE="series-s"
            write_settings_ini
            save_config
            echo "Applied 6 GB VRAM preset (Series S, 1280x720, scale 0.667, texture full)."
            ;;
        8gb)
            VRAM_PRESET="8gb"
            RESOLUTION="1600x900"
            UPSCALER_SCALE="0.667"
            DLSS_PRESET="E"
            FRAME_GEN="2x"
            FRAME_GENERATOR="$([ "${GTX_MODE}" = "1" ] && echo "fsr" || echo "xess")"
            REFLEX="boost"
            FPS_CAP="60"
            CONSOLE="series-s"
            write_settings_ini
            save_config
            echo "Applied 8 GB+ VRAM preset (Series S, 1600x900, scale 0.667, texture full)."
            ;;
        *)
            echo "Usage: $0 preset <4gb|6gb|8gb>" >&2
            exit 1
            ;;
    esac
}

set_gtx() {
    local card="${1:-}"
    local vram="${2:-}"
    case "${card}" in
        off|0|disable)
            GTX_MODE="0"
            UPSCALER="dlss"
            DLSS_PRESET="K"
            FRAME_GENERATOR="xess"
            REFLEX="boost"
            save_config
            echo "GTX Mode OFF: reverted to default bin/larp.exe."
            return 0
            ;;
        1650|1650s|1660|1050|1060|1070|1080)
            GTX_MODE="1"
            GTX_CARD="${card}"
            if [ -z "${vram}" ]; then
                case "${card}" in
                    1660) vram="6gb" ;;
                    1070|1080) vram="8gb" ;;
                    *) vram="4gb" ;;
                esac
            fi
            UPSCALER="fsr"
            DLSS_PRESET="Default"
            FRAME_GEN="2x"
            FRAME_GENERATOR="fsr"
            REFLEX="off"
            apply_preset "${vram}"
            echo "GTX Mode ON (${GTX_CARD}, ${VRAM_PRESET}) -> bin/legacy/larp-legacy.exe + FSR."
            ;;
        *)
            echo "Usage: $0 gtx <off|1650|1650s|1660|1050|1060|1070|1080> [4gb|6gb|8gb]" >&2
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
    local cache_dir="${DARU_ROOT}/cache"
    local sr_dir="${DARU_ROOT}/bin/shader-replace"

    if [ "${GTX_MODE}" = "1" ]; then
        larp_exe="${DARU_ROOT}/bin/legacy/larp-legacy.exe"
        cache_dir="${DARU_ROOT}/cache/legacy"
        sr_dir="${DARU_ROOT}/bin/legacy/shader-replace"
        if [ ! -f "${larp_exe}" ]; then
            echo "Missing ${larp_exe} (GTX Mode). Run '$0 gtx off' to use default bin/larp.exe, or extract Daru Win64 bin/ folder." >&2
            exit 1
        fi
        case "${GTX_CARD}" in
            1050|1060|1070|1080)
                if [ ! -f "${DARU_ROOT}/bin/legacy/meshemu/d3d12.dll" ]; then
                    echo "Missing bin/legacy/meshemu/d3d12.dll for GTX ${GTX_CARD}." >&2
                    exit 1
                fi
                cp -f "${DARU_ROOT}/bin/legacy/meshemu/d3d12.dll" "${DARU_ROOT}/bin/legacy/d3d12.dll"
                ;;
            *)
                rm -f "${DARU_ROOT}/bin/legacy/d3d12.dll"
                ;;
        esac
    elif [ ! -f "${larp_exe}" ]; then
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

    mkdir -p "${cache_dir}" "${DARU_ROOT}/data" "${DARU_ROOT}/logs" "${WINEPREFIX}"
    export LARP_GAME_DIR="${GAME_DIR}"
    export LARP_CACHE_DIR="${cache_dir}"
    export LARP_DATA_DIR="${DARU_ROOT}/data"
    export LARP_DLSS_PATH="${DARU_ROOT}/bin/dlss"
    export LARP_FSR_PATH="${DARU_ROOT}/bin/fsr"
    export LARP_XESS_PATH="${DARU_ROOT}/bin/xess"
    export LARP_STREAMLINE_DIR="${DARU_ROOT}/bin/streamline"
    export LARP_SDL_PATH="${DARU_ROOT}/bin"
    if [ -d "${sr_dir}" ]; then
        export LARP_SHADER_REPLACE="${sr_dir}"
    fi

    export LARP_RESOLUTION="${RESOLUTION}"
    export LARP_UPSCALER="${UPSCALER}"
    export LARP_UPSCALER_SCALE="${UPSCALER_SCALE}"
    if [ "${UPSCALER}" = "dlss" ] && [ "${DLSS_PRESET}" != "Default" ]; then
        export LARP_DLSS_PRESET="${DLSS_PRESET}"
    fi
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
    export LARP_TIER_A_TUNE="1"
    export LARP_UI_HALF="1"
    if [ "${GTX_MODE}" = "1" ]; then
        export LARP_ALLOW_NO_RT="1"
        export LARP_RT_MISS="1"
        export LARP_AMBIENT="0.65"
        export LARP_AMBIENT_MOST="2.0"
        export LARP_AMBIENT_CALM="0.70"
        export LARP_AMBIENT_ONCE="0"
        export LARP_AMBIENT_ASIDE="1"
        export LARP_RAYMISS_KEEP="0"
        export LARP_SKIP_PIPELINES="f22a76fcb967ee59,b58eb3ca6ee46427,f607780aa8e502d0,3592426e3e9142d8,6d7fe7745ab9c6d8"
        export LARP_AMBIENT_SPECULAR="0.25,0"
        export LARP_AMBIENT_SPECULAR_BOUND="1"
        export LARP_AMBIENT_REFLECTION="0.35"
        export LARP_AMBIENT_CHROMA_SCRUB="1"
        export LARP_AMBIENT_AIR="0.8"
    fi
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

    if [ "${precompile}" = "1" ]; then
        export LARP_PRELOAD="1"
    fi

    echo "Launching Daru v1.0.1 via ${run_bin} (bin=$(basename "${larp_exe}"), ${VRAM_PRESET}, ${RESOLUTION}, ${UPSCALER} ${UPSCALER_SCALE}, ${FRAME_GENERATOR} ${FRAME_GEN})..."
    if [[ "${run_bin}" == */proton ]]; then
        export STEAM_COMPAT_DATA_PATH="${WINEPREFIX}"
        export STEAM_COMPAT_CLIENT_INSTALL_PATH="${STEAM_COMPAT_CLIENT_INSTALL_PATH:-${HOME}/.local/share/Steam}"
        exec "${run_bin}" run "${larp_exe}" run "${GAME_DIR}/game_scarlett_master.exe" --console "${CONSOLE}" --execute
    else
        export WINEPREFIX
        exec "${run_bin}" "${larp_exe}" run "${GAME_DIR}/game_scarlett_master.exe" --console "${CONSOLE}" --execute
    fi
}

menu_cli() {
    echo "=== Daru Launcher v1.0.1 (Linux / Proton-Wine) ==="
    echo "Runtime: $([ "${GTX_MODE}" = "1" ] && echo "bin/legacy/larp-legacy.exe (GTX ${GTX_CARD})" || echo "bin/larp.exe (Default)")"
    echo "1) Play (${VRAM_PRESET}, ${RESOLUTION})"
    echo "2) Precompile Shaders"
    echo "3) Apply 4 GB VRAM Preset"
    echo "4) Apply 6 GB VRAM Preset"
    echo "5) Set Game Directory"
    echo "6) Import Saves (VODKA / larp)"
    echo "7) Toggle Mouse Fix (Input=${CONTROLS}, Camera=${MOUSE_CAMERA})"
    echo "8) Set Reflex (Current=${REFLEX})"
    echo "9) Configure Optional GTX Cards Mode (Current=$([ "${GTX_MODE}" = "1" ] && echo "${GTX_CARD}/${VRAM_PRESET}" || echo "OFF"))"
    echo "0) Quit"
    read -r -p "Select [0-9]: " choice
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
        9)
            read -r -p "GTX Card (off / 1650 / 1650s / 1660 / 1050 / 1060 / 1070 / 1080): " gcard
            if [ "${gcard}" = "off" ]; then
                set_gtx off
            else
                read -r -p "VRAM (4gb / 6gb / 8gb): " gvram
                set_gtx "${gcard}" "${gvram}"
            fi
            ;;
        *) exit 0 ;;
    esac
}

case "${1:-menu}" in
    play) launch_game 0 ;;
    preload) launch_game 1 ;;
    preset) apply_preset "${2:-}" ;;
    gtx) set_gtx "${2:-}" "${3:-}" ;;
    set-game) GAME_DIR="${2:-}"; save_config; echo "GAME_DIR=${GAME_DIR}" ;;
    set-res) RESOLUTION="${2:-1280x720}"; save_config; echo "RESOLUTION=${RESOLUTION}" ;;
    set-reflex) REFLEX="${2:-boost}"; save_config; echo "REFLEX=${REFLEX}" ;;
    set-mouse) CONTROLS="${2:-mnk}"; MOUSE_CAMERA="${3:-direct}"; save_config; echo "CONTROLS=${CONTROLS} MOUSE_CAMERA=${MOUSE_CAMERA}" ;;
    import-saves) import_saves "${2:-}" ;;
    menu) menu_cli ;;
    *)
        echo "Usage: $0 [menu|play|preload|preset <4gb|6gb|8gb>|gtx <off|1650|1650s|1660|1050|1060|1070|1080> [4gb|6gb|8gb]|set-game <dir>|set-res <WxH>|set-reflex <off|on|boost>|set-mouse <auto|mnk|pad> <direct|stick>|import-saves <dir>]"
        exit 1
        ;;
esac
