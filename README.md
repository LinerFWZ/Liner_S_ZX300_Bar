# Liner_S_ZX300_Bar
[English](#english) | [简体中文](#简体中文)
---
## English
A Python-free, one-click single-row top bar mod, optional track counter centering fix, and PC lossless screenshot toolkit for **Sony NW-ZX300 / NW-ZX300A** running **Walkman One** custom firmware.
On Walkman One, the ported two-tier top bar (`54px` `VolumeArea` + compressed `12px` `StatusBar`) pushes status icons onto a clipped second row, hiding the native battery icon on the main playback screen and causing the `Direct` switch in the swipe-up sound drawer to overlap the top bar edge. In addition, the stock playback track counter (`1 / 1984`) locks the `/` slash to the screen center, shifting the visual center whenever the current and total track numbers have different digit counts. **Liner_S_ZX300_Bar** fixes both issues cleanly in place.
### Features
- **Dual Top Bar Styles** (switchable anytime without restoring first):
  - **Style 1 - Clean (`28px`, Default)**: Hides the top-edge thin volume slider; merges playback status, sample rate, `BALANCED`, volume, and native `28px` battery icon into a single row.
  - **Style 2 - Keep Top Volume Bar (`38px`)**: Preserves the `8px` segmented volume slider along the top edge while keeping all icons, sample rate, volume, and battery aligned on a single non-wrapping row underneath.
  - **Style 3 - Do Not Change Top Bar**: Keeps the stock top bar (if `backup\` exists) or preserves your current on-device top bar when toggling the track counter fix.
- **Optional Track Counter Centering Fix (`1 / 1984`)**: Dynamically offsets the track counter in both normal playback and Language Study modes by `(leftWidth - rightWidth) / 2` so asymmetric digit counts remain visually centered on the screen midline.
- **Backup-less Version Upgrades**: If your Walkman was already patched by an earlier version of `Liner_S_ZX300_Bar` and you extracted a new release into a fresh folder (without `backup\`), the patcher verifies the existing QML slots and upgrades styles or toggles track centering directly in place without creating a false backup.
- **PC Direct Framebuffer Screenshot Tool (`3_Capture_Screenshot.bat`)**: Auto-detects your Walkman serial via `adb devices` and pulls a lossless `480x800` PNG (`32bpp BGRA`) directly to `screenshots\` on your PC without toggling USB Mass Storage. *(Tip: NW-ZX300 also has a built-in hardware screenshot shortcut: short-press `Vol -`, short-press `Vol +`, then press-and-hold `Power / Hold` to save to internal storage.)*
- **Zero External Runtime Dependencies**: Uses built-in Windows PowerShell 5.1 & .NET C# compilation (English by default; automatically switches to Simplified Chinese on `zh*` Windows systems).
### Requirements
- **Device**: Sony `NW-ZX300` or `NW-ZX300A` running **Walkman One** (`3.02`)
  - *Note*: Walkman One enables root `adbd` out of the box-**Wampy is NOT required**. Simply tap **"Turn Off USB Mass Storage"** on the Walkman screen after plugging in USB.
- **Host OS**: Windows 10 / 11
- **ADB & Driver**:
  - Android `platform-tools` (`adb.exe` in system `PATH`, or copy `adb.exe`, `AdbWinApi.dll`, and `AdbWinUsbApi.dll` into this toolkit folder).
  - *First-time USB connection tip*: If Windows shows an unrecognized `WALKMAN` / `ADB Interface` under Device Manager after exiting USB Mass Storage, manually bind it to **Android Device -> Android ADB Interface** (or install **WinUSB** via Zadig on the ADB interface).
### Usage
1. **Apply / Upgrade / Switch Options**:
   - Connect your Walkman via USB and tap **"Turn Off USB Mass Storage"** on the player screen.
   - Double-click **`1_Apply_TopBar_ModA.bat`**, select your top bar style (`1`, `2`, or `3`), and choose whether to enable the **`1 / 1984` Track Counter Centering Fix** (`1` = Enable, `2` = Turn Off).
   - Unpatched stock `HgrmMediaPlayerApp` binaries are automatically backed up into `backup\` on first install (keep this folder safe for full stock restoration). Existing `Liner_S_ZX300_Bar` installations can also be upgraded directly from a new folder without `backup\`.
2. **Restore Stock Walkman One UI**:
   - Ensure your original `backup\` folder is present, exit USB Mass Storage, and double-click **`2_Restore_Stock_TopBar.bat`**.
3. **Capture Lossless `480x800` Screenshot to PC**:
   - Wake up the Walkman screen on the view you want to capture (with USB Mass Storage turned off) and double-click **`3_Capture_Screenshot.bat`**. Screenshots are saved to `screenshots\`.
### Credits & Disclaimer
- **Credits**: [MrWalkman](https://www.mrwalkman.com/) for Walkman One firmware; [unknown321](https://github.com/unknown321/wampy) for Walkman research & tooling; and `kai-wu-cortex` / `lsq2060373200-tech` for community research on embedded QML resource slots.
- **Disclaimer**: This repository distributes only patching scripts and custom QML layout files-no Sony proprietary binaries or firmware images are included. Keep your generated `backup\` folder safe and modify `/system` files at your own discretion. Not affiliated with Sony Corporation.
---
## 简体中文
专为刷入 **Walkman One** 固件的 **索尼 NW-ZX300 / NW-ZX300A** 打造的双方案单行顶栏补丁、播放页曲目序号（如 `1 / 1984`）居中可选修复与电脑端直出无损截图工具包（纯 Windows 原生运行，无需安装 Python，也无需依赖 Wampy）。
Walkman One 默认移植的双层顶栏会把状态与电池图标挤到下一行裁切，导致主播放界面丢失右上角原版电池图标，且上滑音效抽屉中的 `Direct（直接源）` 开关会压住顶栏边缘；同时原版播放页进度条上方的曲目计数（如 `1 / 1984`）将斜杠 `/` 钉死在屏幕中点，左右位数不等时整体明显偏斜。**Liner_S_ZX300_Bar** 可在原位一次性按需修复这两处细节。
### 功能特性
- **顶栏布局自由切换**（随时重刷即可直接切换组合，无需先还原）：
  - **方案 1 - 简洁隐藏音量条（高 `28px`，默认）**：隐藏最顶端贴边细音量条，所有状态图标、采样率、平衡标识、音量与原版电池合并为清爽的原生 `28px` 单行顶栏。
  - **方案 2 - 保留顶部细音量条（高 `38px`）**：保留最顶端 `8px` 分段细音量条，同时让下方所有图标、采样率、音量与原版电池并排保持在单行内，不换行裁切。
  - **方案 3 - 不修改顶栏**：有原始备份时保持原版顶栏，无备份升级时保持当前机内顶栏不变，方便单独调整曲目序号居中开关。
- **播放页曲目序号（`1 / 1984`）动态居中（可选开关）**：在普通播放与语言学习模式下，根据斜杠左右数字的实际像素宽度差动态补偿中心偏移，位数不等时依然严格对齐屏幕中轴线。
- **支持新目录免备份直接覆盖升级**：老用户下载新版解压到全新文件夹（无本地 `backup\`）时，脚本会自动校验机内已有的 `Liner_S_ZX300_Bar` 槽位特征并直接在线覆盖切换样式与曲目居中开关，且不会误生成"伪原版备份"。
- **自动识别序列号直出截图（`3_Capture_Screenshot.bat`）**：通过 `adb devices` 自动识别在线 Walkman 序列号，直接读取 `/dev/graphics/fb0` 原生 `32bpp BGRA` 活动缓冲帧，免切大容量存储一键导出 `480x800` 无损 PNG 至电脑 `screenshots\` 目录。*（小提示：ZX300 机身也自带隐藏组合键截图--依次「短按音量减 -> 短按音量加 -> 长按电源/锁定键」即可截图保存至机身存储。）*
- **零外部运行依赖 & 中英自适应**：基于系统自带 Windows PowerShell 5.1 与 .NET C# 即时编译；默认英文界面，检测到中文系统自动切换简体中文提示。
### 环境与前置条件
- **适用机型与固件**：已刷入 **Walkman One**（内部版本号 `3.02`）的 Sony `NW-ZX300` / `NW-ZX300A`
  - *说明*：Walkman One 固件默认已在后台启用 root `adbd`，**无需安装 Wampy**；连接电脑后只需在播放器屏幕底部点击**「关闭 USB 大容量存储」**即可直连 ADB。
- **电脑环境**：Windows 10 / 11
- **ADB 与首次驱动绑定**：
  - 若系统已配置全局 `adb` 环境变量可直接使用；否则将 Android `platform-tools` 中的 `adb.exe`、`AdbWinApi.dll`、`AdbWinUsbApi.dll` 放入本工具目录即可。
  - *首次连接驱动提示*：若关闭 USB 大容量存储后仍未识别设备，打开 Windows「设备管理器」，右键带感叹号的 `WALKMAN` / `ADB Interface`，手动更新驱动选择 **Android Device -> Android ADB Interface**（或用 Zadig 为 ADB 接口安装 **WinUSB**）。
### 使用步骤
1. **刷入、跨版本升级或切换选项**：
   - 播放器正常开机扫完曲库后连上电脑，点击屏幕底部的**「关闭 USB 大容量存储」**。
   - 双击 **`1_Apply_TopBar_ModA.bat`**，第 1 步选择顶栏样式（`1`、`2` 或 `3`），第 2 步选择是否开启**曲目序号（`1 / 1984`）居中修复**（`1` 开启 / `2` 关闭）。
   - 首次在原版固件上运行会自动将全部 `HgrmMediaPlayerApp` 主程序变体备份至 `backup\`（请妥善保留以便日后完全还原）；已刷过旧版补丁的机器即使在新文件夹无 `backup\` 也可直接覆盖升级。
2. **一键无损还原原版**：
   - 确认目录内留有首次刷入时生成的 `backup\` 文件夹，关闭 USB 大容量存储后双击 **`2_Restore_Stock_TopBar.bat`**，即可将原版主程序原子写回并重启恢复。
3. **一键导出 `480x800` 无损截图到电脑**：
   - 关闭 USB 大容量存储并**点亮播放器屏幕**停留在目标界面，双击 **`3_Capture_Screenshot.bat`**，截图将自动保存在 `screenshots\` 文件夹并弹出定位。
### 致谢与免责声明
- **致谢**：感谢 [MrWalkman](https://www.mrwalkman.com/) 制作的 Walkman One 固件、[unknown321](https://github.com/unknown321/wampy) 的开源研究，以及 `kai-wu-cortex` 与 `lsq2060373200-tech` 对嵌入式 QML 资源槽位结构的探索。
- **免责声明**：本仓库仅提供补丁脚本、截图脚本与自定义 QML 布局代码，不包含或分发任何索尼官方固件及 Walkman One 二进制文件，与索尼公司无隶属关系。修改 `/system` 分区文件存在一定风险，首次刷入后请妥善保留自动生成的 `backup\` 备份文件夹。
