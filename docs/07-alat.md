# 07 — Alat & Unduhan

Semua yang dipakai di repo ini, lengkap dengan versi uji dan tautan resmi.
Usahakan memakai versi yang sama; versi lain biasanya bekerja, tapi risiko
perbedaan perilaku ada di Odin dan Magisk.

---

## 1. PC Windows

| Alat | Versi uji | Unduhan | Catatan |
|---|---|---|---|
| Android Platform Tools | 35.0.2+ | <https://developer.android.com/tools/releases/platform-tools> | berisi `adb` |
| Samsung USB Driver | 1.7.61.0 | <https://developer.samsung.com/android-usb-driver> | wajib untuk Download Mode |
| Odin | **3.14.1** | XDA / mirror tepercaya | jangan pakai versi modif sembarangan |
| 7-Zip | 23+ | <https://www.7-zip.org/> | butuh dukungan LZ4 untuk `recovery.img.lz4` |
| Magisk APK | **31.1 (31100)** | <https://github.com/topjohnwu/Magisk/releases> | patch recovery + modul |
| Python | 3.10+ | <https://www.python.org/downloads/> | opsional, untuk skrip |
| scrcpy | 3.x | <https://github.com/Genymobile/scrcpy/releases> | opsional, pengganti MTP |
| Git | 2.40+ | <https://git-scm.com/download/win> | kalau mau clone repo |

### Instal cepat lewat winget

```powershell
winget install Google.PlatformTools
winget install 7zip.7zip
winget install Genymobile.scrcpy
winget install Python.Python.3.12
winget install Git.Git
```

Samsung USB Driver dan Odin biasanya tidak ada di winget — unduh manual.

### Lokasi `adb` yang dipakai kit

`kit.ps1` mencari `adb` di:

```
%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe
%ANDROID_HOME%\platform-tools\adb.exe
%ANDROID_SDK_ROOT%\platform-tools\adb.exe
C:\platform-tools\adb.exe
C:\adb\adb.exe
PATH
```

Kalau `adb` ada di tempat lain, tambahkan foldernya ke `PATH`.

---

## 2. Server Linux (untuk build kernel)

| Item | Spesifikasi |
|---|---|
| OS | Ubuntu 22.04 / 24.04 (Debian 12 juga bisa) |
| CPU | 4 core (8 lebih cepat) |
| RAM | 8 GB |
| Disk | 30 GB kosong |
| Akses | SSH dari PC, login key tanpa password |
| Toolchain | AOSP clang `r353983c` — diunduh `setup_server.sh` |

Paket yang dipasang otomatis:

```bash
git build-essential bc bison flex libssl-dev libelf-dev \
lz4 zstd cpio python3 wget curl ca-certificates \
gcc-aarch64-linux-gnu binutils-aarch64-linux-gnu
```

Kalau ingin memasang manual:

```bash
sudo apt-get update
sudo apt-get install -y git build-essential bc bison flex libssl-dev \
  libelf-dev lz4 zstd cpio python3 wget curl ca-certificates \
  gcc-aarch64-linux-gnu binutils-aarch64-linux-gnu
```

Toolchain:

```
https://android.googlesource.com/platform/prebuilts/clang/host/linux-x86/+archive/refs/tags/android-10.0.0_r47/clang-r353983c.tar.gz
```

Wrapper `clang` bawaan AOSP butuh Python 2. `setup_server.sh` menggantinya
dengan symlink ke `clang-9`.

---

## 3. Android

| Aplikasi | Versi | Fungsi |
|---|---|---|
| Magisk | 31.1 | root, modul, patch image |
| TWRP | 3.5.2 (a50s) | recovery untuk GSI |
| Aurora Store | 4.8.5 | alternatif Play Store (opsional) |

---

## 4. Firmware & GSI

Berkas besar **tidak** ada di repo. Unduh dari sumber resmi:

| Berkas | Ukuran | Sumber |
|---|---|---|
| Firmware `A507FNXXS7DWD1` (XID) | ± 4,45 GB | [Bifrost](https://github.com/zacharee/Bifrost/releases/latest) · [SamFW](https://samfw.com/firmware/SM-A507FN/XID/A507FNXXS7DWD1) |
| `crDroid-10.13-arm64_bgN.img.xz` | 1,13 GB | [unduh langsung](https://github.com/naz664/crDroid_gsi/releases/download/v2025.03.08/crDroid-10.13-arm64_bgN-Unofficial.img.xz) |
| `crDroid-10.13-arm64_bvN.img.xz` | 0,91 GB | [unduh langsung](https://github.com/naz664/crDroid_gsi/releases/download/v2025.03.08/crDroid-10.13-arm64_bvN-Unofficial.img.xz) |
| `twrp-3.5.2_a50s.tar` | 45,7 MB | Releases repo ini |
| `multidisabler-samsung-3.2b5.zip` | 4 KB | repo ini (`gsi/`) |

Firmware harus untuk **SM-A507FN** dan **SW REV 7** (atau lebih baru).
Langkah unduh, ekstrak, dan verifikasi SHA-256 ada di
[`09-unduh-berkas.md`](09-unduh-berkas.md).

---

## 5. Berkas dari repo ini

| Berkas | Ukuran | SHA-256 |
|---|---|---|
| `kit/initramfs/magisk-31100-a50s.cpio.gz` | 252.632 B | `84800ac35b3223492a45767d1c9b4d90fa6b479f7c27d6d31ff40192fe01c198` |
| `kit/config/a50s-4.14.113.config` | 155.056 B | `ad744ee3ea4ddae8f085535df809757ba3f9af18e553b5bdde5c3a016ccdd8c7` |

Dari halaman **Releases**:

| Berkas | Ukuran | SHA-256 |
|---|---|---|
| `boot_4.14.113-24260844.img` | 57.671.680 B | `0c69dd4a7ffa6bbbb728c3a444648ecf0ba927d02d5ea698d3fa863d529d33bd` |
| `Image_4.14.113-24260844` | 29.177.868 B | `4bbc2aea8b68442eb7949fe10cb8c5a8fdff525bcdaf4266436e75ed0a942948` |
| `twrp-3.5.2_a50s.tar` | 45,7 MB | lihat `SHA256SUMS` di release |
| `a50s-crDroid14-bgN-v1.1.0.zip` | 1,22 GB | `63023ae952f426f690159bacc6dd2441fa8a44bceec85419e424f484e255b1ad` |

---

## 6. Verifikasi unduhan

### Windows

```powershell
Get-FileHash .\file.img -Algorithm SHA256
```

### Linux

```bash
sha256sum file.img
```

Bandingkan dengan nilai di tabel / halaman release. Kalau beda, **jangan
flash**.

---

## 7. Cek versi alat

```powershell
adb version
git --version
7z | Select-Object -First 3
python --version
```

Di server:

```bash
clang --version | head -2
aarch64-linux-gnu-gcc --version | head -1
make --version | head -1
```

---

## 8. Catatan tentang Odin

- Odin adalah tool tidak resmi (bocor dari Samsung). Tidak ada situs "resmi".
- Pakai versi **3.14.1** yang banyak dipakai komunitas.
- Jangan pakai Odin yang sudah dimodifikasi kecuali kamu tahu isinya.
- Matikan antivirus sementara jika Odin diblokir.
- Jalankan sebagai Administrator.
- Selalu cek `ID:COM` sebelum Start.

---

## 9. Catatan tentang Magisk

- Ambil dari **GitHub resmi topjohnwu**, bukan mirror.
- Versi uji: **31.1 (31100)**.
- Untuk Samsung, saat patch `recovery.img` pastikan **Recovery Mode** aktif.
- Jangan update Magisk lewat aplikasi tanpa membaca changelog — beberapa versi
  mengubah cara patch.

---

Kembali ke: **[README](../README.md)**
