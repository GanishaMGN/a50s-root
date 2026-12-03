#!/system/bin/sh
# ==========================================================================
# Ganti kernel di dalam boot.img memakai magiskboot (header Samsung tetap).
#
# Pemakaian:
#   sh repack.sh <kernel-Image> [boot-sumber]
#
# boot-sumber default: /sdcard/Download/kit/current_boot.img
# Hasil: /data/local/tmp/kit/repack/new-boot.img
# ==========================================================================
set -e

IMG="$1"
BOOT="$2"
[ -n "$BOOT" ] || BOOT=/sdcard/Download/kit/current_boot.img

if [ -z "$IMG" ]; then
  echo "pemakaian: sh repack.sh <kernel-Image> [boot-sumber]"
  exit 1
fi
[ -f "$IMG" ]  || { echo "GAGAL: kernel tidak ada: $IMG"; exit 1; }
[ -f "$BOOT" ] || { echo "GAGAL: boot sumber tidak ada: $BOOT"; exit 1; }

MB=/data/adb/magisk/magiskboot
[ -x "$MB" ] || MB=magiskboot
command -v "$MB" >/dev/null 2>&1 || { echo "GAGAL: magiskboot tidak ditemukan"; exit 1; }

W=/data/local/tmp/kit/repack
rm -rf "$W"
mkdir -p "$W"
cd "$W"

echo "== boot sumber =="
ls -l "$BOOT"

echo "== unpack =="
cp "$BOOT" boot.img
$MB unpack boot.img
ls -l

echo "== ganti kernel =="
cp "$IMG" kernel
ls -l kernel

echo "== repack =="
$MB repack boot.img new-boot.img
ls -l new-boot.img

echo "== info header =="
$MB info new-boot.img 2>/dev/null | head -14 || true

echo "== hash =="
sha256sum new-boot.img
echo "HASIL=$W/new-boot.img"
