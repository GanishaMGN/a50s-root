# 04 — Root Permanen via Kernel (Initramfs Magisk)

Tahap ini adalah inti repo. Setelah selesai, **root aktif di setiap boot**:
cold boot, reboot menu, `adb reboot`, reboot aplikasi — tanpa menekan tombol.

Prasyarat: HP sudah root lewat recovery Magisk (tahap 03), karena skrip butuh
`su` dan `magiskboot` untuk menulis partisi `boot`.

---

## 1. Kenapa boot.img biasa gagal

A50s memakai **boot image tanpa ramdisk**:

```
$ magiskboot info boot.img
Kernel size: ...
Ramdisk size: 0          <-- tidak ada ramdisk
```

Magisk butuh ramdisk untuk menjalankan `magiskinit` sebelum Android. Kalau
`boot.img` di-patch aplikasi Magisk, hasilnya tetap tidak punya ramdisk, jadi
tidak ada yang dijalankan.

Selain itu, kernel Samsung membuang initramfs saat boot normal:

```c
/* init/initramfs.c — Samsung */
static int __initdata do_skip_initramfs;
__setup("skip_initramfs", skip_initramfs_param);

static int __init populate_rootfs(void)
{
    if (do_skip_initramfs) {
        if (initrd_start) free_initrd();
        return default_rootfs();     /* langsung mount system */
    }
    err = unpack_to_rootfs(__initramfs_start, __initramfs_size);
```

Bootloader Samsung selalu mengirim `skip_initramfs` di cmdline. Jadi walaupun
kita menanam initramfs di dalam kernel, kernel tetap membuangnya.

---

## 2. Yang diubah

1. **Kernel** dibangun dari source resmi Samsung (`4.14.113`).
2. **Initramfs Magisk** ditanam lewat `CONFIG_INITRAMFS_SOURCE`.
3. Satu baris di `init/initramfs.c` ditambal:

```c
if (do_skip_initramfs && !__initramfs_size) {
```

Sekarang `skip_initramfs` hanya dihormati kalau kernel **tidak** punya
initramfs tertanam. Karena kernel kita punya, initramfs dijalankan.

4. `magiskboot repack` mengganti kernel di `boot.img` asli. Header Samsung
   (`SEANDROID`, `SIGNER_VER02`, `VBMETA`) dipertahankan.
5. Image ditulis ke partisi `boot` dengan verifikasi SHA-256 baca-balik.

Partisi `recovery` dan `misc` **tidak disentuh**.

---

## 3. Isi kit

| Lokasi | Isi |
|---|---|
| `kit/host/kit.ps1` | perintah `status`, `build`, `flash`, `install-boot`, `restore`, `verify`, `config` |
| `kit/host/kit.cmd` | pembungkus PowerShell (hindari Execution Policy) |
| `kit/host/make_odin_tar.ps1` | ubah image jadi `.tar` untuk Odin |
| `kit/device/*.sh` | skrip di HP: backup, repack, install, restore, verify |
| `kit/server/setup_server.sh` | siapkan server Linux (paket + clang) |
| `kit/server/build_kernel.sh` | build kernel + verifikasi initramfs |
| `kit/server/apply_patches.py` | 4 tambalan source (idempotent) |
| `kit/initramfs/magisk-31100-a50s.cpio.gz` | initramfs Magisk 31.1 yang terbukti |
| `kit/config/a50s-4.14.113.config` | config kernel dari HP uji |
| `kit/extras/PEMULIHAN.md` | prosedur darurat |

File besar (boot image & kernel siap pakai) ada di halaman **Releases**:

| File | Ukuran | SHA-256 |
|---|---|---|
| `boot_4.14.113-24260844.img` | 57.671.680 B | `0c69dd4a7ffa6bbbb728c3a444648ecf0ba927d02d5ea698d3fa863d529d33bd` |
| `Image_4.14.113-24260844` | 29.177.868 B | `4bbc2aea8b68442eb7949fe10cb8c5a8fdff525bcdaf4266436e75ed0a942948` |

---

## 4. Jalur A — pakai boot image siap pakai (tercepat)

