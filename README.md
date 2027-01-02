# Galaxy A36 Ultimate Suite (`z_a36_suite`)

**English** | [Português (Brasil)](README.pt-BR.md)

All-in-one **KernelSU** module (compatible with `magic_mount_rs`) built specifically for the **Samsung Galaxy A36 (`SM-A366E` / `a36xq` · Snapdragon 6 Gen 3 `SM6475`)** running **One UI 9 (Android 17)**.

> [!NOTE]
> Every flag, sysctl, and SELinux context in this module was audited directly on the target device (`SamsungCamera 17.0.00.82`, XMLs, `dumpsys`, kernel `/sys` nodes) — no dead flags or unsupported hardware claims.

---

## Included Features (v2.1)

### 1. Camera Mod (`camera-feature.xml` + Camera2 permissions)
- **Ultra-wide (`0.5×`) unlocked in `UHD 30` (4K) Video** via `seamless-zoom-support="true"` on the `3840X2160` camcorder profile.
- **Camera → Gallery thumbnail fix:** `SUPPORT_QUICK_VIEW_PLUS="false"` + `SUPPORT_QUICK_VIEW_SCALE_VI="true"` so tapping the thumbnail opens `ImageQuickViewActivity` cleanly.
- **Verified `SamsungCamera 17.0.00.82` flags:** full Camera Assistant suite (Adaptive Pixel, Auto Lens Switching, Crop Zoom 2x/10x, Distortion Correction, Focus Peaking, Focus Priority/Speed, Fast Shutter, Picture/Video Softening, Wide Flash Menu, Night Video), Histogram, High Bitrate Video, Multi-Mic / Bluetooth Mix Mic, Max Night Shot, Hyperlapse Night/UHD/VDIS/SuperSteady, Motion Photo 50 MP / Best Face / VDIS, Document Scan Object Removal, Horizon Lock, Single Take, fast lens transition (`100 ms`), 30-frame post-processing queue, and `SUPPORT_LOG_VIDEO="false"` (prevents `err -22` in Pro Video on model-spoofed setups).
- Camera2 permissions under `/vendor/etc/permissions/` with proper `u:object_r:vendor_configs_file:s0` SELinux context.

### 2. One UI 9 Tweaks (`floating_feature.xml` System & Vendor)
- **Light Performance Profile (`LOW_HEAT_MODE`)** and **Enhanced Processing (`ENHANCED_CPU_RESPONSIVENESS`)**.
- **Battery Health & Cycle Count (`BSOH_SETTINGS`)**, **PD HV** fast charging, **Night Dim**, **Extra Brightness**, **Video Brightness (HDR Effect)**, **VoIP Sound Louder**, **AOD Fullscreen + brightness animation**, **Desktop Windowing**, and **Story Editor**.
- Fully compatible with `a36_to_flagship` (preserves all flagship/Galaxy AI floating features).

### 3. Network, Memory & Storage Tuning (`apply_temp.sh`)
- **Network:** switches TCP Congestion Control to **`bbr`**.
- **Memory / VM:** `vm.swappiness=80`, `vm.vfs_cache_pressure=80`, and a safe ZRAM switch to **`lz4`** (only runs when ZRAM usage is low to prevent OOM).
- **UFS Storage I/O:** tunes `read_ahead_kb` from `512` to **`128 KB`** across `sd*` and `dm-*` block devices.
- **Boot reliability & `a36_to_flagship` compatibility:** `post-fs-data.sh` syncs the unified `floating_feature.xml` before `magic_mount_rs` mounts it (with backup in `.flagship_ff.bak`), while `boot-completed.sh` runs asynchronously after `SystemUI` + `20s`, logs to `/data/local/tmp/z_a36_suite.log`, and re-enforces `vm.swappiness=80` after Samsung `sdhms` settles.
- **Real `zygote64` verification:** WebUI checks `/proc/<PID>/mountinfo` of `zygote64` (`ZYG_CAM`, `ZYG_FF`), `kernel_umount` state, and includes a **Ver Log de Boot** viewer.
- **`magic_mount_rs`-safe mounts:** never unmounts down to 0-byte dummy files, verifies file sizes and SELinux labels (`system_file` / `vendor_configs_file` / MCS `restorecon` on Camera shared preferences).

### 4. AdBlock Hosts (StevenBlack Unified)
- Systemless hosts blocking **85k+ ad & tracker domains** at `/system/etc/hosts`.
- **Safely pausable:** swaps via bind-mount to `hosts_clean` (`127.0.0.1 localhost`) without ever exposing a 0-byte file.
- **In-app updater:** download the latest StevenBlack list directly from the WebUI using `/system/bin/curl` with integrity validation before replacing.

### 5. Dynamic Live WebUI v2.0 (`webroot/index.html` + `webui_api.sh`)
Native AMOLED KernelSU WebUI with 4 floating-dock tabs (no extra Action button in KernelSU Manager to prevent accidental taps):
- **Painel (Dashboard):** animated radial battery/wattage gauge, real-time SVG sparkline (Power & Temperature), battery health & real cycle count, One UI 9 Battery Protection selector (Off / Basic / Maximum), CPU Little/Big clocks, RAM & ZRAM usage bars, and live kernel chips (`TCP`, `SWP`, `I/O`, `ZRAM`).
- **Áudio (Audio Studio):** real-time Bluetooth A2DP/BLE/USB-C diagnostics (active codec, kHz, bit depth, DSP offload, and actual hardware-supported codecs reported by the connected headset), plus **Tube Amp Pro** and **UHQ Upscaler (USB-C)** toggles.
- **Módulos (Modules):** live integrity check for all 4 mounts, **AdBlock ON/Paused** switch, **Update Hosts** button, and **Repair & Reapply** action.
- **Ajustes (Tweaks):** tactile One UI switches for **Light Profile**, **120 Hz / 60 Hz**, **Extra Dim**, **Animation Scale (`0.5x / 0.75x / 1.0x`)**, **ADB Wi-Fi (`5555`)**, **Clear Camera LOG Prefs**, and **ART `speed-profile` Compiler**.

---

## Installation
1. Download `A36_Ultimate_Suite.zip` from [Releases](https://github.com/cai0fps/Galaxy-A36-Ultimate-Suite/releases) (or build it via `build.ps1`).
2. Install via **KernelSU Manager → Modules → Install**.
3. Reboot (or use KernelSU's built-in **Soft-Reboot**).
4. Open **KernelSU Manager → Modules → Galaxy A36 Ultimate Suite → WebUI**.

---

## Building the Flashable ZIP (Windows / PowerShell)
```powershell
.\build.ps1
```
Normalizes line endings to `LF`, enforces POSIX (`/`) paths inside the archive, excludes repository-only files, and outputs `dist\A36_Ultimate_Suite.zip`.

---

## Known Hardware / HAL Limitations (`SM-A366E`)
- **Camera HAL (`camera.qcom.so`):** physical sensors report `LIMITED` without native `RAW_SENSOR` or logical `cameraId=20` (so Dual Recording in Video mode, 10-bit LOG, and 10-bit HDR10+ are not enabled; for `.dng` capture, use third-party apps like ProShot).
- **Bluetooth HD (`LDAC` / `aptX` / `SSC`):** fully supported by the phone; available codecs depend on the hardware capabilities of the connected headset.

---

## License
Released under the [MIT License](LICENSE).
