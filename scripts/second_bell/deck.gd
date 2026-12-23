extends Node3D
## Original cassette evidence deck. Metres, origin on table, front +Z.
## External evidence controller owns the recording, captions, input and storage.
## Does not change inventory, a source-line selector, or story state.
const PANEL_ANGLE: float = -0.36
const W: float = 0.78
const H: float = 0.28
const ANCHOR: Vector3 = Vector3(-0.105, 0.17, 0.202)
const ENAMEL := Color("#728981")
const DARK := Color("#303b39")
const RUBBER := Color("#242a2b")
const STEEL := Color("#9aa9a6")
const BONE := Color("#ddcfb1")
const LABEL := Color("#e8dfbd")
const TAPE := Color("#533d31")
const AMBER := Color("#db8d54")
const RED := Color("#ab594b")
const INK := Color("#485351")
var _basis := Basis(Vector3.RIGHT, PANEL_ANGLE)
var _panel: Transform3D
var _reels: Array[Node3D] = []
var _needle: Node3D
var _play_key: Node3D
var _body: StaticBody3D
var _play_origin: Vector3
var _playing := false
var _reduced := false
var _seconds := 0.0
var _material: StandardMaterial3D
var _vertices := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _indices := PackedInt32Array()
var _unit_box := BoxMesh.new()
var _unit_disc := CylinderMesh.new()
var _space := Transform3D.IDENTITY

func _ready() -> void:
	_panel = Transform3D(_basis, Vector3(0, 0.149, 0.140))
	_material = StandardMaterial3D.new()
	_material.vertex_color_use_as_albedo = true
	_material.vertex_color_is_srgb = true
	_material.roughness = 0.78
	_unit_box.size = Vector3.ONE
	_unit_disc.top_radius = 0.5
	_unit_disc.bottom_radius = 0.5
	_unit_disc.height = 1.0
	_unit_disc.radial_segments = 20
	_unit_disc.rings = 0
	_make_static()
	_make_mechanism()
	_body = StaticBody3D.new()
	_body.name = "CabinetBody"
	_body.collision_layer = 1
	_body.collision_mask = 0
	var hit := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(W, H, 0.344)
	hit.shape = shape
	hit.position = Vector3(0, 0.151, 0.004)
	_body.add_child(hit)
	add_child(_body)
	var mark := Marker3D.new()
	mark.name = "InspectFront"
	mark.position = ANCHOR
	add_child(mark)
	_apply_state()

func get_interaction_point() -> Vector3:
	return global_transform * ANCHOR

func get_target_rid() -> RID:
	return _body.get_rid() if is_instance_valid(_body) else RID()

func set_playing(active: bool) -> void:
	if _playing != active:
		_seconds = 0.0
	_playing = active
	if is_instance_valid(_play_key):
		_apply_state()

func set_reduced_motion(active: bool) -> void:
	_reduced = active
	if is_instance_valid(_play_key):
		_apply_state()

func _apply_state() -> void:
	# Pause leaves reel phases alone; no autonomous animation or silent advancing timer.
	_play_key.position = _play_origin - _basis.z * (0.013 if _playing else 0.0)
	_needle.rotation.z = -0.16 if _playing else 0.80
	set_process(_playing and not _reduced)

func _process(delta: float) -> void:
	if not _playing or _reduced:
		return
	_seconds += minf(delta, 0.1)
	_reels[0].rotate_object_local(Vector3.BACK, -1.56 * minf(delta, 0.1))
	_reels[1].rotate_object_local(Vector3.BACK, -2.00 * minf(delta, 0.1))
	# An uncalibrated mechanical activity indicator, not an audio waveform or evidence.
	_needle.rotation.z = -0.10 + 0.22 * sin(_seconds * 7.8) + 0.07 * sin(_seconds * 14.1)

