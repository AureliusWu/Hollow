extends Node3D
## A walk-through shop in the street. The doors are negative space, never a
## transition trigger. In this local frame depth runs towards -Z (east).
const P = preload("res://scripts/sets/prop.gd")
const S = preload("res://scripts/sets/street_props.gd")
const C = preload("res://scripts/side_cases/catalog.gd")
const SEA := Color("385c58")
const MOSS := Color("757b67")
const BRICK := Color("735348")
const RAIN := Color("6da1a7")
var sign: Node3D
var rotor: Node3D
var streak: MeshInstance3D
var drops: Array[Node3D] = []
var marks: Array[Node3D] = []
var elapsed := 0.
var turn := 0.
var remaining := 0.
var swing := 0.
var reduced := false

static func shell(shelter: Node3D) -> void:
    shelter.name = "OpenRepairShop"
    for side in [-1.,1.]:
        P.box(shelter,Vector3(side*1.508,1.92,-1.76),Vector3(.153,3.84,3.47),MOSS,"plaster",true)
        P.box(shelter,Vector3(side*1.42,.62,-1.76),Vector3(.025,1.24,3.44),SEA,"plaster")
        for h in [.12,1.25,2.41]:
            P.box(shelter,Vector3(side*1.383,h,-1.76),Vector3(.074,.064,3.46),S.GRAIN)
        for z in [-.09,-3.39]:
            P.box(shelter,Vector3(side*1.185,1.21,z),Vector3(.535,2.42,.18),SEA,"plaster",true)
            P.box(shelter,Vector3(side*.936,1.21,z),Vector3(.091,2.42,.22),S.IRON,"steel")
    P.box(shelter,Vector3(0,3.115,-1.76),Vector3(2.882,1.45,3.47),Color("56493c"),"wood",true)
    for z in [-.10,-3.4]:
        P.box(shelter,Vector3(0,2.355,z),Vector3(2.94,.136,.21),S.GRAIN,"wood",true)
        P.box(shelter,Vector3(0,.015,z),Vector3(1.92,.03,.19),P.STEEL,"steel")
    for i in 5:
        P.box(shelter,Vector3(0,2.33+.095*i,.043),Vector3(2.715,.089,.095),S.IRON if i else SEA,"steel")
    for i in 7:
        P.box(shelter,Vector3(0,.012,-.305-.481*i),Vector3(2.85,.024,.472),Color("5c5d4f") if i%3 else Color("626456"),"concrete")
    for i in 4:
        P.box(shelter,Vector3(0,2.34,-.39-i*.876),Vector3(2.86,.104,.109),S.GRAIN)
    S.placard(shelter,"今日只取件，前后都通",Vector3(0,2.53,.144),0.,2.22,.164).name="OpenNotice"
    S.placard(shelter,"修理铺   /   通旧街",Vector3(0,2.61,-3.552),PI,2.07,.166)
    for side in [-1.,1.]:
        P.line(shelter,Vector3(side*1.133,.92,-3.578),Vector3(side*1.133,1.2,-3.578),.024,P.BRASS,"brass")
        for y in [.925,1.192]:
            P.line(shelter,Vector3(side*1.133,y,-3.49),Vector3(side*1.133,y,-3.59),.024,P.BRASS,"brass")
    P.light(shelter,Vector3(-.26,1.91,-1.21),Color("ffad58"),2.25,3.8)
    P.light(shelter,Vector3(-.35,2.18,-3.93),Color("ffca84"),1.65,3.17)

func install(world) -> void:
    reduced = world.reduced
    name = "Passage"
    world.add_child(self)
    _workbench()
    _back()
    _masonry()
    _trail()
    _roadster()
    set_process(not reduced)

