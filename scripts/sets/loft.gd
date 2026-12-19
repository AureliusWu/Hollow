extends RefCounted
## Original sculpted silhouettes. A ring is [height, half width, half depth, z displacement].
const P = preload("res://scripts/sets/prop.gd")
static var surfaces := {}

static func _material(tint: Color) -> StandardMaterial3D:
    var key := tint.to_html()
    if not surfaces.has(key):
        var mat := StandardMaterial3D.new()
        mat.albedo_color = tint
        mat.roughness = 0.85
        mat.metallic_specular = 0.25
        mat.cull_mode = BaseMaterial3D.CULL_DISABLED
        surfaces[key] = mat
    return surfaces[key]

static func loft(root: Node3D, at: Vector3, rings: Array, color: Color, segments := 24, folds := 0.0) -> MeshInstance3D:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    for row in rings.size():
        var section: Array = rings[row]
        for col in segments:
            var angle := TAU*col/segments
            var drape := 1.0 + folds*sin(7*angle+section[0]*2.9)*sin(4*angle+section[0]*1.8)
            var point := Vector3(sin(angle)*section[1]*drape,section[0],cos(angle)*section[2]*drape+section[3])
            st.add_vertex(point)
            if row == 0:
                continue
            var a := (row-1)*segments + col
            var b := (row-1)*segments + (col+1)%segments
            for index in [a, a+segments, b+segments, a, b+segments, b]:
                st.add_index(index)
    st.generate_normals()
    var node := P.obj(root,at,st.commit(),color,"")
    node.material_override = _material(color)
    return node
