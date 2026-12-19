extends Node3D
## Case 01: 广播里的人 — investigation, dialogue, deduction. No combat.
const SaveStore = preload("res://scripts/save_store.gd")
const WorldBuilder = preload("res://scripts/world.gd")
const Soundscape = preload("res://scripts/sound/soundscape.gd")
const Ambience = preload("res://scripts/ambience.gd")
const Interviews = preload("res://scripts/interviews.gd")
const Interaction = preload("res://scripts/interaction.gd")
const Screenshots = preload("res://scripts/screenshots.gd")
const TapeSequence = preload("res://scripts/tape_sequence.gd")
const Landmarks = preload("res://scripts/landmarks.gd")
const CaseBoard = preload("res://scripts/case_board.gd")
const ConversationStage = preload("res://scripts/conversation_stage.gd")
const Inquiry = preload("res://scripts/inquiry.gd")
const Atmosphere = preload("res://scripts/sets/atmosphere.gd")
const Reconstruction = preload("res://scripts/case/reconstruction.gd")
const Archive = preload("res://scripts/ui/evidence/archive.gd")
const Darkroom = preload("res://scripts/darkroom/investigation.gd")
const CaseSequence = preload("res://scripts/case/return_investigation.gd")
const Scope = preload("res://scripts/ui/oscilloscope.gd")
const ReturnFile = preload("res://scripts/case/return_file.gd")
const Options = preload("res://scripts/options/player_options.gd")
const OptionsView = preload("res://scripts/options/options_view.gd")
const FieldHud = preload("res://scripts/ui/field_hud.gd")
const Folio = preload("res://scripts/ui/folio.gd")
const Timeline = preload("res://scripts/ui/timeline.gd")
const FieldRoutes = preload("res://scripts/case/field_routes.gd")
const TownMap = preload("res://scripts/ui/town_map.gd")
const Ink = preload("res://scripts/ui/ink.gd")
const EVIDENCE = preload("res://scripts/case/evidence.gd").ENTRIES
const REQUIRED := ["poster", "ledger", "log", "tape"]

@onready var player: CharacterBody3D = $Player
@onready var eye: Camera3D = $Player/Camera3D

var world
var ambience
var sound := Soundscape.new()
var current_zone: String = "street"
var collected: Dictionary = {}
var finished: bool = false
var save_path: String = SaveStore.CURRENT
var persistence_enabled: bool = true
var save_error: String = ""
var save_recovered: bool = false
var focus_id: String = ""
var active_witness: String = ""

var layer: CanvasLayer
var hud: FieldHud
var folio := Folio.new()
var options := Options.new()
var resume_zone := "street"
var page := ""
var normal_session := false
var continuation: CaseSequence
var darkroom: Darkroom
var archive: Archive
var reconstruction: Reconstruction
var lighting := Atmosphere.new()
var title_label: Label
var help_label: Label
var objective_label: Label
var prompt_label: Label
var crosshair: Label
var photo_notice: Label
var photo_busy: bool = false
var photo_notice_end: int = 0
var witness_panel_mode: bool = false
var tape_active: bool = false
var tape_step: int = -1
var modal: PanelContainer
var modal_stack: VBoxContainer
var navigation_label: Label
var guidance_enabled: bool = false
var map_pin := {}
var inquiry_thread: String = ""
var inquiry_pair: Array = []
var conversation_stage = ConversationStage.new()

func _ready() -> void:
    # No arbitrary script paths or player records are accepted by the QA modes.
    var args := OS.get_cmdline_user_args()
    if not args.has("--qa-persistence") and (args.has("--qa-journey") or args.has("--qa-case")):
        var full := args.has("--qa-case")
        persistence_enabled = full
        if full:
            var suffix := "paper" if args.has("--paper") else "air"
            var folder := "user://qa/case-" + suffix + "-" + str(ProjectSettings.get_setting("application/config/version"))
            save_path = folder.path_join("run-%d-%d.json" % [OS.get_process_id(), Time.get_unix_time_from_system()])
        var journey: Node = load("res://tests/journey_runner.gd").new()
        journey.set("full_case", full)
        journey.set("paper_outcome", args.has("--paper"))
        journey.set("game", self)
        get_tree().root.add_child.call_deferred(journey)
    # Fixed, opt-in QA entry: official export templates ignore --script overrides.
    # The runner only touches user://qa; ordinary launches keep the normal scene.
    if OS.get_cmdline_user_args().has("--qa-persistence") and not get_tree().has_meta("persistence_qa_active"):
        get_tree().set_meta("persistence_qa_active", true)
        var runner: Node = load("res://tests/persistence_runner.gd").new()
        get_tree().root.add_child.call_deferred(runner)
        queue_free()
        return
    # Layout follows the actual window, rather than a fixed 1280px canvas that
    # kept the wide conversation panel even in a physically narrow window.
    get_window().content_scale_size = Vector2i.ZERO
    get_window().min_size = Vector2i(640, 360)
    get_window().title = str(ProjectSettings.get_setting("application/config/name")) + " · v" + str(ProjectSettings.get_setting("application/config/version"))
    normal_session = persistence_enabled and save_path == SaveStore.CURRENT and get_tree().current_scene == self
    options.initialize(normal_session)
    options.apply_to_player(player, eye)
    if normal_session:
        options.apply_to_window(get_window(), true)
    continuation = CaseSequence.new(self)
    darkroom = Darkroom.new(self)
    archive = Archive.new(self)
    reconstruction = Reconstruction.new(self)
    _load_save()
    lighting.setup(self)
    world = WorldBuilder.new()
    world.name = "World"
    add_child(world)
    Soundscape.mix(options.values)
    add_child(sound)
    ambience = Ambience.new()
    ambience.name = "Ambience"
    add_child(ambience)
    _create_ui()
    _go_to(resume_zone, true)
    get_viewport().size_changed.connect(_resize_ui)
    tree_exiting.connect(conversation_stage.finish)
    if save_recovered:
        _show_notice("主记录无法读取，已从有效备份恢复调查进度。")
        _message("调查记录已恢复", "主记录无法读取，已从有效备份恢复调查进度。\n\n已恢复 " + str(collected.size()) + " 条线索。" + ("案件时间线已确认，可以继续回看笔记。" if finished else "按 J 可以回看已收集的证据，继续调查。"))
        return
    elif save_error != "":
        _message("调查记录暂时无法读取", save_error + "\n\n本次从镇口开始调查。")
        return
    if not collected.is_empty():
        var end_id := ReturnFile.ending(collected)
        var task := ReturnFile.goal(collected, finished)
        var next := str(task.get("detail", "你仍可以补全走访，回看卷宗，或在调查菜单里重新开始。"))
        if not end_id.is_empty():
            next = str(EVIDENCE[end_id]["name"]) + "\n\n" + next
        _message("续查  /  " + str(ReturnFile.ZONES[current_zone]), "已找回 %d 条记录。\n\n" % collected.size() + next + "\n\n按 J 看笔记，按 M 看地图。")
    else:
        _message("序  /  寄来的磁带", "2026 年夏。信箱里躺着一盘旧磁带，标签上是二十三年前的日期。\n\n广播员正念着一则寻人启事。磁带快转到头时，你听见自己的声音。\n\n“回来看看。”\n\n长途车停在怀声镇。街边的汽水还是五毛钱一瓶。", "arrival")

