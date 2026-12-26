extends CharacterBody3D
## A low jump clears a doorstep, not a whole fence.
@export var jump_speed: float = 4.0
var _jump_requested := false
const Seat = preload("res://scripts/sets/seat.gd")
var _seat := {}
var _entry_pos := Vector3.ZERO
var _entry_hull: CapsuleShape3D
var _entry_eye := Vector3.ZERO
var _hull: CollisionShape3D
var _seat_yaw := 0.0
var seat_exit_blocked := false
var gravity: float = float(ProjectSettings.get_setting("physics/3d/default_gravity", 16.0))
@export var walk_speed: float = 4.2
@export var look_sensitivity: float = 0.0021
var can_move := true
var reduced_motion := false
var looking_closer := false
# Optional single-press travel for switches and players who cannot hold two
# keys at the same time. Uses ordinary sweeps, velocity and collision layers.
var step_mode:=false
var step_left:=0.
var step_heading:=Vector3.ZERO
var step_fast:=false
var _base_fov := 0.0
var _stride := 0.0
var _amplitude := 0.0
var safe_position := Vector3(0, 1.01, 18)
@onready var eyes: Camera3D = $Camera3D

func is_seated() -> bool:
    return not _seat.is_empty()

func seat_focus() -> Dictionary:
    if not can_move or is_seated(): return {}
    return Seat.pick(self, eyes)

# Host owns modal/crossing/capture guards. This method rechecks current aim at activation.
func seat_interact() -> bool:
    if not can_move: return false
    if is_seated():
        stand_from_seat()
        return true
    step_left=0.
    var target := seat_focus()
    if target.is_empty(): return false
    var hulls := find_children("*","CollisionShape3D",false,false)
    if hulls.is_empty(): return false
    _hull = hulls[0] as CollisionShape3D
    _entry_hull = _hull.shape as CapsuleShape3D
    if not _entry_hull: return false
    _entry_pos=global_position
    _entry_eye=eyes.position
    _seat=target
    seat_exit_blocked=false
    var forward: Vector3=target.forward
    _seat_yaw=atan2(-forward.x,-forward.z)
    _hull.shape=Seat.small_capsule()
    global_position=target.torso
    rotation.y=_seat_yaw
    eyes.position=Vector3(0,.31,0)
    eyes.rotation=Vector3.ZERO
    velocity=Vector3.ZERO
    _jump_requested=false
    reset_lens()
    reset_physics_interpolation()
    return true

func stand_from_seat() -> bool:
    if not is_seated(): return true
    var target: Variant = Seat.exit_point(self,_entry_pos,_seat.point,_seat.forward,_entry_hull)
    if target == null:
        seat_exit_blocked=true
        return false
    clear_seat_for_zone()
    global_position=target
    reset_physics_interpolation()
    return true

# For zone replacement ONLY: host must provide a safe spawn immediately afterwards.
func clear_seat_for_zone() -> void:
    if not is_seated(): return
    _hull.shape=_entry_hull
    eyes.position=_entry_eye
    _entry_hull=null
    _seat={}
    seat_exit_blocked=false
    velocity=Vector3.ZERO
    _jump_requested=false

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
    step_left=0.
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
    if is_seated(): return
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
    _playfield_input(event, Input.mouse_mode == Input.MOUSE_MODE_CAPTURED)

