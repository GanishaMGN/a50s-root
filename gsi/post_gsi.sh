#!/system/bin/sh
# ==========================================================================
# Cek pasca-boot GSI: ROM, GMS, root, modul, dan status boot.
#
# Pemakaian:
#   adb push gsi/post_gsi.sh /data/local/tmp/
#   adb shell "sh /data/local/tmp/post_gsi.sh"
# ==========================================================================
echo "== ROM =="
getprop ro.build.version.release
getprop ro.build.version.sdk
getprop ro.build.display.id
echo
echo "== GMS =="
pm list packages 2>/dev/null | grep -E "com.google.android.gms|com.android.vending|com.google.android.gsf" || echo "  TIDAK ADA GMS"
echo
echo "== versi Play Services =="
dumpsys package com.google.android.gms 2>/dev/null | grep -m1 versionName
dumpsys package com.android.vending 2>/dev/null | grep -m1 versionName
echo
echo "== root =="
su -c 'id; magisk -v' 2>&1
echo
echo "== modul =="
ls /data/adb/modules/ 2>/dev/null
echo
echo "== boot =="
getprop sys.boot_completed
cat /proc/uptime
echo "(selesai)"
