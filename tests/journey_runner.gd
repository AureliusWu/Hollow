extends Node
const Landmarks = preload("res://scripts/landmarks.gd")
## AI simulated first-time player: real movement physics and public input/GUI paths.
## Never teleports the player, grants clues, or calls investigation/deduction handlers.
var output_dir := "res://build/player-journey"
var full_case := false
var street_case:=OS.get_cmdline_user_args().has("--qa-street")
var street_after:=OS.get_cmdline_user_args().has("--qa-after")
var paper_outcome := false
var wires = preload("res://tests/line_route.gd").new(self)
var extension = preload("res://tests/case_route.gd").new(self)
var game: Node3D
var actor: CharacterBody3D
var eye: Camera3D
var stages: Array[Dictionary] = []
var transitions: Array[Dictionary] = []
var travelled: float = 0.0
var walking_ticks: int = 0
var failed: bool = false
var fast: bool = false
var frame_us: Dictionary = {}
var last_frame: int = 0
var last_zone := ""
var capture_active := false
const TEST_MOUSE := 717
var external_motion := 0
# Review footage uses exactly the same route and normal input functions.
# Spread mouse motion across frames so viewers can follow a physical turn.
var filming:=OS.get_cmdline_user_args().has("--street-movie")
var interrupted_walks: Array[Dictionary] = []

func _input(event: InputEvent) -> void:
    # A captured pointer also receives desktop motion while a Windows test runs.
    # Only isolate look events in this opt-in runner. All scripted movement goes
    # through the same unhandled input, sensitivity and physics as normal play.
    if event is InputEventMouseMotion and event.device != TEST_MOUSE and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        external_motion += 1
        get_viewport().set_input_as_handled()

func _ready() -> void:
    call_deferred("_run")

