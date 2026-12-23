extends SceneTree
## Independent first-person occlusion, viewport and equipment checks.
const OUT := "res://build/post"
const L = preload("res://scripts/landmarks.gd")
const Hit = preload("res://scripts/interaction.gd")
var game: Node3D
var frames := 0
var checks := 0
var errors := 0
var render := false
var snapshots := false
var eye: Camera3D
var player: CharacterBody3D

func _initialize() -> void:
    run.call_deferred()

func check(valid: bool,detail: String) -> void:
    checks+=1
    if not valid:
        errors+=1
        push_error("POST_OFFICE_FAILED: "+detail)

func tick(n := 5) -> void:
    for i in n:
        await process_frame

func capture(key: String) -> void:
    if not render:
        return
    if snapshots:
        RenderingServer.set_render_loop_enabled(true)
        await process_frame
    await RenderingServer.frame_post_draw
    if snapshots:RenderingServer.set_render_loop_enabled(false)
    var src := root.get_texture().get_image()
    check(src!=null and src.save_png(OUT+"/"+key+".png")==OK,"frame "+key)
    frames+=1

func place(at: Vector3, target: Vector3, key: String,shot: String, fov := 66.) -> void:
    player.global_position=at
    eye.fov=fov
    eye.look_at(target)
    await physics_frame
    await tick(4)
    var space := game.get_world_3d().direct_space_state
    var test := PhysicsShapeQueryParameters3D.new()
    test.shape=player.get_node("CollisionShape3D").shape
    test.collision_mask=1
    test.transform=player.global_transform
    check(space.intersect_shape(test,1).is_empty(),"overlap "+shot)
    if not key.is_empty():
        var hit := Hit.choose(eye,game.world.hotspots,space)
        check(hit.get("id")==key,"select "+key+" at "+str(at)+" got "+str(hit))
    await capture(shot)

func map_test() -> void:
    for screen in [Vector2i(1280,720),Vector2i(640,360),Vector2i(800,600),Vector2i(1440,900)]:
        root.size=screen
        game._town_map()
        await tick(9)
        await capture("map-"+str(screen.x))
        var chart: Control=game.modal_stack.get_child(0)
        if render:
            check(chart.hit_rects.has("post"),"missing office at "+str(screen))
            for id in chart.hit_rects:
                var a: Rect2=chart.hit_rects[id]
                check(Rect2(Vector2.ZERO,chart.size).encloses(a),"point outside "+id+str(a))
                for other in chart.hit_rects:
                    if other!=id:
                        check(not a.intersects(chart.hit_rects[other]),"map overlap "+id+" "+other+" "+str(screen))
        game._close_modal()

func run() -> void:
    render=DisplayServer.get_name()!="headless"
    snapshots=render and OS.get_cmdline_user_args().has("--snapshots")
    if snapshots:RenderingServer.set_render_loop_enabled(false)
    if render:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
    root.size=Vector2i(1280,720)
    game=load("res://scenes/main.tscn").instantiate()
    game.persistence_enabled=false
    game.options.apply_to_window(root)
    root.add_child(game)
    player=game.player
    eye=game.eye
    player.set_physics_process(false)
    player.set_process_unhandled_input(false)
    game._close_modal()
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    await tick()
    await place(Vector3(2.66,1.01,7.55),Vector3(7.92,1.83,5.67),"","01-street")
    await place(Vector3(5.214,1.01,6.03),L.POST_DOOR,"enter_post","02-front")
    game._inspect_at_center()
    await tick(5)
    check(game.current_zone=="post","entry")
    if game.current_zone!="post":
        game._go_to("post")
    await place(player.global_position,Vector3(0,1.38,-1.3),"","03-room",64)
    await place(Vector3(-1.98,.936,1.20),L.SERVICE_CARD,"wire_order","04-card",46)
    await place(Vector3(2.01,.94,.90),L.WIRE_PUNCH,"punch","05-punch",49)
    await place(Vector3(.05,.94,-.35),L.PATCH_PANEL,"patch","06-panel",48)
    var bench: Node3D=game.world.bench
    check(bench.cords.get_child_count()==0 and not bench.receipt.visible,"early state")
    bench.press(true)
    bench.cables([1,2,0],true)
    await tick(5)
    check(bench.cords.get_child_count()>0 and bench.receipt.visible,"completed rig")
    await capture("07-cords")
    bench.restore(game.collected)
    check(bench.cords.get_child_count()==0 and not bench.receipt.visible,"reversible rig")
    await place(Vector3(0,.94,2.19),L.POST_EXIT,"exit","08-door")
    game._inspect_at_center()
    await tick(4)
    check(game.current_zone=="street" and player.global_position.distance_to(L.POST_RETURN)<.01,"street return")
    await place(Vector3(3.107,.98,16.51),L.PUBLIC_PHONE,"public_phone","09-phone",48)
    await map_test()
    game.queue_free()
    await tick(5)
    if errors==0:
        print("POST_OFFICE_OK: ",checks," checks; ",frames," views")
    if snapshots:RenderingServer.set_render_loop_enabled(true)
    quit(1 if errors else 0)
