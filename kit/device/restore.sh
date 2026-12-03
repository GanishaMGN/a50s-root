#!/system/bin/sh
# ==========================================================================
# Kembalikan partisi boot dari backup.
#
# Pemakaian:
#   sh restore.sh                 -> backup terbaru di /sdcard/Download
#   sh restore.sh /path/file.img  -> file tertentu
# ==========================================================================
set -e

DEV=/dev/block/by-name/boot
[ -e "$DEV" ] || DEV=/dev/block/sda14

IMG="$1"
if [ -z "$IMG" ]; then
  IMG=$(ls -t /sdcard/Download/boot_backup_*.img 2>/dev/null | head -1)
fi
if [ -z "$IMG" ] || [ ! -f "$IMG" ]; then
  echo "GAGAL: tidak ada file backup."
  echo "Backup yang tersedia:"
  ls -l /sdcard/Download/boot_backup_*.img 2>/dev/null
  exit 1
fi

PSZ=$(blockdev --getsize64 "$DEV")
ISZ=$(stat -c %s "$IMG")
echo "partisi boot : $PSZ byte ($DEV)"
echo "file restore : $IMG ($ISZ byte)"
if [ "$PSZ" != "$ISZ" ]; then
  echo "GAGAL: ukuran file bukan ukuran partisi boot. Dibatalkan."
  exit 1
fi

echo "== tulis =="
dd if="$IMG" of="$DEV" bs=1M 2>/dev/null
sync
sleep 1

echo "== verifikasi =="
SRC=$(sha256sum "$IMG" | awk '{print $1}')
DST=$(dd if="$DEV" bs=1M 2>/dev/null | sha256sum | awk '{print $1}')
echo "partisi : $DST"
echo "sumber  : $SRC"
if [ "$DST" != "$SRC" ]; then
  echo "GAGAL: verifikasi restore tidak cocok!"
  exit 1
fi
echo "OK: boot dikembalikan. Reboot sekarang."