func _run() -> void:
    if DisplayServer.get_name() == "headless":
        _fail("A real rendering display is required for the input journey")
        return
    if game == null:
        if full_case:
            output_dir = "res://build/full-journey"
        fast = true # Keep the snapshot-only CI runner affordable on software GL.
        game = load("res://scenes/main.tscn").instantiate()
        game.set("persistence_enabled", false)
        get_tree().root.add_child(game)
    else:
        output_dir = game.save_path.get_base_dir() if full_case or street_case else "user://qa/route-" + str(ProjectSettings.get_setting("application/config/version"))
        if not OS.has_feature("editor"):
            print("EXPORTED_JOURNEY: ", ProjectSettings.get_setting("application/config/version"))
    actor = game.get_node("Player")
    eye = game.get_node("Player/Camera3D")
    if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output_dir)) != OK:
        _fail("Cannot create route capture directory")
        return
    print("JOURNEY_OUTPUT: ", ProjectSettings.globalize_path(output_dir))
    if fast:
        RenderingServer.set_render_loop_enabled(false)
    await _snap("01_arrival")
    if filming:
        for i in 65: await get_tree().process_frame
    await _click("继续", true)
    if street_case and not (street_after and full_case):
        await preload("res://tests/v60_walk.gd").new(self).tour(OS.get_cmdline_user_args().has("--qa-resume"))
        if failed: return
        if not full_case:
            await _report()
            return
    if full_case:
        await _snap("01b_street")
    await _walk(Vector3(0, 0, 14))
    await _walk(Vector3(-3.9, 0, 14))
    await _inspect(Vector3(-4.55, 1.5, 12.13), "poster")
    await _snap("02_missing_poster")
    await _click("继续", true)
    await _key(KEY_H)
    await _snap("02a_optional_guidance")
    await _key(KEY_H)
    if full_case:
        await extension.school()
        await wires.tag()
        await extension.studio()
        await wires.order()
    await _walk(Vector3(-2.7, 0, 4))
    await _inspect(Vector3(-4.85, 1.2, 4), "enter_shop")
    await _snap("03_shop_arrival")
    await _walk(Vector3(-1.8, 0, 0.4))
    await _inspect(Vector3(-1.8, 1.18, -1.6), "ledger")
    await _click("继续", true)
    await _walk(Vector3(-2.6, 0, 1.9))
    await _inspect(Vector3(-3.6, 1.42, 0.1), "npc_shop")
    await _click("问：7 月 20")
    await _snap("04_shop_testimony")
    await _click("继续问话", true)
    await _click("问：为什么")
    await _click("结束问话", true)
    await _walk(Vector3(-4.5, 0, 1.5))
    await _walk(Vector3(-4.5, 0, -3.4))
    await _inspect(Vector3(-4.4, 2.35, -5.6), "calendar")
    await _click("继续", true)
    await _key(KEY_J)
    await _click("核对账本与证词", true)
    await _click("A. 林小禾本人")
    await _click("B. 有人报出")
    await _snap("04a_ledger_crosscheck")
    await _click("返回调查", true)
    await _walk(Vector3(-4.5, 0, 2.9))
    if full_case:
        await extension.shop_questions()
    await _walk(Vector3(0, 0, 3.5))
    await _inspect(Vector3(0, 1.25, 5.6), "exit")
    await _walk(Vector3(0, 0, 2))
    await _walk(Vector3(2.65, 0, -8))
    await _inspect(Vector3(4.85, 1.2, -8), "enter_radio")
    await _snap("05_radio_arrival")
    await _walk(Vector3(-0.52, 0, 0.5))
    await _inspect(Landmarks.RADIO_LOG, "log")
    await _click("继续", true)
    await _walk(Vector3(1.86, 0, 0.1))
    await _inspect(Landmarks.RADIO_TAPE, "tape")
    await _click("按下播放键", true)
    for i in range(3):
        await _click("继续监听", true)
    await _snap("06_tape_listening")
    await _click("记录线索并结束", true)
    await _click("继续", true)
    await _walk(Vector3(3.35, 0, 2.6))
    await _inspect(Vector3(3.35, 1.42, 0.5), "npc_radio")
    await _click("问：21:47")
    await _click("继续问话", true)
    await _click("问：停播通知")
    await _snap("07_radio_testimony")
    await _click("结束问话", true)
    # The witness now has a real body: walk around him instead of through him.
    await _walk(Vector3(4.3, 0, 2.0))
    await _walk(Vector3(4.3, 0, -0.3))
    await _walk(Vector3(3.5, 0, -0.3))
    await _walk(Vector3(3.5, 0, -4.4))
    await _walk(Vector3(4.7, 0, -4.4))
    await _inspect(Vector3(4.7, 2.48, -5.51), "broadcast_notice")
    await _click("继续", true)
    await _walk(Vector3(3.5, 0, -4.4))
    await _walk(Vector3(3.5, 0, -0.3))
    await _walk(Vector3(2.3, 0, -0.3))
    await _walk(Vector3(0, 0, 1.5))
    if full_case:
        await extension.radio_questions()
    await _walk(Vector3(-2.8, 0, 3.7))
    await _inspect(Vector3(-2.8, 1.25, 5.6), "exit")
    await _snap("08_street_echo")
    await _click("继续", true)
    if full_case:
        await wires.wiring(paper_outcome)
    await _walk(Vector3(2, 0, 16.4))
    await _inspect(Vector3(4.42, 1.5, 16.4), "public_phone")
    await _click("继续", true)
    await _walk(Vector3(0, 0, -28.8))
    await _inspect(Vector3(0, 1.45, -31.35), "enter_shrine")
    await _snap("09_shrine_arrival")
    await _walk(Vector3(-2.3, 0, 0.1))
    await _inspect(Vector3(-2.3, 1.25, -2.1), "ritual")
    await _click("继续", true)
    await _walk(Vector3(0, 0, -1))
    await _inspect(Vector3(0, 1.9, -3.85), "tablet")
    await _click("继续", true)
    await _walk(Vector3(0, 0, 3.5))
    await _inspect(Vector3(0, 1.25, 5.6), "exit")
    await _key(KEY_J)
    await _snap("10_full_journal")
    await _click("整理时间线 · 开始推理", true)
    if full_case:
        for id in [KEY_3,KEY_1,KEY_4,KEY_2]:
            await _key(id)
        await _click("核对顺序")
        await _snap("10a_inverted")
        await _click("重新排列")
    for caption in ["寻人启事","内线监听带","值班日志","赊账簿"]:
        await _click(caption,true)
    await _snap("10b_sequence")
    await _click("核对顺序")
    await _click("A. 街上的喇叭")
    await _snap("11_wrong_deduction")
    await _click("B. 值班室先录到")
    await _snap("12_epilogue")
    if failed:
        return
    if full_case:
        await _click("继续", true)
        await extension.finish(paper_outcome)
        if failed:
            return
        var goal := "end_paper" if paper_outcome else "end_air"
        var delivered := "wire_desk" if paper_outcome else "wire_home"
        if not game.finished or not game.collected.has(goal) or not game.collected.has("last_letter") or not game.collected.has(delivered) or game.collected.size() != game.EVIDENCE.size()-2:
            _fail("Not all obtainable evidence was earned: " + str(game.collected.keys()))
            return
        if not fast:
            var store = game.SaveStore.new(game.EVIDENCE.keys(), game.REQUIRED)
            var record: Dictionary = store.load_record(game.save_path)
            if record.is_empty() or record.data.found != game.collected.keys() or not record.data.finished:
                _fail("Completed EXE QA save did not round-trip")
                return
        if street_case and street_after:
            if game.modal.visible: await _key(KEY_ESCAPE)
            await preload("res://tests/v60_walk.gd").new(self).tour()
            if failed: return
        await _report()
        return
    if not game.finished or game.collected.size() != 13:
        _fail("Route did not archive all thirteen clues and complete the timeline")
        return
    await _click("继续", true)
    await _key(KEY_ESCAPE)
    await _snap("13_investigation_menu")
    await _click("重新开始调查", true)
    await _click("保留当前调查 · 返回菜单", true)
    if not game.finished:
        _fail("Cancelling restart lost completed progress")
        return
    await _click("重新开始调查", true)
    await _click("确认重新开始", true)
    await _snap("14_restarted_case")
    if game.finished or not game.collected.is_empty() or game.current_zone != "street":
        _fail("Confirmed restart did not return to a clean case at town entrance")
        return
    await _report()

