#!/sbin/sh
# stage2_flash.sh - tulis GSI crDroid ke partisi system, verifikasi, lalu
# siapkan /data. Dijalankan dari TWRP.
#
#   sh /tmp/stage2_flash.sh status   -> laporan saja, tidak mengubah apa pun
#   sh /tmp/stage2_flash.sh write    -> dd GSI ke system + verifikasi sha256
#   sh /tmp/stage2_flash.sh vendor   -> matikan HAL Samsung yang tak berguna di GSI
#   sh /tmp/stage2_flash.sh data     -> format /data f2fs (MENGHAPUS SEMUA)
#
# Urutan: write -> vendor -> data
#
# Catatan: shell Android 32-bit, angka >2 GB meluap. Semua aritmetika
# ukuran lewat awk (double). Jangan pakai $(( )) untuk byte.

GSI=/sdcard/crdroid.img
LOG=/tmp/stage2.log
log() { echo "[$(date '+%H:%M:%S')] $*" | tee -a "$LOG"; }
die() { log "GAGAL: $*"; exit 1; }

blk() { ls -l /dev/block/by-name/"$1" 2>/dev/null | sed -n 's/.*-> \(.*\)/\1/p'; }
mb() { awk -v b="$1" 'BEGIN{printf "%.0f", b/1048576}'; }
kb() { awk -v b="$1" 'BEGIN{printf "%.1f", b/1048576}'; }

cmd_status() {
    log "== STATUS =="
    SYS=$(blk system); UD=$(blk userdata)
    log "  system  : $SYS"
    log "  userdata: $UD"
    if [ -f "$GSI" ]; then log "  GSI     : $(mb "$(wc -c < "$GSI")") MB"; fi
    log "  mount   : $(mount | grep -E ' /(system|data|vendor) ' | cut -d' ' -f1-3 | tr '\n' '|')"
    log "  crypto  : state='$(getprop ro.crypto.state)' type='$(getprop ro.crypto.type)'"
    log "(selesai)"
}

cmd_write() {
    [ "$(id -u)" = "0" ] || die "butuh root"
    [ -f "$GSI" ] || die "$GSI tidak ada"
    SYS=$(blk system) || die "partisi system tidak ditemukan"
    [ -n "$SYS" ] || die "partisi system tidak ditemukan"

    SZ=$(wc -c < "$GSI")
    CAP=$(awk -v s="$(cat /sys/class/block/$(basename $SYS)/size)" 'BEGIN{printf "%.0f", s*512}')
    log "system  $SYS : $(mb "$CAP") MB"
    log "GSI         : $(mb "$SZ") MB  ($SZ byte)"
    # Catatan: awk di TWRP segfault kalau program memakai exit/int() dengan
    # angka >2 GB. Perbandingan [-] shell aman (dites sampai 9,9 miliar).
    [ "$SZ" -le "$CAP" ] || die "GSI lebih besar dari partisi"

    # System tidak boleh ter-mount saat ditulis
    umount /system 2>/dev/null
    umount /system_root 2>/dev/null
    if mount | grep -q " $SYS "; then die "partisi system masih ter-mount"; fi

    log "menulis GSI (2,7 GB, ~1-3 menit)..."
    dd if="$GSI" of="$SYS" bs=4194304 2>&1 | tail -1 | tee -a "$LOG"
    sync
    log "tulis selesai"

    log ""
    log "== VERIFIKASI =="
    # head -c gagal untuk offset >2 GB di toybox TWRP, dan cmp di sini rusak
    # (melaporkan sama untuk byte yang beda). Yang terbukti benar: dd bs=512
    # dengan jumlah sektor pasti, lalu bandingkan sha256 dengan hash file.
    SEC=$(expr "$SZ" / 512)
    REM=$(expr "$SZ" % 512)
    if [ "$REM" != "0" ]; then
        log "  ukuran GSI bukan kelipatan 512 ($REM byte sisa) - verifikasi dilewati"
        return 1
    fi
    log "  menghitung sha256 sumber..."
    A=$(sha256sum "$GSI" | cut -d' ' -f1)
    log "  membaca balik partisi ($SEC sektor, ~1 menit)..."
    B=$(dd if="$SYS" bs=512 count="$SEC" 2>/dev/null | sha256sum | cut -d' ' -f1)
    log "  sumber : $A"
    log "  di HP  : $B"
    [ "$A" = "$B" ] || die "TIDAK COCOK - jangan lanjut, tulis ulang"
    log "  COCOK"

    MAGIC=$(dd if="$SYS" bs=1 skip=1080 count=4 2>/dev/null | od -An -tx1 | tr -d ' \n')
    log "  ext4 magic: $MAGIC (harus 53ef0100)"
    [ "$MAGIC" = "53ef0100" ] || die "superblock ext4 rusak"
    log "  system siap."
}

