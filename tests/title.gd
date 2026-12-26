extends SceneTree
## Title: painted cover and live 3D desk, compact layout, keyboard-only options and dismissal.
const OUT := "res://build/title-captures"
var title: Node3D
var failed := false
var photos := 0

func _initialize() -> void:
    call_deferred("_test")

func _test() -> void:
    root.size = Vector2i(1280,720)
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
    _check(title.stage == "listening" and title.listening.rows.size() == 12, "ten score tracks plus two interludes")
    var deck = title.listening.player
    _check(deck.current == 0 and title.sound.tune == "", "title layer must stop")
    await _key(KEY_SPACE)
    _check(deck.paused, "pause deck")
    title.listening.seekbar.value = 25.5
    await _key(KEY_LEFT)
    _check(deck.paused and absf(deck.position_seconds()-20.5)<0.05, "rewind while paused")
    title.listening.seekbar.value = 12
    title.listening.seekbar.value = 19
    await _key(KEY_RIGHT)
    _check(deck.paused and absf(title.listening.seekbar.value - 24)<0.05, "drag and step while paused")
    await _key(KEY_SPACE)
    _check(not deck.paused, "resume deck")
    await _capture("06_listen")
    _check(title.listening.rows[-1].get_global_rect().end.y <= root.size.y, "playlist overflow")
    for i in title.listening.rows.size():
        title.listening.rows[i].pressed.emit()
        _check(deck.current == i and deck.stream.get_length()>1, "selected track %d" % i)
    deck._on_finished()
    _check(deck.at_end, "stop at last track")
    deck.toggle()
    _check(not deck.at_end and deck.current == 0, "repeat album")
    root.size = Vector2i(640,360)
    await _capture("07_listen_compact")
    _check(title.listening.toggle.get_global_rect().end.y <= root.size.y, "transport off screen")
    await _key(KEY_ESCAPE)
    _check(title.stage == "menu" and title.sound.tune == "letter" and title.listening == null and root.gui_get_focus_owner() == title.buttons[2], "return from soundtrack")
    root.size = Vector2i(1280,720)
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
        print("TITLE_VIEW_OK: cover, 3D desk, focus, options, score player, credits, 640/1920 layouts; %d captures" % photos)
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
