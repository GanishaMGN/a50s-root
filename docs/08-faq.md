# 08 — FAQ & Jebakan

---

### Apakah cara ini aman?

Tidak ada flashing yang 100% aman. Tapi risikonya bisa dikendalikan:

- kit hanya menulis partisi `boot`,
- setiap penulisan diawali backup otomatis,
- setiap penulisan diakhiri verifikasi SHA-256 baca-balik,
- `recovery` dan `misc` tidak disentuh,
- firmware stok + Odin selalu jadi jalan pulang.

Yang **tidak bisa** dikembalikan: Knox `0x1` dan hilangnya data saat unlock.

---

### Kenapa tidak cukup patch `boot.img` dengan aplikasi Magisk?

Karena `boot.img` A50s **tidak punya ramdisk** (`ramdisk_size = 0`). Magisk
butuh ramdisk untuk menjalankan `magiskinit` sebelum Android. Tanpa ramdisk,
patch tidak menghasilkan apa-apa.

Selain itu kernel Samsung membuang initramfs saat melihat `skip_initramfs`
di cmdline. Dua masalah ini yang diselesaikan tahap 04.

---

### Kenapa root hilang saat reboot biasa di tahap 03?

Bootloader A50s hanya membaca partisi `misc` pada **cold boot**. Reboot hangat
(menu HP, `adb reboot`) melewati `misc`, jadi recovery Magisk tidak dijalankan.
Ini keterbatasan bootloader, bukan bug. Solusinya memindahkan Magisk ke kernel
(tahap 04).

---

### Apakah root hilang setelah update OTA?

Ya. Update OTA menimpa `boot` dan bisa menaikkan SW REV. Jangan terima OTA
kalau ingin mempertahankan root. Kalau terlanjur, ulangi tahap 03–04 dengan
firmware baru.

---

### Apakah bisa kembali 100% seperti baru?

Secara perangkat lunak: ya — flash firmware stok lewat Odin. Secara status
keamanan: **tidak** — Knox tetap `0x1`, dan Samsung Pay/Pass/Wallet/Secure
Folder tetap tidak bekerja.

---

### Apakah aplikasi bank tetap jalan?

Sebagian jalan, sebagian tidak. Yang bisa dicoba:

1. Magisk → **Zygisk** aktif.
2. Magisk → **DenyList** → centang aplikasi bank.
3. Sembunyikan aplikasi Magisk (opsional).
4. Jangan pasang modul yang mengubah fingerprint secara sembarangan.

Aplikasi dengan Play Integrity ketat (beberapa bank, Google Wallet) bisa tetap
menolak. Tidak ada jaminan.

---

### Apakah wajib punya server Linux?

Tidak, kalau firmware-mu sama dengan yang diuji (`A507FNXXS7DWD1`, SW REV 7).
Pakai boot image siap pakai dari Releases + `install-boot`.

Server Linux hanya perlu kalau:
- firmware berbeda,
- ingin build dari source sendiri,
- ingin mempelajari prosesnya.

---

### Apakah bisa dipakai di A50 / A51 / M31?

**Tidak.** Boot image dan kernel terikat ke model + firmware. Memakai boot
image model lain bisa membuat perangkat tidak boot. Untuk model lain, kamu
butuh source kernel model tersebut dan config-nya sendiri.

---

### Apakah GSI wajib?

Tidak. Root di firmware stok sudah cukup untuk sebagian besar kebutuhan.
GSI hanya kalau ingin Android 14 dan menerima kehilangan VoLTE, Samsung apps,
dan MTP.

---

### Kenapa VoLTE hilang di GSI?

GSI tidak membawa implementasi IMS Samsung. Kalau operator sudah mematikan
2G/3G, panggilan suara tidak bisa dilakukan. Cek dulu apakah 2G/3G masih ada
di daerahmu sebelum flashing.

---

### Kenapa MTP tidak jalan di GSI?

Bug GSI di Exynos:

```
MtpServer: Failed to start usb driver!
MtpService: Couldn't get control FD!
```

Windows mendeteksi perangkat, tapi driver MTP gagal mengambil control FD dari
kernel. Pakai `adb push/pull` atau scrcpy.

---

### Kenapa layar jadi redup/mati setelah build kernel sendiri?

Biasanya `PLATFORM_VERSION` tidak diset saat build. Tanpa itu, opsi Samsung
yang di-gate oleh `ANDROID_MAJOR_VERSION >= "r"` hilang — termasuk
`CONFIG_HALL_NEW_NODE`. Framework menganggap cover tertutup dan mengunci
kecerahan di 0.

Solusi: build dengan `PLATFORM_VERSION=11` (sudah otomatis di
`build_kernel.sh`).

---

### `su` ada tapi aplikasi tidak mendapat root?

Cek:

```sh
su -c 'magisk -V'
su -c 'ls /data/adb/modules'
```

Penyebab umum:

- aplikasi ada di DenyList,
- permission root belum diberikan di aplikasi Magisk,
- Magisk core dan app versinya tidak cocok,
- modul lain menimpa `su`.

---

### Apakah bisa memakai Magisk versi lain?

Bisa, tapi initramfs di kit dibuat dari Magisk **31.1**. Kalau ingin versi
lain:

1. patch `recovery.img` dengan Magisk versi tersebut,
2. jalankan `kit/device/regen_initramfs.sh` untuk mengambil initramfs-nya,
3. build ulang dengan `INITRAMFS_FILE=...`.

Baca `kit/device/regen_initramfs.sh` untuk detail.

---

### Berapa lama prosesnya?

| Tahap | Waktu |
|---|---|
| Unlock bootloader | 5–15 menit (termasuk wipe) |
| Patch recovery + Odin | 10–20 menit |
| Root pertama | 5 menit |
| Install boot siap pakai | 5 menit |
| Build kernel sendiri | 20–60 menit (pertama) |
| GSI | 30–60 menit |

---

### Apakah bisa dual SIM?

Di firmware stok: ya, sesuai hardware. Di GSI: SIM dan data biasanya jalan,
tapi panggilan tergantung VoLTE/2G/3G seperti di atas.

---

### Bagaimana cara uninstall root?

Flash balik `boot_stock.img` (atau boot backup) ke partisi `boot`:

```powershell
cd kit
host\kit.cmd restore ..\backup\boot_stock.img
```

Atau lewat Odin dengan tar boot stok.

---

### Apakah repo ini berisi data pribadi?

Tidak. Repo hanya berisi dokumentasi, skrip, config kernel, dan initramfs.
Firmware, backup, serial perangkat, dan lisensi pihak ketiga **tidak**
disertakan.

---

### Apakah saya boleh memakai ini di perangkat orang lain?

Hanya dengan izin pemilik. Unlock bootloader menghapus data dan menghanguskan
garansi. Jelaskan risikonya sebelum menyentuh perangkat orang lain.

---

### Apakah ada cara flash ROM tanpa ADB/skrip?

Ada. Unduh **ROM ZIP** dari Releases, taruh di `/sdcard`, lalu
**Install** di TWRP. GApps sudah di dalamnya. Setelah flash, wajib
**Wipe → Format Data**, lalu reboot. Panduan: `docs/10-rom-zip.md`.

---

Kembali ke: **[README](../README.md)**
