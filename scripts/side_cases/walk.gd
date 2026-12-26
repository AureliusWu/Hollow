extends RefCounted
## Runtime coordinator. Player movement never creates case material.
const R = preload("res://scripts/side_cases/records.gd")
const C = preload("res://scripts/side_cases/catalog.gd")
const Logic = preload("res://scripts/side_cases/reasoning.gd")
const Notes = preload("res://scripts/ui/street/field_notes.gd")
const Lab = preload("res://scripts/ui/street/worktable.gd")
const Foley = preload("res://scripts/sound/street_foley.gd")
const Set = preload("res://scripts/sets/neighbourhood.gd")
const Atlas = preload("res://scripts/case/return_file.gd")
const Paths=preload("res://scripts/side_cases/footpath.gd")
var paths: Paths
var file:=R.new()
var game
var notes: Notes
var lab: Lab
var sound:=Foley.new()
var visit_in:=0.
var tray_tween: Tween
var history: Array[String]=[]
var marked:=""
var last_gaze:=""
var linger:=0.
var first_update:=true

func _init(host) -> void:
    game=host
    notes=Notes.new(game,file)
    lab=Lab.new(game,file)
    sound.name="StreetFoley"
    host.add_child(sound)

func reset() -> void:
    file.read({})
    history.clear()
    marked=""
    sound.first_turn=false
    sound.stop()
    last_gaze=""
    notes.reset()
    lab.clear()

func snapshot() -> Dictionary:
    var result:=file.snapshot()
    # A completely untouched main file stays an empty save even after a walk.
    if game.collected.is_empty() and result.keys()==["seen"]: return {}
    return result

func enter(zone: String, initial: bool) -> void:
    paths=null
    tray_tween=null
    sound.enter(zone)
    game.photo_notice_end=0
    game.photo_notice.hide()
    if not initial:
        if not file.facts.is_empty(): file.safe=""
        if zone in R.VISITS and zone not in file.seen: file.seen.append(zone)
    if zone==marked: marked=""
    last_gaze=""
    linger=0.
    lab.clear()
    notes.reset()

func return_to_street() -> void:
    if not C.REST.has(file.safe) or file.facts.is_empty(): return
    var at: Vector3=C.REST[file.safe]
    # Check current collisions, including any future world dressing. Never
    # restore a half-seated camera, an experiment state or free coordinates.
    var query:=PhysicsShapeQueryParameters3D.new()
    var shape:=CapsuleShape3D.new()
    shape.radius=.32
    shape.height=1.8
    query.shape=shape
    query.transform=Transform3D(Basis(),at)
    query.collision_mask=1
    query.exclude=[game.player.get_rid()]
    if not game.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty(): return
    game.player.global_position=at
    game.player.safe_position=at
    game.player.rotation.y={"front":-PI/2.,"bike":PI/2.,"rear":PI/2.,"south":.5,"shrine":.686}.get(file.safe,0.)

func tick(dt: float) -> void:
    sound.listen(game,dt)
    if game.modal.visible or game.crossing: return
    visit_in-=dt
    if visit_in<=0.:
        visit_in=.31
        var p: Vector3=game.player.global_position
        if game.current_zone=="street":
            for place in C.PLACES:
                var pos: Vector3=C.PLACES[place][1]
                if Vector2(pos.x-p.x,pos.z-p.z).length_squared()<4.:
                    if place not in file.seen: file.seen.append(place)
                    if marked==place:
                        marked=""
                        game._update_objective()
            if p.x>7.79 and p.x<11.71 and absf(p.z-2.98)<1.45 and "workshop" not in file.seen:
                file.seen.append("workshop")
            if p.x>11.67 and p.z>-.42 and p.z<8.78 and "lane" not in file.seen:
                file.seen.append("lane")
        elif game.current_zone not in file.seen and game.current_zone in R.VISITS:
            file.seen.append(game.current_zone)
    var gaze:=str(game.focus_id)
    if gaze!=last_gaze:
        last_gaze=gaze
        linger=0.
    elif gaze in ["detail.eaves","detail.gutter"]:
        linger+=dt
        if linger>1.24:
            linger=-999.
            detail(gaze)

