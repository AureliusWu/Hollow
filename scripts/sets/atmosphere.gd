extends RefCounted
const CLOUDS = preload("res://assets/shaders/clouds.gdshader")
const FILM = preload("res://assets/shaders/film.gdshader")
var env: Environment
var sun: DirectionalLight3D
var sky: Sky
var sky_paint: ShaderMaterial
var film: ShaderMaterial

func setup(root: Node3D) -> void:
    var environment := WorldEnvironment.new()
    environment.name = "WorldEnvironment"
    env = Environment.new()
    sky = Sky.new()
    sky.radiance_size = Sky.RADIANCE_SIZE_128
    sky_paint = ShaderMaterial.new()
    sky_paint.shader = CLOUDS
    sky.sky_material = sky_paint
    env.sky = sky
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.fog_enabled = true
    env.fog_sun_scatter = 0.12
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    env.tonemap_white = 4.8
    env.tonemap_exposure = 1.27
    environment.environment = env
    root.add_child(environment)
    sun = DirectionalLight3D.new()
    sun.name = "Sunlight"
    sun.rotation_degrees = Vector3(-26,-38,0)
    sun.shadow_enabled = true
    sun.shadow_blur = 2.5
    sun.light_angular_distance = 1.45
    sun.directional_shadow_max_distance = 62
    root.add_child(sun)
    # Grade the world only. The HUD and the photographs in the notebook keep
    # their defined contrast regardless of the time of day.
    var layer := CanvasLayer.new()
    layer.layer = 0
    var veil := ColorRect.new()
    veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
    film = ShaderMaterial.new()
    film.shader = FILM
    veil.material = film
    layer.add_child(veil)
    root.add_child(layer)

func adjust(zone: String, unsettled: bool, outcome: String, quality: int, still: bool) -> void:
    var open_air := zone in ["street", "ferry"]
    var night := unsettled and outcome.is_empty()
    var dawn := not outcome.is_empty()
    var forward := RenderingServer.get_current_rendering_method() == "forward_plus"
    var ambient_occlusion := forward and quality >= 1
    film.set_shader_parameter("still", still)
    if forward:
        env.ssao_enabled = ambient_occlusion
        env.ssao_radius = 1.15
        env.ssao_intensity = 2.4
        env.ssao_power = 1.45
        env.ssao_light_affect = 0.35
        env.ssao_detail = 0.60
        env.glow_enabled = quality != 0
        env.glow_intensity = 0.42 if open_air else 0.35
        env.glow_bloom = 0.025
        env.glow_hdr_threshold = 1.38
        env.ssr_enabled = quality == 2 and zone == "street"
        env.ssr_max_steps = 48
    sky_paint.set_shader_parameter("horizon", Color("7295a9") if night else (Color("ffda97") if dawn else Color("f3b372")))
    sky_paint.set_shader_parameter("zenith", Color("112338") if night else (Color("45789a") if dawn else Color("264656")))
    sky_paint.set_shader_parameter("mist", Color("496573") if night else Color("94aebb"))
    sky_paint.set_shader_parameter("cloud_seed", 4.5 if dawn else (1.6 if night else 0.0))
    env.background_mode = Environment.BG_SKY if open_air else Environment.BG_COLOR
    env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY if open_air else Environment.REFLECTION_SOURCE_DISABLED
    env.background_color = Color("2c373b")
    env.ambient_light_color = Color("b1ccde") if open_air else Color("c5d4d2")
    env.ambient_light_energy = (0.41 if night else (0.64 if dawn else 0.53)) if zone == "street" else (0.32 if night else 0.41)
    env.fog_light_color = (Color("345367") if night else (Color("cfb493") if dawn else Color("809999"))) if open_air else Color("617477")
    env.fog_density = (0.018 if night else 0.009) if open_air else 0.0025
    env.fog_sky_affect = 0.24
    sun.light_color = Color("95c9e0") if night else Color("ffd493")
    sun.light_energy = (0.22 if night else 0.51) if zone == "street" else 0.12
    sun.shadow_enabled = quality > 0 or not open_air
    sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if quality >= 2 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
