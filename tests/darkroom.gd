extends SceneTree
## Domain combinatorics, save isolation and device operations. The continuous
## journey suite separately walks the streets and enters the shop via E.
const Game = preload("res://scripts/game.gd")
const Roll = preload("res://scripts/darkroom/roll.gd")
const Store = preload("res://scripts/save_store.gd")
const OUT := "res://build/roll-captures"
var base := "user://qa/lab-%d/" % OS.get_process_id()
var game: Node3D
var failed := false
var checks := 0
var photos := 0
var rendered := false
var normal_size := Vector2i(1280,720)

func _initialize() -> void:
    _run.call_deferred()

func _check(ok: bool, why: String) -> bool:
    checks += 1
    if not ok and not failed:
        failed = true
        push_error("ROLL_FAILED: "+why)
        quit(1)
    return ok

func _run() -> void:
    rendered = DisplayServer.get_name() != "headless"
    if rendered:
        DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
    if not _domain():
        return
    _scene()
    await _wait()
    game._close_modal()
    game.darkroom._ask()
    game.darkroom._answer(1)
    game.darkroom.act("lab_envelope")
    game.darkroom.act("enlarger")
    _check(game.collected.is_empty() and not game.modal.visible, "remote acquisition")
    game._go_to("studio")
    game._interact("enlarger")
    _check(game.page != "exposure","device opened without film")
    await _press("标出位置")
    _check(game.tracked_goal().watch == "lab_envelope","first marker")
    game._interact("lab_envelope")
    _check(game.tracked_goal().watch == "quay_print","adaptive marker")
    await _snap("01_envelope")
    await _press("继续")
    game._interact("enlarger")
    await _snap("02_negative")
    await _press("按下快门")
    _check(game.darkroom.prompt.text.contains("反了") and not game.collected.has("quay_print"),"reversed frame accepted")
    await _press("翻转底片")
    await _press("按下快门")
    _check(game.darkroom.prompt.text.contains("偏白"),"short exposure feedback")
    await _key(KEY_RIGHT)
    await _key(KEY_ESCAPE)
    game._interact("enlarger")
    var head = game.darkroom.device
    _check(not head.emulsion_down and head.seconds == 2,"closing left transient state")
    await _wait()
    await _click(head.global_position+head.carrier.get_center())
    await _click(head.global_position+head.slider.position+Vector2(head.slider.size.x*0.625,6))
    if not _check(head.emulsion_down and head.seconds == 6,"mouse film flip or time setting"):
        return
    await _press("按下快门")
    for i in 62:
        await process_frame
    _check(game.collected.has("quay_print"),"first print not archived")
    _check(game.world.find_child("Print0",true,false).get_node("Photo").visible,"physical print stale")
    await _snap("03_first_print")
    game._close_modal()
    game._interact("lightbox")
    _check(game.page != "lightbox","single frame opened pair")
    game.queue_free()
    await process_frame
    _scene()
    await _wait()
    _check(game.current_zone == "studio" and game.collected.has("quay_print"),"resume in darkroom")
    game._close_modal()
    game._interact("enlarger")
    _check(game.darkroom.frame_index == 1,"wrong negative on resume")
    var previous_size := root.size
    root.size = Vector2i(640,360)
    await _wait()
    await _press("翻转底片")
    for i in 3:
        await _key(KEY_RIGHT)
    await _press("按下快门")
    _check(game.darkroom.prompt.text.contains("太黑") and not game.collected.has("threshold_print"),"long exposure accepted")
    await _snap("04_compact_retry")
    await _key(KEY_LEFT)
    await _press("按下快门")
    _check(game.collected.has("threshold_print"),"second frame missing")
    await _press("拿到灯箱")
    _check(not game.modal.visible and game.tracked_goal().watch == "coat_route","lamp guidance")
    game._interact("lightbox")
    await _snap("05_compact_pair")
    root.size = previous_size
    await _wait()
    await _select(0,0)
    await _select(1,1)
    await _press("核对两处")
    _check(not game.collected.has("patch_link") and not game.collected.has("hand_link"),"accepted invalid pair")
    await _snap("06_bad_pair")
    await _select(0,2)
    await _select(1,3)
    await _press("核对两处")
    _check(game.collected.has("patch_link"),"valid patch pair ignored")
    await _key(KEY_ESCAPE)
    game._interact("lightbox")
    await _wait()
    var box = game.darkroom.plate
    _check(box.selected == [-1,-1],"reopened with stale selection")
    for i in 12:
        if root.gui_get_focus_owner() == box:
            break
        await _key(KEY_TAB)
    if not _check(root.gui_get_focus_owner() == box,"loupe unreachable by keyboard"):
        return
    await _key(KEY_RIGHT)
    await _key(KEY_ENTER)
    for i in 5:
        await _key(KEY_RIGHT)
    await _key(KEY_SPACE)
    _check(box.selected == [1,2],"keyboard samples: "+str(box.selected))
    await _snap("07_loupe")
    await _press("核对两处")
    _check(game.collected.has("hand_link"),"valid hand pair ignored")
    await _snap("08_archived")
    await _press("写下比对")
    await _press("A. ")
    _check(not game.collected.has("coat_route"),"bad route accepted")
    await _press("B. ")
    _check(game.collected.has("coat_route") and not game.collected.has("coat_account"),"conclusion reward")
    game._close_modal()
    game._go_to("shop")
    game._interview("npc_shop")
    game.darkroom._ask()
    _check(not game.collected.has("coat_account"),"not asked about ledger, no physical coat yet")
    game._interview_topic("npc_shop","ledger")
    game._close_modal()
    game._go_to("street")
    game._interact("raincoat")
    game._close_modal()
    game._go_to("shop")
    game._interview("npc_shop")
    await _press("出示两张相纸")
    _check(game.collected.has("coat_account") and Roll.next(game.collected).is_empty(),"coda missing")
    await _snap("09_account")
    game._close_modal()
    game._journal()
    await _press("借衣处")
    await _press("放大两张")
    _check(game.page == "roll_review","album inaccessible")
    await _snap("10_album")
    game._close_modal()
    game._town_map()
    await _snap("11_map")
    root.size = Vector2i(640,360)
    await _snap("12_map_small")
    var hit: Dictionary = game.modal_stack.get_child(0).hit_rects
    for i in hit:
        for j in hit:
            if i!=j:
                _check(not hit[i].intersects(hit[j]),"overlapping compact pins: "+i+"/"+j)
    var loaded: Dictionary = Store.new(Game.EVIDENCE.keys(),Game.REQUIRED).load_record(base+"lab.json")
    _check(loaded.data.found == game.collected.keys() and loaded.data.zone == "shop","branch record roundtrip")
    game.queue_free()
    await process_frame
    _clean()
    if not failed:
        print("DARKROOM_OK: %d rules and UI checks, %d framebuffers" % [checks,photos])
        quit()

