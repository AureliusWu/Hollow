extends SceneTree
## Run with --headless --path . --script res://tests/shrine_facade.gd
const Facade = preload("res://scripts/sets/shrine_front.gd")
var failures: Array[String] = []
func _initialize() -> void:
    call_deferred("_run")
func check(ok: bool, msg: String) -> void:
    if not ok: failures.append(msg)
func _run() -> void:
    var world := Node3D.new()
    root.add_child(world)
    Facade.build(world)
    var roof := Node3D.new()
    world.add_child(roof)
    Facade.roof(roof)
    await process_frame
    var gate := world.get_node("ShrineGateway")
    for pair in [["LeftCouplet","勿应夜名",-1.0],["RightCouplet","封声静听",1.0]]:
        var panel: Node3D = gate.get_node(pair[0])
        var label: Label3D = panel.get_node("Inscription")
        check(signf(panel.position.x)==pair[2],"entrance side changed")
        check(label.text.replace("\n","")==pair[1],"inscription wording changed")
        var lines := label.text.split("\n",false)
        check(lines.size()==4,"expect four lines")
        for glyph in lines:
            check(glyph.length()==1,"two characters share a row")
            check(label.font.has_char(glyph.unicode_at(0)),"font missing "+glyph)
        check(label.autowrap_mode==TextServer.AUTOWRAP_OFF and label.billboard==BaseMaterial3D.BILLBOARD_DISABLED,"inscription cannot reflow or turn with camera")
        var effective_height := label.font.get_height(label.font_size) * label.pixel_size * lines.size() + label.line_spacing * label.pixel_size * (lines.size()-1)
        check(effective_height>1.40 and effective_height<2.23,"text not fitted to scroll: "+str(effective_height))
        check(label.font.get_string_size(lines[0],HORIZONTAL_ALIGNMENT_LEFT,-1,label.font_size).x*label.pixel_size<0.51,"text wider than scroll")
    var a: MultiMesh = roof.get_node("TileCaps").multimesh
    var b: MultiMesh = roof.get_node("SmokeDarkenedCaps").multimesh
    check(a.instance_count+b.instance_count==47*7 and a.mesh==b.mesh,"tile batches missing")
    # Closed end faces should fill a semicircle, not a sliver of rim.
    # With Godot's clockwise front face, the front (+Z) has negative
    # signed XY area and the tail facing -Z has positive winding.
    var verts: PackedVector3Array = a.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
    var front_area := 0.0
    var back_area := 0.0
    for i in range(0,verts.size(),3):
        var p := verts[i]
        var q := verts[i+1]
        var r := verts[i+2]
        var signed_area := 0.5*(q-p).cross(r-p).z
        if is_equal_approx(p.z,0.236) and is_equal_approx(q.z,p.z) and is_equal_approx(r.z,p.z):
            front_area -= signed_area
        if is_equal_approx(p.z,-0.228) and is_equal_approx(q.z,p.z) and is_equal_approx(r.z,p.z):
            back_area += signed_area
    check(front_area>0.0100 and back_area>0.0062,"missing or reversed solid tile end faces")
    check(roof.get_node("TilePans").multimesh.instance_count==47,"pan coverage incomplete")
    check(gate.get_node("ShrineNameboard").get_child_count()>=3,"horizontal nameboard missing")
    world.queue_free()
    await process_frame
    if failures.is_empty():
        print("SHRINE_FACADE_PASS: both scrolls 4x1; font metrics fit; plaque; 329 lapped cap tiles batched")
        quit(0)
    else:
        for issue in failures: push_error(issue)
        quit(1)
