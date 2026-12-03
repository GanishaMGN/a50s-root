#Requires -Version 5.1
<#
  KIT ROOT A50s — root Magisk permanen lewat kernel custom.

  Semua perintah dijalankan dari folder KIT:

    .\host\kit.ps1 status
    .\host\kit.ps1 build
    .\host\kit.ps1 flash  out\Image_20261201_140000
    .\host\kit.ps1 install-boot ready\boot_4.14.113-24260844.img
    .\host\kit.ps1 restore
    .\host\kit.ps1 verify
    .\host\kit.ps1 config

  Kalau PowerShell menolak menjalankan script:
    powershell -ExecutionPolicy Bypass -File host\kit.ps1 status
  atau pakai host\kit.cmd status
#>
[CmdletBinding()]
param(
    [Parameter(Position = 0)]
    [ValidateSet('status', 'build', 'flash', 'install-boot', 'restore', 'verify', 'config', 'help')]
    [string]$Action = 'help',

    [Parameter(Position = 1)]
    [string]$Image,

    [string]$ServerHost = 'CR_Server'
)

# Catatan: adb/ssh/scp menulis progres ke stderr. Kalau 'Stop', PowerShell
# menganggapnya error dan script berhenti. Kita pakai 'Continue' dan
# memeriksa $LASTEXITCODE secara eksplisit di langkah-langkah penting.
$ErrorActionPreference = 'Continue'
$Kit = Split-Path -Parent $PSScriptRoot
$DeviceDir = Join-Path $Kit 'device'
$RemoteKit = '/root/a50s-kit'

# ----------------------------------------------------------------------------
# Utilitas
# ----------------------------------------------------------------------------
function Find-Adb {
    $candidates = @()
    if ($env:LOCALAPPDATA) { $candidates += (Join-Path $env:LOCALAPPDATA 'Android\Sdk\platform-tools\adb.exe') }
    if ($env:ANDROID_HOME) { $candidates += (Join-Path $env:ANDROID_HOME 'platform-tools\adb.exe') }
    if ($env:ANDROID_SDK_ROOT) { $candidates += (Join-Path $env:ANDROID_SDK_ROOT 'platform-tools\adb.exe') }
    $candidates += @('C:\platform-tools\adb.exe', 'C:\adb\adb.exe')
    foreach ($p in $candidates) {
        if (Test-Path $p) { return $p }
    }
    $cmd = Get-Command adb.exe -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    throw 'adb.exe tidak ditemukan. Pasang Android Platform Tools dan pastikan adb ada di PATH.'
}

$script:Adb = Find-Adb

function Get-DeviceList {
    return ((& $script:Adb devices 2>$null) -join "`n")
}

function Wait-Device {
    param([int]$TimeoutSec = 300)
    $deadline = (Get-Date).AddSeconds($TimeoutSec)
    while ((Get-Date) -lt $deadline) {
        if ((Get-DeviceList) -match '(?m)\s+device\s*$') { return $true }
        Start-Sleep -Seconds 5
    }
    return $false
}

function Assert-Device {
    if (-not ((Get-DeviceList) -match '(?m)\s+device\s*$')) {
        throw "HP tidak terhubung lewat ADB. Cek kabel, buka kunci layar, dan izinkan USB debugging."
    }
}

function Push-DeviceScripts {
    & $script:Adb shell 'mkdir -p /data/local/tmp/kit /sdcard/Download/kit' 2>$null | Out-Null
    $utf8 = New-Object System.Text.UTF8Encoding($false)
    foreach ($f in Get-ChildItem $DeviceDir -Filter *.sh) {
        # Normalisasi CRLF -> LF di Windows, supaya script pasti bisa dijalankan.
        $text = [System.IO.File]::ReadAllText($f.FullName)
        $text = $text -replace "`r`n", "`n"
        $text = $text -replace "`r", "`n"
        $tmp = Join-Path $env:TEMP ("kitpush_" + $f.Name)
        [System.IO.File]::WriteAllText($tmp, $text, $utf8)
        & $script:Adb push $tmp "/data/local/tmp/kit/$($f.Name)" 2>$null | Out-Null
        Remove-Item $tmp -Force -ErrorAction SilentlyContinue
    }
}

function Run-Root {
    param(
        [Parameter(Mandatory = $true)][string]$Script,
        [string]$ScriptArgs = ''
    )
    $line = "su -c 'sh /data/local/tmp/kit/$Script $ScriptArgs'"
    & $script:Adb shell $line
}

