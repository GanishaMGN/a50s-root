# PEMULIHAN — kalau kernel baru gagal boot

Prinsip: kit ini **hanya** mengubah partisi `boot`. Partisi `recovery` dan
`misc` tidak disentuh. Karena itu selalu ada jalan pulang.

---

## Tingkat 1 — HP masih bisa dihidupkan

Gejala: nyangkut di logo Samsung, layar hitam, atau reboot sendiri.

1. Tahan **Power ±10 detik** sampai HP benar-benar mati.
2. **Lepas kabel USB** (kabel bisa memicu mode charging).
3. Tekan **Power** sekali, tunggu 60 detik.

Kemungkinan hasil:

| Yang terjadi | Artinya | Langkah |
| --- | --- | --- |
| Masuk Android + root | kernel boot normal, masalah lain | `host\kit.cmd restore` |
| Masuk layar recovery Magisk | cold boot memakai recovery (misc = boot-recovery) | `host\kit.cmd restore` — adb tetap jalan di recovery |
| Masuk Android tanpa root | kernel boot, initramfs tidak jalan | `host\kit.cmd restore` |

`restore` memakai backup terbaru di `/sdcard/Download/boot_backup_*.img`
(dibuat otomatis setiap kali kit menulis partisi boot), menulis ulang
partisi `boot`, lalu reboot.

---

## Tingkat 2 — Android tidak mau masuk, Download Mode masih jalan

1. Matikan HP (tahan Power ±10 detik).
2. Tahan **Volume Down + Volume Up** bersamaan, lalu colok kabel USB.
3. Di layar konfirmasi, tekan **Volume Up** untuk masuk Download Mode.
4. Buat file tar dari backup boot:

```bat
host\make_odin_tar.ps1 -Image C:\path\boot_backup_20261201_140951.img
```

5. Buka **Odin**, klik **AP**, pilih file `.tar` hasil langkah 4.
6. Options: centang **hanya** `Auto Reboot` dan `F. Reset Time`.
7. **Start** sampai PASS.

Butuh root lagi? Cold boot ke recovery Magisk seperti sebelumnya.

---

## Tingkat 3 — Kembali ke firmware asli

Flash firmware **dengan binary yang sama** (SW REV 7) memakai Odin:

- `AP` = firmware AP
- `BL` = firmware BL
- `CP` = firmware CP
- `CSC` = **HOME_CSC** kalau ingin data user dipertahankan
  (CSC biasa akan menghapus data)

Jangan mencampur firmware binary lebih rendah — akan gagal dengan
`SW REV CHECK FAIL`.

---

## File yang sebaiknya disimpan

| File | Isi |
| --- | --- |
| `boot_backup_*.img` di HP | boot sebelum setiap perubahan (57 MB) |
| `ready\boot_4.14.113-24260844.img` | boot kernel kit yang terbukti |
| firmware AP/BL/CP/CSC asli | pemulihan total |
| folder kit ini | semua script + initramfs |

---

## Yang TIDAK boleh dilakukan saat pemulihan

- Jangan centang `Nand Erase` atau `Re-Partition` di Odin.
- Jangan menulis ke partisi `recovery` atau `misc` saat mencoba memperbaiki
  `boot` — itu jalur pulang.
- Jangan memakai boot image dari model lain.
- Jangan flash firmware dengan SW REV lebih rendah dari yang terpasang.
