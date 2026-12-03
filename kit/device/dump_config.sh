#!/system/bin/sh
# ==========================================================================
# Simpan config kernel perangkat ini ke /sdcard/Download/a50s.config
# (dipakai untuk build ulang yang paling cocok dengan HP ini).
# ==========================================================================
OUT=/sdcard/Download/a50s.config

if [ -r /proc/config.gz ]; then
  zcat /proc/config.gz > "$OUT"
elif [ -r "/boot/config-$(uname -r)" ]; then
  cat "/boot/config-$(uname -r)" > "$OUT"
else
  echo "GAGAL: config kernel tidak tersedia di perangkat ini."
  exit 1
fi

echo "tersimpan : $OUT"
echo -n "baris     : "; wc -l < "$OUT"
echo -n "sha256    : "; sha256sum "$OUT" | awk '{print $1}'
