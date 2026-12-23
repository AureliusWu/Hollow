extends Node3D
## A moored wooden launch. Hull stations run from the transom (+aft overhang)
## to the rising stem. The cabin, rail and fenders move with the same waterline.
const P = preload("res://scripts/sets/prop.gd")
const OAK := Color("6d452f")
const BLUE := Color("2e5866")
const TAR := Color("202a2e")
const PAINT := Color("ab5139")
const STRIPE := Color("c6c6a2")
const ROPE := Color("a6804b")
var age := .0
var ballast := .0
var line: MeshInstance3D
var tether: Node3D
var pile := Vector3(-3.5,1.25,-7.65)
var bollard := Vector3(-3.51,1.149,.791)

static func point(t: float,h: float,side: float) -> Vector3:
    var breadth := 1.145*(.716+.284*smoothstep(.0,.24,t))*(1.-pow(t,5.6))
    var sheer := .944+.335*pow(t,4.)+.147*pow(1.-t,5.)
    var z := side*breadth*(.645+.37*h+.089*sin(PI*h))
    var x := lerpf(-4.062,4.344,t)+(.36*t-.175)*h
    return Vector3(x,lerpf(-.614,sheer,h),z)

func moor(root: Node3D,night: bool,still: bool) -> void:
    name="RiverLaunch"
    root.add_child(self)
    position=Vector3(.746,-.29,-13.36)
    rotation.y=.275
    var river: MeshInstance3D=root.get_node("River")
    var surface: ShaderMaterial=river.material_override
    surface.set_shader_parameter("mooring",Vector2(position.x,position.z))
    surface.set_shader_parameter("axis",Vector2(cos(rotation.y),-sin(rotation.y)))
    ballast=1. if night else .59
    _hull()
    _deck()
    _cabin(night)
    _fenders()
    set_process(not still)
    # The stern breast line is attached to a fixed pile in the parent frame,
    # so it must update its end point in the same space as the hull moves.
    tether=P.group(root,"MooringLine",Vector3.ZERO)
    line=P.line(tether,pile,transform*bollard,.018,ROPE,"fabric")
    _trim()

func _hull() -> void:
    var wood := SurfaceTool.new()
    wood.begin(Mesh.PRIMITIVE_TRIANGLES)
    for side in [-1.,1.]:
        for j in 7:
            var h0 := j/7.
            var h1 := (j+1)/7.
            var tone := PAINT if j<4 else (STRIPE if j==5 else BLUE)
            for i in 36:
                var t0 := i/36.
                var t1 := (i+1)/36.
                var c := tone.darkened(.064*fmod(i*.789+j*.88,1.))
                var pairs := [Vector2(t0,h0),Vector2(t0,h1),Vector2(t1,h1),Vector2(t0,h0),Vector2(t1,h1),Vector2(t1,h0)]
                if side<0:
                    pairs.reverse()
                for uv: Vector2 in pairs:
                    wood.set_color(c)
                    wood.set_uv(uv*Vector2(3.,1.2))
                    wood.add_vertex(point(uv.x,uv.y,side))
        for k in 3:
            var h: float = [1.,.71,.583][k]
            for i in 19:
                var x0 := point(i/19.,h,side)
                var x1 := point((i+1.)/19.,h,side)
                P.line(self,x0,x1,.051 if not k else .022,TAR if k!=1 else P.IVORY,"wood",-1,7)
    # Deck triangles follow the same stations as the outer planking.
    for i in 32:
        var t := i/32.
        var t1 := (i+1)/32.
        for pair: Vector2 in [Vector2(t,-1),Vector2(t1,-1),Vector2(t1,1),Vector2(t,-1),Vector2(t1,1),Vector2(t,1)]:
            wood.set_color(OAK)
            wood.set_uv(pair)
            wood.add_vertex(point(pair.x,1.,pair.y))
    wood.generate_normals()
    var hull := P.obj(self,Vector3.ZERO,wood.commit(),OAK,"")
    hull.name="Planking"
    var grain := StandardMaterial3D.new()
    grain.vertex_color_use_as_albedo=true
    grain.albedo_texture=preload("res://assets/surfaces/hs_timber_albedo.webp")
    grain.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
    grain.albedo_color=Color(1.54,1.54,1.54)
    grain.cull_mode=BaseMaterial3D.CULL_DISABLED
    grain.roughness=.69
    hull.material_override=grain
    P.box(self,Vector3(-4.115,.391,0),Vector3(.06,1.281,1.43),OAK)
    P.line(self,Vector3(4.301,-.237,0),point(1.,1.,1.)+Vector3.UP*.178,.09,PAINT,"wood")
    P.line(self,bollard-Vector3.UP*.112,bollard+Vector3.UP*.074,.049,P.STEEL)
    P.cylinder(self,bollard+Vector3.UP*.08,.078,.051,P.STEEL)

