extends RefCounted
## Props belong to individual sets, so paths, hotspots and saves stay stable.
const P = preload("res://scripts/sets/prop.gd")
const Print = preload("res://scripts/sets/print.gd")
const Flora = preload("res://scripts/sets/greenery.gd")
const PLATES = preload("res://assets/surfaces/hs_wallprints.webp")
const SUN = preload("res://assets/shaders/oblique.gdshader")
const LIME = preload("res://assets/surfaces/lime.png")
const OAK := Color("523222")

static func dress(root: Node3D, zone: String, night: bool, still: bool, quality: int) -> void:
    var life := P.group(root,"InteriorProps",Vector3.ZERO)
    match zone:
        "school":
            _poster(life,0,Vector3(-4.70,2.12,-5.80),1.53,0,"怀声小学    /    自然课")
            _poster(life,3,Vector3(3.5,2.36,5.79),1.65,PI,"我们的家乡")
            for z in [-3.0,0.0,3.0]:
                _window(life,Vector3(-5.38,0.008,z),5.32,2.93,night,still,quality)
            _boat(life,Vector3(2.33,0.838,-1.36),0.57,0.38)
            _boat(life,Vector3(-3.38,1.049,-4.18),-0.54,0.23)
            _work(life,Vector3(-2.67,0.836,-1.40),-0.08)
            _work(life,Vector3(2.94,0.836,2.91),-0.21)
            _work(life,Vector3(2.93,0.836,0.61),0.13)
            Flora.planter(life,Vector3(-5.54,1.40,-3.50),0.40,176)
            Flora.planter(life,Vector3(5.52,1.40,0.63),0.35,178)
            _bunting(life)
            preload("res://scripts/sets/town_details.gd").classroom(life)
        "shop":
            _poster(life,1,Vector3(5.77,2.17,-3.27),1.47,-PI/2,"奶油冰棍    /    两角")
            _poster(life,3,Vector3(5.77,2.14,3.50),1.41,-PI/2,"青山绿水")
            _window(life,Vector3(-5.45,0.031,0.38),6.72,4.84,night,still,quality)
            _packets(life)
            _candy(life)
            Flora.planter(life,Vector3(-5.43,1.308,1.41),0.46,472)
            Flora.planter(life,Vector3(-5.35,0.032,-5.24),0.90,601)
            Flora.planter(life,Vector3(4.66,1.683,1.53),0.42,550)
        "radio":
            _poster(life,2,Vector3(-5.77,2.27,-2.35),1.48,PI/2,"广播器材    /    收音机")
            _window(life,Vector3(-5.35,0.048,1.33),7.52,3.44,night,still,quality,true)
            _cables(life)
            _desk_lamp(life,Vector3(-1.22,1.01,-2.93))
            preload("res://scripts/sets/console.gd").finish(life,night,still,quality)
            _rugs(life)
            Flora.planter(life,Vector3(-5.11,0.03,-5.20),1.25,513)
        "ferry":
            _poster(life,3,Vector3(5.79,2.46,-3.12),1.79,-PI/2,"西埠    /    东岸")
            _poster(life,0,Vector3(-5.79,2.37,1.77),1.48,PI/2,"江上有飞鸟")
            _boat(life,Vector3(-0.55,0.017,-4.91),0.42,0.39)
            Flora.planter(life,Vector3(5.30,0.02,-4.83),1.08,883)

static func _poster(parent: Node3D, code: int, at: Vector3, width: float, angle: float, title: String) -> void:
    var panel := P.group(parent,"",at,angle)
    var region := Rect2(0.5*(code%2)+0.005,0.5*floori(code/2.0)+0.005,0.49,0.49)
    P.box(panel,Vector3.ZERO,Vector3(width+0.08,width+0.25,0.05),OAK)
    P.box(panel,Vector3(0,0,0.027),Vector3(width+0.028,width+0.20,0.009),P.IVORY,"paper")
    # Pigment sits on paper, not a backlit screen. Caption remains live type.
    Print.hang(panel,PLATES,Vector3(0,0.078,0.037),Vector2.ONE*width,0,0.0,region)
    P.text(panel,Vector3(0,-width/2-0.01,0.043),title,0.093,P.BLACK)

