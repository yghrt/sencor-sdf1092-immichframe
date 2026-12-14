#!/system/bin/sh
# Run as root after every reboot while testing: start tailscaled, wait,
# then restart ImmichFrame (it may have given up before Tailscale was up).
sh /data/local/tmp/ts/ts-start.sh
sleep 20
am force-stop com.immichframe.immichframe
am start -n com.immichframe.immichframe/.MainActivity >/dev/null
echo "ImmichFrame restarted"
