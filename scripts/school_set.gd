extends RefCounted
const Glazing = preload("res://scripts/sets/glazing.gd")
## Six desks flank the original aisle. Keep the register and exercise book
## reachable from their old positions, with their own physical reading stands.
const Seat = preload("res://scripts/sets/seat.gd")
const P = preload("res://scripts/sets/prop.gd")
const Plants = preload("res://scripts/sets/greenery.gd")
const Fan = preload("res://scripts/sets/ceiling_fan.gd")
const L = preload("res://scripts/landmarks.gd")
const WOOD := Color("81583d")
const EDGE := Color("5d3e2a")
const PAINT := Color("558073")
const CHALK := Color("ece4c7")
const BOARD := Color("21453f")

static func build(scene: Node3D, haunted: bool, still := false) -> void:
    var root := P.group(scene, "SchoolSet", Vector3.ZERO)
    _room(root, haunted, still)
    _blackboard(root, haunted)
    var desk_positions: Array[Vector3] = []
    for z in [-1.6, 0.8, 3.0]:
        for x in [-2.8, 2.8]:
            desk_positions.append(Vector3(x,0,z))
    var desk_template := Node3D.new()
    _desk(desk_template)
    preload("res://scripts/sets/static_rows.gd").desks(root,desk_template,desk_positions)
    # The south-east stool carries a satchel; it stays solid but is not an affordance.
    for child in root.get_children():
        if child is StaticBody3D and child.has_meta(Seat.TAG) and child.position.is_equal_approx(Vector3(2.8,.44,3.9)):
            child.remove_meta(Seat.TAG)
    _lectern(root)
    _book(root, "RollBook", L.SCHOOL_REGISTER, "校务交接簿\n20:43  离校", Color("783728"))
    _book(root, "PracticeBook", L.SCHOOL_NOTEBOOK, "林小禾的\n练声簿", Color("234f52"))
    _satchel(root, Vector3(-2.73,0.835,0.89), -0.22)
    _satchel(root, Vector3(2.80,0.495,3.96), 0.18)
    _journals(root, Vector3(-2.82,0.836,-1.70), 4)
    _journals(root, Vector3(2.62,0.836,0.84), 3)
    _journals(root, Vector3(-2.55,0.836,2.99), 2)

static func _room(root: Node3D, haunted: bool, still: bool) -> void:
    P.box(root, Vector3(0,-0.23,0),Vector3(12,0.46,12),Color("76705d"),"concrete",true)
    for side in [-1.0,1.0]:
        var wall := P.group(root, "", Vector3(0,0,side*6.0), PI if side > 0 else 0.0)
        var sidewall := P.group(root, "", Vector3(side*6.0,0,0), -side*PI/2)
        for frame in [wall,sidewall]:
            P.box(frame, Vector3(0,2.1,0), Vector3(12,4.2,0.32),Color("bcbca5"),"plaster",true)
            P.box(frame, Vector3(0,0.62,0.186), Vector3(11.68,1.24,0.056),PAINT,"plaster")
            P.box(frame, Vector3(0,1.245,0.215), Vector3(11.68,0.055,0.035),EDGE)
            P.box(frame, Vector3(0,0.09,0.224), Vector3(11.68,0.18,0.05),EDGE)
        P.box(root,Vector3(0,4.0,side*2.56),Vector3(11.7,0.27,0.25),Color("746552"))
        for z in [-3.0,0.0,3.0]:
            _window(root, z, side, haunted, still)
        P.pendant(root,Vector3(side*2.41,3.31,-2.17),0.88,Color("ffc873") if side<0 else Color("e6edc6"),1.72,side<0)
    for i in range(-4,5):
        P.box(root,Vector3(i*1.24,0.002,0),Vector3(0.016,0.004,11.7),Color("b7ac87"),"brass")
        P.box(root,Vector3(0,0.002,i*1.24),Vector3(11.7,0.004,0.016),Color("b7ac87"),"brass")
    P.box(root, Vector3(0,4.25,0), Vector3(12,0.2,12),Color("888675"),"plaster")
    Fan.new().mount(root,Vector3(0,3.45,-2.55),0.51,1.7 if haunted else 2.75,still)
    Fan.new().mount(root,Vector3(0,3.06,2.55),0.90,2.1,still)
    var exit := P.group(root,"ClassroomExit",Vector3(0,0,5.68),PI)
    P.box(exit,Vector3(0,1.24,0),Vector3(1.88,2.48,0.13),WOOD)
    for side in [-1.0,1.0]:
        P.box(exit,Vector3(side*0.46,1.78,0.07),Vector3(0.72,0.80,0.05),Color("344848"),"glass")
        P.box(exit,Vector3(side*0.46,0.67,0.07),Vector3(0.72,1.04,0.05),EDGE)
        P.box(exit,Vector3(side*0.11,1.10,0.095),Vector3(0.035,0.22,0.06),P.BRASS,"brass")
    P.box(exit,Vector3(0,2.82,-0.06),Vector3(1.73,0.44,0.1),BOARD)
    P.text(exit,Vector3(0,2.82,0.01),"返 回 街 道",0.208)
    P.light(root,Vector3(-4.8,2.64,0),Color("7eb3c8"),1.45,7.9)
    P.light(root,Vector3(1.5,3.5,2.6),Color("eed0a5"),1.16,8)
    P.light(root,Vector3(0,2.50,-4.37),Color("fff2c6"),0.85,6.5)

