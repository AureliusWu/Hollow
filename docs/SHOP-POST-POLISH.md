# 旧梦乡 3.0 候选：过门与线务间
原候选 `56bde0e`；本轮只修改独立开发目录。不替换正式 2.0，也不修改 Game2 的原工作区或玩家正式存档。

## 去哪儿体验
Windows 从 `tools/play_candidate.cmd` 开始，点正式的标题菜单进入怀声镇。这个入口把候选的设置/存档隔离到独立目录。小卖部和小学用于过门性能对照；新增视听内容在**旧邮电所**。沿线务访问支线查老铜牌、读工单，再操作打孔器、试接插头、核对副联。进邮电所时留意墙脚的青漆灰泥；连接两端相同的圈纹不依赖辨色。左表按已插线数动，右表在核验成功后才动，不提前泄露谜底。启用减弱动态会直接到位。
- 新模型：一、二、三环带正面刻线的插头套；每档只保留一个共享网格，分别162/324/486个三角面。
- 新声音：短按/长按共用同一机械冲切音，不另添解谜暗示；锁定插头的金属声不会抢走独立回铃线索音轨。第一次核对线务结论才播放17.8秒节目《留在副联上的字》，重读不重播；已结案时保留结尾配乐。
- 支线故事、证据 ID、碰撞及恢复旧存档的含义不变。墙裙仅四面饰板；未重画全镇、未替换整套声轨。
- Windows 候选在启动/打开工程时默认 OpenGL Compatibility；其他平台不改。Forward+ 仍可显式 `--rendering-method forward_plus`。此前此机该路径有 0xC0000374；兼容模式是绕过，不是修复显卡驱动。兼容路径的标准档使用2倍MSAA，Forward+标准档用FXAA；不能保证各机器、各效果完全一致。

## 可重复检查
用本机已有 Godot 4.7.2 Standard，图形测试不要并跑、不要清系统显卡缓存。独立测试路径使用隔离 APPDATA。
- 导入：`godot --headless --editor --path . --import`
- 几何和动效：`godot --headless --path . --script res://tests/line_grip_regression.gd`
- 场景/支线/音轨/存档：`tests/school.gd`、`tests/post_office.gd`、`tests/lines_logic.gd`、`tests/sound.gd`、`tests/persistence.gd`。
- 短程渲染：`godot --rendering-method gl_compatibility --resolution 1920x1080 --path . --script res://tests/threshold_profile.gd`。每次新进程，从实际游戏 scene 反复进出学校、商店；记录主线程、到 frame_post_draw 的余段、节点/绘制调用；不含按门键、门牌等待或人为步行，不能和完整玩家旅程直接比较。
- 完整输入：`godot --path . --resolution 1920x1080 -- --qa-case`。从原入口通过真实输入行走互动，保留截图和阶段日志。启动脚本不等于通过此项。
- 八个环境底噪按原配方离线烘成约0.9 MB 的原生音频资源；核对单声道、PCM、采样率、循环首尾和逐字节相同：`godot --headless --path . --script res://tests/room_beds.gd`。重新烘焙：`godot --headless --path . --script res://tools/sound/bake_room_beds.gd`。
- 可复用音频/纹理见 `docs/README-audio.md` 和 `docs/post_wainscot_provenance.md`。

## 本次实测（Windows，2026-12-22）
Ryzen 5 3600、GTX 1660 SUPER、NVIDIA 610.88；Godot 4.7.2 Standard OpenGL Compatibility。短程脚本使用1920×1080窗口与画布、MSAA关闭；每个版本独立启动3次，保留系统与GPU缓存。以下是到第一帧的中位数，不能当作所有机器的冷启动承诺。

| 地点 | 首进：原 → 新（ms） | 再进：原 → 新（ms） | 场景节点：原 → 新 | 绘制调用：原 → 新 |
|---|---:|---:|---:|---:|
| 小卖部 | 169.2 → 161.3 | 61.9 → 58.7 | 1062 → 920 | 3114 → 2742 |
| 小学 | 189.1 → 89.1 | 52.4 → 55.1 | 761 → 668 | 1948 → 1791 |

学校主线程首次切换中位数从129.6降到30.4 ms。8个房间的4秒底噪逐一与原配方PCM逐字节比对；在本机单独测量，仅学校这段的合成就需要104.9 ms，读取同一音频耗时1.15 ms。无需拿不同分辨率或不同摄像机路径对比。旧全程实测曾录到8.54秒的首次小卖部长尾；本轮受控短程没复现，不能说已彻底根治，也不能把它归咎于驱动或声音。小学再次进入的中位数略慢2.7 ms。

图形过门测试实际通过26条检查、5个画面；包含连续按键、过门中断、HUD隐藏。含美术改动的 `6af7bfe` 另由实机从标题按键完整走完广播结局（59阶段、355.9米、47条记录），不以短测替代玩家输入验收。
