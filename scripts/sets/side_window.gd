extends RefCounted
## The physical station and the close observation use the same metred model.
## +Z points towards the room. Mirror geometry is confined to the inspection
## viewport; no second camera, screen readback or reflected world in free roam.
const S = preload("res://scripts/sets/street_props.gd")
const P = preload("res://scripts/sets/prop.gd")
const METAL := Color("c29652")
const SKY := Color("446c72")
const EYE := 1.51
const PIER := .50
const INSIDE := 1.50
const COPPER := .45
const STEP := .75

static func ray_x(eye: float, depth: float) -> float:
    return eye*depth/(1.+depth)

static func observation(right: bool, covered: bool, outside: bool) -> String:
    var x := STEP if right else 0.
    var knot := ray_x(x,PIER if outside else INSIDE)
    var tack := ray_x(x,PIER)
    if covered and not outside and not right: return "seat.dark"
    if outside and right and is_equal_approx(tack,knot): return "seat.outside"
    if covered or outside: return ""
    if absf(knot-COPPER)<.055 and absf(tack-COPPER)>.1: return "seat.right"
    if is_equal_approx(tack,knot): return "seat.center"
    return ""

static func install(room: Node3D) -> void:
    var glass := P.group(room,"SurveyWindow",Vector3(5.69,0,-.74),-PI/2.)
    build(glass,false,false,false)
    for s in [0.,STEP]:
        P.box(glass,Vector3(s,.019,1),Vector3(.48,.016,.451),S.CHALK,"concrete")
        var words := P.text(glass,Vector3(s,.036,1),"正中" if s==0. else "右移",.099,S.INK)
        words.rotation.x=-PI/2
        if s>0.: P.box(glass,Vector3(s+.173,.033,1.166),Vector3(.138,.014,.143),S.IRON,"concrete")
    S.placard(glass,"量窗白线   /   原孔复核",Vector3(0,2.451,.112),0.,1.735,.126)
    P.light(glass,Vector3(0,1.85,.37),Color("9ed5e0"),.93,2.91)
    # Fixed markers for the indoor backrest, once measured by the repair shop.
    for x in [-.64,.64]:
        P.cylinder(glass,Vector3(x,.029,INSIDE),.043,.019,P.BRASS)
        P.cylinder(glass,Vector3(x,.044,INSIDE),.021,.016,S.IRON)

