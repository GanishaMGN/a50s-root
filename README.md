# Root Permanen Samsung Galaxy A50s (SM-A507FN)

Panduan lengkap **dari firmware stok sampai root Magisk permanen** untuk
Samsung Galaxy A50s — termasuk akar masalah kenapa cara biasa gagal, kernel
custom dengan initramfs Magisk tertanam, dan (opsional) pemasangan GSI crDroid
Android 14.

> **Diuji pada:** SM-A507FN, Android 11, firmware `A507FNXXS7DWD1`
> (SW REV 7), kernel `4.14.113-24260844`, Magisk 31.1.
> Root bertahan di **reboot hangat maupun cold boot**, tanpa menekan tombol
> Volume, tanpa bergantung pada partisi `misc`.

---

## Kenapa repo ini ada

Di A50s, cara root "standar" tidak berjalan:

| Cara | Hasil | Sebab |
|---|---|---|
| Patch `boot.img` dengan Magisk | gagal | `ramdisk_size = 0`; bootloader mengabaikan ramdisk |
| Patch `recovery.img` + `misc=boot-recovery` | root hanya saat cold boot | bootloader tidak membaca `misc` pada reboot hangat |
| Ramdisk di partisi `boot` | gagal | kernel Samsung membuang initramfs (`skip_initramfs`) |
| Downgrade firmware | mustahil | SW REV naik satu arah di eFuse |

Solusinya: **build kernel dari source resmi Samsung**, tanam initramfs Magisk
di dalam kernel (`CONFIG_INITRAMFS_SOURCE`), lalu tambal satu baris di
`init/initramfs.c` agar initramfs tetap dijalankan walaupun bootloader mengirim
parameter `skip_initramfs`.

```c
/* sebelum */
if (do_skip_initramfs) {

/* sesudah */
if (do_skip_initramfs && !__initramfs_size) {
```

Hasilnya root aktif di setiap boot, dan partisi `recovery`/`misc` tetap utuh
sebagai jalur pemulihan.

---

## Status yang terbukti

```
bootreason : reboot,shell              <- reboot hangat
cmdline    : skip_initramfs            <- Samsung tetap memintanya
uname      : 4.14.113-24260844         <- kernel kit
su -c id   : uid=0(root) context=u:r:magisk:s0
SELinux    : Enforcing
```

Diuji 2× reboot hangat berturut-turut + cold boot: root selalu aktif.

---

## Isi repo

| Lokasi | Isi |
|---|---|
| `docs/01-persiapan.md` | Alat, firmware, driver, checklist, backup |
| `docs/02-unlock-bootloader.md` | Buka bootloader tanpa brick |
| `docs/03-root-awal-recovery.md` | Root pertama lewat recovery Magisk + Odin |
| `docs/04-root-permanen-kernel.md` | Kernel initramfs Magisk (inti repo ini) |
| `docs/05-gsi-crdroid.md` | Opsional: GSI crDroid Android 14 |
| `docs/06-pemulihan.md` | Bootloop, Download Mode, balik ke stok |
| `docs/07-alat.md` | Daftar tool + versi + tautan unduhan |
| `docs/08-faq.md` | Pertanyaan umum dan jebakan |
| `docs/09-unduh-berkas.md` | Unduh firmware stok + image GSI (tautan & SHA-256) |
| `docs/10-rom-zip.md` | ROM ZIP standar: flash di TWRP, GApps otomatis |
| `kit/` | Kit root: host PowerShell, skrip perangkat, build kernel |
| `kit/ready/` | *(tidak di repo)* boot image siap pakai — ada di **Releases** |
| `gsi/` | Skrip flashing GSI + backup |
| `tools/` | `rescue-dexopt.ps1`, `verify_gms.py` |

---

## Mulai cepat

### Kalau firmware-mu sama (`A507FNXXS7DWD1`, SW REV 7)

Prasyarat: HP **sudah pernah di-root** lewat recovery Magisk (lihat
`docs/03-root-awal-recovery.md`) dan bootloader sudah unlocked.

1. Unduh `boot_4.14.113-24260844.img` dari halaman **Releases** repo ini.
2. Taruh di `kit/ready/boot_4.14.113-24260844.img`.
3. Jalankan:

```bat
cd kit
host\kit.cmd status
host\kit.cmd install-boot
```

`install-boot` otomatis:
- mem-backup partisi `boot` ke `/sdcard/Download/boot_backup_<tanggal>.img`,
- mengirim boot image,
- menulis ke partisi `boot` + verifikasi SHA-256 baca-balik,
- reboot dan mencetak status root.

Kalau muncul `uid=0(root)` dan `4.14.113-24260844` — selesai.

### Kalau firmware berbeda / ingin build sendiri

Ikuti `docs/04-root-permanen-kernel.md`. Butuh server Linux ±4 core,
RAM 8 GB, disk 30 GB.

---

## Cara cepat: ROM ZIP (GApps otomatis)

Sudah punya TWRP? Unduh `a50s-crDroid14-bgN-v1.1.0.zip` dari
[Releases](https://github.com/GanishaMGN/a50s-root/releases), flash di TWRP,
lalu **Wipe → Format Data → Reboot System**. Google Play Services + Play Store
sudah di dalam ZIP — tidak perlu GApps terpisah.

Panduan lengkap: [`docs/10-rom-zip.md`](docs/10-rom-zip.md).

---

## Alur lengkap

```
Firmware stok (Android 11)
        │
        ├─ 1. Backup + unlock bootloader        (docs/02)
        │
        ├─ 2. Root awal: recovery Magisk        (docs/03)
        │      • patch recovery.img dengan Magisk
        │      • flash lewat Odin (AP)
        │      • cold boot → recovery → Android + root
        │      • modul AutoRootRearm mengunci misc
        │
        ├─ 3. Root permanen: kernel initramfs   (docs/04)
        │      • boot image dengan Magisk di kernel
        │      • root di reboot hangat & cold boot
        │      • recovery/misc tidak disentuh
        │
        └─ 4. (Opsional) GSI crDroid 14        (docs/05)
               • TWRP + multidisabler
               • flash image ke partisi system
               • root tetap aktif (ada di boot)
```

---

## Peringatan

- **Semua data user akan hilang** saat unlock bootloader. Backup dulu.
- **Knox akan trip 0x1** dan tidak bisa dikembalikan. Samsung Pay, Samsung
  Pass, Samsung Wallet, Secure Folder, dan sebagian aplikasi bank berhenti
  bekerja permanen.
- **Jangan flash firmware dengan SW REV lebih rendah** dari yang terpasang
  (`SW REV CHECK FAIL`).
- **Jangan centang** `Nand Erase` / `Re-Partition` di Odin.
- **Jangan pakai boot image dari model lain** (A50, A51, M31, dst).
- Root selalu berarti risiko. Ikuti urutan, simpan semua backup.

---

## Kredit & lisensi

- Kernel: [universal9611-dev/android_kernel_samsung_a50s](https://github.com/universal9611-dev/android_kernel_samsung_a50s)
  (branch `samsung-osrc`).
- Magisk: [topjohnwu/Magisk](https://github.com/topjohnwu/Magisk).
- GSI: [naz664/crDroid_gsi](https://github.com/naz664/crDroid_gsi).
- TWRP: [Team Win Recovery Project](https://twrp.me/).

Skrip dan dokumentasi di repo ini: **MIT** (lihat `LICENSE`).
Binary pihak ketiga tetap mengikuti lisensi masing-masing.
