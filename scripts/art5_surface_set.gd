extends RefCounted
## Period town palette. Tile scale in repeats/metre; textures are shadowless sRGB.
## Use scalar roughness; do not pass a different material’s noise off as a normal map.
const SURFACES := {
    "wood": [preload("res://assets/surfaces/hs_timber_albedo.webp"), 0.72, 0.61, 0.23, false, 0.21],
    "concrete": [preload("res://assets/surfaces/hs_concrete_albedo.webp"), 1.15, 0.9, 0.2, true, 0.19],
    "roof_clay": [preload("res://assets/surfaces/hs_roof_clay_albedo.webp"), 1.42, 0.88, 0.24, true, 0.16],
    "paper": [preload("res://assets/surfaces/hs_paper_albedo.webp"), 2.75, 0.91, 0.18, false, 0.08],
    "bakelite": [preload("res://assets/surfaces/hs_bakelite_albedo.webp"), 2.4, 0.52, 0.43, false, 0.12],
    "steel": [preload("res://assets/surfaces/hs_steel_albedo.webp"), 1.6, 0.51, 0.53, false, 0.12],
    "sign_enamel": [preload("res://assets/surfaces/hs_enamel_albedo.webp"), 1.8, 0.48, 0.4, false, 0.1],
}

static func configure(material: StandardMaterial3D, kind: String, tint: Color) -> bool:
    if not SURFACES.has(kind):
        return false
    var spec: Array = SURFACES[kind]
    material.albedo_texture = spec[0]
    # Keep almost-black objects dark. Lift proportionally, not towards white,
    # so switch gaps, ink strokes and paper models retain their contrast.
    material.albedo_color = Color(minf(tint.r*(1.0+spec[5]),1.0), minf(tint.g*(1.0+spec[5]),1.0), minf(tint.b*(1.0+spec[5]),1.0), tint.a)
    material.uv1_scale = Vector3.ONE * float(spec[1])
    material.uv1_triplanar = true
    material.uv1_world_triplanar = spec[4]
    material.texture_repeat = true
    material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
    material.roughness = spec[2]
    material.metallic_specular = spec[3]
    material.metallic = 0.72 if kind == "steel" else 0.0
    return true
