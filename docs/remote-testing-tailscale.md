# Optional: test against a remote server over Tailscale

Useful when you prepare the frame at home but the Immich/ImmichFrame server is at the destination (e.g. relatives' house) and reachable through [Tailscale](https://tailscale.com). This is **for testing only. Remove it before the frame goes on site** ([cleanup](#6-remove-everything)).

**Why it's unusual:** the Tailscale Android app requires **Android 8+**, and the frame runs 6.0.1. So this runs Tailscale's official **Linux ARM build** on the frame in *userspace-networking* mode. Apps reach the tailnet through tailscaled's built-in HTTP proxy, set as Android's global proxy.

**Limitations**
- tailscaled on Android has **no DNS** (there's no `/etc/resolv.conf`), so hostnames can't be resolved through the proxy. The proxy config below therefore sends **only IP-address traffic** through Tailscale. Use the server's **IP address** in ImmichFrame.
- tailscaled **doesn't restart after a reboot**, but the proxy setting stays. Run the after-boot script every time.

---

## 1. Download and verify

```sh
V=$(curl -s "https://pkgs.tailscale.com/stable/?mode=json" | grep -o '"TarballsVersion":"[^"]*"' | cut -d'"' -f4)
curl -LO "https://pkgs.tailscale.com/stable/tailscale_${V}_arm.tgz"
curl -s  "https://pkgs.tailscale.com/stable/tailscale_${V}_arm.tgz.sha256"; echo
sha256sum "tailscale_${V}_arm.tgz"          # must match the line above
tar -xzf "tailscale_${V}_arm.tgz"
```
PowerShell equivalent:
```powershell
$v = (Invoke-RestMethod "https://pkgs.tailscale.com/stable/?mode=json").TarballsVersion
Invoke-WebRequest "https://pkgs.tailscale.com/stable/tailscale_${v}_arm.tgz" -OutFile ts.tgz
(Get-FileHash ts.tgz -Algorithm SHA256).Hash.ToLower()
(Invoke-RestMethod "https://pkgs.tailscale.com/stable/tailscale_${v}_arm.tgz.sha256").Trim()
tar -xzf ts.tgz
```
Tested with 1.106.5. Its Go runtime runs fine on the frame's 3.10 kernel.

## 2. Push binaries and scripts

```sh
adb shell "mkdir -p /data/local/tmp/ts"
adb push tailscale_${V}_arm/tailscale tailscale_${V}_arm/tailscaled /data/local/tmp/ts/
adb push scripts/tailscale/ts-start.sh scripts/tailscale/ts-stop.sh scripts/tailscale/ts-proxy-on.sh scripts/tailscale/ts-proxy-off.sh scripts/tailscale/ts-after-boot.sh /data/local/tmp/ts/
adb shell "chmod 755 /data/local/tmp/ts/tailscale /data/local/tmp/ts/tailscaled"
```

## 3. Start, log in, accept subnet routes

```sh
adb shell "su -c 'sh /data/local/tmp/ts/ts-start.sh'"
adb shell "su -c '/data/local/tmp/ts/tailscale --socket=/data/local/tmp/ts/tailscaled.sock up --hostname=photo-frame --accept-routes --timeout=20s'"
```
Open the printed `https://login.tailscale.com/a/…` link in your browser and approve the device. If the server sits on a LAN behind a **subnet router**, that router must advertise the subnet and the route must be approved in the admin console.

```sh
adb shell "su -c '/data/local/tmp/ts/tailscale --socket=/data/local/tmp/ts/tailscaled.sock status'"
adb shell "su -c '/data/local/tmp/ts/tailscale --socket=/data/local/tmp/ts/tailscaled.sock ping -c 3 <subnet-router-name>'"
```

## 4. Turn on the proxy (IP traffic only)

[`ts-proxy-on.sh`](../scripts/tailscale/ts-proxy-on.sh) sets Android's global proxy to `127.0.0.1:1055`, with the bypass list `*a,*b,…,*z`. Every hostname ends in a letter and no IP address does, so named sites (weather icons, NTP, …) go direct, and only IP addresses (tailnet `100.x`, routed LANs) use Tailscale. **Android 6 only reads the bypass list at boot.**

```sh
adb shell "sh /data/local/tmp/ts/ts-proxy-on.sh"
adb reboot
# after boot:
adb shell "su -c 'sh /data/local/tmp/ts/ts-after-boot.sh'"
```
Then set the ImmichFrame URL to the server's IP address, e.g. `http://192.168.1.50:8080`.

## 5. After every reboot

```sh
adb shell "su -c 'sh /data/local/tmp/ts/ts-after-boot.sh'"
```

## 6. Remove everything

```sh
adb shell "sh /data/local/tmp/ts/ts-proxy-off.sh"
adb shell "su -c '/data/local/tmp/ts/tailscale --socket=/data/local/tmp/ts/tailscaled.sock logout'"
adb shell "su -c 'sh /data/local/tmp/ts/ts-stop.sh'"
adb shell "su -c 'rm -r /data/local/tmp/ts'"
```
Delete the device in the Tailscale admin console, and confirm with `scripts/check.sh` that both proxy values are `null`.