func _create_ui() -> void:
    layer = CanvasLayer.new()
    add_child(layer)
    hud = FieldHud.new()
    layer.add_child(hud)
    title_label = hud.location
    help_label = hud.controls
    photo_notice = hud.message
    objective_label = hud.objective
    navigation_label = hud.guidance
    crosshair = hud.crosshair
    prompt_label = hud.prompt
    hud.enhanced = options.values.contrast == 1
    modal = folio.setup(self, layer)

func _resize_ui() -> void:
    folio.layout()
    conversation_stage.reframe()

func _begin_modal(heading: String, witness_panel: bool = false, wide := false, plate := "") -> VBoxContainer:
    if not witness_panel:
        conversation_stage.finish()
        _set_witness_speaking("")
    if page == "sync":
        ambience.stop_tape()
    witness_panel_mode = witness_panel
    page = ""
    modal_stack = folio.show(heading, witness_panel, wide, plate)
    hud.set_modal(true)
    focus_id = ""
    player.can_move = false
    player.velocity = Vector3.ZERO
    Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
    return modal_stack

func _add_text(parent: Node, value: String, minimum_height: float = 140.0) -> Label:
    return folio.paragraph(parent, value, minimum_height)

func _add_button(parent: Node, name: String, callback: Callable) -> Button:
    return folio.action(parent, name, callback)

func _focus_choice(button: Button) -> void:
    folio.focus(button)

func _message(title: String, content: String, plate := "") -> void:
    var stack := _begin_modal(title, false, false, plate)
    _add_text(stack, content, 270)
    _add_button(stack, "继续", Callable(self, "_close_modal"))

func _close_modal() -> void:
    inquiry_thread = ""
    inquiry_pair.clear()
    conversation_stage.finish()
    if page == "sync":
        ambience.stop_tape()
    continuation.reset()
    if tape_active:
        tape_active = false
        tape_step = -1
        ambience.stop_tape()
        _set_mood(collected.has("tape"))
    _set_witness_speaking("")
    options.stop_voice()
    page = ""
    folio.hide()
    hud.set_modal(false)
    _update_location_label()
    _update_objective()
    player.can_move = true
    Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _menu() -> void:
    var stack := _begin_modal("调查菜单")
    _add_button(stack, "继续调查", Callable(self, "_close_modal"))
    if save_error != "":
        _add_text(stack, "调查进度暂未保存 · " + save_error, 64)
        _add_button(stack, "重试保存当前调查", Callable(self, "_retry_save"))
    _add_button(stack, "调查笔记", Callable(self, "_journal"))
    _add_button(stack, "怀声镇地图", _town_map)
    _add_button(stack, "操作与方位提示", Callable(self, "_controls"))
    _add_button(stack, "画面、操作与声音", _options)
    _add_button(stack, "制作与许可", _credits)
    _add_button(stack, "重新开始调查", Callable(self, "_confirm_restart"))
    if normal_session:
        _add_button(stack, "返回标题画面", _return_to_title)
    _add_button(stack, "退出游戏", _exit_game)

func _return_to_title() -> void:
    if not normal_session or (save_error != "" and not _save()):
        _menu()
        return
    options.stop_voice()
    if get_tree().change_scene_to_file("res://scenes/title.tscn") != OK:
        _message("标题暂时无法打开", "本次调查仍然保留，可继续游玩。")

func _credits() -> void:
    var stack := _begin_modal("旧梦乡  /  广播里的人")
    _add_text(stack, "第一案    广播里的人\nAureliusWu    ·    Hollow\n\n虚构的怀声镇，二〇〇三年夏。剧中人物、地点及“封声”习俗均为虚构。\n\nGodot 4.7.2   /   三维场景、人物与合成音效\n美术使用 OpenAI 图像生成工具制作。配乐取材于 1804 年版《茉莉花》和《中国流行曲》第二首，重新编配演奏。\n文字采用 Noto Sans SC 与 Noto Serif SC 的字重子集。开启广播读白时调用本机中文语音。\n\n随包附有程序、字体与引擎许可。")
    _add_button(stack, "继续走访", _close_modal)
    _add_button(stack, "调查菜单", _menu)

func _exit_game() -> void:
    if save_error != "" and not _save():
        var stack := _begin_modal("有尚未保存的记录")
        _add_text(stack, save_error + "\n退出将失去本次未能保存的进度。")
        _add_button(stack, "返回调查菜单", _menu)
        _add_button(stack, "放弃未保存的进度并退出", func(): get_tree().quit())
        return
    get_tree().quit()

func _options(focus: String = "window") -> void:
    var stack := _begin_modal("设置   /   左右键切换")
    page = "settings"
    var selected := OptionsView.build(stack, options, _change_option, _menu, focus)
    _focus_choice.call_deferred(selected)

func _change_option(key: String, direction: int) -> void:
    options.stop_voice()
    if key == "reset":
        options.values = Options.DEFAULTS.duplicate()
    else:
        options.cycle(key, direction)
    options.apply_to_player(player, eye)
    options.apply_to_window(get_window(), key in ["window", "reset"])
    Soundscape.mix(options.values)
    hud.enhanced = options.values.contrast == 1
    if key in ["quality", "motion", "reset"]:
        world.reduced = options.values.motion == 1
        world.quality = options.values.quality
        world.build_zone(current_zone)
        _set_mood(collected.has("tape"))
    if not options.persist():
        _show_notice("设置仅在本次游戏生效，无法写入配置文件。")
    _options(key)

func _town_map() -> void:
    var stack := _begin_modal("旧街地图", false, true)
    page = "map"
    var chart := TownMap.new()
    chart.setup(self)
    chart.destination.connect(_track_location)
    stack.add_child(chart)
    var task := tracked_goal()
    _add_text(stack, str(task.get("detail", "结案后仍可继续走访和关联证据。")))
    _add_button(stack, "收起地图  ·  M", _close_modal)
    if not map_pin.is_empty():
        _add_button(stack, "清除标记 · 恢复主线指路", _track_location.bind(""))
    _add_button(stack, "选择走访地点", _choose_route)
    _add_button(stack, "查阅笔记  ·  J", _journal)

