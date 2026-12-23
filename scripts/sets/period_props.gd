extends RefCounted
## Decorative, non-evidence objects for the 2003 material culture of chapter 1.
## Existing furniture owns all collision. No visibility/hint/save state changes.
const P = preload("res://scripts/sets/prop.gd")
const CLOTH: Texture2D = preload("res://assets/surfaces/hs_handmended_canvas_albedo.webp")
const WEBBING := Color("776043")
const METAL := Color("625646")
const GREEN := Color("65715c")
static var fabrics: Dictionary = {}

static func textile(tint: Color) -> StandardMaterial3D:
    var key := tint.to_html()
    if not fabrics.has(key):
        var m := StandardMaterial3D.new()
        m.albedo_texture = CLOTH
        m.albedo_color = tint
        m.roughness = .94
        m.metallic_specular = .18
        m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
        fabrics[key] = m
    return fabrics[key]

static func cloth_plane(group: Node3D, id: String, at: Vector3, dim: Vector2, tint: Color) -> MeshInstance3D:
    var mesh := PlaneMesh.new()
    mesh.size = dim
    var cover := P.obj(group, at, mesh, Color.WHITE, "")
    cover.material_override = textile(tint)
    cover.name = id
    return cover

static func build(scene: Node3D, zone: String) -> void:
    match zone:
        "street":
            var bike := scene.get_node_or_null("TownSet/Roadster") as Node3D
            if bike: _pannier(bike)
        "radio":
            var radio := scene.get_node_or_null("RadioSet") as Node3D
            if radio:
                # The radio chair is at (2.60,.49,-4.02); cloth only, within its original footprint.
                cloth_plane(radio,"OperatorSeatCanvas",Vector3(2.60,.557,-4.02),Vector2(.64,.65),Color("dbd3b9"))
                _mug(radio)
                _cable(radio)
        "studio":
            var studio := scene.get_node_or_null("PhotoStudio") as Node3D
            if studio:
                # Original bench at x=4.03, top y=.703, two discrete upholstery panels.
                for j in 2:
                    var cover := cloth_plane(studio,"WaitingSeatCanvas%d"%j,Vector3(4.03,.705,.94+j*1.57),Vector2(.87,1.40),Color("b9a893") if j == 0 else Color("c6b5a0"))
                    cover.rotation.y = PI if j == 1 else 0.

static func _pannier(bike: Node3D) -> void:
    # Rack ties actually meet the pre-existing rear carrier; bag is on the street-facing side.
    var g := P.group(bike,"PatchedMailPannier",Vector3(-.613,.815,.088))
    var shaped := P.box(g,Vector3(0,-.166,.083),Vector3(.400,.310,.137),GREEN,"")
    shaped.material_override = textile(Color("b2ab89"))
    var flap := cloth_plane(g,"MendedCanvasFlap",Vector3(0,-.114,.157),Vector2(.391,.194),Color("f3edce"))
    flap.rotation.x = PI*.5
    P.box(g,Vector3(.00,-.009,.071),Vector3(.400,.035,.172),WEBBING,"fabric")
    for x in [-.151,.151]:
        P.line(g,Vector3(x,-.107,.164),Vector3(x,-.243,.164),.013,WEBBING,"fabric",.012,7)
        var ring := P.ring(g,Vector3(x,-.212,.166),.022,.004,METAL,"brass")
        ring.rotation.x = PI/2.
        P.line(g,Vector3(x,.014,-.014),Vector3(x,-.035,.105),.009,WEBBING,"fabric",-1.,7)

static func _mug(radio: Node3D) -> void:
    # Cabinet extents (-4.48,.92,-3.16), 1.45 x 1.84 x .90. Rim and lid avoid a false hollow black disk.
    var g := P.group(radio,"NightShiftEnamelCup",Vector3(-4.10,1.841,-2.96),-.31)
    P.cylinder(g,Vector3(0,.075,0),.086,.147,Color("b9c4a5"),"sign_enamel",.100,24)
    P.ring(g,Vector3(0,.146,0),.099,.009,Color("395957"),"sign_enamel")
    P.cylinder(g,Vector3(0,.154,0),.096,.012,Color("c8cdb3"),"sign_enamel",.079,24)
    P.globe(g,Vector3(0,.169,0),Vector3(.050,.028,.050),Color("5c6255"),"bakelite",12)
    var handle := P.ring(g,Vector3(.106,.083,0),.042,.010,Color("b5bda5"),"sign_enamel")
    handle.rotation.x = PI/2.
    handle.scale.x = .76

static func _cable(radio: Node3D) -> void:
    # A repair lead hangs by its strap on the RIGHT wall, separate from the clue-bearing recorder.
    var g := P.group(radio,"SparePatchCable",Vector3(5.839,1.53,3.76),-PI/2)
    P.box(g,Vector3(0,.19,.033),Vector3(.15,.13,.07),Color("685945"),"wood")
    P.line(g,Vector3(0,.19,.036),Vector3(0,.20,.14),.010,METAL)
    for i in 3:
        var loop := P.ring(g,Vector3(0,-.053,.09+i*.015),.169,.011,Color("373c36"),"bakelite")
        loop.rotation.x = PI/2.
        loop.scale.z = 1.26
    P.line(g,Vector3(-.095,-.223,.118),Vector3(-.126,-.43,.13),.009,Color("373c36"),"bakelite")
    P.line(g,Vector3(-.126,-.43,.13),Vector3(-.136,-.49,.13),.014,Color("504337"),"bakelite")
    P.line(g,Vector3(-.136,-.49,.13),Vector3(-.14,-.52,.13),.006,METAL,"brass")
