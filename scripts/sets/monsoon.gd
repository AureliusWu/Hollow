extends RefCounted
## Landmark silhouette, weather and the small raincoat shared with the darkroom prints.
const Landmarks = preload("res://scripts/landmarks.gd")
const P = preload("res://scripts/sets/prop.gd")
const Tailor = preload("res://scripts/sets/loft.gd")
const Streets = preload("res://scripts/sets/old_street.gd")
const Flora = preload("res://scripts/sets/greenery.gd")
const SHELL := Color("b6261b")
const HEM := Color("721e14")
const RUST := Color("7b4028")
const SLATE := Color("38484b")

static func dress(root: Node3D, night: bool, settled: bool, still: bool, returned: bool) -> void:
    _coat(root,returned)
    _speakers(root)
    _canopies(root)
    _roofs(root)
    for pos in [Vector3(-3.92,3.37,8.66),Vector3(4.27,3.35,9.7),Vector3(4.36,3.02,-13.21)]:
        var hook := P.group(root,"",pos)
        hook.scale = Vector3.ONE*0.8
        P.line(hook,Vector3(0,1.34,0),Vector3(signf(pos.x)*1.7,1.34,0),0.043,P.WOOD)
        Streets.lantern(hook,Vector3.ZERO,night)
    for spec in [[-4.93,10.71,0.87],[-4.34,10.58,0.55],[4.4,8.34,0.58],[4.08,-1.53,0.6],[-4.78,-12.0,1.02]]:
        Flora.planter(root,Vector3(spec[0],0.226,spec[1]),spec[2],int(420*spec[1]))
    if not still and not settled:
        _drizzle(root,night)

static func _speakers(root: Node3D) -> void:
    var base := P.group(root,"Relay",Landmarks.RELAY_POLE)
    P.line(base,Vector3(0,5.31,0),Vector3(-1.0,5.92,0),0.047,P.STEEL)
    P.line(base,Vector3(0,5.9,0),Vector3(-1.73,5.9,0),0.068,P.WOOD,"wood")
    P.line(base,Vector3(-1.42,5.63,0),Vector3(-1.42,6.56,0),0.079,P.WOOD,"wood")
    for s in [-1,1]:
        var horn := P.group(base,"",Landmarks.RELAY_HORN,s*1.2)
        horn.rotation.x = 0.22
        var metal := Color("887c5b")
        P.line(horn,Vector3(0,0,0.03),Vector3(0,0,0.41),0.125,SLATE,"steel",0.14,24)
        P.line(horn,Vector3(0,0,0.38),Vector3(0,0,0.8),0.135,metal,"steel",0.38,32)
        P.line(horn,Vector3(0,0,0.798),Vector3(0,0,0.809),0.355,Color("342c21"),"steel", -1,32)
        P.ring(horn,Vector3(0,0,0.812),0.374,0.023,RUST,"steel").rotation.x = PI/2
        P.line(horn,Vector3(0,0,0.812),Vector3(0,0,0.925),0.105,SLATE,"steel",0.047,24)
        P.ring(horn,Vector3(0,0,0.42),0.163,0.021,RUST).rotation.x = PI/2
    var pin := Vector3(-9.44,6.4,-5.)
    P.line(base,pin+Vector3.UP*.28,pin-Vector3.UP*3.7,.081,P.WOOD,"wood")
    P.line(base,pin-Vector3.UP*2.67,pin+Vector3(-1.49,-2.67,0),.053,P.STEEL)
    for k in 2:
        for i in 12:
            var a := float(i)/12
            var b := float(i+1)/12
            var p := Vector3(-1.44-8*a,6.4 - sin(PI*a)*1.18 - k*0.13, -a*5)
            var q := Vector3(-1.44-8*b,6.4 - sin(PI*b)*1.18 - k*0.13, -b*5)
            P.line(base,p,q,0.016,P.BLACK,"steel", -1,6)