func _choose_route() -> void:
    var stack := _begin_modal("走访标记")
    _add_text(stack, "选一个地点，沿箭头步行前往。新记录归档后自动恢复主线指路。")
    for key in FieldRoutes.LABELS:
        var pin := FieldRoutes.choose(key, collected, finished)
        var note: String = "" if pin.name == FieldRoutes.LABELS[key] else "    /    " + str(pin.name)
        _add_button(stack, str(FieldRoutes.LABELS[key]) + note, _track_location.bind(key))
    _add_button(stack, "返回地图", _town_map)

func _track_location(key: String) -> void:
    map_pin = FieldRoutes.choose(key, collected, finished)
    guidance_enabled = true
    _close_modal()
    _update_navigation()

func tracked_goal() -> Dictionary:
    if map_pin.get("key","") == "roll":
        map_pin = FieldRoutes.choose("roll",collected,finished)
    if not map_pin.is_empty():
        if collected.has(map_pin.watch) or (map_pin.watch == "" and map_pin.zone == current_zone and current_zone != "street"):
            map_pin.clear()
        else:
            return map_pin
    return ReturnFile.goal(collected, finished)

func _controls() -> void:
    var stack := _begin_modal("操作与方位提示")
    _add_text(stack, "WASD 移动 · 鼠标观察 · Shift 快走\nE / F 调查准星前的物件 · J 调查笔记 · M 地图\nH 开关方位提示 · F12 截图 · Esc 关闭面板 / 调查菜单\n\n对话和笔记可以用鼠标滚轮翻页，也可以用 Tab / 方向键逐条阅读证据、选择选项，Enter 确认。\n\n地图上可以点地名或用键盘选走访目标。标记只负责指路，收录记录后自动切回主线。", 240)
    _add_button(stack, "关闭方位提示" if guidance_enabled else "开启方位提示", Callable(self, "_toggle_guidance"))
    _add_button(stack, "返回菜单", Callable(self, "_menu"))

func _toggle_guidance() -> void:
    guidance_enabled = not guidance_enabled
    _controls()

func _confirm_restart() -> void:
    var stack := _begin_modal("重新开始调查？")
    _add_text(stack, "从镇口重新开始将清空本次调查和结案选择。旧进度仅保留到下一次自动保存。", 130)
    _add_button(stack, "保留当前调查 · 返回菜单", Callable(self, "_menu"))
    _add_button(stack, "确认重新开始", Callable(self, "_restart_case"))

func _restart_case() -> void:
    # First checkpoint all current clues, including any that previously failed to save.
    # Commit a clean session before changing any in-memory investigation or scene.
    if not _save():
        _message("暂时无法重新开始", "当前调查未能保存，进度仍保留在本次游戏中。\n\n" + save_error)
        return
    if not _persist({"found": [], "finished": false}):
        _message("暂时无法重新开始", "新调查未能保存，当前调查进度已保留。\n\n" + save_error)
        return
    collected.clear()
    sound.reset()
    map_pin.clear()
    guidance_enabled = false
    finished = false
    resume_zone = "street"
    save_recovered = false
    inquiry_thread = ""
    inquiry_pair.clear()
    _close_modal()
    _go_to("street", true)
    _message("重新抵达 · 怀声镇", "你又站在镇口。左侧木告示栏上，寻人启事的印章仍然异常鲜红。\n\nWASD 移动，E 调查。需要方向时可以按 H，按 J 整理笔记。")

func _go_to(zone: String, initial: bool = false) -> void:
    continuation.reset()
    options.stop_voice()
    page = ""
    inquiry_thread = ""
    inquiry_pair.clear()
    conversation_stage.finish()
    if ambience != null:
        ambience.stop_tape()
    active_witness = ""
    focus_id = ""
    prompt_label.text = ""
    tape_active = false
    tape_step = -1
    var previous: String = current_zone
    if not ReturnFile.ZONES.has(zone):
        return
    current_zone = zone
    world.haunted = collected.has("tape")
    world.resolution = ReturnFile.ending(collected)
    world.reduced = options.values.motion == 1
    world.quality = options.values.quality
    world.found = collected
    world.build_zone(zone)
    _set_mood(world.haunted)
    ambience.play_zone(zone)
    sound.enter(zone, world.haunted, world.resolution != "")
    match zone:
        "street":
            var spawn := Vector3(0, 1.01, 18)
            if not initial:
                match previous:
                    "shop": spawn = Vector3(-3.4, 1.01, 4)
                    "radio": spawn = Vector3(3.4, 1.01, -8)
                    "shrine": spawn = Landmarks.SHRINE_RETURN
                    "school": spawn = Landmarks.SCHOOL_RETURN
                    "ferry": spawn = Landmarks.FERRY_RETURN
                    "studio": spawn = Landmarks.STUDIO_RETURN
            player.global_position = spawn
        _:
            player.global_position = Vector3(0, 1.01, 3.1)
    player.velocity = Vector3.ZERO
    player.safe_position = player.global_position
    player.rotation.y = 0
    if zone == "street" and previous == "shrine" and not initial:
        player.rotation.y = PI
    elif zone == "street" and previous in ["shop", "radio", "school", "ferry", "studio"] and not initial:
        player.rotation.y = -PI * 0.5 if previous in ["shop", "ferry"] else PI * 0.5
    eye.rotation = Vector3.ZERO
    _update_location_label()
    _update_objective()
    # The first return to town after hearing the private recording is a quiet, one-shot anomaly.
    if not initial and zone == "street" and collected.has("tape") and not collected.has("town_echo"):
        collected["town_echo"] = true
        _save()
        ambience.play_radio_anomaly()
        _message("异常记录 · 失声的广播", str(EVIDENCE["town_echo"]["text"]))
        options.speak("怀声镇的乡亲，请不要回答。")
    elif not initial and previous != zone and not collected.is_empty():
        _save()

func _apply_resolution() -> void:
    world.resolution = ReturnFile.ending(collected)
    world.build_zone(current_zone)
    _set_mood(true)

func _set_mood(unstable: bool) -> void:
    lighting.adjust(current_zone, unstable, ReturnFile.ending(collected), options.values.quality, options.values.motion == 1)

