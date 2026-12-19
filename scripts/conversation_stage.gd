extends RefCounted
## Reversible, collision-checked conversation camera. The player body never moves.
var active: bool = false
var witness: Node3D
var camera: Camera3D
var saved_transform: Transform3D
var saved_top_level: bool
var saved_fov: float
var tween: Tween
var reduced_motion := false
var medium_shot := false
var depth := true
var old_attributes: CameraAttributes
var portrait_focus: CameraAttributesPractical
var from_actor := Vector3.BACK

func begin(actor: Node3D, eyes: Camera3D) -> void:
    if active and witness == actor:
        return
    finish()
    active = true
    witness = actor
    camera = eyes
    saved_transform = camera.transform
    saved_top_level = camera.top_level
    saved_fov = camera.fov
    old_attributes = camera.attributes
    var previous: Transform3D = camera.global_transform
    from_actor = previous.origin - actor.global_position
    from_actor.y = 0.0
    from_actor = from_actor.normalized() if from_actor.length() > .05 else Vector3.BACK
    camera.top_level = true
    camera.global_transform = previous
    reframe()

func reframe() -> void:
    if not active or not is_instance_valid(witness) or not is_instance_valid(camera):
        return
    if tween != null and tween.is_valid():
        tween.kill()
    var space: PhysicsDirectSpaceState3D = camera.get_world_3d().direct_space_state
    var ignored: Array[RID] = []
    var body: CollisionObject3D = witness.get_node_or_null("Body")
    if body != null:
        ignored.append(body.get_rid())
    var approach := from_actor
    var eye_line := float(witness.call("focus_height"))
    var at: Vector3 = camera.global_position
    var target: Vector3 = witness.global_position + Vector3(0,eye_line,0)
    var bias := -.22 if bool(witness.get("keeper")) else .126
    for angle in [bias, 0.0, 0.55, -0.55, 1.1, -1.1]:
        var candidate: Vector3 = witness.global_position + approach.rotated(Vector3.UP, angle) * (1.78 if medium_shot else 1.40) + Vector3(0,eye_line+.012,0)
        var path := PhysicsRayQueryParameters3D.create(camera.global_position, candidate, 1, ignored)
        var hit: Dictionary = space.intersect_ray(path)
        if not hit.is_empty():
            candidate = hit["position"] + hit["normal"] * 0.18
        if Vector2(candidate.x - target.x, candidate.z - target.z).length() < .81:
            continue
        var sphere := SphereShape3D.new()
        sphere.radius = 0.13
        var clearance := PhysicsShapeQueryParameters3D.new()
        clearance.shape = sphere
        clearance.transform = Transform3D(Basis.IDENTITY, candidate)
        clearance.collision_mask = 1
        clearance.exclude = ignored
        if not space.intersect_shape(clearance, 1).is_empty():
            continue
        var sight := PhysicsRayQueryParameters3D.create(candidate, target, 1, ignored)
        if not space.intersect_ray(sight).is_empty():
            continue
        at = candidate
        break
    var view: Vector2 = camera.get_viewport().get_visible_rect().size
    var compact: bool = view.x < 1100.0
    var to_camera := at-witness.global_position
    to_camera.y = 0.
    target += to_camera.normalized()*.084
    var distance: float = at.distance_to(target)
    var half_frame := .525 if compact else (.519 if medium_shot else .341)
    var target_fov := clampf(rad_to_deg(2.0 * atan(half_frame / maxf(distance, 0.1))), 13.0, 83.)
    if depth and RenderingServer.get_current_rendering_method()=="forward_plus" and DisplayServer.get_name()!="headless":
        if portrait_focus == null:
            portrait_focus = CameraAttributesPractical.new()
            portrait_focus.dof_blur_far_enabled = true
            camera.attributes = portrait_focus
        portrait_focus.dof_blur_far_distance = distance+.31
        portrait_focus.dof_blur_far_transition = 2.5
        portrait_focus.dof_blur_amount = .044 if medium_shot else .065
    var forward: Vector3 = (target - at).normalized()
    var right: Vector3 = forward.cross(Vector3.UP).normalized()
    var tan_half: float = tan(deg_to_rad(target_fov * 0.5))
    var screen_x: float = 0.5 if compact else (1.0 - minf(420.0, view.x * 0.36) / view.x - 22.0 / view.x) * 0.5
    var screen_y: float = .231 if compact else (.33 if medium_shot else .378)
    var look: Vector3 = target + right * distance * tan_half * view.x / view.y * (1.0 - screen_x * 2.0)
    look += Vector3.UP * distance * tan_half * (screen_y * 2.0 - 1.0)
    var framed := Transform3D(Basis.looking_at(look - at, Vector3.UP), at)
    if reduced_motion:
        camera.fov = target_fov
        camera.global_transform = framed
        return
    tween = camera.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    tween.tween_property(camera, "global_transform", framed, 0.31)
    tween.parallel().tween_property(camera, "fov", target_fov, 0.31)

func finish() -> void:
    if tween != null and tween.is_valid():
        tween.kill()
    if active and is_instance_valid(camera):
        camera.top_level = saved_top_level
        camera.transform = saved_transform
        camera.fov = saved_fov
        camera.attributes = old_attributes
    old_attributes = null
    portrait_focus = null
    active = false
    witness = null
