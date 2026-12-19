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

func _shot(name: String, duration: float, move := Callable(), fade := 0.17, fade_out := true) -> void:
    var frames := roundi(FPS*duration)
    var ramp := maxf(1.0, FPS*absf(fade))
    shots += 1
    print("PREVIEW_SHOT %02d   %5.2f   "%[shots,elapsed/FPS],name)
    for n in frames:
        var p := float(n)/(frames-1)
        if move.is_valid():
            move.call(p,n)
        var a := 1.-smoothstep(0.,ramp,float(n)) if fade>=0. else 0.
        if fade_out:a=maxf(a,1.-smoothstep(0.,ramp,float(frames-1-n)))
        veil.color = Color(0.009,0.019,0.023,a)
        elapsed += 1
        await process_frame
        if n==int(frames*.77) and OS.get_cmdline_user_args().has("--preview-stills"):
            var folder:=ProjectSettings.globalize_path("res://build/preview-stills")
            DirAccess.make_dir_recursive_absolute(folder)
            var frame:=root.get_texture().get_image()
            if frame==null or frame.save_png(folder.path_join("%02d_%s.png"%[shots,name]))!=OK:
                push_error("Preview still missing "+name)
                quit(1)
                return

func _camera(at: Vector3, to: Vector3, gaze: Vector3, end: Vector3, start_fov := 64.0, end_fov := 60.0) -> Callable:
    return func(p: float, _n: int):
        var s := p*0.55 + 0.45*smoothstep(0.0,1.0,p)
        game.player.global_position = at.lerp(to,s) - game.eye.position
        game.eye.look_at(gaze.lerp(end,s))
        game.eye.fov = lerpf(start_fov,end_fov,s)

func _expose(_p: float,n: int) -> void:
    if n == 15:
        game.darkroom.device.turn()
    if n in [25,32,39,46]:
        game.darkroom.device.move(1)
    if n == 56:
        game.darkroom._print()

func _meet(keeper: bool) -> Callable:
    var start:=Vector3(.24,1.52,3.25) if keeper else Vector3(.32,1.47,3.04)
    var finish:=Vector3(-3.25,1.51,2.38) if keeper else Vector3(3.061,1.54,2.809)
    var room:=Vector3(-1.45,1.81,-2.31) if keeper else Vector3(1.17,1.59,-2.4)
    var person:=Vector3(-3.60,1.235,.10) if keeper else Vector3(3.35,1.24,.5)
    return func(p: float,_n: int):
        var s:=smoothstep(-.105,.90,p)
        game.player.global_position=start.lerp(finish,s)-game.eye.position
        game.eye.look_at(room.lerp(person,smoothstep(.09,.88,p)))
        game.eye.fov=lerpf(69.,56.,s)

func _switches(_p: float,n: int) -> void:
    # Stop short of the correct match. The handover and conclusions stay off camera.
    if n==15:game.lines.handle(KEY_4)
    if n==46:game.lines.handle(KEY_1)
    if n==68:game.lines.handle(KEY_2)
    if n==87:game.lines.handle(KEY_5)
    if n==93 and game.lines.patch.links!=[0,1,-1]:
        push_error("Preview board input failed")
        quit(1)

