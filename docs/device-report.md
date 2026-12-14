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
| Storage | `/data` about 13 GB |
| Wi-Fi | **RK915** (SDIO), 2.4 GHz only, driver built 2023-03-17 |
| Bluetooth | Present, off by default |
| WebView | `com.google.android.webview` **107.0.5304.36** in `/system/app/webview` |
| Frameo | `net.frameo.frame` v1.30.13 in `/system/priv-app`, updated to v1.33.3 |
| Recovery | Rockchip stock recovery (no TWRP/CWM) |

Closely related: [Runxion ZN-DP1002 (RK3126)](https://github.com/wesbos/photo-frame-dashboard/blob/main/docs/runxion-zn-dp1002-rk3126.md) in wesbos/photo-frame-dashboard, with the same platform, patch level, WebView and build user (`wanghy`).

## Root

- `/system/xbin/su` and `/system/xbin/daemonsu` (Chainfire **SuperSU 2.45**) come from the factory. `/init.rk30board.rc` starts `daemonsu --auto-daemon` as an init service and `chmod 06755` both binaries at boot.
- The SuperSU **manager app (`eu.chainfire.supersu`) is not installed** from the factory. The daemon listens on the abstract socket `@eu.chainfire.supersu`, and without the manager it **grants root to any caller**. A test running `su` under an app's UID returned `uid=0`.
- `adbd` runs as `shell`, and `su` works from `adb shell`.
- **Fix used in this guide:** SuperSU 2.82 manager, binary updated in Normal (system) mode, default access **Deny**, ADB shell allowed. Afterwards `su` from an app's UID fails (exit 1), while adb keeps root.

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

## Residual risk

These remain after the setup in this guide:

- Android 6.0.1 with the **2016-07 security patch**, a **WebView 107** engine (2022) and **permissive SELinux**. On Android 6, WebView renders inside the app's own process, so a malicious page or image only needs to compromise ImmichFrame. Root is now denied to it.
- ImmichFrame's **unauthenticated remote-control port 53287** (nuisance-level: it can't change the server or secret).
- ImmichFrame talks to its server over plain **HTTP** on the LAN, and the authentication secret is sent with each request.
- **A factory reset** re-enables Frameo, Adups, the OTA updater and the test apps, and removes the SuperSU manager settings, so root would again be granted to any app. Redo the setup guide after a reset.
