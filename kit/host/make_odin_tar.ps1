#Requires -Version 5.1
<#
  Ubah file boot image (57 MB) menjadi .tar siap flash di Odin (slot AP).

  Pemakaian:
      .\make_odin_tar.ps1 -Image C:\path\boot_backup_20261201_140951.img
      .\make_odin_tar.ps1 -Image backup.img -Out restore_boot.tar
      .\make_odin_tar.ps1 -Image recovery_stock.img -Name recovery.img -Out recovery.tar

  Catatan:
  - Nama file di dalam tar harus sesuai partisi: boot.img / recovery.img /
    vbmeta.img. Odin mencari nama itu.
  - Memakai tar bawaan Windows 10/11 (bsdtar), tidak perlu 7-Zip.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$Image,

    [string]$Out,

    [ValidateSet('boot.img', 'recovery.img', 'vbmeta.img')]
    [string]$Name = 'boot.img'
)

$ErrorActionPreference = 'Stop'

if (-not (Test-Path $Image -PathType Leaf)) {
    throw "File boot image tidak ditemukan: $Image"
}

$Image = (Resolve-Path $Image).Path
if (-not $Out) {
    $dir = Split-Path -Parent $Image
    $stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
    $Out = Join-Path $dir "boot_restore_$stamp.tar"
}
$Out = [System.IO.Path]::GetFullPath($Out)

$tmp = Join-Path $env:TEMP ('odintar_' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $tmp -Force | Out-Null
Copy-Item $Image (Join-Path $tmp $Name) -Force

Push-Location $tmp
try {
    & tar -cf $Out $Name
    if ($LASTEXITCODE -ne 0) { throw 'tar gagal membuat file.' }
}
finally {
    Pop-Location
    Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
}

$tar = Get-Item $Out
Write-Host ''
Write-Host "Siap untuk Odin (AP): $($tar.FullName)"
Write-Host "Ukuran: $($tar.Length) byte"
Write-Host ''
Write-Host 'Langkah Odin:'
Write-Host '  AP      -> pilih file tar di atas'
Write-Host '  Options -> hanya Auto Reboot + F. Reset Time'
Write-Host '  Start   -> tunggu PASS'
