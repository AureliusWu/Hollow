extends Node3D
## Wall power and fan rotation are visual details, independent of evidence timing.
const P = preload("res://scripts/sets/prop.gd")
var speed := 0.0

func mount(parent: Node3D, at: Vector3, drop: float, rate: float, still: bool) -> void:
    parent.add_child(self)
    position = at
    P.cylinder(parent, at + Vector3.UP * drop * 0.5, 0.021, drop, P.BLACK, "steel")
    P.cylinder(parent, at + Vector3.UP * (drop - 0.036), 0.078, 0.09, P.IVORY, "steel", 0.118)
    P.cylinder(self, Vector3.ZERO, 0.14, 0.144, Color("45716a"), "steel", 0.17)
    P.cylinder(self, Vector3.DOWN * 0.098, 0.089, 0.055, Color("a3a58b"), "bakelite", 0.14)
    P.ring(self, Vector3.DOWN * 0.03, 0.145, 0.011, P.BRASS)
    for i in 3:
        var arm := P.group(self, "", Vector3.ZERO, i * TAU / 3)
        P.box(arm, Vector3(0.17,0,0), Vector3(0.18,0.03,0.095), P.BLACK, "steel")
        P.box(arm, Vector3(0.55,0,0), Vector3(0.66,0.018,0.185), Color("66877b"), "steel").rotation.x=0.13
    speed = 0.0 if still else rate
    set_process(not still)

func _process(delta: float) -> void:
    rotate_y(delta * speed)
