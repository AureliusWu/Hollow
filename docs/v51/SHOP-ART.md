# 柜台和冷饮店侧招：第一章 5.1 制作记录

**玩家问题。**在告示前回头时，原店招与立面平行；沿街只能看到一条窄边。小卖部已经有商品、价目表、秤和糖果罐，但现场账本在柜沿上接近平面，用六根木条代替表格。此次把“远处找店、近处找本”拆成两项不同的美术问题，不增加金币、发光任务箭头或虚假店门。

|资源、实际绑定|制作与规格|验证和边界|
|---|---|---|
| `assets/atelier/hs_soda_tin_print.webp` → `TownSet/SodaBlade/OrangeMarkSouth、OrangeMarkNorth` 与 `SodaCrateStamps` | GPT 原生图像生成原创横看可辨的橘瓣与玻璃汽水瓶；三色丝网印刷、无品牌、无生成文字。1254×1254 PNG 母图位于本地 `build/v51-art/soda-original.png`（SHA256 513c036528cdeee67d99169f78f14c83870f1fe1e09554522fc34485de3779cf），派生 768×768 WebP 94,046B，SHA256 4938ef3e716c1bfc5d66dfb12824b2472bcdd387a44efd79193b81a5585131d6。|南北各一面，竖直于店面，两侧文字均单独排版无反字。角钢、斜撑和吊杆在场景内建模。没有引用真实商标和实物复刻照片。|
| `assets/atelier/hs_shop_ledger_form.webp` → `ShopSet/OpenLedger/SlopedWritingBoard/CurvedPrintedFolio` | 使用项目随包字体和 Pillow 离线排版的原创格页；1024×576 WebP 104,672B，SHA256 9a60a9d221edb2b06ee2cfcad2feb53149c7f9f5bc97816a3a0ed5fea77a2785。复现：`py tools/v51/ledger_form.py`。|仅转写既有证据“7 月20 日／汽水壹瓶／林小禾”，不增加日期、口供和推断。实体是近看模型，不冒充内页原件；E 仍打开既有可读材料，保留明确的证据 ID 和交互半径。|
| `scripts/sets/shop_identity.gd` → 镇街、店内两处|五米绿色雨篷由两道管梁、三处焊接支架、连续带垂度的布面和波形缝边组成；复用本项目原有 `hs_handmended_canvas_albedo.webp`。账本的布边、倾斜垫板、曲页书脊、书签、小木铅笔均按实物比例生成。带绿色搪瓷罩的台灯只用既有照明，不加动态灯、投射光、交互态或物理遮挡。|这些均是原创规则建模，不是摄影扫描、图生3D或者“全镇重建”。保留原告示、店门、地图、座位、路径和灯光机制。|

**美术判断。**一种主图形承担方向识别，同一图形低调地出现在周转筐上，给店铺一个在故事内成立的身份。读近物时，账簿使用独立高分辨底色和真实纸页坡度，让书与木台轮廓分离；不改变原件剧情中的真伪关系。2003年旧物可留存至2026年，牌面不冒充特定城市的已考证历史商号。

**参考和执行。**阅读本地研究 03「可复述的证据问题」、04「材质/模型/物理分开」。参看[赤烛《返校》制作方资料及实机图](https://redcandlegames.com/presskit/sheet.php?l=en&p=detention)，借鉴以具体年代的日常陈设建立可信空间的原则；本作不用其时代、故事、构图或资源。参考 [Godot StandardMaterial3D 文档](https://docs.godotengine.org/en/stable/tutorials/3d/standard_material_3d.html) 中材质实例绑定与不透明渲染的区分，使用两个方形不透明标面和压弯纸面，避免为这些物件增加透明排序与新灯光。

**检查。**`tests/v51_shop_art.gd` 实例化本模块，14 项检查覆盖双面朝向、纹理绑定、账簿位置、书脊曲率、支架与篷口高差、不产生额外动态光或碰撞等。日志 `build/v51-art/headless-art.log`。这些不是视觉/帧率证据；请结合 QA 的相同机位实景对照和正常入口输入。近看粗糙度是艺术设值，并无实测扫描数据；此轮未将格页做成可自由逐页翻动的物理模拟。
