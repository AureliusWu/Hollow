extends RefCounted
## Keep the full scene in the player's camera. A wet road sampled at ~1/3
## resolution cannot resolve screws and lettering. Omitting those in the
## reflection and sub-pixel shadow passes reduces GPU state changes.
const NEAR_DETAILS:=4
const Rows=preload("res://scripts/sets/static_rows.gd")

static func finish(world) -> void:
    var street: Node3D=world.get_node("TownSet")
    var groups:={}
    var count:=0
    var runs:=0
    var passage=world.get_node_or_null("Passage")
    var unit:=BoxMesh.new()
    unit.size=Vector3.ONE
    var full: bool=world.quality>=2
    var meshes: Array=[]
    var labels: Array=[]
    for root in world.get_children():
        if root==street and street.has_node("StreetBatches"): continue
        meshes.append_array(root.find_children("*","MeshInstance3D",true,false))
        labels.append_array(root.find_children("*","Label3D",true,false))
    for item: MeshInstance3D in meshes:
        if not item.is_visible_in_tree() or item.mesh==null or item.layers!=1: continue
        var dims:=item.get_aabb().size*item.global_basis.get_scale().abs()
        var extent:=maxf(dims.x,maxf(dims.y,dims.z))
        if extent<.385 or dims.length()<.59 and dims.x*dims.z<.015:
            item.layers=NEAR_DETAILS
            if not full:
                item.visibility_range_end=22. if extent<.16 else 32.
                item.visibility_range_end_margin=1.45
            if extent<.215 or dims.length()<.55 and minf(dims.x,dims.z)<.028:
                item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        elif not full and extent<1.52 and minf(dims.x,minf(dims.y,dims.z))<.042:
            item.layers=NEAR_DETAILS
        # Identical, opaque static street hardware batched by a short stretch
        # of road. Dynamic props, paper meshes and inspection geometry stay live.
        if not item.mesh is PrimitiveMesh: continue
        var exterior:=street.is_ancestor_of(item)
        if not exterior:
            if not passage or not passage.is_ancestor_of(item): continue
            if passage.rotor.is_ancestor_of(item) or passage.sign.is_ancestor_of(item) or item in passage.drops or item in passage.marks: continue
        if not item.material_override is StandardMaterial3D: continue
        if item.material_override.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED: continue
        if item.get_child_count() or item.get_script() or extent>3.71: continue
        var pos:=item.global_position
        var material:=item.material_override as StandardMaterial3D
        var source:=item.mesh
        # Local triplanar mapping depends on unscaled vertex coordinates.
        # Share a unit box only for world-aligned and texture-free materials.
        if source is BoxMesh and (material.uv1_world_triplanar or not material.uv1_triplanar):
            source=unit
        var key:=[source,material,item.layers,item.cast_shadow,roundi(pos.z/11.),pos.x>0.,item.visibility_range_end,exterior]
        if not groups.has(key): groups[key]=[]
        groups[key].append(item)
    # Never bake a temporary workshop fitting into the reusable street.
    var batches:={}
    for key: Array in groups:
        var nodes: Array=groups[key]
        if nodes.size()<3: continue
        var parent: Node3D=street if key[7] else passage
        if not batches.has(parent):
            var holder:=Node3D.new()
            holder.name="StreetBatches"
            parent.add_child(holder)
            batches[parent]=holder
        var batch: Node3D=batches[parent]
        var transforms: Array=[]
        var inv:=batch.global_transform.affine_inverse()
        for item in nodes:
            var t: Transform3D=inv*item.global_transform
            if key[0]==unit:
                t=t.scaled_local(item.mesh.size)
            transforms.append(t)
            item.visible=false
        Rows.draw(batch,"Fittings"+str(count),key[0],key[1],transforms)
        var row:=batch.get_child(-1) as MultiMeshInstance3D
        row.layers=key[2]
        row.cast_shadow=key[3]
        if key[6]>0.:
            row.visibility_range_end=key[6]+5.5
            row.visibility_range_end_margin=1.45
        count+=nodes.size()-1
        runs+=1
    # A readable sign is kept in the main view; mirror lettering was
    # previously reduced to fractional texels in the gutter.
    for tag: Label3D in labels:
        var height:=tag.pixel_size*tag.font_size
        if height<.174:
            tag.layers=NEAR_DETAILS
            if not full:
                tag.visibility_range_end=18. if height<.061 else 33.
                tag.visibility_range_end_margin=1.6
    if world.profiling:
        print("STREET_STATIC saved=",count," runs=",runs)
