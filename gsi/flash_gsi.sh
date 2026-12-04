#!/system/bin/sh
# flash_gsi.sh - persiapan flashing crDroid GSI di SM-A507FN.
#
# TIDAK dijalankan otomatis. Setiap tahap dipanggil manual:
#   su -c 'sh /data/local/tmp/flash_gsi.sh check'
#   su -c 'sh /data/local/tmp/flash_gsi.sh stage1'
#
# Tahap:
#   check   - periksa semua prasyarat, tidak mengubah apa pun
#   stage1  - tulis TWRP ke partisi recovery (BELUM menyentuh data)
#   verify  - konfirmasi recovery tertulis benar
#
# Setelah stage1, HP harus dimatikan lalu masuk TWRP manual
# (Volume Up + Power). Sisa langkah dilakukan di dalam TWRP.

GSI=/sdcard/crdroid.img
TWRP=/sdcard/twrp.img
MULTI=/sdcard/multidisabler.zip
LOG=/sdcard/flash_gsi.log

log() { echo "[$(date '+%H:%M:%S')] $*" | tee -a "$LOG"; }
die() { log "GAGAL: $*"; exit 1; }

blk() { ls -l /dev/block/by-name/"$1" 2>/dev/null | sed -n 's/.*-> \(.*\)/\1/p'; }

# Aritmetika shell Android 32-bit: angka >2 GB meluap jadi negatif.
# Semua konversi ukuran wajib lewat awk (double).
mb_from_bytes() { awk -v b="$1" 'BEGIN{printf "%.0f", b/1048576}'; }
mb_from_sectors() { awk -v s="$1" 'BEGIN{printf "%.0f", s*512/1048576}'; }

part_bytes() {
    _b=$(blk "$1"); [ -n "$_b" ] || return 1
    _s=$(cat "/sys/class/block/${_b##*/}/size" 2>/dev/null) || return 1
    [ -n "$_s" ] || return 1
    awk -v s="$_s" 'BEGIN{printf "%.0f", s*512}'
}

cmd_check() {
    log "===== PRASYARAT ====="

    [ "$(id -u)" = "0" ] || die "butuh root"
    log "root                : OK"

    M=$(getprop ro.product.model)
    D=$(getprop ro.boot.hardware)
    log "model               : $M"
    log "hardware            : $D"
    [ "$D" = "exynos9611" ] || log "PERINGATAN: hardware bukan exynos9611"

    SAR=$(getprop ro.build.system_root_image)
    log "system_root_image   : $SAR"
    [ "$SAR" = "true" ] || die "perangkat bukan SAR - panduan ini tidak berlaku"

    AB=$(getprop ro.build.ab_update)
    [ -z "$AB" ] && log "A/B                 : tidak (A-only, benar)" || log "PERINGATAN: perangkat A/B"

    log ""
    log "===== PARTISI ====="
    for n in recovery boot system vendor product userdata vbmeta; do
        B=$(blk "$n")
        if [ -n "$B" ]; then
            SZ=$(cat "/sys/class/block/${B##*/}/size" 2>/dev/null)
            log "  $n -> $B ($(mb_from_sectors "${SZ:-0}") MB)"
        else
            log "  $n -> TIDAK DITEMUKAN"
        fi
    done

    log ""
    log "===== VBMETA (harus 03000000) ====="
    VB=$(blk vbmeta)
    if [ -n "$VB" ]; then
        FL=$(dd if="$VB" bs=1 skip=120 count=4 2>/dev/null | od -An -tx4 | tr -d ' ')
        log "  flags = $FL"
        [ "$FL" = "03000000" ] && log "  verity+verification MATI - benar" \
            || log "  PERINGATAN: flags bukan 03000000, verity masih hidup"
    fi

    log ""
    log "===== BERKAS ====="
    for f in "$GSI" "$TWRP" "$MULTI"; do
        if [ -f "$f" ]; then
            SZ=$(wc -c < "$f" 2>/dev/null)
            log "  OK   $f ($(mb_from_bytes "${SZ:-0}") MB)"
        else
            log "  --   $f HILANG"
        fi
    done

    log ""
    log "===== RUANG SYSTEM ====="
    CAP=$(part_bytes system)
    if [ -n "$CAP" ]; then
        log "  kapasitas: $(mb_from_bytes "$CAP") MB"
        if [ -f "$GSI" ]; then
            G=$(wc -c < "$GSI")
            log "  GSI      : $(mb_from_bytes "$G") MB"
            FITS=$(awk -v g="$G" -v c="$CAP" 'BEGIN{print (g<=c)?"YA":"TIDAK"}')
            if [ "$FITS" = "YA" ]; then
                log "  muat     : YA (sisa $(awk -v c="$CAP" -v g="$G" 'BEGIN{printf "%.0f",(c-g)/1048576}') MB)"
            else
                log "  muat     : TIDAK - GSI lebih besar dari partisi"
            fi
        fi
    fi

    log ""
    log "===== MAGISK ====="
    log "  versi: $(magisk -v 2>/dev/null || echo 'tidak terdeteksi')"

    log ""
    log "check selesai. Tidak ada yang diubah."
}

