# GSI crDroid untuk A50s

Folder ini berisi skrip dan catatan untuk memasang **crDroid 10.13 GSI**
(Android 14) di SM-A507FN. Ini bagian opsional — root tidak membutuhkannya.

> **Cara standar (disarankan):** flash ROM ZIP di TWRP —
> [`docs/10-rom-zip.md`](../docs/10-rom-zip.md). ZIP itu sudah membawa GApps,
> boot Magisk, dan vbmeta. Folder `gsi/` ini adalah jalur manual untuk yang
> ingin memasang hanya `system` dan mempertahankan boot yang ada.

---

## 1. Ringkasan

| Hal | Nilai |
|---|---|
| ROM | crDroid 10.13 GSI (Android 14, SDK 34) |
| Varian | `arm64_bvN` (vanilla) / `arm64_bgN` (GApps) |
| Filesystem | ext4, 4 KiB block |
| Layout | SAR (system-as-root) |
| Partisi system | ±5.260 MB |
| `bvN` | 2.874.834.944 B (2,68 GB) |
| `bgN` | 3.572.166.656 B (3,33 GB) |
| VNDK | v28–v34 (vendor HP = v30) |
| dm-verity/AVB | sudah mati (`flags=0x03000000`) |
| Fingerprint GSI | `google/treble_arm64_*` |

Varian `bgN` membawa **Google Play Services + Play Store**; `bvN` tidak.
Kalau butuh GMS, pilih `bgN`.

---

## 2. Berkas

```
gsi/
├── README.md
├── backup.sh                       backup sebelum flashing
├── flash_gsi.sh                    cek prasyarat + tulis TWRP (stage 1)
├── stage2_flash.sh                 write / vendor / data (bvN & bgN)
├── stage3_bgN.sh                   write bgN + cek GMS
├── post_gsi.sh                     cek pasca-boot
└── multidisabler-samsung-3.2b5.zip  cabut VaultKeeper/CASS
```

Berkas besar tidak disimpan di repo:

| Berkas | Sumber |
|---|---|
| `crDroid-10.13-arm64_bvN.img` | Releases `naz664/crDroid_gsi` |
| `crDroid-10.13-arm64_bgN.img` | idem |
| `twrp-3.5.2_a50s.tar` | Releases repo ini |

---

## 3. Temuan audit perangkat

### 3.1 Verity sudah mati

Partisi `vbmeta` (`sda23`):

```
flags = 0x03000000
  bit0 HASHTREE_DISABLED
  bit1 VERIFICATION_DISABLED
```

Artinya:

- tidak perlu flash vbmeta lagi,
- tidak perlu `Disable_Dm-Verity_ForceEncrypt.zip`,
- **jangan** flash `vbmeta.img` dari paket TWRP (`flags=0` → verity hidup lagi).

### 3.2 Tidak memakai FBE

`/vendor/etc/fstab.exynos9611` untuk `userdata`:

```
f2fs ... wait,check,=ice,quota,reservedsize=128M
```

Memakai **ICE** (Inline Crypto Engine), bukan `fileencryption=`. Karena itu
`Disable_Dm-Verity_ForceEncrypt.zip` tidak berefek.

### 3.3 Ramdisk Magisk tidak punya fstab

Ramdisk di `boot` hanya berisi `init`, `overlay.d/sbin/magisk.xz`, dan
`.backup/.magisk`. Init menyerahkan mount ke init GSI. Alur SAR normal.

### 3.4 TWRP 3.5.2 adalah build 32-bit

Build Juli 2021 (binary 4/5), sedangkan firmware uji binary 7. TWRP tetap bisa
boot, tapi:

- binary arm64 (termasuk Magisk) **tidak bisa** dijalankan dari shell TWRP,
- jangan mencoba `magisk` dari dalam TWRP.

---

## 4. Yang jalan / tidak

### Jalan

- layar, sentuh, tombol
- Wi-Fi 2,4 & 5 GHz
- kamera depan & belakang (wide-angle tidak)
- speaker, mikrofon
- Bluetooth media
- SIM, data seluler, SMS, panggilan 2G/3G
- fingerprint
- root Magisk (dari kernel kit)

### Tidak jalan

| Hal | Keterangan |
|---|---|
| VoLTE | tidak ada; kalau operator matikan 2G/3G, tidak bisa telepon |
| Bluetooth call | tidak |
| Wide-angle | tidak |
| Widevine | L1 → L3 (Netflix SD) |
| MTP | bug GSI Exynos |
| Samsung apps | tidak ada |

---

## 5. Checklist sebelum flash

- [ ] bootloader unlocked
- [ ] root aktif (kit kernel)
- [ ] backup `backup.sh` sudah dijalankan + di-pull
- [ ] firmware stok + Odin siap
- [ ] TWRP + multidisabler siap
- [ ] GSI image sudah diverifikasi (`verify_gms.py` untuk bgN)
- [ ] operator masih punya 2G/3G (tes telepon dengan 4G dimatikan)
- [ ] baterai > 60%

---

## 6. Urutan flashing

### 6.1 Backup