**Cocok hanya kalau firmware-mu sama persis:** `A507FNXXS7DWD1`, SW REV 7.

1. Unduh `boot_4.14.113-24260844.img` dari Releases.
2. Simpan sebagai:

```
kit/ready/boot_4.14.113-24260844.img
```

3. Cek hash:

```powershell
Get-FileHash .\kit\ready\boot_4.14.113-24260844.img -Algorithm SHA256
```

4. Pastikan HP terhubung dan root aktif:

```powershell
cd kit
host\kit.cmd status
```

5. Tulis boot image:

```powershell
host\kit.cmd install-boot
```

Yang dilakukan `install-boot`:

```
1/3 backup boot saat ini  -> /sdcard/Download/boot_backup_<tanggal>.img
2/3 kirim boot image
3/3 tulis ke partisi boot + verifikasi hash
    reboot + verify.sh
```

6. Kalau berhasil, layar menampilkan:

```
bootreason : reboot,shell
versi      : 4.14.113-24260844
uid=0(root) context=u:r:magisk:s0
selinux    : Enforcing
```

7. Uji 2–3 kali reboot:

```powershell
& $adb reboot
# tunggu 40 detik
& $adb shell "su -c id"
```

Root harus tetap aktif.

---

## 5. Jalur B — build kernel sendiri

Dipakai kalau firmware berbeda, config berbeda, atau ingin semua dari nol.

### 5.1 Siapkan server Linux (sekali)

Di server Ubuntu/Debian:

```bash
git clone <repo-ini> /root/a50s-kit
cd /root/a50s-kit
bash kit/server/setup_server.sh
```

Script memasang:

```
git build-essential bc bison flex libssl-dev libelf-dev
lz4 zstd cpio python3 wget curl
gcc-aarch64-linux-gnu binutils-aarch64-linux-gnu
```

lalu mengunduh **AOSP clang r353983c** ke `/root/clang-r353983c` dan
memperbaiki wrapper `clang` (wrapper AOSP butuh python2).

### 5.2 Hubungkan PC ke server

`kit.ps1` memakai host SSH bernama `CR_Server`. Ganti sesuai server-mu:

```powershell
host\kit.ps1 build -ServerHost user@192.168.1.10
```

atau edit default di `kit/host/kit.ps1`:

```powershell
[string]$ServerHost = 'CR_Server'
```

Pastikan login tanpa password:

```powershell
ssh user@192.168.1.10 "echo ok"
```

### 5.3 Build

```powershell
cd kit
host\kit.cmd build
```

Alur:

1. folder `server/`, `config/`, `initramfs/` dikirim ke `/root/a50s-kit/`,
2. source kernel di-clone dari
   `github.com/universal9611-dev/android_kernel_samsung_a50s` branch
   `samsung-osrc` (kalau belum ada),
3. `.git` dipindah agar versi kernel bersih (`4.14.113-24260844`, tanpa `+`),
4. initramfs Magisk diekstrak → `CONFIG_INITRAMFS_SOURCE`,
5. 4 tambalan diterapkan,
6. build `Image` dengan clang 9 + `aarch64-linux-gnu-`,
7. hasil diunduh ke `kit/out/Image_<tanggal>`.

Build pertama 20–60 menit. Build berikutnya jauh lebih cepat.

### 5.4 Flash kernel

```powershell
host\kit.cmd flash out\Image_20261203_120000
```

Alur `flash`:

1. dump partisi `boot` sekarang → `/sdcard/Download/kit/current_boot.img`,
2. kirim kernel ke HP,
3. `magiskboot unpack` → ganti `kernel` → `magiskboot repack`,
4. tulis ke partisi `boot` + verifikasi hash,
5. reboot + `verify.sh`.

Tanpa argumen, `flash` memakai `kit/ready/Image_4.14.113-24260844` (unduh dari
Releases).

### 5.5 Kalau firmware berbeda

Ambil config dari HP sendiri:

```powershell
host\kit.cmd config
# tersimpan: kit\config\a50s-device.config
```

Lalu build dengan config itu:

