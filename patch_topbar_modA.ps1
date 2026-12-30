param(
    [ValidateSet("selftest", "apply", "restore")]
    [string]$Mode = "selftest",
    [ValidateSet("ask", "clean", "volbar")]
    [string]$Style = "ask",
    [ValidateSet("auto", "en", "zh")]
    [string]$Lang = "auto",
    [string]$TestDir = "",
    [switch]$Pause
)
$ErrorActionPreference = "Stop"
$BaseDir = if ($PSScriptRoot) { $PSScriptRoot } else { $PWD.Path }

$IsZh = switch ($Lang) {
    "zh" { $true }
    "en" { $false }
    default {
        $ui = [System.Globalization.CultureInfo]::CurrentUICulture
        if ($ui -and $ui.Name) {
            ($ui.TwoLetterISOLanguageName -eq "zh") -or ($ui.Name -like "zh*")
        } else {
            ($env:LC_ALL -like "zh*") -or ($env:LANG -like "zh*")
        }
    }
}

$I18N = @{
    en = @{
        StyleMenuTitle    = "=== Select Top Bar Layout Style ==="
        StyleOpt1         = "  [1] Clean (Hide Volume Bar)   - 28px single row: status + format + volume + battery [Default]"
        StyleOpt2         = "  [2] Keep Top Volume Bar       - 38px: top volume slider + single-row icons/format/battery (no wrap)"
        StylePrompt       = "Enter 1 or 2 (press Enter for 1): "
        StyleInvalid      = "Invalid input '{0}'. Please enter 1 or 2."
        StyleNameClean    = "Style 1: Clean Single-Row (Hide Volume Bar, 28px)"
        StyleNameVolBar   = "Style 2: Top Volume Bar + Single-Row Icons (38px)"
        StyleSelected     = "Selected -> {0}`n"
        AdbNotFound       = "adb.exe not found! Copy adb.exe, AdbWinApi.dll, and AdbWinUsbApi.dll from Android platform-tools into ({0}) or add adb to PATH, then retry."
        AdbCmdFailed      = "ADB command failed: {0}`n{1}"
        SelfTestSlotHdr   = "=== Local Self-Test: Verifying QML compression & slot limits for both styles ==="
        SelfTestHeader    = "=== Local Binary Self-Test: Patching & verifying {0} player binary variant(s) across both styles ==="
        SelfTestStyleTag  = "[{0}]"
        SelfTestItem      = "-> Testing binary: {0}"
        CheckingAdb       = "Checking Walkman ADB connection..."
        NoDevice          = "No online ADB Walkman detected! Walkman One enables ADB by default: connect via USB, tap 'Turn Off USB Mass Storage' on the player screen, ensure the ADB driver (Android ADB Interface / WinUSB) is installed in Windows Device Manager, and retry."
        WrongDevice       = "Connected ADB device(s) ({0}) are not a Sony NW-ZX300 / ZX300A. Aborted safely!"
        DeviceFound       = "Auto-detected Sony NW-ZX300 series (serial: {0})"
        NeedRoot          = "Root ADB is required (current uid: {0})."
        WrongFw           = "Detected internal firmware version '{0}' (expected Walkman One 3.02). Flash Walkman One before applying this patch!"
        NoAppFound        = "No HgrmMediaPlayerApp binary found on the device!"
        InspectingFile    = "Inspecting device file: {0}"
        PullFailed        = "Failed to pull file from device: {0}"
        SkipNonElf        = "  -> Skipping non-ELF file ({0} B)"
        ModifiedNoBackup  = "{0} has already been modified and no local backup exists in backup\. Aborted to avoid overwriting!"
        BackupSaved       = "  -> Saved initial stock backup: backup\{0}"
        BackupReused      = "  -> Building patch from existing stock backup: backup\{0}"
        PatchingFile      = "Patching {0} ({1})..."
        NoElfSelected     = "No patchable ELF player binaries were found!"
        WritingSystem     = "`nRemounting /system, installing patched binaries atomically, and verifying on-device SHA-256..."
        PushFailed        = "Failed to push file to device: {0}"
        HashMismatch      = "On-device SHA-256 mismatch ({0}): expected {1}, got {2}"
        VerifyOk          = "  [VERIFIED] {0}"
        ApplyDone         = "`nTop bar patch ({0}) applied! Rebooting player now..."
        NoBackupRestore   = "No stock backups found in backup\ folder; cannot restore automatically!"
        RestoringSystem   = "`nRemounting /system, restoring stock binaries atomically, and verifying on-device SHA-256..."
        RestoreMismatch   = "On-device SHA-256 mismatch after restore ({0}): expected {1}, got {2}"
        RestoredItem      = "  [RESTORED] {0}"
        RestoreDone       = "`nStock Walkman One top bar restored! Rebooting player now..."
        ErrorFmt          = "`n[ERROR] {0}"
        PauseMsg          = "`nPress Enter to close..."
    }
    zh = @{
        StyleMenuTitle    = "=== 请选择要刷入的顶栏布局方案 ==="
        StyleOpt1         = "  [1] 简洁无音量条方案 (高 28px：隐藏顶部细音量条，图标/采样率/音量/电池单行显示) [默认]"
        StyleOpt2         = "  [2] 保留顶部音量条方案 (高 38px：保留最顶端细音量条，下方所有图标/采样率/音量/电池单行不换行)"
        StylePrompt       = "请输入 1 或 2（直接按回车默认选 1）: "
        StyleInvalid      = "输入 '{0}' 无效，请输入 1 或 2。"
        StyleNameClean    = "方案 1：简洁隐藏音量条单行顶栏 (28px)"
        StyleNameVolBar   = "方案 2：保留顶部音量条 + 单行图标不换行 (38px)"
        StyleSelected     = "当前已选 -> {0}`n"
        AdbNotFound       = "未找到 adb.exe！请将 platform-tools 中的 adb.exe、AdbWinApi.dll、AdbWinUsbApi.dll 放入本文件夹 ({0}) 或配置环境变量后重试。"
        AdbCmdFailed      = "ADB 命令执行失败: {0}`n{1}"
        SelfTestSlotHdr   = "=== 本地槽位自检：校验两种顶栏方案的 QML 重压缩与字节上限 ==="
        SelfTestHeader    = "=== 本地主程序自检：对 {0} 个主程序变体依次执行双方案写入与解压校验 ==="
        SelfTestStyleTag  = "【{0}】"
        SelfTestItem      = "-> 测试变体: {0}"
        CheckingAdb       = "正在检查 Walkman ADB 连接状态..."
        NoDevice          = "未检测到在线的 ADB 设备！Walkman One 固件默认已开启 ADB：请插好数据线，在播放器屏幕点击「关闭 USB 大容量存储」（首次连接需在 Windows 设备管理器为其绑定 Android ADB Interface 或 WinUSB 驱动）后重试。"
        WrongDevice       = "当前连接的 ADB 设备 ({0}) 不是索尼 NW-ZX300 / ZX300A，已安全中止！"
        DeviceFound       = "已自动识别索尼 NW-ZX300 系列播放器 (序列号: {0})"
        NeedRoot          = "需要 root 权限的 ADB 连接（当前 uid: {0}）。"
        WrongFw           = "检测到固件内部版本为 '{0}'（并非 Walkman One 3.02），请先刷入 Walkman One 再运行本补丁！"
        NoAppFound        = "机内未找到任何 HgrmMediaPlayerApp 主程序文件！"
        InspectingFile    = "正在检查机内文件: {0}"
        PullFailed        = "拉取机内文件失败: {0}"
        SkipNonElf        = "  -> 跳过非 ELF 主程序文件 ({0} B)"
        ModifiedNoBackup  = "{0} 已被修改过且本地 backup\ 目录无原始备份，已中止覆盖！"
        BackupSaved       = "  -> 已保存首次原始备份: backup\{0}"
        BackupReused      = "  -> 基于已有原始备份生成补丁: backup\{0}"
        PatchingFile      = "正在为 {0} 生成补丁（{1}）..."
        NoElfSelected     = "未筛选出可打补丁的 ELF 主程序！"
        WritingSystem     = "`n正在挂载 /system 原子替换主程序并校验机内 SHA-256..."
        PushFailed        = "推送文件到机内失败: {0}"
        HashMismatch      = "机内 SHA-256 校验不一致 ({0}): 期望 {1}，实际 {2}"
        VerifyOk          = "  [校验通过] {0}"
        ApplyDone         = "`n顶栏补丁（{0}）刷入成功，正在自动重启播放器..."
        NoBackupRestore   = "backup 文件夹内未找到任何原始备份，无法自动还原！"
        RestoringSystem   = "`n正在挂载 /system 原子还原原版主程序并校验机内 SHA-256..."
        RestoreMismatch   = "还原后机内 SHA-256 校验不一致 ({0}): 期望 {1}, 实际 {2}"
        RestoredItem      = "  [已还原原版] {0}"
        RestoreDone       = "`n已恢复 Walkman One 原版顶栏，正在重启播放器..."
        ErrorFmt          = "`n[错误] {0}"
        PauseMsg          = "`n按回车键关闭窗口..."
    }
}
$M = if ($IsZh) { $I18N.zh } else { $I18N.en }

