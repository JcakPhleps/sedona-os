#!/usr/bin/env bash
# Fast dev-run of Sedona TV on a real Linux box (e.g. Linux Mint on the Intel
# MacBook). Runs the launcher as a normal windowed program straight from this
# repo — no ISO build, no install. Edit files, re-run, done.
#
#   ./linux-dev.sh            # run the launcher (menu)
#   ./linux-dev.sh setup      # run the WiFi/Bluetooth wizard on its own
#   ./linux-dev.sh store      # run the App Store on its own
#   ./linux-dev.sh --no-deps  # skip the apt install step (after first run)
#
# The launcher opens full-screen; press the Super/Windows key or Alt+Tab to get
# back to your desktop, or pick Power Off / use the window's close shortcut.
set -euo pipefail
cd "$(dirname "$0")"
ROOT="$PWD/rootfs"

# The launcher spawns these helpers directly, so they must be executable. The
# install hook chmods them in the built image; do the same here for dev runs
# (a fresh git clone can land without the exec bit).
chmod +x "$ROOT"/opt/sedona/bin/sedona-* 2>/dev/null || true

WHICH="${1:-launcher}"
DEPS=1
for a in "$@"; do [ "$a" = "--no-deps" ] && DEPS=0; done

if [ "$DEPS" = "1" ]; then
    echo ">> Installing dependencies (needs sudo; one time)…"
    sudo apt-get update -qq || true
    sudo apt-get install -y \
        python3 python3-gi python3-gi-cairo python3-cairo gir1.2-gtk-3.0 \
        python3-evdev adwaita-icon-theme \
        firefox-esr vlc network-manager bluez rfkill 2>/dev/null \
      || sudo apt-get install -y \
        python3 python3-gi python3-gi-cairo python3-cairo gir1.2-gtk-3.0 \
        python3-evdev adwaita-icon-theme \
        firefox vlc network-manager bluez rfkill || true
fi

# Dev mode: Power/Restart tiles just quit instead of shutting down THIS PC.
export SEDONA_DEV=1
export SEDONA_CATALOG="$ROOT/etc/sedona/catalog.json"
export SEDONA_TARGETS="$ROOT/etc/sedona/targets.json"
export SEDONA_STORE="$ROOT/etc/sedona/store.json"
export SEDONA_LOGOS="$ROOT/opt/sedona/assets/logos"
export SEDONA_STORE_BIN="$ROOT/opt/sedona/bin/sedona-store"
export SEDONA_SETUP_BIN="$ROOT/opt/sedona/bin/sedona-setup"

case "$WHICH" in
    setup) BIN=sedona-setup ;;
    store) BIN=sedona-store ;;
    *)     BIN=sedona-shell ;;
esac

echo ">> Running $BIN  —  press Ctrl+Q or Alt+F4 in the window to exit (or Ctrl+C here)"
exec python3 "$ROOT/opt/sedona/bin/$BIN"
