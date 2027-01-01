# Liner_S_ZX300_Bar
![Comparison](images/compare.png)

![Comparison](images/compare2.png)

[English](#english) | [简体中文](#简体中文)

---

## English

A Python-free, one-click single-row top bar mod and lossless framebuffer screenshot toolkit for **Sony NW-ZX300 / NW-ZX300A** running **Walkman One** custom firmware.

On Walkman One, the ported two-tier top bar (`54px` `VolumeArea` + compressed `12px` `StatusBar`) pushes status icons onto a clipped second row, hiding the native battery icon on the main playback screen and causing the `Direct` switch in the swipe-up sound drawer to overlap the top bar edge. **Liner_S_ZX300_Bar** rearranges the audio format label (`FLAC 192.0 kHz / 24 bit`, Hi-Res gold / standard white), `BALANCED` badge, volume display, and Sony's native `28px` battery icon onto a single non-wrapping row-with two selectable styles and a built-in lossless `480x800` screenshot tool.

### Features

- **Dual Top Bar Styles** (switchable anytime without restoring first):
  - **Style 1 - Clean (`28px`, Default)**: Hides the top-edge thin volume slider; merges playback status, sample rate, `BALANCED`, volume, and battery icon into a native `28px` single row.
  - **Style 2 - Keep Top Volume Bar (`38px`)**: Preserves the `8px` segmented volume slider along the very top edge while keeping all icons, sample rate, volume, and battery aligned on a single non-wrapping `28px` row underneath.
- **Optional Track Counter Centering Fix (`1 / 1984`)**: Dynamically centers the playback track counter (`current / total`) along the screen midline when the played and total track numbers have different digit counts, covering both normal playback and Language Study modes (can also be applied alone via option `3` without modifying the top bar).
- **In-Place Upgrade from Older Versions**: Automatically recognizes players already patched by earlier releases of `Liner_S_ZX300_Bar`, allowing you to upgrade or switch styles and track counter options directly from a newly extracted folder without needing a local `backup\` folder or creating a false backup.
- **Lossless Framebuffer Screenshot Tool (`3_Capture_Screenshot.bat`)**: Automatically detects your Walkman's serial number via `adb devices`, locates the active virtual framebuffer page from `/dev/graphics/fb0` (`32bpp BGRA`), and exports a pixel-accurate `480x800` PNG to `screenshots\`.
- **Zero External Runtime Dependencies**: Uses built-in Windows PowerShell 5.1 & .NET C# compilation (English by default; automatically switches to Simplified Chinese on `zh*` Windows systems).

### Requirements

- **Device**: Sony `NW-ZX300` or `NW-ZX300A` running **Walkman One** (`3.02`)
  - *Note*: Walkman One enables root `adbd` out of the box-**Wampy is NOT required**. 
- **Host OS**: Windows 10 / 11
- **ADB & Driver**:
  - Android `platform-tools` (`adb.exe` in system `PATH`, or copy `adb.exe`, `AdbWinApi.dll`, and `AdbWinUsbApi.dll` into this toolkit folder).

### Usage

1. **Apply / Switch Top Bar Style**:
  - Connect your Walkman via USB and tap **"Turn Off USB Mass Storage"** on the player screen.
  - Double-click **`1_Apply_TopBar_ModA.bat`** and enter **`1`** (Clean `28px`) or **`2`** (Keep Top Volume Bar `38px`).
  - At the second prompt, enter **`1`** (Enable, Default) or **`2`** (Turn Off) to toggle the **`1 / 1984` Track Counter Centering Fix** (or enter **`3`** at the first prompt if you want to leave the top bar unchanged).
  - All stock `HgrmMediaPlayerApp` ELF variants are automatically backed up into `backup\` on first run, patched in place, verified via SHA-256, and applied with an automatic reboot.
  - **Upgrading from an older version**: If your Walkman was already patched by an earlier version of this tool, you can run **`1_Apply_TopBar_ModA.bat`** directly in a newly extracted folder (without `backup\`) to upgrade or toggle options in place. Keep the `backup\` folder from your initial install if you ever need to run **`2_Restore_Stock_TopBar.bat`**.
2. **Restore Stock Walkman One Top Bar**:
  - Exit USB Mass Storage and double-click **`2_Restore_Stock_TopBar.bat`** to restore your original backups from `backup\`.
3. **Capture Lossless `480x800` Screenshot**:
  - Wake up the Walkman screen on the view you want to capture (with USB Mass Storage turned off) and double-click **`3_Capture_Screenshot.bat`**. Screenshots are saved to `screenshots\`.

### Credits & Disclaimer

- **Credits**: [MrWalkman](https://www.mrwalkman.com/) for Walkman One firmware; [unknown321](https://github.com/unknown321/wampy) for Walkman research & tooling; and community research on embedded QML resource slots.
- **Disclaimer**: This repository distributes only patching scripts and custom QML layout files-no Sony proprietary binaries or firmware images are included. Keep your generated `backup\` folder safe and modify `/system` files at your own discretion. Not affiliated with Sony Corporation.

---

## 简体中文

专为刷入 **Walkman One** 固件的 **索尼 NW-ZX300 / NW-ZX300A** 打造的双方案单行顶栏补丁与无损帧缓冲截图工具包（纯 Windows 原生运行，无需安装 Python，也无需依赖 Wampy）。

Walkman One 默认移植的双层顶栏（`54px` 音量区 + 被压扁至 `12px` 的第二行状态栏）会把状态与电池图标挤到下一行裁切，导致主播放界面丢失右上角原版电池图标，且上滑音效抽屉中的 `Direct（直接源）` 开关会压住顶栏边缘。**Liner_S_ZX300_Bar** 将播放状态、采样率文字（保留 Hi-Res 金色与普通白色）、`BALANCED` 平衡标识、音量数字及原版 `28px` 电池图标重新排布在同一行动态避让，并提供两种顶栏样式二选一及一键无损截图工具。

### 功能特性

- **双顶栏样式自由切换**（随时重刷即可基于备份直接切换，无需先还原）：
  - **方案 1 - 简洁隐藏音量条（高 `28px`，默认）**：隐藏最顶端贴边细音量条，所有状态图标、采样率、平衡标识、音量与原版电池合并为清爽的原生 `28px` 单行顶栏。
  - **方案 2 - 保留顶部细音量条（高 `38px`）**：保留最顶端 `8px` 分段细音量条，同时让下方所有图标、采样率、音量与原版电池并排保持在单行内，绝不换行裁切。
- **播放页曲目数（如 `1 / 1984`）动态居中（可选开关）**：修复原版将斜杠 `/` 固定在屏幕中点、导致已播与总曲目位数不等时视觉偏斜的问题，在普通播放与语言学习模式下按实际像素宽度动态居中（也可在第 1 步选 `3` 不改动顶栏、仅单独开启曲目数居中）。
- **支持旧版免备份直接覆盖升级**：老用户下载新版解压到全新文件夹（无本地 `backup\`）时，脚本会自动识别机内已有的 `Liner_S_ZX300_Bar` 补丁特征并直接在线覆盖升级顶栏样式与曲目数居中开关，无需先还原，也不会误生成伪原版备份。
- **自动识别序列号无损截图（`3_Capture_Screenshot.bat`）**：通过 `adb devices` 自动识别在线 Walkman 序列号（多设备并存时自动过滤手机锁定播放器），直接读取 `/dev/graphics/fb0` 原生 `32bpp BGRA` 活动缓冲帧，一键导出 `480x800` 点对点无损 PNG 至 `screenshots\` 目录。
- **零外部运行依赖 & 中英自适应**：基于系统自带 Windows PowerShell 5.1 与 .NET C# 即时编译；默认英文界面，检测到中文系统自动切换简体中文提示。

### 环境与前置条件

- **适用机型与固件**：已刷入 **Walkman One**（内部版本号 `3.02`）的 Sony `NW-ZX300` / `NW-ZX300A`
  - *说明*：Walkman One 固件默认已在后台启用 root `adbd`，**无需安装 Wampy**。
- **电脑环境**：Windows 10 / 11
- **ADB 与首次驱动绑定**：
  - 若系统已配置全局 `adb` 环境变量可直接使用；否则将 Android `platform-tools` 中的 `adb.exe`、`AdbWinApi.dll`、`AdbWinUsbApi.dll` 放入本工具目录即可。

### 使用步骤

1. **刷入或切换顶栏方案**：
  - 播放器正常开机扫完曲库后连上电脑，点击屏幕底部的**「关闭 USB 大容量存储」**。
  - 双击 **`1_Apply_TopBar_ModA.bat`**，按提示输入 **`1`**（`28px` 简洁无音量条）或 **`2`**（`38px` 保留顶部细音量条 + 图标单行不换行）。
  - 接着在第 2 步提示中输入 **`1`**（开启，默认）或 **`2`**（关闭）选择是否启用**播放页曲目数（如 `1 / 1984`）居中修复**（若第 1 步输入 **`3`** 则保持顶栏不改动）。
  - 脚本首次运行会自动将机内全部 `HgrmMediaPlayerApp` 主程序变体备份至 `backup\`，完成 QML 槽位重压缩写入与机内 SHA-256 校验后自动重启生效。
  - **旧版直接升级说明**：已刷过旧版补丁的机器，即使将新版解压到没有 `backup\` 的新文件夹中，也可直接运行 **`1_Apply_TopBar_ModA.bat`** 在线覆盖升级或切换选项；若日后需通过 **`2_Restore_Stock_TopBar.bat`** 彻底还原固件原版样式，请保留首次刷入时生成的 `backup\` 文件夹。
2. **一键无损还原**：
  - 关闭 USB 大容量存储后双击 **`2_Restore_Stock_TopBar.bat`**，即可将 `backup\` 中的原版主程序原子写回并重启恢复。
3. **一键导出 `480x800` 无损截图**：
  - 关闭 USB 大容量存储并**点亮播放器屏幕**停留在目标界面，双击 **`3_Capture_Screenshot.bat`**，截图将自动保存在 `screenshots\` 文件夹并弹出定位。

### 致谢与免责声明

- **致谢**：感谢 [MrWalkman](https://www.mrwalkman.com/) 制作的 Walkman One 固件、[unknown321](https://github.com/unknown321/wampy) 的开源研究，以及社区对嵌入式 QML 资源槽位结构的探索。
- **免责声明**：本仓库仅提供补丁脚本、截图脚本与自定义 QML 布局代码，不包含或分发任何索尼官方固件及 Walkman One 二进制文件，与索尼公司无隶属关系。修改 `/system` 分区文件存在一定风险，刷入后请妥善保留自动生成的 `backup\` 备份文件夹。
