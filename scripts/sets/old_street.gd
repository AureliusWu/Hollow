extends RefCounted
## Local storefronts, repairs and clues in an early-2000s riverside town.
const P = preload("res://scripts/sets/prop.gd")
const Print = preload("res://scripts/sets/print.gd")
const SODA = preload("res://assets/surfaces/soda.png")
const Yard = preload("res://scripts/sets/courtyard.gd")
const Veranda = preload("res://scripts/sets/veranda.gd")
const Plants = preload("res://scripts/sets/greenery.gd")
const DARK := Color("172526")
const WHEAT := Color("d8bd7f")
const JADE := Color("477065")
const VERMILION := Color("a23121")
const GLAZE := Color("344440")

static func build(root: Node3D, night: bool, outcome: String, open_workshop:=true) -> void:
    _corners(root, night)
    _poster(root, outcome)
    _phone(root, night)
    _eaves(root, night)
    _arcade(root, night)
    _alley(root,open_workshop)
    _cycle(root)
    _village(root)
    for item in [[-8.8,13.45,1.10,175], [6.46,4.43,1.04,317], [-6.9,-25.0,1.27,421], [8.3,-16.3,0.94,535], [-10.8,14.35,0.88,789]]:
        Plants.tree(root,Vector3(item[0],0,item[1]),item[2],item[3])
    for item in [[-4.53,2.26,0.55],[-4.55,1.53,0.40],[4.51,-10.42,0.61],[4.47,12.37,0.58],[-4.65,-8.6,0.50]]:
        Plants.planter(root,Vector3(item[0],0.223,item[1]),item[2],int(item[1]*410))
    # The original utility poles were purely visual and could be walked through.
    for z in [19.7,1.0,-17.0,-30.0]:
        P.solid(root,Vector3(4.9,1.1,z),Vector3(0.22,2.2,0.22))
    for i in 4:
        var pos := Vector3(-4.38 if i%2==0 else 4.38,0,15.8-i*14.8)
        P.solid(root,pos+Vector3.UP*1.3,Vector3(0.16,2.6,0.16))
        P.luminous(P.cylinder(root,pos+Vector3.UP*4.235,0.155,0.057,P.IVORY,""),Color("ffb362"),3.6)
        for k in 3:
            P.cylinder(root,pos+Vector3.UP*(0.45+k*0.30),0.082,0.12,WHEAT,"steel")

static func _poster(parent: Node3D, outcome: String) -> void:
    var board := P.group(parent,"PaperNotice",Vector3(-4.55,1.50,12.126))
    var ink := Color("3d3124")
    var updated := not outcome.is_empty()
    P.box(board,Vector3(0,0,-0.012),Vector3(1.05,1.035,0.02),Color("ddd3af"),"paper")
    P.text(board,Vector3(0,0.365,0.012),"寻 人 启 事" if not updated else "撤 寻 更 正",0.144,ink)
    for y in [0.246,0.230,-0.244]:
        P.box(board,Vector3(0,y,0.007),Vector3(0.93,0.006,0.004),VERMILION,"paper")
    if not updated:
        P.text(board,Vector3(0,0.146,0.014),"林 小 禾    女    11 岁",0.078,ink)
        P.text(board,Vector3(0,-0.040,0.014),"七月十七日暑期晚课后走失\n知情者请到镇广播站值班室\n家人万分焦急",0.056,ink,0,false)
    else:
        P.text(board,Vector3(0,0.116,0.014),"孩子当夜已与家人会合",0.076,ink)
        P.text(board,Vector3(0,-0.066,0.014),"谢谢各位    都回家吧" if outcome == "end_air" else "请认准这一张更正",0.069,ink)
    P.text(board,Vector3(-0.11,-0.331,0.012),"怀声镇广播站   2003.07.17" if not updated else "怀声镇   二〇二六年夏",0.048,ink,0,false)
    for radius in [0.097,0.112]:
        P.ring(board,Vector3(0.30,-0.338,0.017),radius,0.004,VERMILION,"paper").rotation.x=PI/2
    P.text(board,Vector3(0.30,-0.34,0.026),"怀 声",0.05,VERMILION).rotation.z=0.23
    for x in [-0.40,0.40]:
        P.box(board,Vector3(x,0.486,0.020),Vector3(0.238,0.069,0.013),Color("bd9e67"),"paper").rotation.z=x*0.64
    P.luminous(P.box(board,Vector3(0,0.633,0.057),Vector3(0.91,0.02,0.04),P.IVORY,""),Color("ffe4a9"),1.35)
    P.light(board,Vector3(0,0.50,0.27),Color("ffcc87"),0.19,1.38).light_specular = 0.06

