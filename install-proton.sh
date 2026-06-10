#!/usr/bin/env bash
set -euo pipefail

APP_ID="2909400"
GAME_NAME="FINAL FANTASY VII REBIRTH"
PROFILE="high-vram"
HOOK_ZIP=""
STEAM_ROOT="${STEAM_ROOT:-}"
GAME_DIR=""
CONFIG_ONLY="0"
SKIP_REGISTRY="0"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

usage() {
    cat <<'EOF'
Usage: ./install-proton.sh [options]

Options:
  --hook-zip PATH       FFVIIHook Rebirth zip downloaded from Nexus.
  --profile NAME        high-vram, balanced, or steam-deck. Default: high-vram.
  --steam-root PATH     Steam root folder. Auto-detected if omitted.
  --game-dir PATH       Game root folder. Auto-detected if omitted.
  --config-only         Install Engine.ini/Input.ini only.
  --skip-registry       Do not edit Proton user.reg.
  -h, --help            Show this help.

Examples:
  ./install-proton.sh --hook-zip "$HOME/Downloads/FFVIIHook Rebirth.zip"
  ./install-proton.sh --profile steam-deck --hook-zip "$HOME/Downloads/FFVIIHook Rebirth.zip"
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --hook-zip)
            HOOK_ZIP="${2:?Missing value for --hook-zip}"
            shift 2
            ;;
        --profile)
            PROFILE="${2:?Missing value for --profile}"
            shift 2
            ;;
        --steam-root)
            STEAM_ROOT="${2:?Missing value for --steam-root}"
            shift 2
            ;;
        --game-dir)
            GAME_DIR="${2:?Missing value for --game-dir}"
            shift 2
            ;;
        --config-only)
            CONFIG_ONLY="1"
            shift
            ;;
        --skip-registry)
            SKIP_REGISTRY="1"
            shift
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            echo "Unknown option: $1" >&2
            usage >&2
            exit 2
            ;;
    esac
done

PROFILE_FILE="${SCRIPT_DIR}/profiles/${PROFILE}/Engine.ini"
INPUT_FILE="${SCRIPT_DIR}/config/Input.ini"

if [[ ! -f "${PROFILE_FILE}" ]]; then
    echo "Profile not found: ${PROFILE}" >&2
    echo "Expected: ${PROFILE_FILE}" >&2
    exit 1
fi

if [[ ! -f "${INPUT_FILE}" ]]; then
    echo "Input config missing: ${INPUT_FILE}" >&2
    exit 1
fi

steam_roots() {
    if [[ -n "${STEAM_ROOT}" ]]; then
        printf '%s\n' "${STEAM_ROOT}"
    fi

    printf '%s\n' \
        "${HOME}/.steam/steam" \
        "${HOME}/.local/share/Steam" \
        "${HOME}/snap/steam/common/.local/share/Steam" \
        "${HOME}/.var/app/com.valvesoftware.Steam/.local/share/Steam"
}

