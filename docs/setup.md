# Setup guide: Sencor SDF1092 → hardened ImmichFrame display

This takes a Frameo frame from factory state (or after a factory reset) to ImmichFrame as the only home screen, with root locked down and vendor bloat disabled. Plan on about 45 minutes.

- [0. Prerequisites](#0-prerequisites)
- [1. Connect ADB](#1-connect-adb) (and [1b. back up first](#1b-recommended-back-up-before-changing-anything))
- [2. Wi-Fi](#2-wi-fi)
- [3. Install ImmichFrame](#3-install-immichframe)
- [4. Make ImmichFrame the home app](#4-make-immichframe-the-home-app)
- [5. Lock down root (SuperSU)](#5-lock-down-root-supersu)
- [6. Disable bloat and vendor updaters](#6-disable-bloat-and-vendor-updaters)
- [7. Turn off unknown sources](#7-turn-off-unknown-sources)
- [8. Final check](#8-final-check)
- [9. On site](#9-on-site)
- [Server-side recommendations](#server-side-recommendations)
- [Undo everything](#undo-everything)

Commands are shown for a terminal opened in this repository's folder, with `adb` on your `PATH`. On Windows, call `adb.exe` from your platform-tools folder in PowerShell instead.

> **Running root commands:** this frame's shell has no `awk`, `sed` or `cut`, and nested quotes break easily between PowerShell, adb and the Android shell. Multi-step root work is therefore done by **pushing a script and running it** with `su -c 'sh /data/local/tmp/<script>'`.

---

## 0. Prerequisites

| What | Where |
|---|---|
| `adb` (Android platform-tools) | <https://developer.android.com/tools/releases/platform-tools> |
| ImmichFrame Android APK (v52 tested; any release with `minSdk` 23 or lower works) | <https://github.com/immichFrame/ImmichFrame_Android/releases> |
| SuperSU **2.82** APK (`eu.chainfire.supersu`) | <https://supersuroot.org/download/> **Check the signer** (below). |
| ImmichFrame **server** next to your Immich | <https://immichframe.dev/docs/getting-started/quick-start> |

Tested files:

| File | SHA-256 |
|---|---|
| `ImmichFrame_v52.apk` | `9c8fe6e3b24c092114530a836e6354d3f9cb317a1c6e39f375b2deb916f65c87` |
| `supersu-2-82.apk` | `00406941d35d8b980dca95bd3aa6f07d857f4bc1c908328146d7552e35cd5003` |

These are the hashes of the copies tested here. A download from another source can be a different build of the same version, so its hash may differ. For SuperSU, the **signer check** below is what counts.

Check SuperSU's signing certificate before installing it (`keytool` ships with any JDK):

```sh
keytool -printcert -jarfile supersu-2-82.apk
# Owner: CN=Chainfire, OU=Unknown, O=Unknown, L=Unknown, ST=Unknown, C=NL
# SHA256: E9:85:1F:C1:78:F6:C0:13:B1:82:F0:F3:FA:BE:34:DC:BC:BC:F5:06:7E:F9:3E:79:89:CF:DA:D9:E8:BC:57:C2
```

If the owner or fingerprint differs, **don't install it.**

---

## 1. Connect ADB

1. Connect the frame's USB-C port (next to the power input) to your PC with a **USB-A to USB-C data cable**. That's what worked on the tested unit; charge-only cables won't show a device. On some related RK3126 frames, USB-C to USB-C cables don't work at all.
2. ADB was on out of the box on the tested unit. If it isn't: Frameo → **Settings → About → Beta program**, then toggle **ADB access** on → off → on.

```sh
adb devices -l                     # expect: <serial>  device product:SDF1092 model:Frame
adb shell getprop ro.build.version.release          # 6.0.1
adb shell "su -c id"               # uid=0(root): factory SuperSU, see step 5
```

### 1b. Recommended: back up before changing anything

Step 5 changes `/system` (the SuperSU binary update). Before that, take a raw backup of everything before `userdata` (about 1.4 GB, 4 minutes over USB) and verify it. Commands and checks: [device report → Backup](device-report.md#backup). Keep the image private. Restoring it hasn't been tested, but without it there's no way back at all.

---

## 2. Wi-Fi

Connect the frame to the network it will use **before** disabling Frameo, since Frameo's own UI is where you normally do it.

- The frame is **2.4 GHz only**, and needs **WPA2** or WPA2/WPA3 mixed security. WPA3-only and Enhanced Open (OWE) don't work.
- **Wi-Fi 7 routers:** make sure **MLO doesn't include 2.4 GHz**, or turn MLO off. Otherwise the frame can see the network but never connects ([details](troubleshooting.md#frame-sees-the-wi-fi-but-never-connects)).
- The network must be able to **reach your ImmichFrame server**. A guest network that blocks local access won't work.
- **Setting it up somewhere else?** Create a network with the same SSID and password as the target location. The frame will then join the real one on arrival.
- Afterwards, **forget every other saved network**, especially any *open* network with the same name (evil-twin risk).

Check the saved networks:
```sh
adb shell "su -c 'grep -e ssid= -e key_mgmt /data/misc/wifi/wpa_supplicant.conf'"
```

---

## 3. Install ImmichFrame

```sh
adb install ImmichFrame_v52.apk
adb shell am start -n com.immichframe.immichframe/.MainActivity
```

ImmichFrame opens its settings first. Later, swipe down to reach them again.

| Setting | Value |
|---|---|
| ImmichFrame Server URL | `http://<server-ip>:<port>`, e.g. `http://192.168.1.50:8080` |
| Authorization Secret | the secret from your ImmichFrame server ([see below](#server-side-recommendations)) |
| Use WebView | **On**. WebView 107 is already installed, so no WebView update is needed. |

Typing a long secret on the frame is slow. Instead, tap the field and send the text from your PC yourself:
```sh
adb shell input text "YOUR_SECRET"
```
Then tap **Close settings**.

---

## 4. Make ImmichFrame the home app

Frameo is a system app and the preferred launcher. Disable it as root:

```sh
adb shell "su -c 'pm disable net.frameo.frame'"
```

> **Wait about 20 seconds before rebooting.** Android saves package state to disk with a delay. On the test unit, an immediate `adb reboot` lost the change and Frameo came back.

Check that it was saved, then reboot:
```sh
adb shell "su -c 'grep enabledCaller /data/system/users/0/package-restrictions.xml'"
#   <pkg name="net.frameo.frame" enabled="2" enabledCaller="shell:0">
adb reboot
```
After the reboot, ImmichFrame is the only home app and starts by itself:
```sh
adb shell "dumpsys activity activities | grep -m1 mResumedActivity"
#   ... com.immichframe.immichframe/.MainActivity ...
```

---

## 5. Lock down root (SuperSU)

**The problem:** the firmware starts Chainfire's **SuperSU daemon** (`daemonsu`, v2.45) from `/init.rk30board.rc` at every boot, but the SuperSU **manager app** isn't installed. Without the manager, the daemon grants root to **any app that asks**, with no prompt. SELinux is also permissive. A compromised app, or a WebView exploit in ImmichFrame, could take over the whole device.

**The fix (root stays for adb):** install the manager app, update the SU binary, and set the default to **Deny**.

```sh
adb install supersu-2-82.apk
adb shell monkey -p eu.chainfire.supersu -c android.intent.category.LAUNCHER 1
```

**Tap through these on the frame yourself.** The dialogs come quickly, and driving them remotely led to the wrong path on the test unit.

1. **Start**. This also accepts SuperSU's privacy policy.
2. *"The SU binary needs to be updated. Continue?"* → **Continue** → choose **Normal** (system install).
   - ⚠️ **Do not use the TWRP/CWM recovery method.** This frame only has Rockchip stock recovery. If you only see a message that it will reboot into TWRP/CWM recovery, don't press OK. Run `adb shell am force-stop eu.chainfire.supersu`, clear the recovery files ([troubleshooting](troubleshooting.md#supersu-wrote-recovery-files)) and try again.
3. Let it finish. It reboots.

Then, in **SuperSU → Settings**:

| Setting | Value |
|---|---|
| Default access | **Deny** |
| Show notifications | **Off** |

In the **Apps** tab, **ADB shell** should be listed as **Allow**. It appears after the first `su` call from adb.

Verify:
```sh
adb shell "su -v; su -c id"
#   2.82:SUPERSU
#   uid=0(root) ...
adb shell "cat /data/system/packages.list | grep immichframe"     # note the UID, e.g. 10044
adb shell "su 0 su 10044 /system/xbin/su 0 id; echo app_su_exit=\$?"
#   app_su_exit=1      <- as ImmichFrame's UID, root is denied
```
On Windows PowerShell, escape the dollar sign with a backtick: ``echo app_su_exit=`$?``.

---

## 6. Disable bloat and vendor updaters

[`scripts/disable-bloat.sh`](../scripts/disable-bloat.sh) disables 23 packages that the display doesn't need:

| Package(s) | What |
|---|---|
| `com.adups.fota`, `com.adups.fota.sysoper` | **Adups FOTA** OTA updater with Firebase Analytics ([background](device-report.md#adups-fota)) |
| `android.rockchip.update.service` | Rockchip OTA updater. Either updater could also overwrite your setup with a firmware update. |
| `com.DeviceTest`, `com.cghs.stresstest` | Factory test tools (`stresstest` is *persistent*: its process still starts, but stays empty) |
| `com.android.browser`, `com.android.htmlviewer` | Browser, HTML viewer |
| `com.android.gallery3d`, `com.android.music`, `com.android.musicfx`, `android.rk.RockVideoPlayer`, `com.android.soundrecorder`, `com.android.rk.mediafloat` | Media apps |
| `com.android.galaxy4`, `com.android.noisefield`, `com.android.phasebeam`, `com.android.wallpaper.holospiral`, `com.android.wallpaper.livepicker` | Live wallpapers |
| `com.svox.pico`, `jp.co.omronsoft.openwnn` | Text-to-speech, Japanese keyboard |
| `com.android.printspooler`, `com.android.bluetoothmidiservice`, `com.android.providers.downloads.ui` | Printing, Bluetooth MIDI, Downloads app |

What stays enabled: everything ImmichFrame, WebView, Settings, the keyboard (LatinIME), SuperSU and Android itself need.

```sh
adb push scripts/disable-bloat.sh /data/local/tmp/
adb shell "su -c 'sh /data/local/tmp/disable-bloat.sh'"
# wait ~20 s
adb shell "pm list packages -d | wc -l"      # 25 on the test unit (23 + Frameo + SystemUI, which ships disabled)
```

> **Alternative (permanent):** the [wesbos/photo-frame-dashboard RK3126 report](https://github.com/wesbos/photo-frame-dashboard/blob/main/docs/runxion-zn-dp1002-rk3126.md) deletes Frameo, Adups, the OTA updater and the test apps from `/system` after backing them up. That survives a factory reset, but undoing it is harder. Disabling is the reversible option chosen here.

---

## 7. Turn off unknown sources

```sh
adb shell "settings put secure install_non_market_apps 0"
adb shell "settings get secure install_non_market_apps"      # 0
```
`adb install` keeps working.

---

## 8. Final check

Reboot, then run the read-only check script:
```sh
adb reboot
adb wait-for-device
# give it a minute to boot
adb push scripts/check.sh /data/local/tmp/
adb shell "su -c 'sh /data/local/tmp/check.sh'"
```
What to expect:
- ImmichFrame in the foreground.
- About 25 disabled packages.
- `ok: ImmichFrame (uid …) is denied root`.
- Unknown sources `0`, both proxies `null`.
- Only your network saved.
- One listening port, `0xD027` (53287, ImmichFrame's remote control).
- No `iotv`.

---

## 9. On site

1. Plug the frame in and check that it joins the Wi-Fi and shows photos.
2. ImmichFrame (swipe down) → turn on **Lock access to these settings**.
3. Optional: **Set Active Hours** to turn the screen off at night.

---

## Server-side recommendations

- **Authentication secret.** Without it, anyone on the LAN can browse the photos through ImmichFrame. Generate one with letters and digits only, so it also works in URLs:
  ```powershell
  # PowerShell 7+: copies a random 32-character hex secret to the clipboard without showing it
  [System.Security.Cryptography.RandomNumberGenerator]::GetHexString(32, $true) | Set-Clipboard
  ```
  ```sh
  # Linux/macOS
  openssl rand -hex 16
  ```
  Set it in the ImmichFrame server's admin UI (`http://<server>:<port>/admin` → General → Authentication Secret) and in the frame's **Authorization Secret** field. Browsers use `?authsecret=<secret>` or the input box.
- **Immich API key:** a key with **read-only** permissions, limited to what ImmichFrame needs. Never use a full-access key.
- **ImmichFrame admin password:** a long random one.
- **No port forwarding.** ImmichFrame's docs recommend against exposing it to the internet. For remote access, use a VPN such as Tailscale.

---

## Undo everything

| Step | Undo |
|---|---|
| Frameo disabled | `adb shell "su -c 'pm enable net.frameo.frame'"`, wait 20 s, reboot |
| Bloat disabled | `adb shell "su -c 'pm enable <package>'"` for each package |
| Unknown sources | `adb shell "settings put secure install_non_market_apps 1"` |
| SuperSU policy | `adb shell monkey -p eu.chainfire.supersu -c android.intent.category.LAUNCHER 1`, then change *Default access* (opening the app doesn't need root) |
| ImmichFrame | `adb uninstall com.immichframe.immichframe` |
| Everything | A factory reset wipes `/data`, which re-enables all disabled apps and removes ImmichFrame and SuperSU's settings. The SuperSU 2.82 binaries in `/system` stay. |
