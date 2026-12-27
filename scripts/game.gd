extends Node3D
## Case 01: 广播里的人 — investigation, dialogue, deduction. No combat.
const Passage = preload("res://scripts/ui/passage.gd")
const SaveStore = preload("res://scripts/save_store.gd")
const WorldBuilder = preload("res://scripts/world.gd")
const Soundscape = preload("res://scripts/sound/soundscape.gd")
const Ambience = preload("res://scripts/ambience.gd")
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
const Lines = preload("res://scripts/lines/investigation.gd")
const Darkroom = preload("res://scripts/darkroom/investigation.gd")
const CaseSequence = preload("res://scripts/case/return_investigation.gd")
const Brief = preload("res://scripts/case/investigation_brief.gd")
const Scope = preload("res://scripts/ui/oscilloscope.gd")
const ReturnFile = preload("res://scripts/case/return_file.gd")
const Options = preload("res://scripts/options/player_options.gd")
const FieldHud = preload("res://scripts/ui/field_hud.gd")
const Journal = preload("res://scripts/ui/journal/notebook.gd")
const WitnessInterview = preload("res://scripts/case/witness_interview.gd")
const MenuPages = preload("res://scripts/ui/menu/pages.gd")
const Folio = preload("res://scripts/ui/folio.gd")
const FieldRoutes = preload("res://scripts/case/field_routes.gd")
const EVIDENCE = preload("res://scripts/case/evidence.gd").ENTRIES
const REQUIRED := ["poster", "ledger", "log", "tape"]

@onready var player: CharacterBody3D = $Player
@onready var eye: Camera3D = $Player/Camera3D

const StreetWalk = preload("res://scripts/side_cases/walk.gd")
var neighbors: StreetWalk
var world
var ambience
var sound: Soundscape
var current_zone: String = "street"
var collected: Dictionary = {}
var finished: bool = false
var save_path: String = SaveStore.CURRENT
var persistence_enabled: bool = true
var save_error: String = "" # Only unsuccessful writes are retryable.
var load_warning: String = ""
var save_recovered: bool = false
var focus_id: String = ""
var active_witness: String = ""

