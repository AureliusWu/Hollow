extends SceneTree
## Exercise the window's real close_requested signal on the ordinary game scene.
## This case needs a wholly new profile. Only visual_suite.ps1 provides one.
const Store=preload("res://scripts/save_store.gd")
var checks:=0
var failures:=0

func _initialize() -> void:
    run.call_deferred()

func check(ok: bool, why: String) -> void:
    checks+=1
    if not ok:
        failures+=1
        push_error("CLOSE "+why)

func isolated() -> bool:
    var path:=ProjectSettings.globalize_path("user://").replace("\\","/").simplify_path().to_lower()
    var dir:=ProjectSettings.globalize_path("res://build/qa60").replace("\\","/").simplify_path().to_lower()
    return path.begins_with(dir+"/visual-") and "/v60_close-" in path and "/profile/" in path and not Store.has_record_files(Store.CURRENT)

func near_point(street: Dictionary, name: String, want: Vector2) -> bool:
    var coords: Array=street.get("bookmarks",{}).get(name,[])
    if coords.size()!=2: return false
    return Vector2(coords[0],coords[1]).distance_to(want*100.)<1.5

func key(code: Key) -> void:
    for pressed in [true,false]:
        var event:=InputEventKey.new()
        event.keycode=code
        event.pressed=pressed
        root.push_input(event)
        await process_frame

func run() -> void:
    if not isolated():
        push_error("Use tools/v60/visual_suite.ps1 -Suite edges in a new test directory.")
        quit(2)
        return
    var initial:=auto_accept_quit
    change_scene_to_file("res://scenes/main.tscn")
    await scene_changed
    var game: Variant=current_scene
    check(game.normal_session and not auto_accept_quit,"ordinary investigation handles close")
    game._return_to_title()
    await scene_changed
    check(auto_accept_quit==initial,"title inherits the original close policy")
    check(not FileAccess.file_exists(Store.CURRENT),"returning to title never creates a blank save")
    change_scene_to_file("res://scenes/main.tscn")
    await scene_changed
    game=current_scene
    check(game.normal_session and not auto_accept_quit,"guard active again")
    game.neighbors.act("bike.loan")
    await key(KEY_Z)
    await key(KEY_A)
    await key(KEY_W)
    var sheet=game.neighbors.notes.surface
    var first: Vector2=sheet.pan
    check(first.x<0 and first.y<0 and sheet.moved,"moved sheet without a modal change")
    var before:=FileAccess.get_sha256(Store.CURRENT)
    # A directory at the staging file path simulates a failed write. Remove
    # only this empty directory if this process successfully created it.
    var stuck:=ProjectSettings.globalize_path(Store.CURRENT+".pending")
    if DirAccess.make_dir_absolute(stuck)!=OK:
        push_error("Could not prepare write failure")
        quit(2)
        return
    root.close_requested.emit()
    for i in 4: await process_frame
    var labels: Array[String]=[]
    for button in game.modal_stack.find_children("*","Button",true,false):
        labels.append(button.text)
    check(not game.save_error.is_empty() and "返回调查菜单" in labels and "放弃未保存的进度并退出" in labels,"blocked write gives the player a choice")
    check(before==FileAccess.get_sha256(Store.CURRENT),"last good save unchanged while blocked")
    check(DirAccess.remove_absolute(stuck)==OK,"cleared just the test obstruction")
    await key(KEY_ENTER)
    check(current_scene==game and game.modal.visible,"safe default keeps the investigation open")
    game._retry_save()
    check(game.save_error.is_empty(),"retry succeeded")
    var store:=Store.new(game.EVIDENCE.keys(),game.REQUIRED)
    var restored=store.load_record(Store.CURRENT).data.street_file
    check(near_point(restored,"bike.loan",first),"retry preserved the unsaved front")
    game.neighbors.act("bike.loan")
    await key(KEY_F)
    await key(KEY_S)
    await key(KEY_D)
    var last: Vector2=game.neighbors.notes.surface.pan
    check(game.page=="street_original" and last.x>0 and last.y>0 and game.neighbors.notes.surface.moved,"direct close from the back")
    root.close_requested.emit()
    # A successful SceneTree.quit takes effect at the end of this frame.
    restored=store.load_record(Store.CURRENT).data.street_file
    check(near_point(restored,"bike.loan#back",last) and near_point(restored,"bike.loan",first),"X flushes both bookmarks")
    check(restored.facts==["bike.loan"] and restored.details.get("bike.loan",false),"no other evidence from closing")
    print("V60_CLOSE checks=",checks," failures=",failures)
    if failures: quit(1)
    await create_timer(1.).timeout
    push_error("Window did not close after a successful save")
    quit(1)
