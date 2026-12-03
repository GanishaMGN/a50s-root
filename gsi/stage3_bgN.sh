#!/sbin/sh
# stage3_bgN.sh - tulis GSI crDroid 10.13 **bgN (GApps)** ke partisi system.
# Bedanya dengan bvN: image ini membawa Google Play Services + Play Store,
# sama seperti ROM Redmi yang terbukti memunculkan promo Grab.
#
#   sh /tmp/stage3_bgN.sh status   -> laporan saja
#   sh /tmp/stage3_bgN.sh write    -> dd GSI + verifikasi sha256
#
# Boot partition TIDAK disentuh: Magisk 31.1 tetap aktif setelah reboot.

GSI=/sdcard/crdroid_bgN.img
LOG=/tmp/stage3.log
log() { echo "[$(date '+%H:%M:%S')] $*" | tee -a "$LOG"; }
die() { log "GAGAL: $*"; exit 1; }

blk() { ls -l /dev/block/by-name/"$1" 2>/dev/null | sed -n 's/.*-> \(.*\)/\1/p'; }
mb() { awk -v b="$1" 'BEGIN{printf "%.0f", b/1048576}'; }

cmd_status() {
    log "== STATUS (bgN) =="
    SYS=$(blk system); UD=$(blk userdata)
    log "  system  : $SYS"
    log "  userdata: $UD"
    if [ -f "$GSI" ]; then log "  GSI     : $(mb "$(wc -c < "$GSI")") MB"; else log "  GSI     : TIDAK ADA di $GSI"; fi
    log "  mount   : $(mount | grep -E ' /(system|data|vendor) ' | cut -d' ' -f1-3 | tr '\n' '|')"
    log "(selesai)"
}

cmd_write() {
    [ "$(id -u)" = "0" ] || die "butuh root"
    [ -f "$GSI" ] || die "$GSI tidak ada"
    SYS=$(blk system); [ -n "$SYS" ] || die "partisi system tidak ditemukan"

    SZ=$(wc -c < "$GSI")
    CAP=$(awk -v s="$(cat /sys/class/block/$(basename $SYS)/size)" 'BEGIN{printf "%.0f", s*512}')
    log "system  $SYS : $(mb "$CAP") MB"
    log "GSI bgN     : $(mb "$SZ") MB  ($SZ byte)"
    [ "$SZ" -le "$CAP" ] || die "GSI lebih besar dari partisi"

    umount /system 2>/dev/null
    umount /system_root 2>/dev/null
    if mount | grep -q " $SYS "; then die "partisi system masih ter-mount"; fi

    log "menulis GSI bgN (~3 GB, 1-3 menit)..."
    dd if="$GSI" of="$SYS" bs=4194304 2>&1 | tail -1 | tee -a "$LOG"
    sync
    log "tulis selesai"

    log ""
    log "== VERIFIKASI =="
    SEC=$(expr "$SZ" / 512)
    REM=$(expr "$SZ" % 512)
    if [ "$REM" != "0" ]; then
        log "  ukuran bukan kelipatan 512 ($REM byte) - verifikasi dilewati"
        return 1
    fi
    log "  sha256 sumber..."
    A=$(sha256sum "$GSI" | cut -d' ' -f1)
    log "  baca balik ($SEC sektor)..."
    B=$(dd if="$SYS" bs=512 count="$SEC" 2>/dev/null | sha256sum | cut -d' ' -f1)
    log "  sumber : $A"
    log "  di HP  : $B"
    [ "$A" = "$B" ] || die "TIDAK COCOK - tulis ulang"
    log "  COCOK"

    MAGIC=$(dd if="$SYS" bs=1 skip=1080 count=4 2>/dev/null | od -An -tx1 | tr -d ' \n')
    log "  ext4 magic: $MAGIC (harus 53ef0100)"
    [ "$MAGIC" = "53ef0100" ] || die "superblock ext4 rusak"

    # cek cepat GMS ada di image yang baru ditulis (string PrebuiltGmsCore)
    log "  cek GMS di partisi..."
    if dd if="$SYS" bs=1048576 count=3500 2>/dev/null | strings | grep -q "PrebuiltGmsCore"; then
        log "  GMS terdeteksi: ya"
    else
        log "  GMS terdeteksi: TIDAK (periksa lagi setelah boot)"
    fi
    log "  system siap."
}

case "$1" in
    status) cmd_status ;;
    write)  cmd_write ;;
    *) echo "pakai: sh $0 status|write"; exit 1 ;;
esac
