extends Node
## Reflect the eye over the paving plane and invert the vertical screen axis.
## The base slab and the puddle are on layer 2, excluded from this camera.
## No self-sampling, scene copies, physics copies or per-frame readback.
const PLANE := 0.036
var reflected_view: SubViewport
var mirror: Camera3D
var road: ShaderMaterial
var quality: int
var previous := Transform3D.IDENTITY
var previous_fov := -1.0
var area := Vector2i.ZERO
var warmup := 4

func mount(source: ShaderMaterial, detail: int) -> void:
    road = source
    quality = detail
    reflected_view = SubViewport.new()
    reflected_view.handle_input_locally = false
    reflected_view.gui_disable_input = true
    reflected_view.render_target_update_mode = SubViewport.UPDATE_ONCE
    reflected_view.positional_shadow_atlas_size = 0
    reflected_view.size = Vector2i(384,216)
    add_child(reflected_view)
    mirror = Camera3D.new()
    mirror.cull_mask = 1
    mirror.far = 78.0 if quality>=2 else 44.0
    mirror.near = 0.1
    reflected_view.add_child(mirror)
    road.set_shader_parameter("has_mirror", true)
    road.set_shader_parameter("reflected", reflected_view.get_texture())
    process_priority = 150

func _process(_delta: float) -> void:
    var main := get_viewport()
    var eye := main.get_camera_3d()
    if not is_instance_valid(eye):
        return
    var frame := Vector2i(main.get_visible_rect().size)
    if frame == area and previous == eye.global_transform and is_equal_approx(eye.fov,previous_fov) and warmup <= 0:
        return
    if mirror.environment == null:
        var day := eye.get_world_3d().environment
        if day:
            mirror.environment = day.duplicate() as Environment
            mirror.environment.ssao_enabled = false
            mirror.environment.ssr_enabled = false
            mirror.environment.glow_enabled = false
    if area != frame:
        area = frame
        var factor := 0.46 if quality == 2 else 0.31
        var limit := 1180 if quality == 2 else 620
        factor = minf(factor, float(limit)/maxi(1,frame.x))
        reflected_view.size = Vector2i(Vector2(frame)*factor).maxi(2)
    previous = eye.global_transform
    previous_fov = eye.fov
    var t := previous
    t.origin.y = 2.0 * PLANE - t.origin.y
    t.basis.x.y *= -1
    t.basis.z.y *= -1
    t.basis.y = t.basis.z.cross(t.basis.x)
    mirror.global_transform = t
    mirror.fov = eye.fov
    reflected_view.render_target_update_mode = SubViewport.UPDATE_ONCE
    warmup -= 1

func _exit_tree() -> void:
    if road:
        road.set_shader_parameter("has_mirror", false)
        road.set_shader_parameter("reflected", null)
