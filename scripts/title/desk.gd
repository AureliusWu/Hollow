extends Node3D
## In-engine still life, illuminated with local lights. No painted backdrop.
const P = preload("res://scripts/sets/prop.gd")
const Tape = preload("res://scripts/title/cassette.gd")
const DESK = preload("res://assets/shaders/title_desk.gdshader")
var camera: Camera3D
var still := false
var elapsed := 0.0
var light: OmniLight3D
var baseline := Vector3.ZERO
var aim := Vector3.ZERO

func _ready() -> void:
    var env := WorldEnvironment.new()
    env.environment = Environment.new()
    var atmosphere := env.environment
    atmosphere.background_mode = Environment.BG_COLOR
    atmosphere.background_color = Color("0d1717")
    atmosphere.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    atmosphere.ambient_light_color = Color("b7d8d7")
    atmosphere.ambient_light_energy = 0.40
    atmosphere.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    atmosphere.tonemap_exposure = 1.22
    atmosphere.tonemap_white = 4.5
    if RenderingServer.get_current_rendering_method() == "forward_plus":
        atmosphere.ssao_enabled = true
        atmosphere.ssao_radius = 0.68
        atmosphere.ssao_intensity = 2.6
        atmosphere.glow_enabled = true
        atmosphere.glow_intensity = 0.62
        atmosphere.glow_bloom = 0.04
    add_child(env)
    camera = Camera3D.new()
    camera.current = true
    camera.fov = 37.0
    camera.near = 0.08
    add_child(camera)
    var wood := P.box(self, Vector3(0,0,-0.25), Vector3(36,24,0.5), P.WOOD,"")
    var mat := ShaderMaterial.new()
    mat.shader = DESK
    wood.material_override = mat
    wood.rotation.z = 0.13
    _folder()
    _machine()
    var tape := Tape.build(self, Vector3(2.23,-0.35,0.357))
    tape.rotation.z = -0.15
    _pencil(Vector3(1.60,-2.64,0.234))
    _slip()
    _lighting()
    _dust()
    get_viewport().size_changed.connect(_compose)
    _compose()

func _compose() -> void:
    var view := get_viewport().get_visible_rect().size
    var ratio := view.x/maxf(1.0,view.y)
    var correction := clampf(1.78/ratio,1.0,1.54)
    aim = Vector3(0.0,0.0,0.0)
    baseline = Vector3(-0.49,-4.22,8.48)*correction
    if ratio > 2.04:
        aim.x = -0.92
        baseline.x -= 0.92
    _update_camera()

func _update_camera() -> void:
    var t := elapsed * 0.19
    camera.position = baseline + Vector3(sin(t)*0.095,cos(t*0.76)*0.044,sin(t*0.59)*0.038)
    camera.look_at(aim,Vector3.UP)

func _process(delta: float) -> void:
    if still:
        return
    elapsed += delta
    _update_camera()
    light.light_energy = 1.42 + 0.045 * sin(elapsed * 2.18)

func _lighting() -> void:
    var key := P.light(self,Vector3(4.34,1.7,4.64),Color("ffbf78"),7.7,11,true)
    key.light_size = 0.50
    key.light_specular = 0.085
    key.shadow_blur = 2.3
    var fill := P.light(self,Vector3(-2.66,0.5,3.52),Color("9ed8de"),3.5,9,true)
    fill.light_size = 1.0
    fill.light_specular = 0.11
    light = P.light(self,Vector3(0.76,2.14,1.68),Color("ffa050"),1.42,4.4)
    light.light_specular = 0.035
    var edge := P.light(self,Vector3(5.58,-2.8,1.34),Color("5e9b9e"),1.6,5.1,true)
    edge.light_size = 0.65
    edge.light_specular = 0.12

func _folder() -> void:
    var envelope := P.group(self,"Envelope",Vector3(2.67,-0.53,0.038))
    envelope.rotation.z = 0.192
    Tape.plate(envelope,Vector3.ZERO,6.38,4.35,0.067,0.042,Color("ba9562"),"paper")
    for x in [-2.91,2.91]:
        P.box(envelope,Vector3(x,0,0.038),Vector3(0.021,4.17,0.004),Color("873f2b"),"paper")
    for y in [-1.95,-1.64,1.86]:
        P.box(envelope,Vector3(0,y,0.038),Vector3(5.79,0.018,0.004),Color("873f2b"),"paper")
    P.text(envelope,Vector3(1.60,1.61,0.048),"镇 广 播 站   ·   档 案 袋",0.19,Color("7e3928"))
    P.text(envelope,Vector3(1.41,1.35,0.048),"文 书 资 料      2 0 0 3      年",0.104,Color("7e3928"))
    for i in 6:
        P.box(envelope,Vector3(0,0.89-i*0.40,0.038),Vector3(5.79,0.009,0.005),Color("96543a"),"paper")
    for x in [-2.62,-2.14]:
        Tape.disc(envelope,Vector3(x,0,0.06),0.16,0.03,Color("893d25"))
        Tape.disc(envelope,Vector3(x,0,0.082),0.046,0.037,P.BRASS,"brass")
    P.line(envelope,Vector3(-2.62,0.036,0.103),Vector3(-2.14,-0.02,0.103),0.012,P.IVORY,"fabric")
    # A pair of blunt clips on the folded edge.
    for dx in [2.65,2.72]:
        P.line(envelope,Vector3(dx,1.53,0.053),Vector3(dx,2.20,0.053),0.011,P.STEEL)
    P.line(envelope,Vector3(2.65,2.2,0.05),Vector3(2.72,2.2,0.05),0.011,P.STEEL)

