extends SceneTree
## Fixed views test the geometry and sight lines. The movement suite enters on foot.
const L = preload("res://scripts/landmarks.gd")
const Target = preload("res://scripts/interaction.gd")
const OUT := "res://build/studio-captures"
const VIEWS := [
    ["01_raincoat","street",Vector3(-2.54,1.01,8.60),L.RAINCOAT,"raincoat"],
    ["02_sign","street",Vector3(3.34,1.01,-1.67),Vector3(7.72,2.05,-0.2),""],
    ["03_entrance","street",Vector3(5.25,1.01,-0.2),L.STUDIO_DOOR,"enter_studio"],
    ["04_darkroom","studio",Vector3(0,1.01,3.10),Vector3(-0.54,1.58,-1.54),""],
    ["05_contact","studio",Vector3(-1.82,1.01,1.94),L.LAB_ENVELOPE,"lab_envelope"],
    ["06_enlarger","studio",Vector3(-1.38,1.01,-0.48),L.LAB_ENLARGER,"enlarger"],
    ["07_box","studio",Vector3(2.07,1.01,-0.71),L.LAB_LIGHTBOX,"lightbox"],
    ["08_exit","studio",Vector3(0,1.01,2.41),L.STUDIO_EXIT,"exit"]
]

func _initialize() -> void:
    _run.call_deferred()

func _run() -> void:
    var game: Node3D = load("res://scenes/main.tscn").instantiate()
    game.persistence_enabled = false
    root.add_child(game)
    game._close_modal()
    game.player.set_process_unhandled_input(false)
    var rendered := DisplayServer.get_name() != "headless"
    if rendered:
        DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
    for view in VIEWS:
        if game.current_zone != view[1]:
            game._go_to(view[1])
        game.player.global_position = view[2]
        await physics_frame
        await physics_frame
        game.eye.look_at(view[3],Vector3.UP)
        for i in 7:
            await process_frame
        if view[4] != "":
            var item := Target.choose(game.eye,game.world.hotspots,game.get_world_3d().direct_space_state)
            if item.get("id","") != view[4]:
                push_error("STUDIO: cannot target %s, got %s" % [view[4],str(item)])
                quit(1)
                return
        if rendered:
            await RenderingServer.frame_post_draw
            var image := root.get_texture().get_image()
            if image == null or image.is_empty() or image.save_png(OUT+"/"+view[0]+".png") != OK:
                push_error("STUDIO: missing framebuffer")
                quit(1)
                return
    game.queue_free()
    await process_frame
    print("STUDIO_VIEW_OK: six unobstructed targets, %d framebuffers" % (VIEWS.size() if rendered else 0))
    quit()