static func _phone(parent: Node3D, night: bool) -> void:
    var booth := P.group(parent,"PublicTelephone",Vector3(4.37,1.41,16.4),-PI/2)
    for i in 3:
        P.box(booth,Vector3(0.16*i-0.17,-0.35,-0.085),Vector3(0.067,0.046,0.036),P.IVORY,"steel")
    P.line(booth,Vector3(-0.29,-0.01,0),Vector3(-0.29,0.52,0),0.050,DARK,"bakelite")
    for y in [0.0,0.52]:
        P.line(booth,Vector3(-0.29,y,0.032),Vector3(-0.29,y,0.144),0.067,DARK,"bakelite",0.096,18)
    P.text(booth,Vector3(0.03,0.364,-0.093),"已 断 线" if night else "投 币 壹 元",0.05,Color("f5cb72") if night else P.IVORY)
    for i in 16:
        var a := i/16.0
        var b := (i+1)/16.0
        P.line(booth,Vector3(-0.29+0.13*a,-0.02-0.69*a,0.02+sin(PI*a)*0.09),Vector3(-0.29+0.13*b,-0.02-0.69*b,0.02+sin(PI*b)*0.09),0.014,DARK,"bakelite", -1,6)
    P.box(booth,Vector3(0.10,-0.53,-0.04),Vector3(0.30,0.146,0.16),P.BLACK,"steel")
    P.box(booth,Vector3(0.10,-0.53,0.046),Vector3(0.23,0.058,0.019),DARK)
    if night:
        P.light(booth,Vector3(0.08,0.254,0.22),Color("75e1d4"),0.14,1.15)

static func _corners(parent: Node3D, night: bool) -> void:
    for s in [-1,1]:
        var wall := P.group(parent,"",Vector3(s*8.56,0,10.02 if s<0 else -2.03))
        P.box(wall,Vector3(0,0.53,0.038),Vector3(6.45,1.06,0.071),JADE,"plaster")
        for j in [-1.44,1.44]:
            _window(wall,Vector3(j,4.48,0.074),j*s < 0 and not night,night)
        Yard.trail(wall,Vector3(s*1.43,3.77,.33),0.,1.)
        Yard.trail(wall,Vector3(s*2.86,5.94,.18),0.,.94)
        P.line(wall,Vector3(s*2.91,0,0.22),Vector3(s*2.91,6.14,0.22),0.086,P.STEEL)
        var ad := P.group(wall,"",Vector3(-s*1.10,2.36,0.06))
        ad.rotation.z = -0.015
        P.box(ad,Vector3.ZERO,Vector3(3.40,1.96,0.07),Color("975238") if s<0 else Color("486256"),"wood")
        for y in [-0.88,0.88]:
            P.box(ad,Vector3(0,y,0.05),Vector3(3.26,0.025,0.016),WHEAT)
        if s < 0:
            Print.hang(ad,SODA,Vector3(0,0,0.066),Vector2(3.37,1.91),0.0,0.16)
        else:
            P.text(ad,Vector3(0,0.28,0.05),"镇 有 线 广 播",0.41)
            P.text(ad,Vector3(0,-0.34,0.05),"为 您 播 报   ·   每 日 天 气",0.175,WHEAT)
        _compressor(wall,Vector3(1.88*s,2.73,0.26))
    for p in [Vector3(-4.78,4.03,8.),Vector3(-4.78,4.03,4.02),Vector3(4.78,4.03,12.23),Vector3(4.78,4.03,15.4),Vector3(4.79,4.03,-12.58)]:
        Yard.trail(parent,p,-signf(p.x)*PI/2,1.)
    var rack := P.group(parent,"Laundry",Vector3(5.27,4.04,13.6),-PI/2)
    P.line(rack,Vector3(-3,0,1),Vector3(3,0,1),0.021,P.BLACK)
    for i in 4:
        var x := -2.1 + i*1.26
        var fabric: Color = [Color("8b956b"),Color("d7c395"),Color("3a606a"),Color("945348")][i]
        P.box(rack,Vector3(x,-0.43,1),Vector3(0.70,0.86+i*0.08,0.035),fabric,"fabric")
        for dx in [-0.27,0.27]:
            P.box(rack,Vector3(x+dx,0,1.036),Vector3(0.047,0.115,0.04),P.WOOD)
    for x in [-3,3]:
        P.line(rack,Vector3(x,-0.4,0),Vector3(x,0,1.05),0.034,P.STEEL)

