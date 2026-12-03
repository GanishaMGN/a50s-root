# Rescue: HP macet di "Mengupdate ponsel..." / "Updating phone"
#
# Penyebab yang sudah terbukti di A50s ini:
#   dex2oat macet total (0% CPU) saat meng-optimasi
#   /system/priv-app/SmartManager_v6_DeviceSecurity (Samsung Device Security).
#   Library PA_NWD_LIB menunggu TIMA/TrustZone yang tidak pernah menjawab.
#   system_server lalu menunggu selamanya di "Waiting dexopt async done",
#   dan layar berhenti di "Mengupdate ponsel...".
#
# Skrip ini mematikan dex2oat yang macet. PackageManager akan menyerah pada
# paket itu dan melanjutkan boot. Aman: aplikasi tetap jalan (mode verify).
#
# Pakai dari PC:
#   powershell -ExecutionPolicy Bypass -File rescue-dexopt.ps1
#   powershell -ExecutionPolicy Bypass -File rescue-dexopt.ps1 -Threshold 30

param(
    [int]$Threshold = 45,     # detik tanpa CPU sebelum dianggap macet
    [int]$Timeout   = 900     # total detik menunggu boot
)

$adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
if (-not (Test-Path $adb)) { $adb = "adb" }

function Say($m) { Write-Host $m }

Say "== Rescue dexopt =="
Say "ambang macet : $Threshold detik tanpa CPU"
Say "batas tunggu : $Timeout detik"
Say ""

$deadline = (Get-Date).AddSeconds($Timeout)
$killed = 0
$lastCpu = @{}

while ((Get-Date) -lt $deadline) {

    $state = & $adb shell "getprop sys.boot_completed" 2>$null
    $state = "$state".Trim()
    if ($state -eq "1") {
        Say ""
        Say "BOOT SELESAI. Tidak perlu rescue lagi."
        break
    }

    $pids = & $adb shell "ps -A -o PID,NAME 2>/dev/null | grep dex2oat | awk '{print `$1}'" 2>$null
    $pids = @($pids | Where-Object { "$_".Trim() -match '^\d+$' } | ForEach-Object { "$_".Trim() })

    if ($pids.Count -eq 0) {
        Say "[$(Get-Date -Format HH:mm:ss)] tidak ada dex2oat berjalan, menunggu..."
        Start-Sleep -Seconds 5
        continue
    }

    foreach ($pid in $pids) {
        $t = & $adb shell "awk '{print `$14+`$15}' /proc/$pid/stat 2>/dev/null" 2>$null
        $t = "$t".Trim()
        if ($t -notmatch '^\d+$') { continue }

        if ($lastCpu.ContainsKey($pid)) {
            $prev = $lastCpu[$pid]
            $delta = [int]$t - [int]$prev.Jiffies
            $stuckFor = ((Get-Date) - $prev.Since).TotalSeconds

            if ($delta -eq 0 -and $stuckFor -ge $Threshold) {
                $apk = & $adb shell "tr '\0' ' ' < /proc/$pid/cmdline 2>/dev/null | sed 's/.*--zip-location=\([^ ]*\).*/\1/'" 2>$null
                Say "[$(Get-Date -Format HH:mm:ss)] MACET ${stuckFor}s (0 CPU): PID $pid  $("$apk".Trim())"
                & $adb shell "su -c 'kill -9 $pid'" 2>$null | Out-Null
                Say "                -> di-kill, lanjut paket berikutnya"
                $killed++
                $lastCpu.Remove($pid) | Out-Null
            } elseif ($delta -gt 0) {
                $lastCpu[$pid] = @{ Jiffies = [int]$t; Since = Get-Date }
            }
        } else {
            $lastCpu[$pid] = @{ Jiffies = [int]$t; Since = Get-Date }
        }
    }

    Start-Sleep -Seconds 10
}

Say ""
Say "== hasil =="
Say "dex2oat dimatikan : $killed"
$final = & $adb shell "getprop sys.boot_completed" 2>$null
Say "boot_completed    : $("$final".Trim())"

if ("$final".Trim() -ne "1") {
    Say ""
    Say "Belum selesai. Jalankan sekali lagi dengan ambang lebih kecil:"
    Say "  .\rescue-dexopt.ps1 -Threshold 20"
}
