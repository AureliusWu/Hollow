extends SceneTree
const Mini=preload("res://scripts/ui/minimap.gd")
const Atlas=preload("res://scripts/case/return_file.gd")
const Ink=preload("res://scripts/ui/ink.gd")
var count:=0
var fails:=0
func check(v:bool,id:String)->void:
    count+=1
    if not v:
        fails+=1
        push_error(id)
func _initialize()->void:
    var roam: Array=Mini.NAMES.keys()
    var poster_position:=Vector2(-3.707263,14.00742) # real 5.1 field run, 04_destination
    check(Mini.nearest_landmark(poster_position)=="school","old photo has school nearest")
    check(Mini.landmark_caption(poster_position,"school",roam)=="附近 镇小学 9m","school opposite is not the current goal or a door underfoot")
    check(Mini.landmark_caption(poster_position,"school",["post","radio"])=="地标 镇小学 9m","a school that cannot be visited is only a landmark")
    for key in roam:
        var p:Vector3=Atlas.DOORS[key]
        var at:=Vector2(p.x,p.z)
        check(Mini.landmark_caption(at,key,roam)=="门前 · "+str(Mini.NAMES[key]),"at real door "+str(key))
        check(Mini.landmark_caption(at+Vector2(2.25,0),key,roam).begins_with("附近 "),"outside threshold "+str(key))
        for doors in [[],roam]:
            var label:=Mini.landmark_caption(at+Vector2(11.,0),key,doors)
            check(Ink.BODY.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,11).x<=85,"compact caption fits "+label)
    check(Mini.landmark_caption(Vector2.ZERO,"",roam)=="旧街 · 门址","no false nearby landmark")
    var p_shop := Vector2(-1.708471,0.537294) # real R1 07_next
    var face_shop := (Vector2(-1.8,-1.6)-p_shop).normalized()
    check(Mini.exit_caption("shop",p_shop,face_shop)=="出口 正后 5m","current room exit behind the player who closed the ledger")
    check(Mini.exit_caption("shop",p_shop,-face_shop)=="出口 正前 5m","turning around updates bearing but not distance")
    check(Mini.exit_caption("shop",p_shop,Vector2.ZERO)=="出口 5m","unknown facing reports no invented side")
    check(Mini.exit_caption("shop",Vector2(-3,5.6),Vector2.UP)=="出口 右侧 3m","east of a north-facing pawn means right")
    check(Mini.exit_caption("shop",Vector2(-3,5.6),Vector2.DOWN)=="出口 左侧 3m","east of a south-facing pawn means left")
    for room in Atlas.EXITS:
        var e: Vector3=Atlas.EXITS[room]
        var ex:=Vector2(e.x,e.z)
        check(Mini.exit_caption(room,ex,Vector2.UP)=="门边 · 回旧街","real anchor "+str(room))
        check(Mini.exit_caption(room,ex+Vector2(1.26,0),Vector2.RIGHT).begins_with("出口 正后"),"away facing "+str(room))
        var gaze:=Vector2.UP.rotated(.927)
        for i in range(8):
            var player:=ex-gaze.rotated(i*TAU/8.)*8.
            var caption:=Mini.exit_caption(room,player,gaze)
            check(caption=="出口 %s 8m"%Mini.EXIT_OCTANTS[i],"relative octant "+str(i)+" room "+str(room))
            check(Ink.BODY.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,11).x<=85,"compact exit fits "+caption)
    check(Mini.exit_caption("street",Vector2.ZERO,Vector2.UP).is_empty(),"no indoor claim on street")

    check(Ink.BODY.get_string_size("出口 右后 12m",HORIZONTAL_ALIGNMENT_LEFT,-1,11).x<=85,"longest compact footer")
    call_deferred("_check_in_game")

# These are deliberately headless binding checks with synthetic test poses, not play evidence.
# Inspect the interactive door that each scene actually registered, rather than compare the atlas to itself.
func _pose_check(area: String, spots: Array, pawn: Node3D, map, label: String) -> void:
    var exits: Array = spots.filter(func(s): return s.id == "exit")
    check(exits.size() == 1,label + " has one actual exit")
    if exits.size() != 1: return
    var e: Vector3 = exits[0].position
    pawn.global_position = Vector3(e.x,1.01,e.z-3)
    pawn.rotation.y = PI
    map._process(.2)
    check(map.visible and map._zone == area and map.current_room_exit_caption()=="出口 正前 3m", label + " faces the registered exit")
    pawn.rotation.y = 0
    map._process(.2)
    check(map.current_room_exit_caption()=="出口 正后 3m", label + " turn away without movement")
    pawn.position.z += 2
    map._process(.2)
    check(map.current_room_exit_caption()=="门边 · 回旧街", label + " move near real exit")
    check(map._target == Vector2.INF, label + " does not reveal a case marker with H off")

func _check_in_game() -> void:
    var main = preload("res://scenes/main.tscn").instantiate()
    main.persistence_enabled = false
    main.save_path = "user://qa/r2-exit-binding-%s.json" % OS.get_process_id()
    root.add_child(main)
    await process_frame
    main._close_modal()
    var m = main.hud.get_node("SurveyMiniMap")
    for area in Atlas.EXITS:
        main._go_to(area,true)
        _pose_check(area,main.world.hotspots,main.player,m,"main/" + area)
    main.queue_free()
    await process_frame
    var side = preload("res://scenes/second_bell.tscn").instantiate()
    side.state.path = "user://qa/r2-exit-binding-side-%s.cfg" % OS.get_process_id()
    root.add_child(side)
    await process_frame
    side._roam()
    var sm = side.hud.get_node("SurveyMiniMap")
    for area in ["post","radio"]:
        side._zone(area,true)
        _pose_check(area,side.spots,side.person,sm,"side/" + area)
    side.queue_free()
    await process_frame
    print("PLAYLOOP_SURVEY_R2 %s/%s"%[count-fails,count])
    quit(0 if not fails else 1)