func _domain() -> bool:
    var store := Store.new(Game.EVIDENCE.keys(),Game.REQUIRED)
    var current := base+"v2.json"
    var old := base+"v1.json"
    var legacy := base+"v0.json"
    _check(store.write_record(legacy,{"found":["poster"]}),"test legacy write")
    _check(Store.read_path(current,old,legacy)==legacy,"v0 fallback")
    _check(store.write_record(old,{"found":["ledger","poster"],"zone":"school"}),"test previous write")
    _check(Store.read_path(current,old,legacy)==old,"v1 priority")
    var original := FileAccess.get_file_as_bytes(old)
    _check(store.write_record(current,{"found":[]}),"test current write")
    _check(Store.read_path(current,old,legacy)==current and FileAccess.get_file_as_bytes(old)==original,"new restart revived old campaign or damaged v1")
    var reverse := Roll.IDS.duplicate()
    reverse.reverse()
    reverse.append("shop_testimony")
    _check(Roll.validate(reverse)==reverse,"reverse order of valid records")
    for bits in 256:
        var ids: Array = ["shop_testimony"]
        for i in 8:
            if bits & (1<<i):
                ids.append(Roll.IDS[i])
        var kept := Roll.validate(ids)
        var seen := {"shop_testimony":true}
        for id in kept:
            seen[id] = true
        _check(kept==Roll.validate(kept),"normalization is not idempotent")
        for id in Roll.IDS:
            _check(kept.has(id)==(ids.has(id) and Roll.eligible(id,seen)),"invalid dependency: "+id)
    for frame in 2:
        for seconds in range(1,10):
            for orientation in [true,false]:
                var result := Roll.exposure_feedback(frame,seconds,orientation)
                _check(result.is_empty() == (orientation and seconds == [6,4][frame]),"exposure truth table")
    for left in range(-1,5):
        for right in range(-1,5):
            _check((not Roll.link(left,right).is_empty()) == ([left,right] in [[1,2],[2,3]]),"pair truth table")
    return not failed

func _clean() -> void:
    for path in ["v2.json","v1.json","v0.json","lab.json"]:
        for tail in Store.COPIES:
            if FileAccess.file_exists(base+path+tail):
                DirAccess.remove_absolute(ProjectSettings.globalize_path(base+path+tail))
    DirAccess.remove_absolute(ProjectSettings.globalize_path(base))

func _scene() -> void:
    game = load("res://scenes/main.tscn").instantiate()
    game.save_path = base+"lab.json"
    root.add_child(game)
    game.player.set_process_unhandled_input(false)
    game.options.values.motion = 1

func _wait() -> void:
    for i in 5:
        await process_frame
    if game.modal.visible:
        _check(Rect2(Vector2.ZERO,root.get_visible_rect().size).grow(2).encloses(game.modal.get_global_rect()),"panel clipped: "+str(game.modal.get_global_rect()))

func _snap(label: String) -> void:
    print("ROLL_STAGE: ",label)
    await _wait()
    if not rendered or failed:
        return
    await RenderingServer.frame_post_draw
    var image := root.get_texture().get_image()
    if _check(image != null and not image.is_empty() and image.save_png(OUT + "/" + label + ".png") == OK, "render " + label):
        photos += 1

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
    await _wait()
    var target: Button
    for b in game.modal.find_children("*","Button",true,false):
        if b.visible and b.text.begins_with(prefix):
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
    await _wait()

func _click(at: Vector2) -> void:
    for down in [true,false]:
        var event := InputEventMouseButton.new()
        event.position = at
        event.global_position = at
        event.button_index = MOUSE_BUTTON_LEFT
        event.pressed = down
        Input.parse_input_event(event)
        await process_frame

func _select(side: int, detail: int) -> void:
    var box = game.darkroom.plate
    var rect: Rect2 = box.frames[side]
    var point: Vector2 = Roll.DETAILS[side][detail][1]
    await _click(box.global_position+rect.position+rect.size*point)
