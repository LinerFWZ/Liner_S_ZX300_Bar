param(
    [string]$Serial = "",
    [switch]$SwapRB,
    [ValidateSet("auto", "en", "zh")]
    [string]$Lang = "auto",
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
        AdbNotFound     = "adb.exe not found! Copy adb.exe, AdbWinApi.dll, and AdbWinUsbApi.dll into ({0}) or add adb to PATH, then retry."
        ScanningAdb     = "Scanning connected ADB devices via 'adb devices'..."
        NoDevice        = "No online ADB device detected! Connect your Walkman via USB, tap 'Turn Off USB Mass Storage' on the player screen, and ensure the ADB driver is bound in Device Manager."
        SerialNotFound  = "Specified serial '{0}' is not online in 'adb devices' ({1})."
        NotWalkman      = "Online ADB device(s) ({0}) are not a Sony NW-ZX300 / Walkman player."
        MultiTitle      = "Multiple Walkman devices detected:"
        MultiPrompt     = "Select device number (press Enter for 1): "
        LockedSerial    = "Auto-detected Walkman serial via adb devices: {0}"
        DumpingFb       = "Capturing lossless 480x800 framebuffer (/dev/graphics/fb0)..."
        PullFailed      = "Failed to pull framebuffer dump from device: {0}"
        ScreenBlank     = "All framebuffer pages are black (all RGB pixels = 0, {0} B, panY={1}). Wake up the Walkman screen and retry!"
        SavedOk         = "`n[OK] Lossless screenshot saved: {0}"
        SavedMeta       = "  Details: serial={0}, {1}bpp BGRA, stride={2}, panY={3}, offset={4}, swapRB={5}"
        ErrorFmt        = "`n[ERROR] {0}"
        PauseMsg        = "`nPress Enter to close..."
    }
    zh = @{
        AdbNotFound     = "未找到 adb.exe！请将 platform-tools 中的 adb.exe、AdbWinApi.dll、AdbWinUsbApi.dll 放入本文件夹 ({0}) 或配置环境变量后重试。"
        ScanningAdb     = "正在通过 adb devices 自动获取在线设备序列号..."
        NoDevice        = "未检测到在线的 ADB 设备！请确认数据线连接正常，并在播放器屏幕点击「关闭 USB 大容量存储」（首次连接需在设备管理器绑定 Android ADB Interface 或 WinUSB 驱动）。"
        SerialNotFound  = "指定的序列号 '{0}' 当前不在 adb devices 在线列表中 ({1})。"
        NotWalkman      = "当前在线的 ADB 设备 ({0}) 不是索尼 NW-ZX300 / Walkman 播放器。"
        MultiTitle      = "检测到多台在线 Walkman 设备："
        MultiPrompt     = "请输入设备序号（直接按回车默认选 1）: "
        LockedSerial    = "已从 adb devices 自动锁定播放器序列号: {0}"
        DumpingFb       = "正在抓取机内 480x800 原始帧缓冲 (/dev/graphics/fb0)..."
        PullFailed      = "未能从机内拉取帧缓冲数据: {0}"
        ScreenBlank     = "拉取的帧缓冲像素全为 0（黑屏，共 {0} 字节，panY={1}）。请先按侧键点亮播放器屏幕后再截图！"
        SavedOk         = "`n[OK] 无损截图已保存: {0}"
        SavedMeta       = "  参数: 序列号={0}, {1}bpp 原生BGRA, stride={2}, panY={3}, offset={4}, swapRB={5}"
        ErrorFmt        = "`n[错误] {0}"
        PauseMsg        = "`n按回车键关闭窗口..."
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

$exitCode = 0
try {
    if (-not ("Zx300TopBarPatcher" -as [type])) {
        $csPath = Join-Path $BaseDir "Zx300TopBarPatcher.cs"
        $csSrc  = [System.IO.File]::ReadAllText($csPath, [System.Text.Encoding]::UTF8)
        Add-Type -TypeDefinition $csSrc
    }

    $adb = Find-Adb
    Write-Host $M.ScanningAdb -ForegroundColor Cyan
    $devRes = Invoke-Adb $adb @("devices")
    $onlineSerials = @()
    foreach ($line in ($devRes.Text -split "`r?`n")) {
        if ($line -match "^(\S+)\s+device\s*$") { $onlineSerials += $Matches[1] }
    }
    if ($onlineSerials.Count -eq 0) { throw $M.NoDevice }

    $targetSerial = ""
    if ($Serial) {
        if ($onlineSerials -notcontains $Serial) {
            throw ($M.SerialNotFound -f $Serial, ($onlineSerials -join ", "))
        }
        $targetSerial = $Serial
    } else {
        $walkmanSerials = @()
        foreach ($s in $onlineSerials) {
            $probe = Invoke-Adb $adb @("-s", $s, "shell", "cat /proc/cmdline 2>/dev/null; [ -e /system/vendor/sony/bin/HgrmMediaPlayerApp ] && echo SONY_DAP")
            if ($probe.ExitCode -eq 0 -and ($probe.Text -match "0x21000008|0x21000007|SONY_DAP")) {
                $walkmanSerials += $s
            }
        }
        if ($walkmanSerials.Count -eq 0) {
            throw ($M.NotWalkman -f ($onlineSerials -join ", "))
        } elseif ($walkmanSerials.Count -eq 1) {
            $targetSerial = $walkmanSerials[0]
        } else {
            Write-Host $M.MultiTitle -ForegroundColor Cyan
            for ($i = 0; $i -lt $walkmanSerials.Count; $i++) {
                Write-Host ("  [{0}] {1}" -f ($i + 1), $walkmanSerials[$i])
            }
            Write-Host $M.MultiPrompt -NoNewline -ForegroundColor Yellow
            $pick = (Read-Host).Trim()
            $idx = 0
            if (-not [int]::TryParse($pick, [ref]$idx) -or $idx -lt 1 -or $idx -gt $walkmanSerials.Count) { $idx = 1 }
            $targetSerial = $walkmanSerials[$idx - 1]
        }
    }
    Write-Host ($M.LockedSerial -f $targetSerial) -ForegroundColor Green

    $shotsDir  = Join-Path $BaseDir "screenshots"
    New-Item -ItemType Directory -Force -Path $shotsDir | Out-Null
    $rawLocal  = Join-Path $shotsDir "fb0_capture.tmp"
    $metaLocal = Join-Path $shotsDir "fb0_meta.tmp"
    Remove-Item $rawLocal, $metaLocal -Force -ErrorAction SilentlyContinue

    Write-Host $M.DumpingFb -ForegroundColor Cyan
    $remoteCmd = 'F=/dev/graphics/fb0; [ -e $F ] || F=/dev/fb0; ' +
                 'rm -f /dev/fb0.raw /dev/fb0.meta; ' +
                 '(/system/xbin/busybox dd if=$F of=/dev/fb0.raw bs=19200 count=240 || dd if=$F of=/dev/fb0.raw bs=19200 count=240 || cat $F > /dev/fb0.raw) 2>/dev/null; ' +
                 'echo BPP=$(cat /sys/class/graphics/fb0/bits_per_pixel 2>/dev/null) > /dev/fb0.meta; ' +
                 'echo STRIDE=$(cat /sys/class/graphics/fb0/stride 2>/dev/null) >> /dev/fb0.meta; ' +
                 'echo PAN=$(cat /sys/class/graphics/fb0/pan 2>/dev/null) >> /dev/fb0.meta'

    try {
        [void](Invoke-Adb $adb @("-s", $targetSerial, "shell", $remoteCmd))
        $pullRaw  = Invoke-Adb $adb @("-s", $targetSerial, "pull", "/dev/fb0.raw",  $rawLocal)
        [void](Invoke-Adb $adb @("-s", $targetSerial, "pull", "/dev/fb0.meta", $metaLocal))
    } finally {
        [void](Invoke-Adb $adb @("-s", $targetSerial, "shell", "rm -f /dev/fb0.raw /dev/fb0.meta"))
    }

    if ($pullRaw.ExitCode -ne 0 -or -not (Test-Path $rawLocal)) {
        throw ($M.PullFailed -f $pullRaw.Text)
    }

    try {
        $rawBytes = [System.IO.File]::ReadAllBytes($rawLocal)
        $metaText = if (Test-Path $metaLocal) { [System.IO.File]::ReadAllText($metaLocal) } else { "" }
    } finally {
        Remove-Item $rawLocal, $metaLocal -Force -ErrorAction SilentlyContinue
    }

    $w = 480; $h = 800
    $bpp = 32; $stride = 1920; $panY = 0
    if ($metaText -match "BPP=(\d+)" -and [int]$Matches[1] -gt 0) { $bpp = [int]$Matches[1] }
    if ($metaText -match "STRIDE=(\d+)" -and [int]$Matches[1] -gt 0) {
        $stride = [int]$Matches[1]
    } else {
        $stride = $w * [Math]::Max(2, [int]($bpp / 8))
    }
    if ($metaText -match "PAN=\d+,(\d+)") { $panY = [int]$Matches[1] }

    # ZX300 / ZX300A fb0 原生即为 32bpp BGRA，默认不启用 SwapRB ($false)
    $doSwap = [bool]$SwapRB

    $activeOff = [Zx300TopBarPatcher]::FindActiveFrameOffset($rawBytes, $w, $h, $bpp, $stride, $panY)
    if ($activeOff -lt 0) {
        throw ($M.ScreenBlank -f $rawBytes.Length, $panY)
    }

    $bgra = [Zx300TopBarPatcher]::DecodeFrameToBgra($rawBytes, $activeOff, $w, $h, $bpp, $stride, $doSwap)

    Add-Type -AssemblyName System.Drawing
    $bmp  = New-Object System.Drawing.Bitmap($w, $h, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $rect = New-Object System.Drawing.Rectangle(0, 0, $w, $h)
    $bd   = $bmp.LockBits($rect, [System.Drawing.Imaging.ImageLockMode]::WriteOnly, $bmp.PixelFormat)
    try {
        [System.Runtime.InteropServices.Marshal]::Copy($bgra, 0, $bd.Scan0, $bgra.Length)
    } finally {
        $bmp.UnlockBits($bd)
    }

    $outPng = Join-Path $shotsDir ("zx300_" + (Get-Date -Format "yyyyMMdd_HHmmss") + ".png")
    $bmp.Save($outPng, [System.Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()

    Write-Host ($M.SavedOk -f $outPng) -ForegroundColor Green
    Write-Host ($M.SavedMeta -f $targetSerial, $bpp, $stride, $panY, $activeOff, $doSwap) -ForegroundColor Gray
    explorer.exe "/select,`"$outPng`""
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
