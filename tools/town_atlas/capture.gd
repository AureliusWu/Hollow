extends SceneTree
## Standalone survey camera for the actual game zone builder and lighting.
## No prefabs duplicated or repositioned. Never touches game saves or exports.
const World = preload("res://scripts/world.gd")
const Atmosphere = preload("res://scripts/sets/atmosphere.gd")
const OUT = "res://build/town-atlas"
const SIZE := Vector2i(1920,1200)
const INTERIORS := ["shop","school","post","studio","ferry","radio","shrine"]
var viewport: SubViewport
var camera: Camera3D
var world
var lighting
var records: Array = []

func _initialize() -> void:
    capture.call_deferred()

func capture() -> void:
    if DisplayServer.get_name() == "headless":
        push_error("A real graphics device is required; no headless placeholders.")
        quit(2)
        return
    if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT)) != OK:
        quit(3)
        return
    viewport = SubViewport.new()
    viewport.size = SIZE
    viewport.world_3d = World3D.new()
    viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    viewport.msaa_3d = Viewport.MSAA_2X
    root.add_child(viewport)
    var stage := Node3D.new()
    viewport.add_child(stage)
    lighting = Atmosphere.new()
    lighting.setup(stage)
    world = World.new()
    stage.add_child(world)
    world.quality = 1
    world.haunted = false
    world.reduced = false
    camera = Camera3D.new()
    stage.add_child(camera)
    camera.current = true
    camera.near = .05
    camera.far = 350
    camera.keep_aspect = Camera3D.KEEP_HEIGHT
    world.build_zone("street")
    lighting.adjust("street",false,"",1,false)
    var aim := Vector3(0,1.8,-10)
    var west := aim + Vector3(-49,68,30)
    var east := aim + Vector3(52,73,-25)
    camera.projection = Camera3D.PROJECTION_ORTHOGONAL
    camera.size = 86
    position_camera(west,aim)
    if not await shoot("old-street-west-play-light","street",aim): return
    # Survey variant: only disable atmospheric fog so distant buildings read clearly.
    # Gameplay version of the *same shot* above remains available for comparison.
    lighting.env.fog_enabled = false
    if not await shoot("old-street-west","street",aim): return
    position_camera(east,aim)
    if not await shoot("old-street-east","street",aim): return
    # Neutral daylight and solid background are developer survey settings only.
    # Retain all scene nodes, geometry, lights, and the original lighting capture.
    lighting.env.background_mode = Environment.BG_COLOR
    lighting.env.background_color = Color("c1c8b5")
    lighting.env.ambient_light_color = Color("e3e8dc")
    lighting.env.ambient_light_energy = 1.45
    lighting.sun.rotation_degrees = Vector3(-52,-48,0)
    lighting.sun.light_color = Color("fff1d7")
    lighting.sun.light_energy = 1.65
    lighting.sun.directional_shadow_max_distance = 145
    camera.size = 92
    position_camera(west,aim)
    if not await shoot("survey-west","street",aim): return
    position_camera(east,aim)
    if not await shoot("survey-east","street",aim): return
    lighting.sun.directional_shadow_max_distance = 62
    camera.projection = Camera3D.PROJECTION_PERSPECTIVE
    camera.fov = 72
    for z: String in INTERIORS:
        world.build_zone(z)
        lighting.adjust(z,false,"",1,false)
        lighting.env.fog_enabled = true
        var eye := Vector3(0.0,1.75,4.00)
        var target := Vector3(0.0,1.50,-2.0)
        if z == "shop":
            eye = Vector3(.90,1.73,4.2)
            target = Vector3(-1.10,1.40,-1.30)
        if z == "shrine":
            target.y = 1.83
        position_camera(eye,target)
        if not await shoot("interior-"+z,z,target): return
    var f := FileAccess.open(OUT+"/camera.json",FileAccess.WRITE)
    if f == null: quit(4); return
    f.store_string(JSON.stringify({"generator":"Godot actual world.build_zone + Atmosphere.setup/adjust; no offline concept or added geometry","engine":Engine.get_version_info()["string"],"renderer":RenderingServer.get_current_rendering_method(),"adapter":RenderingServer.get_video_adapter_name(),"size":str(SIZE),"quality":1,"pictures":records},"  "))
    f.close()
    print("TOWN_ATLAS_OK ",records.size())
    quit(0)

func position_camera(at:Vector3, aim:Vector3) -> void:
    camera.position = at
    camera.look_at(aim,Vector3.UP)

func shoot(label:String, zone:String, aim:Vector3) -> bool:
    for _i in 5:
        await process_frame
    await RenderingServer.frame_post_draw
    var frame := viewport.get_texture().get_image()
    if frame == null or frame.is_empty() or frame.get_size() != SIZE or frame.save_png(OUT+"/"+label+".png") != OK:
        push_error("TOWN_CAPTURE_FAILED "+label)
        quit(5)
        return false
    var record := {"file":label+".png","zone":zone,"pose":str(camera.global_position),"target":str(aim),"projection":"orthographic" if camera.projection == Camera3D.PROJECTION_ORTHOGONAL else "perspective","size_m":camera.size if camera.projection == Camera3D.PROJECTION_ORTHOGONAL else null,"fov_degrees":camera.fov if camera.projection == Camera3D.PROJECTION_PERSPECTIVE else null,"atmospheric_fog_enabled":lighting.env.fog_enabled}
    if zone == "street":
        var doors := {}
        for spot:Dictionary in world.hotspots:
            if str(spot.id).begins_with("enter_"):
                var xy := camera.unproject_position(spot.position)
                doors[spot.id] = [snappedf(xy.x,.1),snappedf(xy.y,.1)]
        record["door_pixels"] = doors
        var border := []
        for wp:Vector3 in [Vector3(-14,0,-40),Vector3(14,0,-40),Vector3(14,0,27),Vector3(-14,0,27)]:
            var xy := camera.unproject_position(wp)
            border.append([snappedf(xy.x,.1),snappedf(xy.y,.1)])
        record["street_bound_pixels"] = border
        record["neutral_survey_light"] = label.begins_with("survey-")
    var present: Array = []
    for prop: String in ["StreetAddressPlates","PatchedMailPannier","NightShiftEnamelCup","SparePatchCable"]:
        if world.find_child(prop,true,false) != null:
            present.append(prop)
    record["integration_nodes_observed"] = present
    records.append(record)
    print("TOWN_CAPTURE ",label," ",frame.get_size())
    return true