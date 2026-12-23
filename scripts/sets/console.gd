extends RefCounted
## Brasswork and practicals seen beside Chen, in metres, facing local +Z.
const P = preload("res://scripts/sets/prop.gd")
const Glass = preload("res://scripts/sets/glazing.gd")
const OAK := Color("754736")
const RUST := Color("944321")
const COPPER := Color("ce8550")
const DARK := Color("302319")
const PATINA := Color("486463")

static func finish(parent: Node3D, night: bool, still: bool, quality: int) -> void:
    var set := P.group(parent,"BroadcastWorkshop",Vector3.ZERO)
    window(set,Vector3(5.68,2.24,.67),-PI/2,night,still)
    lamp(set,Vector3(2.731,1.005,-2.42),.045,quality)
    _service_door(set)
    _rack(set)
    _desktop(set)
    # Cool bounce from the wet street. Keep room for the key light on his face.
    P.light(set,Vector3(5.43,2.45,.29),Color("7bc6e6"),1.25,4.05).light_specular=.25
    P.light(set,Vector3(2.19,2.16,.98),Color("ffd19c"),.33,2.6).light_specular=.20

static func _service_door(parent:Node3D)->void:
    # The old knob and collision remain in the room set. From close up, the
    # overhead exit sign is out of frame. Keep a name plate at eye level too.
    var door:=P.group(parent,"PaddedDoor",Vector3(-2.8,0.,5.696),PI)
    var trim:=Color("604930")
    var felt:=Color("33574b")
    for level in [.586,1.626]:
        P.box(door,Vector3(0.,level,.009),Vector3(1.149,.928,.039),trim,"wood")
        P.box(door,Vector3(0.,level,.038),Vector3(1.074,.845,.034),felt,"fabric")
        for h in [-1.,1.]:
            P.box(door,Vector3(0.,level+h*.429,.052),Vector3(1.104,.024,.039),OAK)
            P.box(door,Vector3(h*.54,level,.052),Vector3(.024,.886,.039),OAK)
        for i in 3:
            for j in 2:
                var pos:=Vector3((i-1)*.343,level+(j-.5)*.507,.055)
                P.globe(door,pos,Vector3(.028,.028,.012),COPPER,"brass",10)
    var sign:=P.group(door,"BackToTown",Vector3(0.,1.645,.077))
    P.box(sign,Vector3.ZERO,Vector3(.831,.29,.044),P.BRASS,"brass")
    P.box(sign,Vector3(0.,0.,.025),Vector3(.81,.27,.015),Color("204943"),"steel")
    P.text(sign,Vector3(0.,.033,.041),"返 回 旧 街",.104,P.IVORY)
    P.text(sign,Vector3(0.,-.081,.042),"请 随 手 关 门",.043,Color("d8c697"),0.,false)
    for side in [-1.,1.]:
        P.globe(sign,Vector3(side*.361,.001,.037),Vector3(.023,.023,.014),P.BRASS,"brass",10)
    P.box(door,Vector3(-.68,1.,.038),Vector3(.119,.252,.052),COPPER,"brass")
    P.line(door,Vector3(-.68,.939,.067),Vector3(-.68,.939,.082),.014,DARK)
    P.box(door,Vector3(0.,.087,.049),Vector3(1.51,.124,.033),trim,"steel")
    for y in [.32,1.13,1.97]:
        P.cylinder(door,Vector3(.778,y,.067),.026,.138,COPPER,"brass")
    P.light(door,Vector3(.04,2.,.75),Color("f5c680"),.55,1.93).light_specular=.15