static func _window(parent: Node3D, at: Vector3, lit: bool, night: bool) -> void:
    var root := P.group(parent,"",at)
    P.box(root,Vector3.ZERO,Vector3(1.64,1.43,0.08),P.WOOD)
    Veranda.glass(root,Vector3(0,0,.096),Vector2(1.48,1.28),0.,lit,night,parent.position.z+at.x)
    P.box(root,Vector3(0,-0.77,0.12),Vector3(1.99,0.13,0.40),P.STEEL,"concrete")
    for x in [-0.50,0.0,0.50]:
        P.box(root,Vector3(x,0,0.128),Vector3(0.053,1.41,0.052),DARK)
    P.box(root,Vector3(0,0.26,0.13),Vector3(1.62,0.055,0.055),DARK)

static func _compressor(parent: Node3D, at: Vector3) -> void:
    var unit := P.group(parent,"",at)
    P.box(unit,Vector3.ZERO,Vector3(1.1,0.67,0.445),Color("c5bf99"),"steel")
    P.cylinder(unit,Vector3(-0.15,0,0.231),0.28,0.03,DARK,"bakelite").rotation.x = PI/2
    for r in [0.064,0.14,0.22,0.28]:
        P.ring(unit,Vector3(-0.15,0,0.259),r,0.009,P.STEEL).rotation.x = PI/2
    for x in [-0.38,0.38]:
        P.box(unit,Vector3(x,-0.368,0),Vector3(0.058,0.066,0.54),RUST)
    for i in 4:
        P.box(unit,Vector3(0.31,0.07*i,0.23),Vector3(0.29,0.032,0.027),DARK,"steel")

const RUST := Color("683623")

