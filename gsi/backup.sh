#!/system/bin/sh
# Backup terverifikasi sebelum flashing GSI.
# Menyalin semua yang tidak bisa dipulihkan otomatis ke /sdcard/gsi-backup/
# lalu membuat manifest + checksum.

OUT=/sdcard/gsi-backup
mkdir -p "$OUT"

log() { echo "[$(date '+%H:%M:%S')] $1"; }

# pm/settings kadang gagal dengan "Failed transaction (2147483646)" kalau
# stdout langsung diarahkan ke file di /sdcard (FUSE). Perintah itu memberi
# fd-nya ke system_server lewat binder, dan fd FUSE ditolak. Pipe memutus itu.
try() {
    _out="$1"; shift
    _i=0
    while [ "$_i" -lt 3 ]; do
        "$@" 2>/dev/null | cat > "$_out"
        if [ -s "$_out" ] && ! grep -q "Failed transaction" "$_out" 2>/dev/null; then
            return 0
        fi
        _i=$((_i + 1))
        sleep 2
    done
    return 1
}

log "== 1. Daftar paket terpasang =="
try "$OUT/packages_f.txt" pm list packages -f && log "   packages_f OK"
try "$OUT/packages.txt" pm list packages && log "   $(wc -l < "$OUT/packages.txt") paket"
pm list packages -d 2>/dev/null | cat > "$OUT/packages_disabled.txt"
log "   $(wc -l < "$OUT/packages.txt") paket"

log "== 2. Daftar paket yang di-debloat =="
for f in /sdcard/Download/debloat_removed.txt /sdcard/Download/debloat_google.txt \
         /sdcard/Download/turbo_disabled.txt; do
    [ -f "$f" ] && cp -f "$f" "$OUT/" && log "   $(basename $f)"
done

log "== 3. Pengaturan Android =="
try "$OUT/settings_global.txt" settings list global && log "   global OK"
try "$OUT/settings_secure.txt" settings list secure && log "   secure OK"
try "$OUT/settings_system.txt" settings list system && log "   system OK"

log "== 4. Properti sistem =="
getprop | cat > "$OUT/getprop.txt"
log "   $(wc -l < "$OUT/getprop.txt") properti"

log "== 5. Data hbspoof (persona + lisensi) =="
if [ -d /data/adb/hbspoof ]; then
    tar -czf "$OUT/hbspoof.tar.gz" -C /data/adb hbspoof 2>/dev/null \
        && log "   hbspoof.tar.gz $(du -h "$OUT/hbspoof.tar.gz" | awk '{print $1}')"
fi

log "== 6. Modul Magisk =="
tar -czf "$OUT/magisk_modules.tar.gz" -C /data/adb modules magisk 2>/dev/null \
    && log "   magisk_modules.tar.gz $(du -h "$OUT/magisk_modules.tar.gz" | awk '{print $1}')"

log "== 7. Partisi boot & recovery (cadangan langsung) =="
dd if=/dev/block/by-name/boot     of="$OUT/boot_current.img"     bs=1M 2>/dev/null
dd if=/dev/block/by-name/recovery of="$OUT/recovery_stock.img"   bs=1M 2>/dev/null
log "   boot: $(ls -lh "$OUT/boot_current.img" | awk '{print $5}')"
log "   recovery: $(ls -lh "$OUT/recovery_stock.img" | awk '{print $5}')"

log "== 8. JSON daftar aplikasi yang dipasang user =="
try "$OUT/packages_thirdparty.txt" pm list packages -3 && log "   $(wc -l < "$OUT/packages_thirdparty.txt") aplikasi pihak ketiga"

log "== 9. Manifest + checksum =="
{
    echo "Backup A50s - $(date)"
    echo "Build: $(getprop ro.build.display.id)"
    echo "Fingerprint: $(getprop ro.build.fingerprint)"
    echo "Model: $(getprop ro.product.model)"
    echo "Packages: $(wc -l < "$OUT/packages.txt")"
    echo ""
    echo "== Isi =="
    ls -lh "$OUT"
} > "$OUT/MANIFEST.txt"

cd "$OUT" && sha256sum * > SHA256SUMS 2>/dev/null

log "== SELESAI =="
log "Total: $(du -sh "$OUT" | awk '{print $1}')"
echo
echo "Isi $OUT :"
ls -lh "$OUT" | tail -n +2
