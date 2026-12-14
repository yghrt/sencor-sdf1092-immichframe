#!/system/bin/sh
# Disable unused / unwanted system apps on the Sencor SDF1092 (Android 6.0.1, RK3126).
# Run as root on the frame:
#   adb push scripts/disable-bloat.sh /data/local/tmp/
#   adb shell "su -c 'sh /data/local/tmp/disable-bloat.sh'"
# Then WAIT ~20 s before rebooting: Android writes package state to disk lazily.
# Undo a package:  su -c 'pm enable <package>'

PKGS="
com.adups.fota
com.adups.fota.sysoper
android.rockchip.update.service
com.DeviceTest
com.cghs.stresstest
com.android.browser
com.android.htmlviewer
com.android.gallery3d
com.android.music
com.android.musicfx
android.rk.RockVideoPlayer
com.android.soundrecorder
com.android.rk.mediafloat
com.android.galaxy4
com.android.noisefield
com.android.phasebeam
com.android.wallpaper.holospiral
com.android.wallpaper.livepicker
com.svox.pico
jp.co.omronsoft.openwnn
com.android.printspooler
com.android.bluetoothmidiservice
com.android.providers.downloads.ui
"

for p in $PKGS; do
  if pm list packages | grep -q "^package:$p\$"; then
    pm disable "$p"
  else
    echo "skip (not installed): $p"
  fi
done

echo
echo "Disabled packages now:"
pm list packages -d
echo
echo "Wait ~20 seconds before rebooting so the change is saved."