library_paths_for_root() {
    local root="$1"
    local vdf="${root}/steamapps/libraryfolders.vdf"

    printf '%s\n' "${root}"

    if [[ -f "${vdf}" ]]; then
        awk '
            /"path"[[:space:]]+"/ {
                line=$0
                sub(/^.*"path"[[:space:]]+"/, "", line)
                sub(/".*$/, "", line)
                gsub(/\\\\/, "/", line)
                print line
            }
        ' "${vdf}"
    fi
}

find_game_dir() {
    if [[ -n "${GAME_DIR}" ]]; then
        printf '%s\n' "${GAME_DIR}"
        return
    fi

    local root library candidate
    while IFS= read -r root; do
        [[ -d "${root}" ]] || continue
        while IFS= read -r library; do
            candidate="${library}/steamapps/common/${GAME_NAME}"
            if [[ -d "${candidate}/End/Binaries/Win64" ]]; then
                printf '%s\n' "${candidate}"
                return
            fi
        done < <(library_paths_for_root "${root}")
    done < <(steam_roots)

    return 1
}

find_prefix() {
    local game_dir="$1"
    local root candidate

    while IFS= read -r root; do
        [[ -d "${root}" ]] || continue
        candidate="${root}/steamapps/compatdata/${APP_ID}/pfx"
        if [[ -d "${candidate}" ]]; then
            printf '%s\n' "${candidate}"
            return
        fi
    done < <(steam_roots)

    candidate="$(dirname "$(dirname "${game_dir}")")/compatdata/${APP_ID}/pfx"
    if [[ -d "${candidate}" ]]; then
        printf '%s\n' "${candidate}"
        return
    fi

    return 1
}

install_hook_dll() {
    local hook_zip="$1"
    local win64="$2"
    local temp_dir dll stamp

    if [[ ! -f "${hook_zip}" ]]; then
        echo "FFVIIHook archive not found: ${hook_zip}" >&2
        exit 1
    fi

    if ! command -v unzip >/dev/null 2>&1; then
        echo "unzip is required to extract FFVIIHook." >&2
        exit 1
    fi

    temp_dir="$(mktemp -d)"
    trap 'rm -rf "${temp_dir}"' RETURN
    unzip -q "${hook_zip}" -d "${temp_dir}"

    dll="$(find "${temp_dir}" -type f -iname 'xinput1_3.dll' | head -n 1)"
    if [[ -z "${dll}" ]]; then
        echo "Could not find xinput1_3.dll in FFVIIHook archive." >&2
        exit 1
    fi

    stamp="$(date +%Y%m%d-%H%M%S)"
    if [[ -f "${win64}/xinput1_3.dll" ]]; then
        cp -a "${win64}/xinput1_3.dll" "${win64}/xinput1_3.dll.backup-${stamp}"
    fi

    install -m 0644 "${dll}" "${win64}/xinput1_3.dll"
}

ensure_xinput_override() {
    local user_reg="$1"
    local temp_file

    if [[ ! -f "${user_reg}" ]]; then
        echo "Proton registry not found, skipping DLL override: ${user_reg}" >&2
        return
    fi

    cp -a "${user_reg}" "${user_reg}.corel-lod-fix.bak"
    temp_file="$(mktemp)"

    awk '
        BEGIN {
            in_section = 0
            inserted = 0
            saw_section = 0
        }
        /^\[Software\\\\Wine\\\\DllOverrides\]/ {
            saw_section = 1
            in_section = 1
            print
            next
        }
        /^\[/ {
            if (in_section && !inserted) {
                print "\"xinput1_3\"=\"native,builtin\""
                inserted = 1
            }
            in_section = 0
            print
            next
        }
        in_section && /^"xinput1_3"=/ {
            if (!inserted) {
                print "\"xinput1_3\"=\"native,builtin\""
                inserted = 1
            }
            next
        }
        { print }
        END {
            if (!inserted) {
                if (!saw_section) {
                    print ""
                    print "[Software\\\\Wine\\\\DllOverrides] 0"
                }
                print "\"xinput1_3\"=\"native,builtin\""
            }
        }
    ' "${user_reg}" > "${temp_file}"

    install -m 0644 "${temp_file}" "${user_reg}"
    rm -f "${temp_file}"
}

GAME_DIR="$(find_game_dir)" || {
    echo "Could not find ${GAME_NAME}. Pass --game-dir." >&2
    exit 1
}

GAME_WIN64="${GAME_DIR}/End/Binaries/Win64"
PREFIX="$(find_prefix "${GAME_DIR}")" || {
    echo "Could not find Proton prefix for app ${APP_ID}." >&2
    exit 1
}

CONFIG_DIR="${PREFIX}/drive_c/users/steamuser/Documents/My Games/${GAME_NAME}/Saved/Config/WindowsNoEditor"
BACKUP_DIR="${CONFIG_DIR}/_CorelLODFix_Backup_$(date +%Y%m%d-%H%M%S)"

mkdir -p "${CONFIG_DIR}" "${BACKUP_DIR}"
for file in Engine.ini Input.ini GameUserSettings.ini; do
    if [[ -f "${CONFIG_DIR}/${file}" ]]; then
        cp -a "${CONFIG_DIR}/${file}" "${BACKUP_DIR}/${file}"
    fi
done

install -m 0644 "${PROFILE_FILE}" "${CONFIG_DIR}/Engine.ini"
install -m 0644 "${INPUT_FILE}" "${CONFIG_DIR}/Input.ini"

if [[ "${CONFIG_ONLY}" != "1" ]]; then
    if [[ -n "${HOOK_ZIP}" ]]; then
        install_hook_dll "${HOOK_ZIP}" "${GAME_WIN64}"
    elif [[ ! -f "${GAME_WIN64}/xinput1_3.dll" ]]; then
        echo "WARNING: FFVIIHook is not installed. Pass --hook-zip or install xinput1_3.dll manually." >&2
    fi
fi

if [[ "${SKIP_REGISTRY}" != "1" ]]; then
    ensure_xinput_override "${PREFIX}/user.reg"
fi

cat <<EOF
Installed FFVII Rebirth Corel LOD Fix.

Profile:     ${PROFILE}
Game:        ${GAME_DIR}
Config:      ${CONFIG_DIR}
Backup:      ${BACKUP_DIR}
FFVIIHook:   ${GAME_WIN64}/xinput1_3.dll

If FFVIIHook does not load, set this Steam launch option:
WINEDLLOVERRIDES="xinput1_3=n,b" %command%

In-game verification:
1. Press P to open console.
2. Query: r.MassiveEnvironment.SimpleInstanceLODScale
EOF
