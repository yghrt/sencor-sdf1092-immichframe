# Troubleshooting

- [Frame sees the Wi-Fi but never connects](#frame-sees-the-wi-fi-but-never-connects)
- [Connected, but "Connecting to server…" forever](#connected-but-connecting-to-server-forever)
- [Black screen after boot](#black-screen-after-boot)
- [Weather icons missing right after power-up](#weather-icons-missing-right-after-power-up)
- [Web UI looks broken or unstyled](#web-ui-looks-broken-or-unstyled)
- [Frameo is back after a reboot](#frameo-is-back-after-a-reboot)
- [SuperSU wrote recovery files](#supersu-wrote-recovery-files)
- [Commands get mangled (quotes, `$?`)](#commands-get-mangled)
- [Hidden settings screen opened by itself](#hidden-settings-screen-opened-by-itself)

---

## Frame sees the Wi-Fi but never connects

**Symptom:** the network shows up in the list with a strong signal, but connecting fails ("Wi-Fi connection error"), whatever the security setting: open, WPA2 or a router's "IoT" network.

**Diagnose:** read the Wi-Fi driver log:
```sh
adb shell "su -c dmesg" | grep -E "wlan0: (authenticate|direct probe|send auth|authenticated|associated|authentication with)"
```
- `send auth to … → authenticated → associated`: working.
- `direct probe to … (try 1/3 … 3/3)` then `authentication with … timed out`: the frame **never receives a reply** from the access point, not even to its first request.

**Cause found on the test unit:** a **Wi-Fi 7 router (TP-Link Archer BE3600) with MLO enabled.** On a dual-band router, the MLO network includes 2.4 GHz. While MLO was on, the router never answered the frame on *any* of its 2.4 GHz networks, guest and IoT included. The MLO network's hidden 2.4 GHz part shows up on the frame as a hidden SSID with `[WPA2--CCMP]` (a key type it doesn't recognize). **Turning MLO off fixed it immediately.**

**Fix, in order:**
1. Turn MLO off, or limit it to 5/6 GHz. TP-Link Deco BE65 users report its MLO already uses only 5/6 GHz by default.
2. Use a 2.4 GHz network with WPA2 (or WPA2/WPA3 mixed). Not WPA3-only, not Enhanced Open (OWE).
3. If it still fails, try a 2.4 GHz mode that includes 802.11b/g/n and a fixed channel (1, 6 or 11) at 20 MHz.

The router's own system log typically shows nothing in this case, because no association ever happens.

---

## Connected, but "Connecting to server…" forever

- **The server isn't reachable from that network.** Guest networks often block the LAN. Check from another device on the same Wi-Fi.
- **A leftover proxy** (if you used [remote testing](remote-testing-tailscale.md)). Both of these should print `null`:
  ```sh
  adb shell "settings get global http_proxy; settings get global global_http_proxy_host"
  ```
  To clear it, run `scripts/tailscale/ts-proxy-off.sh`.
- **Wrong authorization secret:** compare the frame's secret with the server's.

## Black screen after boot

ImmichFrame can start before the network or server is ready and stall on a black screen. Restart it:
```sh
adb shell "am force-stop com.immichframe.immichframe; input keyevent KEYCODE_HOME"
```

## Weather icons missing right after power-up

The frame has **no clock chip**. Every boot starts at 1970, jumps to a 2021 default date at about 25 s, and gets the real time from the network only after Wi-Fi connects (about 36 s on the test unit). HTTPS requests made before that fail certificate checks, so weather icons can be missing for the first load. They may appear on a later refresh; restarting ImmichFrame (`adb shell "am force-stop com.immichframe.immichframe; input keyevent KEYCODE_HOME"`) loads them for sure. If the router is down when the frame starts, the date stays wrong until Wi-Fi returns. Check with:
```sh
adb shell date
```
Timeline details: [device report → Clock and boot timing](device-report.md#clock-and-boot-timing).

## Web UI looks broken or unstyled

ImmichFrame's WebView may have cached an old stylesheet, for example after a server update. Clear the cache (settings are kept):
```sh
adb push scripts/clear-webview-cache.sh /data/local/tmp/
adb shell "su -c 'sh /data/local/tmp/clear-webview-cache.sh'"
```

## Frameo is back after a reboot

- **Rebooted too soon after `pm disable`.** Android saves package state to `/data/system/users/0/package-restrictions.xml` with a delay of up to about 10 s. Wait 20 s before rebooting, and check:
  ```sh
  adb shell "su -c 'grep enabledCaller /data/system/users/0/package-restrictions.xml'"
  ```
- **After a factory reset**, every disabled package is enabled again. Redo the [setup guide](setup.md) from step 4.

## SuperSU wrote recovery files

If SuperSU took the TWRP/CWM path, it leaves `/cache/recovery/command` (`--update_package=/cache/recovery/update.zip`) and its installer files behind. A boot into stock recovery would then try to flash them. Remove them:
```sh
adb shell "su -c 'rm -f /cache/recovery/*'"
```

## Commands get mangled

- The frame's toolbox has **no `awk`, `sed` or `cut`**, and `pidof` ignores its argument.
- Quotes nested three levels deep (PowerShell → adb → `su -c`) often break. Push a script and run it with `su -c 'sh /data/local/tmp/script.sh'`.
- In PowerShell, write `$?` as `` `$? `` inside double-quoted strings.
- Git Bash on Windows rewrites `/data/...` paths. Set `MSYS_NO_PATHCONV=1` before `adb push`.

## Hidden settings screen opened by itself

ImmichFrame runs an **unauthenticated remote-control HTTP server on port 53287** (`/next`, `/previous`, `/pause`, `/on`, `/off`, `/brightness`, `/settings`). Any device on the LAN can call it. `/settings` opens the settings screen on the frame. It can't change the server URL or secret, so turning on **Lock access to these settings** limits what can be done from there.
