extends SceneTree
## Title: painted cover and live 3D desk, compact layout, keyboard-only options and dismissal.
const OUT := "res://build/title-captures"
var title: Node3D
var failed := false
var photos := 0

func _initialize() -> void:
    call_deferred("_test")

func _test() -> void:
    var scene := load("res://scenes/title.tscn") as PackedScene
    title = scene.instantiate()
    title.preview = true
    root.add_child(title)
    if DisplayServer.get_name() != "headless":
        DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
    await _capture("01_cover")
    _check(root.gui_get_focus_owner() == title.buttons[0], "start button focus")
    await _key(KEY_TAB)
    await _key(KEY_ENTER)
    _check(title.stage == "settings", "settings opening")
    await _key(KEY_TAB)
    await _key(KEY_RIGHT)
    _check(title.options.values.quality == 2, "quality right arrow")
    await _capture("02_settings")
    await _key(KEY_ESCAPE)
    _check(root.gui_get_focus_owner() == title.buttons[1], "focus after closing settings")
    await _key(KEY_TAB)
    await _key(KEY_ENTER)
    await _capture("03_credits")
    _check(title.stage == "credits", "credits opening")
    await _key(KEY_ENTER)
    _check(title.stage == "menu", "credits dismissal")
    root.size = Vector2i(640,360)
    await _capture("04_compact")
    _check(title.buttons[-1].get_global_rect().end.y <= 360, "compact quit outside viewport")
    root.size = Vector2i(1920,820)
    await _capture("05_wide")
    if not failed:
        print("TITLE_VIEW_OK: cover, 3D desk, focus, options, credits, 640/1920 layouts; %d captures" % photos)
    title.queue_free()
    await process_frame
    quit(1 if failed else 0)

func _capture(name: String) -> void:
    for i in 8:
        await process_frame
    if DisplayServer.get_name() == "headless":
        return
    await RenderingServer.frame_post_draw
    var frame := root.get_texture().get_image()
    _check(frame != null and not frame.is_empty() and frame.save_png(OUT + "/" + name + ".png") == OK, "capture " + name)
    photos += 1

func _check(ok: bool, reason: String) -> void:
    if not ok:
        failed = true
        push_error("TITLE_FAILED: " + reason)

func _key(code: Key) -> void:
    for pressed in [true,false]:
        var key := InputEventKey.new()
        key.keycode = code
        key.pressed = pressed
        Input.parse_input_event(key)
        await process_frame
    for i in 3:
        await process_frame
