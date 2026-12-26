extends RefCounted
## Modal shell with a pinned heading, a single reading pane and a footer.
const StoryFrame = preload("res://scripts/ui/story_frame.gd")
const Ink = preload("res://scripts/ui/ink.gd")
const Caption = preload("res://scripts/ui/interview.gd")
var caption: Caption
var game
var shade: ColorRect
var canvas: StoryFrame
var panel: PanelContainer
var frame: VBoxContainer
var header: Label
var header_code: Label
var footer: Label
var scroll: ScrollContainer
var stack: VBoxContainer
var side: Control
var row: HBoxContainer
var margin: MarginContainer
var witness := false
var initial_button: Button
var reading: Control
var page_number := 0
var wide := false

func setup(owner: Node, layer: CanvasLayer) -> PanelContainer:
    game = owner
    shade = ColorRect.new()
    shade.mouse_filter = Control.MOUSE_FILTER_STOP
    shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    shade.visible = false
    layer.add_child(shade)
    canvas = StoryFrame.new()
    layer.add_child(canvas)
    canvas.clear()
    caption = Caption.new()
    layer.add_child(caption)
    panel = PanelContainer.new()
    Ink.decorate_panel(panel)
    panel.visible = false
    layer.add_child(panel)
    return panel

func layout() -> void:
    if panel == null:
        return
    var view: Vector2 = game.get_viewport().get_visible_rect().size
    canvas.compose()
    var tiny := view.y < 500 or view.x < 760
    var h := minf(660, view.y - (20 if tiny else 76))
    var w := minf(960 if wide else 758, view.x - (24 if tiny else 80))
    panel.set_anchors_preset(Control.PRESET_CENTER, true)
    panel.offset_left = -w * 0.5
    panel.offset_right = w * 0.5
    panel.offset_top = -h * 0.5
    panel.offset_bottom = h * 0.5
    if witness:
        if view.x >= 1100:
            panel.anchor_left = 1.0
            panel.anchor_right = 1.0
            panel.offset_left = -minf(420.0, view.x * 0.36) - 22
            panel.offset_right = -22
        else:
            panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE, true)
            panel.offset_left = 14
            panel.offset_right = -14
            panel.offset_top = -minf(388, view.y * 0.56)
            panel.offset_bottom = -10
    if not is_instance_valid(frame):
        return
    var pad := 14 if tiny else (20 if witness else 28)
    for key in ["left", "right"]:
        margin.add_theme_constant_override("margin_" + key, pad)
    for key in ["top", "bottom"]:
        margin.add_theme_constant_override("margin_" + key, 8 if tiny else 18)
    frame.add_theme_constant_override("separation", 6 if tiny else 13)
    header.add_theme_font_size_override("font_size", 19 if tiny else (22 if witness else 27))
    if witness and view.x<1100 and header.text.length()<20:
        header_code.text="向下翻阅  ↓"
        header_code.visible=true
    else:
        if header_code.text == "向下翻阅  ↓":
            header_code.text = "怀声镇   /   案卷  01"
        header_code.visible = not tiny and not witness and header.text.length() < 20
    footer.visible = view.y >= 560 and (view.x >= 1100 or not witness)
    if is_instance_valid(side):
        if side.has_meta("inspection"):
            side.visible=true
            side.custom_minimum_size.x=clampf(w*.417,198,405)
            row.add_theme_constant_override("separation",9 if tiny else 18)
        else:
            side.visible = view.x >= 940 and view.y >= 540
            side.custom_minimum_size.x = clampf(w * 0.41, 320, 400)
    if is_instance_valid(stack):
        stack.custom_minimum_size.x = 0
    if not wide and not witness and not tiny:
        _fit.call_deferred(page_number)
    if witness:
        _fit_interview.call_deferred(page_number)