```powershell
$adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
& $adb push .\gsi\backup.sh /data/local/tmp/
& $adb shell "su -c 'sh /data/local/tmp/backup.sh'"
& $adb pull /sdcard/gsi-backup .\backup\gsi-backup
```

### 6.2 Pasang TWRP

**Cara cepat — `flash_gsi.sh` (backup + tulis + verifikasi):**

```powershell
& $adb push .\gsi\flash_gsi.sh /data/local/tmp/
& $adb push .\twrp\recovery.img /sdcard/twrp.img
& $adb push .\gsi\multidisabler-samsung-3.2b5.zip /sdcard/multidisabler.zip
& $adb shell "su -c 'sh /data/local/tmp/flash_gsi.sh check'"
& $adb shell "su -c 'sh /data/local/tmp/flash_gsi.sh stage1'"
```

`stage1` mem-backup recovery lama ke `/sdcard/recovery_stock_<tanggal>.img`,
menulis TWRP, lalu memverifikasi SHA-256.

**Cara manual:**

```powershell
& $adb push .\twrp\recovery.img /data/local/tmp/twrp.img
& $adb shell "su -c 'dd if=/data/local/tmp/twrp.img of=/dev/block/by-name/recovery bs=4096'"
& $adb shell "su -c sync"
```

Masuk TWRP: **Volume Up + Power**.

### 6.3 Bersihkan

1. Wipe → Format Data → `yes`
2. Advanced Wipe → System, Data, Cache, Vendor
3. Flash `gsi/multidisabler-samsung-3.2b5.zip`
4. **Jangan** flash `Disable_Dm-Verity_ForceEncrypt.zip`

### 6.4 Kirim image

```powershell
& $adb push .\crDroid-10.13-arm64_bgN.img /sdcard/crdroid_bgN.img
```

### 6.5 Tulis ke system

```sh
adb push gsi/stage2_flash.sh /tmp/
adb shell "sh /tmp/stage2_flash.sh status"
adb shell "sh /tmp/stage2_flash.sh write"
```

Untuk `bgN`:

```sh
adb push gsi/stage3_bgN.sh /tmp/
adb shell "sh /tmp/stage3_bgN.sh status"
adb shell "sh /tmp/stage3_bgN.sh write"
```

Skrip memverifikasi:

- ukuran image ≤ partisi,
- SHA-256 baca-balik,
- magic ext4 `53ef0100`,
- (`bgN`) string `PrebuiltGmsCore`.

### 6.6 Matikan HAL Samsung

```sh
adb shell "sh /tmp/stage2_flash.sh vendor"
adb pull /tmp/vendor-backup .\backup\vendor-backup
```

### 6.7 Format data

```sh
adb shell "sh /tmp/stage2_flash.sh data"
```

### 6.8 Reboot

TWRP → Reboot → System. Boot pertama 5–20 menit.

### 6.9 Cek pasca-boot

```powershell
& $adb push .\gsi\post_gsi.sh /data/local/tmp/
& $adb shell "sh /data/local/tmp/post_gsi.sh"
```

Yang dicek: versi ROM, GMS/Play Store, root Magisk, modul, dan
`sys.boot_completed`.

---

## 7. Kalau gagal

| Gejala | Solusi |
|---|---|
| TWRP tidak boot | cari TWRP lain / batalkan GSI |
| Layar hitam setelah flash | format data, cek vbmeta, coba varian lain |
| Bootloop | format data, flash ulang |
| Tidak bisa telepon | operator sudah mati 2G/3G — balik stok |
| MTP tidak jalan | pakai adb/scrcpy |

Balik ke stok: Odin AP/BL/CP/CSC firmware `A507FNXXS7DWD1`.

---

## 8. Perintah berguna

```sh
# partisi
ls -l /dev/block/by-name/

# flags vbmeta (harus 03000000)
dd if=/dev/block/by-name/vbmeta bs=1 skip=120 count=4 2>/dev/null | od -An -tx4

# ukuran partisi system (×512 = byte)
cat /sys/class/block/sda25/size

# SAR
getprop ro.build.system_root_image
cat /proc/cmdline | grep -E "skip_initramfs|root="

# crypto
getprop ro.crypto.state
getprop ro.crypto.type
```

---

## 9. Catatan angka besar di shell TWRP

Shell Android 32-bit meluap untuk angka >2 GB di `$(( ))`. Skrip ini memakai
`awk` (double) dan `expr` untuk aritmetika ukuran. Jangan mengganti dengan
`$(( ))`.

Selain itu:

- `awk exit`/`int()` bisa segfault di TWRP untuk angka besar,
- `head -c` gagal untuk offset >2 GB,
- verifikasi memakai `dd bs=512 count=N | sha256sum`.

---

## 10. Risiko

| Risiko | Tingkat | Mitigasi |
|---|---|---|
| Data hilang | pasti | backup |
| TWRP tidak boot | sedang | Odin + firmware |
| Tidak bisa telepon | tinggi | cek operator |
| Kamera mati | sedang | rollback |
| Bootloop | sedang | format data / flash ulang |
| Netflix SD | pasti | terima |
