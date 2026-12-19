extends SceneTree
## First-case release gates, device UI and save migration, separate from continuous play.
const Case = preload("res://scripts/case/return_file.gd")
const L = preload("res://scripts/landmarks.gd")
const Store = preload("res://scripts/save_store.gd")
const Game = preload("res://scripts/game.gd")
const Interaction = preload("res://scripts/interaction.gd")
const SAVE := "user://qa/release-100/case.json"
const OUT := "res://build/case-captures"
const BASE := {"poster": true, "ledger": true, "log": true, "tape": true}
var game: Node3D
var checks := 0
var failed := false
var rendered := false
var snapshots := false
var photos := 0
var physical_id := ""

func _initialize() -> void:
    call_deferred("_run")

func _check(ok: bool, reason: String) -> bool:
    checks += 1
    if not ok and not failed:
        failed = true
        push_error("RELEASE_FAILED: " + reason)
        quit(1)
    return ok

func _clean() -> void:
    for tail in ["", ".previous", ".rollback", ".previous.rollback", ".pending", ".previous.pending"]:
        var full := ProjectSettings.globalize_path(SAVE + tail)
        if FileAccess.file_exists(full):
            DirAccess.remove_absolute(full)

func _run() -> void:
    print("RELEASE_STAGE: validating save rules")
    rendered = DisplayServer.get_name() != "headless"
    snapshots = rendered and OS.get_cmdline_user_args().has("--snapshots")
    if rendered:
        DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
    _clean()
    var store := Store.new(Game.EVIDENCE.keys(), Game.REQUIRED)
    var old := {"found": BASE.keys(), "finished": true}
    if not _check(store._normalize(old) == old, "old saves must round-trip without adding a zone"):
        return
    var broken := {"found": ["poster", "end_air", "withdrawal_note", "return_verified", "ferry_receipt", "return_track", "last_letter"], "finished": true, "zone": "../outside"}
    if not _check(store._normalize(broken) == {"found": ["poster"], "finished": false}, "invalid area and out-of-order rewards"):
        return
    var all_ids: Array = Game.EVIDENCE.keys()
    var both: Dictionary = store._normalize({"found": all_ids, "finished": true})
    if not _check(not both.found.has("end_paper") and not both.found.has("end_air") and not both.found.has("last_letter"), "mutually exclusive outcomes"):
        return
    for id in Case.REQUIREMENTS:
        var source := {}
        for key in Case.REQUIREMENTS[id]:
            source[key] = true
        if id == "last_letter":
            source["end_air"] = true
        _check(Case.allowed(id, source, true), id + " complete prerequisites")
        _check(not Case.allowed(id, source, false), id + " old timeline missing")
        for missing in source:
            var partial := source.duplicate()
            partial.erase(missing)
            _check(not Case.allowed(id, partial, true), id + " missing " + missing)
    for key in ["window", "volume", "fov", "text", "quality"]:
        var options := Game.Options.new()
        var before: int = options.values[key]
        options.cycle(key,-1)
        options.cycle(key,1)
        _check(options.values[key] == before, "option roundtrip " + key)
    if failed:
        return
    print("RELEASE_STAGE: instantiating scene")
    game = load("res://scenes/main.tscn").instantiate()
    game.save_path = SAVE
    root.add_child(game)
    game.player.set_physics_process(false)
    await _settle()
    print("RELEASE_STAGE: opening map")
    game._close_modal()
    await _key(KEY_M)
    _check(game.page == "map" and not game.player.can_move, "map did not pause walking")
    await _snap("01_map")
    await _key(KEY_M)
    _check(not game.modal.visible and game.player.can_move, "map toggle")
    await _key(KEY_M)
    await _press("选择走访地点")
    await _press("怀声镇小学")
    _check(game.guidance_enabled and game.tracked_goal().watch == "school_register" and game.collected.is_empty(), "pin without granting evidence")
    _check(Case.directions(game.tracked_goal(),"street").at == L.SCHOOL_DOOR, "pin respects doorway")
    await _key(KEY_M)
    await _press("清除标记")
    _check(game.map_pin.is_empty() and game.tracked_goal().at == L.STREET_POSTER, "restore main goal")
    await _key(KEY_H)
    if rendered:
        await _key(KEY_M)
        await _settle()
        var chart = game.modal_stack.get_child(0)
        var point: Vector2 = chart.global_position + chart.hit_rects.shrine.get_center()
        for down in [true,false]:
            var click := InputEventMouseButton.new()
            click.button_index = MOUSE_BUTTON_LEFT
            click.pressed = down
            click.position = point
            click.global_position = point
            Input.parse_input_event(click)
            await process_frame
        _check(game.map_pin.get("key") == "shrine" and not game.modal.visible, "mouse pin and close")
        game._track_location("")
        await _key(KEY_H)
    if snapshots:
        RenderingServer.set_render_loop_enabled(false)
    await _key(KEY_ESCAPE)
    await _press("画面、操作与声音")
    await _key(KEY_DOWN)
    await _key(KEY_RIGHT)
    _check(game.options.values.quality == 2, "right arrow changes selected option")
    await _key(KEY_LEFT)
    _check(game.options.values.quality == 1, "left arrow changes selected option")
    await _snap("02_options")
    await _key(KEY_ESCAPE)
    await _at("street",Vector3(-2.58,1.01,-6),L.FERRY_DOOR,"enter_ferry")
    await _snap("03_ferry_gate")
    await _use()
    _check(game.current_zone == "ferry", "ferry entrance")
    await _snap("04_ferry_room")
    await _at("ferry",Vector3(2.65,1.01,0.1),L.FERRY_TRAY,"ferry_tray")
    await _use()
    _check(not game.collected.has("ferry_receipt") and game.page != "ticket", "locked drawer")
    game._close_modal()
    await _at("ferry",Vector3(-3.15,1.01,0.1),L.FERRY_MANIFEST,"ferry_manifest")
    await _snap("05_ferry_log")
    await _use()
    _check(game.collected.has("ferry_manifest"), "manifest was not filed")
    game._close_modal()
    await _at("ferry",Vector3(0,1.01,3.22),L.FERRY_EXIT,"exit")
    await _use()
    _check(game.current_zone == "street" and game.player.global_position.distance_to(L.FERRY_RETURN) < 0.05, "exit location")
    if failed:
        return
    # Prefill a legacy four-evidence save. No new record may be picked up as a generic prop.
    game.collected = BASE.duplicate()
    game.finished = true
    game.collected.ferry_manifest = true
    for id in Case.REQUIREMENTS:
        game._investigate(id)
        _check(not game.collected.has(id), "generic pickup bypass for " + id)
    game._go_to("ferry")
    var sequence = game.continuation
    sequence.tray()
    _check(game.page != "ticket", "school gate")
    game.collected.school_register = true
    sequence.tray()
    await _press("拉出回执")
    _check(not game.collected.has("ferry_receipt"), "wrong ticket accepted")
    await _snap("06_wrong_index")
    await _key(KEY_ESCAPE)
    sequence.check_ticket()
    _check(not game.collected.has("ferry_receipt") and sequence.picks == [0,0,1], "cancelled drawer")
    sequence.tray()
    await _press("学生证号")
    await _press("翻看交接簿")
    await _press("回到检索窗")
    _check(game.page == "ticket" and sequence.picks[0] == 1, "paperwork keeps partial index")
    await _press("航次")
    await _press("航次")
    await _press("送达点")
    await _press("送达点")
    await _snap("07_ticket")
    await _press("拉出回执")
    if not _check(game.collected.has("ferry_receipt"), "correct drawer from keyboard"):
        return
    _check(store.load_record(SAVE).data.zone == "ferry", "zone persistence")
    await _snap("08_receipt")
    sequence.show_receipt()
    _check(not game.collected.has("withdrawal_note"), "remote receipt")
    game._close_modal()
    game._go_to("radio")
    game._interview("npc_radio")
    await _press("出示回执")
    _check(game.collected.has("withdrawal_note") and game.active_witness == "npc_radio", "witness receipt and framing")
    await _snap("09_chief")
    await _press("结束问话")
    game._interact("tape")
    await _press("翻到 B 面")
    await _press("核准并回放")
    _check(not game.collected.has("return_track"), "wrong audio sync")
    _check(game.world.deck.running and game.world.deck.rpm > 0.0, "visual deck follows the calibration interface")
    await _key(KEY_ESCAPE)
    _check(sequence.offset == 0 and not game.collected.has("return_track"), "sync cancellation")
    _check(not game.world.deck.running, "cancel releases the transport")
    game._change_option("motion", 1)
    _check(game.world.deck.still and game.world.reduced, "reduced motion reaches physical deck")
    game._change_option("motion", -1)
    _check(not game.world.deck.still, "standard motion restored")
    game._close_modal()
    game._interact("tape")
    await _press("翻到 B 面")
    await _snap("10_drift")
    for i in 3:
        await _key(KEY_RIGHT)
    await _snap("11_aligned")
    await _press("核准并回放")
    if not _check(game.collected.has("return_track"), "aligned audio did not archive"):
        return
    await _press("核实小禾的去向")
    await _press("A. 赊账")
    _check(not game.collected.has("return_verified"), "wrong follow-up inference")
    await _press("C. 学校")
    _check(game.collected.has("return_verified"), "correct follow-up inference")
    await _press("决定如何")
    await _press("写在告示")
    await _press("返回再想想")
    _check(Case.ending(game.collected) == "", "cancelled ending granted")
    var before: Dictionary = game.collected.duplicate()
    await _press("打开话筒")
    var blocked := ProjectSettings.globalize_path(SAVE + ".pending")
    _check(DirAccess.make_dir_absolute(blocked) == OK, "simulate unwritable final checkpoint")
    await _press("确认落款")
    _check(game.save_error != "" and Case.ending(game.collected).is_empty(), "failed save cannot commit an ending in memory")
    _check(not store.load_record(SAVE).data.found.has("end_air"), "failed save cannot commit an ending on disk")
    _check(DirAccess.remove_absolute(blocked) == OK, "remove empty QA obstruction")
    game._close_modal()
    game._interact("tape")
    await _press("决定如何")
    await _press("打开话筒")
    await _press("确认落款")
    _check(Case.ending(game.collected) == "end_air", "on-air ending")
    await _snap("12_end_air")
    sequence.commit()
    _check(not game.collected.has("end_paper") and not sequence.letter(), "ending overwrite or unearned letter")
    game.collected = {}
    game._load_save()
    _check(Case.ending(game.collected) == "end_air" and game.resume_zone == "radio", "ending persisted")
    game.collected = before
    sequence.choose_ending()
    await _press("写在告示")
    await _press("确认落款")
    _check(Case.ending(game.collected) == "end_paper", "paper ending")
    await _snap("13_end_paper")
    game._close_modal()
    game._go_to("street")
    game._close_modal()
    _check(not sequence.letter(), "letter missing crosschecks")
    _check(game.world.get_node_or_null("TownAnomaly") == null, "resolved street still has anomaly")
    game._interact("poster")
    await _press("回看当年")
    _check(game.collected.has("end_paper"), "original notice preserved after correction")
    game._close_modal()
    for id in Case.REQUIREMENTS.last_letter:
        game.collected[id] = true
    game.collected.phone_whisper = true
    game._inspect_phone()
    _check(game.collected.has("last_letter") and not sequence.letter(), "once-only letter")
    await _snap("14_letter")
    game._journal()
    await _snap("15_journal")
    root.size = Vector2i(640,360)
    await _settle()
    game._town_map()
    await _snap("16_small_map")
    var map_view: Rect2 = game.modal_stack.get_parent().get_global_rect().grow(1)
    _check(map_view.encloses(game.modal_stack.get_child(0).get_global_rect()), "whole compact map must start visible")
    game.options.values.text = 2
    game._message("大字阅读", "第一行必须可读。\n\n" + "一张剪下的蓝纸，封口处有两个红色邮戳。\n".repeat(9))
    await _settle()
    _check(game.modal_stack.get_parent().scroll_vertical == 0, "opening paragraph was skipped")
    await _snap("17_large_text")
    await _key(KEY_PAGEDOWN)
    _check(game.modal_stack.get_parent().scroll_vertical > 0, "cannot page through text")
    game._close_modal()
    game._go_to("radio")
    game._interview("npc_radio")
    await _snap("18_small_interview")
    game._close_modal()
    game._restart_case()
    _check(Case.ending(game.collected) == "" and game.resume_zone == "street" and game.current_zone == "street", "restart kept decision/zone")
    game.queue_free()
    await process_frame
    _clean()
    if not failed:
        print("RELEASE_OK: %d checks; map, settings, pier, drawer, tape, endings, bonus, resume, compact UI; %d captures" % [checks, photos])
        quit(0)

