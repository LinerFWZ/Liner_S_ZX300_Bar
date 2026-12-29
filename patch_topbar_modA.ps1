param(
    [ValidateSet("selftest", "apply", "restore")]
    [string]$Mode = "selftest",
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
        AdbNotFound       = "adb.exe not found! Copy adb.exe, AdbWinApi.dll, and AdbWinUsbApi.dll from Android platform-tools into ({0}) or add adb to PATH, then retry."
        AdbCmdFailed      = "ADB command failed: {0}`n{1}"
        SelfTestSkip      = "No local extracted HgrmMediaPlayerApp_*.bin found; skipping local self-test (toolkit is ready)."
        SelfTestHeader    = "=== Local Self-Test: Patching & verifying all {0} extracted player binary variant(s) ==="
        SelfTestItem      = "-> Testing variant: {0}"
        CheckingAdb       = "Checking Walkman ADB connection..."
        NoDevice          = "No ADB-enabled player detected! Slide the HOLD switch UP to open Wampy -> Misc -> enable ADB, connect via USB, and retry."
        WrongDevice       = "Connected ADB device(s) ({0}) are not a Sony NW-ZX300 / ZX300A. Aborted safely!"
        DeviceFound       = "Connected to Sony NW-ZX300 series (serial: {0})"
        NeedRoot          = "Root ADB is required (current uid: {0}). Enable ADB via Wampy and retry."
        WrongFw           = "Detected internal firmware version '{0}' (expected Walkman One 3.02). Flash Walkman One before applying this patch!"
        NoAppFound        = "No HgrmMediaPlayerApp binary found on the device!"
        InspectingFile    = "Inspecting device file: {0}"
        PullFailed        = "Failed to pull file from device: {0}"
        SkipNonElf        = "  -> Skipping non-ELF file ({0} B)"
        ModifiedNoBackup  = "{0} has already been modified and no local backup exists in backup\. Aborted to avoid overwriting!"
        BackupSaved       = "  -> Saved initial stock backup: backup\{0}"
        BackupReused      = "  -> Building patch from existing stock backup: backup\{0}"
        PatchingFile      = "Patching {0} with Mod A single-row top bar..."
        NoElfSelected     = "No patchable ELF player binaries were found!"
        WritingSystem     = "`nRemounting /system, pushing patched binaries, and verifying on-device SHA-256..."
        PushFailed        = "Failed to push file to device: {0}"
        HashMismatch      = "On-device SHA-256 mismatch ({0}): expected {1}, got {2}"
        VerifyOk          = "  [VERIFIED] {0}"
        ApplyDone         = "`nMod A top bar patch applied! Rebooting player now..."
        NoBackupRestore   = "No stock backups found in backup\ folder; cannot restore automatically!"
        RestoringSystem   = "`nRemounting /system, restoring stock binaries, and verifying on-device SHA-256..."
        RestoreMismatch   = "On-device SHA-256 mismatch after restore ({0}): expected {1}, got {2}"
        RestoredItem      = "  [RESTORED] {0}"
        RestoreDone       = "`nStock Walkman One top bar restored! Rebooting player now..."
        ErrorFmt          = "`n[ERROR] {0}"
        PauseMsg          = "`nPress Enter to close..."
    }
    zh = @{
        AdbNotFound       = "未找到 adb.exe！请将 platform-tools 中的 adb.exe、AdbWinApi.dll、AdbWinUsbApi.dll 放入本文件夹 ({0}) 或配置环境变量后重试。"
        AdbCmdFailed      = "ADB 命令执行失败: {0}`n{1}"
        SelfTestSkip      = "未找到本地解包主程序 HgrmMediaPlayerApp_*.bin，已跳过本地预检（工具包已就绪）。"
        SelfTestHeader    = "=== 本地预检：对全部 {0} 个解包主程序变体执行改法 A 写入与解压自检 ==="
        SelfTestItem      = "-> 测试变体: {0}"
        CheckingAdb       = "正在检查 Walkman ADB 连接状态..."
        NoDevice          = "未检测到开启 ADB 的播放器！请先把侧面 HOLD 推到上方进入 Wampy -> Misc -> 开启 ADB，并用数据线连接电脑后重试。"
        WrongDevice       = "当前连接的 ADB 设备 ({0}) 不是索尼 NW-ZX300 / ZX300A，已安全中止！"
        DeviceFound       = "已连接索尼 NW-ZX300 系列播放器 (序列号: {0})"
        NeedRoot          = "需要 root 权限的 ADB 连接（当前 uid: {0}），请通过 Wampy 开启 ADB 后重试。"
        WrongFw           = "检测到固件内部版本为 '{0}'（并非 Walkman One 3.02），请先刷入 Walkman One 再运行本补丁！"
        NoAppFound        = "机内未找到任何 HgrmMediaPlayerApp 主程序文件！"
        InspectingFile    = "正在检查机内文件: {0}"
        PullFailed        = "拉取机内文件失败: {0}"
        SkipNonElf        = "  -> 跳过非 ELF 主程序文件 ({0} B)"
        ModifiedNoBackup  = "{0} 已被修改过且本地 backup\ 目录无原始备份，已中止覆盖！"
        BackupSaved       = "  -> 已保存首次原始备份: backup\{0}"
        BackupReused      = "  -> 基于已有原始备份生成补丁: backup\{0}"
        PatchingFile      = "正在为 {0} 写入改法 A 单行顶栏..."
        NoElfSelected     = "未筛选出可打补丁的 ELF 主程序！"
        WritingSystem     = "`n正在挂载 /system 写入补丁并校验机内 SHA-256..."
        PushFailed        = "推送文件到机内失败: {0}"
        HashMismatch      = "机内 SHA-256 校验不一致 ({0}): 期望 {1}，实际 {2}"
        VerifyOk          = "  [校验通过] {0}"
        ApplyDone         = "`n改法 A 顶栏补丁刷入成功，正在自动重启播放器..."
        NoBackupRestore   = "backup 文件夹内未找到任何原始备份，无法自动还原！"
        RestoringSystem   = "`n正在挂载 /system 还原原版主程序并校验机内 SHA-256..."
        RestoreMismatch   = "还原后机内 SHA-256 校验不一致 ({0}): 期望 {1}，实际 {2}"
        RestoredItem      = "  [已还原原版] {0}"
        RestoreDone       = "`n已恢复 Walkman One 原版顶栏，正在重启播放器..."
        ErrorFmt          = "`n[错误] {0}"
        PauseMsg          = "`n按回车键关闭窗口..."
    }
}
$M = if ($IsZh) { $I18N.zh } else { $I18N.en }