var layer: CanvasLayer
var hud: FieldHud
var notebook: Journal
var interview: WitnessInterview
var menu_pages: MenuPages
var folio := Folio.new()
var options := Options.new()
var resume_zone := "street"
var page := ""
var normal_session := false
var prior_auto_quit := true
var continuation: CaseSequence
var lines: Lines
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
var crossing := false
var notice_seconds_left := 0.0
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
    if not args.has("--qa-persistence") and (args.has("--qa-journey") or args.has("--qa-case") or args.has("--qa-street")):
        var full := args.has("--qa-case")
        persistence_enabled = full or args.has("--qa-street")
        if full:
            var suffix := "paper" if args.has("--paper") else "air"
            var folder := "user://qa/case-" + suffix + "-" + str(ProjectSettings.get_setting("application/config/version"))
            save_path = folder.path_join("run-%d-%d.json" % [OS.get_process_id(), Time.get_unix_time_from_system()])
        elif args.has("--qa-street"):
            var lane:="alternate" if args.has("--paper") else "primary"
            var dir:="user://qa/street-"+lane+"-"+str(ProjectSettings.get_setting("application/config/version"))
            save_path=dir.path_join("visits.json")
            if not args.has("--qa-resume") and SaveStore.has_record_files(save_path):
                push_error("Use a fresh QA profile for the walk or --qa-resume to verify the earlier walk.")
                get_tree().quit(1)
                return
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
    lines = Lines.new(self)
    notebook = Journal.new(self)
    interview = WitnessInterview.new(self)
    menu_pages = MenuPages.new(self)
    archive = Archive.new(self)
    reconstruction = Reconstruction.new(self)
    neighbors=StreetWalk.new(self)
    _load_save()
    lighting.setup(self)
    world = WorldBuilder.new()
    world.name = "World"
    world.street_file=neighbors.file
    add_child(world)
    Soundscape.mix(options.values)
    sound = Soundscape.new()
    add_child(sound)
    ambience = Ambience.new()
    ambience.name = "Ambience"
    add_child(ambience)
    _create_ui()
    _go_to(resume_zone, true)
    get_viewport().size_changed.connect(_resize_ui)
    tree_exiting.connect(conversation_stage.finish)
    if normal_session:
        # X and Alt+F4 must flush a panned page and honour a failed write,
        # just like the menu. Leave test scenes and other chapters alone.
        prior_auto_quit = get_tree().auto_accept_quit
        get_tree().auto_accept_quit = false
        get_tree().root.close_requested.connect(_exit_game)
    if save_recovered:
        var warning:=load_warning if not load_warning.is_empty() else "主记录无法读取，已从有效备份恢复调查进度。"
        _show_notice("调查进度已从有效记录恢复，原文件已经保留。",8000)
        _message("调查记录已恢复",warning+"\n\n找回主案 %d 条、街坊记录 %d 条。按 J 可回看笔记。"%[collected.size(),neighbors.file.facts.size()])
        return
    elif not load_warning.is_empty():
        _message("调查记录暂时无法读取", load_warning)
        return
    if collected.is_empty() and not neighbors.file.facts.is_empty():
        _message("续查   /   旧街拾遗","街坊手记还夹在原处。已留 %d 条走访记录。按 J 翻开，不必从告示栏重查。"%neighbors.file.facts.size())
    elif not collected.is_empty():
        var end_id := ReturnFile.ending(collected)
        var task := ReturnFile.goal(collected, finished)
        var next := str(task.get("detail", "你仍可以补全走访，回看卷宗，或在调查菜单里重新开始。"))
        if not end_id.is_empty():
            next = str(EVIDENCE[end_id]["name"]) + "\n\n" + next
        _message("续查  /  " + str(ReturnFile.ZONES[current_zone]), "已找回 %d 条记录。\n\n" % collected.size() + next + "\n\n按 J 看笔记，按 M 看地图。")
    else:
        _message("序  /  寄来的磁带", "2026 年夏，你收到一盘磁带。标签上写着：怀声镇，2003 年 7 月。\n\n广播员在找一个孩子。快到带尾，又有人说：“回来看看。”你把带子倒回去。是你自己的声音。\n\n你带着磁带回了怀声镇。镇口的木告示栏上，还钉着那张寻人启事。先看看纸上找的是谁。", "arrival")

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
    var survey := preload("res://scripts/ui/minimap.gd").new()
    survey.walking_file=neighbors.file
    survey.setup(hud, player, func(): return current_zone, _survey_allowed, ReturnFile.DOORS.keys(), _survey_goal, _survey_top)

func _survey_allowed() -> bool:
    return not hud.in_dialog and not modal.visible and not crossing and player.can_move

func _survey_top() -> float:
    var bottom := objective_label.position.y + objective_label.size.y
    if navigation_label.visible:
        bottom = maxf(bottom,navigation_label.position.y + navigation_label.size.y)
    return bottom + 8.0

func _survey_goal() -> Variant:
    if not guidance_enabled: return null
    var nav := neighbors.route(tracked_goal())
    if nav.get("zone",current_zone) == "": return null
    return nav.get("at")

func _resize_ui() -> void:
    folio.layout()
    conversation_stage.reframe()

func _begin_modal(heading: String, witness_panel: bool = false, wide := false, plate := "") -> VBoxContainer:
    if page=="street_original": neighbors.notes.keep_place()
    lines.close()
    player.reset_lens()
    hud.visible = true
    if not witness_panel:
        conversation_stage.finish()
        _set_witness_speaking("")
    if page == "sync":
        ambience.stop_tape()
    witness_panel_mode = witness_panel
    page = ""
    modal_stack = folio.show(heading, witness_panel, wide, plate)
    hud.set_modal(true)
    if photo_notice!=null: photo_notice.hide()
    focus_id = ""
    player.can_move = false
    player.velocity = Vector3.ZERO
    Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
    return modal_stack