func _fit_interview(page: int) -> void:
    if not is_instance_valid(game) or not game.is_inside_tree():
        return
    var tree: SceneTree = game.get_tree()
    await tree.process_frame
    await tree.process_frame
    if page != page_number or not is_instance_valid(panel) or not panel.visible:
        return
    # The first minimum-size pass may still contain the previous page's
    # unwrapped minimum. Apply the actual display rect after text is shaped.
    var view: Vector2 = game.get_viewport().get_visible_rect().size
    if view.x >= 1100:
        var h := minf(660, view.y - 76)
        if caption.visible and is_instance_valid(stack):
            h = minf(h,maxf(475.,panel.size.y-scroll.size.y+stack.get_combined_minimum_size().y+24.))
        var extent := Vector2(minf(420, view.x * 0.36), h)
        panel.size = extent
        panel.position = Vector2(view.x - 22 - panel.size.x, (view.y - panel.size.y) * 0.5)
    else:
        panel.size = Vector2(view.x - 28, minf(388, view.y * 0.56) - 10)
        panel.position = Vector2(14, view.y - panel.size.y - 10)

func _fit(page: int) -> void:
    if not is_instance_valid(game) or not game.is_inside_tree():
        return
    var tree: SceneTree = game.get_tree()
    await tree.process_frame
    await tree.process_frame
    if page != page_number or not is_instance_valid(panel) or not panel.visible or not is_instance_valid(stack):
        return
    var chrome := panel.size.y - scroll.size.y
    var h := minf(panel.size.y, maxf(302, chrome + stack.get_combined_minimum_size().y + 22))
    panel.offset_top = -roundf(h * 0.5)
    panel.offset_bottom = roundf(h * 0.5)

func show(heading: String, interview := false, large := false, plate := "") -> VBoxContainer:
    page_number += 1
    initial_button = null
    reading = null
    witness = interview or not plate.is_empty()
    caption.stage(game.active_witness if interview else "")
    canvas.play(plate)
    if canvas.visible or interview:
        var paint := Ink.box(Color("08191cf2") if not game.options.values.contrast else Ink.CARBON)
        paint.border_color = Color("b59362b5")
        paint.shadow_size=18
        paint.shadow_color=Color("04101166")
        paint.border_width_top = 2
        paint.border_width_bottom = 1
        panel.add_theme_stylebox_override("panel", paint)
    else:
        Ink.decorate_panel(panel)
    wide = large
    side = null
    for old in panel.get_children():
        panel.remove_child(old)
        old.queue_free()
    shade.visible = true
    shade.color = Color(0.01, 0.03, 0.04, 0.06 if witness else (0.80 if game.options.values.contrast == 1 else 0.48))
    margin = Ink.inset(panel, 26, 18)
    frame = VBoxContainer.new()
    margin.add_child(frame)
    var bar := HBoxContainer.new()
    bar.add_theme_constant_override("separation", 12)
    frame.add_child(bar)
    header = Ink.label(bar, heading, 26, Ink.PAPER, true)
    header.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    header_code = Ink.label(bar, "怀声镇   /   案卷  01", 14, Ink.FORM_INK)
    var tab := Ink.box(Ink.FORM,Ink.VERMILION,0,0)
    tab.border_width_left = 3
    tab.content_margin_top = 2
    tab.content_margin_bottom = 3
    tab.content_margin_left = 8
    tab.content_margin_right = 7
    header_code.add_theme_stylebox_override("normal", tab)
    header_code.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    var close := Button.new()
    close.text = "×"
    close.tooltip_text = "关闭 · Esc"
    close.focus_mode = Control.FOCUS_NONE
    close.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    close.custom_minimum_size = Vector2(34, 34)
    Ink.type(close, 23, Ink.PAPER)
    close.add_theme_stylebox_override("normal", Ink.box(Color("253638")))
    close.add_theme_stylebox_override("hover", Ink.box(Color("784035")))
    close.pressed.connect(game._close_modal)
    bar.add_child(close)
    Ink.line(frame, Color("88947e"))
    if not game.save_error.is_empty() and heading not in ["调查记录暂时无法读取", "落款未保存", "调查菜单"]:
        var failure := Ink.label(frame, "存档失败。请保留游戏，在调查菜单重试保存。", 15, Ink.DANGER)
        failure.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    row = HBoxContainer.new()
    row.size_flags_vertical = Control.SIZE_EXPAND_FILL
    row.add_theme_constant_override("separation", 22)
    frame.add_child(row)
    scroll = ScrollContainer.new()
    scroll.follow_focus = true
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    Ink.scroll_bar(scroll)
    row.add_child(scroll)
    stack = VBoxContainer.new()
    stack.add_theme_constant_override("separation", 10)
    stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.add_child(stack)
    footer = Ink.label(frame, "↑ ↓  选择      Enter  确认      PgUp / PgDn  翻页      Esc  收起" if not witness else "↑ ↓  选择       Enter  确认       Esc  收起", 13, Ink.MUTED)
    footer.clip_text = true
    panel.visible = true
    layout()
    return stack

