extends RefCounted
## The ferry and the loaned coat recur in children's drawings. These surfaces
## are local decoration, never a substitute for an inspectable case record.
const P = preload("res://scripts/sets/prop.gd")
const Print = preload("res://scripts/sets/print.gd")
const PLATES = preload("res://assets/atelier/keepsakes.png")
const LACQUER := Color("682417")
const INK := Color("184341")
const TIMBER := Color("432a1c")
const GOLD := Color("c88d48")

static func _plate(root: Node3D, index: int, at: Vector3, width: float, emission: float) -> MeshInstance3D:
    var rect := Rect2(.5*(index%2)+.004,.5*floori(index/2.)+.004,.492,.492)
    return Print.hang(root,PLATES,at,Vector2.ONE*width,0,emission,rect)

static func classroom(root: Node3D) -> void:
    var board:=P.group(root,"CrayonStudies",Vector3(-3.441,2.224,5.757),PI)
    P.box(board,Vector3.ZERO,Vector3(3.624,2.011,.087),P.WOOD)
    P.box(board,Vector3(0,0,.045),Vector3(3.528,1.91,.02),INK,"fabric")
    P.text(board,Vector3(0,.743,.071),"画一画   ·   回家的路",.216,P.IVORY)
    for i in 2:
        var x:=.844*(2*i-1)
        var piece:=P.group(board,"SchoolWork"+str(i),Vector3(x,-.095,.077))
        piece.rotation.z=.015 if i==0 else -.029
        P.box(piece,Vector3.ZERO,Vector3(1.349,1.358,.014),P.IVORY,"paper")
        _plate(piece,2+i,Vector3(0,0,.011),1.308,.19)
        for s in [-1.,1.]:
            var pin:=Vector3(.59*s,.62,.017)
            P.cylinder(piece,pin,.021,.035,P.RED if not i else P.BRASS).rotation.x=PI/2
        P.text(board,Vector3(x,-.858,.074),"对岸的船" if not i else "下雨以前",.102)
    P.light(board,Vector3(0,.688,1.07),Color("ffe2ad"),1.1,3.48)
    var box:=P.group(root,"Crayons",Vector3(-3.166,.838,3.107),-.23)
    P.box(box,Vector3.ZERO,Vector3(.244,.013,.158),P.IVORY,"paper")
    P.box(box,Vector3(0,.026,-.073),Vector3(.246,.05,.01),P.TEAL,"paper")
    var colors:=[P.RED,GOLD,INK,Color("205588"),Color("dd5f2d"),P.BRASS,P.TEAL,P.IVORY]
    for i in 8:
        var a:=Vector3(-.098+i*.027,.019,-.062)
        if i==4:
            a=Vector3(.073,.004,.103)
        var end:=a+Vector3(.058 if i==4 else 0.,0,.101+.005*cos(i))
        P.line(box,a,end,.011,colors[i],"paper")
        P.line(box,a.lerp(end,.095),a.lerp(end,.63),.0116,P.IVORY,"paper")
        P.line(box,end,end+(end-a)*.142,.011,colors[i],"paper",.005)

