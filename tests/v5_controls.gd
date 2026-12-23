extends SceneTree
## Device-independent control contracts. Does not write a case save or change OS window mode.
const Options = preload("res://scripts/options/player_options.gd")
const Walker = preload("res://scripts/player.gd")
var failed := false

func _initialize() -> void:
    _run.call_deferred()

func check(value: bool, label: String) -> void:
    if not value:
        push_error("V5_CONTROLS_FAIL " + label)
        failed = true

func key(code: Key, down := true, alt := false, echo := false) -> InputEventKey:
    var ev := InputEventKey.new()
    ev.keycode = code
    ev.pressed = down
    ev.alt_pressed = alt
    ev.echo = echo
    return ev

func _run() -> void:
    if DisplayServer.get_name() != "headless":
        push_error("For live-window tests use the independent desktop QA runner.")
        quit(2)
        return
    var prefs := Options.new()
    prefs.initialize(false)
    check(not prefs.handle_fullscreen(key(KEY_ENTER), root), "ordinary Enter")
    check(prefs.handle_fullscreen(key(KEY_ENTER,true,true), root) and prefs.values.window == 1, "shortcut toggled")
    check(prefs.handle_fullscreen(key(KEY_ENTER,true,true,true), root) and prefs.values.window == 1, "typematic does not toggle")
    check(prefs.handle_fullscreen(key(KEY_ENTER,false), root), "release swallowed after Alt release")
    check(not prefs.handle_fullscreen(key(KEY_ENTER,false), root), "ordinary release not trapped")
    check(prefs.handle_fullscreen(key(KEY_KP_ENTER,true,true), root) and prefs.values.window == 0, "numpad shortcut toggles back")
    prefs.handle_fullscreen(key(KEY_KP_ENTER,false), root)
    var pen := Node3D.new()
    root.add_child(pen)
    var floor_body := StaticBody3D.new()
    var ground := CollisionShape3D.new()
    var surface := BoxShape3D.new()
    surface.size = Vector3(10, 1, 10)
    ground.shape = surface
    floor_body.add_child(ground)
    floor_body.position.y = -0.5
    pen.add_child(floor_body)
    var p := Walker.new()
    var hull := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.32
    capsule.height = 1.8
    hull.shape = capsule
    p.add_child(hull)
    var eye := Camera3D.new()
    eye.name = "Camera3D"
    p.add_child(eye)
    p.position.y = 1.1
    pen.add_child(p)
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    for i in 30:
        await physics_frame
    var base := p.position.y
    check(p.is_on_floor(), "landed at start")
    var captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
    # The headless platform has no captured mouse. Pass capture state at the
    # input boundary only; the CharacterBody, floor, input handlers, gravity,
    # fixed ticks, move_and_slide and floor detections below are production code.
    p.set_physics_process(false)
    p._playfield_input(key(KEY_SPACE), true)
    p._playfield_input(key(KEY_SPACE, false), true)
    var peak := base
    var speed_at_4 := 0.0
    var speed_at_5 := 0.0
    for frame in 50:
        await physics_frame
        p._move_tick(1.0/60.0, true)
        peak = maxf(peak, p.position.y)
        if frame == 4:
            speed_at_4 = p.velocity.y
            p._playfield_input(key(KEY_SPACE), true)
            p._playfield_input(key(KEY_SPACE, false), true)
        elif frame == 5:
            speed_at_5 = p.velocity.y
        elif frame >= 30:
            p._playfield_input(key(KEY_SPACE, true, false, true), true)
    check(peak - base > 0.40 and peak - base < 0.65, "jump apex")
    check(speed_at_4 > 0.0 and speed_at_5 < speed_at_4, "no airborne jump")
    check(p.is_on_floor() and absf(p.position.y - base) < 0.02, "landed; repeat ignored")
    p._playfield_input(key(KEY_SPACE), false)
    p._move_tick(1.0/60.0, false)
    check(p.is_on_floor(), "uncaptured cursor cannot jump")
    p._playfield_input(key(KEY_SPACE), true)
    p.can_move = false
    p._move_tick(1.0/60.0, true)
    check(p.is_on_floor(), "opening modal cancels pending jump")
    p._playfield_input(key(KEY_SPACE), true)
    p.can_move = true
    p._move_tick(1.0/60.0, true)
    check(p.is_on_floor(), "modal keypress does not leak into next play tick")
    print("V5_CONTROLS_JUMP apex_m=%.3f landing_m=%.3f simulated_capture=true" % [peak-base,p.position.y-base])
    if not failed:
        print("V5_CONTROLS_PASS shortcut=OK floor=OK captured=",captured)
    quit(1 if failed else 0)
