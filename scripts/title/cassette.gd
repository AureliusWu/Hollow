extends RefCounted
## Macro model for the title desk. Local XY is the face, positive Z toward the lens.
const P = preload("res://scripts/sets/prop.gd")
const BLACK := Color("161e1f")
const BODY := Color("293132")
const EDGE := Color("424442")
const PAPER := Color("ebdab0")
const INK := Color("263335")
const OXIDE := Color("482820")
const SCARLET := Color("b14127")

static func plate(root: Node3D, at: Vector3, width: float, height: float, thickness: float, radius: float, color: Color, kind := "bakelite") -> MeshInstance3D:
    # Parallel rounded loops form a shallow moulded bevel, not a stack of flat sprites.
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var bevel := minf(thickness * 0.26, minf(radius * 0.42, 0.040))
    var last: Array[Vector3] = []
    for level in 4:
        var inset := bevel if level in [0, 3] else 0.0
        var z: float = [-thickness*0.5, -thickness*0.5+bevel, thickness*0.5-bevel, thickness*0.5][level]
        var points: Array[Vector3] = []
        for corner in 4:
            var x := width * 0.5 - radius
            var y := height * 0.5 - radius
            var center := Vector3(x if corner in [0, 3] else -x, y if corner < 2 else -y, z)
            for k in 7:
                var angle := (corner + k/6.0) * PI * 0.5
                points.append(center + Vector3(cos(angle), sin(angle), 0) * (radius - inset))
        for i in points.size():
            var j := (i + 1) % points.size()
            if level > 0:
                for v in [last[i], points[i], points[j], last[i], points[j], last[j]]:
                    st.add_vertex(v)
            if level == 3:
                st.add_vertex(Vector3(0,0,z))
                st.add_vertex(points[j])
                st.add_vertex(points[i])
        last = points
    st.generate_normals()
    st.index()
    return P.obj(root, at, st.commit(), color, kind)

static func disc(root: Node3D, pos: Vector3, r: float, depth: float, color: Color, kind := "bakelite", sides := 48) -> MeshInstance3D:
    var obj := P.cylinder(root, pos, r, depth, color, kind, -1.0, sides)
    obj.rotation.x = PI * 0.5
    return obj

static func rim(root: Node3D, pos: Vector3, radius: float, gauge: float, color: Color, finish := "bakelite") -> void:
    P.ring(root, pos, radius, gauge, color, finish).rotation.x = PI * 0.5

static func _screw(parent: Node3D, x: float, y: float, z: float) -> void:
    var root := P.group(parent, "", Vector3(x,y,z))
    root.rotation.z = x * 0.28 + y * 0.18
    disc(root, Vector3.ZERO, 0.080, 0.025, BLACK)
    disc(root, Vector3(0,0,0.015), 0.058, 0.018, Color("afa88d"), "steel", 12)
    for angle in [0.0, PI/2]:
        P.box(root, Vector3(0,0,0.025), Vector3(0.014,0.070,0.004), BLACK).rotation.z = angle

static func _spool(parent: Node3D, x: float, radius: float) -> void:
    var root := P.group(parent,"",Vector3(x,0.025,0.32))
    disc(root,Vector3.ZERO,radius,0.020,OXIDE)
    for k in 6:
        rim(root,Vector3(0,0,0.011),radius-0.024*k,0.005,Color("241815"))
    disc(root,Vector3(0,0,0.022),0.37,0.029,BLACK)
    disc(root,Vector3(0,0,0.05),0.305,0.02,PAPER)
    disc(root,Vector3(0,0,0.064),0.23,0.022,Color("101818"))
    rim(root,Vector3(0,0,0.065),0.3,0.013,Color("b5a682"))
    for i in 6:
        var angle := PI * i / 3.0 + x
        P.box(root,Vector3(cos(angle)*0.208,sin(angle)*0.208,0.077),Vector3(0.114,0.072,0.021),PAPER,"bakelite").rotation.z = angle

