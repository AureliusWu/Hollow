extends SceneTree
## Camera passes for the spoiler-free preview only. No progress, HUD or save.
## The separate street walk records player inputs using the same packed assets.
const PRINTS := "user://qa/v60-preview/"
var game
var eye: Camera3D
var proofs := false
var shots := []
var failed := false

func _initialize() -> void:
    run.call_deferred()

func shot(label: String, area: String, start: Vector3, stop: Vector3, aim: Vector3, end_aim: Vector3,
        lens: float, frames: int, action := "") -> void:
    if game.current_zone != area:
        game._go_to(area)
    game.layer.hide()
    game.player.can_move = false
    game.player.set_physics_process(false)
    game.player.global_position = start - Vector3.UP * 0.62
    eye.global_position = start
    eye.look_at(aim)
    eye.fov = lens
    # A few extra frames on either side keep scene activation and settling
    # separate from each usable take. All positions describe actual 3D paths.
    for i in 10: await process_frame
    var first := Engine.get_frames_drawn()
    var count := 3 if proofs else frames
    for frame in count:
        var t := float(frame) / (count - 1)
        var u := 0.54 * t + 0.46 * smoothstep(0.0, 1.0, t)
        game.player.global_position = start.lerp(stop, u) - Vector3.UP * 0.62
        eye.global_position = start.lerp(stop, u)
        eye.look_at(aim.lerp(end_aim, u))
        eye.fov = lens
        if action != "" and frame == (1 if proofs else 20):
            game.neighbors.act(action)
        if frame in [0, count / 2, count - 1]:
            await RenderingServer.frame_post_draw
            var name := PRINTS + label + "_" + str(frame) + ".png"
            if root.get_texture().get_image().save_png(name) != OK:
                failed = true
        await process_frame
    shots.append({"label":label, "first":first, "frames":count, "zone":area})
    print("TAKE ", label, " ", first, " frames=", count)
    for i in 6: await process_frame

func run() -> void:
    proofs = OS.get_cmdline_user_args().has("--proofs")
    if DisplayServer.get_name() == "headless" or (not proofs and Engine.get_write_movie_path().is_empty()):
        push_error("Use the real renderer with --write-movie or -- --proofs")
        quit(1)
        return
    if DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(PRINTS)):
        push_error("Choose an empty profile")
        quit(1)
        return
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PRINTS))
    game = load("res://scenes/main.tscn").instantiate()
    game.persistence_enabled = false
    root.add_child(game)
    game.modal.hide()
    eye = game.eye
    AudioServer.set_bus_mute(AudioServer.get_bus_index("Hollow Music"), true)
    await shot("01_gate", "street", Vector3(-0.42, 1.08, 17.32), Vector3(0.1, 1.69, 13.45),
        Vector3(0, 1.58, 4.1), Vector3(0.67, 2.46, -2.25), 54, 155)
    await shot("02_lane", "street", Vector3(3.26, 1.5, 9.27), Vector3(6.75, 1.36, 9.24),
        Vector3(11.6, 1.91, 8.53), Vector3(11.5, 1.17, 8.79), 57, 121)
    await shot("03_cover", "street", Vector3(8.45, 1.29, 10.05), Vector3(9.08, 1.47, 10.06),
        Vector3(10.36, 2.07, 8.14), Vector3(10.39, 2.29, 8.44), 53, 117, "detail.awning")
    await shot("04_workbench", "street", Vector3(6.54, 1.48, 3.14), Vector3(8.48, 1.36, 3.0),
        Vector3(10.91, 1.43, 2.76), Vector3(10.66, 1.33, 2.36), 56, 128)
    await shot("05_wheel", "street", Vector3(9.92, 1.33, 3.13), Vector3(9.15, 1.62, 3.03),
        Vector3(8.89, 1.6, 4.24), Vector3(8.9, 1.57, 4.24), 41, 111, "detail.spin")
    await shot("06_bike", "street", Vector3(-2.98, 1.31, 9.33), Vector3(-2.88, 0.9, 7.91),
        Vector3(-4.3, 1.07, 8.49), Vector3(-4.29, .795, 7.96), 46, 149)
    await shot("07_bowls", "street", Vector3(-1.88, 1.43, -28.39), Vector3(-2.69, 1.29, -28.61),
        Vector3(-2.53, 1.06, -29.73), Vector3(-2.87, 1.0, -29.68), 36, 138)
    await shot("08_sky", "street", Vector3(-.27, 1.82, -29.42), Vector3(.15, 1.58, -26.29),
        Vector3(.38, 2.06, -19.71), Vector3(-.41, 4.68, -17.85), 64, 178)
    await shot("09_dock", "ferry", Vector3(-.62, 1.62, 3.81), Vector3(.16, 1.41, 1.55),
        Vector3(-.62, 1.71, -4.4), Vector3(1.32, 1.51, -4.2), 52, 118)
    await shot("10_letter", "ferry", Vector3(2.05, 1.3, 3.22), Vector3(2.91, 1.29, 3.46),
        Vector3(4.42, 1.04, 3.11), Vector3(4.20, 1.18, 3.79), 43, 128)
    await shot("11_glass", "ferry", Vector3(3.26, 1.46, .15), Vector3(3.86, 1.56, -.78),
        Vector3(5.33, 1.56, -.64), Vector3(5.4, 1.5, -.64), 47, 124)
    await shot("12_tape", "radio", Vector3(-.09, 1.53, -.36), Vector3(1.18, 1.34, -.65),
        Vector3(1.77, 1.38, -2.41), Vector3(1.88, 1.34, -2.2), 42, 158)
    var file := FileAccess.open(PRINTS + "takes.json", FileAccess.WRITE)
    file.store_string(JSON.stringify(shots))
    file.close()
    game.queue_free()
    for i in 5: await process_frame
    print("PREVIEW takes=", shots.size(), " failed=", failed)
    quit(1 if failed else 0)
