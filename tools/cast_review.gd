extends SceneTree
## Independent photos of real meshes. No saved game or player preferences.
const Cast = preload("res://scripts/people/palette.gd")
var studio: Node3D
var camera: Camera3D

func _initialize() -> void:
    build.call_deferred()

func light(at: Vector3,col: Color,amount: float) -> void:
    var key := DirectionalLight3D.new()
    studio.add_child(key)
    key.position = at
    key.look_at(Vector3.ZERO)
    key.light_color = col
    key.light_energy = amount

func pause(n := 3) -> void:
    for i in n:
        await process_frame
    await RenderingServer.frame_post_draw

func shot(label: String,at: Vector3,focus: Vector3,f: float) -> void:
    camera.fov=f
    camera.position=at
    camera.look_at(focus)
    await pause()
    var src := root.get_texture().get_image()
    if src == null or src.save_png("res://build/cast/"+label+".png") != OK:
        push_error("CAST_PHOTO_FAILED "+label)
        quit(1)
    print("Captured ",label)

func turntable(actor:Node3D,key:String,wu:bool) -> void:
    var output:=ProjectSettings.globalize_path("res://build/turntable")
    DirAccess.make_dir_recursive_absolute(output)
    var start:=actor.basis
    for near_shot in [false,true]:
        var label:=key+("-portrait" if near_shot else "-body")
        var at:=Vector3(0,1.32 if wu else 1.424,0) if near_shot else Vector3(0,.813 if wu else .87,0)
        camera.fov=33.5 if near_shot else 41.
        camera.position=at+Vector3(0,.074 if near_shot else .182,1.604 if near_shot else 2.644)
        camera.look_at(at)
        for n in 36:
            actor.basis=Basis(Vector3.UP,TAU*n/36.)*start
            await pause(2)
            var frame:=root.get_texture().get_image()
            if frame==null or frame.save_webp(output.path_join("%s-%02d.webp"%[label,n]),true,.935)!=OK:
                push_error("CAST_SPIN_FAILED "+label)
                quit(1)
                return
        print("Captured rotation ",label)
    actor.basis=start

func build() -> void:
    var spin:=OS.get_cmdline_user_args().has("--turntable")
    if spin:
        root.content_scale_size=Vector2i.ZERO
        root.size=Vector2i(960,960)
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/cast"))
    studio=Node3D.new()
    root.add_child(studio)
    root.msaa_3d=Viewport.MSAA_4X if spin else Viewport.MSAA_2X
    var env := Environment.new()
    env.background_mode=Environment.BG_COLOR
    env.background_color=Color("233435")
    env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color=Color("d0d9ed")
    env.ambient_light_energy=0.33
    env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
    var setup := WorldEnvironment.new()
    setup.environment=env
    studio.add_child(setup)
    light(Vector3(-2,2,3),Color("ffe0ba"),1.05)
    light(Vector3(1,0.5,-1),Color("87b9db"),1.8)
    camera=Camera3D.new()
    studio.add_child(camera)
    await pause(10)
    for wu in [false,true]:
        var actor := Cast.create(wu)
        studio.add_child(actor)
        await pause(10)
        var key := "wu" if wu else "chen"
        if spin:
            await turntable(actor,key,wu)
            actor.queue_free()
            await pause(2)
            continue
        var face: MeshInstance3D=actor.find_child("Visage",true,false)
        print(actor.name," ",face.mesh.surface_get_material(0).resource_name," shape keys ",face.get_blend_shape_count())
        var focus := Vector3(0,1.486,0.093) if wu else Vector3(0,1.594,0.059)
        await shot(key+"-front",focus+Vector3(0,.00,.69),focus,27.5)
        await shot(key+"-side",focus+Vector3(-.50,.041,.46),focus,27.5)
        await shot(key+"-profile",focus+Vector3(.68,.03,-.04),focus,29.5)
        face.set_blend_shape_value(face.find_blend_shape_by_name("Blink"),1)
        face.set_blend_shape_value(face.find_blend_shape_by_name("Speak"),1)
        await shot(key+"-blink",focus+Vector3(0,.01,.65),focus,27.5)
        face.set_blend_shape_value(face.find_blend_shape_by_name("Blink"),0)
        face.set_blend_shape_value(face.find_blend_shape_by_name("Speak"),0)
        if actor.find_child("Tunic",true,false)!=null:
            var mid := Vector3(0,.87,.02)
            await shot(key+"-all",mid+Vector3(.44,.29,2.1),mid,47)
            await shot(key+"-rear",mid+Vector3(.78,.19,-2.22),mid,44)
            var close := Vector3(0,focus.y-.20,.045)
            await shot(key+"-bust",close+Vector3(-.31,.10,.92),close,44)
            var arms: MeshInstance3D=actor.find_child("Arms",true,false)
            arms.set_blend_shape_value(arms.find_blend_shape_by_name("Hold"),1.)
            arms.set_blend_shape_value(arms.find_blend_shape_by_name("Offer"),1.)
            Cast.grip(actor.find_child("Binding",true,false),1.)
            var still := Vector3(0,focus.y-.38,.134)
            await shot(key+"-gesture",still+Vector3(.41,.0,1.20),still,45)
            await shot(key+"-book",still+Vector3(-.14,.095,.614)-Vector3.UP*.134,still-Vector3.UP*.134,31)
            actor.find_child("Head",true,false).rotation.y=.51
            await shot(key+"-turn",close+Vector3(.51,.52,.72),close,45)
        actor.queue_free()
        await pause(2)
    studio.queue_free()
    await pause(5)
    print("CAST_VIEW_OK: actual meshes")
    quit(0)
