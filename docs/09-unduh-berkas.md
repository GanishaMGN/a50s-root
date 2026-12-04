# 09 — Unduh firmware stok & image GSI

Dua berkas besar **tidak** disimpan di repo ini. Keduanya diunduh langsung dari
sumber resmi. Halaman ini memuat tautan pasti, ukuran, dan SHA-256 supaya kamu
bisa memastikan unduhan tidak rusak.

| Berkas | Ukuran unduh | Ukuran setelah ekstrak |
|---|---|---|
| Firmware stok `A507FNXXS7DWD1` | ± 4,45 GB (zip) | ± 4,3 GB (4 × `.tar.md5`) |
| GSI `crDroid-10.13-arm64_bgN` | 1,13 GB (`.img.xz`) | 3,33 GB (`.img`) |
| GSI `crDroid-10.13-arm64_bvN` | 0,91 GB (`.img.xz`) | 2,68 GB (`.img`) |

---

## 1. Firmware stok SM-A507FN

Yang dipakai proyek ini: **`A507FNXXS7DWD1`**, Android 11 (R), CSC **XID**
(Indonesia), SW REV **7**. Firmware ini bahan untuk:

- kembali ke stok / rollback (`docs/06-pemulihan.md`),
- mengambil `boot.img` + `vbmeta.img` asli sebelum dipatch,
- memastikan versi bootloader sama dengan yang dipakai kit.

> Firmware **harus** untuk `SM-A507FN`. Jangan pakai punya `SM-A507F` /
> `SM-A507FN/DS` varian lain kalau kode CSC-nya beda — bisa gagal
> `SW REV CHECK FAIL`.

### Cara A — Bifrost (disarankan, gratis, langsung dari server Samsung)

Bifrost adalah penerus SamFirm/Frija dan mengunduh langsung dari Samsung FUS.

1. Unduh **`bifrost-2.1.4-windows-amd64.zip`** (± 106 MB) dari
   <https://github.com/zacharee/Bifrost/releases/latest>
   (ada juga `bifrost.exe` tunggal ± 700 KB).
2. Jalankan, isi:
   - **Model**: `SM-A507FN`
   - **Region/CSC**: `XID` (Indonesia) — atau CSC bawaan HP-mu
   - **Firmware**: pilih `A507FNXXS7DWD1`
3. Klik **Download**. Hasilnya satu zip berisi `AP_…`, `BL_…`, `CP_…`, `CSC_…`
   (masing-masing `.tar.md5`).

Cek CSC HP sebelum memilih region:

```powershell
adb shell getprop ro.csc.sales_code
adb shell getprop ro.build.PDA
```

### Cara B — SamFW (tanpa install aplikasi)

- Halaman firmware:
  <https://samfw.com/firmware/SM-A507FN/XID/A507FNXXS7DWD1>
- Daftar semua region:
  <https://samfw.com/firmware/SM-A507FN>

Pilih region yang sama dengan `ro.csc.sales_code`, lalu unduh lewat tombol
**Download** (gratis, kecepatan terbatas).

### Cara C — SamFrew / SamMobile

- <https://samfrew.com/firmware/model/SM-A507FN/region/XID/>
- <https://www.sammobile.com/samsung/galaxy-a50s/firmware/#SM-A507FN>

SamMobile butuh akun dan membatasi kecepatan. SamFrew cukup untuk mirror.

### Setelah unduh

Ekstrak zip-nya dengan 7-Zip. Kamu akan mendapat 4 berkas:

```
AP_A507FNXXS7DWD1_....tar.md5
BL_A507FNXXS7DWD1_....tar.md5
CP_A507FNXXS7DWD1_....tar.md5
CSC_..._A507FNXXS7DWD1_....tar.md5     (atau HOME_CSC_...)
```

Masukkan ke Odin di slot **AP / BL / CP / CSC**. Jangan centang
`Nand Erase` atau `Re-Partition`.

---

## 2. Image GSI crDroid

Rilis yang dipakai: **`v2025.03.08`** dari
[naz664/crDroid_gsi](https://github.com/naz664/crDroid_gsi/releases/tag/v2025.03.08).

Ambil **satu** varian saja:

| Varian | Isi | Tautan langsung |
|---|---|---|
| `bgN` | **GMS + Play Store** (yang kita pakai) | <https://github.com/naz664/crDroid_gsi/releases/download/v2025.03.08/crDroid-10.13-arm64_bgN-Unofficial.img.xz> |
| `bvN` | vanilla, tanpa GMS | <https://github.com/naz664/crDroid_gsi/releases/download/v2025.03.08/crDroid-10.13-arm64_bvN-Unofficial.img.xz> |

Jangan ambil `arm64_ab` (A/B) atau `a64` (32-bit) — A50s memakai **arm64 A-only**.

### Unduh lewat PowerShell

```powershell
$u = "https://github.com/naz664/crDroid_gsi/releases/download/v2025.03.08/crDroid-10.13-arm64_bgN-Unofficial.img.xz"
curl.exe -L --retry 3 -o .\crDroid-10.13-arm64_bgN.img.xz $u
```

### Ekstrak

```powershell
# 7-Zip
& "C:\Program Files\7-Zip\7z.exe" x .\crDroid-10.13-arm64_bgN.img.xz -o.

# atau xz bawaan
xz -d .\crDroid-10.13-arm64_bgN.img.xz
```

Hasilnya `crDroid-10.13-arm64_bgN.img` (3,33 GB).

### Verifikasi

```powershell
Get-FileHash .\crDroid-10.13-arm64_bgN.img.xz -Algorithm SHA256
Get-FileHash .\crDroid-10.13-arm64_bgN.img    -Algorithm SHA256
```

Nilai yang benar:

| Berkas | Ukuran (byte) | SHA-256 |
|---|---|---|
| `crDroid-10.13-arm64_bgN-Unofficial.img.xz` | 1.216.015.448 | `66d8ab9a2120889c71ea0b85d31939ad9fc35afe5ce46f10641cb2479aa954a7` |
| `crDroid-10.13-arm64_bgN.img` | 3.572.166.656 | `0fc018c9eb0569e28659de4f4b9f4e107c8af9c42c257f07d0169e7ee069256e` |
| `crDroid-10.13-arm64_bvN-Unofficial.img.xz` | 979.735.120 | `fe9681c711119472df778c1563fb72f97dba4821ad8e6aa21c434c29f7931979` |
| `crDroid-10.13-arm64_bvN.img` | 2.874.834.944 | — |

Kalau hash `.xz` cocok, hash `.img` pasti cocok. Kalau beda, unduh ulang —
jangan diflash.

### Pastikan image berisi GMS

```powershell
python .\tools\verify_gms.py .\crDroid-10.13-arm64_bgN.img
```

Harus mencetak `HAS_GMS`. Kalau `NO_GMS`, kamu mengambil varian `bvN`.

---

## 3. Ringkasan tautan

```
Firmware : https://github.com/zacharee/Bifrost/releases/latest
           https://samfw.com/firmware/SM-A507FN/XID/A507FNXXS7DWD1
GSI bgN  : https://github.com/naz664/crDroid_gsi/releases/download/v2025.03.08/crDroid-10.13-arm64_bgN-Unofficial.img.xz
GSI bvN  : https://github.com/naz664/crDroid_gsi/releases/download/v2025.03.08/crDroid-10.13-arm64_bvN-Unofficial.img.xz
TWRP     : https://github.com/GanishaMGN/a50s-root/releases/tag/v1.0.0
```