func _add_text(parent: Node, value: String, minimum_height: float = 140.0) -> Label:
    if witness_panel_mode and conversation_stage.active and is_instance_valid(conversation_stage.witness):
        var speech := value.get_slice("『",1).get_slice("』",0) if value.contains("『") else value
        conversation_stage.witness.call("respond",speech)
        return folio.Caption.dialogue(folio,parent,value,minimum_height)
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
    neighbors.tray(false)
    if neighbors!=null:
        neighbors.notes.keep_place()
        neighbors.lab.clear()
        neighbors.notes.reset()
    lines.close()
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
    photo_notice.visible = notice_seconds_left > 0.0
    _update_location_label()
    _update_objective()
    player.can_move = true
    Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _menu() -> void:
    neighbors.sound.stop()
    sound.stop_street_cue()
    menu_pages.menu()

# Flush a moved sheet on window close. Retry earlier write failures before leaving.
func _save_before_leaving() -> bool:
    if page=="street_original" and not neighbors.notes.keep_place(): return false
    return save_error.is_empty() or _save()

func _return_to_title() -> void:
    if not normal_session or not _save_before_leaving():
        _menu()
        return
    options.stop_voice()
    if get_tree().change_scene_to_file("res://scenes/title.tscn") != OK:
        _message("标题暂时无法打开", "本次调查仍然保留，可继续游玩。")

func _credits() -> void:
    menu_pages.credits()

func _exit_game() -> void:
    if not _save_before_leaving():
        var stack := _begin_modal("有尚未保存的记录")
        _add_text(stack, save_error + "\n退出将失去本次未能保存的进度。")
        _add_button(stack, "返回调查菜单", _menu)
        _add_button(stack, "放弃未保存的进度并退出", _quit_game)
        return
    _quit_game()

func _quit_game() -> void:
    options.stop_voice()
    get_tree().quit()

func _options(focus: String = "window") -> void:
    menu_pages.options(focus)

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
        if player.is_seated() and not player.stand_from_seat():
            # Seat/egress may disappear with the old geometry. The known entry is safe.
            _go_to(current_zone,true)
        else:
            world.build_zone(current_zone)
        _set_mood(collected.has("tape"))
    if not options.persist():
        _show_notice("设置仅在本次游戏生效，无法写入配置文件。")
    _options(key)

func _town_map() -> void:
    notebook.town_map()

func _choose_route() -> void:
    notebook.choose_route()

func _track_location(key: String) -> void:
    neighbors.marked=""
    map_pin = FieldRoutes.choose(key, collected, finished)
    guidance_enabled = true
    _close_modal()
    _update_navigation()

func tracked_goal() -> Dictionary:
    if map_pin.get("key","") in ["roll","wire","wire_station"]:
        map_pin = FieldRoutes.choose(str(map_pin.key),collected,finished)
    if not map_pin.is_empty():
        if collected.has(map_pin.watch) or (map_pin.watch == "" and map_pin.zone == current_zone and current_zone != "street"):
            map_pin.clear()
        else:
            return map_pin
    var street_task:=neighbors.goal()
    if not street_task.is_empty(): return street_task
    return ReturnFile.goal(collected, finished)

func _controls() -> void:
    menu_pages.controls()

func _toggle_guidance() -> void:
    guidance_enabled = not guidance_enabled
    _controls()

func _confirm_restart() -> void:
    menu_pages.confirm_restart()