func _update_objective() -> void:
    if objective_label == null:
        return
    var goal := tracked_goal()
    if goal.is_empty():
        objective_label.text = "案卷已结  ·  J 回看调查"
        return
    var destination: String = goal["zone"]
    var target: String = goal["name"]
    if destination != "" and destination != current_zone:
        target = ("前往" if current_zone == "street" else "出门去") + str(ReturnFile.ZONES[destination])
        if destination == "street":
            target = "返回旧街  ·  " + str(goal["name"])
    objective_label.text = ("标记  ·  " if not map_pin.is_empty() else "") + target

func _update_location_label() -> void:
    hud.set_zone(current_zone, collected, finished)

func _update_navigation() -> void:
    if not guidance_enabled or modal.visible:
        hud.guide("")
        return
    var next := ReturnFile.directions(tracked_goal(), current_zone)
    if next.is_empty() or next.get("zone", current_zone) == "":
        hud.guide(str(next.get("name", "按 J 回看卷宗")) + "   ·   H 关闭")
        return
    var delta: Vector3 = next["at"] - player.global_position
    var bearing: float = angle_difference(player.rotation.y, atan2(-delta.x, -delta.z))
    var direction := "前方"
    if absf(bearing) > PI * 0.72:
        direction = "身后"
    elif absf(bearing) > 0.40:
        direction = "左侧" if bearing > 0 else "右侧"
    var metres := ceili(Vector2(delta.x, delta.z).length())
    hud.guide(str(next["name"]) + "    " + direction + " " + str(metres) + " 米", bearing, true)

func _process(_delta: float) -> void:
    if hud == null:
        return
    _update_navigation()
    sound.listen(tape_active or page == "sync" or page == "tape", modal.visible and not sound.settled)
    if world.deck != null:
        world.deck.running = tape_active or page == "sync"
    if player.can_move and player.is_on_floor() and not modal.visible:
        ambience.walk(Vector2(player.velocity.x, player.velocity.z).length() * minf(_delta, 0.1))
    if photo_notice.visible and Time.get_ticks_msec() >= photo_notice_end:
        photo_notice.visible = false
        hud.queue_redraw()
    if modal.visible:
        return
    var selected: Dictionary = {}
    if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        selected = Interaction.choose(eye, world.hotspots, get_world_3d().direct_space_state)
    focus_id = str(selected.get("id", ""))
    var hint := str(selected.get("name", ""))
    if focus_id == "lab_envelope" and collected.has("lab_envelope"):
        hint = "重读冲印笔记"
    if focus_id == "tape" and collected.has("withdrawal_note"):
        hint = "核对磁带 B 面" if not collected.has("return_verified") else "查看广播控制台"
    if focus_id == "public_phone" and ReturnFile.allowed("last_letter", collected, finished) and not collected.has("last_letter"):
        hint = "打开退币口"
    hud.set_focus(hint, collected.has(focus_id))

func _notification(what: int) -> void:
    if what == NOTIFICATION_APPLICATION_FOCUS_OUT and normal_session and is_node_ready() and is_inside_tree() and not modal.visible:
        _menu()

func _input(event: InputEvent) -> void:
    if not is_node_ready() or modal == null:
        return
    if event is InputEventKey and event.pressed and not event.echo:
        if modal.visible and (darkroom.handle(event.keycode) or reconstruction.handle(event.keycode)):
            get_viewport().set_input_as_handled()
            return
        match event.keycode:
            KEY_F12: _capture_photo()
            KEY_ESCAPE:
                if modal.visible:
                    _close_modal()
                else:
                    _menu()
            KEY_J:
                if page == "journal":
                    _close_modal()
                elif not modal.visible or page == "map":
                    _journal()
                else:
                    return
            KEY_M:
                if page == "map":
                    _close_modal()
                elif not modal.visible or page == "journal":
                    _town_map()
                else:
                    return
            KEY_H when not modal.visible:
                guidance_enabled = not guidance_enabled
            KEY_E, KEY_F when not modal.visible and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
                # Recompute for this event; moving the camera and pressing E can
                # otherwise consume a stale hotspot cached during the last frame.
                var hit := Interaction.choose(eye, world.hotspots, get_world_3d().direct_space_state)
                if not hit.is_empty():
                    _interact(str(hit["id"]))
            _:
                if not modal.visible or not folio.page_key(event.keycode):
                    return
        get_viewport().set_input_as_handled()
    elif event is InputEventMouseButton and event.pressed and not modal.visible:
        if Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
            Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _capture_photo() -> void:
    if photo_busy:
        return
    photo_busy = true
    await RenderingServer.frame_post_draw
    var frame: Image = get_viewport().get_texture().get_image()
    var path: String = Screenshots.store(frame, current_zone,
        Time.get_datetime_string_from_system(), Time.get_ticks_msec())
    photo_busy = false
    hud.queue_redraw()
    photo_notice.visible = true
    photo_notice_end = Time.get_ticks_msec() + 4500
    if path == "":
        photo_notice.text = "截图保存失败：请检查用户目录写入权限"
    else:
        photo_notice.text = "截图已保存：" + path

func _interact(id: String) -> void:
    match id:
        "enter_shop": _go_to("shop")
        "enter_radio": _go_to("radio")
        "enter_shrine": _go_to("shrine")
        "enter_school": _go_to("school")
        "enter_ferry": _go_to("ferry")
        "enter_studio": _go_to("studio")
        "ferry_tray": continuation.tray()
        "raincoat","enlarger","lightbox","lab_envelope": darkroom.act(id)
        "exit": _go_to("street")
        "npc_shop", "npc_radio": _interview(id)
        "public_phone": _inspect_phone()
        _: _investigate(id)

func _tape_intro() -> void:
    tape_active = false
    tape_step = -1
    var stack := _begin_modal("磁带机  /  返送线路" if collected.has("withdrawal_note") else "21:47 · 内线监听磁带")
    if collected.has("withdrawal_note"):
        _add_text(stack, "A 面  ·  失踪当夜的内线监听\nB 面  ·  从东岸打回的电话")
        continuation.console_actions(stack)
        _add_button(stack, "复听 A 面 · 按下播放键", _tape_start)
        _add_button(stack, "离开控制台", _close_modal)
        return
    var opening: String = "桌上躺着一盘褪色的录音带。你摸到一行日期：2003.7.17。\n\n" + \
        "陈站长说：『只有值班室听得到。全镇喇叭是后来才开的。』\n\n" + \
        "磁带分为四段，你可逐段监听，或跳过演出直接记下时间线。"
    _add_text(stack, opening, 215.0)
    _add_button(stack, "按下播放键", Callable(self, "_tape_start"))
    _add_button(stack, "跳过演出 · 记录内容", Callable(self, "_tape_complete"))
    _add_button(stack, "暂不播放", Callable(self, "_close_modal"))

