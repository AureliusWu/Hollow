extends SceneTree
const P = preload("res://scripts/sets/prop.gd")
var faults: Array[String] = []
func check(rule: bool, label: String) -> void:
    if not rule: faults.append(label)
func _initialize() -> void:
    var r := Node3D.new()
    var a := P.cylinder(r, Vector3.ZERO, .4, 2., Color.RED, "wood")
    var b := P.cylinder(r, Vector3.ONE, .4, 2., Color.BLUE, "steel", .4)
    check(a.mesh == b.mesh and a.material_override != b.material_override and a.position != b.position, "separate look/placement for one topology")
    check(a.mesh != P.cylinder(r, Vector3.ZERO, .4, 2., Color.RED, "", .2).mesh, "taper")
    check(a.mesh != P.cylinder(r, Vector3.ZERO, .4, 2., Color.RED, "", .4, 21).mesh, "radial segments")
    var g := P.globe(r, Vector3.ZERO, Vector3.ONE, Color.RED)
    var gg := P.globe(r, Vector3.ZERO, Vector3.ONE*2., Color.BLUE)
    check(g.mesh == gg.mesh and g.scale != gg.scale, "sphere transform")
    var t := P.ring(r, Vector3.ZERO, .8, .1, Color.RED)
    check(t.mesh == P.ring(r, Vector3.ONE, .8, .1, Color.BLUE).mesh, "torus match")
    check(t.mesh != P.ring(r, Vector3.ZERO, .8, .2, Color.RED).mesh, "torus tube size")
    for i in P.CURVE_CAPACITY + 10:
        P.cylinder(r, Vector3.ZERO, .002, 1. + i, Color.RED, "", -1, 4)
    check(P.curves.size() <= P.CURVE_CAPACITY and P.curve_slots.size() <= P.CURVE_CAPACITY, "resident pool bound")
    check(is_instance_valid(a.mesh) and is_equal_approx(a.mesh.height, 2.), "evicted shape survives while attached")
    r.free()
    print("PLAYLOOP_PRIMITIVES ", "PASS" if faults.is_empty() else faults)
    quit(int(not faults.is_empty()))