func _shoot() -> void:
    if DisplayServer.get_name()=="headless":
        push_error("Use a real renderer to capture the film")
        quit(1)
        return
    if OS.get_cmdline_user_args().has("--preview-foley"):
        var directory := ProjectSettings.globalize_path("res://build/preview-audio")
        DirAccess.make_dir_recursive_absolute(directory)
        var clips := {"drawer":0.63,"page":0.24,"dial":0.24,"tape_leader":2.4,"ferry":3.0,"transmission":2.25,"paper_cut":.24,"plug":.24}
        for key in clips:
            var wav := Effects._make_clip(key,clips[key],false)
            if wav.save_to_wav(directory.path_join(key+".wav")) != OK:
                push_error("Preview audio export failed")
                quit(1)
                return
        var bells:=preload("res://scripts/lines/circuit.gd").CALLS
        for i in 2:
            var sound:=preload("res://scripts/sound/relay.gd").render(bells[i])
            if sound.save_to_wav(directory.path_join("bell"+str(i)+".wav"))!=OK:
                push_error("Preview relay export failed")
                quit(1)
                return
    var layer := CanvasLayer.new()
    layer.layer = 95
    root.add_child(layer)
    layer.add_child(veil)
    veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _cover()
    await _shot("title",3.6,Callable(),0.47)
    cover.free()
    game = MAIN.instantiate()
    game.persistence_enabled = false
    game.options.values.quality = 2
    root.add_child(game)
    game.player.set_physics_process(false)
    game.player.set_process_unhandled_input(false)
    game.set_process_input(false)
    game.options.apply_to_window(root)
    await _shot("arrival",3.7,Callable(),0.25)
    _room("street")
    await _shot("street",3.2,_camera(Vector3(0.55,1.58,18.36),Vector3(-1.66,1.60,14.91),Vector3(-0.89,1.82,1.0),Vector3(-3.41,1.61,8.7),69,64))
    game.hud.visible = true
    await _shot("notice",2.6,_camera(Vector3(-2.46,1.54,15.21),Vector3(-3.75,1.52,14.05),L.STREET_POSTER,L.STREET_POSTER,62,48))
    game._investigate("poster")
    await _shot("print",2.7,func(_p,n):
        if n==37: game.archive.print_view.flip()
    )
    _room("school")
    await _shot("classroom",2.4,_camera(Vector3(-0.48,1.39,3.53),Vector3(0.55,1.57,1.29),Vector3(-0.22,1.94,-4.22),Vector3(0.66,1.79,-4.8),66,64))
    await _shot("studies",2.,_camera(Vector3(-2.96,1.59,1.25),Vector3(-3.73,1.67,2.86),Vector3(-3.45,2.40,5.7),Vector3(-3.68,2.19,5.7),43,39))
    _room("street")
    await _shot("phone",2.1,_camera(Vector3(1.66,1.68,17.42),Vector3(3.29,1.47,16.78),L.PUBLIC_PHONE,L.PUBLIC_PHONE,52,43))
    game.lines.read_tag()
    _room("shop")
    game.hud.visible=true
    await _shot("shop",3.6,_meet(true),.18,false)
    game._interview("npc_shop")
    await _shot("keeper",3.5,Callable(),-.17)
    game.lines.ask("npc_shop","wire_shop")
    _room("street")
    await _shot("raincoat",1.7,_camera(Vector3(-1.7,1.49,9.88),Vector3(-2.69,1.43,8.52),Vector3(-5.0,1.71,6.7),L.RAINCOAT,58,45))
    game._interact("raincoat")
    _room("studio")
    await _shot("studio",2.4,_camera(Vector3(0.59,1.56,3.20),Vector3(-0.53,1.52,1.26),Vector3(0,1.69,-3.2),L.LAB_ENLARGER,68,61))
    game._interact("lab_envelope")
    game._close_modal()
    game._interact("enlarger")
    await _shot("film",3.1,_expose)
    _room("post")
    await _shot("exchange",3.3,_camera(Vector3(.14,1.45,3.06),Vector3(-1.63,1.572,1.08),L.PATCH_PANEL,L.SERVICE_CARD,66,49))
    game.lines.operate("wire_order")
    _room("radio")
    game.hud.visible=true
    await _shot("transmitter",3.5,_meet(false),.18,false)
    game._interview("npc_radio")
    await _shot("operator",4.4,Callable(),-.17)
    game.lines.ask("npc_radio","wire_radio")
    game._close_modal()
    game._investigate("tape")
    game._tape_start()
    game._tape_next()
    await _shot("tape",2.2)
    game._tape_complete()
    _room("post")
    game.lines.operate("punch")
    await _shot("punch",2.6,func(_p,n):
        if n in [16,35]:game.lines.handle(KEY_1)
        if n==55:game.lines.handle(KEY_2))
    game.lines.handle(KEY_SPACE)
    game._close_modal()
    game.lines.operate("patch")
    if game.page!="wire_board":
        push_error("Missing patch board in preview")
        quit(1)
        return
    await _shot("cables",4.2,_switches)
    _room("ferry")
    await _shot("ferry",2.1,_camera(Vector3(0.41,1.44,1.94),Vector3(.54,1.51,-1.21),Vector3(0,1.93,-5.81),Vector3(.46,1.61,-11.),67,55))
    await _shot("launch",3.2,_camera(Vector3(.468,1.576,-4.87),Vector3(.637,1.561,-5.282),Vector3(.065,1.446,-13.),Vector3(.482,1.105,-13.),57,46))
    _room("shrine")
    await _shot("shrine",2.1,_camera(Vector3(0.17,1.66,2.94),Vector3(0.06,1.75,0.58),Vector3(0,2.12,-3.70),Vector3(0,1.99,-3.51),64,55))
    _room("street")
    await _shot("after",2.2,_camera(Vector3(-0.28,1.83,15.82),Vector3(0.32,1.98,13.80),Vector3(-0.31,1.95,0.75),Vector3(2.41,5.72,1.0),67,55),0.27)
    game.free()
    _cover(true)
    await _shot("title_out",3.2,Callable(),0.48)
    cover.free()
    await process_frame
    print("PREVIEW_OK: %d shots, %d frames"%[shots,elapsed])
    quit(0)
