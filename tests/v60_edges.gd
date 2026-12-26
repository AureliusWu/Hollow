extends "res://tests/v60_access.gd"
## Physical edge cases supplement the normal-speed exported walks. The initial
## scene entry is the only spawn. All displacement uses real player controls.
var high:=0.

func pos() -> Vector3:
    return game.player.global_position

func steps(code: Key, long_count: int, short_count:=0) -> void:
    for i in long_count: await key(code,true,30)
    for i in short_count: await key(code,false,17)

func turn(code: Key) -> void:
    await key(code)
    await key(code)

func leap(code: Key) -> void:
    var base:=pos().y
    high=base
    await key(code,true,1)
    await key(KEY_SPACE,false,0)
    for i in 41:
        await physics_frame
        high=maxf(high,pos().y)
    expect(high>base+.22 and high<base+.67,"jump actually left the floor")
    expect(game.player.is_on_floor(),"landed safely")
    print("LANDED ",pos()," rise=",high-base)

func verify_point(label: String, target: Vector2, tolerance:=.18) -> void:
    var place:=pos()
    print("EDGE ",label," ",place)
    expect(Vector2(place.x,place.z).distance_to(target)<tolerance,label)
    expect(game.current_zone=="street" and not game.crossing,"no transition "+label)
    expect(game.collected.is_empty() and game.neighbors.file.facts.is_empty() and not game.modal.visible,"no automatic discovery "+label)

func run() -> void:
    if DisplayServer.get_name()=="headless":
        quit(2)
        return
    game=load("res://scenes/main.tscn").instantiate()
    game.save_path="user://qa/edges-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
    root.add_child(game)
    await tick(12)
    await key(KEY_ESCAPE)
    await key(KEY_F3)
    await steps(KEY_W,4)
    await turn(KEY_RIGHT)
    await steps(KEY_W,5,2)
    verify_point("south",Vector2(12.75,9.))
    await turn(KEY_RIGHT)
    await leap(KEY_W)
    verify_point("school stop",Vector2(12.75,10.216))
    await steps(KEY_S,3,0)
    await steps(KEY_S,0,1)
    verify_point("at rear",Vector2(12.75,2.716))
    await turn(KEY_LEFT)
    # Face the mural. Cross both thresholds in reverse without touching E.
    await steps(KEY_S,3,0)
    verify_point("backwards both doors",Vector2(6.,2.716))
    # One step toward the bench pushes the player onto the solid front jamb.
    await steps(KEY_A,0,1)
    await steps(KEY_W,1)
    expect(pos().x>7.29 and pos().x<7.92,"front jamb stopped the capsule")
    print("JAMB ",pos())
    var before:=pos()
    await steps(KEY_D,0,1)
    expect(absf(pos().z-before.z-.75)<.04,"whole lateral step beside a jamb")
    print("SIDE_STEP ",pos()-before)
    await leap(KEY_W)
    expect(pos().x>9.32 and pos().x<10.39,"jump through front")
    await steps(KEY_W,1,1)
    expect(pos().x>12.24 and pos().x<13.4,"cleared rear")
    await turn(KEY_LEFT)
    await steps(KEY_W,2)
    var x:=pos().x
    verify_point("north stop",Vector2(x,.418))
    await leap(KEY_W)
    verify_point("jump stays in street",Vector2(x,.418))
    await steps(KEY_S,1,0)
    await turn(KEY_LEFT)
    await steps(KEY_W,3)
    expect(pos().x<6.78,"free to walk after meeting the end walls")
    expect(game.neighbors.file.seen.has("lane") and game.neighbors.file.seen.has("workshop"),"visits retained")
    expect(game.neighbors.file.facts.is_empty() and game.collected.is_empty(),"silent walk untouched")
    game.queue_free()
    await tick(4)
    print("V60_EDGES checks=",checks," failures=",failures)
    quit(1 if failures else 0)
