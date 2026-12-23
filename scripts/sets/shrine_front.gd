extends RefCounted
## Overview: same street landmark and size; one typeset column on each strip.
## Surface detail is geometry; writing is real, font-backed world-space text.
const P = preload("res://scripts/sets/prop.gd")
const Rows = preload("res://scripts/sets/static_rows.gd")
const Finish = preload("res://scripts/radio_finishes.gd")
const L = preload("res://scripts/landmarks.gd")
const TILE := Color("52605a")
const PAPER := Color("933c32")
const INK := Color("f2d89e")

static func build(root: Node3D) -> void:
    var gate := P.group(root,"ShrineGateway",Vector3(0,0,L.SHRINE_DOOR.z))
    # This is still the real, original solid wall. Applied ornament must not
    # interfere with the unchanged enter_shrine sight line through the doors.
    P.box(gate,Vector3(0,2.90,-0.85),Vector3(10.8,5.8,1.28),Color("75776b"),"plaster",true)
    P.box(gate,Vector3(0,1.45,-0.135),Vector3(2.82,2.9,0.12),Color("584337"),"wood")
    for side: float in [-1.0,1.0]:
        # Stone feet, timber posts and lintel overlap at their joints.
        P.box(gate,Vector3(side*1.51,0.18,0.06),Vector3(0.35,0.36,0.32),Color("64665b"),"concrete")
        P.box(gate,Vector3(side*1.51,1.70,0.06),Vector3(0.235,2.68,0.22),Color.WHITE,"shrine_lacquer")
        var dx := side * 0.695
        P.box(gate,Vector3(dx,1.44,-0.053),Vector3(1.38,2.82,0.062),Color.WHITE,"shrine_lacquer")
        for edge: float in [-1.0,1.0]:
            P.box(gate,Vector3(dx+edge*0.56,1.45,-0.005),Vector3(0.060,2.64,0.046),Color("614133"),"wood")
        for h: float in [0.16,1.06,2.77]:
            P.box(gate,Vector3(dx,h,-0.001),Vector3(1.18,0.072,0.044),Color("624438"),"wood")
        # The old wall was one featureless block; its splash course is below
        # waist height, dies into the gateway and never covers the notices.
        P.box(gate,Vector3(side*3.52,0.247,-0.167),Vector3(3.72,0.49,0.135),Color("575b50"),"concrete")
        P.box(gate,Vector3(side*3.52,0.51,-0.154),Vector3(3.75,0.055,0.16),Color("787967"),"concrete")
    P.box(gate,Vector3(0,3.04,0.06),Vector3(3.38,0.22,0.25),Color.WHITE,"shrine_lacquer")
    P.box(gate,Vector3(0,5.82,-0.85),Vector3(11.7,0.20,1.54),Color("51544c"),"concrete")
    var plaque := P.group(gate,"ShrineNameboard",Vector3(0,3.89,0.08))
    P.box(plaque,Vector3.ZERO,Vector3(2.30,0.59,0.13),Color("523f33"),"wood")
    P.box(plaque,Vector3(0,0,0.064),Vector3(2.19,0.48,0.045),Color("333c34"),"wood")
    P.text(plaque,Vector3(0,0,0.094),"怀 声 祠",0.31,INK)
    _couplet(gate,-1.93,"勿应夜名","LeftCouplet")
    _couplet(gate,1.93,"封声静听","RightCouplet")

static func _couplet(parent: Node3D,x: float,phrase: String,id: String) -> void:
    var panel := P.group(parent,id,Vector3(x,1.94,-0.119))
    P.box(panel,Vector3(0,0,-0.023),Vector3(0.57,2.34,0.046),Color("4e3730"),"wood")
    P.box(panel,Vector3(0,0,0.002),Vector3(0.526,2.29,0.010),PAPER,"paper")
    var glyphs := PackedStringArray()
    for glyph in phrase:
        glyphs.append(glyph)
    var label := P.text(panel,Vector3(0,0,0.013),"\n".join(glyphs),0.318,INK)
    label.name = "Inscription"
    label.autowrap_mode = TextServer.AUTOWRAP_OFF
    label.line_spacing = 8.0
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

