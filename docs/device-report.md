# Device report: Sencor SDF1092

Observations from one unit, December 2026, examined over USB ADB. Unique identifiers (serial number, MAC address, network names, server addresses) are left out on purpose.

## Identity

| | |
|---|---|
| Brand / model | `ro.product.brand=SENCOR`, `ro.product.model=Frame`, `ro.product.device=SDF1092`, manufacturer `Harmony` |
| Firmware | `F6010T_ZhiHeXing_1001-V1.0.1202605271619.release-keys`, built 2026-05-27 |
| Fingerprint | `rockchip/rk312x/rk312x:6.0.1/MXC89K/user.wanghy.20260527.161832:user/release-keys` |
| Adups project tag | `chiptrip3126_6.0` (`ro.fota.oem`), platform `RK3126_6.0` |
| SoC | Rockchip RK3126 (`ro.board.platform=rk312x`, `ro.hardware=rk30board`), 32-bit `armeabi-v7a` |
| Kernel | Linux 3.10.0 |
| Android | 6.0.1, API 23, **security patch 2016-07-05**, `user` build, `ro.debuggable=0` |
| SELinux | **Permissive** |
| Display | 1280×800, 160 dpi, panel rotated (`ro.sf.hwrotation=270`) |
| RAM | 1 GB (`MemTotal: 1023552 kB`), 128 MiB zram |
| Storage | 16 GB eMMC (30,785,536 sectors of 512 B), `/data` about 13 GB |
| Wi-Fi | **RK915** (SDIO), 2.4 GHz only, driver built 2023-03-17 |
| Bluetooth | Present, off by default |
| WebView | `com.google.android.webview` **107.0.5304.36** in `/system/app/webview` |
| CA roots | Let's Encrypt **ISRG Root X1** (`6187b673.0`, valid to 2035) present, so HTTPS to Let's Encrypt sites works without adding certificates. ISRG Root X2 is not present |
| RTC | **None** (`hctosys: unable to open rtc device (rtc0)`), see [Clock and boot timing](#clock-and-boot-timing) |
| USB | `2207:0006` (Rockchip). Worked with a **USB-A (PC) to USB-C (frame)** data cable; USB-C to USB-C not tried (on some related RK3126 frames it doesn't work) |
| Frameo | `net.frameo.frame` v1.30.13 in `/system/priv-app`, updated to v1.33.3 |
| Recovery | Rockchip stock recovery (no TWRP/CWM) |

**Same frame as the Rollei Smart Frame WiFi 100.** The [Rollei Smart Frame WiFi 100](https://github.com/wesbos/photo-frame-dashboard/blob/main/docs/rollei-smartframe-100.md) runs the same Harmony/ZhiHeXing board firmware, `F6010T_ZhiHeXing_1001`, in an older build (2025-11-07), with a 32 GB eMMC. It has the same partition layout up to `userdata` and the same 735-byte factory `adb_keys` dated 2021-05-15. In its **product photos** it looks physically identical to the Sencor; it wasn't compared in hand or opened up. It's very likely the same product under two brands. The boot, recovery and kernel hashes differ (different builds).

Also related, in wesbos/photo-frame-dashboard:
- the [Rollei Smart Frame WiFi 107](https://github.com/wesbos/photo-frame-dashboard/blob/main/docs/rollei-smartframe-107.md) (`F6010T_ZhiHeXing_1010`, a newer board revision);
- the [Veidoo F10](https://github.com/wesbos/photo-frame-dashboard/blob/main/docs/veidoo-f10.md);
- the [Runxion ZN-DP1002 (RK3126)](https://github.com/wesbos/photo-frame-dashboard/blob/main/docs/runxion-zn-dp1002-rk3126.md).

All use the same `wanghy` build line, RK915 Wi-Fi and WebView 107. The Runxion also has the same `userdata` start sector and ships the hidden `iotv` agent, which this unit doesn't.

The Sencor's own record in that catalog: [wesbos/photo-frame-dashboard#371](https://github.com/wesbos/photo-frame-dashboard/pull/371).

## Partition layout

| Name | Device | Start (sector) | Size (KiB) |
|---|---|---|---|
| `uboot` | `mmcblk0p1` | | 4,096 |
| `misc` | `mmcblk0p2` | | 4,096 |
| `resource` | `mmcblk0p3` | | 16,384 |
| `kernel` | `mmcblk0p4` | | 12,288 |
| `boot` | `mmcblk0p5` | 90,112 | 12,288 |
| `recovery` | `mmcblk0p6` | 114,688 | 32,768 |
| `backup` | `mmcblk0p7` | | 65,536 |
| `cache` | `mmcblk0p8` | | 131,072 |
| `metadata` | `mmcblk0p9` | | 16,384 |
| `kpanic` | `mmcblk0p10` | | 4,096 |
| `system` | `mmcblk0p11` | 614,400 | 1,048,576 |
| `radical_update` | `mmcblk0p12` | | 65,536 |
| `userdata` | `mmcblk0p13` | 2,842,624 | 13,971,456 |

Partition MD5 on this unit: `boot` `63f159f7d177765919d54e1c7173d871`, `recovery` `d36913050cf8a174b3a1dcdf7d886310`. If yours match, you very likely have the same firmware.

## ADB

- USB ADB worked out of the box, and no authorization prompt ever appeared. SystemUI is disabled from the factory, so a prompt couldn't be shown anyway.
- `/data/misc/adb/adb_keys` comes from the factory image (dated 2021-05-15) and holds **one key from the vendor's developer machine**. The connecting PC's key is **in neither `/data/misc/adb/adb_keys` nor `/adb_keys`** (which doesn't exist), yet it connects. So `adbd` doesn't appear to enforce key authorization, even though `ro.adb.secure=1`. **Anyone with physical USB access gets a shell**, and root, because SuperSU allows the ADB shell.
- No network ADB (`service.adb.tcp.port` not set).

## Root

- `/system/xbin/su` and `/system/xbin/daemonsu` (Chainfire **SuperSU 2.45**) come from the factory. `/init.rk30board.rc` starts `daemonsu --auto-daemon` as an init service and `chmod 06755` both binaries at boot.
- The SuperSU **manager app (`eu.chainfire.supersu`) is not installed** from the factory. The daemon listens on the abstract socket `@eu.chainfire.supersu`, and without the manager it **grants root to any caller**. A test running `su` under an app's UID returned `uid=0`.
- `adbd` runs as `shell`, and `su` works from `adb shell`.
- **Fix used in this guide:** SuperSU 2.82 manager, binary updated in Normal (system) mode, default access **Deny**, ADB shell allowed. Afterwards `su` from an app's UID fails (exit 1), while adb keeps root. This was confirmed again after several reboots.
- After the update, Android logs `Unable to launch app eu.chainfire.supersu … process is bad` at `BOOT_COMPLETED`. It has no visible effect: the policy above still applies.
- `adb exec-out "su -c 'dd …'"` through SuperSU 2.82 is **byte-exact**: the `boot` partition read this way matched the on-device MD5 and byte count. That makes raw backups over USB trustworthy (see [Backup](#backup)).

## Network exposure

| Port | Owner | Notes |
|---|---|---|
| TCP 53287 (all interfaces) | ImmichFrame (`RpcHttpServer`, NanoHTTPD) | **No authentication.** `/next`, `/previous`, `/pause`, `/on`, `/off`, `/dim`, `/undim`, `/brightness?value=`, `/settings` (opens the settings screen). Started unconditionally in `MainActivity`; it can't be turned off in the app. |
| UDP 68 | DHCP client | |
| — | ADB | USB only (`service.adb.tcp.port` not set) |

With the steps in this guide applied, a 3-minute capture (connection tables sampled every 5 s) showed only ImmichFrame → the ImmichFrame server, and DHCP with the router.

## Vendor and system apps of note

| Package | Path | Notes |
|---|---|---|
| `com.adups.fota` v5.24 | `/system/app/FotaUpdate` | Adups FOTA, see below |
| `com.adups.fota.sysoper` | `/system/app/FotaUpdateReboot` | Adups reboot/install helper |
| `android.rockchip.update.service` | `/system/app/RKUpdateService` | Rockchip OTA (`ro.product.ota.host=www.rockchip.com:2300`) |
| `com.cghs.stresstest` v2.3.1 | `/system/priv-app/StressTest` | Factory stress test. **System UID, `persistent`**: the process is started at boot even when the package is disabled (it then sits empty). Has `INTERNET` and `WRITE_SECURE_SETTINGS`. |
| `com.DeviceTest` | `/system/priv-app/DeviceTest` | Factory test |
| `com.android.systemui` | | **Disabled from the factory** (no status or navigation bar) |

No device admins, accessibility services, notification listeners or accounts were configured. There's no `init.d`/`su.d`, and no `/system/bin/iotv` (the hidden agent found on the Runxion RK3126 firmware). No UPX-packed binaries were found in `/system/bin` or `/system/xbin`.

## Adups FOTA

Adups is the OTA-update vendor whose firmware was found in 2016 to send text messages, call logs and contacts from budget Android phones to servers in China ([TechCrunch](https://techcrunch.com/2016/11/15/budget-us-android-smartphones-found-secretly-sending-personal-data-to-china/), [Schneier on Security](https://www.schneier.com/blog/archives/2016/11/smartphone_secr.html)). Behavior varies between versions and builds. On this unit (`com.adups.fota` **5.24**):

- **Granted permissions:** only `INTERNET`, `ACCESS_NETWORK_STATE`, `ACCESS_WIFI_STATE`, `CHANGE_NETWORK_STATE`, `RECEIVE_BOOT_COMPLETED`, `WAKE_LOCK`. No storage, location, contacts or phone permissions were granted (Android 6 runtime permissions).
- **It was active:** as soon as the frame had internet access, it registered with its update server (an `mid` registration ID plus a timestamp) and kept checking in at every boot. Its configured device identity is MAC-based (`ro.fota.id=mac`). Its preferences set `check_freq=2940`, probably minutes, which would be about every 49 hours.
- **It bundles Google Firebase Analytics** (`google_app_measurement.db`, `gmp_app_id` set). The local database held only the factory "first open" events, an empty advertising-ID hash, and an empty upload queue.
- Its shared preferences contain a hardcoded RSA key pair (used for its own request signing).

Disabling it (`pm disable`) stopped all of its network activity on the next boot. A **factory reset re-enables it.**

## Clock and boot timing

The frame has **no RTC**, so every boot starts at 1970. One `adb reboot` with ImmichFrame as HOME, on 2.4 GHz WPA2 Wi-Fi, from the frame's `logcat`, counted from kernel start:

| Time | Event |
|---|---|
| ~24 s | Network time service starts; the clock reads 1970-01-01 |
| **~25.5 s** | ImmichFrame started as HOME |
| 25.6 s | Clock set to a **2021-05-15** default date (`Setting time of day to sec=1621036800`) |
| ~32.5 s | Wi-Fi connected |
| **~35.7 s** | Real time set from the network, about 3 s after Wi-Fi |
| 31–38 s | Boot finished and `BOOT_COMPLETED` |

For about the first 10 seconds, ImmichFrame runs with a 2021 date, so **HTTPS requests in that window can fail** on certificate validity (e.g. weather icons from `openweathermap.org`). Photos from an ImmichFrame server over plain HTTP on the LAN aren't affected. If the network or router is down at power-up, the date stays wrong until Wi-Fi comes back.

## Backup

A raw, read-only backup of everything before `userdata` (bootloader, kernel, boot, recovery, system, …) takes about 4 minutes over USB:

```sh
# userdata start in 512-byte sectors (2842624 on this unit = 1388 MiB)
adb shell cat /sys/block/mmcblk0/mmcblk0p13/start
adb exec-out "su -c 'dd if=/dev/block/mmcblk0 bs=1048576 count=1388 2>/dev/null'" \
  | tee >(sha256sum > stream.sha256) | gzip -1 > emmc-0-2842624.img.gz
```
On Windows Git Bash, first run `export MSYS2_ARG_CONV_EXCL="/dev;/sys;/data;/system;/proc"`, so device paths aren't rewritten.

Then verify it, as done on this unit:
- Raw size equals the sector count × 512.
- `zcat emmc-0-2842624.img.gz | sha256sum` equals `stream.sha256`.
- `boot`, `recovery` and the first 16 MiB of `system`, re-read from the frame, match the same byte ranges in the image.
- It's real data: it isn't mostly `0xCC`, and all 256 byte values appear.

**Keep the image private** (it contains device-specific data) and never publish it or its hash. **Restoring was not tested.** Writing it back needs Rockchip loader mode and `rkdeveloptool`, see the RK3126 pages in wesbos/photo-frame-dashboard.

## Residual risk

These remain after the setup in this guide:

- **Physical access means root:** `adbd` doesn't check keys, and SuperSU allows the ADB shell. Anyone who can plug a USB cable into the frame gets full control. That's acceptable for a frame in a family home; keep it in mind otherwise.

- Android 6.0.1 with the **2016-07 security patch**, a **WebView 107** engine (2022) and **permissive SELinux**. On Android 6, WebView renders inside the app's own process, so a malicious page or image only needs to compromise ImmichFrame. Root is now denied to it.
- ImmichFrame's **unauthenticated remote-control port 53287** (nuisance-level: it can't change the server or secret).
- ImmichFrame talks to its server over plain **HTTP** on the LAN, and the authentication secret is sent with each request.
- **A factory reset** re-enables Frameo, Adups, the OTA updater and the test apps, and removes the SuperSU manager settings, so root would again be granted to any app. Redo the setup guide after a reset.
