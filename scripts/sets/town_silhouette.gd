extends RefCounted
## Distant houses occupy the original 13 northern and 12 flank footprints.
## Street-facing clerestories are never doors; everything in this module is scenery.
const P = preload("res://scripts/sets/prop.gd")
const Rows = preload("res://scripts/sets/static_rows.gd")
const Finish = preload("res://scripts/radio_finishes.gd")

# Unit mesh scales are in metres. Rotate in house-local space before placing.
static func _block(parts: Dictionary, key: String, home: Transform3D, at: Vector3, size: Vector3, tilt := 0.0) -> void:
    var basis := Basis(Vector3.BACK,tilt) * Basis.from_scale(size)
    parts[key].append(home * Transform3D(basis,at))

static func _house(parts: Dictionary, center: Vector3, yaw: float, w: float, d: float, h: float, idx: int) -> void:
    var home := Transform3D(Basis(Vector3.UP,yaw),center)
    var wall := "lime" if idx % 3 != 0 else "warm_lime"
    _block(parts,wall,home,Vector3(0,h*0.5,0),Vector3(w,h,d))
    var front := d*0.5
    if idx % 4 == 1:
        # Later repaired concrete roofs are flat with a raised parapet, not a single
        # floating slab. They break the run of older house gables along the skyline.
        _block(parts,"stone",home,Vector3(0,h+0.05,0),Vector3(w+0.24,0.13,d+0.26))
        _block(parts,wall,home,Vector3(0,h+0.18,front-0.08),Vector3(w,0.24,0.16))
        _block(parts,"stone",home,Vector3(0,h+0.31,front-0.08),Vector3(w+0.12,0.065,0.24))
        for side: float in [-1.,1.]:
            _block(parts,wall,home,Vector3(side*(w/2-0.08),h+0.18,0),Vector3(0.16,0.24,d))
    else:
        var run := 0.5*w
        var rise := minf(1.57,run*(0.38+0.045*(idx%3)))
        # The two solid gable ends meet the *undersides* of the two roof slabs.
        parts["gable"].append(home*Transform3D(Basis.from_scale(Vector3(w,rise,d)),Vector3(0,h,0)))
        var pitch := atan2(rise,run)
        var extended := run+0.24
        for side: float in [-1.,1.]:
            _block(parts,"tile",home,
                Vector3(side*extended*0.5,h+rise-tan(pitch)*extended*0.5+0.047,0),
                Vector3(extended/cos(pitch)+0.035,0.095,d+0.47),-side*pitch)
        _block(parts,"tile",home,Vector3(0,h+rise+0.109,0),Vector3(0.17,0.14,d+0.50))
        if idx % 3 == 0:
            var flue_x := w*0.217
            var foot_y := h+rise-tan(pitch)*flue_x
            _block(parts,"stone",home,Vector3(flue_x,foot_y+0.21,-d*0.16),Vector3(0.34,0.62,0.39))
            _block(parts,"stone",home,Vector3(flue_x,foot_y+0.55,-d*0.16),Vector3(0.46,0.10,0.52))
    # Paired opaque upper sashes have visible wall below: never imply playable interiors.
    var wy := h-0.91
    var count := 2 if w<7.0 else 3
    for n in count:
        var wx := (float(n)-float(count-1)*0.5) * (1.52 if count==2 else 2.21)
        _block(parts,"window",home,Vector3(wx,wy,front+0.018),Vector3(0.84,1.02,0.06))
        _block(parts,"joinery",home,Vector3(wx,wy,front+0.054),Vector3(0.06,1.02,0.044))
        _block(parts,"joinery",home,Vector3(wx,wy+0.16,front+0.055),Vector3(0.84,0.065,0.041))
        _block(parts,"stone",home,Vector3(wx,wy-0.55,front+0.07),Vector3(1.03,0.085,0.20))

## A roof triangle in local XY. Only the two end walls matter; side walls are
## already the covered, opaque underside of the roof and the original building.
static func _gable_ends() -> ArrayMesh:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    for z: float in [0.5,-0.5]:
        var sign_z := signf(z)
        var verts := [Vector3(-0.5*sign_z,0,z),Vector3(0,1,z),Vector3(0.5*sign_z,0,z)]
        for pt: Vector3 in verts:
            st.set_normal(Vector3(0,0,sign_z))
            st.set_uv(Vector2(pt.x+0.5,1.-pt.y))
            st.add_vertex(pt)
    return st.commit()

static func _cap_boundary(parts: Dictionary, home: Transform3D, length: float, inner_z: float) -> void:
    # Original wall top: 3.40 m. Thin non-colliding dressing stays on its solid
    # face, never across the walking lane. Local +Z faces the player.
    _block(parts,"stone",home,Vector3(0,3.38,0),Vector3(length,0.09,0.72))
    _block(parts,"tile",home,Vector3(0,3.46,0),Vector3(length+0.08,0.10,0.76))
    var bays := maxi(1, roundi(length/3.5))
    for i in bays+1:
        var x := lerpf(-length*0.5+0.14,length*0.5-0.14,float(i)/float(bays))
        _block(parts,"warm_lime",home,Vector3(x,1.67,inner_z),Vector3(0.28,3.32,0.10))
        _block(parts,"stone",home,Vector3(x,3.52,0),Vector3(0.41,0.14,0.79))
    _block(parts,"stone",home,Vector3(0,0.25,inner_z),Vector3(length,0.50,0.045))

static func build(parent: Node3D) -> void:
    var root := P.group(parent,"ChapterOneTownEdge",Vector3.ZERO)
    var parts := {"lime":[],"warm_lime":[],"stone":[],"tile":[],"gable":[],"window":[],"joinery":[]}
    for i in range(-6,7):
        var h := 5.1+3.3*sin(i*3.404)+(1.0 if i%2==0 else 0.0)
        _house(parts,Vector3(i*4.6,0,-47.5-2.0*(i%3)),0,4.45,6.08,h,i+6)
    for s: float in [-1.,1.]:
        for i in 6:
            var h := 6.2+3.1*sin(i*1.44)
            _house(parts,Vector3(s*20,0,-27+i*10),-s*PI*0.5,9.64,9.92,h,i+(13 if s<0 else 19))
    # Dress only the pre-existing north wall and its western return.
    _cap_boundary(parts,Transform3D(Basis.IDENTITY,Vector3(0,0,-40)),27.35,0.323)
    _cap_boundary(parts,Transform3D(Basis(Vector3.UP,PI/2),Vector3(-14,0,-32.94)),13.45,0.321)
    var unit := P.block(Vector3.ONE)
    Rows.draw(root,"Limewall",unit,Finish.get_finish("plaster",Color("8a9386")),parts.lime)
    Rows.draw(root,"PatchedLime",unit,Finish.get_finish("plaster",Color("9a9886")),parts.warm_lime)
    Rows.draw(root,"WallCapsAndSills",unit,Finish.get_finish("concrete",Color("767d72")),parts.stone)
    Rows.draw(root,"TileRoofs",unit,Finish.get_finish("roof_clay",Color("485855")),parts.tile)
    Rows.draw(root,"ClosedGables",_gable_ends(),Finish.get_finish("plaster",Color("818a7c")),parts.gable)
    Rows.draw(root,"UnlitWindows",unit,Finish.get_finish("wood",Color("354442")),parts.window)
    Rows.draw(root,"SashTimber",unit,Finish.get_finish("wood",Color("777568")),parts.joinery)
