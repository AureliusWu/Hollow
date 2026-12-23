extends RefCounted
## The third bay in the arcade was already a post office. Open the original
## doorway and keep the other shutters, the telegraph pole and old saves in place.
const P = preload("res://scripts/sets/prop.gd")
const Hardware = preload("res://scripts/sets/line_hardware.gd")
const Console = preload("res://scripts/sets/console.gd")
const L = preload("res://scripts/landmarks.gd")
const Fan = preload("res://scripts/sets/ceiling_fan.gd")
const Plant = preload("res://scripts/sets/greenery.gd")
const INK := Color("262520")
const OLD := Color("68402a")
const OCHRE := Color("bc8553")
const GLAZE := Color("286760")
const SEA := Color("345756")
const LEAF := Color("295043")
const RED := Color("9d3827")
const PAINTED_PLASTER = preload("res://assets/surfaces/post_wainscot_albedo.webp")
static var wainscot: StandardMaterial3D
const BRICK := Color("d6c190")

static func facade(parent: Node3D,found: Dictionary) -> void:
    var door := P.group(parent,"PostEntrance",Vector3(8.015,0,L.POST_DOOR.z),-PI/2)
    _door(door,false)
    var sign := P.group(door,"",Vector3(-1.201,2.28,.72),PI/2)
    Hardware.enamel(sign,Vector3.ZERO,Vector3(.58,1.67,.173),LEAF)
    for s in [-1.,1.]:
        P.luminous(P.box(sign,Vector3(0,0,.09*s),Vector3(.496,1.57,.018),P.IVORY,""),Color("ffc77d"),.88)
        P.text(sign,Vector3(0,0,.111*s),"线\n务\n间",.317,SEA,PI if s<0 else 0.)
        P.line(sign,Vector3(.0,.432*s,0),Vector3(.61,.432*s,0),.034,P.STEEL)
    P.light(door,Vector3(-.86,2.54,1.223),Color("ffce88"),1.32,4.56)
    # A public posting box, on the outer return, away from the door line.
    var bin := P.group(door,"Postbox",Vector3(1.142,.019,.65))
    P.cylinder(bin,Vector3.UP*.56,.248,1.12,LEAF,"steel",-1,32)
    P.cylinder(bin,Vector3.UP*1.173,.291,.119,GLAZE,"steel",.204,36)
    P.globe(bin,Vector3.UP*1.225,Vector3(.423,.157,.423),GLAZE,"steel")
    for y in [.078,.775,1.097]:
        P.ring(bin,Vector3.UP*y,.248,.013,P.BRASS,"brass")
    P.box(bin,Vector3(0,.963,.222),Vector3(.334,.075,.05),INK,"bakelite")
    P.text(bin,Vector3(0,.588,.268),"邮 政",.09,P.IVORY)
    P.solid(bin,Vector3.UP*.623,Vector3(.5,1.273,.5))
    if found.has("wire_patch"):
        P.luminous(P.globe(door,Vector3(.83,2.165,.264),Vector3.ONE*.103,GLAZE,""),Color("97dba9"),1.8)

static func tag(parent: Node3D) -> void:
    var entry := P.group(parent,"BrassTag",Vector3(4.316,1.344,16.657),-PI/2)
    entry.rotation.z=.087
    P.line(entry,Vector3(0,.041,0),Vector3(0,.236,-.07),.007,RED,"fabric")
    P.box(entry,Vector3.ZERO,Vector3(.139,.106,.014),P.BRASS,"brass")
    for i in 3:
        P.box(entry,Vector3(.0 if i==2 else -.023,.021-i*.023,.009),
            Vector3(.088 if i==2 else .041,.007,.003),INK,"bakelite")
    P.globe(entry,Vector3(-.055,.041,.009),Vector3.ONE*.018,BRICK,"brass")