func _tape_start() -> void:
    tape_active = true
    tape_step = 0
    _show_tape_beat()

func _show_tape_beat() -> void:
    if not tape_active:
        return
    var beat: Dictionary = TapeSequence.beat(tape_step)
    if beat.is_empty():
        return
    if tape_step == TapeSequence.count() - 1 and not collected.has("log") and not collected.has("radio_testimony"):
        beat = beat.duplicate()
        beat.scene = "话音停下，磁带还在转。窗外的日光灯暗了一瞬。\n\n这盘磁带只记录了值班室里的声音。公开播报的时间要另查值班日志。"
        beat.caption = "【记录完毕  ·  内线监听 21:47】"
    var stack := _begin_modal("监听录音 · " + str(beat["clock"]))
    stack.add_theme_constant_override("separation", 10)
    _add_text(stack, str(beat["marker"]) + "\n\n" + str(beat["scene"]) + \
        "\n\n" + str(beat["caption"]), 165.0)
    var wave := Scope.new()
    wave.cassette = true
    wave.reduced = options.values.motion == 1
    stack.add_child(wave)
    var stage_label: String = "监听进度  " + str(tape_step + 1) + " / " + str(TapeSequence.count())
    _add_text(stack, stage_label, 24.0)
    _add_button(stack, "记录线索并结束" if tape_step == TapeSequence.count() - 1 \
        else "继续监听", Callable(self, "_tape_next"))
    _add_button(stack, "停止播放 · 暂不记录", Callable(self, "_close_modal"))
    if tape_step >= 2:
        _set_mood(true)
    ambience.play_tape_stage(TapeSequence.cue(tape_step))
    wave.from_pcm(ambience.event_player)
    if tape_step == 2:
        options.speak("有人替我回家了。")

func _tape_next() -> void:
    if not tape_active:
        return
    if tape_step < TapeSequence.count() - 1:
        tape_step += 1
        _show_tape_beat()
    else:
        _tape_complete()

func _tape_complete() -> void:
    var was_new: bool = not collected.has("tape")
    _close_modal()
    if was_new:
        collected["tape"] = true
        _save()
        _update_objective()
        world.haunted = true
        world.build_zone(current_zone)
        _set_mood(true)
        ambience.play_radio_anomaly()
    var message: String = str(EVIDENCE["tape"]["text"])
    message += "\n\n21:47 是广播站的内线监听，不是对全镇的公开播报。"
    if not was_new:
        message += "\n\n（已收录至调查笔记 · 允许复听）"
    elif _ready_to_deduce():
        message += "\n\n四条关键线索已齐，按 J 打开笔记进行推理。"
    archive.read("tape",message)

func _inspect_phone() -> void:
    if collected.has("phone_whisper") and continuation.letter():
        return
    if not collected.has("tape"):
        _message("镇中心 · 公用电话", "电话听筒冰凉，没有拨号音。机身上写着：『九月起撤机』。")
        return
    if not collected.has("phone_whisper"):
        collected["phone_whisper"] = true
        _save()
        ambience.play_radio_anomaly()
    archive.read("phone_whisper")

func _set_witness_speaking(person: String) -> void:
    if world != null and active_witness != "":
        var old: Node = world.get_node_or_null("Witness_" + active_witness)
        if old != null:
            old.set("speaking", false)
    active_witness = person
    if world != null and person != "":
        var actor: Node = world.get_node_or_null("Witness_" + person)
        if actor != null:
            actor.set("speaking", true)

func _interview(person: String) -> void:
    if not Interviews.PEOPLE.has(person):
        return
    _set_witness_speaking(person)
    var actor: Node3D = world.get_node_or_null("Witness_" + person)
    if actor != null:
        conversation_stage.reduced_motion = options.values.motion == 1
        conversation_stage.begin(actor, eye)
    var witness: Dictionary = Interviews.PEOPLE[person]
    var stack := _begin_modal(str(witness.get("short_name", witness["name"])), true)
    _add_text(stack, str(witness["intro"]), 80.0)
    continuation.interview_action(stack, person)
    for topic in witness["topics"]:
        var id: String = str(topic["id"])
        var question: String = str(topic["label"])
        if person == "npc_shop" and id == "ledger" and not collected.has("ledger"):
            question = "问：失踪以后，还有人来赊账吗？"
        elif person == "npc_radio" and id == "tape" and not collected.has("tape"):
            question = "问：那晚最早的声音从哪里来？"
        _add_button(stack, question, Callable(self, "_interview_topic").bind(person, id))
    for item in Inquiry.FOLLOWUPS.get(person, []):
        if Inquiry.has_all(collected, item["requires"]):
            var label: String = str(item["label"])
            if collected.has(item["result"]):
                label += " · 已记录"
            _add_button(stack, label, Callable(self, "_present_evidence").bind(person, str(item["id"])))
    darkroom.interview(stack,person)
    _add_button(stack, "结束问话", Callable(self, "_close_modal"))

func _interview_topic(person: String, topic_id: String) -> void:
    if not Interviews.PEOPLE.has(person):
        return
    _set_witness_speaking(person)
    var witness: Dictionary = Interviews.PEOPLE[person]
    for topic in witness["topics"]:
        if str(topic["id"]) != topic_id:
            continue
        var clue: String = str(topic.get("evidence", ""))
        if clue != "" and EVIDENCE.has(clue) and not collected.has(clue):
            collected[clue] = true
            _save()
        var suffix: String = "\n\n（证词已收入调查笔记）" if clue != "" else ""
        var stack := _begin_modal(str(witness.get("short_name", witness["name"])), true)
        _add_text(stack, str(topic["text"]) + suffix, 120.0)
        _add_button(stack, "继续问话", Callable(self, "_interview").bind(person))
        _add_button(stack, "结束问话", Callable(self, "_close_modal"))
        return

func _investigate(id: String) -> void:
    if id == "poster" and not ReturnFile.ending(collected).is_empty():
        var sign := "七月十七日寻找的孩子，当晚已经与家人会合。"
        sign += "\n\n“谢谢各位，都回家吧。”\n\n一扇窗户关了，另一扇窗户里的收音机还亮着。" if collected.has("end_air") else "\n\n“再听见有人借她的名字敲门，请先问清来意。”\n\n纸背上的墨已经干了。"
        _message("撤寻更正", sign)
        _add_button(modal_stack, "回看当年的寻人启事", _message.bind(EVIDENCE.poster.name, EVIDENCE.poster.text))
        return
    if id == "tape":
        _tape_intro()
        return
    if id not in ["poster", "ledger", "log", "ritual", "calendar", "broadcast_notice", "tablet",
            "school_register", "school_notebook", "ferry_manifest"]:
        return
    var first_time: bool = not collected.has(id)
    collected[id] = true
    if first_time:
        ambience.effect("drawer")
        _save()
    _update_objective()
    var data: Dictionary = EVIDENCE[id]
    var message: String = data["text"]
    if not first_time:
        message += "\n\n（已收录至调查笔记）"
    elif not finished and _ready_to_deduce():
        message += "\n\n关键时间线已齐全。按 J 打开笔记，可以开始第一次推理。"
    archive.read(id,message)

