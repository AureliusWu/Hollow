extends RefCounted
## West pier waiting room, looking over the water toward the east bank.
const Seat = preload("res://scripts/sets/seat.gd")
const P = preload("res://scripts/sets/prop.gd")
const L = preload("res://scripts/landmarks.gd")
const RIVER = preload("res://assets/shaders/river.gdshader")
const FACADE := Color("bbc0ac")
const DARK := Color("254849")
const RUST := Color("824d35")

static func facade(parent: Node3D) -> void:
    var root := P.group(parent, "FerryGate", Vector3(-5.22, 0, L.FERRY_DOOR.z), PI * 0.5)
    P.box(root, Vector3(0,1.96,-2.80), Vector3(7.94,3.92,5.6), FACADE, "plaster", true)
    P.box(root, Vector3(0,0.64,0.04), Vector3(7.92,1.28,0.10), DARK, "plaster")
    P.box(root, Vector3(0,4.02,-2.50), Vector3(8.04,0.26,6.8), DARK, "concrete")
    for i in 2:
        var side := -1.0 if i == 0 else 1.0
        var x := side * 2.50
        P.box(root, Vector3(x,1.94,0.08), Vector3(2.36,1.44,0.12), P.WOOD)
        P.luminous(P.box(root, Vector3(x,1.94,0.16), Vector3(2.23,1.34,0.06), P.IVORY, ""), Color("bfb286"), 0.42)
        for j in 6:
            P.box(root, Vector3(x-1.1+j*0.44,1.94,0.208), Vector3(0.045,1.35,0.05), DARK)
        P.box(root, Vector3(x,2.20,0.22), Vector3(2.28,0.055,0.055), DARK)
        P.box(root, Vector3(side*0.49,1.25,0.136), Vector3(0.965,2.50,0.2), DARK)
        P.box(root, Vector3(side*0.49,1.83,0.25), Vector3(0.78,1.05,0.05), Color("857d64"), "glass")
        P.box(root, Vector3(side*0.095,1.20,0.30), Vector3(0.05,0.48,0.07), P.BRASS, "brass")
        P.line(root, Vector3(side*2.1,3.51,0.07), Vector3(side*2.1,2.84,1.76), 0.024,P.STEEL)
    P.box(root,Vector3(0,2.81,0.92),Vector3(5.20,0.135,1.78), DARK, "concrete")
    P.box(root,Vector3(0,3.45,0.20),Vector3(4.86,0.92,0.28), P.TEAL)
    P.text(root,Vector3(0,3.45,0.35),"河 埠 候 船 室",0.43)
    P.text(root,Vector3(0,2.57,0.28),"西  埠     ·     东  岸",0.15)
    P.luminous(P.box(root,Vector3(0,2.70,1.30),Vector3(1.62,0.042,0.08),P.IVORY,""), Color("f7e3a0"),1.8)
    P.light(root,Vector3(0,2.50,1.03),Color("f9be72"),1.7,5.8)
    # Horizontal life ring on the wall in the local XY plane.
    _buoy(root, Vector3(-1.74,1.60,0.34))

