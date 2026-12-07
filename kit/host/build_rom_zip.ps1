<#
.SYNOPSIS
    Membuat ROM ZIP standar untuk TWRP: crDroid 14 (bgN) + GApps + boot Magisk.

.DESCRIPTION
    Hasil: dist\a50s-crDroid14-bgN-v<versi>.zip
    ZIP berisi:
        META-INF/com/google/android/update-binary
        META-INF/com/google/android/updater-script
        README.txt
        system.img.001 .. system.img.004   (image bgN dipecah 1 GiB)
        boot.img                          (Magisk 31.1)
        vbmeta.img                        (verity/verification mati)

    Image dipecah supaya setiap entri ZIP < 2 GiB. unzip 32-bit di
    TWRP 3.5.2 aman membacanya, lalu installer menyambungnya dengan dd.

.PARAMETER Image
    Image GSI bgN. Default: ..\..\..\a50s-root\gsi\extract\crDroid-10.13-arm64_bgN.img

.PARAMETER BootImage
    Boot Magisk. Default: ..\..\..\a50s-root\KIT\ready\boot_4.14.113-24260844.img

.PARAMETER OutDir
    Folder hasil. Default: <repo>\dist

.PARAMETER Version
    Versi yang dipakai di nama berkas. Default: 1.1.0
#>
[CmdletBinding()]
param(
    [string]$Image,
    [string]$BootImage,
    [string]$OutDir,
    [string]$Version = "1.1.0"
)

$ErrorActionPreference = "Stop"

$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
$WorkRoot = Split-Path $RepoRoot -Parent

if (-not $Image) {
    $Image = Join-Path $WorkRoot "a50s-root\gsi\extract\crDroid-10.13-arm64_bgN.img"
}
if (-not $BootImage) {
    $BootImage = Join-Path $WorkRoot "a50s-root\KIT\ready\boot_4.14.113-24260844.img"
}
if (-not $OutDir) {
    $OutDir = Join-Path $RepoRoot "dist"
}

$SevenZip = "C:\Program Files\7-Zip\7z.exe"
if (-not (Test-Path $SevenZip)) {
    $SevenZip = (Get-Command 7z.exe -ErrorAction SilentlyContinue).Source
}
if (-not $SevenZip) { throw "7-Zip tidak ditemukan. Pasang dari https://7-zip.org/" }

# Nilai ini ditanam juga di installer/META-INF/.../update-binary.
$ImgSize  = 3572166656
$ImgSha   = "0fc018c9eb0569e28659de4f4b9f4e107c8af9c42c257f07d0169e7ee069256e"
$BootSize = 57671680
$BootSha  = "0c69dd4a7ffa6bbbb728c3a444648ecf0ba927d02d5ea698d3fa863d529d33bd"
$PartSize = 1GB    # 1 GiB per bagian

function Assert-File([string]$Path, [long]$Size, [string]$Sha, [string]$Label) {
    if (-not (Test-Path $Path)) { throw "$Label tidak ada: $Path" }
    $f = Get-Item $Path
    if ($f.Length -ne $Size) {
        throw ("{0} ukurannya {1:N0} byte, seharusnya {2:N0}" -f $Label, $f.Length, $Size)
    }
    $h = (Get-FileHash $Path -Algorithm SHA256).Hash.ToLower()
    if ($h -ne $Sha) {
        throw "$Label SHA-256 tidak cocok:`n  dapat $h`n  harus $Sha"
    }
    Write-Host ("  OK {0}: {1:N0} byte  {2}" -f $Label, $Size, $Sha)
}

Write-Host "== Memeriksa bahan =="
Assert-File $Image     $ImgSize  $ImgSha  "image bgN"
Assert-File $BootImage $BootSize $BootSha "boot Magisk"

$Stage = Join-Path $env:TEMP "a50s-rom-build"
if (Test-Path $Stage) { Remove-Item $Stage -Recurse -Force }
New-Item -ItemType Directory -Force -Path $Stage | Out-Null

Write-Host "== Menyalin installer =="
Copy-Item (Join-Path $RepoRoot "installer\*") $Stage -Recurse -Force
Copy-Item (Join-Path $RepoRoot "kit\extras\vbmeta_disabled.img") (Join-Path $Stage "vbmeta.img") -Force
Copy-Item $BootImage (Join-Path $Stage "boot.img") -Force

Write-Host "== Memecah image (1 GiB per bagian) =="
$in = [System.IO.File]::OpenRead($Image)
try {
    $buf = New-Object byte[] (16MB)
    $remaining = [long]$ImgSize
    $idx = 1
    while ($remaining -gt 0) {
        $toWrite = [Math]::Min([long]$PartSize, $remaining)
        $name = "system.img.{0:D3}" -f $idx
        $path = Join-Path $Stage $name
        $out = [System.IO.File]::Create($path)
        try {
            $left = $toWrite
            while ($left -gt 0) {
                $want = [int][Math]::Min([long]$buf.Length, $left)
                $read = $in.Read($buf, 0, $want)
                if ($read -le 0) { throw "EOF tak terduga saat memecah image" }
                $out.Write($buf, 0, $read)
                $left -= $read
            }
        } finally {
            $out.Dispose()
        }
        Write-Host ("  {0}  {1:N0} byte" -f $name, (Get-Item $path).Length)
        $remaining -= $toWrite
        $idx++
    }
} finally {
    $in.Dispose()
}

$ZipName = "a50s-crDroid14-bgN-v$Version.zip"
$ZipPath = Join-Path $OutDir $ZipName
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
if (Test-Path $ZipPath) { Remove-Item $ZipPath -Force }

Write-Host "== Membuat ZIP (deflate) =="
Push-Location $Stage
try {
    $parts = Get-ChildItem "system.img.*" | Sort-Object Name | ForEach-Object { $_.Name }
    $sevenArgs = @(
        "a", "-tzip", "-mm=Deflate", "-mx=5", "-mcu=off", "-mtc=off", "-mta=off", "-y",
        $ZipPath, "META-INF", "README.txt", "vbmeta.img", "boot.img"
    ) + $parts
    & $SevenZip @sevenArgs
    if ($LASTEXITCODE -ne 0) { throw "7-Zip gagal (exit $LASTEXITCODE)" }
} finally {
    Pop-Location
}

Write-Host "== Menguji ZIP =="
& $SevenZip t $ZipPath | Select-Object -Last 4
if ($LASTEXITCODE -ne 0) { throw "ZIP rusak (7-Zip test gagal)" }

$zipHash = (Get-FileHash $ZipPath -Algorithm SHA256).Hash.ToLower()
$zipSize = (Get-Item $ZipPath).Length
$shaFile = "$ZipPath.sha256"
$utf8 = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText($shaFile, "$zipHash  $ZipName`n", $utf8)

Write-Host ""
Write-Host "== Selesai =="
Write-Host ("  ZIP    : {0}" -f $ZipPath)
Write-Host ("  ukuran : {0:N0} byte ({1:N1} MB)" -f $zipSize, ($zipSize / 1MB))
Write-Host ("  SHA256 : {0}" -f $zipHash)
Write-Host ("  daftar : {0}" -f $shaFile)

Remove-Item $Stage -Recurse -Force
