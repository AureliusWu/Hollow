extends RefCounted
## One tiny, isolated first-frame render while the title card is displayed.
## This seeds GL shader variants and type caches without moving player/camera,
## running an investigation, touching saves or retaining a second street.
const W=preload("res://scripts/world.gd")
const Atmosphere=preload("res://scripts/sets/atmosphere.gd")
static var done:=false

static func prepare(host: Node, quality: int) -> void:
    if done or DisplayServer.get_name()=="headless" or not RenderingServer.is_render_loop_enabled(): return
    if RenderingServer.get_current_rendering_method()!="gl_compatibility": return
    done=true
    var start:=Time.get_ticks_usec()
    var preview:=SubViewport.new()
    preview.size=Vector2i(224,126)
    preview.own_world_3d=true
    preview.gui_disable_input=true
    preview.render_target_update_mode=SubViewport.UPDATE_ONCE
    preview.positional_shadow_atlas_size=256
    host.add_child(preview)
    var stage:=Node3D.new()
    preview.add_child(stage)
    var room:=W.new()
    room.reduced=true
    room.quality=quality
    stage.add_child(room)
    var lights:=Atmosphere.new()
    lights.setup(stage)
    lights.adjust("shop",false,"",quality,true)
    var cam:=Camera3D.new()
    cam.position=Vector3(0,1.52,3.1)
    cam.rotation.y=.264
    cam.fov=80.
    stage.add_child(cam)
    cam.current=true
    # Only draw the witness and representative shadowed surfaces. Avoid
    # allocating a full duplicate of the shop, its labels and its colliders.
    var props:=preload("res://scripts/sets/prop.gd")
    preload("res://scripts/characters.gd").build(room,"npc_shop",Vector3(-1.4,0.,.2))
    props.light(room,Vector3(-1.2,2.6,1.),Color("ffd391"),1.64,5.5,true)
    props.light(room,Vector3(.9,2.,1.),Color("eeddb3"),1.2,6.3)
    props.box(room,Vector3(-.3,.7,.35),Vector3(1.2,1.,.4),Color("6a5340"),"wood")
    props.box(room,Vector3(-.3,1.24,.35),Vector3(.92,.09,.41),Color("b7bdaa"),"paper")
    # The storefront glass, instanced sweets and printed labels introduce
    # translucent, vertex-colour and atlas passes absent from the street.
    var samples:=props.group(room,"GlassSamples",Vector3(3.14,0.,1.54))
    preload("res://scripts/sets/grocer.gd").jars(samples)
    await RenderingServer.frame_post_draw
    if room.profiling: print("SHOP_PREVIEW_MS ",(Time.get_ticks_usec()-start)/1000.)
    preview.queue_free()
