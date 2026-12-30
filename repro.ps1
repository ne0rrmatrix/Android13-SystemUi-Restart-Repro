#requires -Version 7
<#
.SYNOPSIS
    Restarts System UI twice on a fresh Android 13 emulator and counts how often Android creates the activity of the app.
.DESCRIPTION
    Creates its own emulator, and deletes it at the end.
#>
param([int]$Port = 5580, [string]$SystemImage = 'system-images;android-33;google_apis;x86_64')

$ErrorActionPreference = 'Stop'
$sdk = $env:ANDROID_HOME ? $env:ANDROID_HOME : (Join-Path $env:LOCALAPPDATA 'Android/Sdk')
$extension = $IsWindows ? '.exe' : ''
$adb = Join-Path $sdk "platform-tools/adb$extension"
$emulator = Join-Path $sdk "emulator/emulator$extension"
$avdManager = Join-Path $sdk "cmdline-tools/latest/bin/avdmanager$($IsWindows ? '.bat' : '')"
$serial = "emulator-$Port"
$avd = 'SystemUiRestartRepro'
$package = 'com.example.systemuirestartrepro'

function Wait-Until([scriptblock]$Condition, [int]$Seconds, [string]$Description) {
    $deadline = (Get-Date).AddSeconds($Seconds)
    while (-not (& $Condition)) {
        if ((Get-Date) -gt $deadline) { throw "Timed out: $Description" }
        Start-Sleep -Seconds 1
    }
}

function Get-CreatedCount { @(& $adb -s $serial logcat -d -s SystemUiRestartRepro:I | Select-String 'Activity created').Count }

dotnet build "$PSScriptRoot/src/SystemUiRestartRepro" -c Debug -v q -nologo -p:RuntimeIdentifier=android-x64
if ($LASTEXITCODE -ne 0) { throw 'The build failed' }
$apk = Get-ChildItem "$PSScriptRoot/src/SystemUiRestartRepro/bin/Debug" -Recurse -Filter '*-Signed.apk' | Sort-Object LastWriteTime | Select-Object -Last 1

'no' | & $avdManager create avd --force --name $avd --package $SystemImage --device pixel_5 | Out-Null
$process = Start-Process $emulator -ArgumentList '-avd', $avd, '-port', $Port, '-no-snapshot', '-wipe-data', '-no-audio', '-no-boot-anim' -PassThru
try {
    Wait-Until { "$(& $adb -s $serial shell getprop sys.boot_completed 2>$null)".Trim() -eq '1' } 300 'the emulator did not boot'
    & $adb -s $serial root | Out-Null
    & $adb -s $serial wait-for-device
    & $adb -s $serial install -r $apk.FullName | Out-Null
    & $adb -s $serial shell am wait-for-broadcast-idle | Out-Null
    & $adb -s $serial logcat -c
    & $adb -s $serial shell monkey -p $package -c android.intent.category.LAUNCHER 1 2>&1 | Out-Null
    Wait-Until { (Get-CreatedCount) -ge 1 } 60 'the app did not start'
    Start-Sleep -Seconds 10
    "Before a restart of System UI:           activity created $(Get-CreatedCount) time(s)"

    foreach ($restart in 'first', 'second') {
        $oldId = "$(& $adb -s $serial shell pidof com.android.systemui)".Trim()
        $before = Get-CreatedCount
        & $adb -s $serial shell kill -9 $oldId
        Wait-Until { $id = "$(& $adb -s $serial shell pidof com.android.systemui)".Trim(); $id -and $id -ne $oldId } 60 'System UI did not come back'
        Start-Sleep -Seconds 20
        "After the $($restart.PadRight(6)) restart of System UI: activity created $(Get-CreatedCount) time(s)$((Get-CreatedCount) -gt $before ? ', Android recreated it' : '')"
    }
}
finally {
    & $adb -s $serial emu kill 2>$null | Out-Null
    if (-not $process.WaitForExit(30000)) { Stop-Process -Id $process.Id }
    Start-Sleep -Seconds 3
    & $avdManager delete avd --name $avd | Out-Null
}
