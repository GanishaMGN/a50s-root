# KIT — Root Permanen A50s

Kit ini menanam Magisk di dalam initramfs kernel, lalu menulis `boot.img` baru
ke partisi `boot`. Hasilnya root aktif di **cold boot dan reboot hangat**.

Terbukti pada:

| Item | Nilai |
|---|---|
| Perangkat | SM-A507FN (a50s) |
| Android | 11 (SDK 30) |
| Firmware | `A507FNXXS7DWD1` |
| SW REV | 7 |
| Kernel | `4.14.113-24260844` |
| Magisk | 31.1 (31100) |

---

## 1. Kenapa cara biasa gagal

| Cara | Hasil | Sebab |
|---|---|---|
| Patch `boot.img` Magisk | gagal | `ramdisk_size = 0` |
| Patch `recovery.img` + `misc` | root cold boot saja | bootloader tidak baca `misc` saat reboot hangat |
| Ramdisk di `boot` | gagal | kernel membuang initramfs |
| Downgrade firmware | mustahil | SW REV satu arah di eFuse |

Kernel Samsung:

```c
static int __initdata do_skip_initramfs;
__setup("skip_initramfs", skip_initramfs_param);

static int __init populate_rootfs(void)
{
    if (do_skip_initramfs) {
        if (initrd_start) free_initrd();
        return default_rootfs();
    }
    err = unpack_to_rootfs(__initramfs_start, __initramfs_size);
```

Bootloader selalu mengirim `skip_initramfs`. Initramfs apa pun — termasuk yang
ditanam di kernel — dibuang.

---

## 2. Perbaikan

```c
if (do_skip_initramfs && !__initramfs_size) {
```

Sekarang `skip_initramfs` hanya dihormati kalau kernel tidak punya initramfs
tertanam.

Bukti dari HP:

```
bootreason : reboot,shell
cmdline    : skip_initramfs
uname      : 4.14.113-24260844
su -c id   : uid=0(root) context=u:r:magisk:s0
SELinux    : Enforcing
```

---

## 3. Isi kit

| Lokasi | Isi |
|---|---|
| `host/kit.cmd` | pembungkus PowerShell |
| `host/kit.ps1` | `status`, `build`, `flash`, `install-boot`, `restore`, `verify`, `config` |
| `host/make_odin_tar.ps1` | image → `.tar` untuk Odin |
| `server/apply_patches.py` | 4 tambalan source (idempotent) |
| `server/build_kernel.sh` | build `Image` + verifikasi initramfs |
| `server/setup_server.sh` | siapkan server Linux |
| `device/*.sh` | backup, repack, install, restore, verify, config |
| `initramfs/magisk-31100-a50s.cpio.gz` | initramfs Magisk 31.1 (247 KB) |
| `config/a50s-4.14.113.config` | config kernel dari HP uji |
| `extras/PEMULIHAN.md` | prosedur bootloop |
| `extras/AutoRootRearm.zip` | penjaga `misc` (untuk tahap root awal) |
| `extras/vbmeta_disabled.img` | vbmeta flags `0x3` (untuk GSI) |

File besar ada di **Releases**:

- `boot_4.14.113-24260844.img` (57,6 MB) — siap flash
- `Image_4.14.113-24260844` (29,1 MB) — kernel untuk `flash`

---

## 4. Prasyarat

1. HP A50s Android 11 binary 7, bootloader unlocked.
2. HP **sudah root** lewat recovery Magisk minimal sekali.
   Kit butuh `su` dan `magiskboot` untuk menulis partisi `boot`.
3. Windows + Android Platform Tools (`adb`).
4. Untuk build sendiri: server Linux ±4 core, RAM 8 GB, disk 30 GB.
5. Kabel USB bagus.

Root awal lewat recovery tidak perlu diulang setelah kit terpasang.

---

## 5. Cara tercepat

Cocok kalau firmware sama (`A507FNXXS7DWD1`).

```bat
cd kit
host\kit.cmd status
host\kit.cmd install-boot
```

`install-boot`:

1. backup boot sekarang → `/sdcard/Download/boot_backup_<tanggal>.img`,
2. kirim `ready/boot_4.14.113-24260844.img`,
3. cek ukuran, tulis ke partisi boot, baca ulang + bandingkan hash,
4. reboot + verifikasi.

Kalau muncul `uid=0(root)` dan `4.14.113-24260844` — selesai.

---

## 6. Build sendiri

### 6.1 Server (sekali)

```bash
bash server/setup_server.sh
```

### 6.2 Build

```bat
host\kit.cmd build
```

Alur:

