extends SceneTree
## Spoiler-free in-engine reel. This is shot choreography for Movie Maker.
## Continuous user-input validation lives in tests/journey_runner.gd.
## --fixed-fps 30 --write-movie build/hollow.avi --script res://tools/preview.gd
const Effects = preload("res://scripts/ambience.gd")
const L = preload("res://scripts/landmarks.gd")
const TITLE = preload("res://scenes/title.tscn")
const MAIN = preload("res://scenes/main.tscn")
const FPS := 30.0
var game
var cover
var veil := ColorRect.new()
var elapsed := 0
var shots := 0

func _initialize() -> void:
    _shoot.call_deferred()

func _cover(final := false) -> void:
    cover = TITLE.instantiate()
    cover.preview = true
    root.add_child(cover)
    if final:
        for button in cover.buttons:
            button.visible = false
        cover.resume_text.text = "第一案    ·    在怀声镇等你"
        cover.resume_text.position.y = 374
        cover.resume_text.add_theme_font_size_override("font_size",23)
    Input.mouse_mode = Input.MOUSE_MODE_HIDDEN

func _room(zone: String) -> void:
    if game.modal.visible:
        game._close_modal()
    if game.current_zone != zone:
        game._go_to(zone)
    if game.modal.visible:
        game._close_modal()
    game.hud.visible = false
    game.player.rotation = Vector3.ZERO
    game.eye.rotation = Vector3.ZERO
    game.eye.fov = 62

func _shot(name: String, duration: float, move := Callable(), fade := 0.17) -> void:
    var frames := roundi(FPS*duration)
    var ramp := maxf(1.0, FPS*fade)
    shots += 1
    print("PREVIEW_SHOT %02d   %5.2f   "%[shots,elapsed/FPS],name)
    for n in frames:
        var p := float(n)/(frames-1)
        if move.is_valid():
            move.call(p,n)
        var a := 1.0-smoothstep(0.0,ramp,float(mini(n,frames-1-n)))
        veil.color = Color(0.009,0.019,0.023,a)
        elapsed += 1
        await process_frame

func _camera(at: Vector3, to: Vector3, gaze: Vector3, end: Vector3, start_fov := 64.0, end_fov := 60.0) -> Callable:
    return func(p: float, _n: int):
        var s := p*0.55 + 0.45*smoothstep(0.0,1.0,p)
        game.player.global_position = at.lerp(to,s) - game.eye.position
        game.eye.look_at(gaze.lerp(end,s))
        game.eye.fov = lerpf(start_fov,end_fov,s)

func _expose(_p: float,n: int) -> void:
    if n == 22:
        game.darkroom.device.turn()
    if n in [36,44,52,60]:
        game.darkroom.device.move(1)
    if n == 68:
        game.darkroom._print()

func _shoot() -> void:
    if DisplayServer.get_name()=="headless":
        push_error("Use a real renderer to capture the film")
        quit(1)
        return
    if OS.get_cmdline_user_args().has("--preview-foley"):
        var directory := ProjectSettings.globalize_path("res://build/preview-audio")
        DirAccess.make_dir_recursive_absolute(directory)
        var clips := {"drawer":0.63,"page":0.24,"dial":0.24,"tape_leader":2.4,"ferry":3.0,"transmission":2.25}
        for key in clips:
            var wav := Effects._make_clip(key,clips[key],false)
            if wav.save_to_wav(directory.path_join(key+".wav")) != OK:
                push_error("Preview audio export failed")
                quit(1)
                return
    var layer := CanvasLayer.new()
    layer.layer = 95
    root.add_child(layer)
    layer.add_child(veil)
    veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _cover()
    await _shot("title",4.5,Callable(),0.47)
    cover.free()
    game = MAIN.instantiate()
    game.persistence_enabled = false
    game.options.values.quality = 2
    root.add_child(game)
    game.player.set_physics_process(false)
    game.player.set_process_unhandled_input(false)
    game.set_process_input(false)
    game.options.apply_to_window(root)
    await _shot("arrival",5.0,Callable(),0.25)
    _room("street")
    await _shot("street",5.5,_camera(Vector3(0.55,1.58,18.36),Vector3(-1.66,1.60,14.91),Vector3(-0.89,1.82,1.0),Vector3(-3.41,1.61,8.7),69,64))
    game.hud.visible = true
    await _shot("notice",3.0,_camera(Vector3(-2.46,1.54,15.21),Vector3(-3.75,1.52,14.05),L.STREET_POSTER,L.STREET_POSTER,62,48))
    game._investigate("poster")
    await _shot("print",3.5,func(_p,n):
        if n==49: game.archive.print_view.flip()
    )
    _room("school")
    await _shot("classroom",3.5,_camera(Vector3(-0.48,1.39,3.53),Vector3(0.55,1.57,1.29),Vector3(-0.22,1.94,-4.22),Vector3(0.66,1.79,-4.8),66,64))
    _room("shop")
    await _shot("shop",3.5,_camera(Vector3(0.59,1.44,3.33),Vector3(-1.29,1.52,2.86),Vector3(-1.79,1.55,-2.12),Vector3(-3.58,1.46,0.17),66,59))
    game._interview("npc_shop")
    await _shot("keeper",3.5)
    _room("street")
    await _shot("raincoat",3.5,_camera(Vector3(-1.7,1.49,9.88),Vector3(-2.69,1.43,8.52),Vector3(-5.0,1.71,6.7),L.RAINCOAT,58,45))
    game._interact("raincoat")
    _room("studio")
    await _shot("studio",3.5,_camera(Vector3(0.59,1.56,3.20),Vector3(-0.53,1.52,1.26),Vector3(0,1.69,-3.2),L.LAB_ENLARGER,68,61))
    game._interact("lab_envelope")
    game._close_modal()
    game._interact("enlarger")
    await _shot("film",4.5,_expose)
    _room("radio")
    await _shot("transmitter",3.0,_camera(Vector3(-0.35,1.64,2.19),Vector3(0.60,1.69,0.56),Vector3(-0.14,1.85,-2.44),Vector3(1.05,1.85,-2.4),66,61))
    game._interview("npc_radio")
    await _shot("operator",3.5)
    game._close_modal()
    game._investigate("tape")
    game._tape_start()
    game._tape_next()
    await _shot("tape",3.0)
    game._tape_complete()
    _room("ferry")
    await _shot("ferry",3.0,_camera(Vector3(0.41,1.44,1.94),Vector3(-0.13,1.51,-0.52),Vector3(0,1.93,-5.81),Vector3(-1.07,1.87,-6.1),67,60))
    _room("shrine")
    await _shot("shrine",3.0,_camera(Vector3(0.17,1.66,2.94),Vector3(0.06,1.75,0.58),Vector3(0,2.12,-3.70),Vector3(0,1.99,-3.51),64,55))
    _room("street")
    await _shot("after",3.0,_camera(Vector3(-0.28,1.83,15.82),Vector3(0.32,1.98,13.80),Vector3(-0.31,1.95,0.75),Vector3(2.41,5.72,1.0),67,55),0.27)
    game.free()
    _cover(true)
    await _shot("title_out",3.9,Callable(),0.48)
    cover.free()
    await process_frame
    print("PREVIEW_OK: %d shots, %d frames"%[shots,elapsed])
    quit(0)
