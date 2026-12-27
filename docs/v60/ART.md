# 旧街拾遗 · 物件、印刷与声音

[返回项目](../../README.md)　|　[实机记录](QA.md)　|　[原方案](PLAN-6.0.md)

## 实物和近看

东巷前门朝旧街，后门接向邮政所南墙。修理铺保留同一个三维场景和街上光照，从前后门都能穿过。工作台、工具墙、挂轮、灯、旧车和纸夹共享现场坐标。远处同材质的静态结构分段合批，能转动的部件、衰减灯和有碰撞的物体保留独立节点。修窗记录贴在朝北的墙板上，纸面朝向走廊。它的尺寸、可点位置和画面由同一处坐标控制。

| 实物 | 玩家可检查的细节 | 可重复验证的位置 |
| --- | --- | --- |
| 黑车、前轮及工具 | 上管的月牙磕痕、旧漆和布结，花鼓铜片、档位与两道白线 | 小卖部雨衣旁、修理铺挂轮、近看及 J 手记 |
| 灯具和新布 | 屋里与檐下的高度相同，铜条会遮住向右移后的白结。复原用布有年份标注 | 候船室侧窗的两个观察位，手记中再看 |
| 搪瓷碗 | 蓝边缺口、穿过裂纹的两枚铜钉、底圈旧墨 | 怀声祠外换班架、近看及回访 |

**街景也要保守秘密。** [车身附属件](../../scripts/sets/roadster_marks.gd)随旧车的倾角安装，位置取自车架横管和花鼓。上管用旧帆布、六道斜边与一截松开的布头裹紧。[从侧面看](screens/bike-covered.png)还有布，直至[掀开后](screens/bike-exposed.png)才读得到车号。前轮独立处理。相同机位可以看到[未检验](screens/bike-wrapped.png)、[只看了上管](screens/bike-lifted.png)、[两处均确认](screens/bike-marks.png)的区别。近看窗口的铜片随转轮旋转，街景按照已经辨认的冲印恢复到白线间。静态街景批处理不会把这些道具固化在旧状态。

三只碗共用一份模型。修补过的缺口碗保留七层表面，另两只共用去掉裂纹与补钉的五层网格，阴影也随之重算。[拿起之前](screens/stand.png)可以先辨别，近看时沿补钉向下翻。选择[洗净](screens/washed.png)后缺口碗才倒扣。选择[记录](screens/claims.png)后，在木夹旁能读到两个名字与各自的依据。

[造型脚本](../../tools/v60/props.py) 由本项目专门编写。六份模型从几何体和曲线构造，未接入第三方模型库。沿用已装的 Blender 4.5.18，米制，保留几何法线和投影 UV，导出应用变换的 Y 向上 GLB，灯光、相机与动画在游戏内控制。源工程生成在 `build/atelier60`。项目根目录可重新输出可编辑的 .blend 和游戏资源，重新导出后须重新导入并复核。

```powershell
blender --background --factory-startup --python-exit-code 1 --python tools/v60/props.py
python -X utf8 -B tools/v60/asset_audit.py --verify
```

**源稿复做。** 在另一个空目录中用同版 Blender 从脚本生成六份工程和模型，从 Sound 的两份 WAV 母带重新剪辑，再核对两张原图。15 项中有 13 项与入库文件逐字节相同。搪瓷碗与白布的差异只有同一材质内三角面的写入先后。按完整三元组排序，保留各面的绕序、材质、重复面、法线和 UV 后，15 项均与[基准](../../tools/v60/reference.json)相符。下表列的是实际入库文件的 SHA-256。模型生成前将 Blender 内置文件面板设为相对目录，未写入个人文档路径。

本机另备 `dist/Hollow-6.0.0-Atelier.zip`。它带有可编辑 .blend、两条母带、15 个入库文件、生成与校验脚本、校验清单。执行生成前请另解压到空目录，同名输出会被重写。玩家只需免安装版或安装程序。

镜像场景只绘制用于查证的几何。玻璃面至观察点距离 1 m，外凳 0.5 m，内凳镜像 1.5 m。向右偏移 0.75 m 时，两道射线在玻璃上分别横移 0.25 m、0.45 m。铜条位于后一个位置。正中重合、右移对比、遮灯和换凳重试分别记为独立观察。检查 [窗模型](../../scripts/sets/side_window.gd) 和 [近看控制](../../scripts/ui/street/worktable.gd) 可复算这四个条件。

## 可收放的雨篷

