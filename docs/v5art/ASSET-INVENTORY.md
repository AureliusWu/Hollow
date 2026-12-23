# 怀声镇美术｜源图、用途、处置与绑定

基线33张栅格原件＋1个SVG。两份GLB均为0个嵌入图，Chen有12个mesh/37种材质，Wu有12个mesh/35种材质；证人皮肤／衣料由脚本外部绑定。核对方法：先看33图原始接触表，查脚本、项目入口与动态剧情表，用8处实机核查主要可见问题。引用不等于同一帧可见，也不等于每件都实机近摄；实际运行样本另见QA。

程序生成另计：radio_finishes.gd 的共享128²纹理保留在黄铜、织物等，粗糙度/法线不是照片。已移出木、纸、电木、钢材等的新材质使用专用颜色贴图和标量粗糙度，无伪纹理法线。玻璃和水面视口反射、雨、眼睛、头发的程序着色另列，不当作低清图片。materials.gd 的48²旧库未发现运行引用。

远山天幕的画笔、雨窗有意失焦、人物身份、年代包装、案卷旧照、原作片名均保留；尺寸不足不能单独判差。完整原图与区域裁切的实际显示尺寸也不同。下列全部SHA256在同名CSV。

|文件|像素|处置|用途|候选实际绑定|
|---|---|---|---|---|
|assets/atelier/chen.png|1122×1402|保留原作|陈师傅正面识别|scripts/people/palette.gd:3|
|assets/atelier/chen_profile.png|1122×1402|保留原作|陈师傅侧脸与头发|scripts/people/palette.gd:5|
|assets/atelier/keepsakes.png|1254×1254|保留原作|生活实物图册|scripts/sets/town_details.gd:6|
|assets/atelier/lines.png|1254×1254|保留原作|邮电线路实物证据|scripts/ui/evidence/snapshot.gd:6|
|assets/atelier/textiles.png|1254×1254|保留原作|人物衣料四种织物|scripts/people/palette.gd:7|
|assets/atelier/wrappers.png|1254×1254|保留原作|小卖部原年代包装|scripts/sets/grocer.gd:5|
|assets/atelier/wu.png|1122×1402|保留原作|吴姨正面识别|scripts/people/palette.gd:4|
|assets/atelier/wu_profile.png|1122×1402|保留原作|吴姨侧脸与头发|scripts/people/palette.gd:6|
|assets/icon.svg|SVG|保留原作|矢量标识|project.godot:20；scenes/export_materials.tscn:4|
|assets/opening/broadcast.png|1920×1080|保留原作|开机拍摄画，非等待计时器|project.godot:19|
|assets/paintings/air.png|1672×941|保留原作|开麦结局插画|scripts/ui/story_frame.gd:动态SCENES/load|
|assets/paintings/arrival.png|1672×941|保留原作|到镇剧情画|scripts/ui/story_frame.gd:动态SCENES/load|
|assets/paintings/artifacts.png|1254×1254|保留原作|第一案物证图册|scripts/ui/evidence/snapshot.gd:6|
|assets/paintings/dispatch.png|1254×1254|保留原作|派单证据图册|scripts/ui/evidence/snapshot.gd:6|
|assets/paintings/hollow.png|2098×749|保留原作|原作书法字标|scripts/title/title.gd:9|
|assets/paintings/keeper.png|1672×941|保留原作|小卖部证人回忆插画|scripts/ui/story_frame.gd:动态SCENES/load|
|assets/paintings/monsoon.png|1672×941|保留原作|标题和窗后雨中街景；雨玻璃部分柔焦有意|scripts/sets/glazing.gd:3；scripts/title/title.gd:8|
|assets/paintings/operator.png|1672×941|保留原作|广播站证人回忆插画|scripts/ui/story_frame.gd:动态SCENES/load|
|assets/paintings/paper.png|1672×941|保留原作|纸本结局插画|scripts/ui/story_frame.gd:动态SCENES/load|
|assets/paintings/quay.png|1536×1024|保留原作|渡口旧照/暗房对照|scripts/darkroom/enlarger.gd:5；scripts/sets/photo_studio.gd:8|
|assets/paintings/remnants.png|1254×1254|保留原作|遗留物证图册|scripts/ui/evidence/snapshot.gd:6|
|assets/paintings/survey.png|1860×845|保留原作|案卷纸、地图调查底纸|scripts/title/reel_face.gd:5；scripts/ui/evidence/snapshot.gd:5；scripts/ui/town_map.gd:2|
|assets/paintings/threshold.png|1536×1024|保留原作|暗房对照的另一张照片|scripts/darkroom/enlarger.gd:5；scripts/sets/photo_studio.gd:8|
|assets/paintings/traces.png|1254×1254|保留原作|痕迹证据图册|scripts/ui/evidence/snapshot.gd:6|
|assets/second_bell/evidence.webp|1024×683|保留原作|番外喇叭档案画|scripts/second_bell/case.gd:316；scripts/second_bell/case.gd:318|
|assets/surfaces/camphor.png|1254×1254|按用途拆分|旧木纹保留给角色皮册，建筑另换图|scripts/people/palette.gd:80|
|assets/surfaces/horizon.png|2172×724|保留原作|远处天幕与玻璃映景；有意保留笔触|scripts/sets/atmosphere.gd:2；scripts/sets/glazing.gd:4；scripts/sets/photo_studio.gd:9；scripts/sets/veranda.gd:6|
|assets/surfaces/hs_bakelite_albedo.webp|512×512|新增 GPT 运行件|听筒、旋钮和机架|scripts/art5_surface_set.gd:9|
|assets/surfaces/hs_concrete_albedo.webp|1024×1024|新增 GPT 运行件|新水泥/墙脚/步道基座|scripts/art5_surface_set.gd:6|
|assets/surfaces/hs_enamel_albedo.webp|512×512|新增 GPT 运行件|招牌、仪表板和线务台搪瓷|scripts/art5_surface_set.gd:11；scripts/sets/line_hardware.gd:9；scripts/ui/lines/equipment.gd:6|
|assets/surfaces/hs_flagstone_albedo.webp|1024×1024|新增 GPT 运行件|新雨街青石，保留反射系统|scripts/town_set.gd:6|
|assets/surfaces/hs_paper_albedo.webp|512×512|新增 GPT 运行件|票纸/纸船/标签；字分开排|scripts/art5_surface_set.gd:8；scripts/sets/interiors.gd:136；scripts/ui/lines/punch.gd:3|
|assets/surfaces/hs_roof_clay_albedo.webp|768×768|新增 GPT 运行件|祠门及新远宅坡顶真实几何上的烟灰陶胎|scripts/art5_surface_set.gd:7|
|assets/surfaces/hs_steel_albedo.webp|512×512|新增 GPT 运行件|钢架及五金拉丝钢|scripts/art5_surface_set.gd:10|
|assets/surfaces/hs_timber_albedo.webp|1024×1024|新增 GPT 运行件|新木构/窗框/船板|scripts/art5_surface_set.gd:5；scripts/sets/launch.gd:84|
|assets/surfaces/hs_wallprints.webp|1254×1254|新增 GPT 运行件|新墙面印刷图集，依据原题材制作，不重绘证据|scripts/sets/interiors.gd:6|
|assets/surfaces/lime.png|1254×1254|按用途拆分|保留皮肤斑纹及尘埃遮罩，不再当船板、纸船、设备面板|scripts/people/palette.gd:90；scripts/sets/interiors.gd:8|
|assets/surfaces/post_wainscot_albedo.webp|768×768|保留原作|前序 GPT 邮政所墙裙|scripts/sets/post_office.gd:17|
|assets/surfaces/shrine_lacquer_albedo.webp|768×768|保留原作|前序 GPT 祠门朱漆|scripts/radio_finishes.gd:4|
|assets/surfaces/slate.png|1254×1254|保留原件；核对引用|主街旧铺石归档|无直接运行引用；仅源档|
|assets/surfaces/soda.png|1672×941|保留原作|街区原汽水广告保留年代语义|scripts/sets/old_street.gd:5|
|assets/surfaces/town_limewash_albedo.webp|768×768|保留原作|前序 GPT 石灰墙|scripts/radio_finishes.gd:3|
|assets/surfaces/wallprints.png|1254×1254|保留原件；核对引用|教学和商店四格原画归档|无直接运行引用；仅源档|
