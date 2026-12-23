extends Node3D
## Post-office training equipment. Its cables, control lever and pilot lamps can
## be updated while a player works. It never energises the outdoor telephone.
const P = preload("res://scripts/sets/prop.gd")
const L = preload("res://scripts/landmarks.gd")
const Grip = preload("res://scripts/sets/line_grip.gd")
const C = preload("res://scripts/lines/circuit.gd")
const PAINT = preload("res://assets/shaders/enamel.gdshader")
const PANEL_ENAMEL = preload("res://assets/surfaces/hs_enamel_albedo.webp")
const JADE := Color("245655")
const GREEN := Color("3f7770")
const DARK := Color("232a29")
const RUST := Color("933628")
const COPPER := Color("b9793d")
const WOOD := Color("653f2d")
const PATCH := [Color("d2452a"),Color("df9f35"),Color("308e82")]
static var finishes := {}
var still := false
var pilot: Array[MeshInstance3D]=[]
var needles: Array[Node3D]=[]
var meter_motion: Tween
var drawn_links: Array=[]
var drawn_confirmed := false
var cords: Node3D
var lever: Node3D
var stamp: Node3D
var arm: Tween
var receipt: Node3D
var sockets := [Vector3(-.64,.15,.055),Vector3(-.64,-.048,.055),Vector3(-.64,-.246,.055),
                Vector3(.64,.15,.055),Vector3(.64,-.048,.055),Vector3(.64,-.246,.055)]

static func enamel(parent: Node3D, pos: Vector3, size: Vector3, tint: Color) -> MeshInstance3D:
    var mesh := P.box(parent,pos,size,tint,"")
    var key := str(size)+tint.to_html()
    if not finishes.has(key):
        var shader := ShaderMaterial.new()
        shader.shader=PAINT
        shader.set_shader_parameter("tone",tint)
        shader.set_shader_parameter("half_size",size*.5)
        shader.set_shader_parameter("base_map",PANEL_ENAMEL)
        finishes[key]=shader
    mesh.material_override=finishes[key]
    return mesh

static func _pin(root: Node3D,v: Vector3, radius: float, depth: float, tone: Color, finish := "brass") -> MeshInstance3D:
    var unit := P.cylinder(root,v,radius,depth,tone,finish,-1,24)
    unit.rotation.x=PI/2
    return unit

static func gauge(parent: Node3D, at: Vector3, angle: float) -> Node3D:
    var g := P.group(parent,"",at)
    enamel(g,Vector3.ZERO,Vector3(.359,.191,.079),DARK)
    P.luminous(P.box(g,Vector3(0,0,.044),Vector3(.322,.147,.016),P.IVORY,""),Color("f6ae55"),.49)
    for i in 17:
        var a := -.89+.11125*i
        var d := Vector3(sin(a),cos(a),0)
        var center := Vector3(0,-.084,.060)
        P.line(g,center+.128*d,center+d*(.144 if i%4 else .155),.0024,RUST if i>=13 else DARK,"bakelite")
    _pin(g,Vector3(0,-.063,.065),.018,.008,DARK,"bakelite")
    var needle := Vector3(0,-.064,.064)
    var pivot := P.group(g,"Needle",needle)
    pivot.rotation.z=-angle
    P.line(pivot,Vector3.ZERO,Vector3.UP*.115,.004,DARK,"bakelite",.0017)
    P.text(g,Vector3(.085,-.043,.056),"mA",.025,DARK,0,false)
    return pivot

static func spool(parent: Node3D,pos: Vector3,tint: Color) -> void:
    var roll := P.group(parent,"",pos)
    P.cylinder(roll,Vector3.UP*.122,.055,.245,P.WOOD,"wood")
    for i in 14:
        P.cylinder(roll,Vector3.UP*(.037+i*.013),.087+sin(23.4*i)*.003,.014,tint,"brass")
    for y in [.018,.224]:
        P.cylinder(roll,Vector3.UP*y,.104,.024,P.WOOD,"wood")
        P.ring(roll,Vector3.UP*y,.097,.009,P.BRASS,"brass")
    P.cylinder(roll,Vector3.UP*.247,.032,.003,DARK,"bakelite")

func mount(parent: Node3D,found: Dictionary,reduced: bool) -> void:
    name="TrainingRig"
    parent.add_child(self)
    still=reduced
    _panel()
    _punch()
    _card()
    restore(found)

func restore(found: Dictionary) -> void:
    receipt.visible=found.has("wire_strip")
    cables(C.ROUTES if found.has("wire_patch") else [-1,-1,-1],found.has("wire_patch"),false)

