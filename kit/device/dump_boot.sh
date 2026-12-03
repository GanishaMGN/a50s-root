#!/system/bin/sh
# ==========================================================================
# Simpan partisi boot saat ini ke /sdcard/Download.
#
# Pemakaian:
#   sh dump_boot.sh                       -> boot_backup_<tanggal>.img
#   sh dump_boot.sh /path/keluaran.img    -> path tertentu
# ==========================================================================
set -e

DEV=/dev/block/by-name/boot
[ -e "$DEV" ] || DEV=/dev/block/sda14

OUT="$1"
if [ -z "$OUT" ]; then
  STAMP=$(date +%Y%m%d_%H%M%S)
  OUT="/sdcard/Download/boot_backup_$STAMP.img"
fi

echo "== backup boot =="
echo "partisi : $DEV"
dd if="$DEV" of="$OUT" bs=1M 2>/dev/null
sync

SZ=$(stat -c %s "$OUT")
HASH=$(sha256sum "$OUT" | awk '{print $1}')
echo "file    : $OUT"
echo "ukuran  : $SZ byte"
echo "sha256  : $HASH"
