extends SceneTree
## Actual game world builders, initial uncorrected / uncollected layout; not a GPU capture.
const World = preload("res://scripts/world.gd")
const DIR := "res://build/v51-lead/manifests"
var totals := {}
var manifest: FileAccess
func _initialize() -> void: run.call_deferred()
func run() -> void:
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
    manifest=FileAccess.open(DIR+"/world_nodes.csv",FileAccess.WRITE)
    if manifest==null: quit(2); return
    manifest.store_csv_line(["zone","node_path","class","script","mesh","batched_instances","shape","text","texture_or_shader"])
    var world := World.new()
    root.add_child(world)
    for zone in ["street","shop","school","post","studio","ferry","radio","shrine"]:
        world.build_zone(zone)
        await process_frame
        var summary := {"nodes":0,"mesh_nodes":0,"batched_nodes":0,"batched_instances":0,"colliders":0,"spots":[]}
        for spot in world.hotspots:summary.spots.append(str(spot.id))
        for n in world.find_children("*","",true,false):
            var script:Script=n.get_script()
            var sp:=script.resource_path if script else ""
            var mesh:="";var batched:=0;var shape:="";var label:="";var material:Material;var binding:=""
            if n is MeshInstance3D and n.mesh:
                mesh=n.mesh.get_class()
                if n.mesh.get_surface_count()>0:material=n.get_active_material(0)
                summary.mesh_nodes+=1
            if n is MultiMeshInstance3D and n.multimesh:
                batched=n.multimesh.instance_count
                mesh=n.multimesh.mesh.get_class() if n.multimesh.mesh else ""
                material=n.material_override
                summary.batched_nodes+=1;summary.batched_instances+=batched
            if n is CollisionShape3D and n.shape:shape=n.shape.get_class();summary.colliders+=1
            if n is Label3D:label=n.text.replace("\n"," / ")
            if material is StandardMaterial3D and material.albedo_texture:binding=material.albedo_texture.resource_path
            if material is ShaderMaterial and material.shader:binding=material.shader.resource_path
            manifest.store_csv_line([zone,str(world.get_path_to(n)),n.get_class(),sp,mesh,str(batched),shape,label,binding])
            summary.nodes+=1
        totals[zone]=summary
    manifest.close()
    var f:=FileAccess.open(DIR+"/zone_summary.json",FileAccess.WRITE)
    if f==null:quit(2);return
    f.store_string(JSON.stringify(totals,"  "));f.close()
    print("WORLD_MANIFEST_OK ",totals.size()," game zones")
    world.queue_free()
    await process_frame
    quit(0)
