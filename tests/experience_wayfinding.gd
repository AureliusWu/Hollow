extends SceneTree
const Marks=preload("res://scripts/sets/street_wayfinding.gd")
const L=preload("res://scripts/landmarks.gd")
var fail:=0
var total:=0
func check(v:bool,s:String)->void:
    total+=1
    if not v: fail+=1; push_error(s)
func _initialize()->void: _run.call_deferred()
func _run()->void:
    var street:=Node3D.new()
    root.add_child(street)
    Marks.install(street)
    var group:=street.get_node("StreetAddressPlates")
    check(group.get_child_count()==2,"two actual signs")
    var south:Node3D=group.get_node("SouthLamp")
    var east:Node3D=group.get_node("EastLane")
    var left:=L.STREET_POSTER - south.global_position
    check(left.x<0 and left.z<0,"notice ahead-left when travelling north")
    check((L.STUDIO_DOOR-east.global_position).z<0 and (L.POST_DOOR-east.global_position).z>0,"ordered streets when facing east")
    check((Vector3(0,1.1,18)-south.global_position).dot(south.global_basis.z)>0,"southern face legible from approach")
    check((Vector3(3.2,1.3,1)-east.global_position).dot(east.global_basis.z)>0,"eastern lane face points towards street")
    check(group.find_children("*","CollisionObject3D",true,false).is_empty(),"no markers enable collision or modify exits")
    var labels:=group.find_children("*","Label3D",true,false)
    check(labels.size()==6,"split headers, route and locality")
    for node in labels:
        var label:=node as Label3D
        var valid:=true
        for i in label.text.length(): valid=valid and label.font.has_char(label.text.unicode_at(i))
        check(valid,"missing font glyph: "+label.text)
    print("EXPERIENCE_WAYFINDING checks=%d failures=%d"%[total,fail])
    quit(0 if fail==0 else 1)