func _make_static() -> void:
	# Trapezoidal desk recorder: felt feet support a continuous folded-steel shell.
	_space = Transform3D.IDENTITY
	for x: float in [-0.31, 0.31]:
		for z: float in [-0.12, 0.11]:
			_box(Vector3(x, 0.010, z), Vector3(0.076, 0.02, 0.052), RUBBER)
	var lower_front := _panel * Vector3(0, -0.139, 0)
	var upper_front := _panel * Vector3(0, 0.139, 0)
	var side := [Vector3(0, 0.02, -0.167), Vector3(0, lower_front.y, lower_front.z), Vector3(0, upper_front.y, upper_front.z), Vector3(0, upper_front.y, -0.167)]
	for dx: float in [-W / 2.0, W / 2.0]:
		_quad(side[0] + Vector3.RIGHT * dx, side[1] + Vector3.RIGHT * dx, side[2] + Vector3.RIGHT * dx, side[3] + Vector3.RIGHT * dx, Vector3.RIGHT * signf(dx), ENAMEL)
	var n := [Vector3.DOWN, _basis.z, Vector3.UP, Vector3.FORWARD]
	for i in range(4):
		var j := (i + 1) % 4
		var off := Vector3.RIGHT * (W * 0.5)
		_quad(side[i] - off, side[j] - off, side[j] + off, side[i] + off, n[i], DARK if i == 1 else ENAMEL)
	for x: float in [-0.247, 0.247]:
		_box(Vector3(x, 0.322, -0.075), Vector3(0.019, 0.086, 0.019), STEEL)
		_box(Vector3(x, 0.287, -0.075), Vector3(0.054, 0.013, 0.042), DARK)
	_box(Vector3(0, 0.361, -0.075), Vector3(0.514, 0.020, 0.020), STEEL)
	_box(Vector3(0, 0.363, -0.075), Vector3(0.39, 0.031, 0.029), RUBBER)
	# Speaker vents sit below the handle, separate from the cassette/transport opening.
	for i in range(9):
		_box(Vector3(0.291, 0.281, -0.095 + i * 0.015), Vector3(0.103, 0.003, 0.005), DARK)
	_space = _panel
	_box(Vector3(0, 0, 0.001), Vector3(0.755, 0.262, 0.008), STEEL)
	_box(Vector3(-0.135, 0.012, 0.007), Vector3(0.425, 0.220, 0.009), DARK)
	_box(Vector3(-0.135, 0.027, 0.014), Vector3(0.388, 0.155, 0.007), RUBBER)
	_box(Vector3(-0.135, 0.028, 0.020), Vector3(0.360, 0.137, 0.006), BONE)
	_box(Vector3(-0.135, 0.032, 0.024), Vector3(0.290, 0.078, 0.005), DARK)
	_box(Vector3(-0.135, 0.033, 0.028), Vector3(0.085, 0.021, 0.003), TAPE)
	# Two parallel stripe marks on a cassette label; no fake legible text.
	for i in range(2):
		_box(Vector3(-0.135, 0.082 + i * 0.006, 0.024), Vector3(0.320, 0.0025, 0.003), RED if i == 0 else INK)
	for x: float in [-0.267, -0.003]:
		_disc(Vector3(x, -0.024, 0.025), 0.014, 0.006, INK)
	# Fixed stop, pause, reverse keys. Play is the physically latching key below.
	for i in range(3):
		var x: float = -0.192 + i * 0.092
		_box(Vector3(x, -0.105, 0.018), Vector3(0.082, 0.038, 0.026), BONE)
		if i == 0:
			_box(Vector3(x, -0.105, 0.032), Vector3(0.009, 0.010, 0.002), INK)
		elif i == 1:
			for dx: float in [-0.004, 0.004]:
				_box(Vector3(x + dx, -0.105, 0.032), Vector3(0.004, 0.014, 0.002), INK)
		else:
			_box(Vector3(x, -0.105, 0.032), Vector3(0.013, 0.004, 0.002), INK)
	# Cream gauge, ink graduation lines, redline on the right. No lights/shaders.
	_box(Vector3(0.220, 0.057, 0.009), Vector3(0.252, 0.123, 0.014), DARK)
	_box(Vector3(0.220, 0.057, 0.018), Vector3(0.232, 0.104, 0.006), LABEL)
	for i in range(13):
		var a := lerpf(0.99, -0.99, i / 12.0)
		var pos := Vector3(0.220, 0.022, 0.022) + Vector3(-sin(a) * 0.084, cos(a) * 0.084, 0)
		_box(pos, Vector3(0.0026, 0.009 if i % 3 == 0 else 0.005, 0.002), RED if i > 9 else INK, Basis(Vector3.BACK, a))
	_disc(Vector3(0.220, 0.023, 0.028), 0.015, 0.007, INK)
	for x: float in [0.154, 0.290]:
		_disc(Vector3(x, -0.069, 0.015), 0.076, 0.020, INK)
		_disc(Vector3(x, -0.069, 0.032), 0.060, 0.025, RUBBER)
		_box(Vector3(x, -0.052, 0.046), Vector3(0.004, 0.015, 0.003), LABEL)
	for x: float in [-0.358, 0.358]:
		for y: float in [-0.112, 0.112]:
			_disc(Vector3(x, y, 0.009), 0.012, 0.004, INK)
	_finish(self, "BatchedCabinet")
	_space = Transform3D.IDENTITY

