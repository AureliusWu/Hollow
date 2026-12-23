extends SceneTree
const Rig = preload("res://scripts/sets/line_hardware.gd")
const Grip = preload("res://scripts/sets/line_grip.gd")
var failed := 0

func expect(value: bool, label: String) -> void:
    if not value:
        failed+=1
        push_error(label)

func _initialize() -> void:
    call_deferred("_check")

func _check() -> void:
    var counts := []
    for k in 3:
        var m: ArrayMesh = Grip.shape(k)
        var arrays := m.surface_get_arrays(0)
        var vertices: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
        var normals: PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
        var idx: PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
        expect(is_same(m, Grip.shape(k)) and m.get_surface_count()==1,"uncached geometry")
        expect(idx.size()==486*(k+1),"triangle budget")
        for i in range(0,idx.size(),3):
            var a := idx[i]
            var b := idx[i+1]
            var c := idx[i+2]
            var outward := normals[a]+normals[b]+normals[c]
            if (vertices[b]-vertices[a]).cross(vertices[c]-vertices[a]).dot(outward)>=0.:
                expect(false,"bad or degenerate clockwise winding")
                break
        counts.append(idx.size()/3)
    print("geometry triangles=",counts)
    var host := Node3D.new()
    root.add_child(host)
    var rig := Rig.new()
    rig.mount(host,{},false)
    expect(rig.needles.size()==2 and is_equal_approx(rig.needles[0].rotation.z,.79),"idle gauge")
    var inputs := [0,-1,-1]
    rig.cables(inputs)
    var pivot = rig.needles[0]
    var owner := pivot.get_parent()
    var cord_id: int=rig.cords.get_child(0).get_instance_id()
    var tween_id: int=rig.meter_motion.get_instance_id()
    rig.cables(inputs)
    expect(rig.cords.get_child(0).get_instance_id()==cord_id and rig.meter_motion.get_instance_id()==tween_id,"recreated unchanged cords")
    rig.meter_motion.pause()
    rig.meter_motion.custom_step(.08)
    var moving: float=pivot.rotation.z
    rig.meter_motion.custom_step(.45)
    print("motion sample: ", moving, " settled: ",pivot.rotation.z)
    expect(absf(moving-.79)>.0001,"no progress before settling")
    expect(is_equal_approx(pivot.rotation.z,.79+(-.49-.79)/3.),"needle did not settle")
    var original_one := inputs.duplicate()
    inputs[1]=2
    rig.cables(inputs)
    expect(original_one!=rig.drawn_links and not is_same(inputs,rig.drawn_links),"mutable link alias")
    rig.still=true
    rig.cables([1,2,0],false)
    expect(is_equal_approx(rig.needles[0].rotation.z,-.49) and is_equal_approx(rig.needles[1].rotation.z,.79),"reduced-motion start or correctness leak")
    rig.restore({"wire_patch":true})
    expect(is_equal_approx(rig.needles[1].rotation.z,-.56),"restore confirmation")
    var per_line: Dictionary={}
    for item in rig.cords.get_children():
        if item is MeshInstance3D and item.mesh.resource_name.begins_with("PatchGrip_"):
            var id: String = item.mesh.resource_name
            per_line[id]=int(per_line.get(id,0))+1
    expect(per_line=={"PatchGrip_1":2,"PatchGrip_2":2,"PatchGrip_3":2},"matched end pairs")
    expect(pivot.get_parent()==owner and rig.find_children("*","CollisionObject3D",true,false).is_empty(),"visual rig arbitration")
    rig.restore({})
    expect(rig.cords.get_child_count()==0 and is_equal_approx(rig.needles[0].rotation.z,.79),"restore disconnected")
    print("paired sleeves=",per_line,"; failed=",failed)
    host.queue_free()
    quit(1 if failed else 0)