cmd_stage1() {
    log "===== STAGE 1: tulis TWRP ke recovery ====="
    [ "$(id -u)" = "0" ] || die "butuh root"
    [ -f "$TWRP" ] || die "$TWRP tidak ada - push dulu"

    REC=$(blk recovery)
    [ -n "$REC" ] || die "partisi recovery tidak ditemukan"

    TS=$(date +%Y%m%d_%H%M%S)
    BAK="/sdcard/recovery_stock_$TS.img"
    log "backup recovery lama -> $BAK"
    dd if="$REC" of="$BAK" bs=4096 2>/dev/null || die "gagal backup recovery"
    log "  $(wc -c < "$BAK") byte"

    log "tulis TWRP..."
    dd if="$TWRP" of="$REC" bs=4096 2>/dev/null || die "gagal tulis TWRP"
    sync
    log "selesai"

    log ""
    log "===== VERIFIKASI ====="
    SZ=$(wc -c < "$TWRP")
    BLK=$((SZ / 4096))
    REM=$((SZ % 4096))
    dd if="$REC" bs=4096 count="$BLK" 2>/dev/null > /data/local/tmp/.rec.bin
    [ "$REM" -gt 0 ] && dd if="$REC" bs=1 skip=$((BLK * 4096)) count="$REM" 2>/dev/null >> /data/local/tmp/.rec.bin
    A=$(sha256sum "$TWRP" | cut -d' ' -f1)
    B=$(sha256sum /data/local/tmp/.rec.bin | cut -d' ' -f1)
    rm -f /data/local/tmp/.rec.bin
    log "  sumber : $A"
    log "  ditulis: $B"
    [ "$A" = "$B" ] && log "  COCOK" || log "  TIDAK COCOK - ulangi stage1"

    log ""
    log "SEKARANG: matikan HP, lalu Volume Up + Power sampai TWRP muncul."
    log "Kalau yang muncul OneUI lagi, TWRP gagal boot - jangan lanjut."
}

cmd_verify() {
    REC=$(blk recovery)
    [ -n "$REC" ] || die "partisi recovery tidak ditemukan"
    [ -f "$TWRP" ] || die "$TWRP tidak ada"

    SZ=$(wc -c < "$TWRP")
    BLK=$((SZ / 4096))
    REM=$((SZ % 4096))
    log "recovery: $REC ($SZ byte, $BLK blok + $REM byte)"

    # Baca PERSIS sejumlah byte image. count=blok+1 akan membaca ekor
    # sampah dari image lama dan membuat checksum selalu beda.
    dd if="$REC" bs=4096 count="$BLK" 2>/dev/null > /data/local/tmp/.rec.bin
    [ "$REM" -gt 0 ] && dd if="$REC" bs=1 skip=$((BLK * 4096)) count="$REM" 2>/dev/null >> /data/local/tmp/.rec.bin

    A=$(sha256sum "$TWRP" | cut -d' ' -f1)
    B=$(sha256sum /data/local/tmp/.rec.bin | cut -d' ' -f1)
    rm -f /data/local/tmp/.rec.bin

    log "sumber : $A"
    log "di HP  : $B"
    [ "$A" = "$B" ] && log "COCOK" || log "TIDAK COCOK"
}

case "$1" in
    check)  cmd_check ;;
    stage1) cmd_stage1 ;;
    verify) cmd_verify ;;
    *) echo "pakai: sh $0 check|stage1|verify"; exit 1 ;;
esac
