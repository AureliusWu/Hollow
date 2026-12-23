extends RefCounted
## A street shop with a red-lit working end and a separate cool viewing table.
const Seat = preload("res://scripts/sets/seat.gd")
const P = preload("res://scripts/sets/prop.gd")
const Print = preload("res://scripts/sets/print.gd")
const L = preload("res://scripts/landmarks.gd")
const Glazing = preload("res://scripts/sets/glazing.gd")
const Fan = preload("res://scripts/sets/ceiling_fan.gd")
const SHOTS = [preload("res://assets/paintings/quay.png"), preload("res://assets/paintings/threshold.png")]
const HILLS = preload("res://assets/surfaces/horizon.png")
const INK := Color("17222a")
const IRON := Color("4b4740")
const ENAMEL := Color("cbc5ad")
const WINE := Color("821d1b")
const JADE := Color("345553")
const OAK := Color("66392a")
const KRAFT := Color("c69459")
const LABEL := Color("ffe7aa")

static func front(parent: Node3D) -> void:
    var door := P.group(parent, "StudioFront", Vector3(8.015,0,L.STUDIO_DOOR.z), -PI/2)
    P.box(door,Vector3(0,1.20,0.08),Vector3(2.63,2.43,0.13),JADE)
    for side in [-1.0,1.0]:
        P.box(door,Vector3(side*0.56,1.29,0.17),Vector3(1.03,2.38,0.09),OAK)
        P.box(door,Vector3(side*0.55,1.69,0.231),Vector3(0.82,1.23,0.043),INK,"glass")
        P.box(door,Vector3(side*0.56,0.63,0.23),Vector3(0.80,0.66,0.03),IRON)
        P.line(door,Vector3(side*0.135,1.2,0.307),Vector3(side*0.135,0.86,0.307),0.026,P.BRASS,"brass")
        for j in 4:
            P.box(door,Vector3(side*0.56,1.17+0.26*j,0.269),Vector3(0.81,0.028,0.029),OAK)
    P.box(door,Vector3(0,1.73,0.279),Vector3(1.16,0.44,0.021),WINE,"wood")
    P.text(door,Vector3(0,1.73,0.299),"仍 可 取 相",0.164,LABEL)
    P.text(door,Vector3(0,2.68,0.183),"黑白放大   ·   彩色冲印",0.176,ENAMEL)
    var lightbox := P.group(door, "LightBox", Vector3(1.54,2.82,1.02), PI/2)
    P.box(lightbox,Vector3.ZERO,Vector3(0.51,1.97,0.15),IRON,"steel")
    for side in [-1.0,1.0]:
        P.luminous(P.box(lightbox,Vector3(0,0,0.084*side),Vector3(0.46,1.89,0.022),WINE,""),Color("c03025"),1.16)
        P.text(lightbox,Vector3(0,0,0.106*side),"红\n星\n照\n相\n馆",0.23,LABEL,0 if side>0 else PI)
    P.line(door,Vector3(1.54,3.69,0.03),Vector3(1.54,3.69,1.05),0.037,INK)
    P.light(door,Vector3(1.14,2.43,1.35),Color("ff4323"),1.15,4.2)
    P.pendant(door,Vector3(-0.77,2.98,0.66),0.56,Color("ffab57"),1.15)

static func build(parent: Node3D, found: Dictionary, still: bool) -> void:
    var room := P.group(parent,"PhotoStudio",Vector3.ZERO)
    _shell(room)
    _counter(room,found)
    _enlarger(room)
    _sink(room)
    _table(room,found)
    _portraits(room)
    _drying(room)
    var eerie := found.has("tape") and not (found.has("end_air") or found.has("end_paper"))
    Glazing.pane(room,Vector3(-2.64,2.03,4.63),Vector2(2.36,1.68),PI,eerie,still,0.71)
    for x in [-3.84,-3.06,-2.25,-1.45]:
        P.box(room,Vector3(x,2.03,4.575),Vector3(0.06,1.80,0.07),OAK)
    for y in [1.18,2.32,2.88]:
        P.box(room,Vector3(-2.64,y,4.56),Vector3(2.51,0.061,0.089),OAK)
    P.pendant(room,Vector3(-2.65,2.71,0.26),1.09,Color("ffb765"),2.17,true)
    P.pendant(room,Vector3(2.34,3.07,-2.65),0.73,Color("b0edff"),1.26)
    P.light(room,Vector3(-1.05,2.35,-2.19),Color("ff280f"),2.42,4.7,true)
    P.light(room,Vector3(-2.71,1.85,3.82),Color("779bb2"),1.48,5.2)
    P.light(room,Vector3(2.41,1.79,-1.88),Color("99e7f3"),0.72,3.82)
    Fan.new().mount(room, Vector3(0.08,3.25,0.43),0.74,1.5,still)

