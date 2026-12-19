extends CharacterBody3D
## First-person desktop player. No combat, jumping, or advanced movement.
@export var walk_speed: float = 4.2
@export var look_sensitivity: float = 0.0021
var can_move := true
var reduced_motion := false
var looking_closer := false
var _base_fov := 0.0
var _stride := 0.0
var _amplitude := 0.0
var safe_position := Vector3(0, 1.01, 18)
@onready var eyes: Camera3D = $Camera3D

# Focal length changes only. Looking closer never extends the interaction ray.
func look_closer(pressed: bool) -> void:
    if pressed and can_move:
        if _base_fov == 0.0:
            _base_fov = eyes.fov
        looking_closer = true
    elif not pressed:
        looking_closer = false
    if reduced_motion:
        _lens(0.0)

func reset_lens() -> void:
    looking_closer = false
    if _base_fov > 0.0:
        eyes.fov = _base_fov
        _base_fov = 0.0
    _amplitude = 0.0
    eyes.h_offset = 0.0
    eyes.v_offset = 0.0

func _lens(delta: float) -> void:
    if _base_fov <= 0.0:
        return
    var target := maxf(31.0, _base_fov * 0.54) if looking_closer else _base_fov
    eyes.fov = target if reduced_motion else move_toward(eyes.fov, target, delta * 230.0)
    if not looking_closer and is_equal_approx(eyes.fov, _base_fov):
        _base_fov = 0.0

func _process(delta: float) -> void:
    if not can_move:
        return
    _lens(delta)
    if reduced_motion:
        return
    var speed := Vector2(get_real_velocity().x, get_real_velocity().z).length()
    var amount := clampf(speed / walk_speed, 0.0, 1.2) if is_on_floor() and not looking_closer else 0.0
    _amplitude = move_toward(_amplitude, amount, delta * 6.0)
    _stride = fmod(_stride + minf(speed * delta, 0.20) * 1.78, TAU)
    # Sub-centimetre shifts leave the aiming basis and collision volume alone.
    eyes.h_offset = sin(_stride) * _amplitude * 0.005
    eyes.v_offset = -cos(_stride * 2.0) * _amplitude * 0.008

func _unhandled_input(event: InputEvent) -> void:
    if not can_move or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
        return
    if event is InputEventMouseMotion:
        var gain := look_sensitivity
        if _base_fov > 0.0:
            gain *= tan(deg_to_rad(eyes.fov * 0.5)) / tan(deg_to_rad(_base_fov * 0.5))
        rotate_y(-event.screen_relative.x * gain)
        eyes.rotate_x(-event.screen_relative.y * gain)
        eyes.rotation.x = clampf(eyes.rotation.x, -1.4, 1.4)

func _physics_process(delta: float) -> void:
    # Last zone entry is a known clear point. Also recover from future asset gaps.
    if global_position.y < -4.0:
        global_position = safe_position
        velocity = Vector3.ZERO
        # Consume this tick. The last floor state belongs to the old position.
        # A held movement key must not displace the player before recovery.
        return
    if not is_on_floor():
        velocity.y -= 16.0 * delta
    else:
        velocity.y = -0.1
    var direction: Vector3 = Vector3.ZERO
    if can_move and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        var left_right: float = float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A))
        var forward_back: float = float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W))
        direction = (global_transform.basis * Vector3(left_right, 0.0, forward_back)).normalized()
        var speed: float = walk_speed * (1.35 if Input.is_key_pressed(KEY_SHIFT) else 1.0)
        velocity.x = direction.x * speed
        velocity.z = direction.z * speed
    else:
        velocity.x = 0.0
        velocity.z = 0.0
    move_and_slide()