func _report() -> void:
    var report := FileAccess.open(output_dir + "/journey.json", FileAccess.WRITE)
    if report == null:
        _fail("Could not write route report")
        return
    report.store_string(JSON.stringify({"version": ProjectSettings.get_setting("application/config/version"),
        "exported": not OS.has_feature("editor"), "display": DisplayServer.get_name(),
        "ignored_desktop_motion": external_motion, "movement_represses": interrupted_walks,
        "device": RenderingServer.get_video_adapter_name(), "renderer": RenderingServer.get_current_rendering_method(),
        "resolution": str(get_tree().root.size), "walking_frames": _metrics(), "transitions": transitions, "method": "continuous WASD/mouse/key/GUI input; no teleports or evidence injection",
        "ending":"end_air" if game.collected.has("end_air") else "end_paper" if game.collected.has("end_paper") else "",
        "main_count":game.collected.size(),"movie":filming,
        "street_file":game.neighbors.file.snapshot(),"metres_walked": travelled, "walking_ticks": walking_ticks, "stages": stages}, "  "))
    report.close()
    if street_case and not full_case:
        print("STREET_JOURNEY_OK: %d stages; %.1f m; %s" % [stages.size(),travelled,str(game.neighbors.file.decisions)])
    elif full_case:
        print("FULL_JOURNEY_OK: %d stages; %.1f m; %d records; %s" % [stages.size(), travelled, game.collected.size(), "paper" if paper_outcome else "air"])
    else:
        print("PLAYER_JOURNEY_OK: " + str(stages.size()) + " stages; " + str(snappedf(travelled, 0.1)) + " metres; all thirteen clues; wrong/correct deduction; menu and restart")
    game.queue_free()
    await get_tree().process_frame
    get_tree().quit(0)

func _key(code: Key, pressed: bool = true) -> void:
    if failed:
        return
    var event := InputEventKey.new()
    event.keycode = code
    event.physical_keycode = code
    event.pressed = pressed
    Input.parse_input_event(event)
    await get_tree().process_frame
    if pressed:
        event = event.duplicate()
        event.pressed = false
        Input.parse_input_event(event)
        await get_tree().process_frame