```bash
CONFIG_FILE=/root/a50s-kit/config/a50s-device.config \
  bash /root/a50s-kit/server/build_kernel.sh
```

Syarat tetap: **kernel 4.14.113** dan **Android 11**. Kalau versi kernel
berbeda, tambalan dan config mungkin tidak cocok.

---

## 6. Tambalan source

Semua ada di `kit/server/apply_patches.py` dan aman dijalankan berulang.

| # | File | Perubahan | Alasan |
|---|---|---|---|
| 1 | `init/initramfs.c` | `do_skip_initramfs && !__initramfs_size` | **inti** — initramfs dijalankan |
| 2 | `security/selinux/include/classmap.h` | `PF_MAX > 44` → `46` | glibc modern punya `AF_XDP`/`AF_MCTP`; daftar kelas SELinux tidak diubah |
| 3 | `scripts/dtc/dtc-lexer.l` | `YYLTYPE yylloc;` → `extern ...` | GCC 10+ memakai `-fno-common` |
| 4 | `drivers/misc/tzdev/tz_deploy_tzar.c` | `.incbin` path absolut | `KBUILD_SRC` kosong pada build in-tree |

Flag build:

```
CC=clang
CLANG_TRIPLE=aarch64-linux-gnu-
HOSTCFLAGS="-fcommon"
PLATFORM_VERSION=11
```

`PLATFORM_VERSION=11` **wajib**. Tanpa itu, opsi Samsung yang di-gate oleh
`ANDROID_MAJOR_VERSION >= "r"` hilang diam-diam — termasuk
`CONFIG_HALL_NEW_NODE`. Akibatnya node `/sys/class/sec/hall_ic` tidak dibuat,
framework menganggap cover tertutup, dan layar terkunci di kecerahan 0
(tampak mati padahal hidup).

---

## 7. Verifikasi

```powershell
cd kit
host\kit.cmd verify
```

Yang harus terlihat:

```
bootreason : reboot,shell          (bukan recovery)
cmdline    : skip_initramfs
versi      : 4.14.113-24260844
uid=0(root) context=u:r:magisk:s0
selinux    : Enforcing
```

Uji reboot hangat 2–3 kali. Kalau root selalu aktif, selesai.

---

## 8. Yang tidak berubah

| Bagian | Status |
|---|---|
| Partisi `recovery` | tidak disentuh — jalur pulang tetap ada |
| Partisi `misc` | tidak disentuh |
| `/data` | tidak disentuh — modul & pengaturan tetap |
| Firmware/OTA | tidak berubah |
| Knox | sudah trip sejak unlock, tidak berubah |

---

## 9. Kalau gagal

Baca `kit/extras/PEMULIHAN.md` dan
**[06 — Pemulihan](06-pemulihan.md)**.

Ringkas:

```powershell
# HP masih bisa boot (walau tanpa root)
host\kit.cmd restore

# HP hanya bisa Download Mode
host\make_odin_tar.ps1 -Image boot_backup_<tanggal>.img
# lalu flash tar itu lewat Odin (AP)
```

Backup boot otomatis dibuat **setiap kali** kit menulis partisi boot. Jangan
hapus `/sdcard/Download/boot_backup_*.img`.

---

## 10. Catatan teknis

- Kernel kit **sama versinya** dengan stok (`4.14.113-24260844`), jadi modul
  dan aplikasi tidak melihat perbedaan.
- Kernel kit sedikit lebih kecil (29,1 MB vs 30,3 MB stok); ukuran partisi
  boot tidak berubah.
- `magiskboot repack` mempertahankan header Samsung. Bootloader unlocked
  menerima kernel tanpa tanda tangan Samsung.
- Jangan menulis image yang ukurannya bukan 57.671.680 byte ke partisi
  `boot` — skrip `install.sh` menolak, tapi `dd` manual tidak.
- Root tidak otomatis menyembunyikan diri. Untuk aplikasi sensitif, aktifkan
  **Zygisk** + **DenyList** di Magisk.

---

Lanjut (opsional): **[05 — GSI crDroid](05-gsi-crdroid.md)**
