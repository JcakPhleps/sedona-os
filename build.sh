#!/usr/bin/env bash
# Build the Sedona TV ISO on macOS by driving a Debian container.
# live-build only runs on Linux and needs loop devices, so we go through Docker
# with --privileged.
#
#   ./build.sh            # amd64 (real hardware + UTM-via-emulation; Chrome + DRM)
#   ./build.sh amd64      # same as above
#   ./build.sh arm64      # fast UTM on Apple Silicon (Chromium, NO Widevine DRM)
#
# Output: out/sedona-tv-<arch>.iso
set -euo pipefail
cd "$(dirname "$0")"
PROJECT_DIR="$(pwd)"

ARCH="${1:-amd64}"
case "$ARCH" in
  amd64) PLATFORM="linux/amd64" ;;
  arm64) PLATFORM="linux/arm64" ;;
  *) echo "Unknown arch '$ARCH' (use amd64 or arm64)" >&2; exit 1 ;;
esac

if ! docker info >/dev/null 2>&1; then
    echo "Docker isn't running. Open Docker Desktop and try again." >&2
    exit 1
fi

echo ">> Building Sedona TV ($ARCH) inside a Debian 12 container..."
echo ">> (If this is amd64 on an Apple Silicon Mac, the container is emulated and slower.)"
echo ">> Watch progress in another terminal:  ./scripts/build-progress.sh --watch"

mkdir -p "$PROJECT_DIR/out"
rm -f "$PROJECT_DIR/out/build.log"   # drop any stale log / symlink from a previous run
# Tee to a stable log so ./scripts/build-progress.sh can follow it from any terminal.
docker run --rm --privileged --platform "$PLATFORM" \
    -e SEDONA_ARCH="$ARCH" \
    -v "$PROJECT_DIR":/sedona \
    -w /sedona \
    debian:bookworm \
    bash /sedona/scripts/build-in-container.sh 2>&1 | tee "$PROJECT_DIR/out/build.log"

echo
echo ">> Done. Image: $PROJECT_DIR/out/sedona-tv-$ARCH.iso"
if [ "$ARCH" = "amd64" ]; then
  echo ">> For real hardware, flash to USB:"
  echo "     diskutil list; diskutil unmountDisk /dev/diskN"
  echo "     sudo dd if=out/sedona-tv-amd64.iso of=/dev/rdiskN bs=4m status=progress"
fi
echo ">> To run in UTM, see UTM.md"
