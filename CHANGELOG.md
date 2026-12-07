# Changelog

## v1.1.0 — 2026-12-07

### Ditambahkan

- **ROM ZIP standar** `a50s-crDroid14-bgN-v1.1.0.zip` — flash di TWRP seperti
  ROM ponsel biasa. Isi: GSI `bgN` (GApps otomatis), boot Magisk, vbmeta
  disabled. Masuk GitHub Releases.
- `installer/` — pemasang TWRP: tulis system (streaming 4 bagian), verifikasi
  SHA-256, patch vendor, tulis vbmeta + boot.
- `kit/host/build_rom_zip.ps1` — pembuat ZIP (cek hash, pecah 1 GiB, deflate
  tanpa ZIP64, uji arsip).
- `docs/10-rom-zip.md` — panduan flash ROM ZIP + cara build ulang.
- `.gitignore` — folder `dist/` (hasil build, masuk Releases).

## v1.0.0 — 2026-12-03

Rilis pertama.

### Ditambahkan

- Panduan lengkap dari firmware stok sampai root permanen.
- `kit/` — host PowerShell, skrip perangkat, build kernel, initramfs Magisk,
  config kernel.
- `kit/server/apply_patches.py` — 4 tambalan source kernel (idempotent).
- `kit/extras/AutoRootRearm.zip` — penjaga `misc` untuk root cold boot.
- `kit/extras/vbmeta_disabled.img` — vbmeta flags `0x3` untuk GSI.
- `gsi/` — skrip backup, flash system, patch vendor, format data.
- `gsi/flash_gsi.sh` — cek prasyarat + tulis TWRP (stage 1) dengan verifikasi.
- `gsi/post_gsi.sh` — cek pasca-boot (ROM, GMS, root, modul).
- `gsi/multidisabler-samsung-3.2b5.zip` — disabler Samsung (oleh Ian Macdonald).
- `tools/rescue-dexopt.ps1` — penyelamat dexopt macet.
- `docs/09-unduh-berkas.md` — tautan unduh firmware stok + GSI, ukuran, dan SHA-256.
- `tools/verify_gms.py` — cek GMS di image GSI.
- Dokumentasi pemulihan 5 tingkat.

### Terbukti

- SM-A507FN, Android 11, `A507FNXXS7DWD1`, SW REV 7.
- Kernel `4.14.113-24260844`, Magisk 31.1.
- Root aktif 2× reboot hangat + cold boot.
- GSI crDroid 10.13 `arm64_bvN` dan `arm64_bgN` boot.
