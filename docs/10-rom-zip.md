# 10 — ROM ZIP standar (flash di TWRP)

Cara paling mudah memasang crDroid 14 + GApps di A50s: **satu ZIP**, flash di
TWRP seperti ROM ponsel lain. Tidak perlu ADB, tidak perlu menjalankan skrip
satu per satu.

```
a50s-crDroid14-bgN-v1.1.0.zip
├── META-INF/com/google/android/update-binary   pemasang (shell TWRP)
├── META-INF/com/google/android/updater-script
├── README.txt                                  petunjuk singkat
├── system.img.001 … system.img.004              GSI bgN (3,33 GB, dipecah)
├── boot.img                                    boot Magisk 31.1
└── vbmeta.img                                  verity/verification mati
```

**GApps sudah otomatis di dalamnya.** Image yang dipakai adalah varian
**`bgN`** — sudah membawa Google Play Services (`com.google.android.gms`),
Play Store (`com.android.vending`), dan GSF. Tidak ada paket GApps terpisah
yang perlu di-flash. Ini disengaja: GApps pihak ketiga untuk Android 14 GSI
sering tidak cocok, sedangkan `bgN` sudah dirakit menyatu dengan ROM.

---

## 1. Yang dilakukan ZIP ini

| Tahap | Aksi |
|---|---|
| 1/5 | Tulis image `system` (3,33 GB) langsung dari ZIP |
| 2/5 | Verifikasi SHA-256 system + superblock ext4 |
| 3/5 | Patch `vendor`: matikan `vaultkeeper` / `cass` (HAL Samsung tak dipakai GSI) |
| 4/5 | Tulis `vbmeta` dengan flags `03000000` (verity + verification mati) |
| 5/5 | Tulis `boot` Magisk 31.1 + verifikasi SHA-256 |

Image dipecah menjadi 4 bagian **1 GiB** agar setiap entri ZIP < 2 GiB.
`unzip` 32-bit di TWRP 3.5.2 aman membacanya; pemasang menyambung keempatnya
langsung ke partisi `system` lewat `dd` — tanpa perlu ruang 3,3 GB di
`/sdcard`.

Yang **tidak** dilakukan otomatis: format `/data`. Kamu harus melakukannya
manual setelah flash (langkah 3 di bawah). Ini standar ROM custom — data lama
tidak boleh dipertahankan saat pindah ROM.

---

## 2. Prasyarat

- Bootloader **unlocked** (`docs/02`).
- **TWRP 3.5.2** sudah terpasang (`docs/05` bagian 5).
- Firmware **`A507FNXXS7DWD1`** (SW REV 7) atau yang kompatibel.
- Baterai > 50%, kabel data siap.

> ZIP ini menulis `boot` Magisk. Kalau kamu punya kernel/root lain dan ingin
> mempertahankannya, jangan pakai ZIP ini — pakai jalur manual `gsi/`
> (hanya menulis `system`).

---

## 3. Cara flash

1. Salin ZIP ke HP:

   ```powershell
   adb push .\a50s-crDroid14-bgN-v1.1.0.zip /sdcard/
   ```

   (MTP sering tidak jalan di TWRP; `adb push` lebih andal.)

2. Masuk TWRP: matikan HP, lalu **Volume Up + Power** sampai logo.

3. **Install** → pilih `a50s-crDroid14-bgN-v1.1.0.zip` → **Swipe to confirm**.
   Proses 10–20 menit (tulis + verifikasi 3,3 GB). Jangan cabut kabel.

4. Setelah selesai: **Wipe → Format Data → ketik `yes`**.
   Ini wajib; tanpa ini ROM akan bootloop karena `/data` lama.

5. **Reboot → System**. Boot pertama 5–20 menit.

6. Setelah masuk Android: buka **Play Store**, login akun Google. Play Store
   akan memperbarui Play Services sendiri.

---

## 4. Cek setelah boot

```powershell
adb push .\gsi\post_gsi.sh /data/local/tmp/
adb shell "sh /data/local/tmp/post_gsi.sh"
```

Yang harus terlihat:

```
== GMS ==
package:com.google.android.gms
package:com.android.vending
package:com.google.android.gsf
== versi Play Services ==
versionName=...
== root ==
uid=0(root) ...
```

Kalau GMS ada tapi Play Store belum bisa login, buka
**Settings → Apps → Google Play Services → Storage → Clear data**, lalu buka
Play Store lagi.

---

## 5. Kalau gagal

| Gejala | Penyebab / solusi |
|---|---|
| `perangkat '...' bukan a50s` | ZIP untuk model lain. Hentikan. |
| `SHA-256 system TIDAK cocok` | ZIP rusak saat transfer. Salin ulang lewat `adb push`, cek hash. |
| `system masih ter-mount` | Reboot ke TWRP lagi, jangan mount System. |
| Bootloop setelah flash | `/data` belum diformat. Ulangi langkah 4. |
| Play Store “Device is not certified” | GSI tidak ditandatangani vendor. Login Google tetap bisa; untuk Play Integrity lihat catatan di bawah. |
| Tidak ada suara / kamera aneh | Itu keterbatasan GSI, bukan pemasang. Lihat `docs/08-faq.md`. |

> **Play Integrity:** GSI crDroid tidak lolos `MEETS_DEVICE_INTEGRITY` tanpa
> bantuan modul. ZIP ini tidak menyertakan modul pihak ketiga. Kalau aplikasi
> tertentu (mis. voucher Grab) tetap menolak, pasang modul Play Integrity
> sepulang dari boot — di luar cakupan paket ini.

---

## 6. Membangun ulang ZIP

Skrip build ada di repo, jadi kamu bisa membuat versi sendiri:

```powershell
cd a50s-root-publish
.\kit\host\build_rom_zip.ps1 -Version 1.1.0
```

Bahan yang dicari skrip (bisa dioverride dengan parameter):

| Parameter | Default |
|---|---|
| `-Image` | `..\a50s-root\gsi\extract\crDroid-10.13-arm64_bgN.img` |
| `-BootImage` | `..\a50s-root\KIT\ready\boot_4.14.113-24260844.img` |
| `-OutDir` | `dist\` |

Skrip memeriksa SHA-256 bahan, memecah image, membuat ZIP deflate tanpa
ZIP64, lalu menguji arsip dan menulis `.sha256`.

---

## 7. Berkas rilis

| Berkas | Ukuran | SHA-256 |
|---|---|---|
| `a50s-crDroid14-bgN-v1.1.0.zip` | 1.283.685.555 B (1,22 GB) | `63023ae952f426f690159bacc6dd2441fa8a44bceec85419e424f484e255b1ad` |

Unduh dari
<https://github.com/GanishaMGN/a50s-root/releases/tag/v1.1.0>.

Setelah unduh, cocokkan:

```powershell
Get-FileHash .\a50s-crDroid14-bgN-v1.1.0.zip -Algorithm SHA256
```

Kalau hash beda, unduh ulang — jangan diflash.