func _restart_case() -> void:
    # First checkpoint all current clues, including any that previously failed to save.
    # Commit a clean session before changing any in-memory investigation or scene.
    if not _save():
        _message("暂时无法重新开始", "当前调查未能保存，进度仍保留在本次游戏中。\n\n" + save_error)
        return
    if not _persist({"found": [], "finished": false,"street_file":{}}):
        _message("暂时无法重新开始", "新调查未能保存，当前调查进度已保留。\n\n" + save_error)
        return
    collected.clear()
    neighbors.reset()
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
    player.reset_lens()
    hud.visible = true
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
    player.clear_seat_for_zone()
    current_zone = zone
    neighbors.enter(zone,initial)
    world.haunted = collected.has("tape")
    world.resolution = ReturnFile.ending(collected)
    world.reduced = options.values.motion == 1
    world.quality = options.values.quality
    world.found = collected
    world.build_zone(zone)
    _set_mood(world.haunted)
    world.trace("lighting")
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
                    "post": spawn = Landmarks.POST_RETURN
            player.global_position = spawn
        _:
            player.global_position = Vector3(0, 1.01, 3.1)
    player.velocity = Vector3.ZERO
    player.safe_position = player.global_position
    # The two witnesses stand alongside the desks. Keep both the person and
    # the first evidence in frame when crossing a threshold, even on 4:3.
    player.rotation.y = .264 if zone == "shop" else (-.284 if zone == "radio" else 0.)
    if zone == "street" and previous == "shrine" and not initial:
        player.rotation.y = PI
    elif zone == "street" and previous in ["shop", "radio", "school", "ferry", "studio", "post"] and not initial:
        player.rotation.y = -PI * 0.5 if previous in ["shop", "ferry"] else PI * 0.5
    eye.rotation = Vector3.ZERO
    if initial and zone=="street": neighbors.return_to_street()
    _update_location_label()
    _update_objective()
    world.trace("audio_hud")
    # The first return to town after hearing the private recording is a quiet, one-shot anomaly.
    if not initial and zone == "street" and collected.has("tape") and not collected.has("town_echo"):
        collected["town_echo"] = true
        _save()
        ambience.play_radio_anomaly()
        _message("异常记录 · 失声的广播", str(EVIDENCE["town_echo"]["text"]))
        options.speak("怀声镇的乡亲，请不要回答。")
    elif not initial and previous != zone and (not collected.is_empty() or not neighbors.file.facts.is_empty()):
        _save()
    if world.profiling:
        world.trace("save")
        var data: Dictionary=world.timing.duplicate()
        _door_report(zone,data,Time.get_ticks_usec())

func _door_report(zone: String, data: Dictionary, started: int) -> void:
    await RenderingServer.frame_post_draw
    data["first_draw"]=snappedf((Time.get_ticks_usec()-started)/1000.,.01)
    data["zone"]=zone
    data["nodes"]=get_tree().get_node_count()
    data["calls"]=int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
    data["heap_mb"]=int(Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.)
    data["video_mb"]=int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.)
    print("DOOR_PROFILE ",JSON.stringify(data))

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
    if goal.get("personal"):
        objective_label.text=goal.detail
    elif neighbors.file.track!="" and map_pin.is_empty():
        objective_label.text=neighbors.file.QUESTIONS[neighbors.file.track]
        if not neighbors.file.quiet: objective_label.text+="\n"+str(goal.get("name",""))
    else:
        var main_text:=Brief.main(collected,finished,current_zone,goal,not map_pin.is_empty())
        objective_label.text=main_text.get_slice("\n",0) if neighbors.file.quiet and map_pin.is_empty() else main_text

func _update_location_label() -> void:
    hud.set_zone(current_zone, collected, finished)