function Reboot-And-Verify {
    Write-Host '== reboot =='
    & $script:Adb reboot
    Start-Sleep -Seconds 20
    if (-not (Wait-Device 300)) {
        throw 'HP tidak kembali online dalam 5 menit. Cek layar HP dan baca extras\PEMULIHAN.md'
    }
    Start-Sleep -Seconds 30
    Run-Root 'verify.sh'
}

function Get-Sha256([string]$Path) {
    return (Get-FileHash -Path $Path -Algorithm SHA256).Hash.ToLower()
}

# ----------------------------------------------------------------------------
# Aksi
# ----------------------------------------------------------------------------
function Show-Status {
    Write-Host '== adb devices =='
    & $script:Adb devices -l
    if (-not ((Get-DeviceList) -match '(?m)\s+device\s*$')) {
        Write-Host ''
        Write-Host 'HP tidak terdeteksi. Periksa:'
        Write-Host ' - kabel USB tersambung dan bukan mode charge-only'
        Write-Host ' - USB debugging aktif (Settings > Developer options)'
        Write-Host ' - layar tidak terkunci, dialog "Allow USB debugging" sudah diizinkan'
        return
    }
    Write-Host ''
    & $script:Adb shell 'getprop ro.product.model; getprop ro.product.device; getprop ro.serialno; getprop ro.build.display.id; getprop ro.boot.bootreason; uname -r'
    Write-Host ''
    & $script:Adb shell "su -c 'id'" 2>$null
}

function Invoke-Build {
    Write-Host "== kirim kit ke server: $ServerHost =="
    ssh -o BatchMode=yes $ServerHost "mkdir -p $RemoteKit"
    if ($LASTEXITCODE -ne 0) { throw "Tidak bisa SSH ke $ServerHost." }
    scp -q -o BatchMode=yes -r "$Kit\server" "$Kit\config" "$Kit\initramfs" ($ServerHost + ':' + $RemoteKit + '/')
    if ($LASTEXITCODE -ne 0) { throw 'Gagal mengirim kit ke server.' }

    Write-Host '== build (20-60 menit) =='
    ssh -o BatchMode=yes $ServerHost "bash $RemoteKit/server/build_kernel.sh"
    if ($LASTEXITCODE -ne 0) { throw 'Build gagal. Lihat log di server: /root/a50s-build.log' }

    $outDir = Join-Path $Kit 'out'
    New-Item -ItemType Directory -Force -Path $outDir | Out-Null
    $stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
    $dest = Join-Path $outDir "Image_$stamp"
    scp -q -o BatchMode=yes ($ServerHost + ':' + $RemoteKit + '/out/Image') $dest
    if ($LASTEXITCODE -ne 0) { throw 'Gagal mengunduh hasil build.' }

    Write-Host ''
    Write-Host "Image : $dest"
    Write-Host "sha256: $(Get-Sha256 $dest)"
    Write-Host "Ukuran: $((Get-Item $dest).Length) byte"
}

function Invoke-Flash {
    param([string]$Path)
    if (-not $Path) { $Path = Join-Path $Kit 'ready\Image_4.14.113-24260844' }
    if (-not (Test-Path $Path)) { throw "Image kernel tidak ada: $Path" }
    if (-not (Test-Path $Path -PathType Leaf)) { throw "Bukan file: $Path" }

    Assert-Device
    Push-DeviceScripts

    Write-Host '== 1/4 backup boot saat ini =='
    Run-Root 'dump_boot.sh' '/sdcard/Download/kit/current_boot.img'

    Write-Host '== 2/4 kirim kernel =='
    & $script:Adb push $Path '/sdcard/Download/kit/custom_kernel' 2>$null | Out-Null

    Write-Host '== 3/4 repack boot (header Samsung dipertahankan) =='
    Run-Root 'repack.sh' '/sdcard/Download/kit/custom_kernel /sdcard/Download/kit/current_boot.img'
    if ($LASTEXITCODE -ne 0) { throw 'Repack gagal. Tidak ada yang ditulis ke partisi boot.' }

    Write-Host '== 4/4 tulis ke partisi boot =='
    Run-Root 'install.sh' '/data/local/tmp/kit/repack/new-boot.img'
    if ($LASTEXITCODE -ne 0) { throw 'Install gagal. Boot lama masih utuh (lihat output backup di atas).' }

    Reboot-And-Verify
}

