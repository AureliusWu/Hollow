# 屋檐试音夹 · 号筒图 / 4.0.0
asset_id: eaves_horn_card
target: eaves_shop 证物检视（仅此一处）。这是故事中新做的道具图，非历史照片、扫描原件或3D模型。
日期：2026-12-22

## 文件
| 用途 | 文件 | 尺寸 | 字节 | SHA-256 |
| --- | --- | --- | ---: | --- |
| 母版 | eaves_horn_card_master.png | 1536×1024 RGB | 3278321 | 9b0b760b0a54820856fc3b01c15360d57a7b313afdcc1cd376feed64fa05972a |
| 运行时 | eaves_horn_card.webp | 1024×683 RGB | 144370 | 857934bba574f432e5f1859d806a7417e961d98a2d47192b0b0f7d461194b34e |

## 制作
本次 GPT 原生图像生成；仅以自然语言描述生成，无照片、扫描件、商业游戏图片或第三方输入图。没有使用付费建模服务。没有可据以确认的特定模型版本、种子或排他授权，不主张“CC0”。
Pillow 12.2 读取 PNG，通过 LANCZOS 缩小后以 WebP 质量 84、method 6 编码，无自动补字、无生成式移除、无再锐化。
来源和方法：本机学习资料《01_开发总路线与实践》《04_AI美术建模动画资产流程》：将纸档表面与可交互几何分开，关键文字交给引擎；为可验收的一份证物做资产，而非用图代替调查。
[Godot 4.7 导入图像](https://docs.godotengine.org/en/4.7/tutorials/assets_pipeline/importing_images.html)：WebP 可作为 Texture2D；这里是固定平面检视，默认无需 3D 用的 mipmaps。
[Godot 4.7 3D 资源格式](https://docs.godotengine.org/en/4.7/tutorials/assets_pipeline/importing_3d_scenes/available_formats.html)：若后续做能绕看的实物，应另建 glTF 场景、碰撞和热点，不能拿这张图顶替。

## 接入与验收
本候选将交接文件原字节命名为 res://assets/second_bell/evidence.webp，实际只在屋檐试音夹原件页显示。保留完整画幅；档案标题、时刻、线索文字用引擎 Label 叠加或另排。卡上画的是公共广播喇叭，不是实物电铃，纸图本身不暗示铃声次数、时刻或结论。最右约 55% 可按比例留给文字，建议深墨色、禁用大范围重阴影；在窄窗口宁将文字另排也不要缩到难读。游戏内若采用不同布局，这些是建议而非对实装的声明。
已解码并目检：单一号筒、号筒口与安装支架易辨，无生成文字或标识。正式游戏截图、互动是否可达、静音能否获得同等内容由集成测试独立验证。
母版及该记录适合放入发布包之外，避免重复打包。此图不含外部引用素材；玩法脚本/3D件不在此资产包中。

## 原始提示词
Create a finished individual game production asset, an orthographic, perfectly head-on, full-bleed archival scan of one cream uncoated filing card from a fictional turn-of-the-millennium small Chinese township listening station. Wide horizontal 3:2 aspect ratio. No extraneous table background. Main visual motif all on the LEFT third: a beautiful but unpretentious vintage dark petrol-green mono-ink stencil-style service illustration of ONE recognizable cast-metal outdoor public-address horn loudspeaker on a small mounting bracket under the end of a wooden eave. The flared open trumpet mouth (elliptical), narrow rear driver, bracket and four short carved rafter marks form one readable graphic. No people, no bell, no headphones, no bells in the illustration, no audio waves, no arrows, no footprints, no ghost, no blood, no red ink or stamps. Image of a humble everyday maintenance item, like an intriguing marginal woodcut from a 1990s handbook; economical confident hatch and rough printed edges, no fine technical diagrams. Ink concentrated on left; right 58% is entirely blank, calm mid-light buff paper for engine-side text, without rules or blank boxes. A small very subtle dog ear or softened fibre wear in one extreme corner; quiet, small uneven fibers, softly mottled paper with ambient-even illumination. No fake writing of any kind: no letters, Hanzi, words, labels, numerals, code, dates, logos, signatures, seals, serial numbers or watermarks. No border on outer edges, no desk or drop shadow. Naturalistic 2D paper material delivered as one flat texture, reversible art motif rather than puzzle answers. Compose only one card, no mockup, no side-by-side panels.