static func window(root: Node3D, pos: Vector3, yaw: float, night: bool, still: bool) -> void:
    var frame := P.group(root,"ServiceWindow",pos,yaw)
    Glass.pane(frame,Vector3(0,0,.013),Vector2(3.42,1.87),0,night,still,.46)
    for x in [-1.735,-.57,.57,1.735]:
        P.box(frame,Vector3(x,0,.074),Vector3(.096,2.02,.098),OAK)
        P.box(frame,Vector3(x,0,.131),Vector3(.066,1.893,.024),PATINA,"steel")
    for y in [-.96,.39,.96]:
        P.box(frame,Vector3(0,y,.072),Vector3(3.54,.071,.12),OAK)
        P.box(frame,Vector3(0,y-.035,.128),Vector3(3.54,.019,.018),P.BRASS,"brass")
    for x in [-1.13,0.,1.13]:
        P.box(frame,Vector3(x,-.268,.058),Vector3(.034,1.39,.051),OAK)
        for s in [-1,1]:
            P.box(frame,Vector3(x+s*.25,.66,.058),Vector3(.028,.50,.051),OAK)
    P.box(frame,Vector3(0,-.991,.102),Vector3(3.78,.095,.39),Color("97704d"))
    # A rolled bamboo blind with unevenly hanging draw cords.
    for i in 9:
        var y := .97-.032*i
        P.line(frame,Vector3(-1.83,y,.203),Vector3(1.82,y-.064,.20),.017,Color("837351") if i%3 else OAK,"wood",-1,8)
    for x in [-1.56,1.52]:
        P.line(frame,Vector3(x,.616,.222),Vector3(x,1.037,.22),.012,P.IVORY,"fabric")
    P.line(frame,Vector3(1.53,.91,.24),Vector3(1.56,-.12,.246),.006,P.IVORY,"fabric")
    P.globe(frame,Vector3(1.56,-.14,.246),Vector3(.037,.069,.037),RUST)
    for i in 4:
        P.box(frame,Vector3(-1.18,-.915+.054*i,.149),Vector3(.428,.046,.24),P.IVORY if i%2 else RUST,"paper").rotation.y=.041*i
    P.cylinder(frame,Vector3(-.60,-.81,.12),.094,.263,P.IVORY,"bakelite")
    P.cylinder(frame,Vector3(-.60,-.669,.12),.102,.021,P.RED,"bakelite")
    P.ring(frame,Vector3(-.70,-.81,.12),.064,.014,P.IVORY,"bakelite").rotation.x=PI/2
    P.text(frame,Vector3(-.60,-.82,.219),"茶",.074,P.RED)

static func lamp(parent: Node3D, at: Vector3, yaw: float, quality: int) -> void:
    var prop := P.group(parent,"WorkshopLamp",at,yaw)
    var hinge := Vector3(.228,.567,-.043)
    var tip := Vector3(-.465,1.368,.423)
    P.cylinder(prop,Vector3(0,.039,0),.154,.071,PATINA,"steel",.12,32)
    P.ring(prop,Vector3(0,.023,0),.144,.010,COPPER,"brass")
    P.cylinder(prop,Vector3(0,.096,0),.044,.086,P.BLACK,"bakelite")
    for shift in [-.024,.024]:
        var d := Vector3(shift,0,0)
        P.line(prop,Vector3.UP*.117+d,hinge+d,.012,PATINA)
        P.line(prop,hinge+d,tip+d,.012,PATINA)
    for joint: Vector3 in [hinge,tip,Vector3.UP*.124]:
        P.line(prop,joint-Vector3.BACK*.032,joint+Vector3.BACK*.032,.049,RUST,"brass",-1,22)
        P.line(prop,joint+Vector3.BACK*.031,joint+Vector3.BACK*.046,.022,P.BRASS)
    var shade := P.group(prop,"",tip+Vector3(.064,-.138,.087))
    shade.rotation=Vector3(-.52,0,.39)
    P.cylinder(shade,Vector3(0,.11,0),.063,.16,PATINA,"bakelite")
    P.cylinder(shade,Vector3(0,.04,0),.142,.14,RUST,"steel",.066,36)
    P.cylinder(shade,Vector3(0,-.069,0),.211,.098,RUST,"steel",.132,36)
    for j in 3:
        P.ring(shade,Vector3(0,.085-.041*j,0),.082+.022*j,.007,COPPER,"brass")
    P.ring(shade,Vector3(0,-.119,0),.213,.012,COPPER,"brass")
    P.luminous(P.cylinder(shade,Vector3(0,-.124,0),.199,.006,P.IVORY,"",-1,32),Color("ff9d44"),1.1)
    P.luminous(P.globe(shade,Vector3(0,-.138,0),Vector3(.127,.114,.127),P.IVORY,""),Color("ffdb81"),3.7)
    var practical := P.light(shade,Vector3(0,-.30,0),Color("ffac54"),1.32,3.32)
    practical.light_specular=.48
    if quality>0:
        # A separate tube for the return spring. Keep its pitch constant.
        var start := Vector3(.002,.198,.029)
        for i in range(1,49):
            var next := Vector3(.002+.014*sin(i*1.57),.198+i*.0052,.029+.014*cos(i*1.57))
            P.line(prop,start,next,.0028,P.BRASS,"brass",-1,5)
            start=next
        P.line(prop,start,hinge,.004,P.BRASS)

