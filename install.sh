#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PLASMOID_ID="com.nour.volume"
TARGET_DIR="${HOME}/.local/share/plasma/plasmoids/${PLASMOID_ID}"

missing=()
command -v gcc >/dev/null 2>&1 || missing+=("gcc")
command -v make >/dev/null 2>&1 || missing+=("make")
command -v kpackagetool6 >/dev/null 2>&1 || missing+=("kpackagetool6")
[[ -f /usr/include/pulse/simple.h ]] || missing+=("pulseaudio-headers")
[[ -f /usr/include/fftw3.h ]] || missing+=("fftw3-headers")

has_ws=0
for d in /usr/lib64/qt6/qml/QtWebSockets /usr/lib/qt6/qml/QtWebSockets /usr/lib/x86_64-linux-gnu/qt6/qml/QtWebSockets; do
    if [[ -d "$d" ]]; then
        has_ws=1
        break
    fi
done
[[ "$has_ws" -eq 1 ]] || missing+=("qt6-websockets")

if [[ ${#missing[@]} -gt 0 ]]; then
    echo "Missing required dependencies: ${missing[*]}"
    echo ""
    if command -v dnf >/dev/null 2>&1; then
        echo "On Nobara / Fedora, install them with:"
        echo "  sudo dnf install gcc make pulseaudio-libs-devel fftw-devel qt6-qtwebsockets"
    elif command -v pacman >/dev/null 2>&1; then
        echo "On CachyOS / Arch, install them with:"
        echo "  sudo pacman -S base-devel pipewire-pulse fftw qt6-websockets"
    elif command -v apt >/dev/null 2>&1; then
        echo "On Debian / Ubuntu, install them with:"
        echo "  sudo apt install build-essential libpulse-dev libfftw3-dev qml6-module-qtwebsockets"
    fi
    exit 1
fi

echo "Building soundbars-audio daemon..."
make -C "${SCRIPT_DIR}/daemon"

if kpackagetool6 --type Plasma/Applet --show "${PLASMOID_ID}" >/dev/null 2>&1; then
    echo "Upgrading existing ${PLASMOID_ID} plasmoid..."
    kpackagetool6 --type Plasma/Applet --upgrade "${SCRIPT_DIR}"
else
    echo "Installing ${PLASMOID_ID} plasmoid..."
    kpackagetool6 --type Plasma/Applet --install "${SCRIPT_DIR}"
fi

if [[ -f "${TARGET_DIR}/contents/bin/soundbars-audio" ]]; then
    chmod +x "${TARGET_DIR}/contents/bin/soundbars-audio"
fi

echo ""
echo "Installed at: ${TARGET_DIR}"
echo "Next steps:"
echo "  1. If upgrading an active widget, reload Plasma:"
echo "       systemctl --user restart plasma-plasmashell.service"
echo "  2. Right-click Desktop -> Add or Manage Widgets -> search 'Nour Volume'"
