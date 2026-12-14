#!/system/bin/sh
# Read-only health and security check for the frame. Changes nothing.
# Run as root:
#   adb push scripts/check.sh /data/local/tmp/
#   adb shell "su -c 'sh /data/local/tmp/check.sh'"

echo "== Build"
echo "model:   $(getprop ro.product.model) / $(getprop ro.product.device)"
echo "android: $(getprop ro.build.version.release)  patch: $(getprop ro.build.version.security_patch)"
echo "build:   $(getprop ro.build.display.id)"

echo; echo "== Foreground app (expect ImmichFrame)"
dumpsys activity activities | grep -m1 mResumedActivity

echo; echo "== Disabled packages ($(pm list packages -d | wc -l))"
pm list packages -d

echo; echo "== Root policy"
echo "su version: $(su -v 2>/dev/null)"
APPUID=$(grep '^com.immichframe.immichframe ' /data/system/packages.list | while read n u rest; do echo $u; done)
if [ -n "$APPUID" ]; then
  su "$APPUID" /system/xbin/su 0 id >/dev/null 2>&1 </dev/null
  if [ $? -eq 0 ]; then echo "WARNING: ImmichFrame (uid $APPUID) CAN get root"; else echo "ok: ImmichFrame (uid $APPUID) is denied root"; fi
fi

echo; echo "== Settings"
echo "unknown sources:   $(settings get secure install_non_market_apps)  (want 0)"
echo "http_proxy:        $(settings get global http_proxy)  (want null or :0)"
echo "global proxy host: $(settings get global global_http_proxy_host)  (want null)"
echo "bluetooth_on:      $(settings get global bluetooth_on)"

echo; echo "== Wi-Fi"
dumpsys wifi | grep -m1 mWifiInfo | cut -c1-120
echo "saved networks:"
grep -e 'ssid=' -e 'key_mgmt' /data/misc/wifi/wpa_supplicant.conf

echo; echo "== Listening TCP ports (hex port, uid)"
cat /proc/net/tcp /proc/net/tcp6 | grep ' 0A ' | while read sl local rem st rest; do
  set -- $rest; echo "port 0x${local##*:}  uid $4"
done

echo; echo "== Hidden agents seen on sibling RK3126 firmware"
ls -la /system/bin/iotv /system/xbin/iotv 2>&1
