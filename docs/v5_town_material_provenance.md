# v5.0 原生生成材质台账｜灰泥、暗朱漆
两张图使用同一版美术方向、分别由 ChatGPT 原生图像生成，不是下载的扫描材质；未输入第三方图片、未调用外部付费生成。生成图是底色，不是场景立绘、PBR 扫描包或法线贴图。并不据此声称独占版权或 CC0。

|资产|母本 PNG 1254² SHA-256|运行 WebP 768²（字节 / SHA-256）|
|---|---|---|
|town_limewash_albedo|3c536d034db4d42d280aa84daca7e2ae1662194bda8d86012c04c54ae2b29722|83,416 / 905d688e6cf59e91203c8bb349c5bb43cb0a2c0a28a9b0efe487d3f7e6d69798|
|shrine_lacquer_albedo|015a64f1c09c4d428e4f213eba505b7d2129738420ddcca9dab6baee47c1c32f|13,052 / 2ce0ad14ec74e2b1d9c6110e44d3648abc26674cb1aa6f98be5ddc1e8cc85267|

## 接入范围与渲染约定
- 引擎：Godot 4.7.2，Compatibility。标准材质实际调用在 scripts/radio_finishes.gd 的 get_finish()。两个运行文件在 assets/surfaces/。墙的中值 sRGB (173,171,156)，颜料中值 (145,73,58)。没有大尺度阴影或假裂缝；积水反射、灯光和檐下阴影不在底图里。
- 旧街、学校、祠内外等经本库请求 plaster 的墙面共用灰泥，按原场景 tint 保留用色，1.5 m/次世界坐标三平面投射；粗糙度 0.90、非金属。旧 lime.png 仍用于混凝土，旧邮电所的彩漆墙裙仍独立。不宣称所有青灰色几何均换图。
- shrine_lacquer 只用于怀声祠门扇、立柱、横枋；构件传白色调制防止重复染深。1.0 m/次局部三平面投射，纵向细木纹，粗糙度 0.71、非金属；普通桌椅与家具保留旧樟木图。
- 两张底图均按 sRGB；无虚构的同源法线/粗糙图。启用线性 mipmap 及双轴平铺。母本保留在游戏导入目录外，避免膨胀导出包。
- 处理：原母本方图→调整到 1152²→沿两轴做 128px 对边余弦叠接→1024² 周期底图→Lanczos 缩到 768²→WebP quality 84。4×4 重复预览实际检查：无显眼边界；墙皮有自然的细砂和水洗斑驳；木漆远看整体安静。解码后边界相邻像素 RGB 平均绝对差（X/Y，0–255）：墙 6.29/6.55、漆 1.67/1.44。不是四边像素完全相等的声称。以上仅为贴图静态检查，整机截图及测评见本版验收。
- 基于本机学习资料《04_AI美术建模动画资产流程》和《02_Godot三维场景与性能》：文字不入底图、颜色与数据图分开、近远两用的平铺底色、保留几何轮廓，使用稳定的 Compatibility 渲染。[Godot：StandardMaterial3D](https://docs.godotengine.org/en/4.7/tutorials/3d/standard_material_3d.html)。

## 原始生成提示

**灰泥墙**

One production material texture, square, seamless tileable diffuse albedo for an intimate realistic first-person game set in a rainy Chinese lower Yangtze township circa 2001. Straight-on orthographic 1.4 metre patch of once-white slaked lime plaster with very fine sand and mottled pale chalk, cool warm-gray undertone with a restrained green mineral cast. Hand-trowelled and repeatedly limewashed, with fine dry grain and tiny strokes. The mostly intact, softly rubbed surface is quiet and legible at game distance; tiny restrained midtone variation only, no heroic/large cracks, no large or repeated chipped patches, no moss islands, no bare brick, no mould, no obvious trowel whorls, no vintage photographic grain. Entire tile close in tone; natural mid-light neutral gray (~#aaa99f) gently varies, NOT gloomy or charcoal. Flat daylight albedo capture with uniform zero-direction flat light; no shadows, highlights, baked ambient occlusion, vignettes, seam lines or gradient. Fill the complete square frame edge to edge, same texture to all four edges. No text, tools, people, buildings, labels, relief previews, contactsheet or perspective.

**暗朱漆**

Square tileable PBR game albedo of an entire continuous surface of very old hand-brushed dark iron-oxide red lacquer on one traditional Chinese fir door jamb in a modest late-1990s Yangtze-town ancestral hall. Carefully restrained lacquer color, average warm smouldering muted oxblood/cinnabar (~#8d5142); densely painted, slightly chalked, not bright scarlet or tomato. Close straight-on orthographic sample across a small section of timber, vertical fine fibres weakly visible through thin paint, occasional tiny faint softened short rubs just exposing warm timber brown (under five percent); patina smooth and lived-in with quiet reddish midpoint. Do not show a whole plank, panel, joints, nails, borders, open grain stripes, slash marks, knots, flaking in sheets, cracks, thick impasto or major distinctive features, nor repeated geometric strokes. It should read from a distance as muted historic lacquer, not raw wood or industrial rust. High-quality physically plausible uniform material microtexture within the same palette as an old lime plaster street. Completely flat uniformly lit shadowless albedo with zero specular shine, zero shadows and vignettes; fills frame edge to edge with vertically coherent grain and clean tiling on both axes. No text, writing, ornament, scene, image labels, frames or perspective; square sample only.
