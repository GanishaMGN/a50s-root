#!/system/bin/sh
# ==========================================================================
# Cetak status Magisk: aplikasi, core, Zygisk/DenyList, dan modul.
#
# Pemakaian (dari PC):
#   adb shell "su -c 'sh /data/local/tmp/kit/magisk_state.sh'"
# ==========================================================================
echo "== MAGISK APP =="
pm list packages 2>/dev/null | grep -iE "magisk|topjohnwu"
echo
echo "== VERSI APLIKASI =="
dumpsys package com.topjohnwu.magisk 2>/dev/null | grep -E "versionName|versionCode|firstInstallTime|lastUpdateTime" | head -6
echo
echo "== MAGISK CORE =="
magisk -v 2>/dev/null
magisk -V 2>/dev/null
/data/adb/magisk/magisk -v 2>/dev/null
echo
echo "== ZYGISK / DENYLIST =="
magisk --sqlite "SELECT * FROM settings" 2>/dev/null
echo
echo "== MODUL =="
ls -la /data/adb/modules/ 2>/dev/null
ls -la /data/adb/modules_update/ 2>/dev/null
echo
echo "== ZIP MODUL DI DOWNLOAD =="
ls -l /sdcard/Download/*.zip 2>/dev/null
ls -l /sdcard/Download/Magisk* 2>/dev/null
echo "(selesai)"