static func _window(parent: Node3D, edge: Vector3, reach: float, span: float, night: bool, still: bool, quality: int, blinds := false) -> void:
    var pane := QuadMesh.new()
    pane.size = Vector2(reach,span)
    var patch := P.obj(parent,edge+Vector3.RIGHT*reach*0.5,pane,Color.WHITE,"")
    patch.rotation.x = -PI/2
    patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    var pool := ShaderMaterial.new()
    pool.shader = SUN
    pool.set_shader_parameter("dust",LIME)
    pool.set_shader_parameter("sunlight",Color("669dca39") if night else (Color("8bdffe44") if blinds else Color("ffce8363")))
    pool.set_shader_parameter("skew",-0.30)
    pool.set_shader_parameter("blinds",blinds)
    patch.material_override = pool
    if quality == 0:
        return
    var shaft := SpotLight3D.new()
    shaft.position = edge+Vector3(0.04,2.74,0)
    shaft.light_color = Color("739fc3") if night or blinds else Color("ffcb75")
    shaft.light_energy = 1.05 if night else 2.0
    shaft.light_specular = 0.35
    shaft.spot_range = reach*1.15
    shaft.spot_angle = 34
    shaft.spot_attenuation = 0.87
    shaft.shadow_enabled = quality == 2
    parent.add_child(shaft)
    shaft.look_at(parent.to_global(edge+Vector3(4.5,0.60,-0.6)))
    if still or night:
        return
    var dust := CPUParticles3D.new()
    dust.name = "Motes"
    dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
    dust.emission_box_extents = Vector3(1.51,0.81,0.86)
    dust.position = edge+Vector3(1.77,2.02,0)
    dust.amount = 54 if quality==2 else 26
    dust.lifetime = 11.5
    dust.preprocess = 8
    dust.direction = Vector3(0.76,-0.33,-0.19)
    dust.spread = 66
    dust.gravity = Vector3(0.004,-0.004,-0.007)
    dust.initial_velocity_min = 0.026
    dust.initial_velocity_max = 0.119
    dust.scale_amount_min = 0.44
    dust.scale_amount_max = 1.22
    dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    var mat := StandardMaterial3D.new()
    mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
    mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    mat.albedo_color = Color("fde4a884")
    var speck := QuadMesh.new()
    speck.size = Vector2.ONE*0.010
    speck.material = mat
    dust.mesh = speck
    parent.add_child(dust)

static func _boat(parent: Node3D, at: Vector3, spin: float, width: float) -> void:
    # Creased hull and two central triangular folds share a keel.
    var surface := SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    for sign_z in [-1,1]:
        var a := Vector3(-0.5,0.31,0)
        var b := Vector3(0.5,0.31,0)
        var c := Vector3(-0.29,0,sign_z*0.082)
        var d := Vector3(0.28,0,sign_z*0.082)
        var e := Vector3(0,0.214,sign_z*0.227)
        var peak := Vector3(0.02,0.47,0)
        var seam := Vector3(0,0.034,sign_z*0.124)
        for fold in [[a,c,e],[d,b,e],[c,d,e],[a,seam,peak],[peak,seam,b]]:
            for point in fold:
                surface.add_vertex(point*width)
    surface.generate_normals()
    var boat := P.obj(parent,at,surface.commit(),Color.WHITE,"")
    boat.name = "PaperBoat"
    boat.rotation.y = spin
    var news := StandardMaterial3D.new()
    news.albedo_color = Color("f5e7cb")
    news.albedo_texture = preload("res://assets/surfaces/hs_paper_albedo.webp")
    news.uv1_triplanar = true
    news.uv1_scale = Vector3.ONE*2
    news.cull_mode = BaseMaterial3D.CULL_DISABLED
    news.roughness = 0.9
    boat.material_override = news

