extends Node3D
## Entry point. Main investigation remains a standalone scene for case tests.
const Desk = preload("res://scripts/title/desk.gd")
const Ink = preload("res://scripts/ui/ink.gd")
const Options = preload("res://scripts/options/player_options.gd")
const OptionsView = preload("res://scripts/options/options_view.gd")
const Store = preload("res://scripts/save_store.gd")
const Game = preload("res://scripts/game.gd")
const FILM = preload("res://assets/shaders/film.gdshader")
var desk: Desk
var menu: Control
var ink_layer: ColorRect
var stage := "menu"
var buttons: Array[Button] = []
var page: PanelContainer
var options := Options.new()
var preview := false
var journey := false
var continuing := false
var busy := false
var title_text: Label
var resume_text: Label

func _ready() -> void:
    var args := OS.get_cmdline_user_args()
    if args.has("--qa-persistence"):
        _start.call_deferred()
        return
    journey = args.has("--qa-journey") or args.has("--qa-case")
    preview = preview or journey or args.has("--qa-title")
    var window := get_window()
    window.content_scale_size = Vector2i.ZERO
    window.min_size = Vector2i(640,360)
    window.title = str(ProjectSettings.get_setting("application/config/name")) + " · v" + str(ProjectSettings.get_setting("application/config/version"))
    options.initialize(not preview)
    options.apply_to_window(window, true)
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    desk = Desk.new()
    desk.still = options.values.motion == 1
    add_child(desk)
    var canvas := CanvasLayer.new()
    add_child(canvas)
    ink_layer = ColorRect.new()
    ink_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
    ink_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var material := ShaderMaterial.new()
    material.shader = FILM
    material.set_shader_parameter("is_title", true)
    material.set_shader_parameter("still", desk.still)
    ink_layer.material = material
    canvas.add_child(ink_layer)
    menu = Control.new()
    menu.size = Vector2(530,660)
    canvas.add_child(menu)
    page = PanelContainer.new()
    Ink.decorate_panel(page)
    page.visible = false
    canvas.add_child(page)
    _build_menu()
    window.size_changed.connect(_layout)
    _layout()
    if journey:
        _journey_start.call_deferred()

func _build_menu() -> void:
    var data := {}
    if not preview:
        var store := Store.new(Game.EVIDENCE.keys(), Game.REQUIRED)
        data = store.load_record(Store.read_path()).get("data", {})
    continuing = not data.get("found", []).is_empty()
    _bar(3, 90, 38, 3, Ink.GOLD)
    _word("H O L L O W    /    2 0 0 3", Vector2(54,77), 17, Ink.GOLD, false)
    title_text = _word("旧梦乡", Vector2(-7,101), 112, Ink.PAPER, true)
    Ink.shadow_text(title_text)
    var frame := PanelContainer.new()
    frame.add_theme_stylebox_override("panel", Ink.box(Color("7e3125"), Color("cf7351"), 2, 2))
    frame.position = Vector2(351,144)
    frame.size = Vector2(45,75)
    frame.rotation = -0.055
    menu.add_child(frame)
    var seal := Ink.label(frame, "卷\n一", 23, Ink.PAPER, true)
    seal.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    seal.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    _word("广 播 里 的 人", Vector2(4,247), 34, Ink.PAPER, true)
    _bar(5,324,328,1,Color("ba9a69a0"))
    _menu_button("继续调查" if continuing else "开始调查", _start)
    _menu_button("游戏设置", _options)
    _menu_button("制作与许可", _credits)
    _menu_button("退出游戏", func(): get_tree().quit())
    var status := "怀声镇     /     二〇〇三年七月十七日"
    if continuing:
        var area: String = data.get("zone", "street")
        status = str(Game.ReturnFile.ZONES[area]) + "     /     %d 条记录" % data.found.size()
    resume_text = _word(status, Vector2(5,590), 16, Ink.MUTED, false)
    _word("Windows    ·    v" + str(ProjectSettings.get_setting("application/config/version")), Vector2(5,622), 13, Color("9aaea7"), false)
    buttons[0].grab_focus()

func _word(words: String, at: Vector2, points: int, tint: Color, headline: bool) -> Label:
    var label := Ink.label(menu, words, points, tint, headline)
    label.position = at
    return label

func _bar(x: float, y: float, w: float, h: float, tint: Color) -> void:
    var line := ColorRect.new()
    line.color = tint
    line.position = Vector2(x,y)
    line.size = Vector2(w,h)
    menu.add_child(line)

func _menu_button(words: String, action: Callable) -> void:
    var button := Button.new()
    button.text = words
    button.position = Vector2(3,344 + buttons.size() * 54)
    button.size = Vector2(330,49)
    button.alignment = HORIZONTAL_ALIGNMENT_LEFT
    button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    Ink.type(button, 24, Ink.TEXT, true)
    for state in ["normal", "focus", "hover", "pressed"]:
        var color := Color.TRANSPARENT if state == "normal" else Color("e3bf7414")
        var style := Ink.box(color, Ink.GOLD, 0, 0)
        style.border_width_left = 0 if state == "normal" else 3
        style.content_margin_left = 24
        button.add_theme_stylebox_override(state,style)
    for state in ["focus","hover","pressed"]:
        button.add_theme_color_override("font_" + state + "_color", Ink.GOLD)
    button.pressed.connect(action)
    menu.add_child(button)
    buttons.append(button)