static func _door(parent: Node3D,inside: bool) -> void:
    Hardware.enamel(parent,Vector3(0,1.29,.072),Vector3(2.313,2.58,.142),SEA)
    for s in [-1.,1.]:
        var x: float=s*.51
        P.box(parent,Vector3(x,1.202,.169),Vector3(.968,2.376,.08),OLD)
        for j in 4:
            var pane := P.box(parent,Vector3(x+(j%2-.5)*.412,1.425+.49*(j/2),.212),Vector3(.373,.451,.018),SEA,"")
            P.luminous(pane,Color("427c82") if inside else Color("bc9153"),.32)
        Hardware.enamel(parent,Vector3(x,.637,.218),Vector3(.826,.893,.025),SEA)
        for i in 5:
            P.box(parent,Vector3(x,.441+i*.073,.242),Vector3(.602,.032,.028),INK,"steel")
        P.line(parent,Vector3(s*.136,.91,.28),Vector3(s*.136,1.28,.28),.022,P.BRASS)
        for y in [.91,1.28]:
            P.line(parent,Vector3(s*.136,y,.211),Vector3(s*.136,y,.28),.023,P.BRASS)
    P.box(parent,Vector3(0,1.66,.245),Vector3(1.176,.331,.026),RED)
    P.text(parent,Vector3(0,1.66,.262),"返 回 旧 街" if inside else "邮 政   ·   线 务",.146,P.IVORY)

static func build(parent: Node3D,found: Dictionary,night: bool,still: bool,quality: int) -> Node3D:
    var room := P.group(parent,"PostOffice",Vector3.ZERO)
    _shell(room,night,still)
    _benches(room,quality)
    _mail(room)
    _wires(room)
    P.wall_clock(room,Vector3(3.398,2.753,-4.579),16,10,.358)
    Fan.new().mount(room,Vector3(.28,2.967,.931),.49,2.84,still)
    Plant.planter(room,Vector3(-4.141,.033,3.976),.93,346)
    Plant.planter(room,Vector3(4.207,1.289,1.094),.56,472)
    var rig := Hardware.new()
    rig.mount(room,found,still)
    P.pendant(room,Vector3(0,2.703,-1.666),.812,Color("ffba67"),2.63,quality>0)
    P.light(room,Vector3(3.937,2.323,1.721),Color("8accde"),2.08,6.74).light_specular=.28
    P.light(room,Vector3(-.87,2.665,2.81),Color("89a997"),1.243,6.39)
    return rig

static func _shell(room: Node3D, night: bool, still: bool) -> void:
    P.box(room,Vector3(0,-.128,0),Vector3(9.641,.264,10.),INK,"concrete",true)
    if not wainscot:
        wainscot = StandardMaterial3D.new()
        wainscot.albedo_texture = PAINTED_PLASTER
        wainscot.roughness = .86
        wainscot.metallic_specular = .22
        wainscot.uv1_triplanar = true
        wainscot.uv1_world_triplanar = true
        wainscot.uv1_scale = Vector3.ONE * .82
        wainscot.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    for j in 18:
        var shade := Color("756247").lerp(Color("3f332b"),.43+.43*sin(j*4.265))
        P.box(room,Vector3(j*.52-4.42,.014,0),Vector3(.507,.026,9.674),shade)
    for s in [-1.,1.]:
        var frame := P.group(room,"",Vector3(0,0,4.92*s),PI if s>0 else 0.)
        var side := P.group(room,"",Vector3(4.789*s,0,0),-s*PI/2)
        for wall in [frame,side]:
            P.box(wall,Vector3(0,1.726,0),Vector3(9.81,3.533,.232),Color("9d9072"),"plaster",true)
            P.box(wall,Vector3(0,.622,.128),Vector3(9.671,1.255,.084),Color.WHITE,"").material_override = wainscot
            for y in [.104,1.212,3.271]:
                P.box(wall,Vector3(0,y,.18),Vector3(9.484,.104,.097),OLD)
        Console.window(room,Vector3(4.546*s,2.245,.924),-s*PI/2,night,still)
    P.box(room,Vector3(0,3.521,0),Vector3(9.716,.127,9.716),Color("4b5c53"),"concrete")
    for z in [-4.,-2.,0.,2.,4.]:
        P.box(room,Vector3(0,3.381,z),Vector3(9.611,.162,.132),OLD)
    var door := P.group(room,"Return",Vector3(0,0,4.796),PI)
    _door(door,true)
    # A worn runner crosses each actual approach to the three apparatus.
    P.box(room,Vector3(0,.032,1.02),Vector3(2.146,.01,6.157),Color("344d4e"),"fabric")
    for x in [-1.,1.]:
        for i in 3:
            P.box(room,Vector3(x*(1.03-i*.035),.039,1.02),Vector3(.015,.002,6.15),OCHRE,"fabric")

