#!/usr/bin/env bash
# Preview the Sedona TV launcher on your Mac.
#
# The launcher is now a NATIVE GTK app (not a web page), so previewing it needs
# GTK + PyGObject. If you have them (brew install pygobject3 gtk+3), this runs
# the real launcher against the repo's files. If not, it tells you how, and you
# can always preview by booting the ISO in QEMU/UTM.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)/rootfs"

if python3 -c 'import gi; gi.require_version("Gtk","3.0")' 2>/dev/null; then
    echo ">> Running the native GTK launcher (close the window to stop)."
    SEDONA_CATALOG="$ROOT/etc/sedona/catalog.json" \
    SEDONA_TARGETS="$ROOT/etc/sedona/targets.json" \
    SEDONA_LOGOS="$ROOT/opt/sedona/assets/logos" \
    SEDONA_SETUP_BIN="$ROOT/opt/sedona/bin/sedona-setup" \
        python3 "$ROOT/opt/sedona/bin/sedona-shell"
else
    cat <<'EOF'
The Sedona launcher is now native GTK, which needs PyGObject to preview on a Mac.

To preview on the Mac:
    brew install pygobject3 gtk+3 adwaita-icon-theme
    ./preview.sh

Or preview the real thing by booting the ISO:
    ./build.sh            # builds out/sedona-tv-<arch>.iso
    then run it in UTM/QEMU (see UTM.md).
EOF
    exit 1
fi