func _layout() -> void:
    if menu == null:
        return
    var view := get_viewport().get_visible_rect().size
    var scale_factor: float = minf(view.x/1210.0, view.y/710.0)
    menu.scale = Vector2.ONE * scale_factor
    menu.position = Vector2(maxf(view.x*0.08, (view.x-1700*scale_factor)*0.43), (view.y-685*scale_factor)*0.5)
    page.size = Vector2(minf(670, view.x-26), minf(672, view.y-26))
    page.position = (view - page.size) * 0.5

func _open(heading: String) -> VBoxContainer:
    menu.visible = false
    page.visible = true
    ink_layer.material.set_shader_parameter("heavy", true)
    for child in page.get_children():
        page.remove_child(child)
        child.queue_free()
    var wrap := Ink.inset(page,23,18)
    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation", 10)
    wrap.add_child(column)
    Ink.label(column,heading,26,Ink.PAPER,true)
    Ink.line(column)
    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    scroll.follow_focus = true
    Ink.scroll_bar(scroll)
    column.add_child(scroll)
    var body := VBoxContainer.new()
    body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    body.add_theme_constant_override("separation", 8)
    scroll.add_child(body)
    Ink.label(column,"Esc  返回标题画面",14,Ink.MUTED)
    _layout()
    return body

func _options(focus := "window") -> void:
    stage = "settings"
    var body := _open("游戏设置   /   左右键切换")
    OptionsView.build(body,options,_set_option,_close,focus)

func _set_option(key: String, direction: int) -> void:
    if key == "reset":
        options.values = Options.DEFAULTS.duplicate()
    else:
        options.cycle(key, direction)
    options.apply_to_window(get_window(), key in ["window", "reset"])
    desk.still = options.values.motion == 1
    desk.get_node("Dust").visible = not desk.still
    ink_layer.material.set_shader_parameter("still", desk.still)
    var saved := options.persist()
    _options(key)
    if not saved:
        Ink.label(page.get_child(0).get_child(0),"设置未能写入用户目录。",16,Ink.DANGER)

func _credits() -> void:
    stage = "credits"
    var body := _open("旧梦乡    /    广播里的人")
    var note := Ink.label(body, "AureliusWu     ·     第一案\n\n一段 2003 年留下的录音，一条没来得及播出的消息。\n\n第一人称民俗悬疑。含失踪题材、暗光场景和拟真电流声。游戏中的怀声镇、人物和“封声”习俗均属虚构。可在游戏设置中减少镜头运动。\n\nGodot 4.7.2   /   原创场景、角色、合成环境声\nNoto Sans SC 与 Noto Serif SC 字体子集\n\n许可与组件说明随 Windows 包提供。", options.body_size(), Ink.TEXT)
    note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    note.focus_mode = Control.FOCUS_ALL
    var back := Button.new()
    back.text = "返回标题画面"
    Ink.button(back,18)
    back.pressed.connect(_close)
    body.add_child(back)
    note.grab_focus()

func _close() -> void:
    var previous := stage
    stage = "menu"
    ink_layer.material.set_shader_parameter("heavy", false)
    page.visible = false
    menu.visible = true
    buttons[1 if previous == "settings" else 2].grab_focus()

func _input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo:
        if event.keycode == KEY_ESCAPE and stage != "menu":
            _close()
            get_viewport().set_input_as_handled()
        elif stage == "credits" and event.keycode in [KEY_ENTER,KEY_KP_ENTER]:
            _close()
            get_viewport().set_input_as_handled()

func _start() -> void:
    if busy:
        return
    busy = true
    var error := get_tree().change_scene_to_file("res://scenes/main.tscn")
    if error != OK:
        push_error("Cannot start investigation: " + str(error))
        busy = false

func _journey_start() -> void:
    for i in 14:
        await get_tree().process_frame
    await RenderingServer.frame_post_draw
    var args := OS.get_cmdline_user_args()
    var prefix := "route-"
    if args.has("--qa-case"):
        prefix = "case-paper-" if args.has("--paper") else "case-air-"
    var target := "user://qa/" + prefix + str(ProjectSettings.get_setting("application/config/version"))
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(target))
    var shot := get_viewport().get_texture().get_image()
    if shot == null or shot.is_empty() or shot.save_png(target + "/00_title.png") != OK:
        push_error("Title capture failed")
        get_tree().quit(1)
        return
    print("TITLE_OK: ", get_viewport().gui_get_focus_owner().text)
    for down in [true, false]:
        var key := InputEventKey.new()
        key.keycode = KEY_ENTER
        key.pressed = down
        Input.parse_input_event(key)
        if down:
            await get_tree().process_frame