func _workbench() -> void:
    var table := S.trestle(self,Vector3(9.755,.026,1.891),2.68,.931,.653)
    S.model(table,S.TOOLS,Vector3(.52,.935,.015))
    P.box(self,Vector3(9.74,1.54,1.639),Vector3(2.75,1.037,.068),S.GRAIN)
    for y in [1.11,1.42,1.87]:
        P.box(self,Vector3(9.74,y,1.693),Vector3(2.75,.058,.08),S.STRIP)
    for i in 5:
        var x := 10.045+i*.202
        var y := 1.828-.057*(i%3)
        P.line(self,Vector3(x,y,1.747),Vector3(x,y-.28,1.747),.022,P.STEEL)
        P.ring(self,Vector3(x,y-.32,1.747),.057,.014,P.STEEL).rotation.x=PI*.5
        P.cylinder(self,Vector3(x,y,1.728),.029,.125,P.BRASS).rotation.x=PI*.5
    P.text(self,Vector3(9.018,1.674,1.7),"旧件留底\n取件对联",.125,S.CHALK)
    for i in 4:
        P.ring(self,Vector3(10.24,.32+.066*i,1.941),.248,.036,Color("222823"),"bakelite")
    S.card(self,C.SPOTS["bike.order"][1],0.,"工单 014","吉 14  裂圈\n参照  邮 07").rotation.x=-.421
    S.card(self,C.SPOTS["seat.plan"][1],PI,"修窗记录","西 埠   7.14\n候 船 室",S.ENAMEL,1.16)
    # Front face z=4.285. The paper faces -Z and sits ahead of the board.
    P.box(self,Vector3(10.53,1.52,4.338),Vector3(.82,.859,.106),S.GRAIN)
    P.box(self,Vector3(8.88,1.585,4.341),Vector3(1.053,1.05,.086),S.ENAMEL)
    rotor = S.wheel(self, C.SPOTS["detail.spin"][1], PI, "试 转")
    streak=P.box(rotor,Vector3(0,.19,-.078),Vector3(.029,.345,.003),Color("ceb578"),"steel")
    P.text(self,Vector3(8.88,1.132,4.284),"备 圈  ·  可 试 转",.076,S.CHALK,PI)
    P.line(self,Vector3(9.47,2.357,1.938),Vector3(9.47,2.066,1.938),.015,S.IRON)
    S.model(self,S.SHADE,Vector3(9.47,2.086,1.938))
    P.luminous(P.globe(self,Vector3(9.47,1.937,1.938),Vector3(.11,.145,.11),P.IVORY,""),S.WARM,3.)
    # Secondary warm lamp lights both the hand tool silhouettes and the sheet.
    var remnant:=S.card(self,C.SPOTS["bike.tag"][1],PI*.5,"取 件 签","邮 07",S.ENAMEL,.91)
    for i in 3:
        var bite:=P.box(remnant,Vector3(.167+.014*i,-.201+.018*i,.015),Vector3(.165-.027*i,.065,.018),Color("315464"))
        bite.rotation.z=.568+.087*i
    P.cylinder(remnant,Vector3(-.169,.145,.026),.02,.014,P.BRASS).rotation.x=PI/2.
    P.line(remnant,Vector3(-.17,.142,.038),Vector3(-.213,.243,.029),.006,S.RED,"fabric")
    P.box(self,Vector3(11.553,1.45,4.106),Vector3(.14,.737,.566),Color("315464"))
    for i in 2:
        P.line(self,Vector3(11.68,1.26,4.08+i*.045),Vector3(11.67,1.02,4.04+i*.086),.01,S.RED,"fabric")