# Matikan HAL Samsung yang butuh TEE (TIMA/teegris). Di GSI dengan verity
# mati, service ini gagal terus dan membanjiri log; sebagian membuat
# boot tertahan.
cmd_vendor() {
    VEN=$(blk vendor); [ -n "$VEN" ] || die "partisi vendor tidak ditemukan"
    mount | grep -q " $VEN " || mount -o rw "$VEN" /vendor 2>/dev/null
    mount | grep -q " /vendor " || die "vendor gagal di-mount"

    BAK=/tmp/vendor-backup
    mkdir -p "$BAK"
    for f in /vendor/etc/init/vaultkeeper_common.rc /vendor/etc/init/cass.rc \
             /vendor/etc/init/pa_daemon_teegris.rc /vendor/etc/vintf/manifest.xml; do
        [ -f "$f" ] && cp -f "$f" "$BAK/$(echo $f | tr '/' '_')"
    done
    log "backup vendor -> $BAK"

    # vold/vaultkeeper: enkripsi TEE Samsung, tak dipakai GSI
    for f in /vendor/etc/init/vaultkeeper*.rc; do
        [ -f "$f" ] || continue
        grep -q "^#disabled-by-gsi" "$f" && { log "  $(basename $f): sudah"; continue; }
        printf '#disabled-by-gsi\n' >> "$f"
        sed -i 's/^\([^#]\)/#\1/' "$f"
        log "  $(basename $f): dimatikan"
    done

    # cass: jembatan RIL ke vaultkeeper
    for f in /vendor/etc/init/cass*.rc; do
        [ -f "$f" ] || continue
        grep -q "^#disabled-by-gsi" "$f" && { log "  $(basename $f): sudah"; continue; }
        printf '#disabled-by-gsi\n' >> "$f"
        sed -i 's/^\([^#]\)/#\1/' "$f"
        log "  $(basename $f): dimatikan"
    done

    # proca (process authentication) - sudah dikomentari di stock
    for f in /vendor/etc/init/pa_daemon*.rc; do
        [ -f "$f" ] || continue
        log "  $(basename $f): $(grep -c '^service' $f) service aktif"
    done

    sync
    log "vendor selesai (backup di $BAK)"
}

cmd_data() {
    UD=$(blk userdata); [ -n "$UD" ] || die "partisi userdata tidak ditemukan"
    log "== FORMAT DATA =="
    log "  target: $UD  ($(mb $(awk -v s="$(cat /sys/class/block/$(basename $UD)/size)" 'BEGIN{printf "%.0f", s*512}')) MB)"
    log "  INI MENGHAPUS SEMUA DATA USER, TERMASUK /sdcard"

    umount /sdcard /data 2>/dev/null
    sleep 1
    if mount | grep -q " $UD "; then die "userdata masih ter-mount"; fi
    # Pastikan tidak ada /data loop / sdcard yang menahan
    umount /data/user/0 /mnt/runtime/*  2>/dev/null
    umount -l /data 2>/dev/null
    sleep 1

    # Stock fstab: f2fs, quota, resgid=5678, reserve_root=32768.
    # f2fs-tools di TWRP 3.5.2 hanya mengenal -O quota; extra_attr dan
    # sb_checksum ditolak ("Wrong features"). Sudah diuji: format + mount
    # dengan opsi fstab asli berhasil, quota aktif.
    log "  mkfs.f2fs -f -O quota ..."
    # Jangan pipe ke tee: $? akan menangkap exit tee, bukan mkfs.
    mkfs.f2fs -f -O quota "$UD" > /tmp/mkfs.out 2>&1
    RC=$?
    tail -6 /tmp/mkfs.out | tee -a "$LOG"
    [ $RC -eq 0 ] || die "mkfs.f2fs gagal (exit $RC)"
    sync

    log "  mount uji..."
    mount -t f2fs "$UD" /data || die "data tidak bisa di-mount setelah format"
    # Verifikasi benar-benar kosong, bukan data lama.
    USED=$(df /data 2>/dev/null | tail -1 | awk '{print $3}')
    log "  terpakai: ${USED:-?} KB (harus kecil)"
    [ -d /data/adb ] && die "data lama masih ada - format tidak berhasil"
    if [ -f /data/system/packages.xml ] || [ -f /data/system/locksettings.db ]; then
        die "database system lama masih ada - format tidak berhasil"
    fi
    mkdir -p /data/media/0
    chown -R media_rw:media_rw /data/media 2>/dev/null
    chmod 0770 /data/media /data/media/0 2>/dev/null
    log "  $(df -h /data | tail -1)"
    umount /data
    log "  data siap (kosong, siap boot pertama)."
}

case "$1" in
    status) cmd_status ;;
    write)  cmd_write ;;
    vendor) cmd_vendor ;;
    data)   cmd_data ;;
    *) echo "pakai: sh $0 status|write|vendor|data"; exit 1 ;;
esac
