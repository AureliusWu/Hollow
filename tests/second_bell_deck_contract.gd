extends SceneTree
const Deck = preload("res://scripts/second_bell/deck.gd")
var deck := Deck.new()
var failures := PackedStringArray()
func _initialize() -> void:
	run.call_deferred()
func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures.append(label)
func run() -> void:
	root.add_child(deck)
	await physics_frame
	await physics_frame
	var meshes := deck.find_children("*", "MeshInstance3D", true, false)
	var tris: int = 0
	var surfaces: int = 0
	var geometry_valid := true
	for it: MeshInstance3D in meshes:
		for i in it.mesh.get_surface_count():
			surfaces += 1
			var data: Array = it.mesh.surface_get_arrays(i)
			var verts: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
			var ix: PackedInt32Array = data[Mesh.ARRAY_INDEX]
			tris += floori(ix.size() / 3.0)
			for j in ix:
				geometry_valid = geometry_valid and j >= 0 and j < verts.size()
			geometry_valid = geometry_valid and verts.size() == data[Mesh.ARRAY_NORMAL].size() and verts.size() == data[Mesh.ARRAY_COLOR].size()
	print("MESHES=", meshes.size(), " SURFACES=", surfaces, " TRIANGLES=", tris)
	check(meshes.size() == 5 and surfaces == 5 and tris > 200 and tris < 8000 and geometry_valid, "five batched surfaces, valid indexed geometry")
	check(not deck.is_processing(), "idle not ticking")
	var reel: Node3D = deck.get_node("SupplySpool")
	var latch: Node3D = deck.get_node("PlayLatch")
	var needle: Node3D = deck.get_node("MeterBezel/ActivityNeedle")
	var baseline := reel.transform
	var key_up := latch.position
	var needle_idle := needle.rotation.z
	deck.set_playing(true)
	deck._process(0.075)
	check(not reel.transform.is_equal_approx(baseline) and not latch.position.is_equal_approx(key_up) and not is_equal_approx(needle.rotation.z, needle_idle), "play physically turns reels, deflects needle and depresses key")
	deck.set_playing(false)
	var frozen := reel.transform
	deck._process(0.075)
	check(not deck.is_processing() and reel.transform.is_equal_approx(frozen) and latch.position.is_equal_approx(key_up), "stop freezes phase and raises key")
	deck.set_reduced_motion(true)
	deck.set_playing(true)
	check(not deck.is_processing() and not latch.position.is_equal_approx(key_up), "reduced motion keeps physical playback state")
	var point: Vector3 = deck.get_interaction_point()
	var query := PhysicsRayQueryParameters3D.create(point + Vector3.BACK, point - Vector3.BACK * 0.22, 1)
	var hit: Dictionary = deck.get_world_3d().direct_space_state.intersect_ray(query)
	check(not hit.is_empty() and hit.get("rid") == deck.get_target_rid(), "front ray matches solid cabinet target RID")
	var normal: Vector3 = hit.get("normal", Vector3.ZERO)
	check(normal.z > 0.99 and point.z > hit.get("position", Vector3.ZERO).z, "interaction point is outside front face")
	print("DECK_RESULT=", failures.size())
	quit(1 if not failures.is_empty() else 0)