func _look(at: Vector3) -> void:
    if failed:
        return
    var delta: Vector3 = at - eye.global_position
    var yaw: float = atan2(-delta.x, -delta.z)
    var pitch: float = atan2(delta.y, Vector2(delta.x, delta.z).length())
    var angles:=Vector2(-angle_difference(actor.rotation.y,yaw),-(pitch-eye.rotation.x))
    var steps:=clampi(ceili(angles.length()*11.),5,38) if filming else 1
    for j in steps:
        var motion:=InputEventMouseMotion.new()
        motion.device=TEST_MOUSE
        var portion:=smoothstep(0.,steps,j+1)-smoothstep(0.,steps,j)
        motion.screen_relative=angles*portion/actor.look_sensitivity
        Input.parse_input_event(motion)
        if filming: await get_tree().process_frame
    await get_tree().process_frame
    await get_tree().process_frame

func _walk(at: Vector3) -> void:
    if failed:
        return
    at.y = eye.global_position.y
    await _look(at)
    print("PLAYER_WALK: ", actor.global_position, " -> ", at, " yaw=", actor.rotation.y, " external_motion=", external_motion)
    var event := InputEventKey.new()
    event.keycode = KEY_W
    event.physical_keycode = KEY_W
    event.pressed = true
    Input.parse_input_event(event)
    var reached: bool = false
    var represses := 0
    var last_press := 0
    var collision_name := ""
    for i in range(1100):
        var previous: Vector3 = actor.global_position
        await get_tree().physics_frame
        walking_ticks += 1
        travelled += Vector2(actor.global_position.x - previous.x, actor.global_position.z - previous.z).length()
        if Vector2(actor.global_position.x - at.x, actor.global_position.z - at.z).length() < 0.28:
            reached = true
            break
        # The OS can clear held keys when another application takes focus.
        # Repeat the key press through normal input, never change velocity,
        # aim or position. A wall and a continuously held key still time out.
        if i - last_press > 5 and not Input.is_key_pressed(KEY_W) and represses < 2:
            var interruption := {"tick": walking_ticks, "zone": game.current_zone,
                "position": str(actor.global_position), "focused": get_window().has_focus()}
            interrupted_walks.append(interruption)
            print("PLAYER_INTERRUPTED: re-press W ", JSON.stringify(interruption))
            Input.parse_input_event(event.duplicate())
            last_press = i
            represses += 1
    if not reached:
        for i in actor.get_slide_collision_count():
            var collision: KinematicCollision3D = actor.get_slide_collision(i)
            var obstacle := collision.get_collider() as Node
            if obstacle and absf(collision.get_normal().y)<0.7:
                collision_name = str(obstacle.get_path())
    event = event.duplicate()
    event.pressed = false
    Input.parse_input_event(event)
    await get_tree().process_frame
    if not reached:
        await _snap("blocked_walk")
        _fail("Could not walk to " + str(at) + "; stopped at " + str(actor.global_position) + "; yaw=" + str(actor.rotation.y) + "; external_motion=" + str(external_motion) + "; represses=" + str(represses) + "; wall=" + collision_name)

func _inspect(at: Vector3, expected: String) -> void:
    if failed:
        return
    await _look(at)
    if game.focus_id != expected:
        await _snap("missing_focus")
        _fail("Expected visible target " + expected + ", got " + str(game.focus_id))
        return
    if filming:
        for i in 19: await get_tree().process_frame
    var source: String = game.current_zone
    var start := Time.get_ticks_usec()
    await _key(KEY_E)
    if not fast and game.current_zone != source:
        # Includes the actual press/release, autosave, zone build and a draw.
        await RenderingServer.frame_post_draw
        transitions.append({"from":source,"to":game.current_zone,"elapsed_ms":(Time.get_ticks_usec() - start)/1000.0})

