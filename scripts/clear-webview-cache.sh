#!/system/bin/sh
# Clear ImmichFrame's WebView caches (HTTP cache, service worker, GPU cache).
# Keeps ImmichFrame settings, cookies and local storage.
# Run as root:
#   adb push scripts/clear-webview-cache.sh /data/local/tmp/
#   adb shell "su -c 'sh /data/local/tmp/clear-webview-cache.sh'"

A=/data/data/com.immichframe.immichframe
am force-stop com.immichframe.immichframe
rm -rf "$A/cache/WebView" \
       "$A/app_webview/Default/Cache" \
       "$A/app_webview/Default/Code Cache" \
       "$A/app_webview/Default/GPUCache" \
       "$A/app_webview/Default/Service Worker"
am start -n com.immichframe.immichframe/.MainActivity >/dev/null
echo "WebView cache cleared, ImmichFrame restarted"
