# Sencor SDF1092 ImmichFrame guide

Turn a **Sencor SDF1092** Frameo digital photo frame into a locked-down **[ImmichFrame](https://immichframe.dev)** display for your own **[Immich](https://immich.app)** photo library, with no Frameo cloud, no vendor updater and no root for apps.

Also searched as *Sencor SDF 1092*, *SDF-1092* or *Sencor 10.1" Frameo frame*. The guide covers ADB access, root, removing Frameo and the Adups updater, and running ImmichFrame on this Android 6 digital photo frame.

> Tested on one unit in December 2026. Other Frameo frames on the same Rockchip RK3126 / Android 6.0.1 platform will probably behave the same, but **check your device's details first** ([docs/device-report.md](docs/device-report.md)).

**Same frame as the Rollei Smart Frame WiFi 100?** Very likely. In product photos it looks identical, and it runs the same Harmony/ZhiHeXing board firmware (`F6010T_ZhiHeXing_1001`) with the same layout. Rollei owners can probably follow this guide, and Sencor owners can use the [Rollei WiFi 100 notes](https://github.com/wesbos/photo-frame-dashboard/blob/main/docs/rollei-smartframe-100.md). It was compared from photos only, not with a unit in hand, so check the firmware string first: `adb shell getprop ro.build.display.id`.

## What you get

- ImmichFrame starts at boot as the home screen. Frameo is disabled.
- Full WebView mode (SplitView, weather, clock). The frame already ships WebView 107, so no WebView swap is needed.
- **Root is kept, but apps can't use it.** The factory SuperSU daemon gives root to any app that asks. This guide adds the SuperSU manager and sets it to *deny by default*, while `adb shell` keeps root for maintenance.
- 23 unused system apps disabled, including the **Adups FOTA** updater and Rockchip's OTA updater.
- Installing from unknown sources turned off.
- Optional: test against a remote Immich/ImmichFrame server through **Tailscale**, even though the Tailscale Android app needs Android 8+.

## Quick facts: Sencor SDF1092

| | |
|---|---|
| SoC | Rockchip RK3126 (`rk312x`), 32-bit ARM |
| Android | 6.0.1 (API 23), **security patch 2016-07-05**, kernel 3.10 |
| WebView | 107.0.5304.36 |
| Wi-Fi | RK915, **2.4 GHz only** |
| Screen | 1280×800, 160 dpi |
| ADB | Over USB, enabled out of the box on the tested unit |
| Root | Factory **SuperSU** daemon, granting root to everyone |
| Same hardware sold as | Rollei Smart Frame WiFi 100 (same `F6010T_ZhiHeXing_1001` board; looks identical in product photos) |

Full details and the security audit: **[docs/device-report.md](docs/device-report.md)**.

## Guides

1. **[Setup guide](docs/setup.md)**: from a factory frame to a hardened ImmichFrame display
2. **[Troubleshooting](docs/troubleshooting.md)**: Wi-Fi (Wi-Fi 7 MLO!), black screen, Frameo coming back, …
3. **[Remote testing over Tailscale](docs/remote-testing-tailscale.md)** (optional)
4. **[Device report and security audit](docs/device-report.md)**

## Before you start

- **You need:** a PC with [Android platform-tools](https://developer.android.com/tools/releases/platform-tools) (`adb`), a USB cable, and an [ImmichFrame server](https://immichframe.dev/docs/getting-started/quick-start) running next to your Immich.
- **The router must not use Wi-Fi 7 MLO on 2.4 GHz.** The frame's Wi-Fi chip can't connect to it ([details](docs/troubleshooting.md#frame-sees-the-wi-fi-but-never-connects)).
- **No APKs are included in this repository.** You download them from the sources linked in the guide, and the guide gives the hashes and signing certificates to check against.
- This is still a 2016-era Android device. The guide reduces the risk; it can't remove it ([residual risks](docs/device-report.md#residual-risk)).

## Related work

- [ImmichFrame docs: Frameo](https://immichframe.dev/docs/getting-started/apps#frameo), the upstream instructions this guide builds on.
- [wesbos/photo-frame-dashboard](https://github.com/wesbos/photo-frame-dashboard), a large community catalog of Frameo-style frames. Its [Runxion ZN-DP1002 (RK3126)](https://github.com/wesbos/photo-frame-dashboard/blob/main/docs/runxion-zn-dp1002-rk3126.md) report covers a closely related board, including a hidden `iotv` agent on that firmware (not present on the SDF1092 tested here).
- [Immich Kiosk: Frameo frames](https://docs.immichkiosk.app/misc/frameo/), an alternative kiosk app.

## Disclaimer

Not affiliated with Sencor, Frameo, Rockchip, Immich or ImmichFrame. All trademarks belong to their owners. Rooting tools, disabling system apps and editing system settings can make a device unusable. **You do this at your own risk.** Keep the commands to undo each step (they're in the guide) and don't follow steps you don't understand.

## License

[MIT](LICENSE)
