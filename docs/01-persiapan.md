# 01 — Persiapan

Sebelum menyentuh HP, siapkan semuanya. Kesalahan paling umum bukan di langkah
flash, tapi di persiapan: firmware salah versi, kabel buruk, atau backup belum
lengkap.

---

## 1. Perangkat yang diuji

| Item | Nilai |
|---|---|
| Model | Samsung Galaxy A50s |
| Kode model | `SM-A507FN` |
| Nama internal | `a50s` |
| Chipset | Exynos 9611 (`universal9611`) |
| Firmware uji | `A507FNXXS7DWD1` |
| Android | 11 (SDK 30) |
| SW REV / binary | **7** |
| Kernel | `4.14.113-24260844` |
| Partisi boot | `sda14` / `/dev/block/by-name/boot` |
| Ukuran partisi boot | 57.671.680 byte |

> **Penting:** nomor **SW REV** tidak boleh turun. Kalau HP-mu SW REV 7,
> jangan flash firmware SW REV 6 atau lebih rendah — Odin akan menolak dengan
> `SW REV CHECK FAIL` dan di beberapa kasus perangkat tidak mau boot.

Cek SW REV firmware dari nama file:

```
AP_A507FNXXS7DWD1_...   → 7 = SW REV
                 ^
```

---

## 2. Yang harus ada di PC

### Wajib

| Tool | Versi uji | Fungsi | Sumber |
|---|---|---|---|
| Windows | 10/11 x64 | host | — |
| Samsung USB Driver | terbaru | driver Download Mode & ADB | [Samsung](https://developer.samsung.com/android-usb-driver) |
| Android Platform Tools | 35+ | `adb`, `fastboot` | [developer.android.com](https://developer.android.com/tools/releases/platform-tools) |
| Odin | **3.14.1** | flash firmware/recovery di Windows | XDA / mirror tepercaya |
| 7-Zip | 23+ | buka `.tar.md5`, `.lz4`, `.xz` | [7-zip.org](https://www.7-zip.org/) |
| Magisk APK | **31.1** (31100) | patch recovery, modul | [GitHub Releases](https://github.com/topjohnwu/Magisk/releases) |
| Firmware stok | `A507FNXXS7DWD1` | bahan patch + rollback | [Bifrost](https://github.com/zacharee/Bifrost/releases/latest) / [SamFW](https://samfw.com/firmware/SM-A507FN/XID/A507FNXXS7DWD1) |

### Untuk build kernel sendiri

| Tool | Spesifikasi |
|---|---|
| Server Linux | Ubuntu 22.04/24.04, ±4 core, RAM 8 GB, disk 30 GB |
| SSH | akses tanpa password (key) dari PC ke server |
| Paket | dipasang otomatis oleh `kit/server/setup_server.sh` |
| Toolchain | AOSP clang `r353983c` (clang 9.0.3) — diunduh otomatis |
| Cross compiler | `aarch64-linux-gnu-gcc` |

### Opsional

| Tool | Fungsi |
|---|---|
| Python 3 | `apply_patches.py`, `verify_gms.py` |
| scrcpy | tampilan HP di PC (pengganti MTP) |
| TWRP 3.5.2 A50s | untuk jalur GSI |

---

## 3. Unduh firmware yang benar

Firmware harus **persis** untuk `SM-A507FN` dan **SW REV 7** (atau lebih baru
kalau ada). File biasanya berbentuk:

```
AP_A507FNXXS7DWD1_CL24260844_QB64646591_REV00_user_low_ship_meta_OS11.tar.md5
BL_A507FNXXS7DWD1_...
CP_A507FNXXS7DWD1_...
CSC_A507FNXXS7DWD1_...        (menghapus data)
HOME_CSC_A507FNXXS7DWD1_...   (mempertahankan data)
```

Simpan **semua** file. Kalau terjadi masalah, firmware lengkap adalah jalan
pulang paling pasti.

Cek integritas:

```powershell
Get-FileHash .\AP_A507FNXXS7DWD1_*.tar.md5 -Algorithm MD5
```

Bandingkan dengan MD5 yang tertera di situs sumber.

---

## 4. Backup sebelum apa pun

### 4.1 Data user

```powershell
$adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
& $adb pull /sdcard/DCIM      .\backup\DCIM
& $adb pull /sdcard/Pictures  .\backup\Pictures
& $adb pull /sdcard/Download  .\backup\Download
& $adb pull /sdcard/Documents .\backup\Documents
& $adb pull /sdcard/WhatsApp  .\backup\WhatsApp
```

> Jangan andalkan `adb backup` — di Android 11 banyak aplikasi menolak.

### 4.2 Partisi boot & recovery (butuh root)

Kalau HP belum root, lewati bagian ini; firmware stok sudah menjadi cadangan.

```sh
su -c 'dd if=/dev/block/by-name/boot of=/sdcard/Download/boot_stock.img bs=1M'
su -c 'dd if=/dev/block/by-name/recovery of=/sdcard/Download/recovery_stock.img bs=1M'
```

Tarik ke PC:

```powershell
& $adb pull /sdcard/Download/boot_stock.img     .\backup\
& $adb pull /sdcard/Download/recovery_stock.img .\backup\
```

### 4.3 Catat identitas perangkat

```powershell
& $adb shell getprop > .\backup\getprop.txt
& $adb shell "pm list packages -f" > .\backup\packages.txt
& $adb shell "settings list global" > .\backup\settings_global.txt
```

---

## 5. Checklist sebelum lanjut

- [ ] Firmware `A507FNXXS7DWD1` lengkap (AP/BL/CP/CSC) ada di PC
- [ ] Odin 3.14.1 + Samsung USB Driver terpasang
- [ ] `adb devices` menampilkan perangkat `device`
- [ ] USB debugging aktif
- [ ] Bootloader sudah di-unlock (atau siap di-unlock — data akan hilang)
- [ ] Data penting sudah di-pull
- [ ] Baterai > 60%
- [ ] Kabel USB bagus (hindari kabel charging murah)
- [ ] Tidak memakai USB hub
- [ ] Antivirus tidak memblokir Odin

---

## 6. Cek koneksi ADB

```powershell
$adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
& $adb version
& $adb devices -l
```

Yang benar:

```
List of devices attached
R58M1234567    device usb:1-1 product:a50sxx model:SM_A507FN device:a50s
```

Kalau muncul `unauthorized`: buka kunci layar, terima dialog
**Allow USB debugging**.

Kalau `offline`: cabut-colok kabel, `adb kill-server`, `adb start-server`.

---

## 7. Cek mode Download

1. Matikan HP.
2. Tahan **Volume Down + Volume Up** bersamaan.
3. Colok kabel USB ke PC.
4. Di layar peringatan, tekan **Volume Up** untuk masuk Download Mode.

Odin harus mendeteksi port (contoh `ID:0/005 COM5`). Kalau tidak, driver
Samsung belum benar.

---

## 8. Struktur folder yang disarankan

```
a50s-root/
├── firmware/
│   ├── AP_A507FNXXS7DWD1_....tar.md5
│   ├── BL_...
│   ├── CP_...
│   └── CSC_...
├── backup/
│   ├── DCIM/
│   ├── Download/
│   ├── boot_stock.img
│   └── getprop.txt
├── kit/                  <- dari repo ini
├── gsi/                  <- dari repo ini
└── odin/
    └── Odin3 v3.14.1.exe
```

Jangan menaruh file besar di dalam folder git. Simpan di luar repo.

---

Lanjut: **[02 — Unlock Bootloader](02-unlock-bootloader.md)**
