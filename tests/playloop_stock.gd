extends SceneTree
## R1 (db1d825) stock scene fingerprints: every placement, shape and actual
## finish, not just cardinality. The headless dummy renderer does not read
## back MultiMesh transforms, so we also capture the commands passed to draw.
const World = preload("res://scripts/world.gd")
const Shop = preload("res://scripts/shop_set.gd")
const Rows = preload("res://scripts/sets/static_rows.gd")
const PARTS := "10c3f3a330d45452b40dd03e24eecb9c75477c5c7d6bbd90990a4945358f7222"
const LETTERS := "5d9c4effd6671afac7f5afeae9658b66b9db6d9192d205fffb2c512055418b8f"
const P = preload("res://scripts/sets/prop.gd")
func cylinder_row(t: Transform3D, mesh: CylinderMesh, mat: Material) -> String:
    return "%s|%s|%d|%d|%d|%d|%d|%s|%s|%d" % [t.origin.snappedf(.0001),t.basis,roundi(mesh.bottom_radius*10000),roundi(mesh.top_radius*10000),roundi(mesh.height*10000),mesh.radial_segments,mesh.rings,mesh.cap_top,mesh.cap_bottom,mesh.get_surface_count()]+"|"+str(P.Finish.cache.find_key(mat))
func letter_row(t: Transform3D, n: Label3D) -> String:
    return "%s|%s|%s|%s|%s|%s|%d|%s" % [t.origin.snappedf(.0001),t.basis,n.text,n.modulate,n.pixel_size,n.font.resource_path,n.font_size,n.double_sided]
func checksum(rows: Array[String]) -> String:
    rows.sort()
    return "\n".join(rows).sha256_text()

var parts:Array[String]=[]
var errors:Array[String]=[]
var submitted:=0
func checked_draw(parent:Node3D, id:String, mesh:Mesh, finish:Material, places:Array) -> void:
    submitted+=1
    for t:Transform3D in places:
        parts.append(cylinder_row(t,mesh,finish))
    Rows.draw(parent,id,mesh,finish,places)
func check(ok:bool, title:String) -> void:
    if not ok:errors.append(title)
func _initialize() -> void:
    call_deferred("run")
func run() -> void:
    var stock:=Node3D.new()
    root.add_child(stock)
    Shop._stock(stock,checked_draw)
    var labels:Array[String]=[]
    var gpu_parts:Array[String]=[]
    var all_instances:=0
    var batches:=0
    for n in stock.get_children():
        if n is Label3D and n.text in ["橘","柠"]:
            labels.append(letter_row(n.global_transform,n))
        if not n is MultiMeshInstance3D:continue
        if not (str(n.name).begins_with("ShelfBottles") or str(n.name).begins_with("CoolerBottles")):continue
        batches+=1
        all_instances+=n.multimesh.instance_count
        if DisplayServer.get_name()!="headless":
            for i in n.multimesh.instance_count:
                gpu_parts.append(cylinder_row(n.global_transform*n.multimesh.get_instance_transform(i),n.multimesh.mesh,n.material_override))
    check(submitted==28 and batches==28 and all_instances==168,"draw groups/count")
    check(parts.size()==168 and checksum(parts)==PARTS,"bottle positions / shapes / material bindings")
    check(labels.size()==9 and checksum(labels)==LETTERS,"all nine labels: transform, wording, size, font, color")
    if not gpu_parts.is_empty():check(checksum(gpu_parts)==PARTS,"renderer-returned instance transforms")
    stock.free()
    var scene:=World.new()
    root.add_child(scene)
    scene.build_zone("shop")
    check(scene.find_children("*","CollisionShape3D",true,false).size()==17,"shop collisions")
    check(scene.find_children("*","Label3D",true,false).size()==61,"shop label count")
    print("PLAYLOOP_STOCK ", "PASS" if errors.is_empty() else errors," batches=",batches," parts=",parts.size()," labels=",labels.size()," gpu_readback=",gpu_parts.size())
    scene.free()
    quit(int(not errors.is_empty()))