func _make_mechanism() -> void:
	for i in range(2):
		var reel := Node3D.new()
		reel.name = "SupplySpool" if i == 0 else "TakeUpSpool"
		reel.transform = _panel * Transform3D(Basis.IDENTITY, Vector3(-0.232 + 0.194 * i, 0.032, 0.031))
		add_child(reel)
		_reels.append(reel)
		_disc(Vector3.ZERO, 0.072, 0.006, TAPE)
		_disc(Vector3(0, 0, 0.004), 0.048, 0.006, BONE)
		_disc(Vector3(0, 0, 0.007), 0.015, 0.004, RUBBER)
		for k in range(3):
			var a := TAU * k / 3.0
			var turn := Basis(Vector3.BACK, a)
			_box(turn * Vector3(0, 0.015, 0.009), Vector3(0.007, 0.012, 0.002), RED if k == 0 else INK, turn)
		_finish(reel, "SpokedWheel")
	# Rotation pivot is the meter hinge itself (local +Z).
	var gauge_axis := Node3D.new()
	gauge_axis.name = "MeterBezel"
	gauge_axis.transform = _panel * Transform3D(Basis.IDENTITY, Vector3(0.220, 0.023, 0.024))
	add_child(gauge_axis)
	_needle = Node3D.new()
	_needle.name = "ActivityNeedle"
	gauge_axis.add_child(_needle)
	_box(Vector3(0, 0.036, 0), Vector3(0.0028, 0.071, 0.002), RED)
	_finish(_needle, "Needle")
	_play_key = Node3D.new()
	_play_key.name = "PlayLatch"
	_play_key.transform = _panel * Transform3D(Basis.IDENTITY, Vector3(-0.284, -0.105, 0.018))
	add_child(_play_key)
	_play_origin = _play_key.position
	_box(Vector3.ZERO, Vector3(0.082, 0.038, 0.026), AMBER)
	var p1 := Vector3(-0.006, -0.008, 0.014)
	var p2 := Vector3(-0.006, 0.008, 0.014)
	var p3 := Vector3(0.008, 0, 0.014)
	_triangle(p1, p2, p3, Vector3.BACK, DARK)
	_finish(_play_key, "PlaybackKey")

func _box(at: Vector3, dim: Vector3, color: Color, rot: Basis = Basis.IDENTITY) -> void:
	_primitive(_unit_box, _space * Transform3D(rot.scaled_local(dim), at), color)

func _disc(at: Vector3, diameter: float, depth: float, color: Color) -> void:
	var rot := Basis(Vector3.RIGHT, PI * 0.5)
	_primitive(_unit_disc, _space * Transform3D(rot.scaled_local(Vector3(diameter, depth, diameter)), at), color)

func _primitive(mesh: PrimitiveMesh, t: Transform3D, color: Color) -> void:
	var src := mesh.get_mesh_arrays()
	var pv: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
	var pn: PackedVector3Array = src[Mesh.ARRAY_NORMAL]
	var pi: PackedInt32Array = src[Mesh.ARRAY_INDEX]
	var base := _vertices.size()
	var ib := t.basis.inverse().transposed()
	for i in range(pv.size()):
		_vertices.append(t * pv[i])
		_normals.append((ib * pn[i]).normalized())
		_colors.append(color)
	for index in pi:
		_indices.append(base + index)

func _triangle(a: Vector3, b: Vector3, c: Vector3, normal: Vector3, color: Color) -> void:
	if (b - a).cross(c - a).dot(normal) > 0.0:
		var swap := b
		b = c
		c = swap
	var base := _vertices.size()
	for p: Vector3 in [a, b, c]:
		_vertices.append(p)
		_normals.append(normal)
		_colors.append(color)
	for k in range(3):
		_indices.append(base + k)

func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3, color: Color) -> void:
	_triangle(a, b, c, normal, color)
	_triangle(a, c, d, normal, color)

func _finish(parent: Node3D, part_name: StringName) -> void:
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = _vertices
	data[Mesh.ARRAY_NORMAL] = _normals
	data[Mesh.ARRAY_COLOR] = _colors
	data[Mesh.ARRAY_INDEX] = _indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	mesh.surface_set_material(0, _material)
	var node := MeshInstance3D.new()
	node.name = part_name
	node.mesh = mesh
	parent.add_child(node)
	_vertices = PackedVector3Array()
	_normals = PackedVector3Array()
	_colors = PackedColorArray()
	_indices = PackedInt32Array()