static func _shell(room: Node3D) -> void:
    P.box(room,Vector3(0,-0.24,0),Vector3(10.3,0.48,9.8),IRON,"concrete",true)
    for i in 21:
        P.box(room,Vector3((i-10)*0.482,0.006,0),Vector3(0.474,0.018,9.56),OAK.lightened((i%5)*0.024))
    P.box(room,Vector3(0,3.94,0),Vector3(10.2,0.26,9.78),Color("463e39"),"plaster")
    for s in [-1.0,1.0]:
        var wall := P.group(room,"",Vector3(0,0,s*4.88),PI if s>0 else 0.0)
        var side := P.group(room,"",Vector3(s*5.03,0,0),-s*PI/2)
        for group in [wall,side]:
            P.box(group,Vector3(0,1.90,0),Vector3(10.21,3.8,0.25),Color("827262"),"plaster",true)
            P.box(group,Vector3(0,0.675,0.161),Vector3(9.94,1.35,0.092),JADE,"plaster")
            for y in [0.08,1.35,3.61]:
                P.box(group,Vector3(0,y,0.214),Vector3(9.88,0.118,0.064),OAK)
        P.box(room,Vector3(0,3.68,s*2.40),Vector3(9.85,0.26,0.22),OAK)
    var exit := P.group(room,"Exit",Vector3(0,0,4.64),PI)
    P.box(exit,Vector3(0,1.28,0),Vector3(1.94,2.57,0.095),JADE)
    for i in [-1,1]:
        P.box(exit,Vector3(i*0.463,1.66,0.06),Vector3(0.74,1.20,0.064),Color("38515a"),"glass")
        P.box(exit,Vector3(i*0.135,1.0,0.132),Vector3(0.04,0.34,0.062),P.BRASS,"brass")
    P.text(exit,Vector3(0,2.88,0.08),"返 回 旧 街",0.218,LABEL,0,false)
    P.wall_clock(room,Vector3(2.14,2.84,4.57),0,6,0.37,PI)
    # Heavy lightproof curtain, pulled back from the two benches.
    for i in 9:
        var curve := sin(i*1.43)
        var a := Vector3(-0.33+0.125*i,3.62,-4.39+curve*0.11)
        var b := Vector3(-0.52+0.174*i,0.04,-4.27+curve*0.11)
        P.line(room,a,b,0.097,Color("331a1c").lightened(0.018*(i%3)),"fabric",0.131,12)
    for x in [-4.42,4.28]:
        P.box(room,Vector3(x,0.61,-4.1),Vector3(0.79,1.22,1.04),OAK,"wood",true)

static func _bench(parent: Node3D, at: Vector3, width: float, depth: float, height: float) -> Node3D:
    var table := P.group(parent,"",at)
    P.box(table,Vector3(0,height-0.054,0),Vector3(width,0.108,depth),OAK)
    P.solid(table,Vector3(0,height*0.5,0),Vector3(width,height,depth))
    P.box(table,Vector3(0,height-0.21,0),Vector3(width-0.11,0.26,depth-0.13),IRON)
    for s in [-1.0,1.0]:
        for f in [-1.0,1.0]:
            P.box(table,Vector3((width*0.5-0.10)*s,height*0.5,(depth*0.5-0.13)*f),Vector3(0.123,height,0.123),OAK)
    return table