func _click(label: String, exact: bool = false) -> void:
    if failed:
        return
    if fast:
        RenderingServer.set_render_loop_enabled(true)
    await get_tree().process_frame
    await get_tree().process_frame
    var button: Button
    for child in game.modal.find_children("*", "Button", true, false):
        if child.is_visible_in_tree() and (child.text == label or (not exact and child.text.begins_with(label))):
            button = child
            break
    if button == null:
        _fail("Cannot find visible choice: " + label)
        return
    # Scroll with actual wheel events until the button fits the visible viewport.
    for frame in 4:
        await get_tree().process_frame
    var visible_area: Rect2 = game.modal_stack.get_parent().get_global_rect().grow(1.0)
    for i in range(70):
        if visible_area.encloses(button.get_global_rect()):
            break
        var wheel := InputEventMouseButton.new()
        wheel.position = visible_area.get_center()
        wheel.global_position = wheel.position
        wheel.button_index = MOUSE_BUTTON_WHEEL_UP if button.global_position.y < visible_area.position.y else MOUSE_BUTTON_WHEEL_DOWN
        wheel.pressed = true
        Input.parse_input_event(wheel)
        await get_tree().process_frame
    if not visible_area.encloses(button.get_global_rect()):
        await _snap("blocked_scroll")
        _fail("Cannot scroll choice into view: " + label + "; viewport=" + str(visible_area) + "; target=" + str(button.get_global_rect()) + "; offset=" + str(game.folio.scroll.scroll_vertical))
        return
    # Use the same Tab/Enter path available to a player. This also verifies that
    # rebuilding a modal preserves meaningful keyboard navigation.
    for i in range(42):
        if get_tree().root.gui_get_focus_owner() == button:
            break
        await _key(KEY_TAB)
    if get_tree().root.gui_get_focus_owner() != button:
        _fail("Cannot reach choice with Tab: " + label)
        return
    if filming:
        for i in 16: await get_tree().process_frame
    await _key(KEY_ENTER)
    await get_tree().process_frame
    if fast:
        await RenderingServer.frame_post_draw
        RenderingServer.set_render_loop_enabled(false)
    print("PLAYER_CHOICE: " + label + "; modal=" + str(game.modal.visible) + "; tape=" + str(game.tape_step) + "; active=" + str(game.tape_active))

func _snap(name: String) -> void:
    if failed:
        return
    await get_tree().process_frame
    await get_tree().process_frame
    capture_active = true
    if fast:
        RenderingServer.set_render_loop_enabled(true)
    for i in range(3):
        await get_tree().process_frame
    await RenderingServer.frame_post_draw
    var frame: Image = get_tree().root.get_texture().get_image()
    if frame == null or frame.is_empty() or frame.save_png(output_dir + "/" + name + ".png") != OK:
        _fail("Framebuffer capture failed: " + name)
        return
    if fast:
        RenderingServer.set_render_loop_enabled(false)
    last_frame = 0
    capture_active = false
    var summary := {"stage": name, "zone": game.current_zone, "position": str(actor.global_position),
        "clues": game.collected.keys(), "objective": game.objective_label.text}
    stages.append(summary)
    print("PLAYER_STAGE: " + JSON.stringify(summary))

func _fail(reason: String) -> void:
    failed = true
    push_error("PLAYER_JOURNEY_FAILED: " + reason)
    get_tree().quit(1)

# Wall-clock intervals during uninterrupted movement. Do not include file I/O,
# inter-zone construction, paused menus, or editor runs with rendering disabled.
func _process(_delta: float) -> void:
    if fast or capture_active or not is_instance_valid(actor) or game.modal.visible or actor.velocity.length_squared() < 1.0:
        last_frame = 0
        return
    var now := Time.get_ticks_usec()
    var zone := str(game.current_zone)
    if last_frame > 0 and last_zone == zone:
        if not frame_us.has(zone):
            frame_us[zone] = []
        frame_us[zone].append(now - last_frame)
    last_zone = zone
    last_frame = now

func _metrics() -> Dictionary:
    var result := {}
    for zone in frame_us:
        var values: Array = frame_us[zone]
        values.sort()
        var total := 0.0
        for interval in values:
            total += interval
        var n := values.size()
        result[zone] = {"frames": n, "avg_fps": snappedf(1000000.0 * n / maxf(total, 1.0), 0.1),
            "median_ms": values[floori(0.50 * n)] / 1000.0, "p95_ms": values[floori(0.95 * n)] / 1000.0,
            "max_ms": values.back() / 1000.0}
    return result