static func microphone(root: Node3D, at: Vector3) -> void:
    var base := P.group(root,"Talkback",at,-.29)
    P.cylinder(base,Vector3.UP*.022,.126,.044,P.BLACK,"bakelite",.118,36)
    P.cylinder(base,Vector3.UP*.057,.112,.027,PATINA,"steel",.057)
    P.ring(base,Vector3.UP*.026,.122,.005,COPPER,"brass")
    P.line(base,Vector3.UP*.058,Vector3.UP*.38,.018,P.STEEL)
    P.line(base,Vector3.UP*.126,Vector3.UP*.234,.028,DARK,"bakelite")
    for y in [.116,.239,.362]:
        P.cylinder(base,Vector3.UP*y,.032,.017,P.BRASS)
    var capsule := P.group(base,"Capsule",Vector3.UP*.506)
    capsule.rotation.x=-.19
    var alloy := Color("b29468")
    P.globe(capsule,Vector3.ZERO,Vector3(.184,.287,.16),DARK,"bakelite")
    for k in range(-5,6):
        var y := k*.0228
        var r := .098*sqrt(1.-pow(y/.145,2))
        P.ring(capsule,Vector3(0,y,0),r,.0079,alloy,"brass").scale.z=.875
    for s in [-1,1]:
        P.box(capsule,Vector3(s*.008,0,.088),Vector3(.012,.239,.012),alloy,"brass")
        P.line(base,Vector3.UP*.343,Vector3(.118*s,.396,0),.013,alloy)
        P.line(base,Vector3(.118*s,.396,0),Vector3(.118*s,.514,0),.013,alloy)
        P.line(base,Vector3(.084*s,.511,0),Vector3(.138*s,.511,0),.025,P.STEEL)
    P.box(capsule,Vector3(0,-.038,.093),Vector3(.055,.031,.007),P.BLACK,"bakelite")
    P.text(capsule,Vector3(0,-.038,.098),"怀声",.018,P.BRASS)
    var prev := Vector3(0,.366,-.043)
    for i in range(1,17):
        var t := i/16.
        var point := Vector3(.12*sin(t*TAU),.366-.35*t,-.043-.139*t)
        P.line(base,prev,point,.009,DARK,"bakelite")
        prev=point

static func _rack(root: Node3D) -> void:
    # Vents and a recessed brass tag. The notice on the wall remains reachable.
    for x in [3.903,5.13]:
        P.box(root,Vector3(x,1.23,-2.651),Vector3(.067,2.46,.14),OAK)
    for i in 7:
        P.box(root,Vector3(4.52,.10+.041*i,-2.692),Vector3(1.06,.021,.068),P.BLACK,"bakelite")
    for i in 4:
        P.box(root,Vector3(4.51,.432+.49*i,-2.64),Vector3(1.18,.021,.057),P.BRASS,"brass")
    P.line(root,Vector3(4.52,2.42,-2.81),Vector3(4.52,2.76,-2.81),.048,P.STEEL)

static func _desktop(root: Node3D) -> void:
    var desk := P.group(root,"Brasswork",Vector3(0,0,-1.716))
    P.box(desk,Vector3(0,.877,-.073),Vector3(5.76,.113,.085),OAK)
    for x in [-2.69,-1.24,0,1.24,2.69]:
        P.line(desk,Vector3(x,.88,-.038),Vector3(x,.88,-.025),.018,P.BRASS,"brass")
    for x in [-2.69,2.69]:
        P.box(desk,Vector3(x,.116,-.369),Vector3(.191,.105,.642),P.BRASS,"brass")
    var slab := P.group(root,"Power",Vector3(1.86,1.90,-2.276))
    P.box(slab,Vector3.ZERO,Vector3(1.397,.079,.033),PATINA,"steel")
    P.text(slab,Vector3(.0,.003,.024),"怀声   ·   双盘录放机      HS-2",.033,P.IVORY)
    for x in [-.655,.655]:
        P.line(slab,Vector3(x,0,.01),Vector3(x,0,.023),.015,P.BRASS)