static func _window(root: Node3D, z: float, side: float, haunted: bool, still: bool) -> void:
    var window := P.group(root,"",Vector3(side*5.74,2.42,z),-side*PI/2)
    Glazing.pane(window,Vector3(0,0,0.038),Vector2(2.23,1.98),0,haunted,still,0.6+side*z*0.028,side>0)
    for x in [-1.13,-0.38,0.38,1.13]:
        P.box(window,Vector3(x,0,0.092),Vector3(0.058,2.06,0.072),EDGE)
    for y in [-1.0,0.44,1.0]:
        P.box(window,Vector3(0,y,0.10),Vector3(2.30,0.062,0.09),EDGE)
    P.box(window,Vector3(0,-1.07,0.13),Vector3(2.47,0.09,0.35),WOOD)
    P.line(window,Vector3(-1.35,1.18,0.18),Vector3(1.35,1.18,0.18),0.022,P.BLACK)
    for direction in [-1,1]:
        for k in 5:
            var a := Vector3((0.77+k*0.11)*direction,1.16,0.19+(k%2)*0.042)
            var b := Vector3((1.08+k*0.045)*direction,-0.19,0.25+(k%2)*0.042)
            var c := Vector3((0.90+k*0.09)*direction,-1.17,0.26+(k%2)*0.042)
            var tint := Color("33605f") if k%2 == 0 else Color("477269")
            P.line(window,a,b,0.09,tint,"fabric",0.04,7)
            P.line(window,b,c,0.04,tint,"fabric",0.075,7)
        P.box(window,Vector3(direction*1.175,-0.19,0.33),Vector3(0.29,0.074,0.076),P.IVORY,"fabric")

static func _blackboard(root: Node3D, haunted: bool) -> void:
    var board := P.group(root,"Chalkboard",Vector3(0,2.40,-5.72))
    P.box(board,Vector3(0,0,-0.028),Vector3(6.88,2.08,0.126),EDGE)
    P.box(board,Vector3(0,0,0.055),Vector3(6.68,1.9,0.052),BOARD,"plaster")
    P.box(board,Vector3(0,-0.99,0.12),Vector3(6.91,0.059,0.21),WOOD)
    P.box(board,Vector3(-1.28,-0.912,0.162),Vector3(0.24,0.10,0.104),Color("c8a459"))
    for n in 5:
        P.line(board,Vector3(1.8+n*0.155,-0.94,0.20),Vector3(1.91+n*0.155,-0.94,0.20),0.019,CHALK if n%2==0 else P.BRASS,"paper")
    P.text(board,Vector3(0,1.36,0.12),"好 好 学 习    天 天 向 上",0.31,Color("943929"))
    P.text(board,Vector3(0,0.52,0.101),"暑 期 播 音 训 练",0.28,CHALK)
    P.box(board,Vector3(0,0.27,0.094),Vector3(2.84,0.018,0.008),Color("ccc39a"),"paper").rotation.z=-0.008
    P.text(board,Vector3(0,-0.014,0.105),"七月十七日    星期四",0.184,CHALK)
    P.text(board,Vector3(0,-0.48,0.105),"请 勿 跟 读" if haunted else "最后一节课  20:30",0.216,Color("efb291") if haunted else Color("ffe7a0"))
    for s in [-1.0,1.0]:
        P.box(board,Vector3(s*1.84,0,0.092),Vector3(0.012,1.68,0.008),Color("a7b1a5"),"paper")
        P.text(board,Vector3(s*2.55,0.46,0.107),"值  日" if s<0 else "练  声",0.192,CHALK)
        P.text(board,Vector3(s*2.55,-0.21,0.107),"擦黑板\n关灯锁门" if s<0 else "停   顿\n重   音",0.177,Color("c7d8d4"))
    P.speaker(root,Vector3(-4.74,3.42,-5.65),0.31,1.27)
    P.wall_clock(root,Vector3(4.63,3.13,-5.66),30,8,0.375)
    P.box(board,Vector3(4.63,-0.38,0.01),Vector3(1.39,1.04,0.07),P.IVORY,"paper")
    P.text(board,Vector3(4.63,-0.39,0.06),"离 校 登 记\n\n放学后请结伴回家\n离开前到讲台签字",0.13,Color("763e2e"))
    Plants.planter(root,Vector3(4.68,0,-5.24),0.91,34)
    P.solid(root,Vector3(4.68,0.28,-5.24),Vector3(0.57,0.56,0.57))

