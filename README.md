# Liner_S_ZX300_Bar

[English](#english) | [简体中文](#简体中文)

---

## English

A Python-free, one-click single-row top bar layout mod for **Sony NW-ZX300 / NW-ZX300A** running **Walkman One** custom firmware.

On Walkman One, the ported two-tier top bar (`54px` `VolumeArea` + compressed `12px` `StatusBar`) hides the native battery icon on the main playback screen and causes the `Direct` switch in the swipe-up sound drawer to overlap the top bar edge. **Liner_S_ZX300_Bar** merges the audio format info (`FLAC 192.0 kHz / 24 bit`, Hi-Res gold / standard white), `BALANCED` indicator, volume display, and Sony's native battery icon into a clean `28px` single-row top bar while removing the thin top-edge volume slider.

### Requirements

- **Device**: Sony `NW-ZX300` or `NW-ZX300A`
- **Firmware**: **Walkman One** (internal version `3.02`) + **[Wampy](https://github.com/unknown321/wampy)** (used to enable root ADB)
- **Host OS**: Windows 10 / 11 (uses built-in PowerShell & .NET; no Python required)
- **ADB**: Android `platform-tools` (`adb.exe` in system `PATH`, or copy `adb.exe`, `AdbWinApi.dll`, and `AdbWinUsbApi.dll` into this folder)

### How to Apply

1. Boot your Walkman normally and wait until library database scanning finishes.
2. Slide the physical **`HOLD`** switch **UP** to open Wampy, go to **`Misc`**, enable **`ADB`**, and connect the player to your PC via USB.
3. Double-click **`1_Apply_TopBar_ModA.bat`**.
   - The script automatically backs up all stock `HgrmMediaPlayerApp` ELF variants on your device into `backup\`, patches the embedded QML slots in place, verifies SHA-256 checksums, and reboots the player.
4. After rebooting, disable **`ADB`** in Wampy `Misc` to save battery, and slide `HOLD` back down.

### How to Restore

1. Enable **`ADB`** in Wampy (`HOLD` UP -> `Misc` -> `ADB`) and connect to your PC.
2. Double-click **`2_Restore_Stock_TopBar.bat`** to restore your original backups from `backup\` and reboot.

### Credits & Disclaimer

- **Credits**: [MrWalkman](https://www.mrwalkman.com/) for Walkman One firmware; [unknown321](https://github.com/unknown321/wampy) for Wampy; and community research on Walkman embedded QML resource slots.
- **Disclaimer**: This repository contains only patching scripts and custom QML layout files. No Sony proprietary binaries or firmware images are included or distributed. Modifying `/system` files carries inherent riskskeep your generated `backup\` folder safe and use at your own discretion. Not affiliated with Sony Corporation.

---

## 简体中文

专为刷入 **Walkman One** 固件的 **索尼 NW-ZX300 / NW-ZX300A** 打造的单行顶栏排版补丁（纯 Windows 原生运行，无需安装 Python）。

Walkman One 默认移植的双层顶栏（`54px` 采样率音量区 + 被压扁至 `12px` 的状态栏）会导致主播放界面丢失右上角的原版电池图标，且从底部上滑呼出音效面板时 `Direct（直接源）` 开关会压住顶栏边缘。**Liner_S_ZX300_Bar** 隐藏了贴边的分段细音量条，将播放状态图标、采样率文字（保留 Hi-Res 金色与普通白色区分）、`BALANCED` 平衡标识、喇叭/高增益音量数字以及索尼原版电池图标合并至原生 `28px` 单行顶栏内动态避让显示。

### 环境与前置条件

- **适用机型**：Sony `NW-ZX300` / `NW-ZX300A`
- **固件要求**：已刷入 **Walkman One**（内部系统版本号 `3.02`）并安装 **[Wampy](https://github.com/unknown321/wampy)**（用于开启 root ADB）
- **电脑系统**：Windows 10 / 11（直接调用系统自带 PowerShell，无需安装 Python；界面语言默认英文，检测到中文系统自动切换中文提示）
- **ADB 工具**：若系统已配置全局 `adb` 环境变量可直接使用；否则请将 Android `platform-tools` 中的 `adb.exe`、`AdbWinApi.dll`、`AdbWinUsbApi.dll` 三个文件放入本工具目录

### 刷入步骤

1. 正常开机并等待曲库扫描进度条消失。
2. 将机身侧面 **`HOLD`** 拨杆推至上方呼出 Wampy，进入 **`Misc（杂项）`** 勾选开启 **`ADB`**，用数据线连接电脑。
3. 双击运行 **`1_Apply_TopBar_ModA.bat`**：
   - 脚本会自动将机内所有 `HgrmMediaPlayerApp` 主程序变体首次备份至 `backup\` 目录，原地重压缩写入 QML 顶栏槽位，完成机内 SHA-256 校验后自动重启播放器。
4. 重启确认顶栏显示正常后，建议回到 Wampy 的 `Misc` 页关闭 **`ADB`** 以节省电量，随后将 `HOLD` 拨回下方正常听歌。

### 一键无损还原

1. 推上 **`HOLD`** 进入 Wampy -> `Misc` 开启 **`ADB`** 并连接电脑。
2. 双击运行 **`2_Restore_Stock_TopBar.bat`**，脚本会将 `backup\` 中的原版文件写回校验并自动重启（同样也可随时使用 Walkman One 自带的 `StockRevert` 回退原厂）。

### 致谢与免责声明

- **致谢**：感谢 [MrWalkman](https://www.mrwalkman.com/) 制作的 Walkman One 固件、[unknown321](https://github.com/unknown321/wampy) 开发的 Wampy 插件，以及社区对嵌入式 QML 资源槽位结构的研究参考。
- **免责声明**：本仓库仅提供补丁脚本与自定义 QML 布局代码，不包含或分发任何索尼官方固件及 Walkman One 二进制文件，与索尼公司无隶属关系。修改 `/system` 分区文件存在一定风险，刷入后请妥善保留自动生成的 `backup\` 原始备份文件夹。