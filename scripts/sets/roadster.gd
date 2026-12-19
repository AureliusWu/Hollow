extends RefCounted
## A steel roadster parked under the raincoat. Batch the spokes, mudguards,
## chain, carrier and wire basket together, even in the puddle pass.
const P = preload("res://scripts/sets/prop.gd")
const IRON := Color("414b47")
const IVORY := Color("baa87b")
const BRASS := Color("aa7850")
const ENAMEL := Color("365857")
static var fittings: MultiMesh

static func _wire(rows: Array, a: Vector3, b: Vector3, radius: float, tone: Color) -> void:
    var axis := b-a
    var basis := Basis(Quaternion(Vector3.UP,axis.normalized()))
    var cross_section := Vector3(radius,axis.length()+radius*.75,radius)
    rows.append([Transform3D(basis*Basis.from_scale(cross_section),(a+b)*.5),tone])

static func _basket(rows: Array) -> void:
    # Tapered basket, shallow rolled rim and two diagonal stays.
    for s in [-1.,1.]:
        _wire(rows,Vector3(.60,.36,.042*s),Vector3(.702,.76,.126*s),.009,IRON)
        _wire(rows,Vector3(.36,.964,.024*s),Vector3(.443,.934,.117*s),.011,BRASS)
        for j in 6:
            var h := float(j)/5.
            var w := .131+.052*h
            var depth := .156+.043*h
            var y := .755+h*.259
            var r := .009 if j==5 or j==0 else .0034
            var stain := BRASS if j%5==0 else IRON
            _wire(rows,Vector3(.607-w,y,s*depth),Vector3(.607+w,y,s*depth),r,stain)
            _wire(rows,Vector3(.607+s*w,y,-depth),Vector3(.607+s*w,y,depth),r,stain)
        for j in 11:
            var u := float(j)/5.-1.
            _wire(rows,Vector3(.607+.131*u,.755,s*.156),Vector3(.607+.183*u,1.014,s*.199),.003,IRON)
            _wire(rows,Vector3(.607+s*.131,.755,.156*u),Vector3(.607+s*.183,1.014,.199*u),.003,IRON)
    for j in 9:
        _wire(rows,Vector3(.479,.755,j*.038-.152),Vector3(.74,.755,j*.038-.152),.004,IRON)

static func _wheels(rows: Array) -> void:
    for s in [-1.,1.]:
        var hub:=Vector3(s*.60,.356,0)
        _wire(rows,hub+Vector3.BACK*.059,hub-Vector3.BACK*.059,.024,IVORY)
        for i in 28:
            var theta := i*TAU/28.
            var n := Vector3(cos(theta),sin(theta),0.)
            _wire(rows,hub+Vector3.BACK*(.036 if i%2==0 else -.036),hub+n*.318,.0026,IVORY)
        var start:=.07 if s<0 else .6
        for i in 23:
            var a:=start+float(i)*.109
            for z in [-.029,0.,.029]:
                var radius:=.401 if z==0. else .392
                var u:=hub+Vector3(cos(a)*radius,sin(a)*radius,z)
                var v:=hub+Vector3(cos(a+.109)*radius,sin(a+.109)*radius,z)
                _wire(rows,u,v,.0154,ENAMEL if z!=0. else IRON)
        # Carrier above rear wheel.
        var end := Vector3(-.865,.829,.076*s)
        _wire(rows,Vector3(-.60,.356,.058*s),end,.012,IRON)
        _wire(rows,end,Vector3(-.375,.829,.076*s),.014,IRON)
        _wire(rows,Vector3(-.605,.36,.056*s),Vector3(-.07,.32,.066*s),.011,ENAMEL)
        _wire(rows,Vector3(-.60,.356+.043*s,.086),Vector3(-.056,.32+.111*s,.086),.007,IRON)
        _wire(rows,Vector3(-.06,.32,.09*s),Vector3(-.06+s*.121,.32+s*.083,.09*s),.013,IVORY)
        _wire(rows,Vector3(-.06+s*.121,.32+s*.083,.09*s),Vector3(-.06+s*.121,.32+s*.083,.18*s),.026,IRON)
    for i in 6:
        _wire(rows,Vector3(-.865+.086*i,.829,-.076),Vector3(-.865+.086*i,.829,.076),.008,IRON)
    _wire(rows,Vector3(-.32,.35,0.),Vector3(-.474,.002,.216),.014,IRON)

static func _batch() -> MultiMesh:
    var rows: Array=[]
    _basket(rows)
    _wheels(rows)
    var item:=CylinderMesh.new()
    item.top_radius=1.
    item.bottom_radius=1.
    item.height=1.
    item.radial_segments=7
    item.rings=0
    var mat:=StandardMaterial3D.new()
    mat.vertex_color_use_as_albedo=true
    mat.vertex_color_is_srgb=true
    mat.metallic=.35
    mat.roughness=.52
    item.material=mat
    var wire:=MultiMesh.new()
    wire.transform_format=MultiMesh.TRANSFORM_3D
    wire.use_colors=true
    wire.mesh=item
    wire.instance_count=rows.size()
    for i in rows.size():
        wire.set_instance_transform(i,rows[i][0])
        wire.set_instance_color(i,rows[i][1])
    return wire

static func fit(root: Node3D) -> void:
    if fittings==null:
        fittings=_batch()
    var item:=MultiMeshInstance3D.new()
    item.name="Steelwork"
    item.multimesh=fittings
    root.add_child(item)
    P.ring(root,Vector3(-.60,.356,.081),.042,.009,IRON).rotation.x=PI/2
    P.globe(root,Vector3(-.861,.81,0.),Vector3(.058,.072,.109),Color("a43723"),"glass")
    P.globe(root,Vector3(.795,.916,0.),Vector3(.12,.124,.124),IRON,"steel")
    P.line(root,Vector3(.828,.916,0.),Vector3(.851,.916,0.),.049,IVORY,"glass")
    P.globe(root,Vector3(.359,1.141,.108),Vector3(.081,.056,.081),BRASS,"brass")
