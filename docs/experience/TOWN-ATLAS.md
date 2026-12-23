# 怀声镇立体构图：如何复现与解释

第一章「广播里的人」是**一条连续旧街、七个切区加载的内部空间**。本册不是整镇无缝地图；建筑远景和可玩区域须分开解释，不能把内容未实现的住宅、卫生院或第二章当成现有地点。

## 复拍（Windows）
在候选工作区根目录，使用项目已验证的 Godot 4.7.2 Standard。不要加 `--headless`；工具在没有真实图形设备时直接失败。

```powershell
$env:APPDATA=Join-Path $env:TEMP 'HollowTownAtlas-1222-4\profile'
New-Item -ItemType Directory -Force $env:APPDATA | Out-Null
$exe="$env:LOCALAPPDATA\Programs\Godot\4.7.2-Standard\Godot_v4.7.2-stable_win64_console.exe"
& $exe --path . --rendering-method gl_compatibility --resolution 320x180 --audio-driver Dummy --max-fps 60 --script res://tools/town_atlas/capture.gd
if ($LASTEXITCODE -ne 0) { throw "Capture failed" }
& .\tools\town_atlas\compose.ps1
```

320×180 是主窗口，实际采样来自独立的 **1920×1200** SubViewport。脚本只调用与游戏相同的 `World.build_zone` 和 `Atmosphere.setup/adjust`，不启动游戏进度管理器，不改变原存档。输出目录 `build/town-atlas/` 包括：

- `old-street-west-play-light.png`：普通未闹鬼时段的游戏日光、雾、现有天空，使用玩家不可抵达的正交相机；不是第一人称游玩截图。无 HUD。
- `old-street-west.png / old-street-east.png`：两侧固定人工视点、游戏原光，只取消远雾以明确外廓。
- `survey-west.png / survey-east.png`：相同几何与材质，另用中性实体背景、提高环境光、改变主光以核验构图。不能用此版本代表游戏内的色调和氛围。相机西侧 (-49,69.8,20)，东侧 (52,74.8,-35)，都看向 (0,1.8,-10)，垂直正交视野 92 米。
- 七张 `interior-*.png`：固定透视相机，72° FOV，保留每区原灯光、雾和完整几何，不拆顶。它们不是室内的工程透视图、实测户型或场景无缝拼接。
- 中文总览海报把7个运行时 `enter_*` 热点投影到图中，虚线只连接碰撞范围 x=±14, z=-40…27 四角；仅表示范围，不保证矩形每一处均可站立。7/7 均有可进入的独立区。25栋远景宅壳不是25个额外地点。中文七室索引不改纵横比。
- `camera.json` 保留设备、渲染方式、每个镜头实际坐标、投影方式、雾效和像素坐标，以及最终候选可见的新增实物/门牌节点。完整原图可直接打开，海报不另画建筑或装饰。开放街景只是第一章当前实现，未代表整作完工。
- 小地图：7真实入口不变，在站到闭店卷闸、三排普通住宅或封闭路端时给出局部状态；未走近时不透露线索、不扩大目标半径，不把修理铺标成可进入。实际座具与指南独立实现。专项 `tests/experience_frontage_map.gd`；通用与附案回归 `tests/v5_minimap.gd`。

## 本地阅读与官方依据

- 既有调研《02_Godot三维场景与性能》《04_AI美术与模组资产流程》：入口、地标、材质和物理碰撞分开验收；按场景本身生成的3D画面检视，不拿CG或图像生成替代开发实况。
- [Godot Camera3D](https://docs.godotengine.org/en/stable/classes/class_camera3d.html)：正交镜头与 `unproject_position()` 将真实门点转换成画幅坐标。
- [Godot SubViewport](https://docs.godotengine.org/en/stable/classes/class_subviewport.html)：独立渲染尺寸与更新策略，捕捉实际GPU帧。
- 几何和相机原始资料均为本项目；未借用外部图片。
