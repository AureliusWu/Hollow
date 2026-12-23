extends SceneTree
const D = preload("res://scripts/sets/duty_register.gd")
const L = preload("res://scripts/landmarks.gd")
var errors := 0
var checks := 0
func check(value:bool, note:String) -> void:
    checks += 1
    if not value:
        errors += 1
        push_error(note)
func _initialize() -> void: run.call_deferred()
func run() -> void:
    var room := Node3D.new()
    root.add_child(room)
    room.position = L.CONSOLE_OFFSET
    D.build(room, L.RADIO_LOG - L.CONSOLE_OFFSET)
    var prop := room.get_node("DutyRegister") as Node3D
    var page := room.get_node("DutyRegister/ReadingBoard/PrintedRegister") as MeshInstance3D
    var plaque := room.get_node("DutyRegister/DeskNameplate") as Node3D
    check(prop.global_position.is_equal_approx(L.RADIO_LOG), "station log stays at its original anchor")
    check(page.material_override.albedo_texture == D.FORM and D.FORM.get_width() == 896, "period form is on production mesh")
    var mat := page.material_override as StandardMaterial3D
    check(mat.roughness >= .98 and mat.metallic_specular <= .045 and mat.albedo_color.is_equal_approx(Color("858784")), "uncoated paper absorbs the desk lamp")
    check(page.global_basis.z.y > .7 and page.global_basis.z.z > .2, "page normal faces both ceiling and entry")
    check(page.global_position.distance_to(L.RADIO_LOG) < .40, "printed face inside original query area")
    check(plaque.global_basis.z.z > .98, "vertical plate faces player")
    check(prop.find_children("*","CollisionObject3D",true,false).is_empty(), "ray never intercepted")
    check(prop.find_children("*","Light3D",true,false).is_empty(), "unchanged room light count")
    print("PLAYLOOP_REGISTER checks=%d failures=%d" % [checks,errors])
    room.free()
    quit(1 if errors else 0)
