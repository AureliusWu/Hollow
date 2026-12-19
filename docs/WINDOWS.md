# Windows x64 构建和复测

本页适用于第一案 2.0.0。命令在仓库根目录用 PowerShell 7 运行。构建机使用 [Godot 4.7.2 Standard 与官方导出模板](https://github.com/godotengine/godot-builds/releases/tag/4.7.2-stable)。编辑器和模板使用同一版本。字体已纳入版本控制，正常构建不运行 Python。

## 运行与导出

先把 `$Godot` 换成本机 Godot 控制台程序的绝对路径。图形编辑器的「管理导出模板」可导入同一发行版的 TPZ 文件。

```powershell
$Godot = 'D:\Godot\Godot_v4.7.2-stable_win64_console.exe'
& $Godot --headless --editor --path . --import
& $Godot --headless --path . --script res://tests/smoke.gd
& $Godot --headless --path . --fixed-fps 60 --script res://tests/release.gd
New-Item -ItemType Directory -Path .\build\package -Force | Out-Null
& $Godot --headless --path . --export-release "Windows Desktop" build/package/Game2.exe
.\tools\package_windows.ps1 -Godot $Godot
```

开发构建沿用 `Game2.exe` 和 `Game2.pck`。打包脚本核对版本并生成引擎组件声明，整理成 `dist/Hollow-2.0.0-Windows-x64/` 和同名 ZIP。发行目录只包含 Hollow.exe、Hollow.pck、使用说明、程序许可、两份字体许可和引擎声明。打包前若发现额外文件，脚本会中止。

## MSI 安装包

将 [WiX Toolset 3.14.1 的 wix314-binaries.zip](https://github.com/wixtoolset/wix3/releases/tag/wix3141rtm) 解压至独立工具目录。该次构建使用的压缩包 SHA-256 是 `6AC824E1642D6F7277D0ED7EA09411A508F6116BA6FAE0AA5F2C7DAA2FF43D31`。

```powershell
.\tools\build_msi.ps1 -WixBin 'D:\Tools\wix314'
Get-FileHash -Path '.\dist\Hollow-*-Windows-x64.*' -Algorithm SHA256
```

[安装描述](../tools/installer/Hollow.wxs) 为当前用户安装，只增加开始菜单入口，不写入存档目录。WiX 的 ICE91 提示文件位于当前用户目录，与本包范围一致。EXE 与 MSI 均未签名。

## 复测三种输入路线

在已解压的发行目录运行。测试程序会占用一段时间的窗口与鼠标焦点，请分次执行。关闭标准游戏窗口后再跑自动路线。

```powershell
.\Hollow.exe --resolution 1280x720 --print-fps -- --qa-journey
.\Hollow.exe --resolution 1920x1080 --print-fps -- --qa-case
.\Hollow.exe --rendering-method gl_compatibility --resolution 1280x720 --print-fps -- --qa-case --paper
```

- `--qa-journey` 重走上卷 17 个检查点，包括错误推理、证据互证、取消重开和确认重开。关闭存档写入。
- `--qa-case` 从标题画面按 Enter 开始，到下卷、结案和回信。默认走广播路线，添加 `--paper` 走纸面路线。两条路线各 47 张过程截图，另外保留一张标题画面。
- 三种模式只接受预设测试参数，经过真实的鼠标视角、移动、物理碰撞、交互和 GUI 事件。路线上不写入玩家坐标或直接授予线索。它们与单独搭建测试场景的逻辑回归分开。
- 输出根目录为 `%APPDATA%\Godot\app_userdata\旧梦乡：广播里的人\qa\`。子目录分别为 `route-2.0.0`、`case-air-2.0.0`、`case-paper-2.0.0`。每条路线的 PNG 与 `journey.json` 在复跑时会更新，下卷会为每次启动使用独立的 `run-*.json`。
- 查看重定向的输出，确认出现 `PLAYER_JOURNEY_OK` 或 `FULL_JOURNEY_OK`，同时检查错误输出。

切换焦点会让操作系统释放当前按键。复测时请让同一桌面上只有一条路线运行。若出现 `blocked_walk`，查看失败画面、视角、碰撞信息和最后的键盘状态，复跑同一构建。保留失败日志。

## 独立检查

[构建工作流](../.github/workflows/godot.yml) 在 Linux 导入并导出 Windows x64，随后在 Windows 验证文件系统故障、恢复画面、实际 EXE 版本和测试包哈希。手动运行或合入主分支时，还会在临时 Windows runner 安装 MSI、检查快捷方式和文件、无窗口启动标题场景并卸载。

[实渲染工作流](../.github/workflows/visual-capture.yml) 用 X11 和软件 OpenGL 采集场景截图并验证输入路线。软件渲染可以在两次取图之间停画以节省资源。评估帧时请使用 Windows 导出程序持续绘制的统计。

| 检查入口 | 主要内容 |
| --- | --- |
| `smoke.gd`、`title.gd` | 主场景、标题、设置、焦点、宽窄窗口 |
| `capture_studio.gd`、`darkroom.gd` | 六处视线、底片翻面与曝光、灯箱取样和旧档补查 |
| `exhibits.gd` | 十六份原件、照片拖放、窄屏、排序门槛 |
| `fieldcraft.gd` | 近看、鼠标调查、视野复原和隐藏界面 |
| `sound.gd` | 曲目、触发、淡入淡出、音量通道。加 `-- --measure-audio` 需真实音频输出驱动 |
| `case01.gd`、`school.gd` | 旧主线、磁带中断、可选交叉核对、原证据 ID |
| `exploration.gd`、`free_roam.gd` | 视线、碰撞、边界恢复、证人构图、相机还原 |
| `player_ux.gd`、`inquiry.gd` | 未见线索保密、5 个推理分支、4 条出示材料追问 |
| `persistence.gd`、`windows_persistence.ps1` | 旧档接续、损坏、写入失败、回滚、重试和实际 EXE 恢复 |
| `release.gd` | 地图、票匣、取证条件、波形校准、互斥结局和可选回信 |
| `player_journey.gd`、`full_journey.gd` | 从玩家按键走完上卷或完整第一案 |

独立运行 `tests/windows_persistence.ps1` 时，`$env:RUNNER_TEMP\godot-windows` 需包含官方编辑器文件，`build/package` 需先导出 EXE 与 PCK。恢复截图和验收哈希保存在 `build/windows-qa`。其他 GDScript 检查从仓库根目录通过 `--script res://tests/<名称>.gd` 启动。窗口截图与连续路线需要可用的图形显示。

## 录制演示

[分镜脚本](../tools/preview.gd) 使用游戏场景、运镜和实际交互界面拍摄 18 个镜头。它不读写个人调查。验证连续移动与推理请另跑上面的输入路线。演示使用标题页的《茉莉花》演奏和程序拟音，来源见[声音说明](SOUND.md)。

```powershell
.\tools\preview_windows.ps1 -Godot 'D:\Godot\Godot_v4.7.2-stable_win64.exe' -FFmpeg 'D:\Tools\ffmpeg.exe' -Workspace 'D:\HollowPreview'
```

选择全新的输出目录。工具复制游戏资源后只改副本的渲染分辨率，用 Movie Maker 输出 1920×1080、30 帧每秒的中间视频，调用含 libx264 和 AAC 的 FFmpeg 合成 `Hollow-preview.mp4` 并解码验证。保留中间文件和日志，便于复核。