function Resolve-LayoutStyle([string]$ReqStyle) {
    if ($ReqStyle -eq "clean")  { return $false }
    if ($ReqStyle -eq "volbar") { return $true  }
    Write-Host $M.StyleMenuTitle -ForegroundColor Cyan
    Write-Host $M.StyleOpt1
    Write-Host $M.StyleOpt2
    while ($true) {
        Write-Host $M.StylePrompt -NoNewline -ForegroundColor Yellow
        $ans = (Read-Host).Trim().ToLowerInvariant()
        if ($ans -eq "" -or $ans -eq "1" -or $ans -eq "clean")  { return $false }
        if ($ans -eq "2" -or $ans -eq "volbar")                 { return $true  }
        Write-Host ($M.StyleInvalid -f $ans) -ForegroundColor Red
    }
}

function Find-Adb {
    $localAdb = Join-Path $BaseDir "adb.exe"
    if (Test-Path $localAdb) { return $localAdb }
    $cmd = Get-Command "adb.exe" -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    throw ($M.AdbNotFound -f $BaseDir)
}

function Invoke-Adb([string]$Adb, [string[]]$AdbArgs) {
    $prevEap = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    try {
        $rawOut = & $Adb @AdbArgs 2>&1
        $code = $LASTEXITCODE
    } finally {
        $ErrorActionPreference = $prevEap
    }
    $lines = foreach ($item in @($rawOut)) {
        if ($null -eq $item) { continue }
        if ($item -is [System.Management.Automation.ErrorRecord]) { $item.Exception.Message }
        else { [string]$item }
    }
    return [pscustomobject]@{
        ExitCode = $code
        Text     = (($lines -join "`n").Replace("`r", "").Trim())
    }
}

