extends RefCounted
## A set of full-size glass sweet jars and printed goods for Wu's counter.
const P = preload("res://scripts/sets/prop.gd")
const Print = preload("res://scripts/sets/print.gd")
const WRAPPERS = preload("res://assets/atelier/wrappers.png")
static var shells: StandardMaterial3D
static var caramel: SphereMesh
static var paper: StandardMaterial3D

static func region(index: int) -> Rect2:
    return Rect2((index%2)*.5+.006,(index/2)*.5+.006,.488,.488)

static func carton(parent: Node3D,at: Vector3,index: int,side: Vector2) -> void:
    Print.hang(parent,WRAPPERS,at,side,0,.078,region(index))

static func _drops(parent: Node3D, mint: bool) -> void:
    if not caramel:
        caramel = SphereMesh.new()
        caramel.radius=.018
        caramel.height=.028
        caramel.radial_segments=10
        caramel.rings=5
        paper=StandardMaterial3D.new()
        paper.vertex_color_use_as_albedo=true
        paper.roughness=.41
        caramel.material=paper
    var drops := MultiMesh.new()
    drops.transform_format=MultiMesh.TRANSFORM_3D
    drops.use_colors=true
    drops.mesh=caramel
    var levels := 8 if mint else 10
    drops.instance_count=levels*21
    for i in levels:
        for j in 21:
            var phi := i*.292 + TAU*j/(14 if j<14 else 7)
            var r := .079 if j<14 else .038
            var pos := Vector3(cos(phi)*r,.026+i*.026+.006*cos(phi*3),sin(phi)*r)
            var tint := Color("a3dfbd") if mint else Color("d96225")
            drops.set_instance_color(i*21+j,tint.lerp(Color("fff0ac"),.5+.45*cos(j*5.62+i*.7)))
            drops.set_instance_transform(i*21+j,Transform3D(Basis.from_euler(Vector3(.21*cos(j+i),phi,.5*sin(i*1.1+j))),pos))
    var sweets := MultiMeshInstance3D.new()
    sweets.multimesh=drops
    parent.add_child(sweets)

static func _glass(node: MeshInstance3D) -> void:
    if not shells:
        shells=StandardMaterial3D.new()
        shells.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
        shells.albedo_color=Color("b9d2be44")
        shells.roughness=.12
        shells.metallic_specular=.8
        shells.rim_enabled=true
        shells.rim=.68
        shells.rim_tint=.5
    node.material_override=shells
    node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func _label(parent: Node3D, index: int) -> void:
    var wrapper := SurfaceTool.new()
    var panel := region(index)
    wrapper.begin(Mesh.PRIMITIVE_TRIANGLES)
    for n in 20:
        for point: Vector2 in [Vector2(0,0),Vector2(1,1),Vector2(1,0),Vector2(0,0),Vector2(0,1),Vector2(1,1)]:
            var f := (n+point.x)/20.0
            var phi := (f-.5)*1.94
            var unit := Vector3(sin(phi),0,cos(phi))
            wrapper.set_normal(unit)
            wrapper.set_uv(panel.position+Vector2(f,point.y)*panel.size)
            wrapper.add_vertex(unit*.112+Vector3.UP*(.215-point.y*.156))
    var mesh := P.obj(parent,Vector3.ZERO,wrapper.commit(),Color.WHITE,"")
    if not Print.inks.has("jar"):
        var label := StandardMaterial3D.new()
        label.albedo_texture=WRAPPERS
        label.roughness=.9
        label.cull_mode=BaseMaterial3D.CULL_DISABLED
        Print.inks["jar"]=label
    mesh.material_override=Print.inks["jar"]

static func jars(root: Node3D) -> void:
    for i in 2:
        var jar := P.group(root,"CandyJar"+str(i),Vector3(-3.417+i*.265,1.151,-1.827),-.36 if i==0 else -.12)
        var tint := P.RED if i==0 else P.TEAL
        _drops(jar,i==1)
        _glass(P.cylinder(jar,Vector3.UP*.139,.108,.264,Color.WHITE,"",-1,32))
        _glass(P.cylinder(jar,Vector3.UP*.287,.108,.032,Color.WHITE,"",.086,32))
        _glass(P.ring(jar,Vector3.UP*.013,.102,.011,Color.WHITE,""))
        _glass(P.ring(jar,Vector3.UP*.259,.106,.006,Color.WHITE,""))
        for j in 3:
            P.cylinder(jar,Vector3.UP*(.303+j*.009),.097,.008,tint,"steel")
        P.cylinder(jar,Vector3.UP*.334,.098,.016,tint,"steel",.083)
        P.globe(jar,Vector3.UP*.35,Vector3(.055,.031,.055),P.BRASS,"brass")
        _label(jar,i)
    # A half-empty cardboard display beside the book, clear of the clerk's hands.
    var box := P.group(root,"Cookies",Vector3(-2.49,1.15,-1.825),-.14)
    P.box(box,Vector3(0,.054,0),Vector3(.366,.104,.244),P.WOOD,"paper")
    for i in 3:
        var packet := P.group(box,"",Vector3((i-1)*.112,.159,-.013),.13*sin(i))
        packet.rotation.x=-.22
        P.box(packet,Vector3.ZERO,Vector3(.106,.184,.072),P.IVORY,"paper")
        carton(packet,Vector3(0,.019,.037),2+i%2,Vector2(.103,.136))
    P.box(box,Vector3(0,.059,.124),Vector3(.276,.066,.004),P.IVORY,"paper")
    P.text(box,Vector3(0,.055,.13),"买 二 送 一",.047,P.RED)

static func shade(parent: Node3D) -> void:
    # A gathered shop awning inside the window. Leave the calendar in full view.
    for z in [-.62,2.01]:
        var rod := P.group(parent,"",Vector3(-5.479,2.965,z),PI/2)
        P.line(rod,Vector3(-1.07,0,0),Vector3(1.07,0,0),.021,P.BRASS)
        for i in 11:
            var x := -1.+i*.201
            var tint := Color("9d4732") if i%2 else Color("e2b378")
            P.box(rod,Vector3(x,-.119,0),Vector3(.20,.23,.041),tint,"fabric")
            P.cylinder(rod,Vector3(x,-.231,0),.099,.042,tint,"fabric",-1,18).rotation.x=PI*.5
    P.light(parent,Vector3(-4.685,2.137,-1.26),Color("f9ce8f"),.82,3.43).light_specular=.4
