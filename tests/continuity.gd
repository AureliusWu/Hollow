extends SceneTree
## Validate the original field-of-view report in the exact gameplay scenes.
const OUT := "res://build/continuity"
var game: Node3D
var captures := 0
var checks := 0
var failed := false
var render := false
var snapshots := false

func _initialize() -> void:
    _test.call_deferred()

func _expect(ok: bool, detail: String) -> void:
    checks += 1
    if not ok:
        failed=true
        push_error("CONTINUITY_FAILED: "+detail)

func _tick(frames := 3) -> void:
    for i in frames:
        await process_frame

func _snap(name: String) -> void:
    if not render: return
    if snapshots:
        RenderingServer.set_render_loop_enabled(true)
        await process_frame
    await RenderingServer.frame_post_draw
    if snapshots:RenderingServer.set_render_loop_enabled(false)
    var frame := root.get_texture().get_image()
    _expect(frame != null and frame.save_png(OUT+"/"+name+".png")==OK,name+" capture")
    captures+=1

func _test() -> void:
    render=DisplayServer.get_name()!="headless"
    snapshots=render and OS.get_cmdline_user_args().has("--snapshots")
    if snapshots:RenderingServer.set_render_loop_enabled(false)
    if render:
        DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
    game=load("res://scenes/main.tscn").instantiate()
    game.persistence_enabled=false
    game.options.apply_to_window(root)
    root.add_child(game)
    var player: CharacterBody3D=game.player
    var eye: Camera3D=game.eye
    player.set_physics_process(false)
    player.set_process_unhandled_input(false)
    game._close_modal()
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    for person in ["npc_radio","npc_shop"]:
        var shop: bool=person=="npc_shop"
        var area: String="shop" if shop else "radio"
        root.size=Vector2i(1280,720)
        game._go_to(area)
        await _tick(4)
        var actor: Node3D=game.world.get_node("Witness_"+person)
        var who := actor.get_instance_id()
        var foil:Label3D=actor.get_node("HandsPivot/Binding/Foil")
        _expect(foil.text==("进货簿" if shop else "设备检修"),"distinguish hand props from open evidence")
        var arms:MeshInstance3D=actor.get_node("HandsPivot/Arms")
        _expect(arms.find_blend_shape_by_name("Hold")>=0 and arms.find_blend_shape_by_name("Offer")>=0,"arm gestures")
        var face: MeshInstance3D=actor.get_node("HeadPivot/Visage")
        var lens_id := face.mesh.get_instance_id()
        var albedo: Material=face.get_active_material(0)
        var same_room: int=game.world.get_child(0).get_instance_id()
        _expect(is_instance_valid(albedo),"face material")
        var where: Vector3=actor.global_position
        var level: float=actor.call("focus_height")
        for shot in [0,1]:
            game.options.values.portraits=shot
            player.global_position=where+Vector3(.25 if shop else -.24,.896,2.60 if shot==0 else 1.13)
            eye.look_at(where+Vector3(0,1.12 if shot==0 else level-.12,0))
            await _tick(9)
            var before:=eye.transform
            var lens:=eye.fov
            var feet:=player.global_position
            if shot==0:
                await _snap(area+"-01-field")
                eye.fov=39
                eye.look_at(where+Vector3(0,level-.30,0))
                await _tick()
                await _snap(area+"-02-look")
                eye.transform=before
                eye.fov=lens
            game._interview(person)
            await _tick(34)
            _expect(game.conversation_stage.active and not game.folio.canvas.visible,"live interview")
            _expect(actor.visible and actor.speaking and face.is_visible_in_tree(),"visible speaking witness")
            _expect(game.world.get_child(0).get_instance_id()==same_room,"unchanged room")
            _expect(eye.fov<lens and player.global_position==feet,"framing without moving player")
            var eyes: Node3D=actor.get_node("HeadPivot/EyeL")
            var marker:=eye.unproject_position(eyes.global_position)
            _expect(Rect2(Vector2.ZERO,Vector2(root.size)).has_point(marker) and not game.modal.get_global_rect().has_point(marker),"view unobstructed")
            await _snap(area+("-03-interview" if shot==0 else "-06-medium"))
            game._interview_topic(person,"ledger" if shop else "tape")
            await _tick(24)
            if shot==0:await _snap(area+"-04-answer")
            _expect(actor.get_instance_id()==who and face.mesh.get_instance_id()==lens_id and face.get_active_material(0)==albedo,"same mesh and material")
            _expect(not game.folio.canvas.visible,"no portrait on topic switch")
            var clasp:=arms.get_blend_shape_value(arms.find_blend_shape_by_name("Hold"))
            _expect(clasp>.05 and absf(foil.get_parent().rotation.x+.177*clasp)<.0001,"cover follows gesture")
            game._close_modal()
            Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
            _expect(eye.transform.is_equal_approx(before) and is_equal_approx(eye.fov,lens) and player.global_position==feet,"return to original view")
            await _tick()
            if shot==0:await _snap(area+"-05-return")
    game.queue_free()
    await _tick(6)
    if not failed:
        print("CONTINUITY_OK: ",checks," checks; ",captures," views")
    if snapshots:RenderingServer.set_render_loop_enabled(true)
    quit(1 if failed else 0)
