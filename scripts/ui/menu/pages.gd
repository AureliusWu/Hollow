extends RefCounted
## In-game menu, controls, settings and the restart confirmation.
const OptionsView = preload("res://scripts/options/options_view.gd")
var game

func _init(host: Node) -> void:
    game = host

func menu() -> void:
    var stack: VBoxContainer = game._begin_modal("调查菜单")
    game._add_button(stack, "继续调查", game._close_modal)
    if game.save_error != "":
        game._add_text(stack, "调查进度暂未保存 · " + game.save_error, 64)
        game._add_button(stack, "重试保存当前调查", game._retry_save)
    game._add_button(stack, "调查笔记", game._journal)
    game._add_button(stack, "怀声镇地图", game._town_map)
    game._add_button(stack, "操作与方位提示", game._controls)
    game.neighbors.notes.quiet_control(stack,game._menu)
    game._add_button(stack, "画面、操作与声音", game._options)
    game._add_button(stack, "制作与许可", game._credits)
    game._add_button(stack, "重新开始调查", game._confirm_restart)
    if game.normal_session:
        game._add_button(stack, "返回标题画面", game._return_to_title)
    game._add_button(stack, "退出游戏", game._exit_game)

func credits() -> void:
    var stack: VBoxContainer = game._begin_modal("旧梦乡  /  广播里的人")
    game._add_text(stack, "第一案    广播里的人\nAureliusWu    ·    Hollow\n\n虚构的怀声镇，二〇〇三年夏。剧中人物、地点及“封声”习俗均为虚构。\n\nGodot 4.7.2   /   三维场景、人物与合成音效\n美术使用 OpenAI 图像生成工具制作。配乐取材于 1804 年版《茉莉花》和《中国流行曲》第二首，重新编配演奏。《空座》和旧街物件声音使用 OpenAI Sound 生成并剪辑。\n文字采用 Noto Sans SC 与 Noto Serif SC 的字重子集。开启广播读白时调用本机中文语音。\n\n随包附有程序、字体与引擎许可。")
    game._add_button(stack, "继续走访", game._close_modal)
    game._add_button(stack, "调查菜单", game._menu)

func options(focus: String = "window") -> void:
    var stack: VBoxContainer = game._begin_modal("设置   /   左右键切换")
    game.page = "settings"
    var selected := OptionsView.build(stack, game.options, game._change_option, game._menu, focus)
    game._focus_choice.call_deferred(selected)

func controls() -> void:
    var stack: VBoxContainer = game._begin_modal("操作与方位提示")
    game._add_text(stack, "WASD 移动 · 鼠标或方向键转向 · Shift 快走 · 空格跳跃\nAlt + Enter 切换全屏或恢复窗口\n按住右键或 Q 近看 · Home 平视 · 左键或 E / F 调查眼前的物件\n对准空座按 E 入座，坐着按 E 或空格起身\nJ 调查笔记 · M 地图 · H 开关方位提示\nF1 隐藏或恢复界面 · F12 截图\nF3 分步移动。WASD 每按一次走 0.75 米，按住 Shift 走三步。方向键分档转头，Shift 加方向键微调。\nEsc 关闭面板或打开调查菜单\n\n对话和笔记可以用鼠标滚轮翻页，也可以用 Tab / 方向键逐条阅读证据、选择选项，Enter 确认。\n\n地图上可以点地名或用键盘选走访目标。右上角小地图会随走访更新。在地图上按 P 管理两枚个人图钉。发现东巷或修理铺以后，按 Q 展开详图。\n\n街坊手记和主案分开。按 J 选择跟查或暂放，按 H 随时收起指路。查看实物时用左右键分档操作，E 记下所见，F 掀布或换凳，L 控灯，Z 放大。看纸张时 F 翻面。", 280)
    game._add_button(stack, "关闭方位提示" if game.guidance_enabled else "开启方位提示", game._toggle_guidance)
    game._add_button(stack, "返回菜单", game._menu)

func confirm_restart() -> void:
    var stack: VBoxContainer = game._begin_modal("重新开始调查？")
    game._add_text(stack, "从镇口重新开始会重置本案、旧街拾遗的三件小事、个人图钉和结案选择。独立附卷与系统设置会保留。", 130)
    game._add_button(stack, "保留当前调查 · 返回菜单", game._menu)
    game._add_button(stack, "确认重新开始", game._restart_case)