function Invoke-InstallBoot {
    param([string]$Path)
    if (-not $Path) { $Path = Join-Path $Kit 'ready\boot_4.14.113-24260844.img' }
    if (-not (Test-Path $Path)) { throw "Boot image tidak ada: $Path" }

    Assert-Device
    Push-DeviceScripts

    Write-Host '== 1/3 backup boot saat ini =='
    Run-Root 'dump_boot.sh'
    if ($LASTEXITCODE -ne 0) { throw 'Backup gagal. Dibatalkan.' }

    Write-Host '== 2/3 kirim boot image =='
    & $script:Adb push $Path '/sdcard/Download/kit/boot_to_install.img' 2>$null | Out-Null

    Write-Host '== 3/3 tulis ke partisi boot =='
    Run-Root 'install.sh' '/sdcard/Download/kit/boot_to_install.img'
    if ($LASTEXITCODE -ne 0) { throw 'Install gagal. Boot lama masih utuh.' }

    Reboot-And-Verify
}

function Invoke-Restore {
    param([string]$Path)
    Assert-Device
    Push-DeviceScripts

    if ($Path) {
        if (-not (Test-Path $Path)) { throw "File restore tidak ada: $Path" }
        & $script:Adb push $Path '/sdcard/Download/kit/restore.img' 2>$null | Out-Null
        Write-Host '== restore dari file =='
        Run-Root 'restore.sh' '/sdcard/Download/kit/restore.img'
    }
    else {
        Write-Host '== restore dari backup terbaru di HP =='
        Run-Root 'restore.sh'
    }
    if ($LASTEXITCODE -ne 0) { throw 'Restore gagal.' }

    Reboot-And-Verify
}

function Invoke-Verify {
    Assert-Device
    Push-DeviceScripts
    Run-Root 'verify.sh'
}

function Invoke-Config {
    Assert-Device
    Push-DeviceScripts
    Run-Root 'dump_config.sh'
    if ($LASTEXITCODE -ne 0) { throw 'Gagal mengambil config.' }
    $dest = Join-Path $Kit 'config\a50s-device.config'
    & $script:Adb pull '/sdcard/Download/a50s.config' $dest 2>$null | Out-Null
    Write-Host "Config tersimpan: $dest"
    Write-Host 'Gunakan config ini untuk build paling cocok dengan HP tersebut.'
}

function Show-Help {
    Write-Host @'
KIT ROOT A50s — perintah:

  .\host\kit.ps1 status
      Cek HP terhubung, kernel apa yang jalan, dan apakah root aktif.

  .\host\kit.ps1 build
      Build kernel dari source di server (CR_Server), hasil di folder out\.
      Butuh server Linux yang sudah disiapkan (server\setup_server.sh).

  .\host\kit.ps1 flash [Image]
      Ambil boot dari HP -> ganti kernel -> tulis balik -> reboot -> verifikasi.
      Tanpa argumen memakai ready\Image_4.14.113-24260844.

  .\host\kit.ps1 install-boot [boot.img]
      Langsung tulis boot image utuh (paling cepat, tanpa build/repack).
      Tanpa argumen memakai ready\boot_4.14.113-24260844.img.

  .\host\kit.ps1 restore [boot.img]
      Kembalikan partisi boot dari backup terbaru di HP, atau dari file.

  .\host\kit.ps1 verify
      Cetak status kernel + root + modul + SELinux.

  .\host\kit.ps1 config
      Simpan /proc/config.gz HP ini ke config\a50s-device.config.

Prasyarat: HP sudah root lewat recovery Magisk (script ini butuh root untuk
menulis partisi boot). Baca README.md untuk urutan lengkap.
'@
}

# ----------------------------------------------------------------------------
# Main
# ----------------------------------------------------------------------------
try {
    switch ($Action) {
        'status'       { Show-Status }
        'build'        { Invoke-Build }
        'flash'        { Invoke-Flash -Path $Image }
        'install-boot' { Invoke-InstallBoot -Path $Image }
        'restore'      { Invoke-Restore -Path $Image }
        'verify'       { Invoke-Verify }
        'config'       { Invoke-Config }
        default        { Show-Help }
    }
}
catch {
    Write-Host ''
    Write-Host ('GAGAL: ' + $_.Exception.Message) -ForegroundColor Red
    exit 1
}
