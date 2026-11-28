#!/usr/bin/env bash
# Build the Sedona TV ISO NATIVELY on a Debian/Ubuntu/Mint box (no Docker).
# This is the fast path on the Intel MacBook running Mint: an amd64 host builds
# an amd64 image with no emulation, and the ISO lands in ./out ready to dd.
#
#   ./build-linux.sh           # amd64 (what the Intel MacBook needs)
#   ./build-linux.sh arm64     # arm64 (only on an arm64 Linux host)
#
# It needs root (for debootstrap/loop devices), so it re-runs itself with sudo.
set -euo pipefail

SRC="$(cd "$(dirname "$0")" && pwd)"
ARCH="${1:-amd64}"

if ! command -v apt-get >/dev/null 2>&1; then
    echo "This native build needs a Debian/Ubuntu/Mint host (apt-get not found)." >&2
    echo "On macOS use ./build.sh (Docker) instead." >&2
    exit 1
fi

# Re-run as root, preserving where the repo is and which arch to build.
if [ "$(id -u)" != 0 ]; then
    echo ">> Need root for live-build; re-running with sudo…"
    exec sudo env SEDONA_SRC="$SRC" SEDONA_ARCH="$ARCH" bash "$0" "$ARCH"
fi

export SEDONA_SRC="${SEDONA_SRC:-$SRC}"
export SEDONA_ARCH="${SEDONA_ARCH:-$ARCH}"

. /etc/os-release 2>/dev/null || true
echo ">> Native Sedona TV build on ${PRETTY_NAME:-Linux} for $SEDONA_ARCH"

bash "$SEDONA_SRC/scripts/build-in-container.sh"

# Hand the finished ISO back to the normal user so you can dd without fighting
# root-owned files.
ISO="$SEDONA_SRC/out/sedona-tv-$SEDONA_ARCH.iso"
if [ -n "${SUDO_USER:-}" ] && [ -f "$ISO" ]; then
    chown "$SUDO_USER:$SUDO_USER" "$ISO" 2>/dev/null || true
fi

echo
echo ">> Done:  $ISO"
echo ">> Flash to USB (find the drive with 'lsblk' first!):"
echo "     sudo umount /dev/sdX* 2>/dev/null"
echo "     sudo dd if=$ISO of=/dev/sdX bs=4M status=progress oflag=sync"