func _machine() -> void:
    var deck := P.group(self,"Deck",Vector3(2.10,4.13,0.36))
    deck.scale.z = 0.5
    deck.rotation.z = -0.088
    Tape.plate(deck,Vector3.ZERO,8.5,4.76,1.4,0.22,Color("302c25"))
    Tape.plate(deck,Vector3(0,0,0.42),8.48,4.70,0.64,0.2,Color("2c3835"),"steel")
    for j in 2:
        var gauge := P.group(deck,"",Vector3(-2.90+j*2.20,-1.38,0.80))
        Tape.plate(gauge,Vector3.ZERO,2.12,1.21,0.12,0.11,Color("151a18"))
        var ivory := Tape.plate(gauge,Vector3(0,0,0.066),1.90,1.016,0.062,0.084,P.IVORY,"")
        P.luminous(ivory,Color("e7974c"),1.25)
        for i in 29:
            var a := -0.80 + 1.6*i/28
            var p := Vector3(0,-0.85,0.109)
            var direction := Vector3(sin(a),cos(a),0)
            P.line(gauge,p + direction*0.984,p + direction*(1.116 if i%4==0 else 1.05),0.009,Color("2d2624") if i < 22 else P.RED,"bakelite", -1, 6)
        P.text(gauge,Vector3(0,-0.105,0.112),"VU",0.15,P.BLACK,0,false)
        P.line(gauge,Vector3(0,-0.47,0.123),Vector3(-0.54+0.65*j,0.33,0.123),0.014,P.RED,"bakelite")
    for i in 3:
        var x := 1.17+1.05*i
        Tape.disc(deck,Vector3(x,-1.31,0.925),0.39,0.36,Color("777966"),"steel")
        Tape.disc(deck,Vector3(x,-1.31,1.12),0.369,0.08,Color("263434"))
        P.box(deck,Vector3(x,-1.06,1.18),Vector3(0.047,0.18,0.031),P.IVORY)
    for i in 42:
        P.box(deck,Vector3(-3.9+0.188*i,0.56,0.747),Vector3(0.054,1.79,0.03),P.BLACK)

func _pencil(at: Vector3) -> void:
    var pencil := P.group(self,"Pencil",at)
    pencil.rotation.z = -0.185
    P.line(pencil,Vector3(-2,0,0),Vector3(2,0,0),0.106,Color("853f2e"),"wood",-1,6)
    P.line(pencil,Vector3(-2,0,0),Vector3(-2.45,0,0),0.106,Color("e4b56e"),"wood",0.024,6)
    P.line(pencil,Vector3(-2.45,0,0),Vector3(-2.54,0,0),0.024,P.BLACK,"steel",0.005,6)
    P.line(pencil,Vector3(2,0,0),Vector3(2.22,0,0),0.11,Color("b6ae8b"))
    P.line(pencil,Vector3(2.22,0,0),Vector3(2.39,0,0),0.10,Color("df886b"),"bakelite")
    P.text(pencil,Vector3(0.73,0,0.112),"怀 声   ·   2 B",0.076,P.IVORY)

func _slip() -> void:
    var slip := P.group(self,"Stub",Vector3(-0.30,0.54,0.11))
    slip.rotation.z = 0.24
    Tape.plate(slip,Vector3.ZERO,2.69,3.87,0.056,0.018,Color("d1c8a7"),"paper")
    P.text(slip,Vector3(0.24,1.25,0.039),"存   根",0.17,P.BLACK)
    for i in 12:
        var length := 1.89 - float(i%3) * 0.14
        P.box(slip,Vector3(-0.99+length/2,1.036-i*0.19,0.030),Vector3(length,0.013,0.004),Color("82765d"),"paper")
    Tape.rim(slip,Vector3(-0.45,-0.84,0.031),0.53,0.023,Color("b3472f"),"paper")
    Tape.rim(slip,Vector3(-0.45,-0.84,0.031),0.48,0.01,Color("b3472f"),"paper")
    P.text(slip,Vector3(-0.45,-0.84,0.042),"怀声镇\n07.17",0.168,Color("aa3f32"))

func _dust() -> void:
    var dust := CPUParticles3D.new()
    dust.amount = 58
    dust.lifetime = 13.0
    dust.preprocess = 8.0
    dust.mesh = SphereMesh.new()
    dust.mesh.radial_segments = 6
    dust.mesh.rings = 3
    dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
    dust.emission_box_extents = Vector3(4.7,3.6,0.94)
    dust.position = Vector3(2.72,0.4,2.74)
    dust.scale_amount_min = 0.004
    dust.scale_amount_max = 0.016
    dust.direction = Vector3(-0.35,-1.0,0.12)
    dust.gravity = Vector3(0,-0.003,0)
    dust.initial_velocity_min = 0.05
    dust.initial_velocity_max = 0.14
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color("ffe7b47a")
    mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    dust.mesh.material = mat
    dust.visible = not still
    dust.name = "Dust"
    add_child(dust)