static func _arcade(parent: Node3D, night: bool) -> void:
    for entry in [[-1,4.0,"吉祥小卖部",Color("b94f31")],[1,14.0,"怀声镇小学",Color("286361")],[1,-8.0,"旧广播站",Color("286361")],[-1,-6.0,"河埠渡口",Color("38687c")]]:
        var side := float(entry[0])
        var corner := P.group(parent,"",Vector3(5.04*side,3.63,entry[1]+2.56),-PI/2*side)
        P.line(corner,Vector3(0,0.73,0),Vector3(0,0.73,1.40),0.048,P.STEEL)
        var width := 0.7
        var blade := P.group(corner,"",Vector3(0,0,0.92),PI/2*side)
        P.box(blade,Vector3.ZERO,Vector3(width,1.28,0.16),entry[3],"steel")
        for s in [1.0,-1.0]:
            var words := str(entry[2])
            var lines := words.substr(0,2)+"\n"+words.substr(2)
            if words == "旧广播站":
                lines = "广 播\n站"
            P.text(blade,Vector3(0,0,0.095*s),lines,0.20,P.IVORY,0 if s>0 else PI)
        P.luminous(P.box(blade,Vector3(0,0.66,0),Vector3(width+0.068,0.037,0.21),WHEAT,""),Color("ffce82"),1.66)
        P.light(corner,Vector3(0,-0.85,1.0),Color("ffb960") if side < 0 else Color("a8d7cf"),0.83,4.2)
    # Fixed swing lamp at the gap between the street and the school.
    for side in [-1.,1.]:
        P.line(parent,Vector3(4.53*side,5.82,9.1),Vector3(5.4*side,5.82,9.1),.036,P.STEEL,"steel")
        P.line(parent,Vector3(4.77*side,5.82,9.1),Vector3(5.43*side,5.21,9.1),.031,P.STEEL,"steel")
    for i in 8:
        var x := -4.6 + 1.31*i
        var d := sin((x + 4.6)/9.2 * PI)
        var c := Vector3(x, 5.82-0.75*d, 9.1)
        if i < 7:
            var next_x := x+1.31
            P.line(parent,c,Vector3(next_x,5.82-0.75*sin((next_x+4.6)/9.2 * PI),9.1),0.014,P.BLACK)
        P.cylinder(parent,c-Vector3.UP*0.086,0.035,0.17,DARK)
        P.luminous(P.globe(parent,c-Vector3.UP*0.19,Vector3(0.105,0.14,0.105),P.IVORY,""),Color("ffce82"),0.32 if night else 2.5)

static func _eaves(root: Node3D, night: bool) -> void:
    var gate := P.group(root,"Eaves",Vector3(0,0,-31.16))
    for i in 3:
        P.box(gate,Vector3(0,5.29+i*0.19,0.14+i*0.15),Vector3(11.2+i*0.36,0.20,0.79+i*0.31),P.WOOD)
    preload("res://scripts/sets/shrine_front.gd").roof(gate)
    P.box(gate,Vector3(0,6.87,-1.24),Vector3(12.0,0.21,0.44),GLAZE,"concrete")
    for s in [-1.0,1.0]:
        var x: float = s * 3.29
        P.solid(gate,Vector3(x,2.59,.27),Vector3(.447,5.18,.447))
        P.cylinder(gate,Vector3(x,2.59,0.27),0.236,5.18,Color.WHITE,"shrine_lacquer")
        P.cylinder(gate,Vector3(x,0.25,0.27),0.36,0.5,P.STEEL,"concrete",0.29)
        lantern(gate,Vector3(s*2.50,3.94,0.90),night)
        P.ring(gate,Vector3(0.34*s,1.54,-0.143),0.16,0.023,P.BRASS,"brass").rotation.x=PI/2
        for y in range(4):
            for dx in [0.32,0.98]:
                P.globe(gate,Vector3(s*dx,0.37+y*0.638,-0.157),Vector3.ONE*0.072,P.BRASS,"brass")
    # A shallow, solid stone sill closes the former floating slab gap. The approach
    # face rises 0.045 m per course; neither shape reaches the doorway hotspot.
    P.box(gate,Vector3(0,0.040,0.32),Vector3(5.48,0.080,1.04),Color("5c6157"),"concrete")
    P.box(gate,Vector3(0,0.100,0.10),Vector3(4.86,0.055,0.65),Color("747469"),"concrete")
    var ramp := P.solid(gate,Vector3(0,0.016,0.343),Vector3(4.89,0.083,1.14))
    ramp.rotation.x = 0.105

