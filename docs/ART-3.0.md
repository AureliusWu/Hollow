# 人物与场景制作记录

## 角色怎么从原画走进房间

原画中最醒目的并非衣服的颜色。胸前的一支笔，镜架的位置，眼皮与颧骨之间的阴影，吴婶右脸上的痣，都是跨镜头辨认一个人的依据。3.0 把这些特征放进游戏里同一具会转身的模型。调查时能绕到人物背后，按 E 时视角沿可通行方向靠近，退出时恢复相机父节点、位置、视角和景深。人物档案才会翻到当初的画。

| 制作环节 | 具体数据与实现 |
| --- | --- |
| 人体 | 仅采用 [MPFB 上游资料](https://github.com/makehumancommunity/mpfb2/tree/232321450cb8f1090efb30dd70465c6749dc94d6/src/mpfb/data) 的核心网格、顶点分组、形态差量和权重。依据 [MakeHuman Community 关于核心资产的说明](https://static.makehumancommunity.org/mpfb/faq/build_other_chargen.html) 使用 CC0 数据。未复制插件程序。两位都是虚构人物 |
| 面部 | 用眉眼、鼻翼、唇线、下巴作为正面纵向坐标的参照。第二组 UV 记录正面与侧面的过渡权重和眼鼻唇凹处的遮蔽。耳后与颈部使用单独的投影。嘴角用两种曲率校正，避免把脸颊退向侧面的部分也算入口腔阴影。虹膜、镜片、镜腿和发束有独立的三维表面 |
| 衣料 | 用轮廓截面、曲线和布片做翻领、袖口、围裙、肩带、缝线、裤脚和鞋。围裙带按每条布边沿肩部截面计算高度，后背交叉，腰带上打结。衬衣沿颈部弧面向里翻折。手、腕和露出的前臂使用同一张连续表面，手指按各指节的权重收拢。皮肤和指甲共用着色器，第二组 UV 记录每根手指的关节位置、甲床边缘和手背范围。手里的是进货簿和设备检修本，桌面另有可调查的赊账簿与值班日志。不同衣物从同一块纹理图集中取样 |
| 光照 | 角色接受场景灯光。广播站降低台面，在侧墙开雨窗，补一盏活动臂台灯，话筒固定在机台边。小卖部有成排印刷纸包、玻璃罐、糖块和窗帘。静物不遮调查位置 |
| 表演 | 每人有头、双眼、上身、下身几个独立节点。脸上有 Blink、Speak、Doubt 三个形变键。手臂另有 Hold、Offer 两个形变，用同一个肘部支点带动装订本和封面字。根据台词长度与措辞驱动呼吸、眼神、下颌、眉毛和抬手。没有逐音素口型或完整身体骨骼动画 |
| 预算 | Blender 导出前陈站长 176,946 个三角面，吴婶 181,998 个。两份 GLB 分别约 5.51 MB 和 5.58 MB。每个房间只实例化一位证人。两份 GLB 分开保存，共用着色器与衣料。当前未使用动态细节等级，适合桌面端近看，低端显卡要另测 |
| 画面选项 | 现场近景和半身两档。Forward+ 标准或精细画质启用远景虚化。兼容模式和流畅档保留清晰背景。窄窗口将选项移到下方。可关闭相机移动 |

## 细节怎么服务调查

- **构图。** 进入小卖部和广播站时，镜头向证人一侧略转，第一眼能看见人和柜台。问话镜头选择无障碍的机位，以眼睛所在的高度和面板实际宽度取景。持本的手跟着呼吸起落，退出或切换地点时终止镜头动画。
- **生活痕迹。** 吴婶衣服下穿针织衫，右脸有痣，头发挽向后方的发髻。陈站长的银灰鬓发、镜托、墨水笔和前倾姿态与录放机边的工作灯放在同一画面。杂货包装、铜牌和邮政所登记纸有手工排版的中文。
- **旧街。** 二楼的木框和横档为实体。窗帘的褶子与内墙的灯光用两层不同深度的视差近似。街角和楼上共 16 扇窗，灯光随案情改变。藤蔓和盆栽以叶脉为轴生成弧面，重返旧街复用同一份网格。自行车的网篮、挡泥板、链条、脚蹬、撑脚和车条组成一组实例。车轮未做可骑行动画。
- **旧祠与小学。** 教室后墙用两张蜡笔画把西埠渡船、雨衣和喇叭放在孩子的视角里，书桌上有拆开的蜡笔。祠堂的双鹤、荷鲤图案镶在有实体包边的木格上。盘香使用一次生成、四处共用的螺旋网格。两幅金漆图案是平面贴图。
- **河埠。** [木渡船](../scripts/sets/launch.gd) 以横截面放样成形，甲板和舷侧按同一条弧线生成。轮胎依船舷切线放置。缆绳一端留在码头，另一端随船身起伏。[对岸房屋](../scripts/sets/bank.gd) 按材质批量绘制。[水面](../assets/shaders/river.gdshader) 在船体坐标内近似窗灯投影，考虑视角与多重波纹。它没有模拟流体或光线追踪，船只不能登乘。减少动态时停用摇摆和波浪变化。
- **线务间。** 打孔机、试验台、灯、插孔与接线有场景实体，较复杂的操作在放大的专用界面完成。操作中能看到三维插头变化，取证后能再访。交出副联后，柜边或控制台会留下相应的实物。

## 启动画面

[启动图](../assets/opening/broadcast.png) 直接来自游戏的桌面静物场景。它用三维录放机、盒带、卷宗和铅笔，保留柜台工作灯与窗边冷光。左侧字标沿用游戏标题。图像在程序准备场景期间显示，不增加强制等待。若要复拍，用支持 Vulkan 的编辑器执行 `godot --path . --audio-driver Dummy --resolution 1920x1080 --script res://tools/boot_plate.gd`，检查 `build/boot-frame.png` 后再替换。首次进入和走进不同房间时会显示另一张带磁带标记的短提示。提示只等实际换场，不显示虚构的百分比。

## 再制作

项目内已包含 `assets/actors/*.glb`、`assets/atelier` 及材质。运行游戏无需外部工具。需要修改模型时，用 [Blender 4.5 LTS](https://download.blender.org/release/Blender4.5/) 打开工作副本。面部的形变可直接编辑。按 F12 拍摄工作室肖像。Blender 材质是便于编辑的近似预览。游戏内效果以 `scripts/people/palette.gd` 和实机画面为准。

重建使用 Windows 版 Blender 4.5.18 和上述 MPFB 快照，解压数据到项目外。以下命令从项目根目录执行，两个示例路径可替换。它会重新生成 GLB。已有手工修改时先保存副本。

```powershell
$env:MPFB_DATA = 'D:\ModelSources\mpfb2\src\mpfb\data'
$env:ACTOR_OUTPUT = Join-Path (Get-Location) 'build\actors'
& 'D:\Blender\blender.exe' -b --factory-startup --python-exit-code 1 --python tools/people/build.py
& 'D:\Blender\blender.exe' -b --factory-startup --disable-autoexec --python-exit-code 1 --python tools/people/inspect_actors.py
& 'D:\Blender\blender.exe' -b 'build\actors\chen.blend' --disable-autoexec --python-exit-code 1 --python tools/people/topology.py
godot --headless --editor --path . --import
godot --path . --audio-driver Dummy --resolution 1024x720 --script res://tools/cast_review.gd
godot --path . --audio-driver Dummy --script res://tools/cast_review.gd -- --turntable
godot --path . --audio-driver Dummy --script res://tools/portrait_pages.gd
godot --path . --audio-driver Dummy --script res://tests/continuity.gd
```

- [模型脚本](../tools/people) 用 Blender 自带的 Python 与 NumPy。相机和灯光只在导出游戏网格后加入 .blend，原始数据无需分发。修改生成器可重复构建。手改 .blend 后需沿用导出前的节点名、材质名和两套 UV，并另行导出。
- [模型复核脚本](../tools/people/inspect_actors.py) 在新进程里重新打开两份工作文件，检查内嵌贴图、网格、形变和两手的连通性。手臂网格每只手只有一道位于袖中的开口。两组手势各自只影响一只手。脚本在模型目录写入 `inspection.json`，仍要通过实机复拍查看弯腕和领口的表现。
- [线框检查脚本](../tools/people/topology.py) 在打开的 Blender 文件里临时显示三角面，输出同目录下的 `chen-topology.png` 或 `wu-topology.png`。它不会改写模型文件。工作室画面与线框取景相同，便于观察眼睑、嘴角和衣领。
- [全部参考图、提示词和图像摘要](art/v3-prompts.json) 记录 OpenAI 内置图像工具生成的素材。角色正面、侧面以项目已有的两幅插画为参考。另有服装、包装、线务和装饰四张分区图。包装图四格分别用于橘子糖、薄荷糖、山楂片和饼干。游戏运行时在网格上取样。
- `build/cast` 输出两位角色的正面、侧转、侧面、闭眼、全身、背面、半身、手势与封面细节。加 `--turntable` 时在 `build/turntable` 分别输出每人的全身与脸部，每圈 36 张，共 144 张 WebP。`build/sketches` 对照 4 张宽窄屏人物档案。`build/continuity` 输出两处现场从走近到退出的截图。`tests/places.gd` 输出两种窗口的进门构图与小学、祠堂、河埠的检查画面。以上都是直接渲染结果。
