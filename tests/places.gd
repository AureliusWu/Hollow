extends SceneTree
## Regression of the user's entry-view report, and scene-specific geometry.
const OUT := "res://build/places"
const L = preload("res://scripts/landmarks.gd")
var game: Node3D
var eye: Camera3D
var player: CharacterBody3D
var checks:=0
var errors:=0
var views:=0
var render := false
var snapshots := false

func _initialize() -> void:
    run.call_deferred()

func check(ok: bool,why: String) -> void:
    checks+=1
    if not ok:
        push_error("PLACES_FAILED: "+why)
        errors+=1

func tick(n:=5) -> void:
    for i in n:
        await process_frame

func shot(key: String) -> void:
    if render:
        if snapshots:
            RenderingServer.set_render_loop_enabled(true)
            await process_frame
        await RenderingServer.frame_post_draw
        if snapshots:RenderingServer.set_render_loop_enabled(false)
        var src:=root.get_texture().get_image()
        check(src!=null and src.save_png(OUT+"/"+key+".png")==OK,"frame "+key)
        views+=1

func entry(area: String) -> void:
    game._go_to(area)
    var actor:Node3D=game.world.get_node("Witness_npc_"+area)
    for screen in [Vector2i(1280,720),Vector2i(800,600)]:
        root.size=screen
        await tick(12)
        var frame:=Rect2(Vector2.ZERO,root.get_visible_rect().size).grow(-6.)
        for p in [actor.position+Vector3.UP*1.74,actor.position+Vector3.UP*.034,
            actor.position+Vector3(.41,1.04,0),actor.position+Vector3(-.41,1.04,0),
            L.RADIO_LOG if area=="radio" else L.SHOP_LEDGER]:
            var marker:=eye.unproject_position(p)
            check(frame.has_point(marker),"%s %s %s out of %s at %s"%[area,screen,p,frame,marker])
        await shot(area+"-"+str(screen.x))

func look(where: Vector3, at: Vector3, lens: float, key: String) -> void:
    player.global_position=where
    eye.fov=lens
    eye.look_at(at)
    await tick(7)
    await shot(key)

func windows() -> int:
    var lit:=0
    var total:=0
    for pane in game.world.get_node("TownSet").find_children("*","MeshInstance3D",true,false):
        var material=pane.material_override
        if not material is ShaderMaterial or material.shader != preload("res://assets/shaders/sash.gdshader"):
            continue
        total+=1
        if material.get_shader_parameter("lit"):
            lit+=1
    check(total==16, "four façades and four corner panes")
    return lit

func street() -> void:
    game._go_to("street")
    var normal:=windows()
    check(normal>0 and normal<12,"mixed room lighting at dusk")
    var pot:MeshInstance3D=game.world.find_child("Foliage",true,false)
    check(pot!=null and pot.mesh.get_surface_count()==1,"curved leaf cluster")
    var steel:MultiMeshInstance3D=game.world.get_node("TownSet/Roadster/Steelwork")
    check(steel.multimesh.instance_count>280,"bicycle wheel, fender and basket fittings")
    var clump:=pot.mesh
    check(game.world.find_child("Ivy",true,false)!=null,"ivy at windowsill")
    var at:=Vector3(-5.1,3.22,7.46)
    var stand:=Vector3(-.21,.908,10.4)
    await look(stand,at,56.,"shop-window")
    await look(Vector3(-2.48,.903,10.65),Vector3(-4.406,.971,8.26),38.,"roadster")
    game.collected.tape=true
    game._go_to("street")
    check(game.collected.has("town_echo") and game.modal.visible,"street anomaly before lights check")
    game._close_modal()
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    check(windows()==0, "windows dark after playback")
    check(game.world.find_child("Foliage",true,false).mesh==clump, "shared leaf mesh")
    await look(stand,at,56.,"dark-window")
    game.collected.end_air=true
    game._go_to("street")
    check(windows()>normal,"broadcast reaches every house")
    check(not game.modal.visible,"no repeated street anomaly after conclusion")
    await look(stand,at,56.,"lit-window")
    game.collected.erase("end_air")
    game.collected.end_paper=true
    game._go_to("street")
    check(windows()==normal,"paper outcome restores ordinary window lights")
    game.collected.erase("end_paper")

func ferry() -> void:
    game.options.values.motion=0
    game.collected["tape"]=true
    game._go_to("ferry")
    var vessel:Node3D=game.world.get_node("FerrySet/RiverLaunch")
    check(vessel.is_processing(),"boat moves")
    var before:=vessel.transform
    await tick(9)
    check(not before.is_equal_approx(vessel.transform),"buoyancy")
    await shot("pier")
    for i in 48:
        vessel._process(.136)
        var rope:MeshInstance3D=vessel.line
        var direction:=Vector3.UP*(rope.mesh as CylinderMesh).height*.5
        check((rope.transform*(-direction)).distance_to(vessel.pile)<.002,"fixed post")
        check((rope.transform*direction).distance_to(vessel.transform*vessel.bollard)<.002,"line follows boat")
    await look(Vector3(.581,.9,-5.13),Vector3(.42,.808,-13.),53.,"ferry")
    await look(Vector3(-2.935,.9,-5.16),Vector3(.15,1.,-13.),36.,"ferry-left")
    await look(Vector3(2.984,.9,-5.16),Vector3(.35,.95,-13.),36.,"ferry-right")
    game.options.values.motion=1
    game._go_to("ferry")
    vessel=game.world.get_node("FerrySet/RiverLaunch")
    before=vessel.transform
    await tick(11)
    check(not vessel.is_processing() and before.is_equal_approx(vessel.transform),"still mode")
    check(vessel.find_child("Wheelhouse",true,false)!=null and vessel.find_child("Planking",true,false)!=null,"complete launch")

func run() -> void:
    render=DisplayServer.get_name()!="headless"
    snapshots=render and OS.get_cmdline_user_args().has("--snapshots")
    if snapshots:RenderingServer.set_render_loop_enabled(false)
    if render:
        DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
    game=load("res://scenes/main.tscn").instantiate()
    game.persistence_enabled=false
    game.options.apply_to_window(root)
    root.add_child(game)
    game._close_modal()
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    player=game.player
    eye=game.eye
    player.set_physics_process(false)
    player.set_process_unhandled_input(false)
    var lens:=eye.fov
    await entry("radio")
    await entry("shop")
    root.size=Vector2i(1280,720)
    game._go_to("school")
    check(game.world.has_node("InteriorProps/CrayonStudies/SchoolWork1"),"school board")
    await look(Vector3(-3.42,.92,1.81),Vector3(-3.43,2.15,5.61),44.,"studies")
    eye.fov=lens
    game._go_to("shrine")
    check(game.world.has_node("ShrineSet/GildedWood/Cranes"),"wood panel")
    await tick()
    await shot("shrine")
    await look(Vector3(2.88,.9,-1.6),Vector3(.77,1.985,-4.137),55.,"altar")
    eye.fov=lens
    await street()
    eye.fov=lens
    await ferry()
    game.queue_free()
    await tick(9)
    if not errors:
        print("PLACES_OK: ",checks," checks; ",views," views")
    if snapshots:RenderingServer.set_render_loop_enabled(true)
    quit(1 if errors else 0)