1. kirim `server/`, `config/`, `initramfs/` ke `CR_Server:/root/a50s-kit/`,
2. clone source kernel (kalau belum ada),
3. pindahkan `.git` agar versi kernel bersih,
4. ekstrak initramfs → `CONFIG_INITRAMFS_SOURCE`,
5. terapkan 4 tambalan,
6. build `Image` dengan clang 9,
7. unduh ke `out/Image_<tanggal>`.

Ganti host SSH:

```powershell
host\kit.ps1 build -ServerHost user@192.168.1.10
```

### 6.3 Flash

```bat
host\kit.cmd flash out\Image_20261203_120000
```

Tanpa argumen memakai `ready/Image_4.14.113-24260844`.

### 6.4 Verifikasi

```bat
host\kit.cmd verify
```

Yang harus terlihat:

```
bootreason : reboot,shell
versi      : 4.14.113-24260844
uid=0(root) context=u:r:magisk:s0
selinux    : Enforcing
```

Ulangi reboot 2–3 kali.

---

## 7. Firmware berbeda

Ambil config dari HP:

```bat
host\kit.cmd config
```

Lalu build:

```bash
CONFIG_FILE=/root/a50s-kit/config/a50s-device.config \
  bash /root/a50s-kit/server/build_kernel.sh
```

Syarat: kernel **4.14.113** dan Android 11.

---

## 8. Magisk versi lain

1. Patch `recovery.img` dengan Magisk versi tersebut.
2. Jalankan:

```bat
adb shell su -c "sh /data/local/tmp/kit/regen_initramfs.sh /sdcard/Download/magisk_patched_recovery.img"
adb pull /sdcard/Download/magisk_initramfs.cpio.gz initramfs\magisk-dari-hp.cpio.gz
```

3. Build:

```bash
INITRAMFS_FILE=/root/a50s-kit/initramfs/magisk-dari-hp.cpio.gz \
  bash /root/a50s-kit/server/build_kernel.sh
```

`regen_initramfs.sh` juga mengubah `RECOVERYMODE` menjadi `false`, karena
kernel ini menjalankan initramfs pada boot normal.

---

## 9. Kalau gagal

Baca `extras/PEMULIHAN.md`. Ringkas:

- HP masih bisa masuk Android → `host\kit.cmd restore`
- Berhenti di logo → tahan Power 10 detik, lepas kabel, nyalakan
- Android tidak mau masuk → Download Mode + Odin, flash boot stok

Root awal lewat recovery tidak pernah dihapus oleh kit ini selama `recovery`
dan `misc` tidak disentuh.

---

## 10. Detail teknis

### Tambalan

| # | File | Perubahan | Alasan |
|---|---|---|---|
| 1 | `init/initramfs.c` | `do_skip_initramfs && !__initramfs_size` | inti |
| 2 | `security/selinux/include/classmap.h` | `PF_MAX > 44` → `46` | glibc modern |
| 3 | `scripts/dtc/dtc-lexer.l` | `YYLTYPE yylloc;` → `extern` | GCC 10+ |
| 4 | `drivers/misc/tzdev/tz_deploy_tzar.c` | `.incbin` absolut | `KBUILD_SRC` kosong |

Flag: `CC=clang CLANG_TRIPLE=aarch64-linux-gnu- HOSTCFLAGS="-fcommon"
PLATFORM_VERSION=11`.

### Hasil build yang terbukti

| Item | Nilai |
|---|---|
| Source | `universal9611-dev/android_kernel_samsung_a50s`, `samsung-osrc` |
| Compiler | AOSP clang r353983c (9.0.3) |
| `Image` | 29.177.868 B, `4bbc2aea…2948` |
| Boot image | 57.671.680 B, `0c69dd4a…33bd` |
| Initramfs | 252.632 B, `84800ac3…c198` |
| Config | 155.056 B, `ad744ee3…d8c7` |

### Header Samsung

`magiskboot repack` mempertahankan `SEANDROID`, `SIGNER_VER02`, dan `VBMETA`
dari boot asli. Bootloader unlocked menerima kernel tanpa tanda tangan
Samsung.

---

## 11. Yang tidak boleh dilakukan

- Flash firmware SW REV lebih rendah.
- Centang Nand Erase / Re-Partition di Odin.
- Menulis ke `recovery`/`misc` saat bereksperimen kernel.
- Memakai boot image model lain.
- Menghapus `/sdcard/Download/boot_backup_*.img` sebelum yakin.

---

## 12. Catatan

- Versi kernel sama dengan stok, jadi modul/driver tidak melihat perbedaan.
- Kernel kit lebih kecil (29,1 MB vs 30,3 MB stok); ukuran partisi tetap.
- Root tidak otomatis menyembunyikan diri. Untuk aplikasi sensitif, aktifkan
  Zygisk + DenyList.
- Hash isi partisi selalu dibaca ulang dan dibandingkan setiap kali menulis.
