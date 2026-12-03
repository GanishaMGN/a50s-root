# 06 — Pemulihan (Bootloop & Balik ke Stok)

Prinsip utama: kit hanya mengubah partisi **`boot`**. Partisi **`recovery`**
dan **`misc`** tidak disentuh. Karena itu selalu ada jalan pulang.

Sebelum bereksperimen, pastikan tiga hal ini ada:

1. `boot_backup_*.img` di `/sdcard/Download/` (dibuat otomatis oleh kit),
2. `recovery.img` stok dari firmware,
3. firmware stok lengkap + Odin di PC.

---

## Tingkat 1 — HP masih bisa dihidupkan

Gejala: nyangkut di logo, layar hitam, atau reboot sendiri.

1. Tahan **Power ±10 detik** sampai HP benar-benar mati.
2. **Lepas kabel USB** (kabel bisa memicu mode charging).
3. Tekan **Power** sekali, tunggu 60 detik.

| Yang terjadi | Arti | Langkah |
|---|---|---|
| Masuk Android + root | kernel boot normal | `host\kit.cmd restore` |
| Masuk recovery Magisk | cold boot lewat recovery | `host\kit.cmd restore` — adb tetap jalan |
| Masuk Android tanpa root | initramfs tidak jalan | `host\kit.cmd restore` |
| Tetap di logo | boot rusak | lanjut Tingkat 2 |

`restore` memakai backup terbaru:

```powershell
cd kit
host\kit.cmd restore
```

Atau pilih file tertentu:

```powershell
host\kit.cmd restore ..\backup\boot_stock.img
```

---

## Tingkat 2 — Android tidak mau masuk, Download Mode jalan

1. Matikan HP (tahan Power ±10 detik).
2. Tahan **Volume Down + Volume Up**, colok USB.
3. Tekan **Volume Up** untuk masuk Download Mode.
4. Ubah backup boot menjadi `.tar`:

```powershell
cd kit
.\host\make_odin_tar.ps1 -Image ..\backup\boot_backup_20261203_120000.img
```

5. Odin → **AP** → pilih `.tar` hasil langkah 4.
6. Options: **hanya** `Auto Reboot` + `F. Reset Time`.
7. **Start** sampai PASS.

Kalau HP masih tidak mau boot, lanjut Tingkat 3.

---

## Tingkat 3 — Balik ke firmware stok

1. Masuk Download Mode.
2. Odin:
   - **BL** → `BL_A507FNXXS7DWD1_....tar.md5`
   - **AP** → `AP_A507FNXXS7DWD1_....tar.md5`
   - **CP** → `CP_A507FNXXS7DWD1_....tar.md5`
   - **CSC** → `CSC_...` (hapus data) atau `HOME_CSC_...` (pertahankan data)
3. **Jangan** centang `Nand Erase` / `Re-Partition`.
4. Start → tunggu PASS → HP reboot.

Ini mengembalikan semuanya: boot, recovery, system, vendor. Root hilang.

> **SW REV tidak boleh turun.** Kalau perangkat SW REV 7, flash firmware SW REV 7
> atau lebih baru. Firmware SW REV 6 akan gagal dengan `SW REV CHECK FAIL`.

---

## Tingkat 4 — Hanya recovery yang rusak

Kalau Android masih bisa masuk tetapi recovery bermasalah:

```powershell
# dari Android yang root
& $adb push .\recovery_stock.img /data/local/tmp/
& $adb shell "su -c 'dd if=/data/local/tmp/recovery_stock.img of=/dev/block/by-name/recovery bs=4096'"
& $adb shell "su -c sync"
```

Atau lewat Odin: bungkus `recovery.img` menjadi tar (nama di dalam tar harus
`recovery.img`), lalu flash di **AP**.

---

## Tingkat 5 — GSI tidak mau boot

1. Masuk TWRP (**Volume Up + Power**).
2. **Wipe → Format Data → yes**.
3. Flash ulang GSI.
4. Kalau masih gagal:
   - cek `vbmeta` harus `flags=03000000`,
   - coba varian GSI lain (`bvN` vs `bgN`),
   - coba TWRP lain,
   - balik ke stok (Tingkat 3).

---

## Membuat tar untuk Odin

Odin mencari nama file tertentu di dalam tar:

| Partisi | Nama di dalam tar |
|---|---|
| boot | `boot.img` |
| recovery | `recovery.img` |
| vbmeta | `vbmeta.img` |

Script `make_odin_tar.ps1` menerima `-Name`:

```powershell
# boot
.\host\make_odin_tar.ps1 -Image .\boot_backup.img

# recovery
.\host\make_odin_tar.ps1 -Image .\recovery_stock.img -Name recovery.img -Out .\recovery_stock.tar

# vbmeta
.\host\make_odin_tar.ps1 -Image .\vbmeta_disabled.img -Name vbmeta.img -Out .\vbmeta_disabled.tar
```

Cek isi tar:

```powershell
tar -tf .\file.tar
```

---

## Tabel berkas cadangan

| Berkas | Isi | Kegunaan |
|---|---|---|
| `boot_backup_*.img` | boot sebelum setiap perubahan (57 MB) | restore cepat |
| `boot_stock.img` | boot stok murni | balik ke stok |
| `recovery_stock.img` | recovery stok | pulihkan recovery |
| `magisk_patched_recovery.tar` | recovery ber-Magisk | root awal |
| `twrp-3.5.2_a50s.tar` | TWRP | jalur GSI |
| firmware AP/BL/CP/CSC | firmware lengkap | pemulihan total |
| `vbmeta_disabled.img` | vbmeta flags `0x3` | matikan verity |

---

## Yang TIDAK boleh dilakukan saat pemulihan

- Jangan centang **Nand Erase** atau **Re-Partition** di Odin.
- Jangan menulis ke partisi `recovery`/`misc` saat memperbaiki `boot` —
  itu jalur pulang.
- Jangan memakai boot image dari model lain (A50, A51, M31, dst).
- Jangan flash firmware dengan SW REV lebih rendah.
- Jangan kunci ulang bootloader selama masih ada binary custom.
- Jangan hapus `/sdcard/Download/boot_backup_*.img` sebelum yakin.

---

## Gejala umum

| Gejala | Sebab | Solusi |
|---|---|---|
| Logo Samsung berulang | boot/kernel tidak cocok | restore boot / flash stok |
| Layar hitam, getar | kernel panic | restore boot |
| `su` hilang setelah reboot | tahap 03 belum permanen | lanjut tahap 04 |
| Magisk "N/A" | versi app/core tidak cocok | install ulang Magisk 31.1, Direct Install |
| Odin `SW REV CHECK FAIL` | firmware lebih rendah | pakai SW REV ≥ perangkat |
| Odin `Only official...` | bootloader terkunci | unlock ulang |
| TWRP tidak mau boot | build tidak cocok binary 7 | cari TWRP lain / batalkan GSI |
| GSI bootloop | data lama / verity | format data, cek vbmeta |

---

Kembali ke: **[README](../README.md)**