func _update_navigation() -> void:
    if not guidance_enabled or modal.visible:
        hud.guide("")
        return
    var next := neighbors.route(tracked_goal())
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
    neighbors.tick(_delta)
    _update_navigation()
    sound.listen(tape_active or page in ["sync","tape","wire_cut","wire_board"], modal.visible and not sound.settled)
    if world.deck != null:
        world.deck.running = tape_active or page == "sync"
    if player.can_move and player.is_on_floor() and not modal.visible:
        ambience.walk(Vector2(player.velocity.x, player.velocity.z).length() * minf(_delta, 0.1))
    _advance_notice(_delta)
    if modal.visible:
        return
    # A seat follows the literal ray rather than the evidence assist cone. An
    # unrelated desk item must not activate when the ray ends on a stool.
    if player.is_seated():
        focus_id = ""
        hud.set_focus("起身（也可按空格）" if not player.seat_exit_blocked else "起身位置被挡，重试起身",false)
        return
    if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        var seat: Dictionary = player.seat_focus()
        if not seat.is_empty():
            focus_id = ""
            hud.set_focus(str(seat.get("display_name","坐下")),false)
            return
    var selected: Dictionary = {}
    if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        selected = Interaction.choose(eye, world.hotspots, get_world_3d().direct_space_state)
    focus_id = str(selected.get("id", ""))
    var hint := str(selected.get("name", ""))
    if focus_id in neighbors.file.facts: hint="复看  ·  "+hint
    if focus_id == "lab_envelope" and collected.has("lab_envelope"):
        hint = "重读冲印笔记"
    if focus_id == "tape" and collected.has("withdrawal_note"):
        hint = "核对磁带 B 面" if not collected.has("return_verified") else "查看广播控制台"
    if focus_id == "public_phone" and ReturnFile.allowed("last_letter", collected, finished) and not collected.has("last_letter"):
        hint = "打开退币口"
    if focus_id=="public_phone" and map_pin.get("watch")=="wire_tag":
        hint="寻找公话铜牌"
    if focus_id=="punch" and collected.has("wire_strip"):
        hint="查看打孔纸带"
    if focus_id=="patch" and collected.has("wire_patch"):
        hint="核对接线副联"
    hud.set_focus(hint,collected.has(focus_id) or (focus_id=="punch" and collected.has("wire_strip")) or (focus_id=="patch" and collected.has("wire_limit")))

func _exit_tree() -> void:
    var tree := get_tree()
    if tree.root.close_requested.is_connected(_exit_game):
        tree.root.close_requested.disconnect(_exit_game)
        tree.auto_accept_quit = prior_auto_quit
    preload("res://scripts/render_exit.gd").finish()

func _notification(what: int) -> void:
    if what == NOTIFICATION_APPLICATION_FOCUS_OUT and normal_session and is_node_ready() and is_inside_tree() and not modal.visible:
        _menu()

func _input(event: InputEvent) -> void:
    if options.handle_fullscreen(event, get_window()):
        get_viewport().set_input_as_handled()
        return
    if crossing:
        get_viewport().set_input_as_handled()
        return
    if not is_node_ready() or modal == null:
        return
    if event is InputEventKey and event.pressed and not event.echo:
        if modal.visible and (neighbors.handle(event.keycode) or lines.handle(event.keycode) or darkroom.handle(event.keycode) or reconstruction.handle(event.keycode)):
            get_viewport().set_input_as_handled()
            return
        if page=="map" and modal.visible and modal_stack.get_child_count()>0:
            var chart=modal_stack.get_child(0)
            if event.keycode==KEY_P:
                neighbors.notes.pins()
                get_viewport().set_input_as_handled()
                return
            if chart.has_method("flip_lane") and ((event.keycode==KEY_Q and chart.show_lane) or (event.keycode==KEY_ESCAPE and chart.expanded)):
                chart.flip_lane()
                get_viewport().set_input_as_handled()
                return
        match event.keycode:
            KEY_F3 when not modal.visible:
                player.step_mode=not player.step_mode
                player.step_left=0.
                _show_notice("分步移动   ·   每按一次走一步，方向键分档转向。F3 恢复。" if player.step_mode else "连续移动   ·   按住方向键可以转头。",4100)
            KEY_F1 when not modal.visible:
                hud.visible = not hud.visible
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
                _inspect_at_center()
            _:
                if not modal.visible or not folio.page_key(event.keycode):
                    return
        get_viewport().set_input_as_handled()
    elif event is InputEventMouseButton and not modal.visible:
        if event.pressed and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
            Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
        elif Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
            return
        elif event.button_index == MOUSE_BUTTON_RIGHT:
            player.look_closer(event.pressed)
        elif event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
            _inspect_at_center()
        else:
            return
        get_viewport().set_input_as_handled()