static func _benches(root: Node3D,quality: int) -> void:
    for i in 3:
        var at: Vector3=[Vector3(-2.697,0,-.996),Vector3(0,0,-2.831),Vector3(2.686,0,-1.00)][i]
        var table := P.group(root,["SortingDesk","LineDesk","TestBench"][i],at,[.245,0.,-.255][i])
        var width := 2.65 if i==1 else 2.075
        var depth := 1.283 if i==1 else 1.31
        P.solid(table,Vector3(0,.465,0),Vector3(width,.938,depth))
        P.box(table,Vector3(0,.893,0),Vector3(width,.109,depth),OCHRE)
        P.box(table,Vector3(0,.769,0),Vector3(width-.104,.197,depth-.091),OLD)
        P.box(table,Vector3(0,.951,0),Vector3(width-.08,.007,depth-.14),LEAF,"fabric")
        for s in [-1.,1.]:
            var x: float = (width*.5-.21)*s
            P.box(table,Vector3(x,.374,0),Vector3(.35,.716,depth-.21),OLD)
            for j in 3:
                var pos := Vector3(x,.204+.201*j,(depth-.195)*.5)
                P.box(table,pos,Vector3(.31,.181,.046),Color("895635"))
                P.box(table,pos+Vector3.BACK*.033,Vector3(.112,.026,.027),P.BRASS,"brass")
        P.box(table,Vector3(0,.769,depth/2),Vector3(.947,.176,.032),INK)
        var wording: String=["01    试 线 单","03   回 铃 试 验 台","02   打 孔 机"][i]
        P.text(table,Vector3(0,.77,depth/2+.025),wording,.091,P.IVORY)
        if i!=1:
            var s := -1 if i==0 else 1
            Console.lamp(table,Vector3(s*.704,.955,-.297),.29 if i==2 else PI,quality)
            P.light(table,Vector3(-.14,.9,.983),Color("ffa962"),.28,1.911)
            for j in 3:
                Hardware.spool(table,Vector3(s*(.46+.209*j),.963,.394),[P.BRASS,RED,Hardware.COPPER][j])
        else:
            for s in [-1.,1.]:
                Hardware.spool(table,Vector3(s*1.20,.952,-.057),Hardware.COPPER)
        if i==0:
            for j in 6:
                var bundle := P.group(table,"",Vector3(-.297,.982+j*.037,.15),.19*sin(1.72*j))
                P.box(bundle,Vector3.ZERO,Vector3(.321,.035,.232),P.IVORY if j%2 else OCHRE,"paper")
                P.box(bundle,Vector3.ZERO,Vector3(.013,.041,.235),RED,"fabric")
    # The only inter-room door is behind the player.
    P.light(root,Vector3(.34,2.79,3.71),Color("ffc286"),1.02,3.85)

