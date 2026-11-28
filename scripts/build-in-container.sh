#!/usr/bin/env bash
# Runs INSIDE the debian:bookworm container (invoked by build.sh).
# SEDONA_ARCH is amd64 or arm64.
set -euo pipefail

ARCH="${SEDONA_ARCH:-amd64}"
# Where the repo lives. In Docker it's bind-mounted at /sedona; for a native
# build on a real Linux box (build-linux.sh) it's the repo checkout itself.
SRC="${SEDONA_SRC:-/sedona}"
echo ">> Target architecture: $ARCH"
echo ">> Source tree: $SRC"

echo ">> Installing live-build toolchain..."
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y --no-install-recommends \
    live-build curl ca-certificates xorriso debootstrap \
    squashfs-tools mtools dosfstools gpg >/dev/null

WORK=/tmp/sedona-build
rm -rf "$WORK"; mkdir -p "$WORK"; cd "$WORK"

echo ">> lb config..."
# Bootloaders: live-build defaults to syslinux, which is x86-only. On arm64 that
# leaves the ISO with NO bootloader (drops to the UEFI shell). Set them per-arch:
#   amd64 -> syslinux (BIOS) + grub-efi (UEFI)   so it boots old + new machines
#   arm64 -> grub-efi only                       (the only option that exists)
if [ "$ARCH" = "amd64" ]; then
    BOOTLOADERS="syslinux,grub-efi"
else
    BOOTLOADERS="grub-efi"
fi

# zstd squashfs compression: much faster than the default xz for a slightly
# larger ISO. Fall back to gzip if this live-build build doesn't accept zstd.
lb_configure() {
    lb config \
        --distribution bookworm \
        --architectures "$ARCH" \
        --archive-areas "main contrib non-free non-free-firmware" \
        --debian-installer none \
        --memtest none \
        --bootloaders "$BOOTLOADERS" \
        --compression "$1" \
        --bootappend-live "boot=live components quiet splash"
}
lb_configure zstd || lb_configure gzip

echo ">> Overlaying Sedona config..."
cp -v ${SRC}/config/package-lists/*.list.chroot config/package-lists/
cp -v ${SRC}/config/hooks/normal/*.hook.chroot  config/hooks/normal/
# Binary-stage hooks (e.g. patch the bootloader to boot straight to the GUI).
cp -v ${SRC}/config/hooks/normal/*.hook.binary  config/hooks/normal/ 2>/dev/null || true

# --- browser: Firefox (both arches) -----------------------------------------
# We use Firefox ESR (in Debian main) instead of Chrome: it's privacy-first,
# supports the full uBlock Origin tracker blocker, and pulls Widevine on demand.
# NOTE: Widevine for Firefox is x86_64-only, so DRM streaming plays on amd64 but
# not on arm64 (same limitation as before).
echo ">> Adding Firefox ESR."
echo "firefox-esr" >> config/package-lists/sedona.list.chroot

# The filesystem overlay (/opt/sedona, /etc, /home/sedona, systemd units)
mkdir -p config/includes.chroot
cp -a ${SRC}/rootfs/. config/includes.chroot/

echo ">> lb build (grab a snack)..."
lb build

ISO="$(ls *.iso live-image-*.hybrid.iso 2>/dev/null | head -n1 || true)"
if [ -z "$ISO" ]; then
    echo "!! Build finished but no ISO was produced." >&2
    exit 1
fi
mkdir -p ${SRC}/out
cp -v "$ISO" "${SRC}/out/sedona-tv-$ARCH.iso"
echo ">> ISO copied to out/sedona-tv-$ARCH.iso"
