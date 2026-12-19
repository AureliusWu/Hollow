extends RefCounted
## Flat physical signs, posters and mounted prints. The front normal is local +Z.
static var inks := {}

static func hang(root: Node3D, texture: Texture2D, at: Vector3, extent: Vector2, spin := 0.0, glow := 0.0, region := Rect2(0,0,1,1)) -> MeshInstance3D:
    var sheet := MeshInstance3D.new()
    var plane := QuadMesh.new()
    plane.size = extent
    sheet.mesh = plane
    sheet.position = at
    sheet.rotation.y = spin
    sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    var key := texture.resource_path + "|" + str(glow) + "|" + str(region)
    if not inks.has(key):
        var paper := StandardMaterial3D.new()
        paper.albedo_texture = texture
        paper.uv1_scale = Vector3(region.size.x,region.size.y,1)
        paper.uv1_offset = Vector3(region.position.x,region.position.y,0)
        paper.roughness = 0.91
        paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
        if glow > 0:
            paper.emission_enabled = true
            paper.emission_texture = texture
            paper.emission_energy_multiplier = glow
        inks[key] = paper
    sheet.material_override = inks[key]
    root.add_child(sheet)
    return sheet