static func build(parent: Node3D, at: Vector3) -> Node3D:
    var body := P.group(parent, "Cassette", at)
    plate(body, Vector3.ZERO, 5.22, 3.27, 0.51, 0.17, BLACK)
    plate(body, Vector3(0,0,0.19),5.16,3.20,0.17,0.15,BODY)
    plate(body, Vector3(0,0.24,0.269),4.78,2.18,0.05,0.22,EDGE)
    plate(body, Vector3(0,0.24,0.291),4.65,2.05,0.034,0.16,PAPER,"paper")
    # Original radio station stationery, layered screen print and pencil rules.
    P.box(body,Vector3(0,-0.526,0.310),Vector3(4.63,0.205,0.007), SCARLET,"paper")
    P.box(body,Vector3(0,-0.665,0.310),Vector3(4.60,0.041,0.009), Color("b07745"),"paper")
    P.box(body,Vector3(0,0.54,0.312),Vector3(4.40,0.018,0.01),INK,"paper")
    P.box(body,Vector3(0.02,0.92,0.313),Vector3(4.40,0.010,0.008),Color("a79473"),"paper")
    P.text(body,Vector3(-1.34,1.085,0.322),"怀 声 镇 广 播 站",0.19,INK)
    P.text(body,Vector3(1.15,1.096,0.322),"内部留存     /     07",0.156,SCARLET)
    P.text(body,Vector3(-0.96,0.735,0.323),"寻 人 启 事",0.218,Color("304547")).rotation.z=0.035
    P.text(body,Vector3(1.02,0.728,0.323),"2003 . 07 . 17",0.212,INK,0,false).rotation.z = -0.022
    plate(body,Vector3(0,0.028,0.321),3.48,0.95,0.042,0.36,INK)
    plate(body,Vector3(0,0.025,0.347),3.37,0.83,0.026,0.34,BLACK)
    for x in [-1.09,1.09]:
        _spool(body,x,0.407)
    plate(body,Vector3(0,0.025,0.363),1.17,0.52,0.019,0.07,Color("73674e"),"glass")
    for side in [-1.0,1.0]:
        var wound := 0.287 if side < 0 else 0.106
        var pos := Vector3((0.575-wound*0.5)*side,0.024,0.38)
        P.box(body,pos,Vector3(wound,0.435,0.01),OXIDE,"bakelite")
        for i in 5:
            P.box(body,pos+Vector3(wound*(i-2)*0.19,0,0.01),Vector3(0.008,0.435,0.007),BLACK,"bakelite")
    for i in range(-5,6):
        P.box(body,Vector3(i*0.09,-0.14,0.391),Vector3(0.014,0.093 if i % 5 == 0 else 0.053,0.01),PAPER,"bakelite")
    P.text(body,Vector3(-2.025,0.04,0.327),"A",0.47,INK,0,false)
    P.text(body,Vector3(2.016,0.04,0.327),"60",0.32,INK,0,false)
    P.text(body,Vector3(0,-0.552,0.344),"N O R M A L     /     T Y P E   I",0.099,PAPER,0,false)
    for side in [-1.0,1.0]:
        _screw(body,2.4*side,1.39,0.276)
        _screw(body,2.4*side,-1.39,0.276)
        for i in 11:
            P.box(body,Vector3(side*(1.80+i*0.044),-1.15,0.295),Vector3(0.019,0.55,0.023),EDGE,"bakelite")
    plate(body,Vector3(0,-1.236,0.332),3.42,0.76,0.16,0.095,Color("232929"))
    for x in [-1.29,-0.76,0.76,1.29]:
        disc(body,Vector3(x,-1.325,0.425),0.103,0.012,Color("0c1616"))
        rim(body,Vector3(x,-1.325,0.431),0.106,0.014,EDGE)
    _screw(body,0,-1.11,0.422)
    for i in 38:
        P.box(body,Vector3(-2.19+i*0.118,1.46,0.277),Vector3(0.045,0.012,0.006),EDGE,"bakelite")
    return body
