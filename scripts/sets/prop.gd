extends RefCounted
## Reusable centimetre-scale detail, with separate visible and collision geometry.
const Finish = preload("res://scripts/radio_finishes.gd")
const Ink = preload("res://scripts/ui/ink.gd")
const WOOD := Color("714631")
const IVORY := Color("efdaa8")
const BLACK := Color("1d2929")
const TEAL := Color("265659")
const RED := Color("994032")
const STEEL := Color("636660")
const BRASS := Color("c79b51")
static var lamps: Dictionary = {}
static var blocks: Dictionary = {}
# Cache topology only: transforms, collision and materials stay per-instance.
# A FIFO limit lets procedural, continually changing dimensions be forgotten.
const CURVE_CAPACITY := 512
static var curves: Dictionary = {}
static var curve_slots: Array = []
static var curve_slot := 0

static func _remember_curve(key: Array, shape: PrimitiveMesh) -> void:
    if curve_slots.size() < CURVE_CAPACITY:
        curve_slots.append(key)
    else:
        curves.erase(curve_slots[curve_slot])
        curve_slots[curve_slot] = key
        curve_slot = (curve_slot + 1) % CURVE_CAPACITY
    curves[key] = shape

static func block(extent: Vector3) -> BoxMesh:
    if not blocks.has(extent):
        var mesh := BoxMesh.new()
        mesh.size = extent
        blocks[extent] = mesh
    return blocks[extent]

static func group(parent: Node3D, label: String, at: Vector3, spin := 0.0) -> Node3D:
    var root := Node3D.new()
    if label != "":
        root.name = label
    root.position = at
    root.rotation.y = spin
    parent.add_child(root)
    return root

static func solid(parent: Node3D, pos: Vector3, extent: Vector3) -> StaticBody3D:
    var body := StaticBody3D.new()
    var shape := CollisionShape3D.new()
    var box_shape := BoxShape3D.new()
    box_shape.size = extent
    shape.shape = box_shape
    body.position = pos
    body.collision_layer = 1
    body.collision_mask = 0
    body.add_child(shape)
    parent.add_child(body)
    return body

static func obj(parent: Node3D, at: Vector3, mesh: Mesh, tint: Color, kind: String) -> MeshInstance3D:
    var item := MeshInstance3D.new()
    item.mesh = mesh
    item.position = at
    if kind != "":
        item.material_override = Finish.get_finish(kind, tint)
    parent.add_child(item)
    return item

static func box(parent: Node3D, at: Vector3, extent: Vector3, tint: Color, kind := "wood", collision := false) -> MeshInstance3D:
    var item := obj(parent, at, block(extent), tint, kind)
    if collision:
        solid(parent, at, extent)
    return item

static func cylinder(parent: Node3D, at: Vector3, r: float, h: float, tint: Color, kind := "brass", top := -1.0, sides := 20) -> MeshInstance3D:
    var upper := top if top >= 0 else r
    var key := [0, r, upper, h, sides]
    var mesh: CylinderMesh = curves.get(key)
    if mesh == null:
        mesh = CylinderMesh.new()
        mesh.bottom_radius = r
        mesh.top_radius = upper
        mesh.height = h
        mesh.radial_segments = sides
        mesh.rings = 1
        _remember_curve(key, mesh)
    return obj(parent, at, mesh, tint, kind)

static func line(parent: Node3D, a: Vector3, b: Vector3, r: float, color: Color, kind := "steel", end_r := -1.0, sides := 10) -> MeshInstance3D:
    var node := cylinder(parent, (a + b) * 0.5, r, a.distance_to(b), color, kind, end_r, sides)
    node.quaternion = Quaternion(Vector3.UP, (b - a).normalized())
    return node

static func globe(parent: Node3D, at: Vector3, size: Vector3, tint: Color, kind := "bakelite", sides := 24) -> MeshInstance3D:
    var key := [1, sides]
    var shape: SphereMesh = curves.get(key)
    if shape == null:
        shape = SphereMesh.new()
        shape.radius = 0.5
        shape.height = 1.0
        shape.radial_segments = sides
        shape.rings = sides / 2
        _remember_curve(key, shape)
    var node := obj(parent, at, shape, tint, kind)
    node.scale = size
    return node

static func ring(parent: Node3D, at: Vector3, r: float, radius: float, tint: Color, kind := "steel") -> MeshInstance3D:
    var key := [2, r, radius]
    var mesh: TorusMesh = curves.get(key)
    if mesh == null:
        mesh = TorusMesh.new()
        mesh.inner_radius = r - radius
        mesh.outer_radius = r + radius
        mesh.rings = 36
        mesh.ring_segments = 8
        _remember_curve(key, mesh)
    return obj(parent, at, mesh, tint, kind)

