# 05 — (Opsional) GSI crDroid Android 14

Bagian ini **tidak wajib** untuk root. Kalau tujuanmu hanya root di firmware
stok, lewati saja.

GSI (Generic System Image) mengganti partisi `system` dengan Android versi lain
tanpa menyentuh `boot`, `vendor`, atau kernel. Karena root kit ada di `boot`,
**root tetap aktif** setelah GSI terpasang.

---

## 1. Yang perlu diketahui sebelum mulai

### Berfungsi

- Layar, sentuh, tombol
- Wi-Fi 2,4 & 5 GHz
- Kamera depan & belakang (wide-angle tidak)
- Speaker, mikrofon
- Bluetooth media
- SIM, data seluler, SMS, panggilan 2G/3G
- Fingerprint
- Root Magisk (dari kernel kit)

### Tidak berfungsi / rusak

| Hal | Keterangan |
|---|---|
| **VoLTE** | tidak ada. Kalau operator sudah mematikan 2G/3G, **tidak bisa telepon** |
| Bluetooth call | tidak jalan |
| Kamera wide-angle | tidak jalan |
| Widevine | biasanya L1 → L3 (Netflix SD) |
| MTP | bug GSI: `MtpServer: Failed to start usb driver!` — pakai ADB/scrcpy |
| Samsung apps | tidak ada (Knox, Pay, Secure Folder, dll) |

Cek operator sebelum flashing: matikan 4G, coba telepon. Kalau masih bisa
telepon, operator masih punya 2G/3G.

### Data hilang

GSI **menghapus seluruh `/data`**. Backup dulu.

---

> **Cara paling mudah:** pakai ROM ZIP siap-flash —
> [`10-rom-zip.md`](10-rom-zip.md). ZIP itu menulis system + vendor + vbmeta +
> boot sekaligus, lengkap dengan GApps. Bagian di bawah ini adalah jalur
> manual (hanya menulis `system`, cocok kalau ingin mempertahankan boot/root
> yang sudah ada).

## 2. Berkas yang dibutuhkan

| Berkas | Ukuran | Catatan |
|---|---|---|
| `twrp-3.5.2_a50s.tar` | 45,7 MB | TWRP untuk A50s (di Releases) |
| `multidisabler-samsung-3.2b5.zip` | kecil | cabut VaultKeeper/CASS (ada di `gsi/`) |
| `crDroid-10.13-arm64_bvN.img` | 2,68 GB | vanilla, tanpa GMS |
| `crDroid-10.13-arm64_bgN.img` | 3,33 GB | **dengan GMS + Play Store** |
| `flash_gsi.sh` | kecil | cek prasyarat + tulis TWRP (stage 1) |
| `stage2_flash.sh` | kecil | skrip flashing di TWRP |
| `stage3_bgN.sh` | kecil | flashing bgN + cek GMS |
| `post_gsi.sh` | kecil | cek pasca-boot |
| `backup.sh` | kecil | backup sebelum flashing |