static func _work(parent: Node3D, at: Vector3, spin: float) -> void:
    var desk := P.group(parent,"",at,spin)
    P.box(desk,Vector3.ZERO, Vector3(0.36,0.011,0.262),P.IVORY,"paper")
    P.box(desk,Vector3(0,0.006,0),Vector3(0.004,0.002,0.262),OAK,"paper")
    for i in 6:
        P.box(desk,Vector3(0,0.007,-0.080+i*0.032),Vector3(0.32,0.001,0.002),Color("718078"),"paper")
    P.line(desk,Vector3(-0.17,0.015,0.135),Vector3(0.048,0.015,0.027),0.007,P.RED,"wood",-1,6)
    P.line(desk,Vector3(0.048,0.015,0.027),Vector3(0.061,0.015,0.021),0.007,P.IVORY,"wood",0.001,6)

static func _bunting(parent: Node3D) -> void:
    var flags := [P.RED, Color("e5b95e"), Color("2e8277"), Color("aa5825"), Color("50708b")]
    var last := Vector3(-5.77,3.8,-4.09)
    for i in 17:
        var p := Vector3(-5.77+(i+1)*11.54/17.0,3.8-0.18*sin((i+1)*PI/17),-4.09)
        P.line(parent,last,p,0.007,P.IVORY,"fabric",-1,5)
        if i >= 5 and i <= 11:
            last = p
            continue
        var tri := PrismMesh.new()
        tri.size = Vector3(0.31,0.26,0.006)
        var flag := P.obj(parent,(p+last)*0.5+Vector3.DOWN*0.13,tri,flags[(i*2)%5],"fabric")
        flag.rotation = Vector3(0.18*sin(i),0.11*sin(i*3.2),PI+0.06*cos(i*PI/17))
        last = p

static func _packets(parent: Node3D) -> void:
    var rod := P.group(parent,"ShopPackets",Vector3(1.23,2.84,-2.99))
    P.line(rod,Vector3(-1.58,0,0),Vector3(1.87,0,0),0.019,P.STEEL)
    for side in [-1.50,1.82]:
        P.line(rod,Vector3(side,0,0),Vector3(side,0.47,0),0.012,P.BRASS)
    for code in 5:
        var x := -1.31+code*0.679
        var tone: Color = [P.RED,P.BRASS,P.TEAL,Color("c96224"),Color("81352d")][code]
        var label: String = ["果丹皮","花生糖","薄荷糖","橘子糖","山楂片"][code]
        var branch := P.group(rod,"",Vector3(x,0,0),0.18*cos(code*4))
        P.ring(branch,Vector3(0,-0.02,0),0.042,0.008,P.BRASS).rotation.z = PI/2
        for i in (3 if code%2 else 2):
            var packet := P.group(branch,"",Vector3(0,-0.21-i*0.289,0),0.09*sin(code+i))
            packet.rotation.z = 0.05*sin(code+i)
            P.box(packet,Vector3.ZERO,Vector3(0.218,0.267,0.055),tone,"paper")
            for y in [-0.139,0.139]:
                P.box(packet,Vector3(0,y,0),Vector3(0.228,0.031,0.024),P.IVORY,"paper")
            if code>=2:
                var print_id := 1 if code==2 else (0 if code==3 else 2)
                preload("res://scripts/sets/grocer.gd").carton(packet,Vector3(0,0,.031),print_id,Vector2(.212,.243))
            else:
                P.box(packet,Vector3(0,.035,.032),Vector3(.185,.078,.004),P.IVORY,"paper")
                P.text(packet,Vector3(0,.04,.036),label,.047,P.BLACK)
                P.globe(packet,Vector3(0,-.052,.023),Vector3(.045,.039,.012),Color("f8ab46"),"paper",10)

