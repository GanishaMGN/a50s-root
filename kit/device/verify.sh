#!/system/bin/sh
# ==========================================================================
# Cetak status perangkat, kernel, dan root.
# ==========================================================================
echo "== PERANGKAT =="
echo -n "model      : "; getprop ro.product.model
echo -n "device     : "; getprop ro.product.device
echo -n "serial     : "; getprop ro.serialno
echo -n "build      : "; getprop ro.build.display.id
echo -n "fingerprint: "; getprop ro.build.fingerprint
echo
echo "== BOOT =="
echo -n "bootreason : "; getprop ro.boot.bootreason
echo -n "cmdline    : "; tr ' ' '\n' < /proc/cmdline 2>/dev/null | grep -E '^(skip_initramfs|androidboot.bootmode|root=)' | tr '\n' ' '; echo
echo -n "versi      : "; uname -r
cat /proc/version
echo
echo "== ROOT =="
if command -v su >/dev/null 2>&1; then
  su -c 'id'
  echo -n "magisk     : "; su -c 'magisk -V' 2>/dev/null
  echo -n "selinux    : "; getenforce
  echo "modul      :"
  su -c 'ls /data/adb/modules 2>/dev/null' | sed 's/^/  - /'
else
  echo "su tidak ditemukan -> belum root"
fi
echo
echo "== KERNEL PANIC? =="
dmesg 2>/dev/null | grep -E "Kernel panic|Oops|Internal error" | head -3
echo "(selesai)"