static func _counter(room: Node3D, found: Dictionary) -> void:
    var table := _bench(room,Vector3(-3.13,0,0.01),2.73,1.03,1.03)
    P.box(table,Vector3(0,0.43,0.441),Vector3(2.52,0.78,0.065),JADE)
    P.text(table,Vector3(0,0.51,0.478),"取    件    处",0.22,ENAMEL)
    var flap := P.group(table,"RollThree",Vector3(0.37,1.048,0.27),0.08)
    flap.rotation.x = 0.15
    P.box(flap,Vector3(0,0.052,0),Vector3(0.57,0.029,0.423),KRAFT,"paper")
    P.box(flap,Vector3(0,0.074,-0.127),Vector3(0.57,0.019,0.151),Color("d8ad72"),"paper")
    P.line(flap,Vector3(-0.23,0.089,-0.061),Vector3(0.23,0.089,-0.061),0.007,WINE,"fabric")
    P.text(flap,Vector3(0,0.091,0.037),"卷 三   07.18",0.061,INK).rotation.x = -PI/2
    P.cylinder(flap,Vector3(0,0.096,-0.055),0.03,0.016,WINE)
    for i in 5:
        var x := -1.09 + i*0.171
        P.box(table,Vector3(x,1.17,-0.18),Vector3(0.15,0.28,0.26),[KRAFT,JADE,ENAMEL,WINE,IRON][i],"paper")
        P.box(table,Vector3(x,1.22,-0.04),Vector3(0.12,0.092,0.01),ENAMEL,"paper")
    P.box(table,Vector3(0.46,1.245,-0.42),Vector3(1.02,0.41,0.029),WINE)
    P.text(table,Vector3(0.46,1.254,-0.396),"底片已取" if found.has("lab_envelope") else "底片待取",0.15,LABEL).name = "CollectLabel"
    _camera(room, Vector3(-3.82,1.078,0.26),0.17)

static func _camera(parent: Node3D, at: Vector3, spin: float) -> void:
    var box := P.group(parent,"",at,spin)
    P.box(box,Vector3(0,0.063,0),Vector3(0.34,0.195,0.124),INK,"bakelite")
    for s in [-1,1]:
        P.box(box,Vector3(0,0.062+0.095*s,0),Vector3(0.35,0.031,0.128),ENAMEL,"steel")
        P.cylinder(box,Vector3(0.112*s,0.181,0),0.035,0.032,IRON,"steel")
    for i in 4:
        P.cylinder(box,Vector3(0,0.064,0.076+i*0.026),0.084-i*0.004,0.027,INK if i != 2 else ENAMEL,"steel").rotation.x = PI/2
    P.globe(box,Vector3(0,0.065,0.166),Vector3(0.103,0.103,0.034),Color("344958"),"glass")
    P.box(box,Vector3(-0.03,0.189,0),Vector3(0.12,0.056,0.114),ENAMEL,"steel")

static func _enlarger(room: Node3D) -> void:
    var table := _bench(room,Vector3(-1.73,0,-3.04),2.37,1.27,0.98)
    var base := P.group(table,"Enlarger", Vector3(0.17,0.99,0.04))
    P.box(base,Vector3.ZERO,Vector3(1.19,0.07,1.05),INK,"steel")
    P.box(base,Vector3(0,0.049,0.15),Vector3(0.87,0.02,0.62),Color("f0c98c"),"paper")
    P.box(base,Vector3(0,0.063,0.15),Vector3(0.72,0.014,0.48),Color("c47a56"),"paper")
    for x in [-0.35,0.35]:
        P.cylinder(base,Vector3(x,0.95,-0.39),0.034,1.90,ENAMEL,"steel")
        P.box(base,Vector3(x,1.64,-0.15),Vector3(0.075,0.21,0.62),INK,"steel")
        P.cylinder(base,Vector3(x,1.64,-0.31),0.115,0.16,IRON,"bakelite").rotation.z = PI/2
    P.cylinder(base,Vector3(0,1.46,0.074),0.40,0.54,INK,"steel",0.27)
    P.cylinder(base,Vector3(0,1.78,0.074),0.28,0.125,ENAMEL,"steel")
    P.cylinder(base,Vector3(0,1.89,0.074),0.13,0.137,INK,"bakelite")
    for i in 6:
        P.cylinder(base,Vector3(0,1.16-0.054*i,0.074),0.31-i*0.02,0.061,INK,"fabric",0.25-i*0.018,8)
    P.box(base,Vector3(0,0.83,0.074),Vector3(0.49,0.06,0.53),ENAMEL,"steel")
    P.cylinder(base,Vector3(0,0.741,0.074),0.133,0.144,INK,"steel")
    P.luminous(P.cylinder(base,Vector3(0,0.66,0.074),0.11,0.02,INK,""),Color("ff4612"),2.1)
    P.light(base,Vector3(0,0.44,0.08),Color("ff350b"),0.34,1.3)
    P.box(base,Vector3(0,1.451,0.46),Vector3(0.46,0.174,0.04),WINE)
    P.text(base,Vector3(0,1.45,0.493),"红 星",0.087,LABEL,0,false)
    var clock := P.group(table,"Timer",Vector3(-0.66,1.22,0.41))
    P.box(clock,Vector3.ZERO,Vector3(0.55,0.46,0.423),IRON,"bakelite")
    P.wall_clock(clock,Vector3(0,0,0.22),6,0,0.173,0)
    P.box(table,Vector3(0,0.784,0.614),Vector3(1.23,0.224,0.052),WINE)
    P.text(table,Vector3(0,0.79,0.651),"放 大 冲 印",0.124,LABEL)
    P.luminous(P.box(room,Vector3(-1.78,3.04,-4.50),Vector3(1.7,0.28,0.069),WINE,""),Color("ff2b10"),1.0)
    P.text(room,Vector3(-1.78,3.04,-4.45),"暗 房   ·   注 意 遮 光",0.144,LABEL)
    P.line(room,Vector3(-1.57,2.90,-2.99),Vector3(-1.57,3.72,-3.52),0.021,INK)