static func build(scene: Node3D, haunted: bool, still: bool) -> void:
    var root := P.group(scene, "FerrySet", Vector3.ZERO)
    P.box(root, Vector3(0,-0.16,0), Vector3(12,0.32,12), Color("6a7771"), "concrete", true)
    P.box(root, Vector3(0,4.24,0), Vector3(12,0.25,12), Color("645e50"), "wood")
    for i in range(-5,6):
        P.box(root, Vector3(i,0.006,0), Vector3(0.009,0.012,12), P.BLACK, "concrete")
        P.box(root, Vector3(0,0.006,i), Vector3(12,0.012,0.009), P.BLACK, "concrete")
    for side in [-1.0,1.0]:
        if side < 0:
            P.box(root, Vector3(side*6,2.1,0), Vector3(0.30,4.2,12), FACADE, "plaster", true)
            P.box(root, Vector3(side*5.8,0.65,0), Vector3(0.12,1.30,12), DARK, "wood")
            P.box(root, Vector3(side*5.68,1.32,0), Vector3(0.18,0.08,12), P.WOOD)
        else:
            # Open only the wall surface. Collision, route, seat and launch remain intact.
            P.solid(root,Vector3(6,2.1,0),Vector3(.30,4.2,12))
            for part in [[-3.89,4.22],[3.15,5.70]]:
                P.box(root, Vector3(6,2.1,part[0]),Vector3(.30,4.2,part[1]),FACADE,"plaster")
                P.box(root, Vector3(5.8,.65,part[0]),Vector3(.12,1.3,part[1]),DARK)
                P.box(root, Vector3(5.68,1.32,part[0]),Vector3(.18,.08,part[1]),P.WOOD)
            P.box(root,Vector3(6,3.235,-.74),Vector3(.30,1.93,2.08),FACADE,"plaster")
            P.box(root,Vector3(5.885,.387,-.74),Vector3(.31,.774,2.08),DARK)
            preload("res://scripts/sets/side_window.gd").install(root)
        P.box(root, Vector3(side*5.66,0.13,0), Vector3(0.20,0.26,12), P.BLACK)
        _bench(root, Vector3(side*4.71,0,1.96), -PI * 0.5 * side)
        P.pendant(root, Vector3(side*2.81,2.95,-1.76), 1.22, Color("fbb869") if side > 0 else Color("efdfa1"), 2.0, true)
        P.box(root, Vector3(0,3.98,side*2.7),Vector3(11.7,0.28,0.23),P.WOOD)
    P.box(root,Vector3(0,2.1,6),Vector3(12,4.2,0.34), FACADE, "plaster",true)
    P.box(root,Vector3(0,1.32,5.72),Vector3(2.26,2.64,0.18),DARK, "wood")
    for x in [-0.48,0.48]:
        P.box(root,Vector3(x,1.79,5.60),Vector3(0.78,1.14,0.08),Color("62827a"), "glass")
        P.box(root,Vector3(x*0.21,1.10,5.55),Vector3(0.04,0.32,0.11),P.BRASS, "brass")
    P.text(root,Vector3(0,2.95,5.78),"返 回 旧 街",0.24,DARK,PI)
    _waterfront(root, haunted, still)
    preload("res://scripts/sets/launch.gd").new().moor(root,haunted,still)
    _desks(root, haunted)
    _buoy(root, Vector3(4.64,2.33,-5.48))
    P.wall_clock(root,Vector3(0,3.61,-5.61),2,9,0.36)
    P.speaker(root,Vector3(-4.66,3.88,-5.43),0.28)
    P.light(root,Vector3(0,2.58,-4.56),Color("83c6db"),2.5,10)
    P.light(root,Vector3(0,3.25,3.6),Color("e2c893"),1.48,8)
    var sign := P.group(root,"Timetable",Vector3(5.64,2.56,2.58), -PI/2)
    P.box(sign,Vector3.ZERO,Vector3(3.8,1.58,0.10),DARK)
    P.text(sign,Vector3(0,0.44,0.07),"怀声河客渡时刻",0.23)
    P.text(sign,Vector3(0,-0.18,0.07),"首班  06:30     末班  20:00\n汛期听从值班员安排",0.16,P.IVORY,0,false)

static func _waterfront(root: Node3D, haunted: bool, still: bool) -> void:
    P.solid(root,Vector3(0,2,-5.95),Vector3(12,4,0.20))
    P.box(root,Vector3(0,0.44,-6),Vector3(12,0.88,0.26),DARK)
    P.box(root,Vector3(0,0.93,-5.89),Vector3(12,0.1,0.47),P.WOOD)
    P.box(root,Vector3(0,3.66,-6),Vector3(12,1.0,0.38),DARK)
    for i in range(-5,6):
        P.box(root,Vector3(i*1.16,2.05,-5.85),Vector3(0.095,2.30,0.15),DARK)
    P.box(root,Vector3(0,2.78,-5.86),Vector3(12,0.068,0.18),DARK)
    var mesh := PlaneMesh.new()
    mesh.size = Vector2(100,62)
    mesh.subdivide_depth = 40
    mesh.subdivide_width = 30
    var water := P.obj(root,Vector3(0,-0.29,-31),mesh,Color.WHITE,"")
    water.name="River"
    var material := ShaderMaterial.new()
    material.shader = RIVER
    material.set_shader_parameter("speed",0.0 if still else 1.0)
    water.material_override = material
    preload("res://scripts/sets/bank.gd").build(root,haunted)
    for i in range(-4,5):
        var post := Vector3(i * 1.75,0.332,-7.65)
        P.cylinder(root,post,0.069,2.10,P.WOOD,"wood")
        P.cylinder(root,post+Vector3.UP*1.03,0.073,0.125,P.IVORY,"wood")
        if i < 4:
            var last:=post+Vector3.UP*.595
            for k in 6:
                var t:=(k+1)/6.
                var here:=post+Vector3(t*1.75,.595-.197*sin(t*PI),0.)
                P.line(root,last,here,.017,P.WOOD,"fabric")
                last=here
    P.text(root,Vector3(-3.69,3.68,-5.72),"西  埠   /   候船请勿倚窗",0.21)
    P.text(root,Vector3(3.62,3.68,-5.72),"今 夜 停 航" if haunted else "夜 航 登 记",0.24)

