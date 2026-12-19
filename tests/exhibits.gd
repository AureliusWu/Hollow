extends SceneTree
## Check the actual drag-and-drop lifecycle as well as the numerical shortcuts.
const Sources = preload("res://scripts/case/exhibits.gd")
const OUT := "res://build/archive-captures"
var checks := 0
var photos := 0
var failed := false
var game: Node3D

func _initialize() -> void:
    _run.call_deferred()

func _check(valid: bool, why: String) -> bool:
    checks += 1
    if not valid and not failed:
        failed = true
        push_error("ARCHIVE_FAILED: "+why)
        quit(1)
    return valid

func _run() -> void:
    if DisplayServer.get_name() != "headless":
        DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
    for a in Sources.ORDER:
        for b in Sources.ORDER:
            for c in Sources.ORDER:
                for d in Sources.ORDER:
                    var attempt := [a,b,c,d]
                    _check(Sources.diagnose(attempt).is_empty() == (attempt==Sources.ORDER),"incorrect sorting gate")
    _check(Sources.place(["poster"],"bad")==["poster"],"unknown ID accepted")
    _check(Sources.place(Sources.ORDER,"ledger",0)==["ledger","poster","tape","log"],"reorder")
    root.size = Vector2i(1280,720)
    game = load("res://scenes/main.tscn").instantiate()
    game.persistence_enabled = false
    root.add_child(game)
    game.player.set_process_unhandled_input(false)
    game._close_modal()
    game.archive.read("poster")
    game.reconstruction.begin()
    _check(not game.modal.visible,"undiscovered records opened")
    game._investigate("poster")
    await _snap("01_front")
    await _tap(game.archive.print_view.get_global_rect().get_center())
    _check(game.archive.print_view.back and game.archive.annotation.visible,"click didn't turn print")
    await _snap("02_turn")
    game.archive.catalog()
    await _wait()
    _check(game.modal_stack.get_child_count()==2,"catalog exposed another object")
    var seen := {}
    for id in Sources.ITEMS:
        var picture: int = Sources.ITEMS[id][0]
        _check(not seen.has(picture), "shared source image "+id)
        seen[picture] = true
        game.collected[id]=true
        game.archive.read(id)
        await _wait()
        game.archive.print_view.flip()
        _check(game.archive.annotation.text.contains(Sources.ITEMS[id][5]),"missing direction "+id)
        _check(game.archive.annotation.accessibility_description == Sources.ITEMS[id][4],"missing back text "+id)
        _check(not game.archive.annotation.text.contains(Sources.ITEMS[id][4]),"duplicate back text "+id)
    game.archive.catalog()
    await _snap("03_catalog")
    game.reconstruction.begin()
    await _snap("04_table")
    var board = game.reconstruction.desk
    var from: Vector2 = board.cards[0].get_global_rect().get_center()
    var to: Vector2 = board.global_position+board.targets[0].get_center()
    await _motion(from,Vector2.ZERO,false)
    await _pointer(from,true)
    var prev := from
    for i in range(1,8):
        var p := from.lerp(to,i/7.0)
        await _motion(p,p-prev,true)
        prev=p
    await _pointer(to,false)
    await _wait()
    if not _check(game.reconstruction.placed==["log"],"photo drag: "+str(game.reconstruction.placed)):
        return
    await _tap(to)
    _check(game.reconstruction.placed.is_empty(),"take back a placed photo")
    for code in [KEY_2,KEY_3,KEY_4,KEY_1,KEY_ENTER]:
        await _key(code)
    _check(game.page=="sequence" and not game.finished and game.reconstruction.feedback.text.contains("日期"),"wrong day skips reconstruction")
    await _snap("05_wrong_day")
    root.size = Vector2i(640,360)
    await _wait()
    for code in [KEY_2,KEY_2]:
        await _key(code)
    _check(game.reconstruction.placed==Sources.ORDER,"compact numeric shortcuts")
    await _snap("06_compact")
    var actions: HBoxContainer = game.reconstruction.verify.get_parent()
    for action in actions.get_children():
        _check(game.folio.scroll.get_global_rect().grow(1).encloses(action.get_global_rect()),"compact choice hidden "+action.text)
    await _tap(actions.get_child(2).get_global_rect().get_center())
    _check(game.reconstruction.placed.is_empty(),"compact reorder not clickable")
    for code in [KEY_3,KEY_4,KEY_1,KEY_2]:
        await _key(code)
    _check(game.reconstruction.placed==Sources.ORDER,"compact retry")
    await _key(KEY_ENTER)
    _check(game.page!="sequence" and not game.finished,"chronology alone should not confirm a conclusion")
    await _key(KEY_ESCAPE)
    game.options.values.text=2
    game.archive.read("ferry_receipt")
    await _snap("07_compact_source")
    game.archive.print_view.flip()
    _check(game.archive.annotation.visible and not game.archive.print_view.visible,"compact annotation hidden")
    _check(game.archive.page_button.icon != null and game.archive.annotation.text.contains(Sources.ITEMS[game.archive.current][4]),"compact detail lost")
    root.size = Vector2i(1280,720)
    await _wait()
    _check(game.archive.print_view.visible and game.archive.page_button.icon == null and not game.archive.annotation.text.contains(Sources.ITEMS[game.archive.current][4]),"resize did not restore print")
    game.reconstruction.begin()
    await _key(KEY_3)
    await _key(KEY_ESCAPE)
    game.reconstruction.begin()
    _check(game.reconstruction.placed.is_empty() and not game.finished,"unfinished state survived close")
    game.queue_free()
    await process_frame
    if not failed:
        print("ARCHIVE_OK: %d checks, %d framebuffers" % [checks,photos])
        quit()

func _wait() -> void:
    for i in 6:
        await process_frame
    var area := Rect2(Vector2.ZERO,root.get_visible_rect().size)
    _check(area.grow(2.0).encloses(game.modal.get_global_rect()),"window spill "+str(game.modal.get_global_rect()))

func _snap(label: String) -> void:
    await _wait()
    if DisplayServer.get_name()=="headless" or failed:
        return
    await RenderingServer.frame_post_draw
    var image := root.get_texture().get_image()
    _check(image != null and image.save_png(OUT+"/"+label+".png")==OK,"capture "+label)
    photos += 1

func _key(code: Key) -> void:
    for down in [true,false]:
        var key := InputEventKey.new()
        key.keycode = code
        key.pressed = down
        Input.parse_input_event(key)
        await process_frame

func _motion(pos: Vector2, rel: Vector2, pressed: bool) -> void:
    var event := InputEventMouseMotion.new()
    event.position = pos
    event.global_position = pos
    event.relative = rel
    event.screen_relative = rel
    event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
    Input.parse_input_event(event)
    await process_frame

func _pointer(pos: Vector2, down: bool) -> void:
    var click := InputEventMouseButton.new()
    click.position = pos
    click.global_position = pos
    click.button_index = MOUSE_BUTTON_LEFT
    click.pressed = down
    click.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
    Input.parse_input_event(click)
    await process_frame

func _tap(pos: Vector2) -> void:
    await _motion(pos,Vector2.ZERO,false)
    await _pointer(pos,true)
    await _pointer(pos,false)