static func lantern(root: Node3D, at: Vector3, night: bool) -> void:
    var c := Color("c52d1c") if night else Color("d35327")
    P.cylinder(root,at+Vector3.UP*0.85,0.018,1.40,DARK)
    P.luminous(P.globe(root,at,Vector3(0.63,0.86,0.63),c,""),c,1.24)
    for i in range(-3,4):
        var r := sqrt(1-pow(float(i)*0.102/0.43,2))*0.314
        P.ring(root,at+Vector3.UP*(i*0.102),r,0.007,RUST,"wood")
    for s in [-1,1]:
        P.cylinder(root,at+Vector3.UP*0.405*s,0.159,0.10,P.BRASS,"brass")
    P.cylinder(root,at-Vector3.UP*0.65,0.052,0.4,VERMILION,"fabric",0.025)
    P.light(root,at-Vector3.UP*0.27,Color("ff7439"),1.3,4.3)

static func _alley(parent: Node3D, open_workshop:=true) -> void:
    for i in 3:
        var shelter := P.group(parent,"",Vector3(8.015,0,-0.2+i*3.18),-PI/2)
        if i==1 and open_workshop:
            preload("res://scripts/sets/repair_lane.gd").shell(shelter)
        else:
            P.box(shelter,Vector3(0,1.92,-1.76),Vector3(3.17,3.84,3.47),Color("757b67"),"plaster",true)
            if i==1:
                # The short archive case has no workshop objects or leads.
                # Keep its old closed frontage instead of a vacant lighted tunnel.
                var shutter:=P.group(shelter,"ArchiveShutter",Vector3(0,1.26,.062))
                P.box(shutter,Vector3.ZERO,Vector3(2.65,2.50,.14),Color("545950"),"steel")
                for y in 12:
                    P.box(shutter,Vector3(0,-1.14+y*.21,.1),Vector3(2.66,.032,.036),P.STEEL,"steel")
                P.box(shutter,Vector3(.34,.42,.14),Vector3(.72,.32,.018),Color("d2cbb1"),"steel")
                P.text(shutter,Vector3(.34,.42,.159),"歇业",.175,Color("343f38"),0,false)
        P.box(shelter,Vector3(0,3.18,0.061),Vector3(3.06,0.72,0.16),RUST if i==0 else JADE)
        P.text(shelter,Vector3(0,3.18,0.15),["红星照相馆","修 理 铺","邮 政 所"][i],0.32)
        P.box(shelter,Vector3(0,3.7,0.58),Vector3(3.21,0.15,1.92),GLAZE,"steel").rotation.x=0.12

static func _cycle(root: Node3D) -> void:
    var bike := P.group(root,"Roadster",Vector3(-4.35,0.247,8.26),PI/2+0.06)
    bike.rotation.x = -0.11
    P.solid(root, Vector3(-4.52,0.78,8.26),Vector3(0.42,1.08,1.92))
    for side in [-1.0,1.0]:
        var hub := Vector3(side*0.60,0.356,0)
        P.ring(bike,hub,0.35,0.033,DARK,"bakelite").rotation.x=PI/2
        P.ring(bike,hub,0.315,0.012,Color("acb8af")).rotation.x=PI/2
        P.line(bike,hub,Vector3(side*0.374,0.864,0),0.031,JADE)
        P.line(bike,Vector3(-0.06,0.32,0),Vector3(side*0.374,0.865,0),0.025,JADE)
    P.line(bike,Vector3(-0.374,0.78,0),Vector3(0.37,0.83,0),0.032,JADE)
    P.line(bike,Vector3(0.374,0.86,0),Vector3(0.36,1.097,0),0.022,P.STEEL)
    P.line(bike,Vector3(0.36,1.1,-0.23),Vector3(0.36,1.1,0.23),0.024,DARK)
    P.globe(bike,Vector3(-0.38,0.905,0),Vector3(0.29,0.079,0.23),Color("5f351e"))
    P.ring(bike,Vector3(-0.06,0.32,0.06),0.11,0.014,P.STEEL).rotation.x=PI/2
    preload("res://scripts/sets/roadster.gd").fit(bike)

static func _village(root: Node3D) -> void:
    preload("res://scripts/sets/town_silhouette.gd").build(root)