func add_side(node: Control) -> void:
    side = node
    row.add_child(side)
    row.move_child(side, 0)
    layout()

func hide() -> void:
    panel.visible = false
    shade.visible = false
    caption.visible = false
    # Free offscreen cameras and render targets on close, including a
    # notebook reconstruction. The next spread builds its own controls.
    if is_instance_valid(side) and side.has_meta("inspection"):
        side.queue_free()
        side=null
    canvas.clear()

func paragraph(parent: Node, value: String, minimum: float) -> Label:
    var size: int = game.options.body_size()
    var label := Ink.label(parent, value, size, Color.WHITE if game.options.values.contrast else Ink.TEXT)
    label.add_theme_constant_override("line_spacing", 4)
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    label.custom_minimum_size.y = minf(minimum, 28.0)
    label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    label.language = "zh_CN"
    var edge := Ink.box(Color.TRANSPARENT, Ink.GOLD,0,0)
    edge.border_width_left = 2
    edge.expand_margin_left = 6
    label.add_theme_stylebox_override("focus", edge)
    label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
    return label

func action(parent: Node, words: String, callback: Callable) -> Button:
    var button := Button.new()
    button.text = words
    Ink.button(button, game.options.body_size() - 1, 42)
    parent.add_child(button)
    button.pressed.connect(callback)
    if initial_button == null:
        initial_button = button
        button.grab_focus()
        _initial_focus.call_deferred(page_number)
    return button

# A scene switch can free a button before a deferred call even starts.
# Resolve it on this page after deferral, never pass a dangling typed node.
func _initial_focus(page: int) -> void:
    if page == page_number and is_instance_valid(initial_button):
        focus(initial_button, false, page)

func focus(button: Button, force := true, page := -1) -> void:
    if not is_instance_valid(game) or not game.is_inside_tree():
        return
    var tree: SceneTree = game.get_tree()
    await tree.process_frame
    await tree.process_frame
    if not is_instance_valid(button) or not button.is_inside_tree() or not is_instance_valid(panel) or not panel.visible:
        return
    if page != -1 and page != page_number:
        return
    if not force and tree.root.gui_get_focus_owner() != button:
        return
    # If a whole paragraph would be skipped, start at its first line. The user
    # can read with Page Down/Enter, or Tab straight to the first action.
    if not force and button.position.y + button.size.y > scroll.size.y + 2 and stack.get_child_count():
        var top := stack.get_child(0) as Control
        if top is Label or top.focus_mode == Control.FOCUS_ALL:
            reading = top
            top.focus_mode = Control.FOCUS_ALL
            top.grab_focus()
            scroll.scroll_vertical = 0
            return
    button.grab_focus()
    scroll.ensure_control_visible(button)

func page_key(code: Key) -> bool:
    if scroll == null:
        return false
    var owner: Control = game.get_viewport().gui_get_focus_owner()
    var read_more := code in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE] and is_instance_valid(reading) and reading == owner and is_instance_valid(initial_button)
    if code not in [KEY_PAGEDOWN, KEY_PAGEUP] and not read_more:
        return false
    var step := maxi(50, int(scroll.size.y - 34))
    scroll.scroll_vertical += -step if code == KEY_PAGEUP else step
    if read_more and initial_button.position.y + initial_button.size.y <= scroll.scroll_vertical + scroll.size.y + 1:
        initial_button.grab_focus()
        scroll.ensure_control_visible(initial_button)
    return true
