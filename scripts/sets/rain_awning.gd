extends Node3D
## Roll-out cloth over the post-office lending shelf. Nothing here is evidence.
## All moving parts stay above jumping height except the wall-mounted pull.
const P = preload("res://scripts/sets/prop.gd")
const S = preload("res://scripts/sets/street_props.gd")
const C = preload("res://scripts/side_cases/catalog.gd")
const BASE := Vector3(10.407,2.994,7.86)
const WIDTH := 2.154
const ROLL := .212
const REACH := 1.842
const TONE := [Color("266558"),Color("dcc693")]
const BANDS := 11
static var cloth: ArrayMesh
static var trim: ArrayMesh
var raised:=false
var reduced:=false
var amount:=0.
var spindle: Node3D
var hem: Node3D
var pull: Node3D
var sail: MeshInstance3D
var rails: Array[MeshInstance3D]=[]
var rain: Array[MeshInstance3D]=[]
var clock:=0.
var phase:=0.
var wheel: MeshInstance3D

# Continuous stripes, a slight sag between the rails and scalloped binding.
# The two faces use separate normals so the underside catches the warm shelf lamp.
static func _stitch(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
    var normal:=(c-a).cross(b-a).normalized()
    for v: Vector3 in [a,b,c,a,c,d]:
        st.set_normal(normal)
        st.add_vertex(v)
    for v: Vector3 in [d,c,a,c,b,a]:
        st.set_normal(-normal)
        st.add_vertex(v)

static func _cloth(edge: bool) -> ArrayMesh:
    var mesh:=ArrayMesh.new()
    for hue in 2:
        var st:=SurfaceTool.new()
        st.begin(Mesh.PRIMITIVE_TRIANGLES)
        st.set_material(P.Finish.get_finish("fabric",TONE[hue]))
        for band in range(hue,BANDS,2):
            var x: float=WIDTH*(float(band)/BANDS-.5)
            var span:=WIDTH/BANDS
            for i in 8:
                var t:=i/8.
                var u:=(i+1)/8.
                if edge:
                    var a:=Vector3(x+t*span,-.013,.027)
                    var b:=Vector3(x+u*span,-.013,.027)
                    _stitch(st,a,b,b-Vector3.UP*(.093+.054*sin(u*PI)),a-Vector3.UP*(.093+.054*sin(t*PI)))
                else:
                    var a:=Vector3(x,-.028*sin(t*PI),t)
                    var b:=Vector3(x,-.028*sin(u*PI),u)
                    _stitch(st,a,b,b+Vector3.RIGHT*span,a+Vector3.RIGHT*span)
        st.index()
        st.commit(mesh)
    return mesh

func install(root: Node3D, still: bool) -> void:
    name="PostalAwning"
    position=BASE
    root.add_child(self)
    reduced=still
    if cloth==null:
        cloth=_cloth(false)
        trim=_cloth(true)
    spindle=P.group(self,"Tracks",Vector3.ZERO)
    spindle.rotation.x=.15
    sail=P.obj(spindle,Vector3.ZERO,cloth,Color.WHITE,"")
    hem=P.group(spindle,"LeadingEdge",Vector3.ZERO)
    P.obj(hem,Vector3.ZERO,trim,Color.WHITE,"").rotation.x=-.15
    P.line(hem,Vector3(-1.106,0,0),Vector3(1.106,0,0),.032,S.IRON)
    wheel=P.line(self,Vector3(-1.124,-.058,.01),Vector3(1.124,-.058,.01),.072,TONE[0],"fabric")
    for side in [-1.,1.]:
        var x: float=1.032*side
        P.box(self,Vector3(x,-.09,-.048),Vector3(.114,.294,.155),S.IRON,"steel")
        P.line(spindle,Vector3(x,-.057,0),Vector3(x,-.057,REACH),.021,S.IRON)
        P.box(self,Vector3(x,-.676,-.108),Vector3(.094,.181,.156),S.IRON,"steel")
        P.line(self,Vector3(x,-.698,-.047),Vector3(x,-.153,.628),.019,S.IRON)
        P.line(self,Vector3(x,-.627,-.055),Vector3(x,-.627,-.019),.016,P.BRASS,"brass")
        P.line(spindle,Vector3(x,-.057,REACH-.016),Vector3(x,-.057,REACH+.039),.032,P.BRASS,"brass")
        P.line(hem,Vector3(x-.027,-.044,0),Vector3(x+.027,-.044,0),.046,P.BRASS,"brass")
        rails.append(P.box(spindle,Vector3(x,-.034,0),Vector3(.067,.05,1.),S.ENAMEL,"steel"))
    var at: Vector3=C.SPOTS["detail.awning"][1]-BASE
    pull=P.group(self,"DrawCord",at)
    P.line(self,Vector3(at.x,-.076,at.z),at+Vector3.UP*.142,.008,S.RED,"fabric")
    P.line(pull,Vector3(0,.072,0),Vector3(0,.228,0),.009,S.RED,"fabric")
    P.ring(pull,Vector3.ZERO,.079,.015,P.BRASS,"brass").rotation.x=PI*.5
    P.cylinder(pull,Vector3(0,.102,0),.024,.043,S.RED,"fabric")
    P.box(self,at+Vector3(-.006,-.217,-.191),Vector3(.203,.086,.143),S.GRAIN)
    S.placard(self,"雨 篷",at+Vector3(-.006,-.217,-.098),0.,.271,.068)
    if not reduced:
        for i in 6:
            var drop:=P.line(self,Vector3.ZERO,Vector3(0,.059,0),.004,Color("9cbcca"),"glass",.002,6)
            drop.visible=false
            drop.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            rain.append(drop)
    _pose()
    set_process(false)

func toggle() -> void:
    raised=not raised
    phase=0.
    if reduced:
        amount=1. if raised else 0.
        _pose()
    else:
        set_process(true)

func _pose() -> void:
    var length:=lerpf(ROLL,REACH,smoothstep(0.,1.,amount))
    sail.scale.z=length
    hem.position.z=length
    wheel.rotation.x=length/.072
    pull.position.y=C.SPOTS["detail.awning"][1].y-BASE.y-.123*sin(phase*PI)
    for rail in rails:
        rail.position.z=length*.5
        rail.scale.z=length

func covers(at: Vector3) -> bool:
    var here:=at-BASE
    return amount>.96 and absf(here.x)<WIDTH*.5 and here.z>0. and here.z<REACH*.98

func _process(delta: float) -> void:
    var goal:=1. if raised else 0.
    if amount!=goal or phase<1.:
        phase=minf(1.,phase+delta*2.1)
        amount=move_toward(amount,goal,delta*1.37)
        _pose()
    clock=fmod(clock+delta,10.)
    var lip:=spindle.transform*hem.position
    for i in rain.size():
        var t:=fmod(clock*1.4+i*.307,1.)
        var fall:=2.535*t*t
        rain[i].position=lip+Vector3((.987 if i%2 else -.987)+.015*(i%3),-.167-fall,.026+.081*t)
        rain[i].visible=raised and amount>.95
    if not raised and amount==0. and phase>=1.: set_process(false)
