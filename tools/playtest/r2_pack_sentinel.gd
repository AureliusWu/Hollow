extends SceneTree
## Check production wiring from an extracted PCK only (never loads the editor project).
var fails: Array[String] = []
var count := 0

func check(ok: bool, name: String) -> void:
    count += 1
    if not ok:
        fails.append(name)
        push_error(name)

func _initialize() -> void:
    verify.call_deferred()

func verify() -> void:
    var world_type = load("res://scripts/world.gd")
    var town = world_type.new()
    root.add_child(town)
    town.build_zone("radio")
    var notice = town.find_child("PinnedNotice", true, false) as MeshInstance3D
    check(notice != null, "printed notice is installed in the playable radio room")
    if notice:
        var mat := notice.material_override as StandardMaterial3D
        check(mat != null and mat.albedo_texture != null and mat.albedo_texture.get_width() > 512,
              "printed relief has its real imported texture")
        check(notice.mesh != null and notice.mesh.get_aabb().size.z >= 0.01,
              "the notice curls away from its board")
    var sheet = town.find_child("PrintedRegister", true, false) as MeshInstance3D
    check(sheet != null, "new notice did not replace the log")
    town.build_zone("shop")
    var batch_count := 0
    var parts := 0
    for group: String in ["ShelfBottles","CoolerBottles"]:
        for batch in town.find_children(group+"*", "MultiMeshInstance3D", true, false):
            batch_count += 1
            var mm = batch.multimesh
            if mm and mm.mesh:
                parts += mm.instance_count
    check(batch_count == 28 and parts == 168, "shop contains all 24 seven-piece bottles in 28 batches")
    var mini = load("res://scripts/ui/minimap.gd")
    check(mini.exit_caption("shop",Vector2(-3,5.6),Vector2.UP) == "出口 右侧 3m", "shop exit follows the player")
    check(mini.exit_caption("street",Vector2.ZERO,Vector2.UP).is_empty(), "street does not inherit an indoor exit")
    var guide = load("res://scripts/case/investigation_brief.gd")
    var routes = load("res://scripts/case/field_routes.gd")
    var evidence := {"raincoat":true}
    var goal: Dictionary = routes.choose("roll", evidence, false)
    var selected: String = guide.main(evidence, false, "studio", goal, true)
    var unselected: String = guide.main(evidence, false, "studio", goal, false)
    check(selected.begins_with("雨衣里的取件联") and not unselected.contains("取件联，对应"), "only a deliberately selected photo investigation changes the case question")
    town.free()
    print("R2_PACK_SENTINEL checks=", count, " failures=", fails.size())
    quit(int(not fails.is_empty()))