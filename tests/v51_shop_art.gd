extends SceneTree
const S = preload("res://scripts/sets/shop_identity.gd")
const L = preload("res://scripts/landmarks.gd")
var n:=0
var errors:=0
func check(v:bool, note:String)->void:
    n+=1
    if not v:
        errors+=1
        push_error(note)
func _initialize()->void: run.call_deferred()
func run()->void:
    var r:=Node3D.new()
    root.add_child(r)
    S.frontage(r)
    S.ledger(r)
    S.task_lamp(r)
    S.awning(r)
    var left:=r.get_node("SodaBlade/OrangeMarkSouth") as MeshInstance3D
    var right:=r.get_node("SodaBlade/OrangeMarkNorth") as MeshInstance3D
    check((L.STREET_POSTER-left.global_position).dot(left.global_basis.z)>0.0,"visible face points toward approach")
    check(right.global_basis.z.dot(left.global_basis.z)<-.99,"second enamel face serves the return route")
    check(left.material_override.albedo_texture==S.SODA and right.material_override.albedo_texture==S.SODA,"front/back use original art")
    check(S.SODA.get_width()==768 and S.SODA.get_height()==768,"production sign resolution")
    check(r.get_node("SodaBlade").global_position.y-.535>1.95,"head clearance under blade")
    check(r.get_node("OpenLedger").global_position.is_equal_approx(L.SHOP_LEDGER),"same ledger focus")
    var sheet:=r.get_node("OpenLedger/SlopedWritingBoard/CurvedPrintedFolio") as MeshInstance3D
    check(sheet.material_override.albedo_texture==S.FORM and S.FORM.get_width()==1024,"ledger texture binding")
    check(sheet.mesh.surface_get_array_len(0)>30 and sheet.mesh.get_aabb().size.y>.02,"nonflat binding/gutter")
    check(sheet.global_position.distance_to(L.SHOP_LEDGER)<.22,"visuals stay within hotspot focus")
    var awn:=r.get_node("GrocerCanvasAwning/PitchedClothAndHem") as MeshInstance3D
    check(awn.mesh.get_aabb().size.y>.50 and awn.mesh.get_aabb().size.z>=5.0,"sloping canopy and wave edge")
    check(awn.material_override.albedo_texture.resource_path.ends_with("hs_handmended_canvas_albedo.webp"),"fabric bound")
    check(r.get_node("LedgerLamp/GreenShade")!=null,"period reading lamp")
    check(r.find_children("*","CollisionObject3D",true,false).is_empty(),"decorative meshes never intercept aiming rays")
    check(r.find_children("*","Light3D",true,false).is_empty(),"no additional dynamic light")
    print("V51_SHOP_ART checks=%d failures=%d"%[n,errors])
    r.free()
    quit(1 if errors else 0)
