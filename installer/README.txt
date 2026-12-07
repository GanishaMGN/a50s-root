a50s crDroid 14 (bgN) + GApps
=============================

ROM untuk Samsung Galaxy A50s (SM-A507FN / a50s).
Isi: crDroid 10.13 arm64 bgN, Android 14, sudah termasuk
Google Play Services + Play Store.

CARA FLASH
----------
1. Boot ke TWRP (Volume Up + Power).
2. Install > pilih ZIP ini > Swipe to confirm.
3. Setelah selesai: Wipe > Format Data > ketik yes.
4. Reboot > System. Boot pertama 5-20 menit.

Yang ditulis oleh ZIP ini:
- system  : image GSI bgN (3,33 GB)
- vendor  : mematikan HAL Samsung (vaultkeeper/cass)
- vbmeta  : verity/verification dimatikan
- boot    : boot Magisk 31.1 (root aktif)

Syarat:
- Bootloader unlocked.
- TWRP sudah terpasang.
- Firmware A507FNXXS7DWD1 (SW REV 7) atau yang kompatibel.

Jangan cabut kabel selama proses. Log ada di /tmp/rom_install.log.

Sumber & panduan:
https://github.com/GanishaMGN/a50s-root