static func text(parent: Node3D, at: Vector3, words: String, height: float, tint := IVORY, spin := 0.0, title := true) -> Label3D:
    var node := Label3D.new()
    node.text = words
    node.font = Ink.TITLE if title else Ink.BODY
    node.font_size = 60
    node.modulate = tint
    node.pixel_size = height / 60
    node.position = at
    node.rotation.y = spin
    node.outline_size = 0
    node.billboard = BaseMaterial3D.BILLBOARD_DISABLED
    node.double_sided = false
    node.render_priority = 2
    parent.add_child(node)
    return node

static func luminous(item: MeshInstance3D, color: Color, power := 1.0) -> MeshInstance3D:
    var key := color.to_html() + str(power)
    if not lamps.has(key):
        var material := StandardMaterial3D.new()
        material.albedo_color = color
        material.emission_enabled = true
        material.emission = color
        material.emission_energy_multiplier = power
        lamps[key] = material
    item.material_override = lamps[key]
    item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    return item

static func light(parent: Node3D, at: Vector3, color: Color, strength: float, reach: float, shadows := false) -> OmniLight3D:
    var lamp := OmniLight3D.new()
    lamp.position = at
    lamp.light_color = color
    lamp.light_energy = strength
    lamp.omni_range = reach
    lamp.shadow_enabled = shadows
    lamp.light_size = 0.12
    parent.add_child(lamp)
    return lamp

static func pendant(parent: Node3D, at: Vector3, drop: float, color := Color("ffcf84"), power := 1.4, shadows := false) -> void:
    var root := group(parent, "", at)
    cylinder(root, Vector3(0, drop / 2, 0), 0.013, drop, BLACK, "bakelite")
    cylinder(root, Vector3(0, 0.17, 0), 0.081, 0.19, BLACK)
    cylinder(root, Vector3(0, 0.025, 0), 0.31, 0.18, TEAL, "steel", 0.074, 32)
    ring(root, Vector3(0, -0.066, 0), 0.31, 0.014, BRASS)
    luminous(cylinder(root, Vector3(0, -0.069, 0), 0.288, 0.008, IVORY, "", -1, 32), color, 0.8)
    luminous(globe(root, Vector3(0, -0.095, 0), Vector3(0.135, 0.16, 0.135), IVORY, ""), color, 3.1)
    light(root, Vector3(0, -0.23, 0), color, power, 6.7, shadows)

static func wall_clock(parent: Node3D, at: Vector3, minute: float, hour: float, radius := 0.36, spin := 0.0) -> void:
    var root := group(parent, "", at, spin)
    cylinder(root, Vector3.ZERO, radius, 0.11, BLACK, "bakelite", -1, 40).rotation.x = PI/2
    cylinder(root, Vector3(0,0,0.058), radius * 0.92, 0.01, IVORY, "paper", -1, 40).rotation.x = PI/2
    ring(root, Vector3(0,0,0.068), radius * 0.93, 0.013, BRASS).rotation.x = PI/2
    for i in 12:
        var hour_angle := TAU * i / 12
        var pos := Vector3(sin(hour_angle), cos(hour_angle), 0) * radius * 0.76
        box(root, pos + Vector3(0,0,0.07), Vector3(0.015, radius * 0.12, 0.008), BLACK).rotation.z = -hour_angle
    for i in 2:
        var a := (minute / 60 if i == 1 else (hour + minute / 60) / 12) * TAU
        var start := Vector3(0, 0, 0.08 + i * 0.012)
        line(root, start, start + Vector3(sin(a), cos(a), 0) * radius * (0.66 if i == 1 else 0.47), 0.012, RED if i else BLACK, "bakelite")

static func speaker(parent: Node3D, at: Vector3, direction := 0.0, factor := 1.0) -> void:
    var root := group(parent, "", at, direction)
    root.scale = Vector3.ONE * factor
    line(root, Vector3(0,0,-0.12), Vector3(0,0,0.18), 0.09, STEEL)
    line(root, Vector3(), Vector3(0,0,0.4), 0.085, Color("9e9e86"), "steel", 0.255, 28)
    line(root, Vector3(0,0,0.40), Vector3(0,0,0.408), 0.247, BLACK, "bakelite", -1, 28)
    ring(root, Vector3(0,0,0.405), 0.25, 0.015, Color("c1bd9e")).rotation.x = PI/2
    line(root, Vector3(0,0,0.41), Vector3(0,0,0.47), 0.038, STEEL, "steel", 0.07, 20)