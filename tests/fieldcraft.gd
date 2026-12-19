extends SceneTree
## Direct optics under Dummy, plus actual button and movement events with a window.
const Landmarks = preload("res://scripts/landmarks.gd")
const OUT := "res://build/optics-captures"
var failed := false
var checks := 0
var photos := 0
var game: Node3D
var rendered := false

func _initialize() -> void:
    _run.call_deferred()

func _check(condition: bool, why: String) -> void:
    checks += 1
    if not condition:
        failed = true
        push_error("FIELDCRAFT_FAILED: "+why)

func _run() -> void:
    rendered = DisplayServer.get_name() != "headless"
    if rendered:
        DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
    root.size = Vector2i(1280,720)
    game = load("res://scenes/main.tscn").instantiate()
    game.persistence_enabled = false
    root.add_child(game)
    game._close_modal()
    game.player.set_process_unhandled_input(false)
    await _step(8)
    var actor = game.player
    var eye: Camera3D = game.eye
    var start := eye.fov
    await _key(KEY_F1)
    _check(not game.hud.visible and actor.can_move,"hidden interface")
    await _snap("01_street")
    await _key(KEY_F1)
    _check(game.hud.visible,"interface restoration")
    if rendered:
        _check(Input.mouse_mode==Input.MOUSE_MODE_CAPTURED,"mouse not captured")
        await _mouse(MOUSE_BUTTON_RIGHT,true)
        await _step(24)
        _check(actor.looking_closer and eye.fov < start*0.7,"button hold")
        await _mouse(MOUSE_BUTTON_LEFT,true)
        await _mouse(MOUSE_BUTTON_LEFT,false)
        _check(game.collected.is_empty() and not game.modal.visible, "range extended")
        await _mouse(MOUSE_BUTTON_RIGHT,false)
        await _step(24)
        _check(is_equal_approx(eye.fov,start),"released lens")
    actor.global_position = Vector3(-3.7,0.95,14.0)
    eye.look_at(Landmarks.STREET_POSTER)
    await _step(5)
    if rendered:
        await _mouse(MOUSE_BUTTON_RIGHT,true)
        await _step(19)
        await _snap("02_poster")
        await _mouse(MOUSE_BUTTON_LEFT,true)
        await _mouse(MOUSE_BUTTON_LEFT,false)
        await _mouse(MOUSE_BUTTON_RIGHT,false)
    else:
        actor.look_closer(true)
        actor._lens(0.3)
        game._inspect_at_center()
    _check(game.collected.has("poster") and game.page=="source" and not game.archive.print_view.back,"left inspection")
    _check(not actor.looking_closer and is_equal_approx(eye.fov,start),"lens stuck on object")
    await _key(KEY_ESCAPE)
    for option in 4:
        for still in 2:
            game.options.values.fov = option
            game.options.values.motion = still
            game.options.apply_to_player(actor,eye)
            start = eye.fov
            actor.look_closer(true)
            if still:
                _check(eye.fov < start and eye.h_offset==0.0 and eye.v_offset==0.0,"reduced motion")
            actor._lens(0.5)
            _check(eye.fov<start and is_equal_approx(eye.fov,start*0.54),"zoom %d"%option)
            actor.look_closer(false)
            actor._lens(0.5)
            _check(eye.fov==start,"FOV restored")
            actor.look_closer(true)
            actor._lens(0.5)
            game._menu()
            _check(eye.fov==start and not actor.looking_closer,"zoom into menu")
            game._close_modal()
    actor.look_closer(true)
    actor._lens(0.4)
    game._go_to("shop")
    _check(eye.fov == start and not actor.looking_closer, "zone change")
    actor.look_closer(true)
    actor._lens(0.4)
    game._interview("npc_shop")
    game._close_modal()
    _check(not actor.looking_closer and eye.fov == start and not eye.top_level, "conversation return")
    await _key(KEY_F1)
    await _key(KEY_J)
    _check(game.modal.visible and game.hud.visible, "dialog must restore interface")
    game.queue_free()
    await process_frame
    if not failed:
        print("FIELDCRAFT_OK: %d checks, %d framebuffers, mouse=%s"%[checks,photos,str(rendered)])
    quit(1 if failed else 0)

func _step(n: int) -> void:
    for i in n:
        await process_frame

func _mouse(index: MouseButton, down: bool) -> void:
    var event := InputEventMouseButton.new()
    event.position = root.get_visible_rect().size*0.5
    event.button_index = index
    event.pressed = down
    Input.parse_input_event(event)
    await _step(2)

func _key(code: Key) -> void:
    for pressed in [true,false]:
        var event := InputEventKey.new()
        event.keycode = code
        event.pressed = pressed
        Input.parse_input_event(event)
        await _step(2)

func _snap(id: String) -> void:
    if not rendered:
        return
    await RenderingServer.frame_post_draw
    var pixels := root.get_texture().get_image()
    _check(pixels != null and pixels.save_png(OUT+"/"+id+".png")==OK,"save "+id)
    photos += 1
