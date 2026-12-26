extends Node3D
## Entry point. Main investigation remains a standalone scene for case tests.
const Passage = preload("res://scripts/ui/passage.gd")
const Listening = preload("res://scripts/title/listening.gd")
const Painting = preload("res://scripts/ui/illustration.gd")
const Rain = preload("res://scripts/title/rain.gd")
const Soundscape = preload("res://scripts/sound/soundscape.gd")
const COVER = preload("res://assets/paintings/monsoon.png")
const LETTERS = preload("res://assets/paintings/hollow.png")
const Desk = preload("res://scripts/title/desk.gd")
const Ink = preload("res://scripts/ui/ink.gd")
const Options = preload("res://scripts/options/player_options.gd")
const OptionsView = preload("res://scripts/options/options_view.gd")
const Store = preload("res://scripts/save_store.gd")
const Game = preload("res://scripts/game.gd")
const FILM = preload("res://assets/shaders/film.gdshader")
var listening: Listening
var desk: Desk
var scene_art: Painting
var showers: Rain
var sound: Soundscape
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
var title_text: TextureRect
var resume_text: Label

func _ready() -> void:
    var args := OS.get_cmdline_user_args()
    if args.has("--qa-persistence"):
        _start.call_deferred()
        return
    journey = args.has("--qa-journey") or args.has("--qa-case") or args.has("--qa-street")
    preview = preview or journey or args.has("--qa-title")
    var window := get_window()
    window.content_scale_size = Vector2i.ZERO
    window.min_size = Vector2i(640,360)
    window.title = str(ProjectSettings.get_setting("application/config/name")) + " · v" + str(ProjectSettings.get_setting("application/config/version"))
    options.initialize(not preview)
    options.apply_to_window(window, true)
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    Soundscape.mix(options.values)
    sound = Soundscape.new()
    scene_art = Painting.new()
    showers = Rain.new()
    add_child(sound)
    sound.cover()
    var canvas := CanvasLayer.new()
    add_child(canvas)
    canvas.add_child(scene_art)
    scene_art.display(COVER, Vector2(0.77,0.13), Vector2(0.79,0.13))
    canvas.add_child(showers)
    showers.still = options.values.motion == 1
    ink_layer = ColorRect.new()
    ink_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
    ink_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var material := ShaderMaterial.new()
    material.shader = FILM
    material.set_shader_parameter("is_title", true)
    material.set_shader_parameter("still", showers.still)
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
        data = store.load_profile().get("data", {})
    continuing = not data.get("found", []).is_empty() or not data.get("street_file", {}).get("facts",[]).is_empty()
    var filing := Ink.docket(menu, "录音档案    /    01", "2003 留存    ·    2026 走访", true)
    filing.position = Vector2(4,31)
    filing.size = Vector2(298,52)
    title_text = TextureRect.new()
    title_text.texture = LETTERS
    title_text.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    title_text.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    title_text.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    title_text.position = Vector2(-20,88)
    title_text.size = Vector2(378,140)
    title_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
    title_text.accessibility_name = "旧梦乡"
    menu.add_child(title_text)
    var frame := PanelContainer.new()
    frame.add_theme_stylebox_override("panel", Ink.box(Color("983d2c"), Color("e48552"), 1, 1))
    frame.position = Vector2(360,138)
    frame.size = Vector2(34,65)
    frame.rotation = -0.055
    menu.add_child(frame)
    var seal := Ink.label(frame, "卷\n一", 19, Ink.PAPER, true)
    seal.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    seal.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    _word("广  播  里  的  人", Vector2(4,246), 30, Ink.PAPER, true)
    _word("第一章   /   怀声镇    ·    旧街拾遗", Vector2(5,294), 15, Ink.MUTED, false)
    _bar(254,307,74,1,Color("ba9a6999"))
    _menu_button("继续调查" if continuing else "开始调查", _start)
    _menu_button("游戏设置", _options)
    _menu_button("配乐试听", _listening)
    _menu_button("制作与许可", _credits)
    _menu_button("番外｜屋檐下的第二声铃", _second_bell)
    _menu_button("退出游戏", func(): get_tree().quit())
    var status := "怀声镇    ·    七月十七日    /    雨"
    if continuing:
        var area: String = data.get("zone", "street")
        var count: int=data.get("street_file",{}).get("facts",[]).size()
        status = str(Game.ReturnFile.ZONES[area]) + "     /     %d 条记录" % data.found.size()
        if count>0:
            status = "%s    /    主案 %d 条    ·    街坊 %d 条"%[Game.ReturnFile.ZONES[area],data.found.size(),count]
    resume_text = _word(status, Vector2(5,597), 16, Ink.MUTED, false)
    _word("简体中文    /    v" + str(ProjectSettings.get_setting("application/config/version")), Vector2(5,627), 13, Color("9aaea7"), false)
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
    line.mouse_filter = Control.MOUSE_FILTER_IGNORE
    menu.add_child(line)

func _menu_button(words: String, action: Callable) -> void:
    var button := Button.new()
    button.text = words
    button.position = Vector2(3,320 + buttons.size() * 44)
    button.size = Vector2(330,41)
    button.alignment = HORIZONTAL_ALIGNMENT_LEFT
    button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    Ink.type(button, 24, Ink.TEXT, true)
    for state in ["normal", "focus", "hover", "pressed"]:
        var color := Color.TRANSPARENT if state == "normal" else (Color("ebcd8410") if state == "hover" else Color("ebcd8421"))
        var style := Ink.box(color, Ink.GOLD, 0, 0)
        style.border_width_left = 3 if state in ["focus", "pressed"] else 0
        style.border_width_bottom = 1 if state == "hover" else 0
        style.content_margin_left = 20
        button.add_theme_stylebox_override(state,style)
    for state in ["focus","hover","pressed"]:
        button.add_theme_color_override("font_" + state + "_color", Ink.PAPER if state == "hover" else Ink.GOLD)
    button.pressed.connect(action)
    menu.add_child(button)
    buttons.append(button)