func _inspect_at_center() -> void:
    # Recheck after every mouse motion to prevent stale crosshair actions.
    if crossing or modal.visible: return
    if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and player.seat_interact(): return
    var hit := Interaction.choose(eye, world.hotspots, get_world_3d().direct_space_state)
    if hit.is_empty() or crossing:
        return
    var id:=str(hit["id"])
    var doorway:=id == "exit" or id.begins_with("enter_")
    var active_view:=get_tree().current_scene==self and hud.visible
    if doorway and active_view and RenderingServer.is_render_loop_enabled() and DisplayServer.get_name()!="headless":
        crossing=true
        hud.hide()
        player.can_move=false
        var target:="street" if id=="exit" else id.trim_prefix("enter_")
        var nameplate:="旧街" if target=="street" else str(ReturnFile.ZONES.get(target,"怀声镇"))
        var card:=Passage.present(self,nameplate)
        await RenderingServer.frame_post_draw
        card.hide()
        card.queue_free()
        hud.show()
        crossing=false
        if modal.visible:
            return
        player.can_move=true
    _interact(id)

func _capture_photo() -> void:
    if photo_busy:
        return
    photo_busy = true
    await RenderingServer.frame_post_draw
    var frame: Image = get_viewport().get_texture().get_image()
    var path: String = Screenshots.store(frame, current_zone,
        Time.get_datetime_string_from_system(), Time.get_ticks_msec())
    photo_busy = false
    _show_notice("截图保存失败：请检查用户目录写入权限" if path == "" else "截图已保存  ·  " + path.get_file(), 4500)

func _interact(id: String) -> void:
    if neighbors.act(id): return
    match id:
        "enter_shop": _go_to("shop")
        "enter_radio": _go_to("radio")
        "enter_shrine": _go_to("shrine")
        "enter_school": _go_to("school")
        "enter_ferry": _go_to("ferry")
        "enter_post": _go_to("post")
        "enter_studio": _go_to("studio")
        "wire_order", "patch", "punch": lines.operate(id)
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
    var opening: String = "带盒上贴着纸签：2003.7.17，内线监听。\n\n" + \
        "这是当年值班室里录的。戴上耳机，按下播放键。\n\n" + \
        "也可以直接看文字记录。"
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
        beat.scene = "话音断了，卷盘还在转。窗外的日光灯暗了一下。\n\n带盒上写的是“内线”。街上的喇叭什么时候响的？翻翻值班日志。"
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
    if was_new: message += "\n\n" + Brief.first_record_line(str(EVIDENCE.tape.name))
    archive.read("tape",message)

func _inspect_phone() -> void:
    if collected.has("phone_whisper") and continuation.letter():
        lines.phone()
        return
    if not collected.has("tape"):
        _message("镇中心 · 公用电话", "电话听筒冰凉，没有拨号音。机身上写着『九月起撤机』。听筒下有一块拴着红线的铜牌。")
        lines.phone()
        return
    if not collected.has("phone_whisper"):
        collected["phone_whisper"] = true
        _save()
        ambience.play_radio_anomaly()
    archive.read("phone_whisper")
    lines.phone()

func _set_witness_speaking(person: String) -> void:
    interview.set_witness_speaking(person)

func _interview(person: String) -> void:
    interview.interview(person)

func _interview_topic(person: String, topic_id: String) -> void:
    interview.interview_topic(person, topic_id)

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
        if id == "ledger":
            ambience.effect("ledger_leaf")
            if not finished: sound.ledger_opened()
        else:
            ambience.effect("drawer")
        _save()
    _update_objective()
    var data: Dictionary = EVIDENCE[id]
    var message: String = data["text"]
    if not first_time:
        message += "\n\n（已收录至调查笔记）"
    elif not finished and _ready_to_deduce():
        message += "\n\n关键时间线已齐全。按 J 打开笔记，可以开始第一次推理。"
    if first_time: message += "\n\n" + Brief.first_record_line(str(data.name))
    var field_note := preload("res://scripts/case/opening_notes.gd").field_note(id,collected,finished)
    if not field_note.is_empty():
        message += "\n\n走访旁注 · 2026\n" + field_note
    archive.read(id,message)

