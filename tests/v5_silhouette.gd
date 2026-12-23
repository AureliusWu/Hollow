extends SceneTree
## No GPU, global input or save access. This verifies layout topology, not appearance.
const Edge = preload("res://scripts/sets/town_silhouette.gd")
var bad := 0
func check(ok: bool, label: String) -> void:
    print(("PASS " if ok else "FAIL ")+label)
    if not ok:
        bad += 1

func _initialize() -> void:
    var parts := {"lime":[],"warm_lime":[],"stone":[],"tile":[],"gable":[],"window":[],"joinery":[]}
    Edge._house(parts,Vector3.ZERO,0.,4.45,6.08,4.32,0)
    check(parts.lime.size()==0 and parts.warm_lime.size()==1,"pitched house body")
    check(parts.gable.size()==1 and parts.tile.size()==3,"two pitched slabs, ridge and closed ends")
    check(parts.window.size()==2,"two upper sashes")
    var front := Edge._gable_ends().surface_get_arrays(0)
    var vertices: PackedVector3Array = front[Mesh.ARRAY_VERTEX]
    var normals: PackedVector3Array = front[Mesh.ARRAY_NORMAL]
    check(vertices.size()==6 and normals.size()==6,"both gable ends exist")
    if vertices.size()==6 and normals.size()==6:
        for i in [0,3]:
            check((vertices[i+1]-vertices[i]).cross(vertices[i+2]-vertices[i]).dot(normals[i]) < -0.5,"end winding "+str(i))
    var r := Node3D.new()
    Edge.build(r)
    var skyline: Node3D = r.get_node("ChapterOneTownEdge")
    check(skyline.get_child_count()==7,"seven material batches")
    var roofs: MultiMeshInstance3D = skyline.get_node("ClosedGables")
    check(roofs.multimesh.instance_count==19,"19 pitched and 6 parapeted houses in 25 original lots")
    var windows: MultiMeshInstance3D = skyline.get_node("UnlitWindows")
    check(windows.multimesh.instance_count==62,"62 opaque upper sashes; no implied street entrances")
    check(r.find_children("*","CollisionObject3D",true,false).is_empty(),"no new collisions or interactables")
    var alley := Node3D.new()
    preload("res://scripts/sets/old_street.gd")._alley(alley)
    var resting := alley.find_child("ClosedRepairShop",true,false)
    check(resting!=null,"a closed repair shop is explicitly identified between the two real entrances")
    if resting:
        var tags := resting.find_children("*","Label3D",true,false)
        check(tags.size()==1 and tags[0].text=="歇业","closed notice is readable type, not generated lettering")
    alley.free()
    r.free()
    print("CHAPTER_ONE_EDGE_FAILURES=",bad)
    quit(1 if bad else 0)
