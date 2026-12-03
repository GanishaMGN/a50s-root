#!/system/bin/sh
# ==========================================================================
# (LANJUTAN) Buat initramfs Magisk dari image yang SUDAH dipatch Magisk.
#
# Biasanya tidak perlu: kit sudah membawa initramfs yang terbukti jalan.
# Gunakan ini kalau Magisk di HP berbeda versi, atau ingin initramfs
# diambil dari perangkat sendiri.
#
# Pemakaian:
#   sh regen_initramfs.sh /sdcard/Download/magisk_patched_recovery.img
#
# Hasil: /sdcard/Download/magisk_initramfs.cpio.gz
# ==========================================================================
set -e

IMG="$1"
[ -f "$IMG" ] || {
  echo "pemakaian: sh regen_initramfs.sh <image hasil patch Magisk>"
  echo "  (recovery.img atau boot.img yang sudah dipatch aplikasi Magisk)"
  exit 1
}

MB=/data/adb/magisk/magiskboot
[ -x "$MB" ] || MB=magiskboot
W=/data/local/tmp/kit/regen
rm -rf "$W"
mkdir -p "$W"
cd "$W"

echo "== unpack =="
cp "$IMG" in.img
$MB unpack in.img
if [ ! -f ramdisk.cpio ]; then
  echo "GAGAL: image ini tidak memiliki ramdisk."
  echo "Pakai recovery.img yang dipatch Magisk (bukan boot stock A50s)."
  exit 1
fi
ls -l ramdisk.cpio

echo "== ubah RECOVERYMODE=false =="
if $MB cpio ramdisk.cpio extract .backup/.magisk cfg 2>/dev/null; then
  echo "config lama:"
  cat cfg
  sed 's/^RECOVERYMODE=.*/RECOVERYMODE=false/' cfg > cfg.new
  $MB cpio ramdisk.cpio add 000 .backup/.magisk cfg.new
  echo "config baru:"
  cat cfg.new
else
  echo "PERINGATAN: .backup/.magisk tidak ada, dibiarkan apa adanya."
fi

echo "== uji integritas cpio =="
$MB cpio ramdisk.cpio test

echo "== kompres =="
gzip -9 -n -c ramdisk.cpio > /sdcard/Download/magisk_initramfs.cpio.gz
ls -l /sdcard/Download/magisk_initramfs.cpio.gz
sha256sum /sdcard/Download/magisk_initramfs.cpio.gz
echo "SELESAI"