func _at(zone: String, at: Vector3, target: Vector3, expected: String) -> void:
    game.player.global_position = at
    game.eye.look_at(target, Vector3.UP)
    await physics_frame
    await process_frame
    var hit := Interaction.choose(game.eye, game.world.hotspots, game.get_world_3d().direct_space_state)
    _check(game.current_zone == zone and hit.get("id", "") == expected, "physical view " + expected)
    physical_id = str(hit.get("id", ""))

func _use() -> void:
    if rendered:
        await _key(KEY_E)
    else:
        # The headless display has no captured mouse. Use the result of the
        # physics ray; the Windows/GL/Vulkan runs must use the actual E event.
        game._interact(physical_id)
        await _settle()

func _settle() -> void:
    for i in 8:
        await process_frame
    if game.modal.visible:
        var area: Rect2 = game.modal.get_global_rect()
        if not _check(Rect2(Vector2.ZERO, Vector2(root.size)).grow(2).encloses(area), "dialogue extends beyond window: " + str(area)):
            for node in game.modal.find_children("*", "Control", true, false):
                if node.visible and node.get_combined_minimum_size().x > 370:
                    print(node.get_class(), " min=", node.get_combined_minimum_size(), " ", str(node.get("text")).left(48))

func _snap(label: String) -> void:
    print("RELEASE_STAGE: ", label)
    await _settle()
    if not rendered or failed:
        return
    if snapshots:
        RenderingServer.set_render_loop_enabled(true)
    for i in range(3 if snapshots else 10):
        await process_frame
    await RenderingServer.frame_post_draw
    var image := root.get_texture().get_image()
    if _check(image != null and not image.is_empty() and image.save_png(OUT + "/" + label + ".png") == OK, "render " + label):
        photos += 1
    if snapshots and label != "01_map":
        RenderingServer.set_render_loop_enabled(false)

func _key(code: Key) -> void:
    if failed:
        return
    for down in [true,false]:
        var event := InputEventKey.new()
        event.keycode = code
        event.physical_keycode = code
        event.pressed = down
        Input.parse_input_event(event)
        await process_frame
    await process_frame

func _press(prefix: String) -> void:
    if failed:
        return
    await _settle()
    var target: Button
    for b in game.modal.find_children("*","Button",true,false):
        if b.text.begins_with(prefix):
            target = b
            break
    if not _check(target != null, "missing control " + prefix):
        return
    for i in 28:
        if root.gui_get_focus_owner() == target:
            break
        await _key(KEY_TAB)
    if not _check(target == root.gui_get_focus_owner(), "unreachable " + prefix):
        return
    await _key(KEY_ENTER)
    await _settle()