static func shrine(root: Node3D) -> void:
    var hall:=P.group(root,"GildedWood",Vector3.ZERO)
    for s in [-1.,1.]:
        var panel:=P.group(hall,"Cranes" if s<0 else "Lotus",Vector3(s*3.48,2.26,-5.46))
        P.box(panel,Vector3.ZERO,Vector3(1.748,1.745,.108),TIMBER)
        _plate(panel,0 if s<0 else 1,Vector3(0,0,.057),1.604,.126)
        for i in 4:
            var rail:=P.group(panel,"",Vector3.ZERO)
            rail.rotation.z=i*PI/2.
            P.box(rail,Vector3(0,.829,.057),Vector3(1.694,.062,.084),LACQUER)
            P.line(rail,Vector3(-.825,.805,.086),Vector3(.825,.805,.086),.012,GOLD)
        P.light(panel,Vector3(0,-.42,1.25),Color("ffb059"),.88,2.92)
        var leaf:=P.group(hall,"",Vector3(s*5.112,.902,-.42),-PI/2*s)
        P.box(leaf,Vector3(0,.04,0),Vector3(2.96,.089,.655),LACQUER)
        for i in range(-3,4):
            var base:=Vector3(i*.401,.086,.037*sin(i*5.))
            var height:=.11*(1+((i+5)*3)%4)
            P.cylinder(leaf,base+Vector3.UP*.043,.117,.086,GOLD,"brass",.069)
            P.cylinder(leaf,base+Vector3.UP*(.079+.5*height),.061,height,Color("95221b"),"paper")
            P.luminous(P.globe(leaf,base+Vector3.UP*(height+.127),Vector3(.041,.117,.042),P.IVORY,""),Color("ffa13c"),3.87)
        P.light(leaf,Vector3(0,.582,.135),Color("ff8032"),1.42,3.24)
        for k in 2:
            var at:=Vector3(s*(2.047+.562*k),3.426,-2.51)
            _coil(hall,at,1. if not k else .516)
        _ribbons(hall,Vector3(4.395*s,3.074,2.711),s)
        _ribbons(hall,Vector3(4.395*s,3.096,-2.694),s)

# Sweep once and share the mesh across the four coils. No CSG or physics
# objects are required when revisiting the hall.
static var coil_mesh: ArrayMesh
static func _bake_coil() -> ArrayMesh:
    var tool:=SurfaceTool.new()
    tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    var last:=PackedVector3Array()
    for i in 225:
        var t:=i/224.
        var r:=.036+.287*t
        var radial:=Vector3(cos(t*TAU*8),0,sin(t*TAU*8))
        var at:=radial*r-Vector3.UP*(.123+.475*t)
        var ring:=PackedVector3Array()
        for j in 7:
            var a:=j*TAU/7.
            ring.append(at+.0135*(cos(a)*radial+sin(a)*Vector3.UP))
        if i:
            for j in 7:
                var k:=(j+1)%7
                for point:Vector3 in [last[j],ring[j],ring[k],last[j],ring[k],last[k]]:
                    tool.add_vertex(point)
        last=ring
    tool.generate_normals()
    tool.index()
    return tool.commit()

static func _coil(root: Node3D, at: Vector3, size: float) -> void:
    var hanger:=P.group(root,"",at)
    hanger.scale=Vector3.ONE*size
    P.line(hanger,Vector3.UP*.18,Vector3.DOWN*.14,.012,GOLD)
    if not coil_mesh:
        coil_mesh=_bake_coil()
    P.obj(hanger,Vector3.ZERO,coil_mesh,Color("c47b3d"),"paper")
    P.luminous(P.globe(hanger,Vector3(.323,-.598,0),Vector3.ONE*.035,P.IVORY,""),Color("ff5521"),2.4)
    P.line(hanger,Vector3(0,-.106,0),Vector3(0,-.502,0),.004,P.RED,"fabric")
    P.box(hanger,Vector3(0,-.65,0),Vector3(.109,.296,.009),LACQUER,"paper")
    P.text(hanger,Vector3(0,-.654,.008),"平\n安",.066,GOLD)

static func _ribbons(root: Node3D, at: Vector3, side: float) -> void:
    var knot:=P.group(root,"",at,0 if at.z>0. else PI)
    for i in 3:
        var start:=Vector3((i-1)*.069,0.,.012*i)
        var middle:=start+Vector3(.081*side,-.297-.044*i,.034)
        var tail:=middle+Vector3(sin(i*6.7)*.111,-.323-.071*i,.054)
        for pair in [[start,middle],[middle,tail]]:
            var d:Vector3=pair[1]-pair[0]
            var silk:=P.box(knot,(pair[0]+pair[1])*.5,Vector3(.064,d.length()+.01,.006),P.RED if i else LACQUER,"fabric")
            silk.quaternion=Quaternion(Vector3.DOWN,d.normalized())
        P.ring(knot,tail,.029,.006,P.BRASS).rotation.x=PI/2
    P.globe(knot,Vector3.ZERO,Vector3(.24,.139,.089),P.RED,"fabric")