static func _desks(root: Node3D, haunted: bool) -> void:
    for right in [false, true]:
        var anchor := L.FERRY_TRAY if right else L.FERRY_MANIFEST
        var desk := P.group(root, "ReceiptDrawer" if right else "Manifest", Vector3(anchor.x,0,anchor.z-0.38))
        P.box(desk,Vector3(0,0.49,0),Vector3(2.60,0.98,1.08),DARK,"wood",true)
        P.box(desk,Vector3(0,1.0,0),Vector3(2.76,0.11,1.20),P.WOOD)
        P.box(desk,Vector3(0,0.53,0.555),Vector3(2.37,0.70,0.045),P.BLACK)
        P.text(desk,Vector3(0,0.55,0.59),"回 执 匣" if right else "夜 航 登 记",0.23)
        for j in range(5):
            P.box(desk,Vector3(0.92,1.078+0.041*j,0),Vector3(0.48,0.036,0.67),P.IVORY if j % 2 else RUST,"paper").rotation.y = j*0.071
        if right:
            P.box(desk,Vector3(0,1.34,0),Vector3(1.35,0.57,0.82),Color("885a3b"))
            for x in [-0.43,0.0,0.43]:
                P.box(desk,Vector3(x,1.33,0.44),Vector3(0.397,0.47,0.074),Color("563a28"))
                P.box(desk,Vector3(x,1.39,0.49),Vector3(0.25,0.13,0.03),P.BRASS,"brass")
                P.box(desk,Vector3(x,1.39,0.51),Vector3(0.22,0.10,0.012),P.IVORY,"paper")
                P.text(desk,Vector3(x,1.39,0.52),"航次" if x == 0 else ("证号" if x < 0 else "到站"),0.066,P.BLACK)
                P.cylinder(desk,Vector3(x,1.24,0.52),0.045,0.09,P.BRASS).rotation.x=PI/2
            P.text(desk,Vector3(0,1.53,0.51),"镇渡运站     2003    /    柒月",0.062,P.IVORY)
        else:
            var book := P.group(desk,"Log",Vector3(0,1.265,0.04))
            book.rotation.x = -0.68
            P.box(book,Vector3.ZERO,Vector3(1.27,0.72,0.05),RUST)
            for side in [-1.0,1.0]:
                P.box(book,Vector3(side*0.30,0,0.04),Vector3(0.58,0.64,0.027),P.IVORY,"paper")
                for j in 6:
                    P.box(book,Vector3(side*0.30,0.085-j*0.066,0.056),Vector3(0.48,0.005,0.003),DARK)
            P.text(book,Vector3(-0.3,0.21,0.062),"夜航登记",0.10,DARK)
            P.text(book,Vector3(0.3,0.20,0.062),"07 / 17",0.104,P.RED)
            P.text(book,Vector3(0.28,-0.075,0.061),"救护三号",0.081,P.RED)
        if haunted:
            P.box(desk,Vector3(-1.0,1.062,0.12),Vector3(0.38,0.01,0.52),Color("85b7bd"),"paper").rotation.y=-0.15

static func _bench(root: Node3D, at: Vector3, yaw: float) -> void:
    var seat := P.group(root,"",at,yaw)
    # Separate real back from seat: previously a full solid box floated above the slats.
    var base := P.solid(seat,Vector3(0,.257,0),Vector3(3.30,.514,.64))
    var back := P.solid(seat,Vector3(0,.745,-.32),Vector3(3.30,.53,.074))
    var top := Vector3(0,.514,.038)
    Seat.mark(base,"坐在候船长椅上",top-base.position,Vector3.BACK,Vector3.RIGHT,1.32)
    Seat.mark(back,"坐在候船长椅上",top-back.position,Vector3.BACK,Vector3.RIGHT,1.32)
    for i in 5:
        P.box(seat,Vector3(0,0.48,-0.25+i*0.124),Vector3(3.3,0.065,0.113),P.WOOD)
    for i in 4:
        P.box(seat,Vector3(0,0.58+i*0.127,-0.32),Vector3(3.3,0.111,0.067),P.WOOD)
    for s in [-1.35,1.35]:
        for z in [-0.28,0.28]:
            P.cylinder(seat,Vector3(s,0.24,z),0.054,0.48,P.STEEL)
        P.cylinder(seat,Vector3(s,0.67,-0.35),0.047,0.76,P.STEEL)

static func _buoy(root: Node3D, at: Vector3) -> void:
    P.ring(root,at,0.41,0.105, Color("e56d39"),"fabric").rotation.x=PI/2
    for i in 4:
        var t := i*PI/2 + PI/4
        var center := at+Vector3(sin(t),cos(t),0)*0.41
        var dir := Vector3(cos(t),-sin(t),0)*0.07
        P.line(root,center-dir,center+dir,0.11,P.IVORY,"fabric",-1,16)