static func _candy(parent: Node3D) -> void:
    for side in [-1.0,1.0]:
        var tray := P.group(parent,"",Vector3(-1.90+1.10*side,0.388,-1.665))
        P.box(tray,Vector3.ZERO,Vector3(0.94,0.034,0.078),P.BRASS)
        for i in 7:
            var x := -0.37+0.12*i
            P.cylinder(tray,Vector3(x,0.135,0),0.046,0.23,P.IVORY,"paper")
            P.cylinder(tray,Vector3(x,0.15,0),0.047,0.12,P.RED if i%3 else P.TEAL,"paper")
            P.cylinder(tray,Vector3(x,0.255,0),0.048,0.025,P.BRASS,"brass")
        P.box(tray,Vector3(0,0.315,0),Vector3(0.94,0.02,0.086),OAK)
        for i in 5:
            P.box(tray,Vector3(-0.354+0.172*i,0.422,0),Vector3(0.155,0.18,0.056),P.TEAL if i%2 else Color("bf6234"),"paper")
            P.box(tray,Vector3(-0.354+0.172*i,0.427,0.029),Vector3(0.126,0.069,0.004),P.IVORY,"paper")
        var glass := P.box(tray,Vector3(0,0.261,0.054),Vector3(0.95,0.545,0.005),Color.WHITE,"")
        var pane := StandardMaterial3D.new()
        pane.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        pane.albedo_color = Color("a4d9c53d")
        pane.roughness = 0.16
        glass.material_override = pane
        glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func _cables(parent: Node3D) -> void:
    for i in 3:
        var anchor := P.group(parent,"",Vector3(-5.68,1.16,-4.99+i*0.74),PI/2)
        P.box(anchor,Vector3(0,0.93,-0.07),Vector3(0.27,0.16,0.17),OAK)
        for j in 4:
            var cable := P.ring(anchor,Vector3(0,0.70,0.075+j*0.021),0.19+j*0.024,0.014,P.BLACK,"bakelite")
            cable.rotation.x=PI/2
        P.line(anchor,Vector3(0,0.97,0),Vector3(0,0.97,0.18),0.02,P.BRASS)
        P.line(anchor,Vector3(0.19,0.73,0.12),Vector3(0.21,-0.02,0.13),0.013,P.BLACK,"bakelite")
        P.line(anchor,Vector3(0.21,-0.02,0.13),Vector3(0.21,-0.13,0.13),0.023,P.BRASS)
    for sign_x in [-1,1]:
        var previous := Vector3(sign_x*2.6,1.00,-2.55)
        for i in 16:
            var t := (i+1)/16.0
            var point := Vector3(sign_x*(2.60+0.27*sin(PI*t)),1.00-.94*t,-2.55+0.26*t)
            P.line(parent,previous,point,0.017,P.BLACK,"bakelite")
            previous = point

static func _rugs(parent: Node3D) -> void:
    for sign_x in [-1.0,1.0]:
        for offset in [0,0.049,0.114]:
            P.box(parent,Vector3(sign_x*(0.97-offset),0.043,0.92),Vector3(0.018,0.002,6.7),Color("877e5d"),"fabric")

static func _desk_lamp(parent: Node3D, at: Vector3) -> void:
    var lamp := P.group(parent,"DeskLamp",at)
    P.cylinder(lamp,Vector3(0,0.033,0),0.178,0.062,P.TEAL,"steel",0.14)
    P.line(lamp,Vector3(0,0.061,0),Vector3(-0.11,0.54,0),0.024,P.BRASS)
    P.line(lamp,Vector3(-0.11,0.54,0),Vector3(0.21,0.91,0.23),0.021,P.BRASS)
    P.globe(lamp,Vector3(-0.11,0.54,0),Vector3.ONE*0.055,P.BLACK)
    var shade := P.group(lamp,"",Vector3(0.245,0.84,0.26))
    shade.rotation = Vector3(-0.29,0,0.27)
    P.cylinder(shade,Vector3.ZERO,0.23,0.18,Color("30664d"),"steel",0.107,32)
    P.ring(shade,Vector3(0,-0.09,0),0.224,0.014,P.BRASS)
    P.luminous(P.cylinder(shade,Vector3(0,-0.095,0),0.212,0.009,Color.WHITE,""),Color("ffd78f"),2.2)
    P.light(shade,Vector3(0,-0.244,0.1),Color("ffc77b"),0.92,1.66)