func _ready_to_deduce() -> bool:
    for id in REQUIRED:
        if not collected.has(id):
            return false
    return true

func _journal() -> void:
    var stack := _begin_modal("调查笔记 · 时间线", false, true)
    page = "journal"
    var timeline := Timeline.new()
    timeline.found = collected
    timeline.scale_text = options.values.text
    timeline.verified = finished
    folio.add_side(timeline)
    _add_text(stack, "关键证据 " + str(_required_found()) + " / 4  ·  已记录 " + str(collected.size()) + " 条线索", 30)
    continuation.journal_actions(stack)
    if _ready_to_deduce():
        _add_button(stack, "回顾时间推理" if finished else "整理时间线 · 开始推理", _deduction if finished else reconstruction.begin)
    else:
        _add_text(stack, "还需调查：" + CaseBoard.missing(collected), 58)
    _add_button(stack, "证据关联板", Callable(self, "_inquiry_board"))
    darkroom.journal(stack)
    _add_button(stack, "调查线索 · 下一步去哪里", Callable(self, "_inquiry_leads"))
    _add_button(stack, "回看调查卷宗", Callable(self, "_dossier"))
    _add_button(stack, "原件夹 · 翻看实物", archive.catalog)
    if finished:
        _add_button(stack, "重排四份记录", reconstruction.begin)
    _add_button(stack, "查看证据摘录", Callable(self, "_journal_evidence"))
    if CaseBoard.can_crosscheck(collected):
        _add_button(stack, "回看账本互证" if collected.has("ledger_crosscheck") else "核对账本与证词", Callable(self, "_crosscheck"))
    elif collected.has("ledger"):
        _add_text(stack, "可选调查 · 账本的署名仍有疑点，向吴婶询问 7 月 20 日。", 58)
    if _can_corroborate():
        _add_button(stack, "回看小学互证" if collected.has("identity_check") else "对照小学交接簿与人证", Callable(self, "_corroboration"))
    var compact := _add_text(stack, CaseBoard.timeline(collected), 180)
    compact.visible = not timeline.visible
    timeline.visibility_changed.connect(func():
        if is_instance_valid(compact) and is_instance_valid(timeline):
            compact.visible = not timeline.visible
    )
    _add_button(stack, "怀声镇地图  ·  M", _town_map)
    _add_button(stack, "返回调查", Callable(self, "_close_modal"))

func _journal_evidence() -> void:
    var stack := _begin_modal("调查笔记 · 证据摘录")
    _add_button(stack, "返回时间线", Callable(self, "_journal"))
    var evidence_list := VBoxContainer.new()
    evidence_list.add_theme_constant_override("separation", 10)
    evidence_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    stack.add_child(evidence_list)
    # Keep the text in place when moving the reading marker between entries.
    var paper := StyleBoxFlat.new()
    paper.set_content_margin_all(8.0)
    paper.bg_color = Color(0.85, 0.87, 0.83, 0.04)
    var marker := paper.duplicate() as StyleBoxFlat
    marker.bg_color = Color(0.98, 0.83, 0.58, 0.13)
    marker.border_color = Color(0.98, 0.83, 0.58)
    marker.border_width_left = 3
    var discovered_count: int = 0
    for id in EVIDENCE.keys():
        if not collected.has(id):
            continue
        discovered_count += 1
        var item: Dictionary = EVIDENCE[id]
        var entry := _add_text(evidence_list, "【" + item["name"] + "】\n" + item["text"], 82)
        entry.focus_mode = Control.FOCUS_ALL
        entry.add_theme_stylebox_override("normal", paper)
        entry.focus_entered.connect(entry.add_theme_stylebox_override.bind("normal", marker))
        entry.focus_exited.connect(entry.add_theme_stylebox_override.bind("normal", paper))
    if discovered_count == 0:
        _add_text(evidence_list, "还没有收集任何线索。先调查街道上的寻人启事。", 100)
    _add_button(stack, "返回调查", Callable(self, "_close_modal"))

func _crosscheck(feedback: String = "") -> void:
    if not CaseBoard.can_crosscheck(collected):
        return
    var stack := _begin_modal("证词核对 · 姓名与本人")
    if feedback != "":
        _add_text(stack, feedback, 62)
    _add_text(stack, "账本上写着：7 月 20 日，林小禾赊购汽水。\n吴婶说：没有看见本人，是丈夫隔着卷帘门听人报了名字。\n\n这两条记录能够共同证明什么？", 150)
    _add_button(stack, "A. 林小禾本人在失踪三天后回来了", func(): _crosscheck_answer("A"))
    _add_button(stack, "B. 有人报出了她的名字，身份仍未确认", func(): _crosscheck_answer("B"))
    _add_button(stack, "C. 账本的日期一定写错了", func(): _crosscheck_answer("C"))
    _add_button(stack, "返回时间线", Callable(self, "_journal"))

func _crosscheck_answer(selection: String) -> void:
    if not CaseBoard.can_crosscheck(collected):
        return
    if selection != "B":
        _crosscheck("核对尚未成立 · 报出名字不等于本人在场；现有记录也不足以断言日期写错。")
        return
    var fresh: bool = not collected.has("ledger_crosscheck")
    collected["ledger_crosscheck"] = true
    if fresh:
        _save()
    var stack := _begin_modal("互证完成 · 名字不能证明身份")
    _add_text(stack, str(EVIDENCE["ledger_crosscheck"]["text"]), 200)
    _add_button(stack, "返回时间线", Callable(self, "_journal"))
    _add_button(stack, "返回调查", Callable(self, "_close_modal"))

func _can_corroborate() -> bool:
    return collected.has("school_register") and collected.has("ledger") and collected.has("shop_testimony")

func _corroboration() -> void:
    if not _can_corroborate():
        return
    var stack := _begin_modal("证词互证 · 7 月 20 日的小卖部")
    _add_text(stack,
        "20:43，林小禾被登记离开学校。\n21:10，寻人启事发布。\n7 月 20 日，账本出现她的名字。\n\n吴婶说，丈夫只隔着卷帘门听到对方自报姓名。\n\n这几份材料能够证明什么？", 185)
    _add_button(stack, "A. 账本证明林小禾三天后回过小卖部", func(): _corroboration_answer("A"))
    _add_button(stack, "B. 只有姓名记录，无法确认喊话者身份", func(): _corroboration_answer("B"))
    _add_button(stack, "返回调查笔记", Callable(self, "_journal"))

