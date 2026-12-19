extends RefCounted
## Local centimetre-scale planting. Fold each blade around a curved midrib.
## Reuse complete crowns when a recorded street is rebuilt on a return trip.
const P = preload("res://scripts/sets/prop.gd")
static var foliage: Dictionary = {}

static func _point(st: SurfaceTool, point: Vector3, color: Color) -> void:
    st.set_color(color)
    st.add_vertex(point)

static func _blade(st: SurfaceTool, base: Vector3, tip: Vector3, bend: Vector3,
        wide: Vector3, main: Color, shape: float, n: int) -> void:
    var old: Array[Vector3] = []
    var shadow := main.darkened(.48)
    var previous := shadow
    var rib := Color("bbb672")
    for i in n+1:
        var t := float(i)/n
        var arc := base.lerp(tip,t) + 4.*t*(1.-t)*bend
        var span := maxf(.003,pow(maxf(.0,sin(PI*t)),shape))
        var card := wide*span*(.79+.25*t)
        var ridge := Vector3.UP*span*wide.length()*.245
        var edge: Array[Vector3] = [arc-card,arc+ridge,arc+card]
        var tone := shadow.lerp(main,smoothstep(.03,.73,t))
        if i>0:
            for k in 2:
                var flank := 0 if k==0 else 2
                var c := tone if k==0 else tone.darkened(.124)
                var p := previous if k==0 else previous.darkened(.124)
                var vein := c.lerp(rib,.20-.09*t)
                var end := p.lerp(rib,.20-.09*t)
                _point(st,old[flank],p)
                _point(st,old[1],end)
                _point(st,edge[1],vein)
                _point(st,edge[1],vein)
                _point(st,edge[flank],c)
                _point(st,old[flank],p)
        previous=tone
        old=edge

static func _surface(st: SurfaceTool) -> ArrayMesh:
    st.generate_normals()
    var material := StandardMaterial3D.new()
    material.vertex_color_use_as_albedo=true
    material.vertex_color_is_srgb=true
    material.cull_mode=BaseMaterial3D.CULL_DISABLED
    material.roughness=.51
    material.rim_enabled=true
    material.rim=.125
    material.rim_tint=.74
    st.set_material(material)
    return st.commit()

static func _clump(seed_value: int) -> ArrayMesh:
    var st:=SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var rng:=RandomNumberGenerator.new()
    rng.seed=seed_value
    var narrow:=posmod(seed_value,3)==0
    var count:=41 if narrow else 28
    for i in count:
        var f:=float(i)/count
        var azimuth:=2.39996*i + rng.randf_range(-.22,.22)
        var direction:=Vector3(cos(azimuth),0,sin(azimuth))
        var broad:=Vector3(-direction.z,rng.randf_range(-.8,.68),direction.x)
        var root:=direction*(.04+f*.14) + Vector3.UP*.60
        var radius:=(.12+f*.42)*rng.randf_range(.71,1.32)
        var height:=(1.12-f*.94)*rng.randf_range(.63,1.09)
        var tip:=root+direction*radius + Vector3.UP*height
        var bend:=Vector3.UP*(.22*f+.06)-direction*(.04+f*.017)
        var width:=rng.randf_range(.027,.058) if narrow else rng.randf_range(.055,.127)
        var tone:=Color("204738").lerp(Color("9aa049"),rng.randf()*.73)
        if i%13==4:
            tone=Color("96702d")
        _blade(st,root,tip,bend,width*broad,tone,.57 if narrow else 1.10,8)
    return _surface(st)

static func planter(parent: Node3D, at: Vector3, size: float, seed_value: int) -> void:
    var pot:=P.group(parent,"CourtyardPot",at)
    pot.scale=Vector3.ONE*size
    var glazed:=bool(posmod(seed_value,7)<2)
    var terra:=Color("38625e") if glazed else Color("91533b")
    var rim:=Color("c5b784") if glazed else Color("b8794e")
    P.cylinder(pot,Vector3.UP*.315,.292,.544,terra,"concrete",.40)
    P.cylinder(pot,Vector3.UP*.573,.425,.13,terra.lightened(.027),"concrete")
    P.cylinder(pot,Vector3.UP*.643,.365,.01,Color("392c1e"),"concrete")
    P.cylinder(pot,Vector3.UP*.044,.305,.09,terra.darkened(.17),"concrete")
    P.cylinder(pot,Vector3.UP*.477,.388,.018,rim,"concrete")
    P.cylinder(pot,Vector3.UP*.545,.43,.023,rim,"concrete")
    if not foliage.has(seed_value):
        foliage[seed_value]=_clump(seed_value)
    var leaves:=P.obj(pot,Vector3.ZERO,foliage[seed_value],Color.WHITE,"")
    leaves.name="Foliage"

static func _vine() -> ArrayMesh:
    var st:=SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var rng:=RandomNumberGenerator.new()
    rng.seed=170703
    for j in 10:
        var start:=Vector3(-.57+j*.124,.061,rng.randf_range(.02,.135))
        var end:=start+Vector3(rng.randf_range(-.27,.24),-rng.randf_range(.25,1.11),.035)
        var steps:=maxi(5,roundi(start.distance_to(end)*15.))
        var old:=start
        for i in steps:
            var f:=float(i+1)/steps
            var stem:=start.lerp(end,f)+Vector3(.043*sin(10.*f+j),0.,.006*sin(i))
            _blade(st,old,stem,Vector3.ZERO,Vector3.RIGHT*.012,Color("504a26"),.13,2)
            var side:=1. if i%2==0 else -1.
            var reach:=(1.-.37*f)*rng.randf_range(.096,.232)
            var axis:=Vector3(side*.68,-.73,rng.randf_range(.12,.65))*reach
            var broad:=Vector3(.72,side*.64,.35)*(reach*.36)
            var tone:=Color("1f4430").lerp(Color("9ca349"),rng.randf_range(.08,.86))
            _blade(st,stem,stem+axis,Vector3.BACK*reach*.29,broad,tone,.8,5)
            old=stem
    return _surface(st)

static func trail(parent: Node3D, at: Vector3, spin: float, extent: float) -> void:
    if not foliage.has("vine"):
        foliage.vine=_vine()
    var leaves:=P.obj(parent,at,foliage.vine,Color.WHITE,"")
    leaves.name="Ivy"
    leaves.rotation.y=spin
    leaves.scale=Vector3.ONE*extent