func _deck() -> void:
    for side in [-1.,1.]:
        for span in [[.016,.266],[.641,.994]]:
            var previous := Vector3.ZERO
            for i in 6:
                var t := lerpf(span[0],span[1],i/5.)
                var edge := point(t,1.,side)
                var top := edge+Vector3.UP*.635
                P.line(self,edge,top,.025,BLUE)
                if i:
                    P.line(self,previous,top,.034,STRIPE,"wood")
                    P.line(self,previous-Vector3.UP*.316,top-Vector3.UP*.316,.014,TAR)
                previous=top
        for x in [-3.42,-1.95,1.41,3.03]:
            P.line(self,Vector3(x,1.,side*.757),Vector3(x,2.68,side*.823),.039,BLUE)
    for i in range(-4,5):
        var z := i*.258
        var y := 2.733-.102*z*z
        var piece := P.box(self,Vector3(-.195,y,z),Vector3(7.061,.091,.267),BLUE if i%3 else Color("476b72"),"steel")
        piece.rotation.x=.18*z
    for s in [-1.,1.]:
        P.box(self,Vector3(-.194,2.572,s*1.109),Vector3(7.152,.162,.067),STRIPE)
    for j in 3:
        P.box(self,Vector3(1.662+j*.51,1.235,0),Vector3(.175,.127,1.54),OAK)
    P.line(self,Vector3(-.767,2.638,0),Vector3(-.767,4.567,0),.037,STRIPE,"wood",.017)
    P.line(self,Vector3(-2.902,2.69,0),Vector3(-.767,4.117,0),.009,TAR,"fabric")
    P.line(self,Vector3(2.912,2.69,0),Vector3(-.767,4.117,0),.009,TAR,"fabric")
    var pennant := PrismMesh.new()
    pennant.size=Vector3(.429,.704,.024)
    var flag := P.obj(self,Vector3(-1.104,4.188,0),pennant,PAINT,"fabric")
    flag.rotation.z=PI*.56
    P.speaker(self,Vector3(.861,2.98,0),1.23,.651)
    P.cylinder(self,Vector3(.86,2.833,0),.052,.275,TAR,"steel")

func _cabin(night: bool) -> void:
    var box := P.group(self,"Wheelhouse",Vector3(-.616,0,0))
    P.box(box,Vector3(0,1.374,0),Vector3(3.412,.891,1.741),BLUE)
    P.box(box,Vector3(0,2.207,0),Vector3(3.39,.826,1.707),TAR)
    var amber := Color("ffc174") if night else Color("f1c892")
    for s in [-1.,1.]:
        for k in 5:
            var u:=k*.657-1.31
            var pos:=Vector3(u,2.14,s*.868)
            P.luminous(P.box(box,pos,Vector3(.566,.622,.032),STRIPE,""),amber,.72 if k%2 else 1.31)
            P.box(box,pos+Vector3(0,.11,s*.027),Vector3(.609,.037,.041),OAK)
            P.box(box,pos+Vector3(.284,0,s*.023),Vector3(.075,.742,.042),OAK)
        for y in [1.786,2.49]:
            P.box(box,Vector3(0,y,s*.879),Vector3(3.52,.08,.078),STRIPE)
        for k in 3:
            var pos := Vector3(1.707*s,2.127,(k-1)*.545)
            P.luminous(P.box(box,pos,Vector3(.043,.557,.432),STRIPE,""),amber,.45 if k==1 else .91)
        P.box(box,Vector3(-.17,1.445,s*.883),Vector3(1.754,.382,.036),STRIPE)
        P.text(box,Vector3(-.17,1.453,s*.906),"怀 声  ·  西 埠",.245,TAR,0 if s>0 else PI)
    P.light(self,Vector3(-.76,2.11,1.446),amber,1.63,4.432).light_specular=.43
    for pos in [Vector3(3.,2.336,.247),Vector3(-3.142,2.328,.348)]:
        P.luminous(P.globe(self,pos,Vector3(.202,.284,.202),P.IVORY,""),amber,3.)
        P.cylinder(self,pos+Vector3.UP*.136,.179,.061,PAINT,"steel",.052)
        P.line(self,pos+Vector3.UP*.12,pos+Vector3.UP*.37,.027,OAK)
        P.light(self,pos-Vector3.UP*.182,amber,.87,2.47)

func _fenders() -> void:
    for u in [.173,.44,.669,.824]:
        var location:=point(u,.815,1.)
        var tangent:Vector3=point(u+.001,.815,1.)-point(u-.001,.815,1.)
        var normal:=tangent.cross(Vector3.UP).normalized()
        var fender:=P.group(self,"",location+.124*normal)
        fender.rotation=Vector3(.087,atan2(normal.x,normal.z),0.)
        P.ring(fender,Vector3.ZERO,.239,.074,TAR,"bakelite").rotation.x=PI/2
        P.ring(fender,Vector3(0,0,.07),.248,.018,Color("48423d"),"bakelite").rotation.x=PI/2
        P.line(fender,Vector3.UP*.174,Vector3(-.031,.345,-.124),.018,ROPE,"fabric")
    for i in 6:
        P.ring(self,Vector3(2.914,1.219+i*.039,.061),.266+i*.011,.028,ROPE,"fabric")

func _process(dt: float) -> void:
    age+=dt
    _trim()

func _trim() -> void:
    position.y=-.29+ballast*(.031*sin(1.694*age)+.014*sin(3.13*age+.412))
    rotation.x=ballast*(.04*sin(age*1.815+.1)+.012*sin(age*2.29))
    rotation.z=ballast*.017*sin(age*1.33+.8)
    var tip:=transform*bollard
    line.position=(tip+pile)*.5
    line.quaternion=Quaternion(Vector3.UP,(tip-pile).normalized())
    line.scale.y=tip.distance_to(pile)/(line.mesh as CylinderMesh).height