func _back() -> void:
    for z in [-.2,6.16]:
        P.box(self,Vector3(11.538,.57,z),Vector3(.073,1.14,3.163),SEA,"plaster")
        P.box(self,Vector3(11.556,2.88,z),Vector3(.11,.134,3.168),S.GRAIN)
        for i in 5:
            P.box(self,Vector3(11.565,.165+i*.193,z),Vector3(.032,.013,3.135),Color("293d37"),"concrete")
            for j in 3:
                P.box(self,Vector3(11.557,.257+i*.193,z-.92+j*.886+.217*(i%2)),Vector3(.03,.169,.48),BRICK if (j+i*2)%4==0 else Color("536655"),"concrete")
        P.line(self,Vector3(11.679,.24,z+.847),Vector3(11.679,3.576,z+.847),.061,S.IRON)
        P.line(self,Vector3(11.679,.24,z+.847),Vector3(11.892,.097,z+.847),.063,S.IRON)
        for y in [.54,1.823,3.331]:
            P.cylinder(self,Vector3(11.678,y,z+.847),.073,.076,P.BRASS)
    P.box(self,Vector3(11.887,3.315,3.003),Vector3(.926,.109,9.694),SEA,"steel").rotation.z=-.123
    P.line(self,Vector3(12.353,3.247,-1.86),Vector3(12.353,3.247,7.87),.061,S.IRON)
    # Drain and numbered turns, no false door at the closed end.
    P.line(self,Vector3(11.803,.36,7.87),Vector3(12.353,3.247,7.87),.079,S.IRON)
    P.line(self,Vector3(11.803,.36,7.87),Vector3(11.913,.282,8.163),.077,S.IRON)
    P.box(self,Vector3(11.916,.017,8.321),Vector3(.526,.024,.469),P.BLACK,"steel")
    for i in 7:
        P.box(self,Vector3(11.688+.075*i,.028,8.321),Vector3(.044,.02,.426),P.STEEL,"steel")
    P.box(self,Vector3(10.493,1.348,7.788),Vector3(1.476,1.064,.113),S.ENAMEL)
    P.box(self,Vector3(10.493,.866,7.939),Vector3(1.476,.065,.334),S.GRAIN)
    S.placard(self,"邮政所   借用架",Vector3(10.493,1.996,7.793),0.,1.413,.137)
    S.card(self,C.SPOTS["bike.loan"][1],0.,"周 转 簿","邮 07   前轮\n数 量  一只",S.RED,1.25)
    for x in [9.976,11.02]:
        P.box(self,Vector3(x,1.367,7.869),Vector3(.215,.409,.086),Color("a88e63"),"paper")
        P.box(self,Vector3(x,1.382,7.921),Vector3(.215,.023,.01),S.RED,"paper")
    P.light(self,Vector3(10.62,2.18,8.672),Color("ffd399"),1.23,2.75)
    sign=P.group(self,"PorcelainSign",Vector3(12.251,2.805,5.063))
    P.line(self,Vector3(11.508,2.864,5.063),Vector3(12.692,2.864,5.063),.029,S.IRON)
    for x in [-.162,.162]:
        P.line(sign,Vector3(x,.067,0),Vector3(x,-.244,0),.009,P.BRASS)
    P.box(sign,Vector3(0,-.763,0),Vector3(.455,1.173,.063),S.ENAMEL,"steel")
    for side in [-1,1]:
        P.luminous(P.box(sign,Vector3(0,-.763,side*.04),Vector3(.408,1.124,.029),P.IVORY,""),Color("ffe4ba"),.72)
        P.text(sign,Vector3(0,-.763,side*.06),"修\n车\n取\n件",.196,S.INK,0. if side>0 else PI)
    S.placard(self,"巷底  ·  北墙",Vector3(10.31,2.,-1.895),0.,1.685,.166)

func _trail() -> void:
    # Separate pairs of tread marks survive even when all motion is disabled.
    for i in 23:
        var t := float(i)/22.
        var p := Vector3(5.4+6.97*t,.027,9.38-.18*cos(t*7)-.69*pow(t,5))
        for d in [-1.,1.]:
            var stripe:=P.box(self,p+Vector3(0,0,d*.047),Vector3(.283,.007,.041),Color("333e38"),"concrete")
            stripe.rotation.y=.099*cos(t*6)+.33*pow(t,6)
        if i>7 and i%2:
            var mark := P.box(self,p+Vector3(0,.007,0),Vector3(.287,.003,.069),Color("566f6c"),"steel")
            marks.append(mark)
    for z in [8.37,7.91,7.44,6.95,6.55,6.12,5.72,5.3,4.88]:
        P.box(self,Vector3(12.506,.024,z),Vector3(.088,.01,.33),Color("34403b"),"concrete")
    for i in 4:
        drops.append(P.line(self,Vector3.ZERO,Vector3(0,.098,0),.008,RAIN,"steel"))
        drops[i].visible=not reduced
    S.placard(self,"前方取件   ·   沿墙进巷",Vector3(8.97,1.426,7.803),0.,1.417,.104)
    S.placard(self,"修 车 取 件",Vector3(7.03,2.54,7.79),-PI*.23,1.07,.154)
    P.line(self,Vector3(7.071,2.492,7.741),Vector3(8.17,2.735,7.524),.025,S.IRON)

func _roadster() -> void:
    var painted := P.group(self,"FrontFork",Vector3(-4.187,.938,7.871),PI/2+.06)
    P.box(painted,Vector3(0,0,0),Vector3(.194,.076,.046),S.RED,"steel").rotation.z=.56
    S.top_tube(painted,Vector3(-.271,.146,.005))
    P.cylinder(painted,Vector3(.202,-.335,.014),.059,.106,P.BRASS).rotation.x=PI/2
    P.text(painted,Vector3(.202,-.335,.077),"邮 07",.029,S.INK,0,false)

func spin() -> void:
    turn=rotor.rotation.z
    remaining=2.25
    if reduced:
        rotor.rotation.z=turn+PI
        remaining=0.

