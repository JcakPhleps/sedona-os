# Running Sedona TV in UTM

You can boot Sedona TV in a UTM virtual machine instead of flashing a USB stick —
great for testing changes fast.

## Which image? (important on Apple Silicon)

Google Chrome for Linux is **x86-64 only**, and the streaming DRM (Widevine)
lives inside Chrome. So:

| Image | UTM mode | Speed | Streaming DRM |
|-------|----------|-------|---------------|
| **arm64** (`./build.sh arm64`) | **Virtualize** | Fast (native) | ❌ Chromium has no Widevine — Netflix/Disney+/Hulu/Prime won't play protected video |
| **amd64** (`./build.sh amd64`) | **Emulate** (x86_64) | Slow | ✅ Chrome + Widevine, streaming plays |

**Rule of thumb:** use **arm64** to test the launcher, VLC, and the OS quickly;
use **amd64** when you want the streaming apps to actually play.

---

## Fast path — arm64 (test the UI)

```sh
./build.sh arm64          # -> out/sedona-tv-arm64.iso
```

In UTM:
1. **Create a New Virtual Machine → Virtualize → Linux.**
2. Leave "Use Apple Virtualization" **off** (QEMU gives a proper virtio GPU for
   the Wayland kiosk).
3. **Boot ISO Image:** browse to `out/sedona-tv-arm64.iso`.
4. Memory **4096 MB**, CPU **4 cores**.
5. Storage: 16 GB (the live image boots from the ISO; the disk is optional).
6. Finish, then open the VM's **Settings → Display** and set the emulated
   display to **virtio-gpu-gl (GL)** (or `virtio-ramfb` if GL misbehaves).
7. **Start.** It boots → auto-login → the Sedona launcher.

## Streaming path — amd64 (emulated)

```sh
./build.sh amd64          # -> out/sedona-tv-amd64.iso
```

In UTM:
1. **Create a New Virtual Machine → Emulate → Linux.**
2. **Architecture:** `x86_64 (amd64)`.
3. **Boot ISO Image:** `out/sedona-tv-amd64.iso`.
4. Memory **4096 MB**, CPU **4 cores** (more helps — it's full emulation).
5. Finish and **Start.** First boot is slow; be patient.

---

## Tips & troubleshooting

- **Internet is required** (for streaming *and* the app logos). UTM's default
  "Shared Network" gives the VM internet — leave it on.
- **Keyboard:** click into the VM so it captures keys; then arrow keys / Enter
  drive the launcher.
- **Black screen after boot:** change **Settings → Display** device to
  `virtio-gpu-pci` or `VGA`, then restart the VM.
- **UEFI:** keep it enabled (the default). The hybrid ISO boots via EFI.
- **To leave the kiosk** (for debugging): switch to a text console with
  `Ctrl+Alt+F2`, log in as `sedona` / `sedona`.