[邮政所借用架旁的铜环](screens/ring.png)控制一面深绿、米色相间的旧帆布。[收起](screens/tucked.png)与[撑开](screens/canopy.png)使用同一个机位。两条导轨长 1.842 米，帆布宽 2.154 米。篷面有 11 道色条和下垂的波浪边。卷轴、下沿、支架和铜环都在[游戏场景](../../scripts/sets/rain_awning.gd)内建模。展收途中可以改方向。篷边的滴水只在展开后出现。减动态时保留两种姿态，省去运动和滴水。切到别的房间再回来，篷布会重新卷起，这是一件随手可以做的事。

站到[雨篷底下](screens/shelter.png)后，落水管的音量由 −8 dB 逐步变到 −15 dB，离开后恢复。位置相同、音频起点相同的两组实测见[混音数据](results/audio.csv)中的 `outside_canvas` 和 `under_canvas`。读周转簿不需要先撑开雨篷。

从怀声祠回头看时，原来天空边缘会在过渡结束前重复采样同一排像素。新版在仰角 0.60 弧度以上平滑压缩采样范围，到 1.06 弧度过渡为天顶颜色，远山与平视时的构图保持原样。[修改前](screens/zenith-before.png) · [修改后](screens/zenith.png)

## 纸张、人物与印刷

票据、铅笔压痕、钉孔、标签、手记和地图由 Godot 以可校对文字和矢量图形绘制。原件对应 [题名、来源与誊本](../../scripts/side_cases/catalog.gd)。2026 年记下的旁注按已知材料更新，2003 年的票据原文保持不变。吴婶与陈站长沿用现场角色、灯光及同一套衣物，出示材料时调整手势与视线。没有新增真人肖像或需要对口型的声音。

两张新增图片由本项目使用 OpenAI 图像生成工具制作。以原始 PNG 导入，直接用作墙绘与照相馆内的虚构家庭照，文字、相框和两份背书在引擎内另画。原图都是 1536 × 1024。运行时墙绘保留原尺寸，合影按双份小相片的显示面积导入为 768 × 512，两者均有 mipmap。画面属于游戏专用素材，项目未额外授予独立素材包授权。既有美术、字体、音轨和引擎组件沿用原来的声明，见[项目许可说明](../../README.md)及[中文字体来源](../../assets/fonts/README.md)。

<details>
<summary>东巷修车墙绘 · 最终生成提示词</summary>

```text
Use case: historical-scene
Asset type: front-on albedo texture for a single stretch of an exterior wall in a realistic low-key 3D detective game.
Make a weathered hand-painted bicycle repair trade mural on a faded warm gray limewash wall of an old alley in a southern Chinese riverside town around 2003. Landscape 3:2. The image fills exactly one flat rectangular surface seen at a true right angle, a texture scan without perspective. The central subject is a carefully drawn side silhouette of a traditional black heavy roadster bicycle with diamond frame, sprung seat, full fenders, rear carrier, wire spokes and a small rectangular front basket. Mural is a simple sign painter’s weathered stencil, mostly flaked charcoal blue paint, with faded brick-red wheel rims and an old pale ochre disc behind the bicycle. The left and right walls of this texture are quiet edges of stained gray plaster that mottle into slightly cooler gray-green. Weathered hairline cracks, small missing patches that reveal old red brick mostly at bottom, rain stains descending from top, dark moss at bottom. Clearly flat pigment on the wall. Muted, realistic with restrained colour and even cloudy daylight. No text, lettering, words, arrows, logos, border, watermark, people, frames, paving, corners, sky, lamps, architectural openings, actual 3D bicycle, directional light or cast shadow.
```

</details>

<details>
<summary>红星照相馆的双份加印 · 最终生成提示词</summary>

```text
Use case: historical-scene
Asset type: one fictional domestic photograph, texture for two identical prints in a 3D narrative game set in a riverside town in south China.
Primary request: Make an authentic, very ordinary, warmly human family studio portrait from around 2002. Exactly three fully clothed Chinese adults. Centre seated elderly man in faded grey work jacket with silver hair and a mild amused smile. Behind him just to each side are his two adult children in their thirties, daughter in a plain oxblood cardigan with one hand resting on her father's shoulder and son in a dark teal cotton shirt with his hand on the other shoulder. The son blinked at the shutter and both his eyes are visibly closed, daughter and father look into camera. Faces stay distinct.
Composition: horizontal 3:2 medium close, complete heads, chest up, each face clear enough to read in a small frame. Backdrop is a modest local studio's softly painted misty Jiangnan river landscape. Modest light, slightly warm faded cream and muted green print tones, analog silver-halide film grain, restrained family-album realism. Fill canvas edge-to-edge with the photograph itself. No frame, border, text, watermark, typography, date, logo, modern device or decorative overlay.
```

</details>

## 声音和静音信息