func _corroboration_answer(choice: String) -> void:
    if not _can_corroborate():
        return
    if choice != "B":
        _message("互证不成立",
            "账本是记账的证明，未必是目击的证明。吴婶甚至没有看到喊话的人。再核对一次“是谁记下名字”和“谁真正出现”。")
        return
    var first: bool = not collected.has("identity_check")
    collected["identity_check"] = true
    if first:
        _save()
    _update_objective()
    _message("证据互证完成", str(EVIDENCE["identity_check"]["text"]) +
        "\n\n结论已收入笔记。这一层疑点得到合理解释，但无法确认林小禾真正去了哪里。")

func _required_found() -> int:
    var n: int = 0
    for id in REQUIRED:
        if collected.has(id):
            n += 1
    return n

func _deduction(feedback: String = "") -> void:
    if not _ready_to_deduce():
        return
    var stack := _begin_modal("推理 · 时间不可能倒流")
    stack.add_theme_constant_override("separation", 10)
    if feedback != "":
        _add_text(stack, feedback, 58)
    _add_text(stack,
        "7 月 17 日的记录：\n21:10 报失踪 → 21:47 内线录音 → 22:16 全镇播报\n\n广播究竟扮演了什么角色？", 120)
    _add_button(stack, "A. 广播首次制造了模仿林小禾的声音", func(): _answer("A"))
    _add_button(stack, "B. 声音早已出现，广播只是将它传到了镇上", func(): _answer("B"))
    _add_button(stack, "C. 一切都是小卖部店主的恶作剧", func(): _answer("C"))
    _add_button(stack, "返回笔记", Callable(self, "_journal"))

func _answer(selection: String) -> void:
    if not _ready_to_deduce():
        return
    if selection != "B":
        _deduction("推理尚未成立 · 21:47 的录音早于 22:16 的公开播报。请分清记录声音和传播声音，再试一次。")
        return
    if finished:
        _message("上卷  /  时间复核", "21:47，内线已经录到声音。22:16，广播把它传到了镇上。\n\n" + str(ReturnFile.goal(collected, true).get("detail", "更正已发出。调查卷宗中保留了你的决定。")))
        _add_button(modal_stack, "回到调查笔记", _journal)
        return
    finished = true
    ambience.play_last_call()
    _save()
    _update_location_label()
    _update_objective()
    var witness_note: String = ""
    if collected.has("shop_testimony") and collected.has("radio_testimony"):
        witness_note = "\n\n你还确认了两条容易被误读的证词：账本只能证明有人叫了小禾的名字，内线录音不等于全镇广播。"
    if collected.has("identity_check"):
        witness_note += "\n\n你核对了暑期播音训练的交接簿：20:30 下课、20:43 离校。那张三天后的赊账单，仍不是小禾回来的目击证明。"
    if collected.has("ledger_crosscheck"):
        witness_note += "\n\n你在账本署名旁画了一道铅笔线。门外的人会说她的名字，却始终没有人看见她的脸。"
    _message("上卷  /  广播之后",
        "你终于确定：广播并不是那段声音的起点。\n\n21:47，与小禾一样的声音已经出现在内线录音中。\n22:16，那段声音经广播传遍了怀声镇。\n\n" + _epilogue_setting() + "\n\n『调查结束了。可以回家了。』\n\n你没有回答。小禾去了哪里，门外又是谁，仍然没有答案。" + witness_note + "\n\n下卷  ·  寻找撤寻记录。按 M 查看下一处走访地点。")
    options.speak("调查结束了。可以回家了。")
    _add_button(modal_stack, "整理调查卷宗", Callable(self, "_dossier"))

func _epilogue_setting() -> String:
    match current_zone:
        "radio": return "控制台的指示灯暗了一瞬。身后停播多年的喇叭里，传来与你一模一样的声音："
        "studio": return "暗房的红灯熄了，窗外的喇叭里忽然传来你自己的声音："
        "shop": return "柜台上的旧收音机忽然响了。没有人碰过旋钮，里面却传来与你一模一样的声音："
        "ferry": return "候船室的铁喇叭突然响了。水声里有人用你的声音说："
        "school": return "黑板前的旧喇叭忽然响了。空荡的教室里，传来与你一模一样的声音："
        "shrine": return "祠堂门外的喇叭忽然响了。隔着那道木门，你听见与你一模一样的声音："
        _: return "镇上的喇叭忽然响了。空荡的街道上，回荡着与你一模一样的声音："

func _show_notice(text: String) -> void:
    if photo_notice == null:
        return
    photo_notice.text = text
    hud.queue_redraw()
    photo_notice.visible = true
    photo_notice_end = Time.get_ticks_msec() + 10000

func _persist(data: Dictionary) -> bool:
    if not persistence_enabled:
        return true
    var store = SaveStore.new(EVIDENCE.keys(), REQUIRED)
    var success: bool = store.write_record(save_path, data)
    save_error = "" if success else store.last_error
    return success

func _save() -> bool:
    var success: bool = _persist({"found": collected.keys(), "finished": finished, "zone": current_zone})
    if not success:
        _show_notice("调查进度暂未保存：" + save_error + "。请保持游戏开启，排除存档目录问题后在菜单重试。")
    return success

func _retry_save() -> void:
    if _save():
        _show_notice("调查进度已保存。")
        _menu()

func _load_save() -> void:
    if not persistence_enabled:
        return
    var store = SaveStore.new(EVIDENCE.keys(), REQUIRED)
    var source: String = SaveStore.read_path() if save_path == SaveStore.CURRENT else save_path
    var record: Dictionary = store.load_record(source)
    save_recovered = store.recovered
    if record.is_empty():
        if FileAccess.file_exists(source):
            save_error = "未找到有效调查记录；原文件仍保留，当前从镇口开始。"
        return
    collected.clear()
    for id in record["data"]["found"]:
        collected[id] = true
    finished = record["data"]["finished"]
    resume_zone = str(record["data"].get("zone", "street"))

func _present_evidence(person: String, id: String) -> void:
    # No remote interviews: the player must be speaking to this witness here.
    if active_witness != person or world.get_node_or_null("Witness_" + person) == null:
        return
    var item: Dictionary = Inquiry.followup(person, id, collected)
    if item.is_empty():
        return
    var result: String = str(item["result"])
    if not collected.has(result):
        collected[result] = true
        _save()
    var stack := _begin_modal(str(item["label"]), true)
    _add_text(stack, str(item["text"]) + "\n\n（补充证词已收入调查笔记）", 180)
    _add_button(stack, "继续问话", Callable(self, "_interview").bind(person))
    _add_button(stack, "结束问话", Callable(self, "_close_modal"))

