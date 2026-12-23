# 试玩迭代：广播站纸质证物

## 第一轮：值班日志从门口看不见

- 重现：5.1 真实固定机位图 `build/qa51/final681-camera/04_radio.png`（原工作树）。从工作室入口看向控制台。两只磁带盘和显示器轮廓清楚，日志却像贴在桌边的白线。原件厚约 1.5 厘米，完全水平摆放，和控制台前沿重叠。
- 两个可验收目标：走进入口能从其他机器中定位记录区；走到桌边能看出它是装订的值班表，再按 E 才读案卷。无需 HUD 指示箭头。
- 模型：桌面内倾斜约 22° 的有两根支脚的阅读板、绿色夹板、纸叠及黄铜弹簧夹；工作台前唇固定一面带铆钉的深绿名牌。所有部件均为项目自产模型；不设新碰撞、新灯光和状态。
- 贴图：`assets/atelier/hs_radio_register_form.webp`，896×512，原创版式，使用工程已有怀声黑体、宋体文件（见原字体许可）。生成来源 `tools/v51/radio_register_form.py`；生产绑定 `RadioSet/Console/DutyRegister/ReadingBoard/PrintedRegister`。印日期、记录人等空栏和表格，不还原或伪造证词、填写时间或签字。证物正文及 ID 沿用原案卷。
- 自动检查：`tests/playloop_radio_register.gd`，Godot 4.7.2 headless，7/7（锚点、纹理、朝向、距离、名牌、碰撞与灯数）。不把结构性检查当成实机验证。

## 第二轮：镇广播站两张纸的近景

- 复现：`build/loops/r1-route/10_radio_desk.png` 是按实际按键走到桌边的 1920×1080 游戏画面。纸面区域大块泛黄发白，红绿通道同时顶格，表格细线几乎消失。固定相机的 `build/loops/r1-fixed/11_radio_notice.png` 则只见两行飘字和一块光板。它们分别反映桌边与侧视墙面的问题，不能混成同一机位。
- 日志保留原有夹板、支架、名牌、交互和灯光。只在纸张局部使用全粗糙度、低镜面强度、吸光纸色；重新排印 896×512 纹理，加粗栏线，使用已有案卷中的「22:16」「临时播报寻人启事」「全镇」与原件有据可查的红铅笔下划线。不虚构值班人和签名。
- 通知使用实物纸张网格（下端翘约 14 mm），黄铜图钉固定在原板上。832×1024 公文印件直接印上正式通知原文、7 月 18 日日期、不可辨识的签迹及文件边缘断章、下缘旧半钉孔，与另张手写提醒严格区分。原始证物、互动锚点和碰撞未动。`RadioSet/StationNotice/PinnedNotice` 使用 `assets/atelier/hs_station_notice.webp`。
- 来源：两张贴图和模型均为本项目原创；`tools/v51/radio_register_form.py`、`tools/v51/radio_notice_form.py` 使用已有本地字体重建，原文对照 `scripts/case/evidence.gd` 和 `scripts/case/exhibits.gd`。两张贴图都使用 mipmap。没有外部素材、新灯或后期全屏处理。
- Godot 4.7.2 headless 结构检查：值班簿 8/8，停播通知 6/6。测试覆盖纹理绑定和尺寸、翘边真实几何、UV、正面绕序、吸光材质、交互与碰撞；不能代替实际画面验收。日志在 `build/playloop-art-profile/r2_radio_register.log`、`r2_station_notice.log`。