- Sound 为本次制作原创短乐《空座》。许宁的座位图或布签处理写盘成功后播放一次，时长 12.8 秒。也可在标题的配乐试听中选听。其余曲目沿用[已有说明](../SOUND.md)。
- Sound 另生成一条 19.5 秒拟音素材，经[剪辑脚本](../../tools/v60/sound_cut.py)去直流、切段、淡入淡出和调整峰值。保留 48 kHz、16 位 PCM，音乐双声道，物件音单声道，经游戏中的三维音源播放。
- 车轮棘响逐次放慢，抽屉开合、灯罩开关、布料摩擦、搪瓷碰木与长凳承重随相应动作触发。落水口复用原有的室外雨声，按距离衰减。停在手记里时停止排队的棘响和局部落水声，离开房间清除尾音。字幕、誊本、刻印和亮暗形状可独立完成查证。
- 原方案另提的《过门》未获 Sound 生成，未纳入本版。穿堂时保留雨声、可见转轮和渐慢棘响。没有添加其他代用曲目。
- 原始素材仅留在本机工作区。复核原件后可按脚本目录约定重新切片。现有游戏资源已经可直接使用，运行和导出不依赖原始录音、Blender 或 NumPy。

| Sound 原始文件 | SHA-256 |
| --- | --- |
| 空座 | `ffc01ef12ebe21a4d65da69f5ada2683e5a443f0166da33b389ce797d63bed97` |
| 街坊拟音 | `c43d605680eb58a79c13f0c8a0028f464cf0038775108d10d2b882fe5c94016f` |

## 交付资源清单

脚本检查 6 个 GLB、2 张 PNG 和 7 条 WAV 的结构、尺寸或采样及散列。模型数值是三角面数与轴向包围盒。声音峰值按满刻度 1 计。

| 文件 | 规格 | SHA-256 |
| --- | --- | --- |
| EnamelBowl.glb | 17,064 triangles, 0.230 × 0.094 × 0.231 m | 24fed245277a7c6075bafd12b995933a720dedd4367b4a0c2af4c70cb4a8929b |
| HandTools.glb | 3,320 triangles, 0.940 × 0.174 × 0.301 m | a8e9b98251c0f35727261bad5fc436ff5750a42050546a11564814c0c9f39c08 |
| LampCover.glb | 756 triangles, 0.346 × 0.072 × 0.265 m | eac86092f70fc6bb050e30752e74f5d1ff9679ff9a056d6f1d972ca8e0d11ab4 |
| NewLinen.glb | 1,624 triangles, 0.173 × 0.195 × 0.036 m | 215ce566f42b4d53056f25e50901502a89e97e106862967a6d0de44dba20a8f2 |
| PostWheel.glb | 14,420 triangles, 0.730 × 0.730 × 0.172 m | 34679f8900f4c405325cbe540ce3cdb7b56390ca3746200de740f79ff632af78 |
| SwitchShade.glb | 5,580 triangles, 0.342 × 0.294 × 0.342 m | 414fb0191f3335b981f74bed85905a34b12584a21b3b7abbee1cddd3d75d4192 |
| family.png | 1536 × 1024 | 2e7bf9c24faeebff5e8814c4f20bd63daeebf59751d575503e36d7baa47d0488 |
| mural.png | 1536 × 1024 | c1a3ff71b40811110cbe745847b2d8b1b701513059656841557d07945224efc8 |
| chime.wav | 1.422 s, 1 ch, 0.501 peak | 0db2a7210273b11712c9545a904390ff16bfc7f7d3a810d6a76cfc071deccd7b |
| click.wav | 0.178 s, 1 ch, 0.501 peak | 8842562cc81cf679aff3b3fd4ef33deb099ff14c58102420000d25057ba91620 |
| cover.wav | 1.000 s, 1 ch, 0.501 peak | f676ef50446c4c184297ea07bca4b5ed7ff2c696c1ca63deee5d61b7ccd6b130 |
| empty_bench.wav | 12.800 s, 2 ch, 0.708 peak | acfbb9ef4b95bd671a5ff59a7453e19ebdb24b166fff4edd33c9923ac9cb526d |
| hinge.wav | 0.769 s, 1 ch, 0.501 peak | e354e8bb3e2a17441eaba33e33fb5a8be5234b6c4bf18641424551a2c509094c |
| linen.wav | 0.773 s, 1 ch, 0.501 peak | 5a534bd9cad1f24fd0ed53b3aff49e3ac25931faf2671d05f387a6775edafcec |
| seat.wav | 0.790 s, 1 ch, 0.501 peak | 0af37a6c06bc23f0152bcb88e82bec60118596821d9eb00a45076bc919176209 |