## Individual tapered half-round tile caps. Unlike a complete cylinder they
## sit ON the roof, and front lips cast a shadow on the course below.
static func _cap_tile() -> ArrayMesh:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    const SECTORS := 8
    for j in SECTORS:
        var a := PI*float(j)/float(SECTORS)
        var b := PI*float(j+1)/float(SECTORS)
        # Front of the tile (downhill, +Z) is wider than the tail under the next row.
        var af := Vector3(0.101*cos(a),0.067*sin(a),0.228)
        var bf := Vector3(0.101*cos(b),0.067*sin(b),0.228)
        var ab := Vector3(0.082*cos(a),0.051*sin(a),-0.228)
        var bb := Vector3(0.082*cos(b),0.051*sin(b),-0.228)
        var norm := Vector3(cos((a+b)*0.5),sin((a+b)*0.5)*1.35,0).normalized()
        for v: Vector3 in [af,bf,bb,af,bb,ab]:
            st.set_normal(norm)
            st.set_uv(Vector2(v.x*4+0.5,v.z*2+0.5))
            st.add_vertex(v)
        # Fully closed fired-clay end with a shallow projecting lip. Both
        # ends matter: from street level the rear courses silhouette on sky.
        var af_lip := af + Vector3(0,0,0.008)
        var bf_lip := bf + Vector3(0,0,0.008)
        var front_foot := Vector3(0,-0.012,af_lip.z)
        _triangle(st,af_lip,front_foot,bf_lip,Vector3.BACK)
        _triangle(st,af,bf_lip,af_lip,norm)
        _triangle(st,af,bf,bf_lip,norm)
        var back_foot := Vector3(0,-0.012,ab.z)
        _triangle(st,ab,bb,back_foot,Vector3.FORWARD)
    # Close the underside as viewed from beneath the eave. Two sloped
    # half-planes meet at the lowered centre of the two end faces.
    var front := Vector3(0,-0.012,0.236)
    var back := Vector3(0,-0.012,-0.228)
    for side: float in [-1.0,1.0]:
        var f := Vector3(side*0.101,0,front.z)
        var b := Vector3(side*0.082,0,back.z)
        if side > 0:
            _triangle(st,front,f,b,Vector3.DOWN)
            _triangle(st,front,b,back,Vector3.DOWN)
        else:
            _triangle(st,front,b,f,Vector3.DOWN)
            _triangle(st,front,back,b,Vector3.DOWN)
    return st.commit()

static func _triangle(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,normal: Vector3) -> void:
    for v: Vector3 in [a,b,c]:
        st.set_normal(normal)
        st.set_uv(Vector2(v.x*4+0.5,v.y*6+0.25))
        st.add_vertex(v)

static func roof(gate: Node3D) -> void:
    var caps := [[], []]
    var pans := []
    var brackets := []
    var pitch := atan2(0.99,2.56)
    var slope := Basis(Vector3.RIGHT,pitch)
    for i in range(-23,24):
        var x := 0.25*i
        var lifted := pow(absf(x)/5.75,4)*0.55
        pans.append(Transform3D(slope,Vector3(x,6.255+lifted,0)))
        for course in 7:
            var z := (float(course)-3.0)*0.38
            var center := Vector3(x,6.321+lifted-z*tan(pitch),z)
            caps[int((i*19+course*3+63)%11==0)].append(Transform3D(slope,center))
        if i%3==0 and absf(x)<5.4:
            brackets.append(Transform3D(Basis.IDENTITY,Vector3(x,5.17,0.37)))
    var cap := _cap_tile()
    Rows.draw(gate,"TileCaps",cap,Finish.get_finish("roof_clay",TILE),caps[0])
    Rows.draw(gate,"SmokeDarkenedCaps",cap,Finish.get_finish("roof_clay",Color("45514c")),caps[1])
    Rows.draw(gate,"TilePans",P.block(Vector3(0.252,0.095,2.91)),Finish.get_finish("roof_clay",Color("43504a")),pans)
    Rows.draw(gate,"RafterFeet",P.block(Vector3(0.16,0.28,1.24)),Finish.get_finish("wood",Color("684637")),brackets)