static func _sink(room: Node3D) -> void:
    var sink := _bench(room,Vector3(-4.22,0,-2.50),1.03,3.13,0.93)
    for j in 3:
        var z := -0.98+j*0.96
        var shade: Color = [WINE,ENAMEL,JADE][j]
        P.box(sink,Vector3(0,0.98,z),Vector3(0.71,0.095,0.77),shade,"bakelite")
        P.box(sink,Vector3(0,1.026,z),Vector3(0.66,0.014,0.72),Color("3c302b"),"glass")
        for k in [-1,1]:
            P.box(sink,Vector3(0,1.052,z+k*0.381),Vector3(0.71,0.051,0.02),shade,"bakelite")
            P.box(sink,Vector3(k*0.343,1.052,z),Vector3(0.02,0.051,0.77),shade,"bakelite")
    P.line(sink,Vector3(-0.4,0.91,0),Vector3(-0.4,1.53,0),0.033,ENAMEL)
    P.line(sink,Vector3(-0.4,1.51,0),Vector3(-0.072,1.51,0),0.033,ENAMEL)
    P.line(sink,Vector3(-0.07,1.51,0),Vector3(-0.07,1.43,0),0.033,ENAMEL)
    P.box(sink,Vector3(-0.36,1.88,0),Vector3(0.43,0.063,3.12),OAK)
    for i in 8:
        var at := Vector3(-0.32,2.05,-1.34+0.36*i)
        P.cylinder(sink,at,0.097,0.30,Color("6b321c"),"glass")
        P.cylinder(sink,at+Vector3.UP*0.18,0.049,0.091,INK,"bakelite")
        P.cylinder(sink,at,0.10,0.15,KRAFT,"paper")

static func _table(room: Node3D, found: Dictionary) -> void:
    var desk := _bench(room,Vector3(2.24,0,-2.70),2.71,1.32,1.018)
    var table := P.group(desk,"LightTable",Vector3(0,1.25,0.12))
    table.rotation.x = 0.434
    P.box(desk,Vector3(0,1.086,0.056),Vector3(2.04,0.133,0.64),INK,"steel")
    P.box(desk,Vector3(0,1.214,-0.24),Vector3(2.04,0.386,0.155),INK,"steel")
    P.box(table,Vector3.ZERO,Vector3(2.08,0.144,0.94),IRON,"steel")
    P.luminous(P.box(table,Vector3(0,0.08,0),Vector3(1.96,0.018,0.854),P.IVORY,""),Color("c4fcff"),1.3)
    for side in 2:
        var x := -0.461+side*0.922
        var ok: bool = found.has(["quay_print","threshold_print"][side])
        var slip := P.group(table,"Print%d"%side,Vector3(x,0.097,-0.014),0.04 if side == 0 else -0.05)
        P.box(slip,Vector3.ZERO,Vector3(0.858,0.013,0.62),ENAMEL if ok else INK,"paper")
        var image := Print.hang(slip,SHOTS[side],Vector3(0,0.011,0),Vector2(0.796,0.53),0.0,0.31)
        image.name = "Photo"
        image.rotation.x = -PI/2
        image.visible = ok
        var blank := P.text(slip,Vector3(0,0.014,0),"0%d   待印" % (6 + 2*side),0.092,LABEL)
        blank.name = "Placeholder"
        blank.rotation.x = -PI/2
        blank.visible = not ok
    P.box(desk,Vector3(0,0.802,0.627),Vector3(1.27,0.224,0.051),JADE)
    P.text(desk,Vector3(0,0.807,0.66),"对 照 灯 箱",0.129,LABEL)
    P.cylinder(desk,Vector3(1.19,1.14,0.27),0.13,0.24,INK,"bakelite")
    P.ring(desk,Vector3(1.19,1.255,0.27),0.132,0.012,ENAMEL)
    P.line(desk,Vector3(1.19,1.135,0.19),Vector3(1.19,1.14,-0.394),0.034,INK,"bakelite")