static func _mail(room: Node3D) -> void:
    for s in [-1.,1.]:
        var unit := P.group(room,"",Vector3(s*2.82,0,-4.389))
        P.box(unit,Vector3(0,.931,0),Vector3(2.327,1.825,.61),OLD,"wood",true)
        P.box(unit,Vector3(0,1.087,.318),Vector3(2.234,1.437,.022),INK)
        for i in 6:
            P.box(unit,Vector3(0,.38+i*.282,.361),Vector3(2.273,.032,.128),OCHRE)
        for j in 6:
            P.box(unit,Vector3(-1.114+.444*j,1.108,.359),Vector3(.034,1.471,.122),OLD)
            if j==5:
                break
            for k in 5:
                var t := sin(j*54+k*23+s)
                if t<-.63:
                    continue
                var h := .119+.073*t
                var at := Vector3(-.893+.444*j,.394+k*.282+h*.5,.368)
                P.box(unit,at,Vector3(.366,h,.111),BRICK if t<.44 else OCHRE,"paper")
                P.box(unit,at+Vector3.BACK*.059,Vector3(.018,h,.012),RED if j%2 else SEA,"fabric")
        P.box(unit,Vector3(0,.173,.35),Vector3(2.182,.227,.036),LEAF)
        P.text(unit,Vector3(0,.184,.379),"东 岸    /    挂 号 信" if s<0 else "西 埠    /    平 信",.107,P.IVORY)
    var sign := P.group(room,"Company",Vector3(0,2.789,-4.631))
    P.box(sign,Vector3.ZERO,Vector3(3.425,.612,.13),LEAF)
    P.text(sign,Vector3(0,0,.077),"怀 声 邮 政 所    ·    线 务 间",.211,BRICK)
    P.light(sign,Vector3(0,.211,.789),Color("ffca84"),.64,3.76)
    P.wall_clock(room,Vector3(-2.633,2.537,4.556),43,8,.298,PI)

static func leave_receipt(root: Node3D,shop: bool) -> void:
    var copy := P.group(root,"LeftReceipt",Vector3(-1.043,1.155,-1.805) if shop else Vector3(2.652,1.016,-1.953),.147)
    P.box(copy,Vector3.ZERO,Vector3(.35,.016,.229),BRICK,"paper")
    for j in 4:
        P.box(copy,Vector3(0,.009,-.068+j*.041),Vector3(.30,.002,.003),SEA,"paper")
    P.ring(copy,Vector3(.103,.011,.037),.045,.002,RED,"paper")
    P.text(copy,Vector3(0,.014,-.032),"靠岸后，捎句话" if shop else "值班员    陈",.035,INK).rotation.x=-PI*.5
    if shop:
        P.box(copy,Vector3(0,-.29,.19),Vector3(.658,.158,.026),BRICK,"paper")
        P.text(copy,Vector3(0,-.29,.209),"靠 岸 后， 捎 句 话",.061,RED)
        P.cylinder(copy,Vector3(.544,.121,-.46),.084,.236,P.IVORY,"steel")
        P.ring(copy,Vector3(.544,.241,-.46),.083,.009,SEA,"bakelite")
        P.ring(copy,Vector3(.646,.133,-.46),.046,.009,P.IVORY,"bakelite").rotation.x=PI*.5
        P.light(copy,Vector3(.2,.7,.1),Color("ffc772"),.47,1.51)
    else:
        P.line(copy,Vector3(-.129,.024,.013),Vector3(.11,.024,.094),.011,INK,"bakelite")

static func _wires(room: Node3D) -> void:
    for i in 7:
        var coil := P.group(room,"",Vector3(4.529,1.986,-3.996+i*.43),-PI/2)
        P.line(coil,Vector3.ZERO,Vector3.BACK*.211,.027,P.STEEL)
        for j in 4:
            P.ring(coil,Vector3(0,-.186,.054+.038*j),.166+.009*j,.017,INK if i%3 else RED,"bakelite").rotation.x=PI/2
        P.line(coil,Vector3(.188,-.245,.116),Vector3(.19,-.86+sin(i*2.9)*.185,.135),.012,INK,"bakelite")
    for s in [-1.,1.]:
        var y: float=2.35+s*.051
        P.line(room,Vector3(s*.842,1.3,-3.061),Vector3(s*.842,y,-4.54),.026,INK,"bakelite")
        P.line(room,Vector3(s*.842,y,-4.54),Vector3(s*4.61,y,-4.54),.026,INK,"bakelite")