func record(id: String, write := true) -> bool:
    if not file.add(id): return false
    if id in ["bike.frame","bike.rim"] and game.current_zone=="street":
        game.world.get_node("StreetLife/RoadsterMarks").update_marks(game.world)
    if write:
        file.return_page=id
        game._save()
    return true

func commit(group: String, choice: int) -> bool:
    var data:=file.proposed(group,choice)
    if data.is_empty(): return false
    var earlier:=history.duplicate()
    if group==file.track:
        while not earlier.is_empty():
            var key: String=earlier.pop_back()
            if key!=group and file.known(key) and not file.complete(key):
                data["track"]=key
                break
    if not game._persist({"found":game.collected.keys(),"finished":game.finished,"zone":game.current_zone,"street_file":data}):
        return false
    file.read(data)
    history.assign(earlier)
    Set.receipts(game.world)
    if group=="seat":
        game.sound.cue("empty_bench")
    else:
        sound.play("chime" if group=="bowl" else "paper",game.eye.global_position,.903)
    game._update_objective()
    game._show_notice(str(R.ENDINGS[group][choice])+"  ·  可以回访",4300)
    return true

func focus(group: String) -> void:
    if not file.known(group) or file.complete(group): return
    if group==file.track:
        file.track=""
        history.clear()
    else:
        if file.track!="":
            history.erase(file.track)
            history.append(file.track)
        file.track=group
    game.map_pin.clear()
    marked=""
    game._save()
    game._close_modal()

func goal() -> Dictionary:
    if marked in C.PLACES:
        var place: Array=C.PLACES[marked]
        return {"zone":"street","at":place[1],"name":place[0],"detail":"自留图钉  ·  "+str(place[0]),"personal":true}
    return Logic.lead(file.track,file)

func route(task: Dictionary) -> Dictionary:
    var base:=Atlas.directions(task,game.current_zone)
    if game.current_zone!="street": return base
    if base.has("at") and not base.has("zone"):
        base=base.duplicate()
        base["zone"]="street"
    if not base.has("at"): return base
    if not paths:
        paths=Paths.new(game.get_world_3d().direct_space_state,[game.player.get_rid()])
    return paths.via(base,game.player.global_position)

func handle(key: Key) -> bool:
    if str(game.page).begins_with("street_lab"): return lab.handle(key)
    if str(game.page).begins_with("street_"): return notes.handle(key)
    return false

func act(id: String) -> bool:
    if id not in C.SPOTS: return false
    var info: Array=C.SPOTS[id]
    if info[0]!=game.current_zone: return false
    if id.begins_with("detail."):
        detail(id)
        return true
    file.safe=info[3]
    var group:=id.get_slice(".",0)
    match id:
        "bike.tube":
            lab.begin("wheel")
            lab.read_frame()
        "bike.wheel": lab.begin("wheel")
        "seat.glass": lab.begin("glass")
        "bowl.vessel":
            record("bowl.rumour")
            lab.begin("bowl")
        _:
            var fresh:=record(id,false)
            file.return_page=id
            game._save()
            if id=="seat.stub":
                tray(true)
                sound.play("hinge",info[1],1.,-12.)
            elif fresh: sound.play("paper",info[1],.98,-10.)
            notes.original(id,true)
    return true