static func _desk(desk: Node3D) -> void:
    P.box(desk,Vector3(0,0.78,0),Vector3(1.35,0.1,0.85),WOOD,"wood",true)
    P.box(desk,Vector3(0,0.525,0),Vector3(1.19,0.048,0.69),EDGE)
    P.box(desk,Vector3(0,0.63,-0.32),Vector3(1.19,0.21,0.04),WOOD)
    P.box(desk,Vector3(0,0.195,0.05),Vector3(1.19,0.067,0.048),WOOD)
    for dx in [-0.53,0.53]:
        P.solid(desk,Vector3(dx,0.375,0),Vector3(0.10,0.75,0.64))
        for dz in [-0.28,0.28]:
            P.box(desk,Vector3(dx,0.37,dz),Vector3(0.094,0.74,0.095),WOOD)
            P.box(desk,Vector3(dx*0.73,0.205,0.9+dz*0.45),Vector3(0.075,0.41,0.074),EDGE)
        P.box(desk,Vector3(dx,0.51,0),Vector3(0.11,0.06,0.65),WOOD)
    P.box(desk,Vector3(0,0.44,0.9),Vector3(1.0,0.1,0.40),WOOD,"wood")
    var stool := P.solid(desk,Vector3(0,.44,.90),Vector3(1.0,.1,.40))
    Seat.mark(stool,"坐在课桌后的木凳上",Vector3(0,.05,0),Vector3.FORWARD,Vector3.RIGHT,0.0,false)
    P.box(desk,Vector3(0,0.15,0.90),Vector3(0.81,0.06,0.065),EDGE)

static func _lectern(root: Node3D) -> void:
    P.box(root,Vector3(-3.5,0.50,-3.85),Vector3(2.2,1.0,0.9),WOOD,"wood",true)
    P.box(root,Vector3(-3.5,1.013,-3.85),Vector3(2.34,0.063,1.06),EDGE)
    for x in [-4.01,-2.99]:
        P.box(root,Vector3(x,0.51,-3.38),Vector3(0.96,0.82,0.05),EDGE)
        P.box(root,Vector3(x,0.51,-3.348),Vector3(0.85,0.72,0.03),WOOD)
    P.text(root,Vector3(-3.50,0.62,-3.31),"怀 声 镇 小 学",0.17,CHALK)
    _journals(root,Vector3(-4.27,1.048,-3.80),5)
    P.cylinder(root,Vector3(-2.71,1.14,-3.78),0.087,0.19,PAINT,"bakelite")
    for i in 6:
        P.line(root,Vector3(-2.71,1.19,-3.78),Vector3(-2.72+0.035*(i-2),1.37+(i%3)*0.025,-3.76+0.027*(i%2)),0.009,P.RED if i%2==0 else P.BRASS,"wood")

static func _book(root: Node3D, label: String, at: Vector3, caption: String, shade: Color) -> void:
    var book := P.group(root,label,at)
    P.box(book,Vector3(0,-0.048,-0.12),Vector3(0.71,0.091,0.50),EDGE)
    var stand := P.group(book,"",Vector3(0,0.158,-0.175))
    stand.rotation.x=-0.55
    P.box(stand,Vector3.ZERO,Vector3(0.63,0.38,0.055),CHALK,"paper")
    P.box(stand,Vector3(0,0,0.034),Vector3(0.65,0.40,0.02),shade,"fabric")
    P.box(stand,Vector3(0,0,0.047),Vector3(0.48,0.24,0.009),P.IVORY,"paper")
    P.text(stand,Vector3(0,0.0,0.055),caption,0.073,P.BLACK)

static func _journals(root: Node3D, at: Vector3, count: int) -> void:
    for i in count:
        var paper := P.group(root,"",at+Vector3.UP*(i*0.05+0.027),sin(i*2.7)*0.13)
        P.box(paper,Vector3.ZERO,Vector3(0.37,0.043,0.26),CHALK,"paper")
        P.box(paper,Vector3(0,0.023,0),Vector3(0.381,0.008,0.269),PAINT if i%2 else P.RED,"paper")
        P.box(paper,Vector3(-0.185,0,0),Vector3(0.019,0.05,0.269),PAINT if i%2 else P.RED,"paper")

static func _satchel(root: Node3D, at: Vector3, angle: float) -> void:
    var bag := P.group(root,"",at,angle)
    var canvas := Color("6d724b")
    P.box(bag,Vector3(0,0.17,0),Vector3(0.51,0.34,0.175),canvas,"fabric")
    P.box(bag,Vector3(0,0.24,0.103),Vector3(0.52,0.19,0.05),Color("7b8053"),"fabric")
    P.ring(bag,Vector3(0,0.33,0),0.087,0.016,EDGE,"fabric").rotation.x=PI/2
    for x in [-0.14,0.14]:
        P.box(bag,Vector3(x,0.19,0.13),Vector3(0.043,0.31,0.015),EDGE,"fabric")
        P.box(bag,Vector3(x,0.119,0.138),Vector3(0.055,0.051,0.012),P.BRASS,"brass")
