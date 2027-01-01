param(
    [ValidateSet("selftest", "apply", "restore")]
    [string]$Mode = "selftest",
    [ValidateSet("ask", "clean", "volbar", "stock")]
    [string]$Style = "ask",
    [ValidateSet("ask", "on", "off")]
    [string]$TrackCenter = "ask",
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
        StyleMenuTitle    = "=== Step 1: Select Top Bar Layout Style ==="
        StyleOpt1         = "  [1] Clean (Hide Volume Bar)   - 28px single row: status + format + volume + battery [Default]"
        StyleOpt2         = "  [2] Keep Top Volume Bar       - 38px: top volume slider + single-row icons/format/battery (no wrap)"
        StyleOpt3         = "  [3] Do Not Change Top Bar     - Keep stock top bar (if backup exists) or keep current on-device top bar"
        StylePrompt       = "Enter 1, 2, or 3 (press Enter for 1): "
        StyleInvalid      = "Invalid input '{0}'. Please enter 1, 2, or 3."
        StyleNameClean    = "Style 1: Clean Single-Row (28px)"
        StyleNameVolBar   = "Style 2: Keep Top Volume Bar (38px)"
        StyleNameKeep     = "Unchanged / Stock Top Bar"
        TrackMenuTitle    = "`n=== Step 2 [Optional]: Center Playback Track Counter (e.g. 1 / 1984)? ==="
        TrackOpt1         = "  [1] Enable Fix  - Dynamically center 'current / total' when digit counts differ [Default]"
        TrackOpt2         = "  [2] Turn Off    - Use stock fixed-slash alignment"
        TrackPrompt       = "Enter 1 or 2 / Y or N (press Enter for 1): "
        TrackInvalid      = "Invalid input '{0}'. Please enter 1 or 2 (Y/N)."
        TrackNameOn       = "Track Counter Centering: ON"
        TrackNameOff      = "Track Counter Centering: OFF"
        SelectionSummary  = "`nSelected -> {0} | {1}`n"
        AdbNotFound       = "adb.exe not found! Copy adb.exe, AdbWinApi.dll, and AdbWinUsbApi.dll from Android platform-tools into ({0}) or add adb to PATH, then retry."
        AdbCmdFailed      = "ADB command failed: {0}`n{1}"
        SelfTestSlotHdr   = "=== Local Self-Test: Verifying QML compression & slot limits (Top Bar + Track Counter) ==="
        SelfTestHeader    = "=== Local Binary Self-Test: Patching & verifying {0} player binary variant(s) ==="
        SelfTestStyleTag  = "[{0}]"
        SelfTestItem      = "-> Testing binary: {0}"
        SelfTestUpgradeOk = "  [OK] Backup-less in-place upgrade verified (v1.0 -> v1.1 SHA-256 matches direct stock patch, toggle-off OK)"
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
        InvalidBackupFile = "Local backup file backup\{0} does not match Walkman One 3.02 QML slot structure. Aborted safely!"
        ModifiedUnknown   = "{0} has unknown/incompatible modifications and no local backup exists in backup\. Aborted safely!"
        BackupSaved       = "  -> Saved initial stock backup: backup\{0}"
        BackupReused      = "  -> Building patch from existing stock backup: backup\{0}"
        InPlaceUpgrade    = "  -> Recognized existing Liner_S_ZX300_Bar patch on device (no local backup\); upgrading in place! (Keep your original backup\ folder if you ever want to run 2_Restore)"
        PatchingFile      = "Patching {0} ({1}, {2})..."
        NoElfSelected     = "No patchable ELF player binaries were found!"
        WritingSystem     = "`nRemounting /system, installing patched binaries atomically, and verifying on-device SHA-256..."
        PushFailed        = "Failed to push file to device: {0}"
        HashMismatch      = "On-device SHA-256 mismatch ({0}): expected {1}, got {2}"
        VerifyOk          = "  [VERIFIED] {0}"
        ApplyDone         = "`nPatch ({0} | {1}) applied! Rebooting player now..."
        NoBackupRestore   = "No stock backups found in backup\ folder; cannot restore stock Walkman One top bar! (If you upgraded in a new folder, copy the backup\ folder from your initial installation directory and retry. To switch styles or toggle track centering without a backup, run 1_Apply_TopBar_ModA.bat.)"
        RestoringSystem   = "`nRemounting /system, restoring stock binaries atomically, and verifying on-device SHA-256..."
        RestoreMismatch   = "On-device SHA-256 mismatch after restore ({0}): expected {1}, got {2}"
        RestoredItem      = "  [RESTORED] {0}"
        RestoreDone       = "`nStock Walkman One UI restored! Rebooting player now..."
        ErrorFmt          = "`n[ERROR] {0}"
        PauseMsg          = "`nPress Enter to close..."
    }
    zh = @{
        StyleMenuTitle    = "=== 第 1 步：请选择要刷入的顶栏布局方案 ==="
        StyleOpt1         = "  [1] 简洁无音量条方案 (高 28px：隐藏顶部细音量条，图标/采样率/音量/电池单行显示) [默认]"
        StyleOpt2         = "  [2] 保留顶部音量条方案 (高 38px：保留最顶端细音量条，下方所有图标/采样率/音量/电池单行不换行)"
        StyleOpt3         = "  [3] 不修改顶栏 (有原始备份时保持原版顶栏；无备份升级时保持当前机内顶栏不变)"
        StylePrompt       = "请输入 1、2 或 3（直接按回车默认选 1）: "
        StyleInvalid      = "输入 '{0}' 无效，请输入 1、2 或 3。"
        StyleNameClean    = "方案 1：简洁隐藏音量条单行顶栏 (28px)"
        StyleNameVolBar   = "方案 2：保留顶部音量条单行顶栏 (38px)"
        StyleNameKeep     = "不修改顶栏"
        TrackMenuTitle    = "`n=== 第 2 步 [可选]：是否同时修复播放页曲目序号 (如 1 / 1984) 居中对齐？ ==="
        TrackOpt1         = "  [1] 开启居中修复 - 左右位数不等时按整体实际像素宽度动态居中 [默认]"
        TrackOpt2         = "  [2] 关闭居中修复 - 使用原版固定斜杠居中"
        TrackPrompt       = "请输入 1 或 2（也支持 Y/N，直接按回车默认选 1）: "
        TrackInvalid      = "输入 '{0}' 无效，请输入 1 或 2（Y/N）。"
        TrackNameOn       = "曲目序号居中: 开启"
        TrackNameOff      = "曲目序号居中: 关闭"
        SelectionSummary  = "`n当前已选 -> {0} | {1}`n"
        AdbNotFound       = "未找到 adb.exe！请将 platform-tools 中的 adb.exe、AdbWinApi.dll、AdbWinUsbApi.dll 放入本文件夹 ({0}) 或配置环境变量后重试。"
        AdbCmdFailed      = "ADB 命令执行失败: {0}`n{1}"
        SelfTestSlotHdr   = "=== 本地槽位自检：校验顶栏双方案与曲目序号居中的 QML 重压缩与字节上限 ==="
        SelfTestHeader    = "=== 本地主程序自检：对 {0} 个主程序变体执行槽位写入与免备份覆盖升级校验 ==="
        SelfTestStyleTag  = "【{0}】"
        SelfTestItem      = "-> 测试变体: {0}"
        SelfTestUpgradeOk = "  [OK] 免备份跨版本覆盖升级校验通过 (v1.0 -> v1.1 SHA-256 与原版直刷完全一致，且支持免备份关闭曲目居中)"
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
        InvalidBackupFile = "本地备份文件 backup\{0} 槽位结构校验异常，已安全中止！"
        ModifiedUnknown   = "{0} 含有未知的非兼容修改且本地 backup\ 无原始备份，已安全中止覆盖！"
        BackupSaved       = "  -> 已保存首次原始备份: backup\{0}"
        BackupReused      = "  -> 基于已有原始备份生成补丁: backup\{0}"
        InPlaceUpgrade    = "  -> 已识别机内现有的 Liner_S_ZX300_Bar 补丁（当前新目录无 backup\），将直接在线覆盖升级！（注：此处不会生成伪原版备份；若日后需用 2_Restore 还原官方原版顶栏，请保留首次刷入时的旧 backup 文件夹）"
        PatchingFile      = "正在为 {0} 生成补丁（{1}，{2}）..."
        NoElfSelected     = "未筛选出可打补丁的 ELF 主程序！"
        WritingSystem     = "`n正在挂载 /system 原子替换主程序并校验机内 SHA-256..."
        PushFailed        = "推送文件到机内失败: {0}"
        HashMismatch      = "机内 SHA-256 校验不一致 ({0}): 期望 {1}，实际 {2}"
        VerifyOk          = "  [校验通过] {0}"
        ApplyDone         = "`n补丁（{0} | {1}）刷入成功，正在自动重启播放器..."
        NoBackupRestore   = "当前目录未找到 backup\ 原始备份文件夹，无法完全还原官方原版顶栏！（如果你是从旧版升级到了新文件夹，请将首次刷入时旧目录里的 backup 文件夹复制过来后再运行还原；若只想切换顶栏样式或开关曲目序号居中，直接运行 1_Apply_TopBar_ModA.bat 即可免备份覆盖切换。）"
        RestoringSystem   = "`n正在挂载 /system 原子还原原版主程序并校验机内 SHA-256..."
        RestoreMismatch   = "还原后机内 SHA-256 校验不一致 ({0}): 期望 {1}, 实际 {2}"
        RestoredItem      = "  [已还原原版] {0}"
        RestoreDone       = "`n已恢复 Walkman One 原版界面，正在重启播放器..."
        ErrorFmt          = "`n[错误] {0}"
        PauseMsg          = "`n按回车键关闭窗口..."
    }
}
$M = if ($IsZh) { $I18N.zh } else { $I18N.en }
function Resolve-TopBarMode([string]$ReqStyle) {
    switch ($ReqStyle) {
        "clean"  { return 1 }
        "volbar" { return 2 }
        "stock"  { return 0 }
    }
    Write-Host $M.StyleMenuTitle -ForegroundColor Cyan
    Write-Host $M.StyleOpt1
    Write-Host $M.StyleOpt2
    Write-Host $M.StyleOpt3
    while ($true) {
        Write-Host $M.StylePrompt -NoNewline -ForegroundColor Yellow
        $ans = (Read-Host).Trim().ToLowerInvariant()
        if ($ans -eq "" -or $ans -eq "1" -or $ans -eq "clean")  { return 1 }
        if ($ans -eq "2" -or $ans -eq "volbar")                 { return 2 }
        if ($ans -eq "3" -or $ans -eq "stock")                  { return 0 }
        Write-Host ($M.StyleInvalid -f $ans) -ForegroundColor Red
    }
}
function Resolve-TrackCenter([string]$ReqTrack) {
    if ($ReqTrack -eq "on")  { return $true  }
    if ($ReqTrack -eq "off") { return $false }
    Write-Host $M.TrackMenuTitle -ForegroundColor Cyan
    Write-Host $M.TrackOpt1
    Write-Host $M.TrackOpt2
    while ($true) {
        Write-Host $M.TrackPrompt -NoNewline -ForegroundColor Yellow
        $ans = (Read-Host).Trim().ToLowerInvariant()
        if ($ans -eq "" -or $ans -eq "1" -or $ans -eq "y" -or $ans -eq "yes" -or $ans -eq "on")  { return $true  }
        if ($ans -eq "2" -or $ans -eq "n" -or $ans -eq "no" -or $ans -eq "off")                  { return $false }
        Write-Host ($M.TrackInvalid -f $ans) -ForegroundColor Red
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
    $qmlSub      = Join-Path $BaseDir "qml"
    $QML_HEADER  = [System.IO.File]::ReadAllText((Join-Path $qmlSub "HeaderArea.qml"), [System.Text.Encoding]::UTF8)
    $QML_VOL     = [System.IO.File]::ReadAllText((Join-Path $qmlSub "VolumeArea.qml"), [System.Text.Encoding]::UTF8)
    $QML_STATUS  = [System.IO.File]::ReadAllText((Join-Path $qmlSub "StatusBar.qml"),  [System.Text.Encoding]::UTF8)
    $QML_SCRUB   = [System.IO.File]::ReadAllText((Join-Path $qmlSub "ScrubBar.qml"),   [System.Text.Encoding]::UTF8)
    $QML_ABSCRUB = [System.IO.File]::ReadAllText((Join-Path $qmlSub "AbScrubBar.qml"), [System.Text.Encoding]::UTF8)
    if ($Mode -eq "selftest") {
        $searchDir = if ($TestDir -and (Test-Path $TestDir)) { $TestDir } else { (Split-Path $BaseDir -Parent) }
        $bins = @(Get-ChildItem -Path $searchDir -Filter "HgrmMediaPlayerApp_*.bin" -File -ErrorAction SilentlyContinue)
        if ($bins.Count -eq 0) {
            $bakDirProbe = Join-Path $BaseDir "backup"
            if (Test-Path $bakDirProbe) {
                $bins = @(Get-ChildItem -Path $bakDirProbe -File -ErrorAction SilentlyContinue)
            }
        }
        $casesToTest = @(
            @{ TopMode = 1; Center = $true;  Label = "$($M.StyleNameClean) + $($M.TrackNameOn)"  },
            @{ TopMode = 2; Center = $true;  Label = "$($M.StyleNameVolBar) + $($M.TrackNameOn)" },
            @{ TopMode = 1; Center = $false; Label = "$($M.StyleNameClean) + $($M.TrackNameOff)" }
        )
        if ($bins.Count -eq 0) {
            Write-Host $M.SelfTestSlotHdr -ForegroundColor Cyan
            foreach ($tc in $casesToTest) {
                Write-Host ($M.SelfTestStyleTag -f $tc.Label) -ForegroundColor Magenta
                $rep = [Zx300TopBarPatcher]::VerifySlotsOnly($QML_HEADER, $QML_VOL, $QML_STATUS, $QML_SCRUB, $QML_ABSCRUB, $tc.TopMode, $tc.Center, $IsZh)
                Write-Host $rep -ForegroundColor Green
            }
        } else {
            Write-Host ($M.SelfTestHeader -f $bins.Count) -ForegroundColor Cyan
            $t1 = Join-Path $BaseDir "selftest_s1.tmp"
            $t2 = Join-Path $BaseDir "selftest_s2.tmp"
            $t3 = Join-Path $BaseDir "selftest_s3.tmp"
            try {
                foreach ($tc in $casesToTest) {
                    Write-Host ($M.SelfTestStyleTag -f $tc.Label) -ForegroundColor Magenta
                    foreach ($b in $bins) {
                        Write-Host ($M.SelfTestItem -f $b.Name) -ForegroundColor Yellow
                        $res = [Zx300TopBarPatcher]::PatchBinary($b.FullName, $t1, $QML_HEADER, $QML_VOL, $QML_STATUS, $QML_SCRUB, $QML_ABSCRUB, $tc.TopMode, $tc.Center, $IsZh)
                        Remove-Item $t1 -Force -ErrorAction SilentlyContinue
                        Write-Host $res -ForegroundColor Green
                    }
                }
                foreach ($b in $bins) {
                    [void][Zx300TopBarPatcher]::PatchBinary($b.FullName, $t1, $QML_HEADER, $QML_VOL, $QML_STATUS, $QML_SCRUB, $QML_ABSCRUB, 1, $false, $IsZh)
                    $b1 = [System.IO.File]::ReadAllBytes($t1)
                    if ([Zx300TopBarPatcher]::IsStockUnpatched($b1) -or -not [Zx300TopBarPatcher]::IsCompatiblePatched($b1)) {
                        throw "Patched v1.0 binary failed IsCompatiblePatched recognition!"
                    }
                    [void][Zx300TopBarPatcher]::PatchBinary($t1, $t2, $QML_HEADER, $QML_VOL, $QML_STATUS, $QML_SCRUB, $QML_ABSCRUB, 2, $true, $IsZh)
                    [void][Zx300TopBarPatcher]::PatchBinary($b.FullName, $t3, $QML_HEADER, $QML_VOL, $QML_STATUS, $QML_SCRUB, $QML_ABSCRUB, 2, $true, $IsZh)
                    $shaUp  = [Zx300TopBarPatcher]::Sha256Hex([System.IO.File]::ReadAllBytes($t2))
                    $shaDir = [Zx300TopBarPatcher]::Sha256Hex([System.IO.File]::ReadAllBytes($t3))
                    if ($shaUp -ne $shaDir) {
                        throw "In-place upgrade SHA-256 ($shaUp) differed from direct stock patch ($shaDir)!"
                    }
                    [void][Zx300TopBarPatcher]::PatchBinary($t2, $t1, $QML_HEADER, $QML_VOL, $QML_STATUS, $QML_SCRUB, $QML_ABSCRUB, 1, $false, $IsZh)
                    if (-not [Zx300TopBarPatcher]::IsCompatiblePatched([System.IO.File]::ReadAllBytes($t1))) {
                        throw "Toggle-off track centering without backup failed slot validation!"
                    }
                }
                Write-Host $M.SelfTestUpgradeOk -ForegroundColor Green
            } finally {
                Remove-Item $t1, $t2, $t3 -Force -ErrorAction SilentlyContinue
            }
        }
    }
    else {
        $topBarMode  = 1
        $centerTrack = $true
        $styleLabel  = $M.StyleNameClean
        $trackLabel  = $M.TrackNameOn
        if ($Mode -eq "apply") {
            $topBarMode  = Resolve-TopBarMode $Style
            $centerTrack = Resolve-TrackCenter $TrackCenter
            $styleLabel  = switch ($topBarMode) {
                2 { $M.StyleNameVolBar }
                0 { $M.StyleNameKeep   }
                default { $M.StyleNameClean }
            }
            $trackLabel  = if ($centerTrack) { $M.TrackNameOn } else { $M.TrackNameOff }
            Write-Host ($M.SelectionSummary -f $styleLabel, $trackLabel) -ForegroundColor Green
        }
        $backupDir = Join-Path $BaseDir "backup"
        if ($Mode -eq "restore") {
            $preBak = @(Get-ChildItem -Path $backupDir -File -ErrorAction SilentlyContinue)
            if ($preBak.Count -eq 0) { throw $M.NoBackupRestore }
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
        if ($Mode -eq "apply") {
            $workDir = Join-Path $BaseDir "work_tmp"
            if (Test-Path $workDir) { Remove-Item $workDir -Recurse -Force }
            New-Item -ItemType Directory -Force -Path $workDir | Out-Null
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
                    $baseInputFile = $null
                    if (Test-Path $bakFile) {
                        $bakBytes = [System.IO.File]::ReadAllBytes($bakFile)
                        if (-not [Zx300TopBarPatcher]::HasValidWalkmanSlots($bakBytes)) {
                            throw ($M.InvalidBackupFile -f $safeName)
                        }
                        $baseInputFile = $bakFile
                        Write-Host ($M.BackupReused -f $safeName) -ForegroundColor DarkGray
                    }
                    elseif ([Zx300TopBarPatcher]::IsStockUnpatched($pulledBytes)) {
                        New-Item -ItemType Directory -Force -Path $backupDir | Out-Null
                        Copy-Item $pullFile $bakFile -Force
                        $baseInputFile = $bakFile
                        Write-Host ($M.BackupSaved -f $safeName) -ForegroundColor Yellow
                    }
                    elseif ([Zx300TopBarPatcher]::IsCompatiblePatched($pulledBytes)) {
                        $baseInputFile = $pullFile
                        Write-Host ($M.InPlaceUpgrade -f $rp) -ForegroundColor Yellow
                    }
                    else {
                        throw ($M.ModifiedUnknown -f $rp)
                    }
                    Write-Host ($M.PatchingFile -f $safeName, $styleLabel, $trackLabel) -ForegroundColor Cyan
                    $rep = [Zx300TopBarPatcher]::PatchBinary($baseInputFile, $outFile, $QML_HEADER, $QML_VOL, $QML_STATUS, $QML_SCRUB, $QML_ABSCRUB, $topBarMode, $centerTrack, $IsZh)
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
            Write-Host ($M.ApplyDone -f $styleLabel, $trackLabel) -ForegroundColor Green
            [void](Invoke-Adb $adb @("-s", $targetSerial, "reboot"))
        }
        elseif ($Mode -eq "restore") {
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