function Find-Adb {
    $localAdb = Join-Path $BaseDir "adb.exe"
    if (Test-Path $localAdb) { return $localAdb }
    $cmd = Get-Command "adb.exe" -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    throw ($M.AdbNotFound -f $BaseDir)
}

function Invoke-AdbShell([string]$Adb, [string]$Serial, [string]$Cmd) {
    $out = & $Adb -s $Serial shell $Cmd 2>&1
    if ($LASTEXITCODE -ne 0) { throw ($M.AdbCmdFailed -f $Cmd, ($out -join "`n")) }
    return (($out -join "`n").Replace("`r", "").Trim())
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
            Write-Host $M.SelfTestSkip -ForegroundColor Yellow
        } else {
            Write-Host ($M.SelfTestHeader -f $bins.Count) -ForegroundColor Cyan
            $testOut = Join-Path $BaseDir "selftest_patched.tmp"
            foreach ($b in $bins) {
                Write-Host ($M.SelfTestItem -f $b.Name) -ForegroundColor Yellow
                $res = [Zx300TopBarPatcher]::PatchBinary($b.FullName, $testOut, $QML_HEADER, $QML_VOL, $QML_STATUS, $IsZh)
                Remove-Item $testOut -Force -ErrorAction SilentlyContinue
                Write-Host $res -ForegroundColor Green
            }
        }
    }
    else {
        $adb = Find-Adb
        Write-Host $M.CheckingAdb -ForegroundColor Cyan
        $rawDevs = (& $adb devices 2>&1) -join "`n"
        $serials = @()
        foreach ($line in ($rawDevs -split "`r?`n")) {
            if ($line -match "^(\S+)\s+device\s*$") { $serials += $Matches[1] }
        }
        if ($serials.Count -eq 0) { throw $M.NoDevice }

        $targetSerial = $null
        foreach ($s in $serials) {
            $probe = (& $adb -s $s shell "cat /proc/cmdline" 2>$null) -join "`n"
            if ($LASTEXITCODE -eq 0 -and ($probe -match "0x21000008" -or $probe -match "0x21000007")) {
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
        $candidates = @($findOut -split "`n" | ForEach-Object { $_.Trim() } | Where-Object { $_ -ne "" -and $_ -notmatch "\.(qm|appcfg|bak|orig)$" } | Sort-Object -Unique)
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
                    $pullOut = & $adb -s $targetSerial pull $rp $pullFile 2>&1
                    if ($LASTEXITCODE -ne 0 -or -not (Test-Path $pullFile)) {
                        throw ($M.PullFailed -f "$rp ($($pullOut -join ' '))")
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

                    Write-Host ($M.PatchingFile -f $safeName) -ForegroundColor Cyan
                    $rep = [Zx300TopBarPatcher]::PatchBinary($bakFile, $outFile, $QML_HEADER, $QML_VOL, $QML_STATUS, $IsZh)
                    Write-Host $rep -ForegroundColor Green
                    $stagedMap[$rp] = $outFile
                }

                if ($stagedMap.Count -eq 0) { throw $M.NoElfSelected }

                Write-Host $M.WritingSystem -ForegroundColor Cyan
                [void](Invoke-AdbShell $adb $targetSerial "mkdir -p /tmp/topbar_mod && mount -o remount,rw /system")
                try {
                    foreach ($rp in ($stagedMap.Keys | Sort-Object)) {
                        $localPatched = $stagedMap[$rp]
                        $expHash = [Zx300TopBarPatcher]::Sha256Hex([System.IO.File]::ReadAllBytes($localPatched))
                        $tmpRemote = "/tmp/topbar_mod/" + [System.IO.Path]::GetFileName($rp)
                        $pushOut = & $adb -s $targetSerial push $localPatched $tmpRemote 2>&1
                        if ($LASTEXITCODE -ne 0) { throw ($M.PushFailed -f "$rp ($($pushOut -join ' '))") }
                        [void](Invoke-AdbShell $adb $targetSerial "/system/xbin/busybox cp '$tmpRemote' '$rp' && /system/xbin/busybox chown 0:2000 '$rp' && /system/xbin/busybox chmod 755 '$rp'")
                        $actLine = Invoke-AdbShell $adb $targetSerial "/system/xbin/busybox sha256sum '$rp'"
                        $actHash = ($actLine -split "\s+")[0].ToLowerInvariant()
                        if ($actHash -ne $expHash) { throw ($M.HashMismatch -f $rp, $expHash, $actHash) }
                        Write-Host ($M.VerifyOk -f $rp) -ForegroundColor Green
                    }
                } finally {
                    [void](& $adb -s $targetSerial shell "rm -rf /tmp/topbar_mod; sync; mount -o remount,ro /system" 2>$null)
                }
            } finally {
                Remove-Item $workDir -Recurse -Force -ErrorAction SilentlyContinue
            }
            Write-Host $M.ApplyDone -ForegroundColor Green
            & $adb -s $targetSerial reboot | Out-Null
        }
        elseif ($Mode -eq "restore") {
            try {
                $bakItems = @(Get-ChildItem -Path $backupDir -File -ErrorAction SilentlyContinue | Sort-Object Name)
                if ($bakItems.Count -eq 0) { throw $M.NoBackupRestore }

                Write-Host $M.RestoringSystem -ForegroundColor Cyan
                [void](Invoke-AdbShell $adb $targetSerial "mkdir -p /tmp/topbar_mod && mount -o remount,rw /system")
                try {
                    foreach ($bi in $bakItems) {
                        $rp = "/" + $bi.Name.Replace("__", "/")
                        $expHash = [Zx300TopBarPatcher]::Sha256Hex([System.IO.File]::ReadAllBytes($bi.FullName))
                        $tmpRemote = "/tmp/topbar_mod/" + [System.IO.Path]::GetFileName($rp)
                        $pushOut = & $adb -s $targetSerial push $bi.FullName $tmpRemote 2>&1
                        if ($LASTEXITCODE -ne 0) { throw ($M.PushFailed -f "$rp ($($pushOut -join ' '))") }
                        [void](Invoke-AdbShell $adb $targetSerial "/system/xbin/busybox cp '$tmpRemote' '$rp' && /system/xbin/busybox chown 0:2000 '$rp' && /system/xbin/busybox chmod 755 '$rp'")
                        $actLine = Invoke-AdbShell $adb $targetSerial "/system/xbin/busybox sha256sum '$rp'"
                        $actHash = ($actLine -split "\s+")[0].ToLowerInvariant()
                        if ($actHash -ne $expHash) { throw ($M.RestoreMismatch -f $rp, $expHash, $actHash) }
                        Write-Host ($M.RestoredItem -f $rp) -ForegroundColor Green
                    }
                } finally {
                    [void](& $adb -s $targetSerial shell "rm -rf /tmp/topbar_mod; sync; mount -o remount,ro /system" 2>$null)
                }
            } finally {
                Remove-Item $workDir -Recurse -Force -ErrorAction SilentlyContinue
            }
            Write-Host $M.RestoreDone -ForegroundColor Green
            & $adb -s $targetSerial reboot | Out-Null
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