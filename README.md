# Sedona TV

A tiny streaming-box operating system. Boots straight into a clean black
launcher — the Sedona wordmark and a row of app tiles — and launches **Netflix,
Disney+, Hulu, Prime Video, Live TV, and VLC**. No desktop, no manual.

Built on **Debian 12 (Bookworm) minimal**. The launcher and the first-boot setup
wizard are **native GTK apps** (the same toolkit GNOME uses) — not web pages — so
the menu always comes up even if the streaming browser has a bad day. The
streaming apps are their web players running fullscreen in **Firefox** (Widevine
DRM pulled on demand on amd64); VLC plays your own files and Live TV playlists.

## See it on your Mac

```sh
brew install pygobject3 gtk+3 adwaita-icon-theme   # one time
./preview.sh
```

The launcher is native GTK now, so previewing needs PyGObject. Without it,
`preview.sh` tells you how; you can always preview the real thing by booting the
ISO in UTM/QEMU.

## Build the bootable image

Needs Docker Desktop running (live-build is Linux-only, so we build inside a
Debian container):

```sh
./build.sh          # amd64 — real hardware + UTM-via-emulation (DRM streaming)
./build.sh arm64    # fast UTM on Apple Silicon (no Widevine → no DRM playback)
```

Produces `out/sedona-tv-<arch>.iso`. **Run it in a VM:** see [UTM.md](UTM.md).

**Flash to USB** (amd64):

```sh
diskutil list
diskutil unmountDisk /dev/disk28
sudo dd if=out/sedona-tv-amd64.iso of=/dev/rdisk28 bs=4m status=progress
```

Boot the old Intel MacBook holding **Option**, pick **EFI Boot**.

## First boot

1. **Splash** — the Sedona wordmark fades in (Plymouth theme `sedona`).
2. **Setup wizard** (runs once) — connect to **WiFi**, then pair **Bluetooth**
   (a remote, speaker, or keyboard). Fully usable with a D-pad remote alone: the
   WiFi password has an on-screen keyboard. Runs again any time from **Settings**.
3. **Launcher** — pick an app.

## Using it (remote / keyboard)

| Key | Does |
|-----|------|
| ← → ↑ ↓ | Move across the apps |
| Enter / OK | Launch the selected app |
| **Back / Home** | Quit the current app, return to the launcher |

Default login (text console, Ctrl+Alt+F2): `sedona` / `sedona`.

## How it works

```
getty autologin (tty1)
  └─ sedona-session              # restart-on-crash wrapper, GL→pixman fallback
       ├─ (first boot only) cage └─ sedona-setup   # WiFi + Bluetooth wizard (GTK)
       └─ cage (Wayland kiosk)
            └─ sedona-shell       # the launcher menu (GTK) — never exits
                 ├─ spawns firefox --kiosk   (streaming apps)
                 ├─ spawns vlc               (VLC / Live TV)
                 ├─ spawns sedona-setup      (Settings)
                 └─ remote Back/Home or app-exit → back to the menu
```

- `rootfs/opt/sedona/bin/sedona-shell` — the native GTK launcher + coordinator.
- `rootfs/opt/sedona/bin/sedona-setup` — the GTK WiFi/Bluetooth wizard.
- `rootfs/etc/sedona/catalog.json` — the menu (source of truth, order on screen).
- `rootfs/etc/sedona/targets.json` — the URL/command each menu item launches.
- `rootfs/opt/sedona/assets/logos/` — the Sedona wordmarks + (optional) brand
  logos. Drop `netflix.png`, `hulu.png`, etc. here for real tiles; otherwise a
  colored monogram is shown.

## Remote-friendliness

- The launcher and wizard are big-focus, arrow-navigable, no mouse/text needed.
- The TV remote's **Back/Home** returns to the menu from inside any app (a
  global evdev listener, so it works even while Firefox owns keyboard focus).
- Firefox is configured with **spatial navigation** so D-pad arrows move focus
  between on-screen controls on ordinary web pages (best-effort; see caveats).
- Want a service's true 10-foot "TV" UI? Add a smart-TV `user_agent` to that app
  in `targets.json` (example string is in the file). It's off by default because
  spoofing can break DRM or login — enable one app at a time and test.

## Honest caveats

- **Resolution:** browser Widevine is **L3** → streaming tops out ~720–1080p,
  not 4K. Normal for any DIY/browser-based TV box.
- **arm64:** no Widevine on ARM → apps load but protected video won't play. Use
  amd64 for real streaming.
- **Spatial navigation:** Firefox's arrow-key page navigation is best-effort and
  not every site behaves; the reliable path for a given service is its TV UA.
- **Bluetooth pairing** uses just-works pairing (fine for most remotes/speakers);
  devices that demand a PIN entry aren't handled by the wizard yet.
- **Regions:** Hulu is US-only; others follow your account/region.
