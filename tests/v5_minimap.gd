extends SceneTree
const Mini = preload("res://scripts/ui/minimap.gd")
const Atlas = preload("res://scripts/case/return_file.gd")
var errors: Array[String] = []
var total := 0

func _initialize() -> void:
    call_deferred("_run")

func verify(value: bool, label: String) -> void:
    total += 1
    if not value:
        errors.append(label)
        push_error("MINIMAP_FAIL " + label)

func key(code: Key) -> InputEventKey:
    var ev := InputEventKey.new()
    ev.keycode = code
    ev.pressed = true
    return ev

func _run() -> void:
    var main = load("res://scenes/main.tscn").instantiate()
    main.persistence_enabled = false
    main.save_path = "user://qa/v5-map-%s.json" % OS.get_process_id()
    root.add_child(main)
    await process_frame
    var map = main.hud.get_node("SurveyMiniMap")
    verify(not map.visible,"intro hidden")
    main._close_modal()
    map._process(.2)
    verify(map.visible and map._zone == "street","field auto-visible")
    verify(map.mouse_filter == Control.MOUSE_FILTER_IGNORE,"mouse passes through")
    verify(map._doors.size() == 7 and map._target == Vector2.INF,"only public entrances; hints off")
    main.player.global_position = Vector3(2,3,-9)
    main.player.rotation.y = -PI/2
    map._process(.2)
    verify(map._at.is_equal_approx(Vector2(2,-9)),"live XZ position unaffected by height")
    verify(map._forward.is_equal_approx(Vector2.RIGHT),"quarter turn points east")
    main.player.rotation.y = PI
    map._process(.2)
    verify(map._forward.is_equal_approx(Vector2.DOWN),"half turn points south")
    for sz in [Vector2i(640,360),Vector2i(1280,720),Vector2i(1920,1080)]:
        main.hud.size = sz
        main.hud.arrange()
        map._layout()
        verify(map.position.y >= main.hud.objective.get_rect().end.y and map.get_rect().end.x <= sz.x and map.position.x >= 0 and map.get_rect().end.y < sz.y,"objective and viewport at " + str(sz))
    for p in [Vector2(-14,-40),Vector2(14,27)]:
        var frame := Mini.view_for("street",p)
        var pt := Mini.project_xz(p,frame,Rect2(0,0,100,100))
        verify(pt.x >= 0 and pt.y >= 0 and pt.x <= 100 and pt.y <= 100,"whole playable street edges " + str(p))
    for id in ["shrine","shop","school","post","radio","studio","ferry"]:
        var door: Vector3 = Atlas.DOORS[id]
        var nearby := Vector2(door.x,door.z)
        verify(Mini.nearest_landmark(nearby)==id and Mini.BLOCKS[id].intersects(Mini.view_for("street",nearby)),"recognizable exterior silhouette "+id)
    main._input(key(KEY_F1)); map._process(.2)
    verify(not map.is_visible_in_tree(),"F1 hides")
    main._input(key(KEY_F1)); map._process(.2)
    verify(map.is_visible_in_tree(),"F1 restores")
    main._input(key(KEY_M)); map._process(.2)
    verify(main.modal.visible and not map.is_visible_in_tree(),"M big map suppresses small map")
    main._input(key(KEY_M)); map._process(.2)
    verify(not main.modal.visible and map.is_visible_in_tree(),"M back restores")
    main.guidance_enabled = true
    main._update_navigation(); map._process(.2)
    verify(map._target.is_finite() and map.position.y >= main.navigation_label.get_rect().end.y,"H enabled authorized goal only")
    for area in Atlas.EXITS.keys():
        main._go_to(area,true)
        map._process(.2)
        var x: Vector3 = Atlas.EXITS[area]
        verify(map._zone == area and Mini.bounds_for(area).has_point(Vector2(x.x,x.z)),"room shell and exit " + str(area))
    main.queue_free()
    await process_frame
    var side = load("res://scenes/second_bell.tscn").instantiate()
    side.state.path = "user://qa/v5-minimap-side-%s.cfg" % OS.get_process_id()
    root.add_child(side)
    await process_frame
    var side_map = side.hud.get_node("SurveyMiniMap")
    verify(not side_map.visible,"side intro hidden")
    side._roam()
    side_map._process(.2)
    verify(side_map.visible and side_map._doors == ["radio","post"] and side_map._target == Vector2.INF,"side only active doors; no clues shown")
    side.person.position = Vector3(0,1,-29)
    side_map._process(.2)
    verify(Mini.nearest_landmark(side_map._at)=="shrine" and not "shrine" in side_map._doors,"side shrine is named landmark, not a gold actionable entrance")
    side._input(key(KEY_F1)); side_map._process(.2)
    verify(not side_map.is_visible_in_tree(),"side F1 hides")
    side._input(key(KEY_J)); side_map._process(.2)
    verify(side.hud.visible and side.pane.visible and not side_map.visible,"side J while HUD hidden stays readable")
    side._roam()
    for area in ["post","radio"]:
        side._zone(area,true)
        side_map._process(.2)
        verify(side_map._zone == area and side_map.visible,"side room " + str(area))
    side._inspect("eaves_monitor"); side_map._process(.2)
    verify(not side_map.visible,"side inspection hides")
    side.queue_free()
    await process_frame
    print("MINIMAP_V5 %s/%s" % [total-errors.size(),total])
    quit(0 if errors.is_empty() else 1)