static func _coat(root: Node3D, returned: bool) -> void:
    var shutter := P.group(root,"Shutter",Vector3(-5.182,1.70,8.0),PI/2)
    P.box(shutter, Vector3.ZERO,Vector3(1.57,2.10,0.078),Color("354f49"),"steel")
    for i in 17:
        P.box(shutter,Vector3(0,-0.97+i*0.118,0.052),Vector3(1.58,0.021,0.048),Color("425b58"),"steel")
    for edge in [-1,1]:
        P.box(shutter,Vector3(edge*0.79,0,0.035),Vector3(0.061,2.14,0.193),P.WOOD)
    var coat := P.group(root,"Raincoat", Vector3(-4.96,1.78,8.0), PI/2+0.085)
    P.box(coat,Vector3(0,0.37,-0.22),Vector3(0.82,0.11,0.24),P.WOOD)
    P.line(coat,Vector3(0,0.37,-0.21),Vector3(0,0.375,0.045),0.014,P.STEEL)
    P.ring(coat,Vector3(0,0.325,0),0.053,0.009,HEM,"fabric").rotation.x=PI/2
    Tailor.loft(coat,Vector3.ZERO,[[-0.59,0.274,0.078,0.0],[-0.57,0.274,0.079,0.0],[-0.41,0.252,0.073,0.0],
        [-0.24,0.231,0.085,0],[-0.07,0.193,0.092,0.003],[0.018,0.222,0.078,0],
        [0.088,0.144,0.06,0],[0.104,0.079,0.035,0]],SHELL,36,0.118)
    Tailor.loft(coat,Vector3.ZERO,[[0.032,0.172,0.089,0],[0.142,0.188,0.104,0.046],
        [0.194,0.151,0.094,0.038],[0.262,0.074,0.07,0.009],[0.319,0.013,0.033,0.006]],SHELL,32,0.042)
    Tailor.loft(coat,Vector3.ZERO,[[0.028,0.041,0.031,0.088],[0.066,0.083,0.042,0.097],
        [0.126,0.134,0.021,0.131],[0.183,0.095,0.027,0.119],[0.214,0.042,0.018,0.12]],
        Color("1a0e0b"),24,0.021)
    for side in [-1,1]:
        var seam := Vector3(side*0.061,0.047,0.116)
        P.line(coat,seam,Vector3(side*0.034,-0.082,0.110),0.005,HEM,"fabric")
        P.line(coat,seam,Vector3(side*0.128,0.112,0.149),0.012,HEM,"fabric")
    for side in [-1,1]:
        var arm := P.group(coat,"",Vector3(side*0.188,-0.026,0))
        arm.rotation.z = 0.37*side
        Tailor.loft(arm,Vector3.ZERO,[[-0.432,0.079,0.048,0],[-0.41,0.082,0.052,0],[-0.32,0.073,0.052,0],
            [-0.209,0.071,0.056,0.018],[-0.131,0.089,0.063,0.006],[0.011,0.07,0.057,0],
            [0.092,0.009,0.02,0]],SHELL,22,0.125)
        P.box(arm,Vector3(0,-0.398,0.048),Vector3(0.118,0.012,0.008),HEM,"fabric")
        var tab := P.box(coat,Vector3(side*0.145,-0.338,0.083),Vector3(0.145,0.045,0.021),SHELL.lightened(0.085),"fabric")
        tab.rotation.z = side*0.15
        P.globe(coat,Vector3(side*0.145,-0.34,0.095),Vector3.ONE*0.017,P.BRASS,"brass")
    P.line(coat,Vector3(0,0.027,0.084),Vector3(0,-0.582,0.092),0.012,HEM,"fabric")
    for i in 5:
        P.globe(coat,Vector3(0,0.0-i*0.135,0.106),Vector3.ONE*0.033,P.BRASS,"brass")
    var star := Vector3(0.119,-0.105,0.102)
    var needle := SurfaceTool.new()
    needle.begin(Mesh.PRIMITIVE_TRIANGLES)
    for i in 10:
        needle.add_vertex(star)
        for j in [i,i+1]:
            var angle: float = j*PI/5.0+0.135
            var r := (0.071 if j%2==0 else 0.033)
            needle.add_vertex(star+Vector3(r*sin(angle),r*cos(angle),0))
    needle.generate_normals()
    var patch := P.obj(coat,Vector3.ZERO,needle.commit(),Color.WHITE,"")
    P.luminous(patch,Color("ffdba3"),0.81)
    if returned:
        P.box(coat,Vector3(0,-0.24,0.109),Vector3(0.29,0.092,0.012),P.IVORY,"paper")
        P.text(coat,Vector3(0,-0.24,0.118),"借衣处",0.058,HEM)
    P.light(coat,Vector3(-0.34,0.42,0.82),Color("ffad63"),0.44,2.1)

