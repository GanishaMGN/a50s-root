# 03 — Root Awal lewat Recovery Magisk

Tahap ini memasang root **pertama kali**. Hasilnya root hanya aktif saat
**cold boot** (HP benar-benar mati lalu dinyalakan). Reboot hangat belum
mempertahankan root — itu diperbaiki di tahap 04.

Prasyarat:

- bootloader sudah unlocked (`verifiedbootstate=orange`),
- firmware `A507FNXXS7DWD1` sudah diekstrak,
- Magisk APK sudah terpasang di HP,
- USB debugging aktif.

---

## 1. Ambil `recovery.img` dari firmware

File `AP_....tar.md5` adalah arsip tar. Di dalamnya ada:

```
boot.img.lz4
recovery.img.lz4
vbmeta.img.lz4
...
```

Langkah di Windows:

1. Buka `AP_A507FNXXS7DWD1_....tar.md5` dengan **7-Zip**.
2. Ekstrak `recovery.img.lz4` ke folder kerja.
3. Klik kanan `recovery.img.lz4` → **7-Zip → Extract Here** → menghasilkan
   `recovery.img` (±64 MB).

Kalau 7-Zip-mu tidak mendukung LZ4, pasang [lz4](https://github.com/lz4/lz4/releases)
lalu:

```powershell
lz4.exe -d recovery.img.lz4 recovery.img
```

Cek ukurannya:

```powershell
Get-Item .\recovery.img | Select-Object Name,Length
```

---

## 2. Patch dengan Magisk

1. Kirim `recovery.img` ke HP:

```powershell
$adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
& $adb push .\recovery.img /sdcard/Download/
```

2. Buka aplikasi **Magisk**.
3. Di kartu **Magisk**, tekan **Install**.
4. Pilih **Select and Patch a File**.
5. Pilih `/sdcard/Download/recovery.img`.
6. Sebelum menekan **Let's Go**, buka **Advanced Settings** dan pastikan
   **Recovery Mode** **aktif**. Ini wajib untuk Samsung yang memakai ramdisk
   di partisi recovery.
7. Tekan **Let's Go**. Magisk membuat:

```
/sdcard/Download/magisk_patched-31100_xxxxx.img
```

8. Tarik hasilnya ke PC:

```powershell
& $adb pull /sdcard/Download/magisk_patched-31100_xxxxx.img .\recovery_patched.img
```

> Kalau Magisk menampilkan "Stock boot image detected" padahal kamu memilih
> `recovery.img`, berarti file yang dipilih salah. Ulangi dari langkah 1.

---

## 3. Bungkus jadi tar untuk Odin

Odin menerima file `.tar` yang di dalamnya ada `recovery.img`.

### Cara otomatis (PowerShell)

```powershell
cd kit
.\host\make_odin_tar.ps1 -Image ..\recovery_patched.img -Name recovery.img -Out ..\magisk_patched_recovery.tar
```

### Cara manual

```powershell
Copy-Item .\recovery_patched.img .\recovery.img -Force
tar -cf .\magisk_patched_recovery.tar recovery.img
```

Cek isi tar:

```powershell
tar -tf .\magisk_patched_recovery.tar
# harus menampilkan: recovery.img
```

---

## 4. Flash lewat Odin

1. Matikan HP.
2. Tahan **Volume Down + Volume Up**, colok USB → tekan **Volume Up** untuk
   masuk Download Mode.
3. Buka **Odin3 v3.14.1**.
4. Klik **AP** → pilih `magisk_patched_recovery.tar`.
5. **Options** — centang **hanya**:
   - `Auto Reboot`
   - `F. Reset Time`
6. **JANGAN** centang `Nand Erase`, `Re-Partition`, atau `Bootloader Update`.
7. Tekan **Start** → tunggu **PASS**.
8. HP reboot sendiri.

Kalau Odin gagal:

| Pesan | Arti |
|---|---|
| `SW REV CHECK FAIL` | firmware lebih rendah dari SW REV perangkat |
| `md5 error! Binary is invalid` | tar rusak / md5 tidak cocok |
| `Complete(Write) operation failed` | kabel/driver; coba port USB lain |
| `Only official released binaries are allowed` | bootloader belum unlocked |

---

## 5. Boot ke recovery (root pertama)

Setelah Odin PASS, HP masuk Android **tanpa root**. Itu normal.

1. Matikan HP (tahan Power ±10 detik).
2. Lepas kabel USB.
3. Tahan **Volume Up + Power** sampai logo Samsung muncul, lalu lepas.
4. Tunggu. Magisk recovery akan menjalankan sistem **dengan root**.

Verifikasi:

```powershell
& $adb devices
& $adb shell "su -c id"
```

Yang benar:

```
uid=0(root) gid=0(root) context=u:r:magisk:s0
```

Kalau `su` belum ada, ulangi langkah 5 — kadang perlu dua kali cold boot.

---

## 6. Kunci `misc` agar cold boot selalu ke recovery

Supaya tidak perlu menekan tombol setiap kali, pasang modul **AutoRootRearm**.
Modul ini:

- mengisi partisi `misc` dengan `boot-recovery`,
- mengunci `misc` read-only agar tidak dihapus saat shutdown,
- menulis log ke `/data/adb/auto_root_rearm.log`.

### Pasang modul

```powershell
& $adb push .\kit\extras\AutoRootRearm.zip /data/local/tmp/
& $adb shell "su -c 'magisk --install-module /data/local/tmp/AutoRootRearm.zip'"
& $adb reboot
```

Atau lewat aplikasi Magisk: **Modules → Install from storage →
`AutoRootRearm.zip`**.

### Set langsung tanpa reboot (opsional)

```powershell
& $adb push .\kit\extras\arm_bcb.sh /data/local/tmp/
& $adb shell "su -c 'sh /data/local/tmp/arm_bcb.sh'"
```

Cek isi `misc`:

```sh
su -c 'dd if=/dev/block/by-name/misc bs=1 count=32 2>/dev/null | od -A d -t c'
```

Harus terlihat `b o o t - r e c o v e r y`.

---

## 7. Batas tahap ini

| Aksi | Root aktif? |
|---|---|
| Cold boot (Power dari mati) | **ya** — lewat recovery Magisk |
| Reboot dari menu HP | tidak |
| `adb reboot` | tidak |
| Reboot aplikasi | tidak |

Bootloader A50s **tidak membaca `misc` pada reboot hangat**. Ini keterbatasan
hardware/bootloader, bukan bug Magisk. Solusi permanen ada di tahap 04: pindahkan
Magisk ke dalam kernel `boot`.

---

## 8. Kalau macet

Baca **[06 — Pemulihan](06-pemulihan.md)**. Ringkasnya:

- HP masih bisa masuk Android → flash balik `recovery.img` stok lewat Odin.
- Tidak bisa masuk Android → Download Mode + Odin firmware stok.
- Jangan menulis ke `misc`/`recovery` tanpa punya file stok.

---

Lanjut: **[04 — Root Permanen via Kernel](04-root-permanen-kernel.md)**
