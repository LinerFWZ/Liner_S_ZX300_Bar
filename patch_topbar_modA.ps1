param(
    [ValidateSet("selftest", "apply", "restore")]
    [string]$Mode = "selftest",
    [ValidateSet("ask", "clean", "volbar", "stock")]
    [string]$Style = "ask",
    [ValidateSet("ask", "on", "off")]
    [string]$TrackCenter = "ask",
    [ValidateSet("ask", "fade50", "fade70", "stock")]
    [string]$LyricStyle = "ask",
    [ValidateSet("auto", "en", "zh")]
    [string]$Lang = "auto",
    [string]$TestDir = "",
    [switch]$Pause
)
$ErrorActionPreference = "Stop"
$ScriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Definition
$QmlDir     = Join-Path $ScriptRoot "qml"
$BackupDir  = Join-Path $ScriptRoot "backup"
$CsPath     = Join-Path $ScriptRoot "Zx300TopBarPatcher.cs"
$IsZh = if ($Lang -eq "zh") { $true }
        elseif ($Lang -eq "en") { $false }
        else { ([System.Globalization.CultureInfo]::CurrentUICulture.Name -like "zh*") }
$I18N = @{
    zh = @{
        Banner          = '=== Sony NW-ZX300 / ZX300A (Walkman One 3.02) UI 增强补丁工具 ==='
        StyleTitle      = '[1/3] 请选择顶栏布局方案：'
        StyleOpt1       = '  [1] 简洁单行方案 (28px，隐藏顶栏音量条，最大化清爽空间)'
        StyleOpt2       = '  [2] 保留音量条方案 (38px，图标居中避让 + 紧凑音量进度条)'
        StyleOpt3       = '  [3] 保持原厂顶栏布局 (不修改顶栏)'
        StylePrompt     = '请输入选项 [1-3] (直接回车默认 1)'
        StyleInvalid    = '输入无效，请输入 1、2 或 3。'
        TrackTitle      = '[2/3] 是否开启播放页曲目序号斜杠 (/) 居中修复？'
        TrackOpt1       = '  [1] 开启居中修复 (推荐)'
        TrackOpt2       = '  [2] 保持原厂偏移 (不修改)'
        TrackPrompt     = '请输入选项 [1-2] (直接回车默认 1)'
        TrackInvalid    = '输入无效，请输入 1 或 2。'
        LyricTitle      = '[3/3] 请选择歌词显示与专辑封面淡化模式：'
        LyricOpt1       = '  [1] 叠加在封面上 - 50% 轻度淡化 (#80000000，保留更多封面色彩细节，不挡底部 UI)'
        LyricOpt2       = '  [2] 叠加在封面上 - 70% 深度暗化 (#B3000000，高对比度，适合纯白/浅色封面)'
        LyricOpt3       = '  [3] 保持原厂弹窗歌词样式 (不修改)'
        LyricPrompt     = '请输入选项 [1-3] (直接回车默认 1)'
        LyricInvalid    = '输入无效，请输入 1、2 或 3。'
        NoChange        = '三项均选择了「不修改」，无需刷入，已安全退出。'
        AdbNotFound     = '未找到 adb.exe！请将 platform-tools 放入本目录或添加到系统 PATH。'
        NoDevice        = '未检测到已连接的 NW-ZX300 / ZX300A！请连接 USB 并在机器屏幕上关闭「USB 大容量存储」。'
        LockedDevice    = '已锁定 Walkman 设备序列号: '
        BackupSaved     = '已自动保存原厂主程序备份: '
        UsingBackup     = '使用本地纯净原厂备份生成补丁: '
        UsingDirect     = '本地无备份，检测到机内版本兼容，启用免备份直接覆盖模式: '
        PushInstalling  = '正在原子写入机内路径: '
        ApplyDone       = '补丁刷入完成！正在同步文件系统并重启 Walkman...'
        RestoreNoBak    = 'backup 目录中未找到任何备份文件，无法执行还原！'
        RestoreDone     = '原厂主程序已全部还原！正在重启 Walkman...'
        SelfTestOk      = '全部 QML 槽位压缩容量与校验自检通过！'
        PressAnyKey     = '按回车键退出...'
    }
    en = @{
        Banner          = '=== Sony NW-ZX300 / ZX300A (Walkman One 3.02) UI Patcher ==='
        StyleTitle      = '[1/3] Select Top Bar Layout Style:'
        StyleOpt1       = '  [1] Clean Single-Row (28px, hides top volume bar)'
        StyleOpt2       = '  [2] Keep Volume Bar (38px, aligned icons + compact volume bar)'
        StyleOpt3       = '  [3] Keep Stock Top Bar (no change)'
        StylePrompt     = 'Enter choice [1-3] (default 1)'
        StyleInvalid    = 'Invalid input. Please enter 1, 2, or 3.'
        TrackTitle      = '[2/3] Enable Track Counter Slash (/) Centering Fix?'
        TrackOpt1       = '  [1] Enable centering fix (Recommended)'
        TrackOpt2       = '  [2] Keep stock alignment (no change)'
        TrackPrompt     = 'Enter choice [1-2] (default 1)'
        TrackInvalid    = 'Invalid input. Please enter 1 or 2.'
        LyricTitle      = '[3/3] Select Lyrics Cover Overlay & Dimming Mode:'
        LyricOpt1       = '  [1] Cover Overlay - 50% Light Fade (#80000000, preserves cover colors, unblocks UI)'
        LyricOpt2       = '  [2] Cover Overlay - 70% Deep Dim (#B3000000, high contrast for bright/white covers)'
        LyricOpt3       = '  [3] Keep Stock Popup Lyrics (no change)'
        LyricPrompt     = 'Enter choice [1-3] (default 1)'
        LyricInvalid    = 'Invalid input. Please enter 1, 2, or 3.'
        NoChange        = 'No modifications selected. Exiting without changes.'
        AdbNotFound     = 'adb.exe not found! Place platform-tools in this folder or add adb to PATH.'
        NoDevice        = 'No NW-ZX300 / ZX300A detected! Connect via USB and turn OFF [USB Mass Storage] on screen.'
        LockedDevice    = 'Locked onto Walkman serial: '
        BackupSaved     = 'Saved clean stock backup: '
        UsingBackup     = 'Patching from clean local backup: '
        UsingDirect     = 'No local backup; compatible patched binary detected, applying direct overwrite: '
        PushInstalling  = 'Atomically installing to device: '
        ApplyDone       = 'Patch applied! Syncing filesystem and rebooting Walkman...'
        RestoreNoBak    = 'No backup files found in backup/ directory. Cannot restore!'
        RestoreDone     = 'Stock binaries restored! Rebooting Walkman...'
        SelfTestOk      = 'All QML slot compression capacities and checksum self-tests passed!'
        PressAnyKey     = 'Press Enter to exit...'
    }
}
$M = if ($IsZh) { $I18N.zh } else { $I18N.en }
if (-not ([System.Management.Automation.PSTypeName]"Zx300TopBarPatcher").Type) {
    $csSrc = [System.IO.File]::ReadAllText($CsPath, [System.Text.Encoding]::UTF8)
    Add-Type -TypeDefinition $csSrc -ReferencedAssemblies @("System.dll", "System.Core.dll", "System.IO.Compression.dll")
}
function Read-QmlFile([string]$Name, [bool]$Required = $true) {
    $p = Join-Path $QmlDir $Name
    if (Test-Path -LiteralPath $p) {
        return [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
    }
    if ($Required) { throw "Missing QML resource: $p" }
    return ""
}
function Resolve-LayoutStyle([string]$Preset) {
    switch ($Preset.ToLowerInvariant()) {
        "clean"  { return 1 }
        "volbar" { return 2 }
        "stock"  { return 0 }
    }
    Write-Host ""
    Write-Host $M.StyleTitle -ForegroundColor Cyan
    Write-Host $M.StyleOpt1
    Write-Host $M.StyleOpt2
    Write-Host $M.StyleOpt3
    while ($true) {
        $ans = (Read-Host $M.StylePrompt).Trim()
        if ([string]::IsNullOrEmpty($ans) -or $ans -eq "1") { return 1 }
        if ($ans -eq "2") { return 2 }
        if ($ans -eq "3") { return 0 }
        Write-Host $M.StyleInvalid -ForegroundColor Yellow
    }
}
function Resolve-TrackCenter([string]$Preset) {
    switch ($Preset.ToLowerInvariant()) {
        "on"  { return $true }
        "off" { return $false }
    }
    Write-Host ""
    Write-Host $M.TrackTitle -ForegroundColor Cyan
    Write-Host $M.TrackOpt1
    Write-Host $M.TrackOpt2
    while ($true) {
        $ans = (Read-Host $M.TrackPrompt).Trim()
        if ([string]::IsNullOrEmpty($ans) -or $ans -eq "1") { return $true }
        if ($ans -eq "2") { return $false }
        Write-Host $M.TrackInvalid -ForegroundColor Yellow
    }
}
function Resolve-LyricStyle([string]$Preset) {
    switch ($Preset.ToLowerInvariant()) {
        "fade50" { return 1 }
        "fade70" { return 2 }
        "stock"  { return 0 }
    }
    Write-Host ""
    Write-Host $M.LyricTitle -ForegroundColor Cyan
    Write-Host $M.LyricOpt1
    Write-Host $M.LyricOpt2
    Write-Host $M.LyricOpt3
    while ($true) {
        $ans = (Read-Host $M.LyricPrompt).Trim()
        if ([string]::IsNullOrEmpty($ans) -or $ans -eq "1") { return 1 }
        if ($ans -eq "2") { return 2 }
        if ($ans -eq "3") { return 0 }
        Write-Host $M.LyricInvalid -ForegroundColor Yellow
    }
}
function Find-Adb {
    $cands = @(
        (Join-Path $ScriptRoot "adb.exe"),
        (Join-Path $ScriptRoot "platform-tools\adb.exe"),
        (Join-Path $ScriptRoot "tools\adb.exe"),
        (Join-Path $env:LOCALAPPDATA "Android\Sdk\platform-tools\adb.exe")
    )
    foreach ($c in $cands) { if ($c -and (Test-Path -LiteralPath $c)) { return $c } }
    $cmd = Get-Command "adb.exe" -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    throw $M.AdbNotFound
}
function Invoke-Adb([string]$AdbExe, [string[]]$AdbArgs) {
    $prevEap = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    try {
        $out = & $AdbExe @AdbArgs 2>&1
        $code = $LASTEXITCODE
    } finally {
        $ErrorActionPreference = $prevEap
    }
    $lines = @($out | ForEach-Object { "$_" })
    if ($code -ne 0) {
        throw ("ADB failed (exit {0}): adb {1}`n{2}" -f $code, ($AdbArgs -join " "), ($lines -join "`n"))
    }
    return ,$lines
}
function Invoke-AdbShell([string]$AdbExe, [string]$Serial, [string]$ShellCmd) {
    $prevEap = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    try {
        $out = & $AdbExe -s $Serial shell $ShellCmd 2>&1
    } finally {
        $ErrorActionPreference = $prevEap
    }
    return (($out | ForEach-Object { "$_" }) -join "`n").Trim()
}
function Resolve-WalkmanSerial([string]$AdbExe) {
    $lines = Invoke-Adb $AdbExe @("devices")
    $serials = @()
    foreach ($ln in $lines) {
        $s = "$ln".Trim()
        if ($s -match "^([^\s]+)\s+device$") {
            $serials += $Matches[1]
        }
    }
    foreach ($ser in $serials) {
        $probe = Invoke-AdbShell $AdbExe $ser "if [ -f /system/vendor/sony/bin/HgrmMediaPlayerApp ]; then echo WALKMAN_OK; fi"
        if ($probe -match "WALKMAN_OK") { return $ser }
    }
    throw $M.NoDevice
}
function Install-RemoteBinary([string]$AdbExe, [string]$Serial, [string]$LocalFile, [string]$RemotePath) {
    Write-Host ($M.PushInstalling + $RemotePath) -ForegroundColor Cyan
    $localBytes = [System.IO.File]::ReadAllBytes($LocalFile)
    $expectedLen = $localBytes.Length
    $stageName = ($RemotePath.TrimStart('/') -replace '/', '__')
    $probeTmp = Invoke-AdbShell $AdbExe $Serial "(busybox mkdir -p /data/local/tmp/topbar_mod 2>/dev/null || mkdir -p /data/local/tmp/topbar_mod 2>/dev/null) && echo /data/local/tmp/topbar_mod || ((busybox mkdir -p /tmp/topbar_mod 2>/dev/null || mkdir -p /tmp/topbar_mod 2>/dev/null) && echo /tmp/topbar_mod)"
    $remoteTmpDir = ($probeTmp -split "`n" | Where-Object { $_.Trim() -match "^/" } | Select-Object -Last 1)
    if ([string]::IsNullOrWhiteSpace($remoteTmpDir)) { $remoteTmpDir = "/tmp" }
    $remoteTmpDir = $remoteTmpDir.Trim()
    $remoteStage = "$remoteTmpDir/$stageName"
    $remoteTargetTmp = "$RemotePath.tmp_mod"
    [void](Invoke-AdbShell $AdbExe $Serial "busybox rm -f '$remoteStage' 2>/dev/null || rm '$remoteStage' 2>/dev/null || true")
    [void](Invoke-Adb $AdbExe @("-s", $Serial, "push", $LocalFile, $remoteStage))
    $installCmd = "(busybox mount -o remount,rw /system 2>/dev/null || mount -o remount,rw /system 2>/dev/null || mount -o rw,remount /system 2>/dev/null || true); " +
                  "(busybox rm -f '$remoteTargetTmp' 2>/dev/null || rm '$remoteTargetTmp' 2>/dev/null || true); " +
                  "(busybox cp -f '$remoteStage' '$remoteTargetTmp' 2>/dev/null || cp '$remoteStage' '$remoteTargetTmp') && " +
                  "(busybox chown 0:2000 '$remoteTargetTmp' 2>/dev/null || chown 0.2000 '$remoteTargetTmp' 2>/dev/null || chown 0:2000 '$remoteTargetTmp' 2>/dev/null || busybox chown 0:0 '$remoteTargetTmp' 2>/dev/null || true) && " +
                  "(busybox chmod 755 '$remoteTargetTmp' 2>/dev/null || chmod 755 '$remoteTargetTmp') && " +
                  "(busybox mv -f '$remoteTargetTmp' '$RemotePath' 2>/dev/null || mv '$remoteTargetTmp' '$RemotePath') && " +
                  "(busybox rm -f '$remoteStage' 2>/dev/null || rm '$remoteStage' 2>/dev/null || true) && echo INSTALL_OK"
    $res = Invoke-AdbShell $AdbExe $Serial $installCmd
    if ($res -notmatch "INSTALL_OK") {
        throw "Failed to install $RemotePath : $res"
    }
    $szCheck = Invoke-AdbShell $AdbExe $Serial "(busybox wc -c < '$RemotePath' 2>/dev/null || busybox stat -c '%s' '$RemotePath' 2>/dev/null || wc -c < '$RemotePath' 2>/dev/null)"
    $actualDigits = if ($szCheck -match "(\d+)") { $Matches[1] } else { "" }
    if ($actualDigits -ne "$expectedLen") {
        throw "Remote size verification failed on $RemotePath (got '$szCheck', expected $expectedLen)."
    }
    Write-Host "  [OK] $RemotePath ($expectedLen bytes)" -ForegroundColor Green
}

$RemoteTargets = @(
    "/system/vendor/sony/bin/HgrmMediaPlayerApp",
    "/system/vendor/sony/bin/HgrmMediaPlayerApp_vendor",
    "/system/etc/.mod/HgrmMediaPlayerApp_n"
)
try {
    Write-Host $M.Banner -ForegroundColor Green
    $QML_HEADER  = Read-QmlFile "HeaderArea.qml"  $true
    $QML_VOL     = Read-QmlFile "VolumeArea.qml"  $true
    $QML_STATUS  = Read-QmlFile "StatusBar.qml"   $true
    $QML_SCRUB   = Read-QmlFile "ScrubBar.qml"    $true
    $QML_ABSCRUB = Read-QmlFile "AbScrubBar.qml"  $true
    $QML_LYRIC   = Read-QmlFile "SyncLyricDisp.qml" $false
    $QML_BPC     = Read-QmlFile "BasicPlayerControls.qml" $false
    if ($Mode -eq "selftest") {
        foreach ($tm in @(1, 2)) {
            foreach ($ct in @($true, $false)) {
                foreach ($lm in @(0, 1, 2)) {
                    [void][Zx300TopBarPatcher]::VerifySlotsOnly(
                        $QML_HEADER, $QML_VOL, $QML_STATUS, $QML_SCRUB, $QML_ABSCRUB, $QML_LYRIC, $QML_BPC,
                        $tm, $ct, $lm, $IsZh
                    )
                }
            }
        }
        if ($TestDir -and (Test-Path -LiteralPath $TestDir)) {
            $bins = Get-ChildItem -LiteralPath $TestDir -File | Where-Object { $_.Length -gt 6000000 }
            foreach ($b in $bins) {
                $candBytes = [System.IO.File]::ReadAllBytes($b.FullName)
                if (-not [Zx300TopBarPatcher]::HasValidWalkmanSlots($candBytes)) { continue }
                $tmpOut1 = Join-Path $env:TEMP ("zx300_selftest_1_" + [Guid]::NewGuid().ToString("N") + ".bin")
                $tmpOut2 = Join-Path $env:TEMP ("zx300_selftest_2_" + [Guid]::NewGuid().ToString("N") + ".bin")
                $tmpOut3 = Join-Path $env:TEMP ("zx300_selftest_3_" + [Guid]::NewGuid().ToString("N") + ".bin")
                try {
                    $r1 = [Zx300TopBarPatcher]::PatchBinary(
                        $b.FullName, $tmpOut1,
                        $QML_HEADER, $QML_VOL, $QML_STATUS, $QML_SCRUB, $QML_ABSCRUB, $QML_LYRIC, $QML_BPC,
                        1, $true, 1, $IsZh
                    )
                    [void][Zx300TopBarPatcher]::PatchBinary(
                        $tmpOut1, $tmpOut2,
                        $QML_HEADER, $QML_VOL, $QML_STATUS, $QML_SCRUB, $QML_ABSCRUB, $QML_LYRIC, $QML_BPC,
                        2, $false, 2, $IsZh
                    )
                    [void][Zx300TopBarPatcher]::PatchBinary(
                        $tmpOut2, $tmpOut3,
                        $QML_HEADER, $QML_VOL, $QML_STATUS, $QML_SCRUB, $QML_ABSCRUB, $QML_LYRIC, $QML_BPC,
                        1, $true, 0, $IsZh
                    )
                    Write-Host "  [Binary Sandbox OK] $($b.Name)" -ForegroundColor Green
                    Write-Host $r1 -ForegroundColor DarkGray
                } finally {
                    Remove-Item -Force $tmpOut1, $tmpOut2, $tmpOut3 -ErrorAction SilentlyContinue
                }
            }
        }
        Write-Host $M.SelfTestOk -ForegroundColor Green
        return
    }
    $adb = Find-Adb
    $serial = Resolve-WalkmanSerial $adb
    Write-Host ($M.LockedDevice + $serial) -ForegroundColor Green
    if ($Mode -eq "restore") {
        if (-not (Test-Path -LiteralPath $BackupDir)) { throw $M.RestoreNoBak }
        $restoredCount = 0
        foreach ($remote in $RemoteTargets) {
            $esc = $remote.TrimStart('/') -replace '/', '__'
            $bak = Join-Path $BackupDir $esc
            if (Test-Path -LiteralPath $bak) {
                $exists = Invoke-AdbShell $adb $serial "if [ -f '$remote' ]; then echo YES; fi"
                if ($exists -match "YES") {
                    Install-RemoteBinary $adb $serial $bak $remote
                    $restoredCount++
                }
            }
        }
        if ($restoredCount -eq 0) { throw $M.RestoreNoBak }
        [void](Invoke-AdbShell $adb $serial "sync; mount -o remount,ro /system 2>/dev/null || true")
        Write-Host $M.RestoreDone -ForegroundColor Green
        [void](Invoke-Adb $adb @("-s", $serial, "reboot"))
        return
    }
    $topBarMode  = Resolve-LayoutStyle $Style
    $centerTrack = Resolve-TrackCenter $TrackCenter
    $lyricMode   = Resolve-LyricStyle  $LyricStyle
    if ($topBarMode -eq 0 -and (-not $centerTrack) -and ($lyricMode -eq 0)) {
        Write-Host $M.NoChange -ForegroundColor Yellow
        return
    }
    New-Item -ItemType Directory -Force -Path $BackupDir | Out-Null
    $workTmp = Join-Path $env:TEMP ("zx300_patch_" + [Guid]::NewGuid().ToString("N"))
    New-Item -ItemType Directory -Force -Path $workTmp | Out-Null
    try {
        foreach ($remote in $RemoteTargets) {
            $exists = Invoke-AdbShell $adb $serial "if [ -f '$remote' ]; then echo YES; fi"
            if ($exists -notmatch "YES") { continue }
            $esc = $remote.TrimStart('/') -replace '/', '__'
            $bakFile = Join-Path $BackupDir $esc
            $srcFile = $null
            if (Test-Path -LiteralPath $bakFile) {
                $bakBytes = [System.IO.File]::ReadAllBytes($bakFile)
                if ([Zx300TopBarPatcher]::HasValidWalkmanSlots($bakBytes)) {
                    Write-Host ($M.UsingBackup + $esc) -ForegroundColor Cyan
                    $srcFile = $bakFile
                }
            }
            if (-not $srcFile) {
                $pulled = Join-Path $workTmp ($esc + ".pulled")
                [void](Invoke-Adb $adb @("-s", $serial, "pull", $remote, $pulled))
                $pulledBytes = [System.IO.File]::ReadAllBytes($pulled)
                if ([Zx300TopBarPatcher]::IsStockUnpatched($pulledBytes)) {
                    Copy-Item -Force $pulled $bakFile
                    Write-Host ($M.BackupSaved + $bakFile) -ForegroundColor Green
                    $srcFile = $bakFile
                } elseif ([Zx300TopBarPatcher]::IsCompatiblePatched($pulledBytes)) {
                    Write-Host ($M.UsingDirect + $remote) -ForegroundColor Yellow
                    $srcFile = $pulled
                } else {
                    throw "Unsupported binary version at $remote"
                }
            }
            $outFile = Join-Path $workTmp ($esc + ".patched")
            $rep = [Zx300TopBarPatcher]::PatchBinary(
                $srcFile, $outFile,
                $QML_HEADER, $QML_VOL, $QML_STATUS, $QML_SCRUB, $QML_ABSCRUB, $QML_LYRIC, $QML_BPC,
                $topBarMode, $centerTrack, $lyricMode, $IsZh
            )
            Write-Host $rep -ForegroundColor DarkGray
            Install-RemoteBinary $adb $serial $outFile $remote
        }
        [void](Invoke-AdbShell $adb $serial "(busybox rm -rf /data/local/tmp/topbar_mod /tmp/topbar_mod 2>/dev/null || true); sync; mount -o remount,ro /system 2>/dev/null || true")
        Write-Host $M.ApplyDone -ForegroundColor Green
        [void](Invoke-Adb $adb @("-s", $serial, "reboot"))
    } finally {
        Remove-Item -Recurse -Force $workTmp -ErrorAction SilentlyContinue
    }
} catch {
    Write-Host ""
    Write-Host "[ERROR] $($_.Exception.Message)" -ForegroundColor Red
} finally {
    if ($Pause) {
        Write-Host ""
        Write-Host $M.PressAnyKey -NoNewline; [void][Console]::ReadLine()
    }
}