func _process(dt: float) -> void:
    elapsed+=dt
    if remaining>0.:
        remaining=maxf(remaining-dt,0.)
        rotor.rotation.z=turn+PI*(1.-pow(remaining/2.25,3.))
        streak.rotation.z=sin(remaining)*.12
    if fmod(elapsed,.04) > dt: return
    sign.rotation.x=.083*sin(elapsed*1.46)+.011*sin(elapsed*4.3)
    for i in drops.size():
        var t := fmod(elapsed*1.68+i*.23,1.)
        drops[i].position=Vector3(11.919,.283-.289*t*t,8.189+i*.013)
    for i in marks.size():
        marks[i].visible = fmod(elapsed*1.84+i*.248,3.84)<1.61

func _masonry() -> void:
    # One surface per plane for the grit, wet paving and staggered brickwork.
    var stone:=ShaderMaterial.new()
    stone.shader=preload("res://assets/shaders/alley.gdshader")
    stone.set_shader_parameter("mineral",preload("res://assets/surfaces/hs_flagstone_albedo.webp"))
    stone.set_shader_parameter("paving",true)
    var wall:=ShaderMaterial.new()
    wall.shader=stone.shader
    wall.set_shader_parameter("mineral",preload("res://assets/surfaces/hs_concrete_albedo.webp"))
    var group:=P.group(self,"EastMasonry",Vector3.ZERO)
    for span in [[Vector3(12.59,.002,2.93),Vector3(2.175,.021,15.24)],
            [Vector3(8.197,.002,9.216),Vector3(6.64,.021,2.847)]]:
        P.box(group,span[0],span[1],P.BLACK,"").material_override=stone
    for block in [[Vector3(13.665,.62,3.063),Vector3(.068,1.248,17.568)],
            [Vector3(13.665,2.32,3.063),Vector3(.032,2.142,17.568)],
            [Vector3(8.619,.694,10.585),Vector3(6.465,1.39,.071)],
            [Vector3(9.72,.468,7.774),Vector3(3.466,.927,.043)]]:
        P.box(group,block[0],block[1],P.BLACK,"").material_override=wall
    P.box(group,Vector3(13.584,1.268,3.09),Vector3(.137,.071,17.622),S.IRON,"concrete")
    P.box(group,Vector3(13.568,3.352,3.09),Vector3(.256,.108,17.627),S.IRON,"concrete")
    P.box(group,Vector3(13.541,1.465,2.943),Vector3(.147,2.442,3.597),Color("827b65"),"concrete")
    preload("res://scripts/sets/print.gd").hang(group,preload("res://assets/atelier/street/mural.png"),Vector3(13.46,1.476,2.943),Vector2(3.50,2.333),-PI/2.,.15)
    S.placard(group,"南口  ·  邮政借用架  →",Vector3(13.404,2.838,2.943),-PI*.5,2.617,.196)
    S.placard(group,"←  修车取件",Vector3(13.464,1.721,9.26),-PI*.5,1.944,.236)
    S.placard(group,"东 巷    三 号",Vector3(13.502,2.48,9.23),-PI*.5,1.475,.146)
    var garden:=preload("res://scripts/sets/courtyard.gd")
    for z in [-2.57,.971,1.20,4.767,5.04,5.51,7.14,10.932]:
        garden.trail(group,Vector3(13.427,3.423,z),-PI/2.,.72+absf(sin(z))*.488)
    for j in 3:
        var z:=5.31+float(j)*1.327
        P.box(group,Vector3(13.486,1.848,z),Vector3(.137,.89,1.115),S.GRAIN)
        P.box(group,Vector3(13.39,1.848,z),Vector3(.064,.772,.999),S.IRON,"steel")
        for i in 4:
            P.box(group,Vector3(13.32,1.565+i*.187,z),Vector3(.121,.088,1.026),SEA,"wood").rotation.z=-.31
    P.box(group,Vector3(13.497,.053,3.01),Vector3(.174,.112,17.42),Color("496057"),"concrete")
    P.box(group,Vector3(13.297,.015,3.42),Vector3(.169,.007,15.716),Color("243c3d"),"steel")
    # Batch the drain grate, conduit saddles and school plinths at their real positions.
    var slots: Array=[]
    for i in 117:
        slots.append(Transform3D(Basis(),Vector3(13.291,.027,10.41-i*.117)))
    preload("res://scripts/sets/static_rows.gd").draw(group,"DrainGrate",P.block(Vector3(.166,.018,.051)),P.Finish.get_finish("steel",S.IRON),slots)
    for x in [5.536,7.432,9.629,11.624]:
        P.box(group,Vector3(x,1.66,10.531),Vector3(.185,3.33,.155),Color("666351"),"concrete")
    P.box(group,Vector3(8.612,1.381,10.51),Vector3(6.465,.133,.163),SEA)
    P.box(group,Vector3(8.612,2.799,10.492),Vector3(6.463,.112,.151),S.GRAIN)
    for x in [6.459,8.528,10.568]:
        var pane:=P.group(group,"",Vector3(x,2.07,10.515),PI)
        P.box(pane,Vector3.ZERO,Vector3(1.581,1.055,.113),S.GRAIN)
        P.box(pane,Vector3(0,0,.061),Vector3(1.437,.947,.038),Color("476060"),"glass")
        for i in 5: P.box(pane,Vector3(-.61+i*.305,0,.114),Vector3(.041,.933,.051),S.IRON,"steel")
        P.box(pane,Vector3(0,.193,.123),Vector3(1.491,.063,.064),S.IRON)
        garden.trail(group,Vector3(x+.66,2.773,10.315),PI,.8)
    P.light(group,Vector3(12.69,2.402,8.929),Color("9acacf"),1.87,5.011)
    P.light(group,Vector3(12.7,2.31,4.67),Color("96b4c5"),1.09,4.8)
    P.light(group,Vector3(8.87,2.336,9.438),Color("abc8c0"),1.23,4.52)
    for z in [1.61,5.614,9.555]:
        P.line(group,Vector3(11.412,3.296,z),Vector3(13.623,3.342,z+.471),.012,P.BLACK)
    # Close both empty service strips with real walls. Sight, the collision
    # hull, the map and the drain all end on the same side of the masonry.
    _end_wall(group,wall,true)
    _end_wall(group,wall,false)

