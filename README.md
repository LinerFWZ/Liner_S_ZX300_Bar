# Liner_S_ZX300_Bar
UI Layout & Lyrics Overlay Enhancement Suite for **Sony Walkman NW-ZX300 / NW-ZX300A** running **Walkman One v3.02** firmware.
适用于刷入 **Walkman One v3.02** 固件的 **Sony Walkman NW-ZX300 / NW-ZX300A** 顶栏排版修复、曲目序号居中、**淡化封面叠加歌词**及无损截图工具包。
---

## Preview / 效果预览

![Comparison](images/compare.png)
![Comparison](images/compare2.png)
![Comparison](images/compare3.png)
![Comparison](images/compare4.png)

---
## Features / 功能特性
1. **Top Bar Layout Fix (2 Styles) / 顶栏图标排版修复（双方案可选）**
   - **Clean Single-Row (28px)**: Hides the top volume bar and centers status icons cleanly without clipping or overlap. / **简洁单行方案（28px）**：隐藏顶栏音量进度条，解决 Walkman One 在 ZX300 屏幕上顶栏图标错位与拥挤问题。
   - **Keep Volume Bar (38px)**: Retains the compact top volume bar while dynamically aligning status icons. / **保留音量条方案（38px）**：保留紧凑音量条并动态避让居中状态图标。
2. **Track Counter (/) Centering Fix / 播放页曲目序号居中修复**
   - Fixes horizontal offset of the track counter (current / total) in standard playback and Language Study A-B repeat views. / 修复标准播放页与语言学习模式下曲目序号斜杠的偏移问题。
3. **Album Cover Lyrics Overlay (2 Dimming Levels) / 歌词叠加在淡化专辑封面上（两档透明度可选）**
   - Replaces the stock opaque 568px lyrics popup window with an integrated 400x400 album-cover overlay so song metadata, Hi-Res badges, and the bottom scrub bar are never blocked - and remain **directly touchable** while lyrics scroll. / 将原厂遮挡大半屏幕的不透明歌词弹窗改造为精准贴合 400x400 专辑封面的半透明叠加层，不遮挡下方曲目信息与进度条，且显示歌词时**仍可直接拖动进度条与操作底部控件**。
   - **50% Light Fade (#80000000)**: Preserves richer album artwork colors and detail. / **50% 轻度淡化**：保留更多封面色彩与插画细节。
   - **70% Deep Dim (#B3000000)**: Higher text contrast for bright or pure-white covers. / **70% 深度暗化**：高对比度，遇到纯白或浅色封面依然清晰易读。
4. **Backupless Direct Overwrite & 1-Click Restore / 支持免备份直接切换方案与一键还原**
   - Automatically backs up untouched stock binaries on first run and supports switching options directly at any time. / 首次运行自动备份原厂主程序；即使跨电脑无本地备份也可直接切换顶栏或歌词淡化档位。
5. **Screenshot / 截图**
   - 3_Capture_Screenshot.bat auto-detects your Walkman serial (ignoring connected Android phones) and decodes 480x800 32bpp native BGRA framebuffers into PNGs. / 自动识别 ZX300 序列号（不会误触同时连接电脑的安卓手机），导出色彩准确的 480x800 PNG 截图。
---
## Requirements / 环境要求
- **Device**: Sony NW-ZX300 or NW-ZX300A running **Walkman One v3.02** firmware.
- **OS**: Windows 10 / 11 (uses built-in PowerShell 5.1 & .NET Framework - no Python or extra runtime needed).
- **ADB**: db.exe available in system PATH or placed inside platform-tools\ next to the scripts.
---
## Usage / 使用步骤
1. Connect NW-ZX300 / ZX300A to your PC via USB and tap **[Turn off USB mass storage]** on the Walkman screen.
   将 ZX300 连接电脑，并在播放器屏幕上点击关闭「USB 大容量存储」。
2. Double-click **1_Apply_TopBar_ModA.bat**, then pick your preferred Top Bar style, Track Counter centering, and Cover Lyrics dimming level (50% / 70% / Stock). The player will reboot automatically when finished.
   双击运行 **1_Apply_TopBar_ModA.bat**，按提示依次选择顶栏方案、曲目序号居中以及封面叠加歌词淡化档位（50% / 70% / 保持原厂），完成后机器将自动重启生效。
3. To revert completely to stock UI, double-click **2_Restore_Stock_TopBar.bat**.
   如需恢复原厂界面，双击 **2_Restore_Stock_TopBar.bat** 即可一键还原。
4. To capture screenshots, double-click **3_Capture_Screenshot.bat** (saved to screenshots\).
   如需截图，双击 **3_Capture_Screenshot.bat**（保存在 screenshots\ 目录）。
---
## Disclaimer / 免责声明
- Walkman One firmware is created by **MrWalkman**. This repository contains **zero** proprietary Sony binaries - all patches are dynamically applied in-place on your own device's executable via QML resource recompression and Adler-32 / SHA-256 verification.
- 本项目不包含任何索尼受版权保护的二进制主程序文件，所有界面修改均在用户本地通过 QML 槽位重压缩与多重校验动态完成。刷机有风险，请确保电量充足并在操作过程中保持数据线连接稳定。