func _card() -> void:
    var card := P.group(self,"Order",L.SERVICE_CARD)
    card.rotation=Vector3(-.52,.24,.045)
    enamel(card,Vector3(0,0,-.025),Vector3(.512,.637,.035),JADE)
    P.box(card,Vector3.ZERO,Vector3(.442,.56,.01),Color("e4ce98"),"paper")
    P.text(card,Vector3(0,.187,.011),"七月  ·  试线单",.053,DARK)
    P.text(card,Vector3(0,-.022,.011),"公 话\n门 房\n渡 口",.046,DARK)
    P.box(card,Vector3(0,.289,.011),Vector3(.205,.071,.031),P.STEEL,"steel")
    P.line(card,Vector3(-.112,.27,.04),Vector3(.112,.27,.04),.016,P.BRASS)
    for i in 6:
        P.box(card,Vector3(0,.112-.062*i,.01),Vector3(.364,.002,.002),Color("396565"),"paper")
    P.ring(card,Vector3(.094,-.169,.016),.064,.003,RUST,"paper").rotation.x=PI/2
    P.text(card,Vector3(.094,-.163,.022),"复核",.042,RUST).rotation.z=.28
    P.line(card,Vector3(-.192,.01,-.05),Vector3(-.195,-.129,-.307),.015,P.BRASS)
    P.line(card,Vector3(.192,.01,-.05),Vector3(.195,-.129,-.307),.015,P.BRASS)

func _panel() -> void:
    var root := P.group(self,"ManualExchange",L.PATCH_PANEL)
    enamel(root,Vector3(0,.059,-.224),Vector3(2.062,1.241,.401),DARK)
    enamel(root,Vector3(0,.063,-.01),Vector3(1.96,1.168,.045),JADE)
    for side in [-1.,1.]:
        P.box(root,Vector3(side*1.037,.053,-.158),Vector3(.093,1.266,.512),WOOD)
        P.box(root,Vector3(side*1.037,.051,.108),Vector3(.062,1.242,.023),COPPER,"brass")
        for y in [-.472,.267,.614]:
            _pin(root,Vector3(side*.937,y,.019),.019,.025,P.BRASS)
    for y in [-.453,.264,.61]:
        P.box(root,Vector3(0,y,.022),Vector3(1.796,.013,.015),P.BRASS,"brass")
    P.box(root,Vector3(0,.49,.031),Vector3(.68,.133,.022),DARK,"bakelite")
    P.text(root,Vector3(0,.49,.049),"怀声   ·   回铃试验台",.064,P.IVORY)
    for side in [-1.,1.]:
        needles.append(gauge(root,Vector3(.665*side,.423,.039),-.79))
    for i in 6:
        var pos: Vector3 = sockets[i]
        _pin(root,pos,.063,.074,P.BRASS)
        _pin(root,pos+Vector3.BACK*.039,.039,.005,DARK,"bakelite")
        P.ring(root,pos+Vector3.BACK*.043,.049,.008,COPPER,"brass").rotation.x=PI/2
        var at := pos+Vector3(-.165 if i<3 else .165,0,-.025)
        P.box(root,at,Vector3(.171,.072,.018),P.IVORY,"paper")
        P.text(root,at+Vector3.BACK*.013,["公话","镇小","渡口","甲","乙","丙"][i],.05,DARK)
        if i<3:
            var light := P.globe(root,pos+Vector3(.186,0,-.02),Vector3(.058,.058,.055),DARK)
            pilot.append(light)
    for j in 9:
        P.box(root,Vector3(0,.181-.033*j,.028),Vector3(.342,.014,.036),DARK,"bakelite")
    for x in [-.253,0,.253]:
        _pin(root,Vector3(x,-.226,.06),.054,.08,DARK,"bakelite")
        _pin(root,Vector3(x,-.226,.108),.043,.018,P.BRASS)
        P.box(root,Vector3(x,-.21,.121),Vector3(.008,.036,.005),DARK,"bakelite")
    P.box(root,Vector3(.062,-.376,.036),Vector3(.657,.072,.024),RUST,"paper").rotation.z=-.034
    P.text(root,Vector3(.062,-.377,.068),"外 放 封 存     /     禁 止 试 播",.041,P.IVORY).rotation.z=-.034
    cords=P.group(root,"PatchCords",Vector3.ZERO)

