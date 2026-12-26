extends SceneTree
## Camera / audio / heap lifetime under repeated teardown. This uses the scene
## API to hold position, view and content constant across measurements.
var game
var previous: WeakRef
var logbook: Array[Dictionary]=[]
var fails:=0
var checks:=0
var runs:=20

func _initialize() -> void:
    call_deferred("runner")

func check(flag: bool, message: String) -> void:
    checks+=1
    if not flag:
        fails+=1
        push_error("V60_CYCLES "+message)

func tick(frames:=4) -> void:
    for k in frames: await process_frame

func stats(index: int) -> Dictionary:
    var voices:=0
    var running:=0
    for type in ["AudioStreamPlayer","AudioStreamPlayer3D","AudioStreamPlayer2D"]:
        for source in game.find_children("*",type,true,false):
            voices+=1
            if source.playing: running+=1
    return {
        "round":index,"nodes":get_node_count(),
        "orphans":int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
        "resources":int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)),
        "players":voices,"playing":running,
        "views":game.find_children("*","SubViewport",true,false).size(),
        "heap_mb":snappedf(Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.,.001),
        "video_mb":snappedf(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.,.001),
        "textures_mb":snappedf(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)/1048576.,.001)
    }

func runner() -> void:
    var folder:="user://qa/lifetime-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
    game=load("res://scenes/main.tscn").instantiate()
    game.save_path=folder.path_join("active.json")
    get_root().add_child(game)
    await tick()
    game._close_modal()
    var walk=game.neighbors
    walk.record("bike.loan")
    walk.record("bike.order")
    walk.record("bike.frame")
    walk.record("bike.rim")
    await tick()
    var exterior: WeakRef=weakref(game.world.get_node("TownSet"))
    for k in range(runs+1):
        game._interact("bike.wheel")
        walk.lab.read_frame()
        walk.lab.rotate(1)
        var viewer=weakref(walk.lab.view.view)
        await tick(2)
        game._close_modal()
        await tick(2)
        check(viewer.get_ref()==null,"retained close-up %d"%k)
        previous=weakref(game.world.get_node("Passage"))
        walk.sound.turn()
        game._go_to("shop")
        await tick()
        check(game.world.parked_street==exterior.get_ref() and not exterior.get_ref().is_inside_tree(),"outside of room physics %d"%k)
        check(previous.get_ref()==null,"retained old alley %d"%k)
        check(walk.sound.ticks==0 and not walk.sound.drain.playing,"pending ticks %d"%k)
        walk.notes.original("bike.frame")
        var recalled=weakref(walk.notes.pose.view)
        await tick(2)
        game._close_modal()
        game._go_to("street")
        await tick(6)
        check(game.world.reused_street and not game.world.parked_street and exterior.get_ref()==game.world.get_node("TownSet"),"one exterior %d"%k)
        check(game.world.get_node("TownSet/Roadster").find_children("PatchedMailPannier*","Node3D",true,false).size()==1,"pannier duplication")
        check(recalled.get_ref()==null,"retained notebook %d"%k)
        check(game.world.has_node("Passage") and walk.file.facts.size()==4,"lost scene/data %d"%k)
        var row:=stats(k)
        print("CYCLE ",JSON.stringify(row))
        logbook.append(row)
        if k>0:
            for key in ["nodes","orphans","players","views"]:
                check(row[key]==logbook[0][key],"unbounded %s round %d"%[key,k])
            check(row.playing<=logbook[0].playing+1,"accumulating audio")
    # Compare steady windows. A few MiB of transient heap are expected for the
    # GL driver, the curve/material cache and Windows font glyphs.
    for key in ["heap_mb","textures_mb","video_mb","resources"]:
        var delta:=0.
        for j in range(4):
            delta+=(float(logbook[runs-j][key])-float(logbook[4+j][key]))*.25
        print("GROWTH ",key," ",delta)
        check(delta<=(8. if key!="resources" else 10.),"retained "+key)
    check(game.save_error=="","no write errors")
    game._go_to("shop")
    game.neighbors.file.decisions["bike"]=1
    game._go_to("street")
    await tick()
    check(game.world.reused_street and has_label(game.world.get_node("StreetReceipts"),"约见回条"),"new side receipt over retained masonry")
    game.neighbors.file.decisions.clear()
    for flag in ["wire_patch","coat_account","tape","end_air","quality","motion"]:
        var former:=weakref(game.world.get_node("TownSet")) as WeakRef
        game._go_to("shop")
        match flag:
            "quality": game.options.values.quality=(int(game.options.values.quality)+1)%3
            "motion": game.options.values.motion=1-int(game.options.values.motion)
            _: game.collected[flag]=true
        game._go_to("street")
        await tick()
        check(not game.world.reused_street and former.get_ref()==null,"rebuild exterior "+flag)
        check(not has_label(game.world.get_node("StreetReceipts"),"约见回条"),"no stale side receipt")
        if flag=="coat_account": check(has_label(game.world.get_node("TownSet"),"借衣处"),"return mark attached")
        if flag=="end_air": check(game.world.resolution=="end_air","ending light")
    var last:=weakref(game.world.get_node("TownSet")) as WeakRef
    game._go_to("shop")
    game.queue_free()
    await tick()
    check(last.get_ref()==null,"evict on title or application exit from indoors")
    print("V60_CYCLES round_trips=",runs," checks=",checks," failures=",fails)
    quit(1 if fails!=0 else 0)

func has_label(root_node: Node, words: String) -> bool:
    for item: Label3D in root_node.find_children("*","Label3D",true,false):
        if item.text==words: return true
    return false
