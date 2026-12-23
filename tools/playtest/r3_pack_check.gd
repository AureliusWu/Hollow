extends SceneTree
## Additional R3 pack identity check. R2 must continue to validate against its own gate.
func _initialize() -> void:
    check.call_deferred()
func check() -> void:
    var b = load("res://scripts/case/investigation_brief.gd")
    var c = load("res://scripts/case/return_file.gd")
    var bag := {"poster": true, "ledger": true}
    var tip: String = b.main(bag, false, "shop", c.goal(bag,false), false)
    var world = load("res://scripts/world.gd").new()
    root.add_child(world)
    world.build_zone("radio")
    var page = world.find_child("PrintedRegister",true,false) as MeshInstance3D
    var mat := page.material_override as StandardMaterial3D if page else null
    var story := tip.contains("查值班日志") and tip.contains("核对播出时间") and tip.count("\n")==1
    var colour := mat != null and mat.albedo_color.to_html(false).to_lower()=="858784"
    print("R3_PACK_IDENTITY story=", story, " material=", colour)
    world.free()
    quit(int(not(story and colour)))