func _set_meters(count: int, confirmed: bool, animate: bool) -> void:
    # Left follows number plugged (even for wrong routes); right is a verification
    # indicator only. Never consult correct routing or feed values back to gameplay.
    if is_instance_valid(meter_motion) and meter_motion.is_valid():
        meter_motion.kill()
    var angles := [lerpf(.79,-.49,float(count)/3.),-.56 if confirmed else .79]
    if still or not animate:
        for i in needles.size():
            needles[i].rotation.z=angles[i]
        return
    meter_motion=create_tween().set_parallel(true)
    for i in needles.size():
        var old_angle := needles[i].rotation.z
        var target: float=angles[i]
        if absf(old_angle-target)<.001:
            continue
        var overshoot := clampf(target+signf(target-old_angle)*.065,-.86,.86)
        meter_motion.tween_property(needles[i],"rotation:z",overshoot,.14).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
        meter_motion.tween_property(needles[i],"rotation:z",target,.17).from(overshoot).set_delay(.14).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
    # Always give the tween a duration, including rewires with unchanged load.
    meter_motion.tween_interval(.31)

func cables(links: Array, confirmed := false, animate := true) -> void:
    # Highlights and repeated attempts send the same links. Keep mesh identities
    # stable until a real edit; the caller mutates its own Array, so copy it.
    if links==drawn_links and confirmed==drawn_confirmed:
        return
    drawn_links=links.duplicate()
    drawn_confirmed=confirmed
    _set_meters(3-links.count(-1),confirmed,animate)
    for child in cords.get_children():
        cords.remove_child(child)
        child.queue_free()
    for i in 3:
        var end: int=links[i]
        if end<0:
            P.luminous(pilot[i],Color("54341c"),.28)
            continue
        P.luminous(pilot[i],Color("8affb3") if confirmed else Color("ff9e37"),2.)
        var from: Vector3=sockets[i]+Vector3.BACK*.193
        var to: Vector3=sockets[3+end]+Vector3.BACK*.193
        for point in [from,to]:
            _pin(cords,point-Vector3.BACK*.052,.033,.144,DARK,"bakelite")
            _pin(cords,point-Vector3.BACK*.091,.036,.017,COPPER)
            P.obj(cords,point,Grip.shape(i),P.IVORY,"bakelite")
        var curve := Curve3D.new()
        curve.add_point(from,Vector3.ZERO,Vector3(.146,-.354,.217+i*.069))
        curve.add_point(to,Vector3(-.146,-.412,.213+i*.096))
        var prev := from
        for step in range(1,23):
            var next := curve.sample(0,step/22.)
            P.line(cords,prev,next,.017,PATCH[i],"fabric")
            prev=next

func _punch() -> void:
    var tool := P.group(self,"TicketPunch",L.WIRE_PUNCH-Vector3.UP*.247,-.28)
    enamel(tool,Vector3(0,.05,0),Vector3(.49,.104,.42),DARK)
    enamel(tool,Vector3(-.142,.172,-.041),Vector3(.124,.22,.289),JADE)
    enamel(tool,Vector3(0,.283,-.041),Vector3(.404,.099,.256),JADE)
    P.cylinder(tool,Vector3(.098,.234,.024),.038,.262,P.BRASS)
    for i in 7:
        P.ring(tool,Vector3(.098,.346+i*.014,.024),.048,.006,COPPER)
    P.cylinder(tool,Vector3(.098,.452,.024),.053,.031,P.BRASS)
    lever=P.group(tool,"Lever",Vector3(-.149,.345,.024))
    _pin(lever,Vector3.ZERO,.052,.204,P.BRASS)
    P.line(lever,Vector3.ZERO,Vector3(.432,.245,0),.039,DARK)
    P.line(lever,Vector3(.34,.193,0),Vector3(.547,.309,0),.055,WOOD,"wood",.07)
    P.globe(lever,Vector3(.556,.314,0),Vector3.ONE*.142,WOOD,"wood")
    stamp=P.group(tool,"Roll",Vector3(.089,.127,.127))
    P.box(stamp,Vector3.ZERO,Vector3(.158,.006,.328),P.IVORY,"paper")
    receipt=P.group(tool,"Strip",Vector3(.089,.127,.291))
    receipt.rotation.x=1.18
    P.box(receipt,Vector3(0,0,.193),Vector3(.158,.006,.39),P.IVORY,"paper")
    for i in 3:
        P.box(receipt,Vector3(0,.005,.061+i*.129),Vector3(.031,.003,.077 if i==2 else .030),DARK,"paper")

func press(punched: bool) -> void:
    receipt.visible=punched
    if still:
        return
    if arm!=null and arm.is_valid():
        arm.kill()
    lever.rotation.z=0
    arm=create_tween()
    arm.tween_property(lever,"rotation:z",-.281,.063)
    arm.tween_property(lever,"rotation:z",0.,.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
