extends SceneTree
## Controlled diagnostics: start the live scene and run real zone builders, not a player input test.
## Separate main-thread work from the interval to the frame_post_draw signal; no cache deletion.
func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    if DisplayServer.get_name() == "headless":
        push_error("Requires a displayed renderer")
        quit(2)
        return
    var main: Node3D = load("res://scenes/main.tscn").instantiate()
    main.set("persistence_enabled", false)
    root.add_child(main)
    main.call("_close_modal")
    print("THRESHOLD_DEVICE ", RenderingServer.get_video_adapter_name(), " ", RenderingServer.get_current_rendering_method(), " window=", root.size, " viewport=", root.get_visible_rect().size, " msaa=", root.msaa_3d)
    for i in 4:
        await RenderingServer.frame_post_draw
    for zone in ["street", "school", "street", "shop", "street", "school", "street", "shop"]:
        await process_frame
        var start := Time.get_ticks_usec()
        main.call("_go_to", zone)
        var built := Time.get_ticks_usec()
        if (zone == "school" and not main.world.has_node("SchoolSet")) or (zone == "shop" and not main.world.has_node("ShopSet")):
            push_error("Expected full set missing: "+zone)
            quit(1)
            return
        await RenderingServer.frame_post_draw
        var shown := Time.get_ticks_usec()
        print("THRESHOLD ",JSON.stringify({"zone":zone,"cpu_ms":(built-start)/1000.,"present_ms":(shown-built)/1000.,"total_ms":(shown-start)/1000.,"draw_calls":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),"nodes":main.get_node("World").find_children("*","Node",true,false).size()}))
        for i in 3:
            await RenderingServer.frame_post_draw
    main.queue_free()
    await process_frame
    quit()