func _ready_to_deduce() -> bool:
    for id in REQUIRED:
        if not collected.has(id):
            return false
    return true

func _journal() -> void:
    notebook.journal()

func _journal_evidence() -> void:
    notebook.journal_evidence()

func _crosscheck(feedback: String = "") -> void:
    if not CaseBoard.can_crosscheck(collected):
        return
    var stack := _begin_modal("证词核对 · 姓名与本人")
    if feedback != "":
        _add_text(stack, feedback, 62)
    _add_text(stack, "7 月 20 日，汽水一瓶。账上写的是“林小禾”。\n吴婶没看见买汽水的人。她丈夫记账的时候，卷帘门还关着。\n\n单凭这两件事，能说清什么？", 150)
    _add_button(stack, "A. 林小禾本人在失踪三天后回来了", func(): _crosscheck_answer("A"))
    _add_button(stack, "B. 有人报出了她的名字，身份仍未确认", func(): _crosscheck_answer("B"))
    _add_button(stack, "C. 账本的日期一定写错了", func(): _crosscheck_answer("C"))
    _add_button(stack, "返回时间线", Callable(self, "_journal"))

func _crosscheck_answer(selection: String) -> void:
    if not CaseBoard.can_crosscheck(collected):
        return
    if selection != "B":
        _crosscheck("卷帘门没开。她丈夫听清了名字，可他看见来人了吗？")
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
            "名字是她丈夫写的。门没开，他只听到了门外那一声。")
        return
    var first: bool = not collected.has("identity_check")
    collected["identity_check"] = true
    if first:
        _save()
    _update_objective()
    _message("证据互证完成", str(EVIDENCE["identity_check"]["text"]) +
        "\n\n我在笔记上把“有人报了她的名字”和“有人见过她”分开记了。")

func _required_found() -> int:
    var n: int = 0
    for id in REQUIRED:
        if collected.has(id):
            n += 1
    return n

func _deduction(feedback: String = "") -> void:
    if not _ready_to_deduce():
        return
    var stack := _begin_modal("核对时间 · 值班室和街上的喇叭")
    stack.add_theme_constant_override("separation", 10)
    if feedback != "":
        _add_text(stack, feedback, 58)
    _add_text(stack,
        "7 月 17 日的记录：\n21:10 报失踪 → 21:47 内线录音 → 22:16 全镇播报\n\n值班室录到人声和街上播寻人启事，哪件事在前？", 120)
    _add_button(stack, "A. 街上的喇叭先响，值班室后来才录到了声音", func(): _answer("A"))
    _add_button(stack, "B. 值班室先录到声音，后来街上才播寻人启事", func(): _answer("B"))
    _add_button(stack, "C. 两份记录记的是同一刻，只是两只钟不准", func(): _answer("C"))
    _add_button(stack, "返回笔记", Callable(self, "_journal"))