Sumber GSI: [naz664/crDroid_gsi](https://github.com/naz664/crDroid_gsi/releases)
(rilis `v2025.03.08`).

Unduh langsung (klik, lalu ekstrak `.xz` dengan 7-Zip):

| Varian | Tautan | SHA-256 (`.xz`) |
|---|---|---|
| `bgN` (GMS) | <https://github.com/naz664/crDroid_gsi/releases/download/v2025.03.08/crDroid-10.13-arm64_bgN-Unofficial.img.xz> | `66d8ab9a…54a7` |
| `bvN` (vanilla) | <https://github.com/naz664/crDroid_gsi/releases/download/v2025.03.08/crDroid-10.13-arm64_bvN-Unofficial.img.xz> | `fe9681c7…1979` |

Hash lengkap, ukuran, dan cara ekstrak ada di
[`09-unduh-berkas.md`](09-unduh-berkas.md).

> Pilih varian **`arm64_bvN`** atau **`arm64_bgN`** (A-only). Jangan `arm64_ab`
> — A50s tidak memakai A/B.

Cek image sebelum flash:

```powershell
Get-FileHash .\crDroid-10.13-arm64_bgN.img -Algorithm SHA256
python .\tools\verify_gms.py .\crDroid-10.13-arm64_bgN.img
```

`verify_gms.py` harus mencetak `HAS_GMS` untuk varian `bgN`.

---

## 3. Backup

Dari Android yang masih hidup (root aktif):

```powershell
$adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
& $adb push .\gsi\backup.sh /data/local/tmp/
& $adb shell "su -c 'sh /data/local/tmp/backup.sh'"
& $adb pull /sdcard/gsi-backup .\backup\gsi-backup
```

Isi backup: daftar paket, settings, getprop, modul Magisk, **boot & recovery
image**, manifest + SHA-256.

Simpan juga di PC (jangan dihapus):

- firmware stok lengkap,
- `boot_backup_*.img` dari kit,
- `recovery.img` stok,
- `twrp-3.5.2_a50s.tar`.

---

## 4. Cek vbmeta

GSI butuh dm-verity/AVB dimatikan. Cek:

```sh
su -c 'dd if=/dev/block/by-name/vbmeta bs=1 skip=120 count=4 2>/dev/null | od -An -tx4'
```

Yang diharapkan: `03000000` (HASHTREE_DISABLED + VERIFICATION_DISABLED).

Kalau bukan `03000000`, flash `kit/extras/vbmeta_disabled.img` ke partisi
`vbmeta`:

```sh
su -c 'dd if=/sdcard/Download/vbmeta_disabled.img of=/dev/block/by-name/vbmeta bs=4096'
```

> **Jangan** flash `vbmeta.img` dari paket TWRP — isinya `flags=0` dan akan
> mengaktifkan kembali verity, membuat GSI gagal boot.

---

## 5. Pasang TWRP

Dari Android yang masih root, pakai `flash_gsi.sh` (backup + tulis + verifikasi):

```powershell
& $adb push .\gsi\flash_gsi.sh /data/local/tmp/
& $adb push .\twrp\recovery.img /sdcard/twrp.img
& $adb push .\gsi\multidisabler-samsung-3.2b5.zip /sdcard/multidisabler.zip
& $adb shell "su -c 'sh /data/local/tmp/flash_gsi.sh check'"
& $adb shell "su -c 'sh /data/local/tmp/flash_gsi.sh stage1'"
```

`stage1` mem-backup recovery lama, menulis TWRP, lalu memverifikasi SHA-256.

**Manual:**

```powershell
& $adb push .\twrp\recovery.img /data/local/tmp/twrp.img
& $adb shell "su -c 'dd if=/data/local/tmp/twrp.img of=/dev/block/by-name/recovery bs=4096'"
& $adb shell "su -c sync"
```

Matikan HP, lalu **Volume Up + Power** sampai logo → lepas. Harus masuk TWRP.

Kalau masuk Android lagi, TWRP gagal boot — berhenti dan cari build TWRP lain.

> TWRP 3.5.2 untuk A50s adalah build **32-bit (armeabi-v7a)**. Binary arm64
> (termasuk Magisk) tidak bisa dijalankan dari dalam TWRP. Jangan mencoba
> `magisk` dari shell TWRP.

---

## 6. Bersihkan

Di TWRP:

1. **Wipe → Format Data → ketik `yes`**
2. **Wipe → Advanced Wipe** → centang:
   - System
   - Data
   - Cache
   - Vendor
3. Flash `gsi/multidisabler-samsung-3.2b5.zip`
   - mencabut VaultKeeper/CASS/proca/wsm dari manifest vendor
   - menghilangkan crash-loop VaultKeeper
4. **Jangan** flash `Disable_Dm-Verity_ForceEncrypt.zip`
   - A50s memakai ICE (`=ice`), bukan `fileencryption=`
   - zip itu tidak berefek dan bisa mengacaukan fstab

---

## 7. Flash GSI

### 7.1 Kirim image

Dari PC (TWRP menyalakan adb):

```powershell
& $adb push .\crDroid-10.13-arm64_bgN.img /sdcard/crdroid_bgN.img
```

Kalau `/sdcard` penuh atau adb bermasalah, pakai microSD:

```powershell
& $adb push .\crDroid-10.13-arm64_bgN.img /external_sd/crdroid_bgN.img
```

### 7.2 Tulis ke partisi system

**Cara A — skrip (disarankan, ada verifikasi):**

```sh
adb push gsi\stage2_flash.sh /tmp/
adb shell "sh /tmp/stage2_flash.sh status"
adb shell "sh /tmp/stage2_flash.sh write"
```

Untuk varian `bgN`, skrip `stage3_bgN.sh` membaca
`/sdcard/crdroid_bgN.img`:

```sh
adb push gsi\stage3_bgN.sh /tmp/
adb shell "sh /tmp/stage3_bgN.sh status"
adb shell "sh /tmp/stage3_bgN.sh write"
```

Skrip akan:
- menolak kalau image lebih besar dari partisi,
- `dd` ke `/dev/block/by-name/system`,
- membaca balik + membandingkan SHA-256,
- memeriksa magic ext4 `53ef0100`,
- (bgN) mengecek string `PrebuiltGmsCore`.

**Cara B — TWRP GUI:**

```
Install → Install Image → pilih crdroid.img → pilih partisi System
```

Jangan pilih "System Image" atau "Vendor".

### 7.3 Matikan HAL Samsung (opsional, disarankan)

```sh
adb shell "sh /tmp/stage2_flash.sh vendor"
```

Yang dilakukan:

- mengomentari service `vaultkeeper*`, `cass*`, `pa_daemon*` di
  `/vendor/etc/init/`,
- backup ke `/tmp/vendor-backup`.

Tarik backup ke PC sebelum reboot:

```powershell
& $adb pull /tmp/vendor-backup .\backup\vendor-backup
```

### 7.4 Format data

```sh
adb shell "sh /tmp/stage2_flash.sh data"
```

Script memakai `mkfs.f2fs -f -O quota` (f2fs-tools TWRP 3.5.2 tidak mengenal
`extra_attr`/`sb_checksum`), lalu memverifikasi `/data` benar-benar kosong.

> Kalau ingin mempertahankan `/data` (tidak disarankan antar-ROM), lewati
> langkah ini. Tapi GSI biasanya butuh data bersih.

---

## 8. Boot pertama

TWRP → **Reboot → System**.

- Boot pertama **5–20 menit** (dexopt). Jangan cabut.
- Kalau layar hitam > 25 menit: masuk TWRP, format data lagi, coba boot.
- Setelah masuk, lewati setup wizard.

Verifikasi root masih ada:

```powershell
& $adb shell "su -c id"
```

Harus `uid=0(root)`.

---

## 9. Setelah GSI terpasang

| Kebutuhan | Cara |
|---|---|
| Play Store (varian `bgN`) | sudah ada; login akun Google |
| Play Services | sudah ada di `bgN` |
| Aplikasi | pasang dari Play Store / Aurora Store |
| Transfer file | `adb push` / `adb pull` / scrcpy (MTP tidak jalan) |
| Cek pasca-boot | `adb shell "sh /data/local/tmp/post_gsi.sh"` |
| Kamera | uji depan & belakang |
| Telepon | uji sebelum operator mematikan 2G/3G |

### MTP tidak jalan

Gejala:

```
MtpServer: Failed to start usb driver!
MtpService: Couldn't get control FD!
```

Ini bug GSI di Exynos, bukan salah setting. Pakai:

```powershell
& $adb push file.apk /sdcard/Download/
& $adb pull /sdcard/DCIM .\backup\DCIM
```

atau **scrcpy** (drag-drop file ke jendela = masuk `/sdcard/Download/`).

---

## 10. Balik ke stok

### System saja

Flash `system.img` stok dari firmware lewat Odin, atau restore backup
`system` jika ada.

### Total

1. Download Mode.
2. Odin:
   - `BL` = BL firmware
   - `AP` = AP firmware
   - `CP` = CP firmware
   - `CSC` = CSC (hapus data) atau HOME_CSC (pertahankan data)
3. **Jangan** centang Nand Erase / Re-Partition.
4. Start → PASS.

Setelah balik ke stok, root hilang. Untuk root lagi, ulangi tahap 03–04.

---

## 11. Risiko

| Risiko | Tingkat | Mitigasi |
|---|---|---|
| Data hilang | pasti | backup |
| TWRP tidak boot | sedang | Odin + firmware stok |
| Tidak bisa telepon | tinggi | cek operator dulu |
| Kamera mati | sedang | rollback |
| Bootloop | sedang | format data / flash ulang |
| Netflix SD | pasti | terima |

---

Lanjut: **[06 — Pemulihan](06-pemulihan.md)**