func _playfield_input(event: InputEvent, captured: bool) -> void:
    if not can_move or not captured:
        return
    if event is InputEventKey and not event.echo and not event.ctrl_pressed and not event.meta_pressed and not event.alt_pressed:
        if step_mode and event.pressed and event.keycode in [KEY_W,KEY_A,KEY_S,KEY_D]:
            if not is_seated():
                var side:=float(event.keycode==KEY_D)-float(event.keycode==KEY_A)
                var depth:=float(event.keycode==KEY_S)-float(event.keycode==KEY_W)
                step_fast=event.shift_pressed
                step_left=2.25 if step_fast else .75
                step_heading=global_transform.basis*Vector3(side,0,depth)
            get_viewport().set_input_as_handled()
            return
        if event.keycode==KEY_Q:
            look_closer(event.pressed)
            get_viewport().set_input_as_handled()
            return
        if event.keycode==KEY_HOME and event.pressed:
            eyes.rotation.x=0.
            get_viewport().set_input_as_handled()
            return
        if event.keycode in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:
            # A single tap is usable on its own, even below one physics tick.
            if event.pressed:
                var tap:=.007 if looking_closer else .022
                var dx:=float(event.keycode==KEY_LEFT)-float(event.keycode==KEY_RIGHT)
                var dy:=float(event.keycode==KEY_UP)-float(event.keycode==KEY_DOWN)
                if step_mode:
                    _turn_view(dx*deg_to_rad(7.5 if event.shift_pressed else 45.),dy*deg_to_rad(3. if event.shift_pressed else 12.))
                else:
                    _turn_view(dx*tap,dy*tap)
            get_viewport().set_input_as_handled()
            return
    if event is InputEventKey and event.keycode == KEY_SPACE and event.pressed and not event.echo:
        # GUI gets priority: this is unhandled playfield input only.
        if not event.alt_pressed and not event.ctrl_pressed and not event.meta_pressed:
            if is_seated():
                stand_from_seat()
            elif is_on_floor():
                _jump_requested = true
            get_viewport().set_input_as_handled()
        return
    if event is InputEventMouseMotion:
        var gain := look_sensitivity
        if _base_fov > 0.0:
            gain *= tan(deg_to_rad(eyes.fov * 0.5)) / tan(deg_to_rad(_base_fov * 0.5))
        _turn_view(-event.screen_relative.x * gain,-event.screen_relative.y * gain)

func _turn_view(yaw: float, pitch: float) -> void:
    rotate_y(yaw)
    if is_seated():
        rotation.y = _seat_yaw + clampf(angle_difference(_seat_yaw,rotation.y),-1.92,1.92)
    eyes.rotation.x=clampf(eyes.rotation.x+pitch,-1.4,1.4)

func _physics_process(delta: float) -> void:
    var captured:=Input.mouse_mode==Input.MOUSE_MODE_CAPTURED
    if captured and can_move:
        var yaw:=float(Input.is_key_pressed(KEY_LEFT))-float(Input.is_key_pressed(KEY_RIGHT))
        var pitch:=float(Input.is_key_pressed(KEY_UP))-float(Input.is_key_pressed(KEY_DOWN))
        if not step_mode and (yaw!=0. or pitch!=0.):
            var factor:=delta*(.57 if looking_closer else 1.94)
            _turn_view(yaw*factor,pitch*factor*.72)
        if looking_closer and not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and not Input.is_key_pressed(KEY_Q):
            look_closer(false)
    _move_tick(delta,captured)

func _move_tick(delta: float, captured: bool) -> void:
    # Consume once, even if the player opened a menu or changed zone before this tick.
    if is_seated():
        velocity=Vector3.ZERO
        _jump_requested=false
        return
    if not can_move or not captured: step_left=0.
    var jump_now := _jump_requested and can_move and captured
    _jump_requested = false
    # Last zone entry is a known clear point. Also recover from future asset gaps.
    if global_position.y < -4.0:
        global_position = safe_position
        velocity = Vector3.ZERO
        # Consume this tick. The last floor state belongs to the old position.
        # A held movement key must not displace the player before recovery.
        return
    if jump_now and is_on_floor():
        velocity.y = jump_speed
    elif not is_on_floor():
        velocity.y -= gravity * delta
    else:
        velocity.y = -0.1
    var direction: Vector3 = Vector3.ZERO
    if can_move and captured:
        var left_right: float = float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A))
        var forward_back: float = float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W))
        direction = (global_transform.basis * Vector3(left_right, 0.0, forward_back)).normalized()
        var speed: float = walk_speed * (1.35 if Input.is_key_pressed(KEY_SHIFT) else 1.0)
        if step_mode:
            direction=step_heading
            speed=minf(step_left/maxf(.0001,delta),walk_speed*(1.35 if step_fast else 1.))
            step_left=maxf(0.,step_left-speed*delta)
        velocity.x = direction.x * speed
        velocity.z = direction.z * speed
    else:
        velocity.x = 0.0
        velocity.z = 0.0
    move_and_slide()
    # A wall may still be reported while sliding parallel to a jamb.
    # End the step only if the requested direction is actually blocked.
    if step_left>0. and is_on_wall() and get_position_delta().dot(step_heading)<.0001:
        step_left=0.
