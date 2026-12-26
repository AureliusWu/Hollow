extends RefCounted
## Branching trunks and folded leaves, combined into one mesh per crown.
const P = preload("res://scripts/sets/prop.gd")

static func _leaf(st: SurfaceTool, point: Vector3, axis: Vector3, across: Vector3, color: Color) -> void:
    var mid := point + axis * 0.48
    var tip := point + axis
    var a := mid + across
    var b := mid - across
    var ridge := mid + Vector3(0, across.length() * 0.42, 0)
    st.set_color(color)
    for v in [point, ridge, a, a, ridge, tip, point, b, ridge, b, tip, ridge]:
        st.add_vertex(v)

# Five stable tree seeds in this town. Keep immutable meshes and branch
# coordinates, never nodes or physics RIDs from a previous visit.
static var crowns: Dictionary = {}

static func _mesh(st: SurfaceTool) -> ArrayMesh:
    st.generate_normals()
    var mat := StandardMaterial3D.new()
    mat.vertex_color_use_as_albedo = true
    mat.vertex_color_is_srgb = true
    mat.roughness = 0.96
    mat.cull_mode = BaseMaterial3D.CULL_DISABLED
    st.set_material(mat)
    return st.commit()

static func tree(root: Node3D, at: Vector3, factor: float, seed_value: int, collide := true) -> void:
    var tree := P.group(root,"",at)
    var rng := RandomNumberGenerator.new()
    rng.seed = seed_value
    var bark := Color("453b2b")
    var foot := Vector3(0,0,0)
    var joint := Vector3(0.14,1.42,-0.08) * factor
    var fork := Vector3(0.04,2.58,0.14) * factor
    # Bury the two cut faces at the bend, especially at the workshop door.
    P.line(tree,foot,joint.lerp(foot,-.036),0.235*factor,bark,"wood",0.145*factor)
    P.line(tree,joint.lerp(fork,-.042),fork,0.15*factor,bark,"wood",0.124*factor)
    if collide:
        P.solid(tree,Vector3(0.07,1,0),Vector3(0.35*factor,2,0.33*factor))
    var key := Vector2(seed_value, factor)
    if not crowns.has(key):
        crowns[key] = _crown(fork, factor, rng)
    var spec: Dictionary = crowns[key]
    P.obj(tree, Vector3.ZERO, spec.timber, bark, "wood").name = "Branches"
    P.obj(tree, Vector3.ZERO, spec.mesh, Color.WHITE, "")

static func _crown(fork: Vector3, factor: float, rng: RandomNumberGenerator) -> Dictionary:
    var branches: Array = []
    var brush := SurfaceTool.new()
    brush.begin(Mesh.PRIMITIVE_TRIANGLES)
    for i in 9:
        var angle := i*2.4 + rng.randf_range(-0.22,0.22)
        var distance := rng.randf_range(0.65,2.32) * factor
        var canopy := fork + Vector3(cos(angle)*distance, 3.7*factor - distance, sin(angle)*distance)
        var elbow := fork.lerp(canopy,0.62) + Vector3(0,-0.32,0.05)*factor
        branches.append([fork, elbow, 0.088 * factor, 0.052 * factor, 10])
        branches.append([elbow, canopy, 0.058 * factor, 0.022 * factor, 10])
        for j in 4:
            var c := canopy + Vector3(rng.randf_range(-0.96,0.96),rng.randf_range(-0.57,0.78),rng.randf_range(-0.94,0.94))*factor
            branches.append([elbow, c, 0.029 * factor, 0.009 * factor, 6])
            for k in 80:
                var phi := rng.randf_range(0,TAU)
                var unit := Vector3(cos(phi),rng.randf_range(-0.91,0.74),sin(phi))
                var pt := c + unit*rng.randf_range(0.02,0.84)*factor
                var tint := Color("1a3622").lerp(Color("829646"),rng.randf_range(0,0.72) + unit.y*0.22)
                var axis := (unit + Vector3(0,-0.23,0)) * rng.randf_range(0.16,0.44) * factor
                var side := Vector3(-unit.z,rng.randf_range(-0.8,0.8),unit.x) * rng.randf_range(0.064,0.17) * factor
                _leaf(brush,pt,axis,side,tint)
    # Every branch shares the bark finish. Merge only thin offshoots in
    # tree-local space. Trunks, collisions and the leaf mesh stay independent.
    # Avoid allocating 54 individual shadow casters per tree and per camera.
    var timber := SurfaceTool.new()
    timber.begin(Mesh.PRIMITIVE_TRIANGLES)
    for segment: Array in branches:
        var a: Vector3 = segment[0]
        var b: Vector3 = segment[1]
        var twig := CylinderMesh.new()
        twig.height = a.distance_to(b)
        twig.bottom_radius = segment[2]
        twig.top_radius = segment[3]
        twig.radial_segments = segment[4]
        twig.rings = 1
        var rotation := Basis(Quaternion(Vector3.UP, (b-a).normalized()))
        timber.append_from(twig, 0, Transform3D(rotation, (a+b)*.5))
    return {"mesh": _mesh(brush), "timber": timber.commit()}

static func planter(parent: Node3D, at: Vector3, size: float, seed_value: int) -> void:
    preload("res://scripts/sets/courtyard.gd").planter(parent, at, size, seed_value)
