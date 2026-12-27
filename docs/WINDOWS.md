# Windows x64 构建和复测

**v6.0.0 旧街拾遗**　请先看[本版 Windows 构建、打包校验、连续行走和复测记录](v60/QA.md)。新版包含两种独立存档、东巷和实物调查，开发环境由 [Godot 查找脚本](../tools/find_godot.ps1) 识别。

构建 v6.0.0 时请使用 [Windows 导出脚本](../tools/export_windows.ps1)。脚本先严格导入，再核对待烘焙的材质清单。导出时保留 Vulkan Forward+，关闭编辑器窗口的持续重绘。Windows 版编辑器可用多个工作线程并发编译着色器。本机导出时遇到过堆错误，因此脚本只让当前导出子进程使用其可用的第一个逻辑处理器。这个限制不涉及游戏、导入过程或系统设置。如果需要在其他构建机上复核并发行为，可用 `-ParallelBake`。两种方式都要通过同一套退出码、错误日志和着色器缓存检查。

## 核对 v6.0.0 下载

将 [SHA256SUMS.txt](https://github.com/AureliusWu/Hollow/releases/download/v6.0.0/SHA256SUMS.txt) 和你选的附件放在同一目录。在该目录打开 PowerShell，按原始文件名核对已有下载。以下命令只读本地文件，未下载的其他附件可以略过。校验失败时请重新下载对应附件。

```powershell
$count = 0
foreach ($line in Get-Content -LiteralPath .\SHA256SUMS.txt -ErrorAction Stop) {
    if ($line -notmatch '^([a-f0-9]{64})  (Hollow-6\.0\.0-(?:Windows-x64\.(?:zip|msi)|(?:Preview|Street-Walk)\.mp4))$') {
        throw '请检查校验表的版本和格式'
    }
    $expected = $Matches[1]
    $name = $Matches[2]
    if (Test-Path -LiteralPath $name -PathType Leaf) {
        if ((Get-FileHash -Algorithm SHA256 -LiteralPath $name -ErrorAction Stop).Hash -ne $expected) {
            throw "$name 与校验表不符"
        }
        Write-Output "$name 已核对"
        $count++
    }
}
if (!$count) { throw '当前目录里没有找到对应的下载文件' }
```

校验表自身的摘要列在[本版构建清单](v60/results/build.json)的 `published_files` 中。游戏程序和 MSI 均未签名。

## 归档 · 第一案 3.0.0

以下内容保留当时的包名与存档约定。命令在仓库根目录用 PowerShell 7 运行。构建机使用 [Godot 4.7.2 Standard 与官方导出模板](https://github.com/godotengine/godot-builds/releases/tag/4.7.2-stable)。导出时编辑器和模板使用同一版本。字体已纳入版本控制。用官方模板导出不需要 Python。

## 运行与导出

先把 `$Godot` 和 `$Editor` 换成本机控制台与窗口版 Godot 的绝对路径。图形编辑器的「管理导出模板」可导入同一发行版的 TPZ 文件。

```powershell
$Godot = 'D:\Godot\Godot_v4.7.2-stable_win64_console.exe'
$Editor = 'D:\Godot\Godot_v4.7.2-stable_win64.exe'
& $Godot --headless --editor --path . --import
& $Godot --headless --path . --script res://tests/smoke.gd
& $Godot --headless --path . --fixed-fps 60 --script res://tests/release.gd
& $Godot --headless --path . --fixed-fps 60 --script res://tests/callback.gd
& $Godot --headless --path . --fixed-fps 60 --script res://tests/lines_logic.gd
& $Godot --path . --audio-driver Dummy --fixed-fps 60 --script res://tests/continuity.gd
.\tools\export_windows.ps1 -Godot $Editor
.\tools\package_windows.ps1 -Godot $Godot
```

开发构建沿用 `Game2.exe` 和 `Game2.pck`。打包脚本核对版本并生成引擎组件声明，整理成 `dist/Hollow-3.0.0-Windows-x64/` 和同名 ZIP。发行目录只包含 Hollow.exe、Hollow.pck、使用说明、程序许可、两份字体许可和引擎声明。打包前若发现额外文件，脚本会中止。

## 用 Visual C++ 编译同版模板

仓库包含两份 Windows 预设。默认预设使用官方模板和 `hollow_stock` 特性，限制引擎工作线程为一个，适用于直接下载模板的构建。第二份预设使用 `hollow_msvc` 和项目外单独编译的模板，按设备使用引擎的默认线程数，将可处理低优先级任务的线程比例设为 0.625。普通编辑器与其他平台沿用默认设置。两种预设都用同一份项目资源和 GPU 着色器预编译流程。运行时不需要开发工具。

按 [Godot 的 Windows 编译说明](https://docs.godotengine.org/en/stable/engine_details/development/compiling/compiling_for_windows.html) 准备 Visual Studio C++ x64 工具、Windows SDK 和 Python 3.13。选择仓库以外尚不存在的路径。每次修改游戏时可复用已生成的 `windows-msvc.exe`。

```powershell
.\tools\msvc_template.ps1 -Workspace 'D:\Tools\HollowGodot472' -Jobs 4
.\tools\export_windows.ps1 -Godot $Editor -MsvcTemplate 'D:\Tools\HollowGodot472\windows-msvc.exe'
.\tools\package_windows.ps1 -Godot $Godot
```

- [模板脚本](../tools/msvc_template.ps1) 下载同一发行版的源码压缩包，核查 SHA-256 `A18CE0CCEC3ECC40B0DD6C4F5132CA934E9FB7C2979717940FF32AEE1EB35481`。也可以用 `-SourceArchive` 传入这份压缩包。SCons 4.11.1 安装在临时工作目录内并校验散列值。
- [编译命令](../tools/msvc/compile.ps1) 使用未修改的 4.7.2 源码、静态 C++ 运行库、原生 Vulkan、OpenGL 3 和基于 Direct3D 11 的 ANGLE 兼容路径。使用引擎自带的安装脚本指定的 [ANGLE 静态库 7219](https://github.com/godotengine/godot-angle-static/releases/tag/chromium%2F7219)，只下载 x86_64 MSVC 版本并核验 SHA-256。可用 `-AngleArchive` 指向已下载的 ZIP。没有加入 Direct3D 12。打包时先检查实际程序的 `--version` 并写入引擎声明。
- GitHub Actions 的手动构建有同名 `msvc` 选项。选中时先在 Windows 编译模板，再在 Linux 按相同方式导出。模板本身不能代替编辑器或安装包。

## Vulkan 首启与构建故障

- 资源导入、规则和磁盘检查可以使用 `--headless`。导出本版需要能创建 Vulkan Forward+ 设备，并在预设中启用 [Shader Baker](https://docs.godotengine.org/en/stable/tutorials/performance/pipeline_compilations.html#shader-baker)。在本机仅用无窗口渲染器导出，会缺少核心着色器的预编译内容。Linux 构建任务使用 Xvfb 与 Mesa Vulkan。
- 游戏在运行时才组装大量三维场景。为了让预编译器也能发现这些材质，[材质收集工具](../tools/build_palette.gd) 逐个走访八个场景并提取影响着色器的开关。它把 16 个着色器与 23 种表面设置存入 [export_materials.tscn](../scenes/export_materials.tscn)，其中含两种立体文字的普通与多通道距离场材质。这个空场景从不会加入游戏世界。它不携带用户的显卡缓存或驱动文件。
- 修改着色器或模型表面设置后运行 `godot --headless --path . --fixed-fps 60 --script res://tools/build_palette.gd`。追加 `-- --check` 时只比对当前文件。两次运行应给出同一份清单。预编译减少运行时的源码编译，具体显卡需要的图形管线仍由驱动生成。
- [导出脚本](../tools/export_windows.ps1) 每次构建都使用新目录，检查日志、EXE 版本、PCK 末尾的 Vulkan 缓存索引和复制后的哈希。正常结束才会更新 `build/package`。阶段记录位于 `build/export-logs`，独立产物位于 `build/export-stage`。运行打包脚本前应看到 `WINDOWS_EXPORT_OK`。
- [Godot #125036](https://github.com/godotengine/godot/issues/125036) 记录了官方 Windows 构建并发编译着色器时发生堆损坏的情况。本机见过相同的 `0xC0000374` 退出码，未据此认定每次退出有同一个原因。仅在导出进程出现该退出码且日志没有其他错误时，用新进程再试，最多共三次。解析错误、脚本错误或无可用 Vulkan 设备会直接中止。重复失败时保留日志，使用上面的 Linux 构建任务交叉导出。
- 新建用户目录后立即关闭场景曾出现卡住的样本。日志在管线缓存写到约 6 MiB 时中断。[4.7.2 的写入代码](https://github.com/godotengine/godot/blob/4.7.2-stable/servers/rendering/rendering_device.cpp#L8617-L8677) 在关闭时会等待未完成的后台写入，而写入也需要设备锁。将增量写入间隔从 3 MiB 提高到 128 MiB 后，本机正常退出才写入缓存。仍有一个强制退出样本超时，无法仅凭缓存日志判断原因。这个设置不改变调查自动存档，只影响 GPU 管线缓存。异常断电可能需要重新编译尚未保存的管线。
- [退出时的处理](../scripts/render_exit.gd) 仅用于 Windows MSVC 版 Forward+。退出时先同步渲染请求，再在低优先级队列末尾排一个空任务并等待它返回。这样先前排队的工作已被取走，最终的 GPU 同步仍由引擎完成。实际观察到首次关窗的等待缩短。静态检查无法证明所有驱动都会表现相同。
- 预编译减少了运行时需要处理的工作。它不会替用户预建特定驱动的全部流水线缓存。显卡或驱动不兼容时，解压后可运行 `./Hollow.exe --rendering-method gl_compatibility`。在没有可用原生 OpenGL 驱动的 Windows 机器上可尝试 `./Hollow.exe --rendering-method gl_compatibility --rendering-driver opengl3_angle`。兼容渲染不显示近景背景虚化。

## MSI 安装包

将 [WiX Toolset 3.14.1 的 wix314-binaries.zip](https://github.com/wixtoolset/wix3/releases/tag/wix3141rtm) 解压至独立工具目录。该次构建使用的压缩包 SHA-256 是 `6AC824E1642D6F7277D0ED7EA09411A508F6116BA6FAE0AA5F2C7DAA2FF43D31`。

```powershell
.\tools\build_msi.ps1 -WixBin 'D:\Tools\wix314'
Get-FileHash -Path '.\dist\Hollow-*-Windows-x64.*' -Algorithm SHA256
```

[安装描述](../tools/installer/Hollow.wxs) 为当前用户安装，增加开始菜单入口，存档独立于安装目录。同一用户的旧 MSI 版会升级。需要并排对照两个版本时，选用分别解压的 ZIP。WiX 的 ICE91 提示文件位于当前用户目录，与本包范围一致。EXE 与 MSI 均未签名。

## 复测三种输入路线

在已解压的发行目录运行。测试程序会占用一段时间的窗口与鼠标焦点，请分次执行。关闭标准游戏窗口后再跑自动路线。

```powershell
.\Hollow.exe --resolution 1280x720 --print-fps -- --qa-journey
.\Hollow.exe --resolution 1920x1080 --print-fps -- --qa-case
.\Hollow.exe --rendering-method gl_compatibility --resolution 1280x720 --print-fps -- --qa-case --paper
```

- `--qa-journey` 重走上卷 17 个检查点，包括错误推理、证据互证、取消重开和确认重开。关闭存档写入。
- `--qa-case` 从标题画面按 Enter 开始，到下卷、结案和回信。默认走广播路线，添加 `--paper` 走纸面路线。两条路线各 59 张过程截图，另保留一张标题画面。广播路线先查回铃，副联给吴婶。纸面路线结案后再去试线，副联给陈站长。各自取得 47 条记录。
- 三种模式只接受预设测试参数，经过真实的鼠标视角、移动、物理碰撞、交互和 GUI 事件。路线上不写入玩家坐标或直接授予线索。它们与单独搭建测试场景的逻辑回归分开。
- 输出根目录为 `%APPDATA%\Godot\app_userdata\旧梦乡：广播里的人\qa\`。子目录分别为 `route-3.0.0`、`case-air-3.0.0`、`case-paper-3.0.0`。每条路线的 PNG 与 `journey.json` 在复跑时会更新，下卷会为每次启动使用独立的 `run-*.json`。
- 查看重定向的输出，确认出现 `PLAYER_JOURNEY_OK` 或 `FULL_JOURNEY_OK`，同时检查错误输出。

复测时请让同一桌面上只有一条路线运行。Windows 可能在换焦点时释放按键。测试角色检测到 W 被提前释放后，每段最多重新按下两次。次数、位置和焦点写入 `journey.json` 的 `movement_represses`。有碰撞或 W 正常按住时，仍按原规则判断超时。正常游戏不会代替玩家按键。出现 `blocked_walk` 时保留失败画面、视角、碰撞信息和按键记录。

## 重现首启与提前退出

在有显卡的 Windows 主机上完成导出后运行。脚本为每轮创建新的程序名和用户目录，检查实际运行程序能到达镇口、完成首次行走输入、提前退出并返回 0。它只操作构建副本，不触碰玩家目录，不清除显卡驱动缓存。重复测试同一个 EXE 的启动时间不能代表全新程序名的首次启动。

```powershell
.\tests\windows_startup.ps1 -Runs 3 -Frames 148 -Driver vulkan
.\tests\windows_startup.ps1 -Runs 1 -Frames 148 -Driver opengl3_angle
```

脚本将测试副本、结果和日志写到 `build/windows-startup/HollowQA-*`。测试用户目录使用该次生成的名字，位于 `%APPDATA%\Godot\app_userdata\HollowQA-*`。这些目录仅供测试复核，按文件名区分。此项采用固定时间步，不用于测正常游玩帧率。

## 独立检查

[构建工作流](../.github/workflows/godot.yml) 在 Linux 导入并导出 Windows x64，随后在 Windows 验证文件系统故障、恢复画面、实际 EXE 版本和测试包哈希。手动运行或合入主分支时，还会在临时 Windows runner 安装 MSI、检查快捷方式和文件、无窗口启动标题场景并卸载。

[实渲染工作流](../.github/workflows/visual-capture.yml) 用 X11 和软件 OpenGL 采集场景截图并验证输入路线。软件渲染可以在两次取图之间停画以节省资源。评估帧时请使用 Windows 导出程序持续绘制的统计。

| 检查入口 | 主要内容 |
| --- | --- |
| `smoke.gd`、`title.gd` | 主场景、标题、设置、焦点、宽窄窗口 |
| `capture_studio.gd`、`darkroom.gd` | 六处视线、底片翻面与曝光、灯箱取样和旧档补查 |
| `exhibits.gd` | 二十份原件、照片拖放、窄屏、排序门槛 |
| `fieldcraft.gd`、`passage.gd` | 近看、鼠标调查、视野复原、换场提示、重复按键、切到菜单与隐藏界面 |
| `lines_logic.gd`、`callback.gd`、`post_office.gd` | 九个支线 ID 的全部子集、孔位次序、试线操作、两种交付、写盘失败、键鼠、窄屏和物件可达性 |
| `continuity.gd`、`places.gd` | 证人网格和材质、手势、相机恢复、进门构图、窗灯与结案、车篮与花木、船缆两端和减少动态 |
| `sound.gd` | 曲目、触发、淡入淡出、音量通道。加 `-- --measure-audio` 需真实音频输出驱动 |
| `case01.gd`、`school.gd` | 旧主线、磁带中断、可选交叉核对、原证据 ID |
| `exploration.gd`、`free_roam.gd` | 视线、碰撞、边界恢复、证人构图、相机还原 |
| `player_ux.gd`、`inquiry.gd` | 未见线索保密、5 个推理分支、4 条出示材料追问 |
| `persistence.gd`、`windows_persistence.ps1` | 旧档接续、损坏、写入失败、回滚、重试和实际 EXE 恢复 |
| `release.gd` | 地图、票匣、取证条件、波形校准、互斥结局和可选回信 |
| `player_journey.gd`、`full_journey.gd` | 从玩家按键走完上卷或完整第一案 |

独立运行 `tests/windows_persistence.ps1` 时，`$env:RUNNER_TEMP\godot-windows` 需包含官方编辑器文件，`build/package` 需先导出 EXE 与 PCK。恢复截图和验收哈希保存在 `build/windows-qa`。其他 GDScript 检查从仓库根目录通过 `--script res://tests/<名称>.gd` 启动。窗口截图与连续路线需要可用的图形显示。

## 录制演示

[分镜脚本](../tools/preview.gd) 使用游戏场景、运镜和实际交互界面拍摄 24 个镜头，共 2,088 帧、69.6 秒。小卖部和广播站从走近到问话保留连续运镜。接线选用未核验的试接画面，保留答案与结局。它不读写个人调查。验证连续移动与推理请另跑上面的输入路线。演示使用广播站的《空着的一栏》演奏、雨声和程序拟音，来源见[声音说明](SOUND.md)。

```powershell
.\tools\preview_windows.ps1 -Godot 'D:\Godot\Godot_v4.7.2-stable_win64.exe' -FFmpeg 'D:\Tools\ffmpeg.exe' -Workspace 'D:\HollowPreview'
```

选择全新的输出目录。工具复制游戏资源后只改副本的渲染分辨率，用 Movie Maker 输出 1920×1080、30 帧每秒的中间视频，调用含 libx264 和 AAC 的 FFmpeg 合成 `Hollow-preview.mp4` 并解码验证。保留中间文件、逐镜头 PNG 和日志，便于复核。
