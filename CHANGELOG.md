# Changelog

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
- `tools/rescue-dexopt.ps1` — penyelamat dexopt macet.
- `tools/verify_gms.py` — cek GMS di image GSI.
- Dokumentasi pemulihan 5 tingkat.

### Terbukti

- SM-A507FN, Android 11, `A507FNXXS7DWD1`, SW REV 7.
- Kernel `4.14.113-24260844`, Magisk 31.1.
- Root aktif 2× reboot hangat + cold boot.
- GSI crDroid 10.13 `arm64_bvN` dan `arm64_bgN` boot.