func _inquiry_board() -> void:
    inquiry_thread = ""
    inquiry_pair.clear()
    var stack := _begin_modal("证据关联板")
    _add_text(stack, "选一个疑点，再选两份已经发现的材料。\n材料相似时，仍需判断它们究竟证明了什么。", 64)
    for id in Inquiry.THREADS:
        var thread: Dictionary = Inquiry.THREADS[id]
        var state: String = "已归档" if collected.has(thread["result"]) else "可核对" if Inquiry.has_all(collected, thread["requires"]) else "待调查"
        _add_button(stack, str(thread["title"]) + " · " + state, Callable(self, "_inquiry_select").bind(str(id)))
    _add_button(stack, "返回时间线", Callable(self, "_journal"))

func _inquiry_select(id: String) -> void:
    if not Inquiry.THREADS.has(id):
        return
    inquiry_thread = id
    inquiry_pair.clear()
    _inquiry_picker()

func _inquiry_picker(feedback: String = "", focus_material: String = "") -> void:
    if not Inquiry.THREADS.has(inquiry_thread):
        return
    var stack := _begin_modal("关联 · " + str(Inquiry.THREADS[inquiry_thread]["title"]))
    _add_text(stack, feedback if feedback != "" else "选择两份材料 · 再点一次可取消。不同顺序不影响核对。", 50)
    for id in inquiry_pair:
        _add_text(stack, "已选：" + str(EVIDENCE[id]["name"]), 28)
    var count: int = 0
    for id in EVIDENCE:
        if not collected.has(id) or not Inquiry.is_material(id):
            continue
        count += 1
        var button := _add_button(stack, ("✓ " if inquiry_pair.has(id) else "＋ ") + str(EVIDENCE[id]["name"]), Callable(self, "_inquiry_toggle").bind(str(id)))
        button.tooltip_text = str(EVIDENCE[id]["text"])
        if id == focus_material:
            _focus_choice.call_deferred(button)
    if count == 0:
        _add_text(stack, "还没有可以关联的材料。先回镇口调查木告示栏。", 70)
    if inquiry_pair.size() == 2:
        _add_button(stack, "核对这两份材料", Callable(self, "_inquiry_compare"))
    _add_button(stack, "返回关联板", Callable(self, "_inquiry_board"))

func _inquiry_toggle(id: String) -> void:
    if not EVIDENCE.has(id) or not collected.has(id) or not Inquiry.is_material(id):
        return
    if inquiry_pair.has(id):
        inquiry_pair.erase(id)
    elif inquiry_pair.size() < 2:
        inquiry_pair.append(id)
    else:
        _inquiry_picker("已经选了两份。先取消一份，再换入其他材料。", id)
        return
    _inquiry_picker("", id)

func _inquiry_compare(feedback: String = "") -> void:
    if not Inquiry.valid_pair(inquiry_thread, inquiry_pair, collected):
        _inquiry_picker("这两份材料还不能回答所选疑点。可返回线索页，寻找对应记录或向证人问话。")
        return
    var thread: Dictionary = Inquiry.THREADS[inquiry_thread]
    var stack := _begin_modal("核对 · " + str(thread["title"]))
    if feedback != "":
        _add_text(stack, feedback, 65)
    for id in inquiry_pair:
        _add_text(stack, "【" + str(EVIDENCE[id]["name"]) + "】\n" + str(EVIDENCE[id]["text"]), 95)
    _add_text(stack, str(thread["question"]), 55)
    for i in range(thread["choices"].size()):
        _add_button(stack, str(thread["choices"][i]), Callable(self, "_inquiry_answer").bind(i))
    _add_button(stack, "重新选择材料", Callable(self, "_inquiry_picker"))
    _add_button(stack, "返回关联板", Callable(self, "_inquiry_board"))

func _inquiry_answer(choice: int) -> void:
    if not Inquiry.valid_pair(inquiry_thread, inquiry_pair, collected):
        return
    var thread: Dictionary = Inquiry.THREADS[inquiry_thread]
    var result: String = Inquiry.resolve(inquiry_thread, inquiry_pair, choice, collected)
    if result == "":
        _inquiry_compare("推断尚未成立 · " + str(thread["feedback"]))
        return
    if not collected.has(result):
        collected[result] = true
        _save()
    var stack := _begin_modal("关联归档 · " + str(thread["title"]))
    _add_text(stack, str(thread["text"]), 170)
    if inquiry_thread == "broadcast" and _ready_to_deduce() and not finished:
        _add_button(stack, "整理时间线 · 开始推理", reconstruction.begin)
    _add_button(stack, "继续核对其他疑点", Callable(self, "_inquiry_board"))
    _add_button(stack, "回看调查卷宗", Callable(self, "_dossier"))
    _add_button(stack, "返回调查", Callable(self, "_close_modal"))

func _inquiry_leads() -> void:
    var stack := _begin_modal("调查线索 · 下一步去哪里")
    _add_button(stack, "返回时间线", Callable(self, "_journal"))
    var task := ReturnFile.goal(collected, finished)
    if not task.is_empty():
        _add_text(stack, "当前疑点  /  " + str(task.name) + "\n" + str(task.detail))
    _add_text(stack, Inquiry.leads(collected), 190)
    _add_button(stack, "怀声镇地图  ·  M", _town_map)
    _add_button(stack, "返回调查", Callable(self, "_close_modal"))

func _dossier() -> void:
    var stack := _begin_modal("调查卷宗 · 广播里的人")
    _add_button(stack, "返回时间线", Callable(self, "_journal"))
    var end_id := ReturnFile.ending(collected)
    if not end_id.is_empty():
        _add_button(stack, "回看结案记录", continuation.epilogue)
    _add_text(stack, Inquiry.dossier(collected, finished), 240)
    for id in ["ferry_manifest", "ferry_receipt", "withdrawal_note", "return_track", "return_verified", "last_letter"]:
        if collected.has(id):
            _add_text(stack, "【" + str(EVIDENCE[id]["name"]) + "】\n" + str(EVIDENCE[id]["text"]))
    _add_button(stack, "继续核对证据", Callable(self, "_inquiry_board"))
    _add_button(stack, "查看尚可追查的线索", Callable(self, "_inquiry_leads"))
    _add_button(stack, "返回调查", Callable(self, "_close_modal"))