static func _canopies(root: Node3D) -> void:
    for at in [Vector3(-4.64,3.12,7.78),Vector3(4.64,3.14,-10.94)]:
        var hood := P.group(root,"StripedAwning",at,-signf(at.x)*PI/2)
        for j in 14:
            var shade := Color("a23a26") if j%2 == 0 else Color("d5b580")
            var x := (j-6.5)*0.279
            P.box(hood,Vector3(x,0,0),Vector3(0.281,0.044,1.74),shade,"fabric").rotation.x = 0.26
            P.box(hood,Vector3(x,-0.334,0.856),Vector3(0.281,0.235,0.032),shade,"fabric")
            P.globe(hood,Vector3(x,-0.446,0.857),Vector3(0.28,0.126,0.032),shade,"fabric",10)
        P.line(hood,Vector3(-1.96,-0.235,0.835),Vector3(1.96,-0.235,0.835),0.028,P.STEEL)
        for s in [-1,1]:
            P.line(hood,Vector3(s*1.74,-0.24,0.835),Vector3(s*1.74,0.84,-0.64),0.027,P.STEEL)

static func _roofs(parent: Node3D) -> void:
    # Reuse one low-poly ceramic cap for each tile. Keep the street to one
    # instanced draw for this detail, including the mirrored view.
    var batch := MultiMesh.new()
    batch.transform_format = MultiMesh.TRANSFORM_3D
    batch.use_colors = true
    var cap := CylinderMesh.new()
    cap.top_radius = 0.127
    cap.bottom_radius = 0.14
    cap.radial_segments = 9
    cap.rings = 1
    cap.height = 1.23
    batch.mesh = cap
    var tiles: Array[Transform3D] = []
    for spec in [[-1,4.0,12.0,6.2],[1,15.4,9.6,6.6],[1,-8.4,12.7,7.2],[-1,-15.8,11.4,5.4],[1,-24.7,13.7,5.9],[-1,20.8,9.1,5.0]]:
        var side := float(spec[0])
        var length := float(spec[2])
        var count := ceili(length/0.245)+2
        for i in count:
            var z := float(spec[1]) - length*0.5 + i*0.245 - 0.20
            var point := Vector3(5.10*side, float(spec[3])+0.244,z)
            tiles.append(Transform3D(Basis(Vector3.BACK,-1.25*side),point))
    batch.instance_count = tiles.size()
    for i in tiles.size():
        batch.set_instance_transform(i,tiles[i])
        batch.set_instance_color(i,SLATE.lightened(0.059*(i%4)))
    var mesh := MultiMeshInstance3D.new()
    mesh.multimesh = batch
    var material := StandardMaterial3D.new()
    material.vertex_color_use_as_albedo = true
    material.vertex_color_is_srgb = true
    material.roughness = 0.48
    mesh.material_override = material
    parent.add_child(mesh)

static func _drizzle(root: Node3D, night: bool) -> void:
    var rain := CPUParticles3D.new()
    rain.name = "Drizzle"
    rain.amount = 1650 if night else 1130
    rain.lifetime = 1.0
    rain.preprocess = 1.0
    rain.direction = Vector3(-0.053,-1,0.018)
    rain.spread = 2.0
    rain.gravity = Vector3(-0.1,-1.6,0)
    rain.initial_velocity_min = 6.35
    rain.initial_velocity_max = 8.0
    rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
    rain.emission_box_extents = Vector3(3.69,0.18,28)
    rain.position = Vector3(0,6.5,-3)
    var streak := QuadMesh.new()
    streak.size = Vector2(0.008,0.092)
    var material := StandardMaterial3D.new()
    material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    material.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
    material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    material.albedo_color = Color(0.68,0.81,0.95,0.17 if night else 0.116)
    streak.material = material
    rain.mesh = streak
    rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    root.add_child(rain)