function Invoke-AdbShell([string]$Adb, [string]$Serial, [string]$Cmd) {
    $res = Invoke-Adb $Adb @("-s", $Serial, "shell", $Cmd)
    if ($res.ExitCode -ne 0) { throw ($M.AdbCmdFailed -f $Cmd, $res.Text) }
    return $res.Text
}

function Install-RemoteBinary([string]$Adb, [string]$Serial, [string]$LocalFile, [string]$RemoteTarget) {
    $tmpRemote   = "/tmp/topbar_mod/payload.bin"
    $stageRemote = "$RemoteTarget.modtmp"
    $pushRes = Invoke-Adb $Adb @("-s", $Serial, "push", $LocalFile, $tmpRemote)
    if ($pushRes.ExitCode -ne 0) {
        throw ($M.PushFailed -f "$RemoteTarget ($($pushRes.Text))")
    }
    $installSh = "(/system/xbin/busybox cp -f '$tmpRemote' '$stageRemote' && " +
                 "/system/xbin/busybox chown 0:2000 '$stageRemote' && " +
                 "/system/xbin/busybox chmod 755 '$stageRemote' && " +
                 "/system/xbin/busybox sync && " +
                 "/system/xbin/busybox mv -f '$stageRemote' '$RemoteTarget' && " +
                 "/system/xbin/busybox rm -f '$tmpRemote') || " +
                 "(/system/xbin/busybox rm -f '$stageRemote' '$tmpRemote' 2>/dev/null; exit 1)"
    [void](Invoke-AdbShell $Adb $Serial $installSh)
    $actLine = Invoke-AdbShell $Adb $Serial "/system/xbin/busybox sha256sum '$RemoteTarget'"
    $mHash = [regex]::Match($actLine, "\b([0-9a-fA-F]{64})\b")
    if ($mHash.Success) { return $mHash.Groups[1].Value.ToLowerInvariant() }
    return (($actLine -split "\s+")[0].ToLowerInvariant())
}