func _layout() -> void:
    if menu == null:
        return
    var view := get_viewport().get_visible_rect().size
    var scale_factor: float = minf(view.x/1210.0, view.y/710.0)
    menu.scale = Vector2.ONE * scale_factor
    menu.position = Vector2(maxf(view.x*0.077, (view.x-1700*scale_factor)*0.37), (view.y-685*scale_factor)*0.5)
    page.size = Vector2(minf(670, view.x-26), minf(672, view.y-26))
    page.position = (view - page.size) * 0.5

func _open(heading: String) -> VBoxContainer:
    menu.visible = false
    scene_art.visible = false
    showers.visible = false
    sound.listen(false, true)
    if not is_instance_valid(desk):
        desk = Desk.new()
        desk.still = showers.still
        add_child(desk)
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
    Soundscape.mix(options.values)
    showers.still = options.values.motion == 1
    desk.still = showers.still
    desk.get_node("Dust").visible = not desk.still
    ink_layer.material.set_shader_parameter("still", desk.still)
    var saved := options.persist()
    _options(key)
    if not saved:
        Ink.label(page.get_child(0).get_child(0),"这次设置没能保存，下次打开可能会恢复原样。",16,Ink.DANGER)

func _listening() -> void:
    stage = "listening"
    var body := _open("怀声镇   /   配乐试听")
    sound.studio()
    listening = Listening.new()
    body.add_child(listening)
    listening.build(options,_close)

func _credits() -> void:
    stage = "credits"
    var body := _open("旧梦乡    /    广播里的人")
    var note := Ink.label(body, "AureliusWu     ·     第一案\n\n2003 年的寻人启事还在，广播站也留着当晚的值班簿。二十三年后，你沿着旧街，一家一家问过去。\n\n第一人称民俗悬疑。含失踪题材、暗光场景和拟真电流声。游戏中的怀声镇、人物和“封声”习俗均属虚构。可在游戏设置中减少镜头运动。\n\n模型和场景   /   Blender、Godot 4.7.2。头、颈及双手使用 MakeHuman Community 的 CC0 核心数据\n绘画   /   使用 OpenAI 图像生成工具制作\n配乐   /   《茉莉花》与《中国流行曲》第一、二首，取自 1804 年 John Barrow 版曲谱，重新编配演奏。\n《空座》及旧街物件声音使用 OpenAI Sound 生成并剪辑。\n字体   /   Noto Sans SC 与 Noto Serif SC 字体子集\n\n许可与组件说明随 Windows 包提供。", options.body_size(), Ink.TEXT)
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
    if is_instance_valid(listening):
        listening.get_parent().remove_child(listening)
        listening.queue_free()
        listening = null
        sound.cover()
    stage = "menu"
    ink_layer.material.set_shader_parameter("heavy", false)
    page.visible = false
    if is_instance_valid(desk):
        remove_child(desk)
        desk.queue_free()
        desk = null
    scene_art.visible = true
    showers.visible = not showers.still
    sound.listen(false, false)
    menu.visible = true
    buttons[{"settings": 1, "listening": 2, "credits": 3}.get(previous, 0)].grab_focus()

func _input(event: InputEvent) -> void:
    if options.handle_fullscreen(event, get_window()):
        get_viewport().set_input_as_handled()
        return
    if busy:
        get_viewport().set_input_as_handled()
        return
    if event is InputEventKey and event.pressed and not event.echo:
        if event.keycode == KEY_ESCAPE and stage != "menu":
            _close()
            get_viewport().set_input_as_handled()
        elif stage == "credits" and event.keycode in [KEY_ENTER,KEY_KP_ENTER]:
            _close()
            get_viewport().set_input_as_handled()

func _second_bell() -> void:
    if busy:
        return
    busy = true
    if get_tree().change_scene_to_file("res://scenes/second_bell.tscn") != OK:
        busy = false
        push_error("Cannot open second bell chapter")

func _start() -> void:
    if busy:
        return
    busy = true
    if is_instance_valid(ink_layer) and not preview and options.values.motion == 0:
        sound.fading = true
        var fade := create_tween().set_parallel(true)
        fade.tween_property(menu, "modulate:a", 0.0, 0.26)
        fade.tween_property(scene_art, "modulate", Color(0.09,0.13,0.16), 0.38)
        await fade.finished
    var card: CanvasLayer
    if is_instance_valid(ink_layer) and DisplayServer.get_name() != "headless" and RenderingServer.is_render_loop_enabled():
        menu.hide()
        card=Passage.present(self,"第一案   ·   广播里的人",true,not continuing)
        await RenderingServer.frame_post_draw
        if not continuing:
            await preload("res://scripts/sets/shop_preview.gd").prepare(self,int(options.values.quality))
    var error := get_tree().change_scene_to_file("res://scenes/main.tscn")
    if error != OK:
        if is_instance_valid(card):
            card.queue_free()
        push_error("Cannot start investigation: " + str(error))
        busy = false
        sound.fading = false
        menu.show()
        menu.modulate = Color.WHITE
        scene_art.modulate = Color.WHITE

func _exit_tree() -> void:
    if not busy:
        preload("res://scripts/render_exit.gd").finish()

func _journey_start() -> void:
    for i in 14:
        await get_tree().process_frame
    await RenderingServer.frame_post_draw
    var args := OS.get_cmdline_user_args()
    var prefix := "route-"
    if args.has("--qa-street"):
        prefix="street-alternate-" if args.has("--paper") else "street-primary-"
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
