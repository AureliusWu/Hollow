extends SceneTree
const S = preload("res://scripts/sets/wall_notice.gd")
const L = preload("res://scripts/landmarks.gd")
var failures := 0
var checks := 0
func c(ok:bool, msg:String)->void:
    checks += 1
    if not ok:
        failures += 1
        push_error(msg)
func _initialize()->void: run.call_deferred()
func run()->void:
    var wall:=Node3D.new()
    root.add_child(wall)
    S.build(wall,L.RADIO_NOTICE)
    var face:=wall.get_node("StationNotice/PinnedNotice") as MeshInstance3D
    var mesh:=face.mesh as ArrayMesh
    var data:=mesh.surface_get_arrays(0)
    var vertices:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
    var uvs:PackedVector2Array=data[Mesh.ARRAY_TEX_UV]
    c(face.material_override.albedo_texture==S.FORM and S.FORM.get_size()==Vector2(832,1024),"correct print asset")
    c(mesh.get_aabb().size.z>=.012 and mesh.get_aabb().size.x>1.0,"curl is real geometry")
    c(vertices[0].x<vertices[1].x and vertices[0].y>vertices[2].y and uvs[0].y<uvs[2].y,"UV is upright and readable")
    c((vertices[1]-vertices[0]).cross(vertices[2]-vertices[0]).z<0,"clockwise face for Godot viewed from +Z")
    c(face.global_position.is_equal_approx(L.RADIO_NOTICE),"unchanged 2003 exhibit anchor")
    c(wall.find_children("*","CollisionObject3D",true,false).is_empty(),"evidence remains exposed to original interaction ray")
    print("PLAYLOOP_NOTICE checks=%d failures=%d" % [checks,failures])
    wall.free()
    quit(1 if failures else 0)
