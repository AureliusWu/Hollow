extends RefCounted
## Visual-only, one surface per plug. Reuse a single indexed mesh per line,
## with a different number of ivory ridges and front-facing index strokes.
static var meshes: Dictionary = {}

static func shape(line: int) -> ArrayMesh:
    var count := clampi(line + 1, 1, 3)
    if meshes.has(count):
        return meshes[count]
    var vertices := PackedVector3Array()
    var normals := PackedVector3Array()
    var indices := PackedInt32Array()
    # Sleeves seat over the existing 33 mm radius Bakelite barrel.
    # Revolve an asymmetric chamfered ridge about the socket's +Z axis.
    for k in count:
        var middle := -.010 - .023 * k
        var rz := [Vector2(.032, middle-.006), Vector2(.039, middle-.006),
            Vector2(.042, middle-.003), Vector2(.042, middle+.003),
            Vector2(.039, middle+.006), Vector2(.032, middle+.006)]
        for j in range(rz.size()-1):
            var a: Vector2 = rz[j]
            var b: Vector2 = rz[j+1]
            var section := Vector2(b.y-a.y, a.x-b.x).normalized()
            var first := vertices.size()
            for i in range(17):
                var angle := TAU * float(i % 16) / 16.0
                var radial := Vector3(cos(angle),sin(angle),0.0)
                var norm := radial*section.x + Vector3.BACK*section.y
                vertices.append(radial*a.x+Vector3.BACK*a.y)
                vertices.append(radial*b.x+Vector3.BACK*b.y)
                normals.append(norm)
                normals.append(norm)
            for i in 16:
                var q := first + 2*i
                indices.append_array(PackedInt32Array([q,q+1,q+2, q+2,q+1,q+3]))
    # Front-facing enamel index inserts remain distinguishable looking along Z;
    # place them on the end cap, away from the exiting cable's central circle.
    for i in count:
        var angle := PI*.5 + (i - .5*(count-1))*TAU/7.
        var radial := Vector3(cos(angle),sin(angle),0.)
        var tangent := Vector3(-sin(angle),cos(angle),0.)
        var inner := radial*.021+Vector3.BACK*.0208
        var outer := radial*.032+Vector3.BACK*.0208
        var first := vertices.size()
        for point in [inner-tangent*.0037,inner+tangent*.0037,outer+tangent*.0037,outer-tangent*.0037]:
            vertices.append(point)
            normals.append(Vector3.BACK)
        indices.append_array(PackedInt32Array([first,first+1,first+2, first,first+2,first+3]))
    var arrays := []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX]=vertices
    arrays[Mesh.ARRAY_NORMAL]=normals
    arrays[Mesh.ARRAY_INDEX]=indices
    var mesh := ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
    mesh.resource_name="PatchGrip_%d" % count
    meshes[count]=mesh
    return mesh