func tray(open: bool) -> void:
    if game.current_zone!="ferry": return
    var drawer:=game.world.get_node_or_null("StreetLife/StubTray") as Node3D
    if not drawer: return
    if tray_tween and tray_tween.is_valid(): tray_tween.kill()
    var target:=.243 if open else 0.
    if game.options.values.motion==1: drawer.position.x=target
    elif not is_equal_approx(target,drawer.position.x):
        tray_tween=drawer.create_tween()
        tray_tween.tween_property(drawer,"position:x",target,.37).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func detail(id: String) -> void:
    var pos: Vector3=C.SPOTS[id][1]
    match id:
        "detail.spin":
            var lane=game.world.get_node_or_null("Passage")
            if lane:
                lane.spin()
                sound.turn()
            game._show_notice("轮圈转了半圈。棘响渐停，一扇光落在墙上。",4300)
        "detail.awning":
            var shade=game.world.get_node_or_null("StreetLife/PostalAwning")
            if shade:
                shade.toggle()
                for h in game.world.hotspots:
                    if h.id==id:
                        h.name="拉环收起雨篷" if shade.raised else "拉环撑开雨篷"
                sound.play("linen",pos,.84 if shade.raised else 1.12,-9.)
                sound.play("hinge",pos+Vector3.UP*.89,1.06 if shade.raised else .92,-16.)
                game._show_notice("雨水顺着篷边滴下，周转簿淋不到了。" if shade.raised else "篷布卷回去了。檐沟的水还在响。",3500)
        "detail.gutter":
            game._show_notice("水打断了车辙。下一截弯向邮政所背后。",4300)
        "detail.notches":
            game._message("课桌边   /   身高线","低的那排写着「七八年，爸」。高的那排是「零三年，我」。最上端一刀刻得很深。\n\n「我比爸高了。」")
        "detail.frame":
            notes.prints()
        "detail.mug":
            if not game.tape_active:
                sound.play("chime",pos,.71,-15.)
                game._show_notice("杯把用铜丝补过。纸圈上写着「借走了请放回来」。",4300)
        "detail.eaves":
            var line: String={"end_air":"灯排到了巷口。更正的广播已经播完。","end_paper":"纸上的更正贴好了。檐线尽头有一盏灯还亮着。"}.get(game.world.resolution,"站在檐下回头，屋檐和街灯恰好连成一排。")
            game._show_notice(line,4300)

func topics(stack: Control, person: String) -> void:
    var choices:=questions(person)
    for id in choices:
        var note: String=choices[id]
        if id in file.facts: note+="  ·  已问"
        game._add_button(stack,note,answer.bind(person,id))

func questions(person: String) -> Dictionary:
    var parts:={}
    if person=="npc_shop":
        if file.known("bike"):
            if file.complete("bike"):
                parts["bike.follow"]="问取件签的事"
            else:
                if "bike.loan" in file.facts: parts["bike.owner"]="出示周转簿  ·  谁按的指印？"
                if "bike.frame" in file.facts: parts["bike.recognize"]="出示车架烙号  ·  这是您的车吗？"
                if "bike.frame" not in file.facts: parts["bike.clue"]="问檐下那辆黑车"
        if "bowl.mark" in file.facts: parts["bowl.aunt"]="指给她看  ·  补了两颗钉的碗"
        elif "bowl.slip" in file.facts: parts["bowl.clue"]="问便条上借走的三只碗"
    elif person=="npc_radio" and "bowl.mark" in file.facts:
        if file.complete("bowl"): parts["bowl.follow"]="回访  ·  问换班架上的碗"
        else: parts["bowl.chief"]="出示底款  ·  听过缺口碗的说法吗？"
    return parts

func answer(person: String, id: String) -> void:
    if game.active_witness!=person or id not in questions(person): return
    if game.current_zone!=C.WITNESS[person][0]: return
    var stack: Control=game._begin_modal("吴婶    /    柜台边" if person=="npc_shop" else "陈站长    /    值机桌旁",true)
    var words: String
    match id:
        "bike.clue": words="『我家的车，打买回来就靠在檐下。你摸摸上管，布底下还有小卖部的号。』"
        "bowl.clue": words="『架子就在怀声祠门外。最怕人磕了那只旧的，沿口底下还补过钉哩。』"
        "bike.follow":
            words="『我记着还轮子。两张签分开放，下回就不会拿错了。』" if file.decisions.bike==0 else "『回条我夹上了。明天带他一起来，省得老往两头跑。』"
        "bowl.follow":
            words="『晾碗的布还是湿的。人走了，下一班的人就能接上。』" if file.decisions.bowl==0 else "『这句啊，是我听来的。你留着那行小字，再读就不会认错。』"
        _:
            record(id)
            words=C.PAPERS[id][2]
    game._add_text(stack,words,90)
    var actor: Node=game.world.get_node_or_null("Witness_"+person)
    if actor and actor.has_method("consider"): actor.consider(id)
    game._add_button(stack,"继续问话",game._interview.bind(person))
    game._add_button(stack,"结束问话",game._close_modal)
    if id in file.facts: game._add_button(stack,"在手记里核对",notes.case_page.bind(id.get_slice(".",0)))
