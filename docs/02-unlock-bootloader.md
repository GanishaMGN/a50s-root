# 02 — Unlock Bootloader

Tanpa bootloader unlocked, Odin akan menolak image yang tidak ditandatangani
Samsung. Unlock **menghapus seluruh data** dan **men-trip Knox permanen**.

---

## 1. Yang terjadi saat unlock

| Dampak | Keterangan |
|---|---|
| Semua data hilang | termasuk foto, chat, akun, `/sdcard` |
| Knox `0x1` | permanen, tidak bisa dikembalikan |
| Samsung Pay/Pass/Wallet | berhenti bekerja |
| Secure Folder | berhenti bekerja |
| Sebagian aplikasi bank | menolak jalan (bisa dibantu Zygisk/DenyList, tidak selalu) |
| Garansi | biasanya hangus |
| Peringatan saat boot | layar kuning "bootloader unlocked" |

Kalau salah satu di atas tidak bisa diterima, **berhenti di sini** dan jangan
lanjut.

---

## 2. Aktifkan OEM Unlocking

1. Hubungkan HP ke internet (Wi-Fi/data).
2. **Settings → About phone → Software information**.
3. Ketuk **Build number** 7× sampai muncul "You are now a developer".
4. Kembali → **Developer options**.
5. Aktifkan:
   - **OEM unlocking**
   - **USB debugging**
6. Kalau **OEM unlocking** abu-abu/tidak muncul:
   - pastikan HP sudah login akun Samsung/Google dan terhubung internet,
   - restart, tunggu 10–30 menit, buka lagi,
   - di sebagian unit perlu menunggu hingga 7 hari sejak pertama kali
     pengaturan developer aktif. Jangan akali dengan mengubah tanggal.

> Jangan menyalakan ulang ponsel setelah OEM unlocking aktif sebelum masuk
> Download Mode — di beberapa firmware toggle-nya bisa hilang sementara.

---

## 3. Masuk Download Mode

1. Matikan HP.
2. Tahan **Volume Down + Volume Up** bersamaan.
3. Sambil menahan, colok kabel USB ke PC.
4. Layar peringatan muncul → tekan **Volume Up** sekali.

Kalau berhasil, layar Download Mode menampilkan informasi perangkat dan Odin
mendeteksi port.

---

## 4. Proses unlock

1. Di layar Download Mode, **tekan dan tahan Volume Up ±7 detik**.
2. Muncul konfirmasi "Unlock bootloader?" → tekan **Volume Up** untuk setuju.
3. HP restart dan **menghapus semua data** (bisa 1–5 menit).
4. Setelah masuk setup wizard, jangan restore apa pun dulu.

Kalau tombol Volume Up tidak memunculkan konfirmasi, ulangi dari langkah 3 —
biasanya kabel harus tercolok sebelum tombol ditahan.

---

## 5. Verifikasi

Setelah setup awal (boleh skip semua akun), aktifkan lagi USB debugging lalu:

```powershell
$adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
& $adb shell getprop ro.boot.verifiedbootstate   # harus: orange
& $adb shell getprop ro.boot.flash.locked        # harus: 0
& $adb shell getprop ro.boot.warranty_bit        # harus: 1
```

Arti:

| Properti | Nilai | Arti |
|---|---|---|
| `verifiedbootstate` | `green` | bootloader terkunci, firmware resmi |
| | `orange` | **unlocked** — siap flash |
| `flash.locked` | `1` | terkunci |
| | `0` | **unlocked** |
| `warranty_bit` | `1` | Knox sudah trip |

Kalau masih `green`/`1`, unlock belum berhasil.

---

## 6. Setelah unlock

1. **Jangan kunci ulang bootloader** selama masih ada binary/kernel custom.
   Relock dengan boot tidak bertanda tangan Samsung bisa membuat perangkat
   tidak mau boot sama sekali.
2. Aktifkan lagi **Developer options → USB debugging**.
3. Menu **OEM unlocking** mungkin hilang setelah unlock — itu normal.
4. Jangan terima update OTA. OTA bisa menaikkan SW REV dan mempersempit
   pilihan firmware.

---

## 7. Kalau gagal

| Gejala | Sebab umum | Solusi |
|---|---|---|
| Menu OEM unlocking tidak ada | belum login akun / belum 7 hari | login, tunggu, restart |
| Volume Up tidak mengunlock | kabel belum tercolok saat menahan | ulangi urutan |
| HP restart ke setup tapi masih `green` | tombol unlock tidak terkonfirmasi | ulangi, tahan lebih lama |
| Layar "An error has occurred" | firmware/koneksi bermasalah | masuk Download Mode, flash firmware stok |

---

Lanjut: **[03 — Root Awal lewat Recovery Magisk](03-root-awal-recovery.md)**
