extends RefCounted
## Shared PBR library with painted surface colour and deterministic relief.
const TOWN_LIMEWASH = preload("res://assets/surfaces/town_limewash_albedo.webp")
const SHRINE_LACQUER = preload("res://assets/surfaces/shrine_lacquer_albedo.webp")
const Art = preload("res://scripts/art5_surface_set.gd")
static var cache: Dictionary = {}
static var texture_cache: Dictionary = {}

static func get_finish(kind: String, tint: Color) -> StandardMaterial3D:
    var key: String = kind + ":" + tint.to_html(false)
    if cache.has(key):
        return cache[key]
    var mat := StandardMaterial3D.new()
    mat.albedo_color = tint
    mat.metallic = 0.75 if kind == "steel" else (0.46 if kind == "brass" else 0.0)
    # The roughness map already contains the surface's base roughness.
    # Multiplying by that value twice made ABS and steel look mirror polished.
    mat.roughness = 1.0
    mat.uv1_triplanar = true
    mat.uv1_scale = Vector3.ONE * (0.24 if kind in ["plaster", "concrete"] else 0.56)
    mat.uv1_world_triplanar = kind in ["concrete", "plaster"]
    mat.metallic_specular = 0.33
    if kind == "glass":
        mat.albedo_color = tint
        mat.roughness = 0.34
        mat.metallic_specular = 0.27
        mat.metallic = 0.20
        mat.emission_enabled = true
        mat.emission = Color(0.09, 0.24, 0.21)
        mat.emission_energy_multiplier = 0.35
        cache[key] = mat
        return mat

    # Archive paintings, clue glyphs, facial identity and authored lighting are not re-tinted.
    if kind in ["plaster", "shrine_lacquer"]:
        mat.texture_repeat = true
        mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
        if kind == "plaster":
            mat.albedo_texture = TOWN_LIMEWASH
            mat.albedo_color = tint.lightened(0.15)
            mat.uv1_world_triplanar = true
            mat.uv1_scale = Vector3.ONE / 1.5
            mat.roughness = 0.90
            mat.metallic_specular = 0.22
        else:
            mat.albedo_texture = SHRINE_LACQUER
            mat.albedo_color = tint
            mat.uv1_world_triplanar = false
            mat.uv1_scale = Vector3.ONE
            mat.roughness = 0.71
            mat.metallic_specular = 0.34
        cache[key] = mat
        return mat

    if Art.configure(mat, kind, tint):
        cache[key] = mat
        return mat

    # Grain depends on the surface type, never on tint. Share the three GPU maps
    # across differently coloured materials instead of repainting/uploading them.
    var maps: Dictionary = _textures(kind)
    mat.albedo_texture = maps["albedo"]
    mat.roughness_texture = maps["roughness"]
    mat.normal_enabled = true
    mat.normal_scale = 0.20
    mat.normal_texture = maps["normal"]
    mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    cache[key] = mat
    return mat

static func _textures(kind: String) -> Dictionary:
    if texture_cache.has(kind):
        return texture_cache[kind]

    const SIDE := 128
    var grain := Image.create(SIDE, SIDE, false, Image.FORMAT_RGBA8)
    var normals := Image.create(SIDE, SIDE, false, Image.FORMAT_RGBA8)
    var roughness := Image.create(SIDE, SIDE, false, Image.FORMAT_RGBA8)
    var texture_noise := FastNoiseLite.new()
    texture_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
    texture_noise.seed = int(absi(hash(kind)) % 2147483647)
    texture_noise.frequency = 0.048
    texture_noise.fractal_octaves = 5
    var field := texture_noise.get_seamless_image(SIDE, SIDE, false, false, 0.25)
    var values := PackedFloat32Array()
    values.resize(SIDE * SIDE)
    var rng := RandomNumberGenerator.new()
    rng.seed = 20030717 + int(abs(hash(kind)))
    for y in range(SIDE):
        for x in range(SIDE):
            var fx: float = float(x)
            var fy: float = float(y)
            var noise: float = rng.randf_range(-0.050, 0.050)
            var mottling := field.get_pixel(x,y).r - 0.5
            var shade := 0.925 + noise * 0.52 + 0.061 * mottling
            match kind:
                "plaster":
                    shade -= 0.071 * pow(maxf(0.0,-mottling * 2.3),1.6)
                    shade += noise * 0.42
                "wood":
                    var ring := TAU * (fy * 7.0 / SIDE + mottling * 0.19 + 0.24 * cos(fx * TAU / SIDE))
                    shade += sin(ring) * 0.052 + cos(ring * 4.0) * 0.021 + mottling * 0.065
                "steel", "brass":
                    shade += sin(fy * TAU * 15.0 / SIDE) * 0.012
                "paper":
                    shade += noise * 0.37
                "concrete":
                    shade += (noise + 0.15 * mottling) * 0.88
                "fabric":
                    shade += (0.018 if x % 4 == 0 else -0.008)
                    shade += (0.018 if y % 4 == 0 else -0.008)
                "bakelite":
                    shade += noise * 0.18
            shade = clampf(shade, 0.62, 0.99)
            values[y * SIDE + x] = shade
            grain.set_pixel(x, y, Color(shade, shade * 0.985, shade * 0.95, 1.0))
            var surface_rough: float = clampf(_rough(kind) + (shade - 0.84) * 0.20, 0.13, 1.0)
            roughness.set_pixel(x, y, Color(surface_rough, surface_rough, surface_rough, 1.0))
    for y in range(SIDE):
        for x in range(SIDE):
            var l: float = values[y * SIDE + ((x - 1 + SIDE) % SIDE)]
            var r: float = values[y * SIDE + ((x + 1) % SIDE)]
            var u: float = values[((y - 1 + SIDE) % SIDE) * SIDE + x]
            var d: float = values[((y + 1) % SIDE) * SIDE + x]
            var n := Vector3((l - r) * 1.65, (u - d) * 1.65, 1.0).normalized()
            normals.set_pixel(x, y, Color(n.x * 0.5 + 0.5, n.y * 0.5 + 0.5, n.z * 0.5 + 0.5, 1.0))
    grain.generate_mipmaps()
    normals.generate_mipmaps()
    roughness.generate_mipmaps()
    var maps := {
        "albedo": ImageTexture.create_from_image(grain),
        "roughness": ImageTexture.create_from_image(roughness),
        "normal": ImageTexture.create_from_image(normals)
    }
    texture_cache[kind] = maps
    return maps

static func _rough(kind: String) -> float:
    match kind:
        "steel":
            return 0.40
        "brass":
            return 0.29
        "bakelite":
            return 0.47
        "glass":
            return 0.19
        "wood":
            return 0.67
        "fabric":
            return 0.94
        "paper":
            return 0.92
        _:
            return 0.88
