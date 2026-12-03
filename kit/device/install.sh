#!/system/bin/sh
# ==========================================================================
# Tulis image boot ke partisi boot, dengan backup + cek ukuran + verifikasi.
#
# Pemakaian:
#   sh install.sh <boot.img>
#
# Pengaman:
#   - ukuran image harus SAMA dengan ukuran partisi boot
#   - partisi boot lama otomatis dibackup ke /sdcard/Download/boot_backup_*.img
#   - setelah menulis, isi partisi dibaca ulang dan hash-nya dibandingkan
# ==========================================================================
set -e

IMG="$1"
DEV=/dev/block/by-name/boot
[ -e "$DEV" ] || DEV=/dev/block/sda14

if [ -z "$IMG" ]; then
  echo "pemakaian: sh install.sh <boot.img>"
  exit 1
fi
[ -f "$IMG" ] || { echo "GAGAL: image tidak ada: $IMG"; exit 1; }

PSZ=$(blockdev --getsize64 "$DEV")
ISZ=$(stat -c %s "$IMG")
echo "partisi boot : $PSZ byte ($DEV)"
echo "image        : $ISZ byte"
if [ "$PSZ" != "$ISZ" ]; then
  echo "GAGAL: ukuran image tidak sama dengan partisi boot."
  echo "Tidak ada yang ditulis."
  exit 1
fi

STAMP=$(date +%Y%m%d_%H%M%S)
BK="/sdcard/Download/boot_backup_$STAMP.img"
echo "== backup boot lama =="
dd if="$DEV" of="$BK" bs=1M 2>/dev/null
sync
echo "file   : $BK"
echo -n "sha256 : "; sha256sum "$BK" | awk '{print $1}'

echo "== tulis image baru =="
dd if="$IMG" of="$DEV" bs=1M 2>/dev/null
sync
sleep 1

echo "== verifikasi baca ulang =="
SRC=$(sha256sum "$IMG" | awk '{print $1}')
DST=$(dd if="$DEV" bs=1M 2>/dev/null | sha256sum | awk '{print $1}')
echo "partisi : $DST"
echo "sumber  : $SRC"
if [ "$DST" != "$SRC" ]; then
  echo "GAGAL: isi partisi tidak sama dengan image!"
  echo "Boot lama masih tersimpan di: $BK"
  exit 1
fi

echo "OK: partisi boot sudah berisi image baru."
echo "restore: sh restore.sh $BK"
echo "BACKUP=$BK"
