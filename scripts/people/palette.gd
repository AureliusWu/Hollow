extends RefCounted
## One material set per witness. Packed geometry has no embedded duplicate images.
const CHEN = preload("res://assets/atelier/chen.png")
const WU = preload("res://assets/atelier/wu.png")
const CHEN_SIDE = preload("res://assets/atelier/chen_profile.png")
const WU_SIDE = preload("res://assets/atelier/wu_profile.png")
const FABRIC = preload("res://assets/atelier/textiles.png")
const WEAVE = preload("res://assets/shaders/weave.gdshader")
const EYES = preload("res://assets/shaders/eyes.gdshader")
const LOCKS = preload("res://assets/shaders/locks.gdshader")
const HANDS = preload("res://assets/shaders/hands.gdshader")
const SKIN = preload("res://assets/shaders/skin.gdshader")
const MODELS = [preload("res://assets/actors/chen.glb"),preload("res://assets/actors/wu.glb")]
static var cache := {}

static func create(keeper: bool) -> Node3D:
    var actor: Node3D = MODELS[int(keeper)].instantiate()
    for mesh: MeshInstance3D in actor.find_children("*","MeshInstance3D",true,false):
        if mesh.mesh == null:
            continue
        for i in mesh.mesh.get_surface_count():
            var material: Material = mesh.mesh.surface_get_material(i)
            if material == null:
                continue
            var id := material.resource_name
            var key := ("wu/" if keeper else "chen/")+id
            if not cache.has(key):
                cache[key] = _finish(material,id,keeper)
            mesh.set_surface_override_material(i,cache[key])
    var binding: Node3D=actor.find_child("Binding",true,false)
    var caption := Label3D.new()
    caption.name="Foil"
    caption.font=preload("res://assets/fonts/HuaishengSerif.ttf")
    caption.font_size=88
    caption.pixel_size=.000297
    # The investigation records stay open on the counter and the desk.
    # Give the handheld books a separate purpose to avoid duplicate evidence.
    caption.text="进货簿" if keeper else "设备检修"
    caption.outline_size=0
    caption.double_sided=false
    caption.modulate=Color("f7cc77")
    caption.rotation=Vector3(-.191,0,-.105)
    var elbow := Vector3(-.226,.979,.065) if keeper else Vector3(-.24,1.076,.018)
    var center := Vector3(-.038,.922,.245) if keeper else Vector3(-.038,1.086,.198)
    caption.position=center-elbow+Vector3(.0059,.053,.0089)
    binding.add_child(caption)
    return actor

static func grip(binding: Node3D, amount: float) -> void:
    # Same forearm pivot and angles as wardrobe.articulation. The spine and
    # stamped name keep their depth and legibility as the hand comes up.
    binding.rotation=Vector3(-.177*amount,.041*amount,0.)

static func _finish(material: Material,id: String,keeper: bool) -> Material:
    if id in ["CottonGreen","TwillBlue","TrouserWeave","Canvas","Linen","Knit"]:
        var cloth := ShaderMaterial.new()
        cloth.shader = WEAVE
        cloth.set_shader_parameter("atlas",FABRIC)
        var uv := Vector2.ZERO
        var dye := Vector3(1.8,2.2,2.2)
        match id:
            "Knit":
                uv = Vector2.DOWN
                dye = Vector3(.156,.292,.386)
            "CottonGreen":
                uv = Vector2.RIGHT
                dye = Vector3(.91,1.17,1.415)
            "TrouserWeave":
                uv = Vector2.ONE
                dye = Vector3(0.8,0.94,1.01)
            "Canvas","Linen":
                uv = Vector2.DOWN
                dye = Vector3(1.0,1.09,1.14) if id == "Canvas" else Vector3(1.3,1.45,1.59)
        cloth.set_shader_parameter("knit",id=="Knit")
        cloth.set_shader_parameter("swatch",uv)
        cloth.set_shader_parameter("gain",dye)
        return cloth
    if id == "Cover":
        var leather := StandardMaterial3D.new()
        leather.albedo_texture = preload("res://assets/surfaces/camphor.png")
        leather.albedo_color = Color("b75541") if keeper else Color("845239")
        leather.roughness = .83
        leather.metallic_specular=.17
        leather.cull_mode = BaseMaterial3D.CULL_DISABLED
        return leather
    if id in ["Fingers","Keratin"]:
        var skin := ShaderMaterial.new()
        skin.shader=HANDS
        skin.set_shader_parameter("face",WU if keeper else CHEN)
        skin.set_shader_parameter("flecks",preload("res://assets/surfaces/lime.png"))
        skin.set_shader_parameter("keeper",keeper)
        return skin
    if id == "Sclera":
        var orb := ShaderMaterial.new()
        orb.shader = EYES
        return orb
    if id.begins_with("Hair"):
        var lock := ShaderMaterial.new()
        lock.shader = LOCKS
        lock.set_shader_parameter("keeper",keeper)
        lock.set_shader_parameter("tint",(material as StandardMaterial3D).albedo_color)
        lock.set_shader_parameter("pigment_map",WU_SIDE if keeper else CHEN_SIDE)
        return lock
    if id == "PaintedSkin":
        var skin := ShaderMaterial.new()
        skin.shader = SKIN
        skin.set_shader_parameter("portrait",WU if keeper else CHEN)
        skin.set_shader_parameter("profile_view",WU_SIDE if keeper else CHEN_SIDE)
        skin.set_shader_parameter("keeper",keeper)
        return skin
    if id == "Lens":
        var lens := StandardMaterial3D.new()
        lens.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        lens.albedo_color = Color("89a5ae08")
        lens.metallic = 0.035
        lens.metallic_specular = .065
        lens.roughness = 0.27
        lens.cull_mode = BaseMaterial3D.CULL_DISABLED
        return lens
    return material