func _answer(selection: String) -> void:
    if not _ready_to_deduce():
        return
    if selection != "B":
        _deduction("看带盒上的时刻，再看日志里“全镇”那一行。两处相差多久？")
        return
    if finished:
        _message("上卷  /  时间复核", "21:47，值班室录到了那句话。过了二十九分钟，街上的喇叭才播寻人启事。\n\n" + str(ReturnFile.goal(collected, true).get("detail", "更正已发出。调查卷宗中保留了你的决定。")))
        _add_button(modal_stack, "回到调查笔记", _journal)
        return
    finished = true
    ambience.play_last_call()
    _save()
    _update_location_label()
    _update_objective()
    var witness_note: String = ""
    if collected.has("shop_testimony") and collected.has("radio_testimony"):
        witness_note = "\n\n陈站长说，当时只有值班室听得见。"
    if collected.has("identity_check"):
        witness_note += "\n\n校册上还有一笔：20:43，小禾离校。"
    if collected.has("ledger_crosscheck"):
        witness_note += "\n\n账上那个名字旁，你留了一行小字：卷帘门没开。"
    _message("上卷  /  广播之后",
        "21:47，值班室录下了“有人替我回家了”。过了二十九分钟，街上的喇叭才播寻人启事。\n\n" + _epilogue_setting() + "\n\n『调查结束了。可以回家了。』\n\n你没应声。那天晚上，小禾到底去了哪儿？" + witness_note + "\n\n下卷  ·  查小禾当晚的去向。按 M 看下一站。")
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

func _show_notice(text: String, lifetime_ms := 10000) -> void:
    if photo_notice == null:
        return
    photo_notice.text = text
    notice_seconds_left = lifetime_ms / 1000.0
    photo_notice.visible = not modal.visible and notice_seconds_left > 0.0
    hud.queue_redraw()

func _clear_notice() -> void:
    notice_seconds_left = 0.0
    photo_notice.hide()
    hud.queue_redraw()

func _advance_notice(delta: float) -> void:
    # Only count time on screen. Initial rendering and reading the recovery
    # dialog may take longer than the notice's entire lifetime.
    if modal.visible or not photo_notice.is_visible_in_tree():
        return
    notice_seconds_left -= delta
    if notice_seconds_left <= 0.0:
        _clear_notice()

func _persist(data: Dictionary) -> bool:
    if not persistence_enabled:
        return true
    var store = SaveStore.new(EVIDENCE.keys(), REQUIRED)
    if not data.has("street_file"): data["street_file"]=neighbors.snapshot()
    var success: bool = store.write_record(save_path, data)
    save_error = "" if success else store.last_error
    return success

# Both exclusive choices use the same write barrier. Even temporary readers
# (journal, quest marker and world dressing) continue to see the old decision
# until the validated save has been promoted into place.
func _commit_decision(id: String) -> bool:
    if collected.has(id) or not EVIDENCE.has(id):
        return false
    var next:=collected.keys()
    next.append(id)
    if not _persist({"found":next,"finished":finished,"zone":current_zone}):
        return false
    collected[id]=true
    return true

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
    var record: Dictionary = store.load_profile() if save_path==SaveStore.CURRENT else store.load_record(source)
    if record.has("skipped"):
        load_warning="%s 和同版备份均无法读取。已找回较早的 %s，旧文件仍然保留。本次继续调查会另存为 v4。"%[str(record.skipped).get_file(),str(record.path).get_file()]
    save_recovered = store.recovered
    if record.is_empty():
        if SaveStore.has_record_files(source):
            load_warning = "现有调查记录及其备份均无法读取，本次从镇口开始。现在退出不会更改旧文件。若继续调查，写入新进度前会先保留损坏记录的原始副本。"
        return
    collected.clear()
    neighbors.file.read(record.data.get("street_file",{}))
    for id in record["data"]["found"]:
        collected[id] = true
    finished = record["data"]["finished"]
    resume_zone = str(record["data"].get("zone", "street"))

func _present_evidence(person: String, id: String) -> void:
    interview.present_evidence(person, id)

func _inquiry_board() -> void:
    notebook.inquiry_board()

func _inquiry_select(id: String) -> void:
    if not Inquiry.THREADS.has(id):
        return
    inquiry_thread = id
    inquiry_pair.clear()
    _inquiry_picker()

func _inquiry_picker(feedback: String = "", focus_material: String = "") -> void:
    notebook.inquiry_picker(feedback, focus_material)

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
    notebook.inquiry_compare(feedback)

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
    notebook.inquiry_leads()

func _dossier() -> void:
    notebook.dossier()