static func _portraits(room: Node3D) -> void:
    var star := P.group(room,"StoreSign",Vector3(2.57,2.27,-4.61))
    P.box(star,Vector3.ZERO,Vector3(3.45,1.04,0.10),OAK)
    P.box(star,Vector3(0,0,0.075),Vector3(3.33,0.94,0.069),JADE)
    P.text(star,Vector3(0,0.098,0.135),"红 星 照 相 馆",0.36,LABEL)
    P.text(star,Vector3(0,-0.29,0.135),"照 片 保 存 三 个 月   ·   凭 单 取 相",0.118,ENAMEL)
    var rail := P.group(room,"Gallery",Vector3(4.77,0,0),-PI/2)
    for i in 3:
        var x := -2.5+i*2.5
        P.box(rail,Vector3(x,2.22,0.136),Vector3(2.19,1.28,0.08),OAK)
        P.box(rail,Vector3(x,2.22,0.186),Vector3(2.12,1.21,0.04),ENAMEL,"paper")
        var photo: Texture2D = HILLS if i!=1 else Glazing.STREET
        Print.hang(rail,photo,Vector3(x,2.22,0.213),Vector2(1.91,0.65 if i!=1 else 1.07),0,0.16)
    var bench := _bench(room,Vector3(4.03,0,1.73),1.05,3.35,0.58)
    for j in 2:
        var at := Vector3(0,.633,-.79+j*1.57)
        P.box(bench,at,Vector3(.90,.14,1.43),Color("44332c"),"fabric")
        var cushion:=P.solid(bench,at,Vector3(.90,.14,1.43))
        Seat.mark(cushion,"坐在照相馆的等候坐垫上",Vector3(-.06,.07,0),Vector3.LEFT,Vector3.BACK,.38)
    P.solid(room,Vector3(3.9,0.52,-0.28),Vector3(0.59,1.04,0.53))
    P.box(room,Vector3(3.9,0.54,-0.28),Vector3(0.57,1.08,0.52),OAK)
    _camera(room,Vector3(3.9,1.114,-0.28),-0.86)

static func _drying(room: Node3D) -> void:
    var rail := P.group(room,"DryingLine",Vector3(-2.26,3.12,-0.8))
    for i in 10:
        var a := Vector3(-2.4+0.43*i,-0.24*sin(i*0.314),0)
        var b := Vector3(-2.4+0.43*(i+1),-0.24*sin((i+1)*0.314),0)
        P.line(rail,a,b,0.011,INK)
        if i in [1,5,8]:
            continue
        var frame := P.group(rail,"",a.lerp(b,0.5),cos(i*41.0)*0.34)
        frame.rotation.z = sin(i*5.0)*0.11
        P.box(frame,Vector3(0,-0.19,0),Vector3(0.246,0.38,0.009),ENAMEL,"paper")
        P.box(frame,Vector3(0,-0.177,0.008),Vector3(0.216,0.31,0.006),INK,"paper")
        P.box(frame,Vector3(-0.043,0,0.016),Vector3(0.034,0.10,0.027),KRAFT)
        for j in 5:
            P.box(frame,Vector3(-0.09,-0.055-0.061*j,0.014),Vector3(0.016,0.025,0.006),ENAMEL,"paper")
    for x in [-2.40,1.90]:
        P.line(rail,Vector3(x,0,0),Vector3(x,0.74,0),0.012,INK)
