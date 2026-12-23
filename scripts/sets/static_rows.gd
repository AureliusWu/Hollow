extends RefCounted
## Instance only explicitly static scenery. Do not batch clues, widgets,
## characters or animated nodes. Mesh dimensions/UVs and material resources
## remain exactly as authored; the GPU places each copy with its own transform.

static func draw(parent: Node3D, name_hint: String, mesh: Mesh, finish: Material, places: Array) -> void:
    if places.is_empty():
        return
    var group := MultiMesh.new()
    group.transform_format = MultiMesh.TRANSFORM_3D
    group.mesh = mesh
    group.instance_count = places.size()
    for i in places.size():
        group.set_instance_transform(i, places[i])
    var item := MultiMeshInstance3D.new()
    item.name = name_hint
    item.multimesh = group
    item.material_override = finish
    parent.add_child(item)

## School desk template has only opaque mesh leaves and independent solid
## colliders. Duplicate the real shapes, never the decorative visual boxes.
static func desks(parent: Node3D, template: Node3D, origins: Array[Vector3]) -> void:
    var groups := {}
    for part in template.get_children():
        if part is StaticBody3D:
            for origin in origins:
                var body := part.duplicate() as StaticBody3D
                body.position += origin
                parent.add_child(body)
        elif part is MeshInstance3D:
            var mesh_part := part as MeshInstance3D
            if not groups.has(mesh_part.mesh):
                groups[mesh_part.mesh] = {}
            var paints: Dictionary = groups[mesh_part.mesh]
            if not paints.has(mesh_part.material_override):
                paints[mesh_part.material_override] = []
            for origin in origins:
                var pos := mesh_part.transform
                pos.origin += origin
                paints[mesh_part.material_override].append(pos)
        else:
            push_error("Unexpected non-static desk part " + part.get_class())
    for mesh in groups:
        for mat in groups[mesh]:
            draw(parent,"DeskParts",mesh,mat,groups[mesh][mat])
    template.free()
