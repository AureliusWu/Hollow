extends SceneTree
## Run externally against either worktree. Uses default title, normal save service, input and physics.
## Set HOLLOW_ROUTE_DIR to a fresh evidence dir, APPDATA to an isolated profile. No production saves.
func _initialize() -> void:
    call_deferred("boot")

func boot() -> void:
    if DisplayServer.get_name() == "headless":
        quit(2); return
    var out := OS.get_environment("HOLLOW_ROUTE_DIR")
    if out.is_empty() or not ProjectSettings.globalize_path("user://").contains("qa51"):
        push_error("An isolated qa51 profile and output path are required"); quit(2); return
    if DirAccess.make_dir_recursive_absolute(out) != OK:
        quit(2); return
    # Change to the configured production entry point. No replacement title or preview.
    if change_scene_to_file(str(ProjectSettings.get_setting("application/run/main_scene"))) != OK:
        quit(2); return
    var driver := Trial.new()
    driver.output_dir = out
    root.add_child(driver)

class Trial extends "res://tests/journey_runner.gd":
    var started: int
    var recording: Node
    var movie_dwell: bool
    var reversed_order: bool
    func dwell(n:int) -> void:
        for _i in n: await get_tree().process_frame
    func must(v:bool,why:String) -> bool:
        if not v:
            if is_instance_valid(game):
                print("ROUTE_MISS ",why," page=",game.page," modal=",game.modal.visible," title=",game.folio.header.text," focused=",get_window().has_focus())
            _fail(why)
        return v
    func shot(label:String) -> void:
        await RenderingServer.frame_post_draw
        var im := get_viewport().get_texture().get_image()
        if im == null or im.is_empty() or im.save_png(output_dir+"/"+label+".png") != OK: _fail("capture "+label)
    func _notification(what: int) -> void:
        if what==NOTIFICATION_APPLICATION_FOCUS_OUT and is_instance_valid(game):
            print("ROUTE_FOCUS_LOST page=",game.page," modal=",game.modal.visible," zone=",game.current_zone)
            # Normal focus loss correctly opens the pause menu. A paused
            # machine run is not a performance sample. Never auto-resume it.
            if OS.get_environment("HOLLOW_REVISIT")=="1":
                get_tree().quit(32)

    func _run() -> void:
        fast = false
        started = Time.get_ticks_msec()
        movie_dwell = not OS.get_environment("HOLLOW_MOVIE").is_empty()
        reversed_order = OS.get_environment("HOLLOW_ROUTE_MODE")=="reverse"
        if not OS.get_environment("HOLLOW_LIVE_CAPTURE").is_empty():
            recording=load(OS.get_environment("HOLLOW_LIVE_CAPTURE")).new()
            add_child(recording)
            recording.begin(output_dir)
            movie_dwell=true
        var resume := OS.get_environment("HOLLOW_ROUTE_MODE")=="resume"
        for _i in 400:
            if get_tree().current_scene and get_tree().current_scene.scene_file_path=="res://scenes/title.tscn" and get_tree().root.gui_get_focus_owner() is Button: break
            await get_tree().process_frame
        var title: Button = get_tree().root.gui_get_focus_owner() as Button
        if not must(title != null and title.text==("继续调查" if resume else "开始调查"),"title/current save state"): return
        await shot("00_title")
        await dwell(45 if movie_dwell else 4)
        var enter_ms:=Time.get_ticks_msec()
        await _key(KEY_ENTER)
        for _i in 440:
            if get_tree().current_scene and get_tree().current_scene.scene_file_path=="res://scenes/main.tscn": break
            await get_tree().process_frame
        game = get_tree().current_scene as Node3D
        if not must(game and game.scene_file_path=="res://scenes/main.tscn" and game.normal_session and game.persistence_enabled,"ordinary game + persistence"): return
        actor = game.get_node("Player")
        eye = game.get_node("Player/Camera3D")
        if not must(not game.guidance_enabled and game._survey_goal()==null,"optional guidance off"): return
        await RenderingServer.frame_post_draw
        var opening_ms:=Time.get_ticks_msec()-enter_ms
        print("TITLE_TO_STREET_MS ",opening_ms)
        if resume:
            if not must(game.collected.has("poster") and game.collected.has("ledger"), "two actual read records survive restart"): return
            await shot("08_restored")
            print("READBACK_OK normal=",game.normal_session," zone=",game.current_zone," evidence=",game.collected.keys()," target=",game.objective_label.text)
            get_tree().quit(0);return
        await _snap("01_arrival")
        await dwell(45 if movie_dwell else 3)
        await _click("继续",true)
        await _snap("02_unguided")
        await _walk(Vector3(0,0,14))
        if not reversed_order:
            await _walk(Vector3(-3.9,0,14))
            await _inspect(Vector3(-4.55,1.5,12.13),"poster")
            await _snap("03_poster");await dwell(55 if movie_dwell else 3)
            await _click("继续",true)
            if not must(game.collected.has("poster") and not game.collected.has("ledger") and not game.guidance_enabled,"poster only"):return
            await _snap("04_destination")
        await _walk(Vector3(-2.7,0,4))
        await _inspect(Vector3(-4.85,1.2,4),"enter_shop")
        await _snap("05_shop_arrival")
        await _walk(Vector3(-1.8,0,0.4))
        await _inspect(Vector3(-1.8,1.18,-1.6),"ledger")
        await _snap("06_ledger");await dwell(60 if movie_dwell else 3)
        await _click("继续",true)
        if not must(game.collected.has("ledger") and not game.guidance_enabled,"ledger really recorded, no H"):return
        if reversed_order:
            if not must(not game.collected.has("poster"),"ledger available out of order"):return
            await _walk(Vector3(0,0,3.5))
            await _inspect(Vector3(0,1.25,5.6),"exit")
            await _walk(Vector3(-2.7,0,14))
            await _walk(Vector3(-3.9,0,14))
            await _inspect(Vector3(-4.55,1.5,12.13),"poster")
            await _click("继续",true)
        await _snap("07_next")
        await _key(KEY_J)
        if not must(game.page=="journal","J opens notebook"):return
        await shot("08_journal");await dwell(70 if movie_dwell else 3)
        await _key(KEY_J)
        await _key(KEY_M)
        if not must(game.page=="map","M opens geographic map"):return
        await _key(KEY_M)
        if not must(game.collected.has("poster") and game.collected.has("ledger") and not game.guidance_enabled,"both originals preserved"):return
        var outward:=_metrics()
        if OS.get_environment("HOLLOW_REVISIT")=="1":
            await _walk(Vector3(0,0,3.5))
            await _inspect(Vector3(0,1.25,5.6),"exit")
            await dwell(16)
            await _walk(Vector3(-2.7,0,4))
            await _inspect(Vector3(-4.85,1.2,4),"enter_shop")
            await dwell(16)
            if not must(game.current_zone=="shop" and game.collected.has("ledger") and transitions.size()==3,"actual return and second doorway"):return
        var report:={"opening_ms":opening_ms,"version":str(ProjectSettings.get_setting("application/config/version")),"adapter":RenderingServer.get_video_adapter_name(),"renderer":RenderingServer.get_current_rendering_method(),"window":str(get_tree().root.size),"wall_seconds":(Time.get_ticks_msec()-started)/1000.0,"walk_frames":outward,"transitions":transitions,"stages":stages,"metres":travelled,"movie":movie_dwell,"reverse":reversed_order,"real_events":true,"guidance":game.guidance_enabled}
        var f:=FileAccess.open(output_dir+"/route.json",FileAccess.WRITE)
        f.store_string(JSON.stringify(report,"  "));f.close()
        if recording: recording.finish()
        print("HOLLOW51_INPUT_OK walk_metres=",travelled," reverse=",reversed_order," evidence=",game.collected.keys()," H=",game.guidance_enabled," target=",game.objective_label.text)
        get_tree().quit(0)
