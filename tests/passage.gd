extends SceneTree
## Check the visible frame before the synchronous build and its input guard.
const Passage = preload("res://scripts/ui/passage.gd")
const L = preload("res://scripts/landmarks.gd")
const OUT := "res://build/passage"
var game: Node3D
var checks:=0
var errors:=0
var shots:=0

func _initialize() -> void:
    _run.call_deferred()

func _check(ok: bool, why: String) -> void:
    checks+=1
    if not ok:
        errors+=1
        push_error("PASSAGE_FAILED: "+why)

func _tick(n:=4) -> void:
    for i in n:
        await process_frame

func _capture(key: String) -> void:
    var picture:=root.get_texture().get_image()
    _check(picture!=null and not picture.is_empty() and picture.save_png(OUT+"/"+key+".png")==OK,key)
    shots+=1

func _aim(from: Vector3, point: Vector3) -> void:
    game.player.global_position=from
    game.eye.look_at(point,Vector3.UP)
    await _tick(6)

func _door(destination: String, key: String, menu: bool=false) -> void:
    var zone: String=game.current_zone
    RenderingServer.frame_post_draw.connect(_capture.bind(key),CONNECT_ONE_SHOT)
    game._inspect_at_center()
    _check(game.crossing and not game.player.can_move and game.has_node("Passage"),"door starts "+key)
    if not game.has_node("Passage"):
        return
    var title:Control=game.get_node("Passage").get_child(0)
    _check(title.accessibility_name==destination,"named destination "+key)
    game._inspect_at_center()
    _check(game.current_zone==zone and game.crossing,"single request only")
    if menu:
        game._menu()
    await _tick(6)
    _check(not game.has_node("Passage") and not game.crossing,"unlock "+key)
    if menu:
        _check(game.modal.visible and not game.player.can_move and game.current_zone==zone,"interruption retains case")
        game._close_modal()
    else:
        _check(game.player.can_move and game.current_zone!=zone,"move on arrival "+key)

func _run() -> void:
    if DisplayServer.get_name()=="headless":
        push_error("A rendering window is required")
        quit(1)
        return
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
    var title:Node3D=load("res://scenes/title.tscn").instantiate()
    title.preview=true
    root.add_child(title)
    for size in [Vector2i(1280,720),Vector2i(640,360)]:
        root.size=size
        title.menu.hide()
        title.scene_art.modulate=Color(.37,.42,.48)
        var card:=Passage.present(title,"第一案   ·   广播里的人",true,size.x==1280)
        await _tick()
        await RenderingServer.frame_post_draw
        _capture("title-"+str(size.x))
        _check(card.get_child(0).size==Vector2(size),"screen fitted")
        card.queue_free()
        await _tick()
    title.queue_free()
    await _tick()
    game=load("res://scenes/main.tscn").instantiate()
    game.persistence_enabled=false
    root.add_child(game)
    current_scene=game
    game._close_modal()
    game.player.set_physics_process(false)
    game.player.set_process_unhandled_input(false)
    root.size=Vector2i(640,360)
    await _aim(Vector3(2.69,.9,-8.),L.RADIO_DOOR)
    await _door("旧广播站","interrupt",true)
    root.size=Vector2i(1280,720)
    await _aim(Vector3(2.69,.9,-8.),L.RADIO_DOOR)
    await _door("旧广播站","radio")
    _check(game.current_zone=="radio","radio reached")
    await _aim(Vector3(-2.8,.9,3.6),L.RADIO_EXIT)
    await _door("旧街","street")
    _check(game.current_zone=="street","street reached")
    await _aim(Vector3(-2.69,.9,4.),L.SHOP_DOOR)
    game.hud.hide()
    game._inspect_at_center()
    _check(game.current_zone=="shop" and not game.crossing and not game.has_node("Passage"),"hidden UI")
    _check(game.collected.is_empty(),"no records added")
    game.queue_free()
    await _tick()
    if not errors and shots==5:
        print("PASSAGE_OK: ",checks," checks; ",shots," frames; quick repeat, interruption and hidden UI")
        quit(0)
    else:
        quit(1)