func _end_wall(parent: Node3D, wall: ShaderMaterial, south: bool) -> void:
    var curb:=P.group(parent,"SchoolReturn" if south else "StudioReturn",
            Vector3(12.56,0.,10.654 if south else -.021),PI if south else 0.)
    P.box(curb,Vector3(0,1.668,0),Vector3(2.26,3.336,.234),P.BLACK,"",true).material_override=wall
    for h in [.108,1.078,3.324]:
        P.box(curb,Vector3(0,h,.091),Vector3(2.279,.113,.252),SEA if h<2. else S.IRON,"concrete")
    P.box(curb,Vector3(0,2.47,.13),Vector3(1.629,.824,.094),S.GRAIN)
    P.box(curb,Vector3(0,2.47,.186),Vector3(1.548,.748,.034),Color("243539"),"steel")
    for i in 5:
        var blade:=P.box(curb,Vector3(0,2.181+i*.144,.229),Vector3(1.489,.089,.078),SEA,"wood")
        blade.rotation.x=.37
    for x in [-.514,0.,.514]:
        P.box(curb,Vector3(x,2.47,.277),Vector3(.034,.738,.033),S.IRON,"steel")
    var words:="沿校墙   旧街 →" if south else "东巷北墙    此路不通"
    S.placard(curb,words,Vector3(0,1.637,.163),0.,1.627,.184 if south else .144)
    for x in [-.74,.74]:
        P.cylinder(curb,Vector3(x,1.637,.218),.022,.018,P.BRASS).rotation.x=PI*.5
    var garden:=preload("res://scripts/sets/courtyard.gd")
    garden.trail(curb,Vector3(-.934,3.373,.289),0.,1.137)
    garden.trail(curb,Vector3(.81,3.373,.287),0.,.594)
    if south:
        P.box(curb,Vector3(0,1.997,.274),Vector3(.753,.095,.314),S.IRON,"steel")
        P.luminous(P.box(curb,Vector3(0,1.931,.317),Vector3(.541,.06,.115),P.IVORY,""),Color("ffd69c"),1.37)
        P.light(curb,Vector3(0,1.862,.55),Color("ffc379"),.899,2.037)
    else:
        P.line(curb,Vector3(.82,.088,.179),Vector3(.82,1.107,.179),.043,S.IRON)
        P.line(curb,Vector3(-1.16,.543,.211),Vector3(.826,.543,.211),.046,S.IRON)
        P.light(curb,Vector3(-.143,2.19,1.382),Color("aacfd6"),1.053,3.51)