$exitCode = 0
try {
    if (-not ("Zx300TopBarPatcher" -as [type])) {
        $csPath = Join-Path $BaseDir "Zx300TopBarPatcher.cs"
        $csSrc  = [System.IO.File]::ReadAllText($csPath, [System.Text.Encoding]::UTF8)
        Add-Type -TypeDefinition $csSrc
    }

    $qmlSub     = Join-Path $BaseDir "qml"
    $QML_HEADER = [System.IO.File]::ReadAllText((Join-Path $qmlSub "HeaderArea.qml"), [System.Text.Encoding]::UTF8)
    $QML_VOL    = [System.IO.File]::ReadAllText((Join-Path $qmlSub "VolumeArea.qml"), [System.Text.Encoding]::UTF8)
    $QML_STATUS = [System.IO.File]::ReadAllText((Join-Path $qmlSub "StatusBar.qml"),  [System.Text.Encoding]::UTF8)

    if ($Mode -eq "selftest") {
        $searchDir = if ($TestDir -and (Test-Path $TestDir)) { $TestDir } else { (Split-Path $BaseDir -Parent) }
        $bins = @(Get-ChildItem -Path $searchDir -Filter "HgrmMediaPlayerApp_*.bin" -File -ErrorAction SilentlyContinue)
        if ($bins.Count -eq 0) {
            $bakDirProbe = Join-Path $BaseDir "backup"
            if (Test-Path $bakDirProbe) {
                $bins = @(Get-ChildItem -Path $bakDirProbe -File -ErrorAction SilentlyContinue)
            }
        }

        $stylesToTest = @(
            @{ ShowBar = $false; Label = $M.StyleNameClean  },
            @{ ShowBar = $true;  Label = $M.StyleNameVolBar }
        )

        if ($bins.Count -eq 0) {
            Write-Host $M.SelfTestSlotHdr -ForegroundColor Cyan
            foreach ($st in $stylesToTest) {
                Write-Host ($M.SelfTestStyleTag -f $st.Label) -ForegroundColor Magenta
                $rep = [Zx300TopBarPatcher]::VerifySlotsOnly($QML_HEADER, $QML_VOL, $QML_STATUS, $st.ShowBar, $IsZh)
                Write-Host $rep -ForegroundColor Green
            }
        } else {
            Write-Host ($M.SelfTestHeader -f $bins.Count) -ForegroundColor Cyan
            $testOut = Join-Path $BaseDir "selftest_patched.tmp"
            foreach ($st in $stylesToTest) {
                Write-Host ($M.SelfTestStyleTag -f $st.Label) -ForegroundColor Magenta
                foreach ($b in $bins) {
                    Write-Host ($M.SelfTestItem -f $b.Name) -ForegroundColor Yellow
                    $res = [Zx300TopBarPatcher]::PatchBinary($b.FullName, $testOut, $QML_HEADER, $QML_VOL, $QML_STATUS, $st.ShowBar, $IsZh)
                    Remove-Item $testOut -Force -ErrorAction SilentlyContinue
                    Write-Host $res -ForegroundColor Green
                }
            }
        }
    }
    else {
        $showVolBar = $false
        $styleLabel = $M.StyleNameClean
        if ($Mode -eq "apply") {
            $showVolBar = Resolve-LayoutStyle $Style
            $styleLabel = if ($showVolBar) { $M.StyleNameVolBar } else { $M.StyleNameClean }
            Write-Host ($M.StyleSelected -f $styleLabel) -ForegroundColor Green
        }

        $adb = Find-Adb
        Write-Host $M.CheckingAdb -ForegroundColor Cyan
        $devRes = Invoke-Adb $adb @("devices")
        $serials = @()
        foreach ($line in ($devRes.Text -split "`r?`n")) {
            if ($line -match "^(\S+)\s+device\s*$") { $serials += $Matches[1] }
        }
        if ($serials.Count -eq 0) { throw $M.NoDevice }

        $targetSerial = $null
        foreach ($s in $serials) {
            $probeRes = Invoke-Adb $adb @("-s", $s, "shell", "cat /proc/cmdline")
            if ($probeRes.ExitCode -eq 0 -and ($probeRes.Text -match "0x21000008" -or $probeRes.Text -match "0x21000007")) {
                $targetSerial = $s
                break
            }
        }
        if (-not $targetSerial) { throw ($M.WrongDevice -f ($serials -join ", ")) }
        Write-Host ($M.DeviceFound -f $targetSerial) -ForegroundColor Green

        $uid = Invoke-AdbShell $adb $targetSerial "id -u"
        if ($uid -ne "0" -and -not $uid.StartsWith("uid=0(")) { throw ($M.NeedRoot -f $uid) }

        $ver = Invoke-AdbShell $adb $targetSerial "getprop ro.sony.version"
        if (-not $ver.StartsWith("3.02")) { throw ($M.WrongFw -f $ver) }

        $findOut = Invoke-AdbShell $adb $targetSerial "/system/xbin/busybox find /system/vendor/sony/bin /system/etc/.mod -maxdepth 3 -type f -name 'HgrmMediaPlayerApp*' 2>/dev/null || true"
        $candidates = @($findOut -split "`n" | ForEach-Object { $_.Trim() } | Where-Object { $_ -ne "" -and $_ -notmatch "\.(qm|appcfg|bak|orig|modtmp)$" } | Sort-Object -Unique)
        if ($candidates.Count -eq 0) { throw $M.NoAppFound }

        $backupDir = Join-Path $BaseDir "backup"
        $workDir   = Join-Path $BaseDir "work_tmp"
        New-Item -ItemType Directory -Force -Path $backupDir | Out-Null
        if (Test-Path $workDir) { Remove-Item $workDir -Recurse -Force }
        New-Item -ItemType Directory -Force -Path $workDir | Out-Null

        if ($Mode -eq "apply") {
            try {
                $stagedMap = @{}
                foreach ($rp in $candidates) {
                    $safeName = $rp.TrimStart("/").Replace("/", "__")
                    $bakFile  = Join-Path $backupDir $safeName
                    $pullFile = Join-Path $workDir ($safeName + ".pulled")
                    $outFile  = Join-Path $workDir ($safeName + ".patched")

                    Write-Host ($M.InspectingFile -f $rp) -ForegroundColor Cyan
                    $pullRes = Invoke-Adb $adb @("-s", $targetSerial, "pull", $rp, $pullFile)
                    if ($pullRes.ExitCode -ne 0 -or -not (Test-Path $pullFile)) {
                        throw ($M.PullFailed -f "$rp ($($pullRes.Text))")
                    }

                    $pulledBytes = [System.IO.File]::ReadAllBytes($pullFile)
                    if (-not [Zx300TopBarPatcher]::IsElfBinary($pulledBytes)) {
                        Write-Host ($M.SkipNonElf -f $pulledBytes.Length) -ForegroundColor DarkGray
                        continue
                    }

                    if (-not (Test-Path $bakFile)) {
                        if (-not [Zx300TopBarPatcher]::IsStockUnpatched($pulledBytes)) {
                            throw ($M.ModifiedNoBackup -f $rp)
                        }
                        Copy-Item $pullFile $bakFile -Force
                        Write-Host ($M.BackupSaved -f $safeName) -ForegroundColor Yellow
                    } else {
                        Write-Host ($M.BackupReused -f $safeName) -ForegroundColor DarkGray
                    }

                    Write-Host ($M.PatchingFile -f $safeName, $styleLabel) -ForegroundColor Cyan
                    $rep = [Zx300TopBarPatcher]::PatchBinary($bakFile, $outFile, $QML_HEADER, $QML_VOL, $QML_STATUS, $showVolBar, $IsZh)
                    Write-Host $rep -ForegroundColor Green
                    $stagedMap[$rp] = $outFile
                }

                if ($stagedMap.Count -eq 0) { throw $M.NoElfSelected }

                Write-Host $M.WritingSystem -ForegroundColor Cyan
                [void](Invoke-AdbShell $adb $targetSerial "mkdir -p /tmp/topbar_mod && (/system/xbin/busybox mount -o remount,rw /system 2>/dev/null || mount -o remount,rw /system)")
                try {
                    foreach ($rp in ($stagedMap.Keys | Sort-Object)) {
                        $localPatched = $stagedMap[$rp]
                        $expHash = [Zx300TopBarPatcher]::Sha256Hex([System.IO.File]::ReadAllBytes($localPatched))
                        $actHash = Install-RemoteBinary $adb $targetSerial $localPatched $rp
                        if ($actHash -ne $expHash) { throw ($M.HashMismatch -f $rp, $expHash, $actHash) }
                        Write-Host ($M.VerifyOk -f $rp) -ForegroundColor Green
                    }
                } finally {
                    [void](Invoke-Adb $adb @("-s", $targetSerial, "shell", "rm -rf /tmp/topbar_mod; sync; /system/xbin/busybox mount -o remount,ro /system 2>/dev/null || mount -o remount,ro /system || true"))
                }
            } finally {
                Remove-Item $workDir -Recurse -Force -ErrorAction SilentlyContinue
            }
            Write-Host ($M.ApplyDone -f $styleLabel) -ForegroundColor Green
            [void](Invoke-Adb $adb @("-s", $targetSerial, "reboot"))
        }
        elseif ($Mode -eq "restore") {
            try {
                $bakItems = @(Get-ChildItem -Path $backupDir -File -ErrorAction SilentlyContinue | Sort-Object Name)
                if ($bakItems.Count -eq 0) { throw $M.NoBackupRestore }

                Write-Host $M.RestoringSystem -ForegroundColor Cyan
                [void](Invoke-AdbShell $adb $targetSerial "mkdir -p /tmp/topbar_mod && (/system/xbin/busybox mount -o remount,rw /system 2>/dev/null || mount -o remount,rw /system)")
                try {
                    foreach ($bi in $bakItems) {
                        $rp = "/" + $bi.Name.Replace("__", "/")
                        $expHash = [Zx300TopBarPatcher]::Sha256Hex([System.IO.File]::ReadAllBytes($bi.FullName))
                        $actHash = Install-RemoteBinary $adb $targetSerial $bi.FullName $rp
                        if ($actHash -ne $expHash) { throw ($M.RestoreMismatch -f $rp, $expHash, $actHash) }
                        Write-Host ($M.RestoredItem -f $rp) -ForegroundColor Green
                    }
                } finally {
                    [void](Invoke-Adb $adb @("-s", $targetSerial, "shell", "rm -rf /tmp/topbar_mod; sync; /system/xbin/busybox mount -o remount,ro /system 2>/dev/null || mount -o remount,ro /system || true"))
                }
            } finally {
                Remove-Item $workDir -Recurse -Force -ErrorAction SilentlyContinue
            }
            Write-Host $M.RestoreDone -ForegroundColor Green
            [void](Invoke-Adb $adb @("-s", $targetSerial, "reboot"))
        }
    }
} catch {
    Write-Host ($M.ErrorFmt -f $_.Exception.Message) -ForegroundColor Red
    $exitCode = 1
} finally {
    if ($Pause) {
        Write-Host $M.PauseMsg -NoNewline -ForegroundColor Gray
        [void](Read-Host)
    }
}
exit $exitCode