static func build(root: Node3D, covered: bool, outside: bool, experiment: bool) -> void:
    var wood := Color("573f34")
    P.box(root,Vector3(0,1.51,-2.363),Vector3(6.4,5.86,.113),SKY,"plaster")
    for y in [.62,.91,1.86,2.01]:
        P.box(root,Vector3(0,y,-2.232),Vector3(5.6,.049,.053),Color("658988"),"steel")
    for i in 6:
        var x := -1.96+i*.756
        P.box(root,Vector3(x,1.32,-1.961),Vector3(.084,2.86,.128),Color("375352"))
        P.box(root,Vector3(x+.297,1.46,-2.091),Vector3(.019,1.49,.03),Color("809d95"),"steel")
    for x in [-1.04,1.04]:
        P.box(root,Vector3(x,1.51,0),Vector3(.112,1.73,.165),S.ENAMEL)
        for i in 5:
            P.box(root,Vector3(x*.92,.992+i*.245,-.062),Vector3(.13,.012,.075),METAL,"brass")
    for y in [.748,2.269]:
        P.box(root,Vector3(0,y,.013),Vector3(2.18,.111,.199),S.ENAMEL)
        P.box(root,Vector3(0,y+.068,.073),Vector3(2.164,.014,.036),METAL,"brass")
    # Dark timber bench beneath the eaves and its bright fixed reference tack.
    for x in [-.81,0.,.82]:
        P.box(root,Vector3(x,.81,-PIER-.067),Vector3(.069,1.563,.083),wood)
    for i in 4:
        P.box(root,Vector3(0,1.487-.129*i,-PIER-.052),Vector3(1.992,.112,.063),Color("724e3c"))
    P.box(root,Vector3(0,1.593,-PIER-.045),Vector3(1.995,.072,.08),Color("a47b4c"))
    P.box(root,Vector3(0,.738,-PIER-.203),Vector3(2.037,.091,.551),wood)
    P.luminous(P.globe(root,Vector3(0,EYE,-PIER),Vector3(.092,.092,.04),METAL,"brass"),Color("e79433"),.92)
    P.ring(root,Vector3(0,EYE,-PIER+.018),.047,.008,S.IRON).rotation.x=PI/2
    P.box(root,Vector3(0,EYE,-PIER+.022),Vector3(.045,.008,.003),S.IRON,"steel").rotation.z=.425
    # A slim copper divider is the occluder, not a conditional 2D mask.
    P.box(root,Vector3(COPPER,EYE,0),Vector3(.116,1.478,.036),METAL,"brass")
    for dx in [-.052,.052]:
        P.box(root,Vector3(COPPER+dx,EYE,.022),Vector3(.008,1.477,.014),S.IRON,"brass")
    for y in [.943,2.129]:
        P.globe(root,Vector3(COPPER,y,.032),Vector3(.036,.036,.017),S.IRON,"brass")
    if experiment and not covered:
        # Draw the reflected slats as a thin tinted image on the viewing side
        # of the pane. For each viewpoint, project the virtual marker exactly.
        var layer := P.group(root,"Reflection",Vector3.ZERO)
        var tint := StandardMaterial3D.new()
        tint.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
        tint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
        tint.albedo_color=Color("efc7844c")
        for i in 3:
            var strip:=P.box(layer,Vector3(0,-.119-i*.142,0),Vector3(2.07,.093,.001),S.CHALK,"")
            strip.material_override=tint
        for s in [-1.,1.]:
            var post:=P.box(layer,Vector3(s*.693,-.19,0),Vector3(.065,.598,.001),S.CHALK,"")
            post.material_override=tint
        if not outside:
            var ribbon:=S.model(layer,S.KNOT,Vector3(0,0,.007))
            _chalk(ribbon)
            ribbon.scale*=1.37
    if outside:
        var knot:=S.model(root,S.KNOT,Vector3(0,EYE,-PIER+.067))
        _chalk(knot)
        knot.scale*=1.15
    if not experiment:
        for i in 16:
            var x := -.92+fmod(i*.627,1.88)
            P.line(root,Vector3(x,2.21-i*.019,-.023),Vector3(x-.01,2.-i*.016,-.023),.003,Color("89adaa"),"glass")
    S.model(root,S.SHADE,Vector3(-.393,2.028,.068)).scale=Vector3.ONE*.79
    if covered:
        S.model(root,S.COVER,Vector3(-.393,1.859,.068)).scale=Vector3.ONE*.79
    else:
        P.luminous(P.globe(root,Vector3(-.393,1.88,.068),Vector3(.092,.146,.092),S.CHALK,""),Color("ffe2a3"),2.2)
        P.light(root,Vector3(-.381,1.858,.086),Color("ffc67b"),.575,1.521)

static func _chalk(knot: Node3D) -> void:
    var cloth:=StandardMaterial3D.new()
    cloth.albedo_color=Color("fffde9")
    cloth.emission_enabled=true
    cloth.emission=Color("fffbe1")
    cloth.emission_energy_multiplier=.76
    for mesh in knot.find_children("*","MeshInstance3D",true,false):
        mesh.material_override=cloth

static func place_image(root: Node3D, right: bool) -> void:
    var image:=root.get_node_or_null("Reflection") as Node3D
    if image==null: return
    # Scale the virtual image (-1.50) onto a proxy just behind the glass.
    # Deep geometry would otherwise be hidden by the real exterior bench.
    var lateral:=STEP if right else 0.
    var proxy_depth:=.085
    var k:=(1.+proxy_depth)/(1.+INSIDE)
    image.scale=Vector3.ONE*k
    image.position=Vector3(lateral*(1.-k),EYE,-proxy_depth)
