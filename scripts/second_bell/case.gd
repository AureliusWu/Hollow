extends Node3D
## A walkable parallel case. Does not instantiate or call Case 01's quest/save controller.
const World = preload("res://scripts/world.gd")
const Atmosphere = preload("res://scripts/sets/atmosphere.gd")
const Options = preload("res://scripts/options/player_options.gd")
const Ambience = preload("res://scripts/ambience.gd")
const Sound = preload("res://scripts/sound/soundscape.gd")
const Interaction = preload("res://scripts/interaction.gd")
const P = preload("res://scripts/sets/prop.gd")
const Ink = preload("res://scripts/ui/ink.gd")
const L = preload("res://scripts/landmarks.gd")
const Record = preload("res://scripts/second_bell/record.gd")
const Brief = preload("res://scripts/case/investigation_brief.gd")
const Pages = preload("res://scripts/second_bell/pages.gd")
const SHOP := Vector3(-4.22, 1.34, 3.40)
const RADIO := Vector3(-1.02, 0, 1.00)
const POST := Vector3(1.05, 0, 0.65)
var state := Record.new()
var world := World.new()
var lighting := Atmosphere.new()
var options := Options.new()
var air := Ambience.new()
var speaker := AudioStreamPlayer.new()
var deck: Node3D
var spots: Array[Dictionary] = []
var zone := "street"
var stage := "intro"
var active := ""
var claim := -1
var choices: Array[String] = []
var hud: Control
var status: Label
var prompt: Label
var dot: Label
var pane: PanelContainer
var stack: VBoxContainer
var audio_badge: Label
var media_art: TextureRect
var origin_journal := false
var bearing_help := false
var brief_status := {}
@onready var person = $Player
@onready var eyes: Camera3D = $Player/Camera3D

func _ready() -> void:
    state.read_record()
    options.initialize(true)
    get_window().content_scale_size = Vector2i(1280,720)
    options.apply_to_window(get_window(), true)
    options.apply_to_player(person,eyes)
    Sound.mix(options.values)
    speaker.bus = "Hollow Air"
    speaker.volume_db = -4.0
    speaker.finished.connect(_clip_finished)
    add_child(speaker)
    add_child(air)
    add_child(world)
    lighting.setup(self)
    _create_ui()
    _zone(state.zone,true)
    if state.completed:
        _ending()
    else:
        _intro()

func _spot(id: String, words: String, where: Vector3, rid := RID()) -> void:
    var item := {"id":id,"name":words,"position":where}
    if rid.is_valid():
        item["target_rid"] = rid
    spots.append(item)

func _zone(next: String, first := false) -> void:
    var previous := zone
    person.clear_seat_for_zone()
    zone = next
    state.zone = next
    spots.clear()
    deck = null
    world.reduced = options.values.motion == 1
    world.quality = options.values.quality
    world.build_zone(next)
    if next=="radio":
        # This is an archive visit, not a replay of the first case. The borrowed set
        # must not present that case's frozen 21:47 CRT as evidence for 18:00.
        for tag in world.find_children("*","Label3D",true,false):
            if tag.text=="CH 01\n21:47": tag.text="CH 01\n待 机"
            elif tag.text=="内线 21:47": tag.text="旧卷 / 内线"
    lighting.adjust(next,false,"",options.values.quality,world.reduced)
    air.play_zone(next)
    var pos := Vector3(0,1.01,3.10)
    var yaw := 0.0
    if next == "street":
        var clip := _clip(world, SHOP)
        _spot("eaves_shop","调查屋檐的试音夹",SHOP+Vector3(0.09,0,0),clip.get_rid())
        _spot("door_radio","进入广播站",L.RADIO_DOOR)
        _spot("door_post","进入邮政所线务间",L.POST_DOOR)
        pos = Vector3(-1.65,1.01,5.65)
        yaw = 0.85
        if not first and previous == "radio":
            pos = Vector3(3.40,1.01,-8.0)
            yaw = PI*.5
        elif not first and previous == "post":
            pos = L.POST_RETURN
            yaw = PI*.5
    else:
        var loc: Vector3 = RADIO if next == "radio" else POST
        var table := P.group(world,"BellExhibit",loc)
        P.box(table,Vector3(0,.77,0),Vector3(1.05,.09,.65),P.WOOD,"wood")
        var tabletop := P.solid(table,Vector3(0,.40,0),Vector3(1.05,.8,.65))
        for x in [-.43,.43]:
            for z in [-.235,.235]:
                P.box(table,Vector3(x,.39,z),Vector3(.065,.78,.065),P.WOOD,"wood")
        if next == "radio":
            var script := load("res://scripts/second_bell/deck.gd") as Script if ResourceLoader.exists("res://scripts/second_bell/deck.gd") else null
            if script:
                deck = script.new()
                deck.call("set_reduced_motion",world.reduced)
                deck.position.y = .816
                table.add_child(deck)
                _spot("eaves_monitor","翻看监听工作单与磁带",deck.call("get_interaction_point"),deck.call("get_target_rid"))
            else:
                P.box(table,Vector3(0,.93,0),Vector3(.69,.23,.42),P.STEEL,"steel")
                _spot("eaves_monitor","翻看监听工作单与磁带",loc+Vector3(0,1.05,.20),tabletop.get_rid())
            _spot("exit","推门回旧街",L.RADIO_EXIT)
        else:
            var folder := P.group(table,"LineFolio",Vector3(0,.815,0))
            P.box(folder,Vector3(0,.01,0),Vector3(.63,.023,.43),P.TEAL,"fabric")
            for i in 3:
                P.box(folder,Vector3(.014*i,.026+i*.003,0),Vector3(.52,.003,.36),P.IVORY,"paper")
            P.box(folder,Vector3(-.19,.045,0),Vector3(.02,.014,.34),P.BRASS,"brass")
            for i in 5:
                P.box(folder,Vector3(.047,.041,-.122+i*.052),Vector3(.34,.002,.004),P.STEEL,"steel")
            _spot("eaves_branch","翻阅旧街支路校时夹",loc+Vector3(0,.87,.12),tabletop.get_rid())
            _spot("exit","推门回旧街",L.POST_EXIT)
        P.text(table,Vector3(0,.69,.334),"录音工作单" if next == "radio" else "旧街支路",.055,P.IVORY,0,false)
        yaw = .37 if next == "radio" else -.38
    person.position = pos
    person.safe_position = pos
    person.velocity = Vector3.ZERO
    person.rotation.y = yaw
    eyes.rotation = Vector3.ZERO
    if not first:
        state.save_record()
    _refresh()

func _clip(parent: Node3D, at: Vector3) -> StaticBody3D:
    var station := P.group(parent,"AwningClip",at,PI*.5)
    P.box(station,Vector3(0,-.58,-.07),Vector3(.065,1.18,.075),P.WOOD,"wood")
    P.box(station,Vector3(0,0,0),Vector3(.45,.52,.045),P.TEAL,"wood")
    P.box(station,Vector3(0,.005,.027),Vector3(.35,.41,.006),P.IVORY,"paper")
    for i in 5:
        P.box(station,Vector3(.007,.10-i*.045,.032),Vector3(.23,.005,.004),P.STEEL,"steel")
    P.box(station,Vector3(0,.19,.039),Vector3(.18,.048,.025),P.BRASS,"brass")
    return P.solid(station,Vector3.ZERO,Vector3(.45,.52,.055))

func _create_ui() -> void:
    var layer := CanvasLayer.new()
    layer.layer = 4
    add_child(layer)
    hud = Control.new()
    layer.add_child(hud)
    hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
    status = Ink.label(hud,"",19,Ink.PAPER)
    status.position = Vector2(34,24)
    Ink.shadow_text(status)
    prompt = Ink.label(hud,"",20,Ink.PAPER)
    prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
    prompt.offset_left=-585; prompt.offset_right=585; prompt.offset_top=-76; prompt.offset_bottom=-25
    prompt.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    Ink.shadow_text(prompt)
    dot = Ink.label(hud,"·",30,Ink.PAPER)
    dot.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    dot.offset_left=-15; dot.offset_right=15; dot.offset_top=-20; dot.offset_bottom=20
    dot.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    Ink.shadow_text(dot)
    pane = PanelContainer.new()
    hud.add_child(pane)
    Ink.decorate_panel(pane)
    pane.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    pane.offset_left=-385; pane.offset_right=385; pane.offset_top=-275; pane.offset_bottom=275
    var survey := preload("res://scripts/ui/minimap.gd").new()
    survey.setup(hud, person, func(): return zone, func(): return stage == "walk" and not pane.visible, ["radio","post"], _survey_goal)

func _survey_goal() -> Variant:
    if stage != "walk" or not bearing_help: return null
    return Brief.side_point(brief_status,spots)

func _page(key: String, section: String, title: String) -> void:
    _stop_clip()
    hud.visible = true # Restore readable folios after F1 photography.
    stage = key
    _refresh()
    person.can_move = false
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    pane.show(); dot.hide(); prompt.hide()
    var side := key in ["inspect","evidence"] and not origin_journal
    pane.offset_left=20 if side else -385; pane.offset_right=610 if side else 385
    pane.offset_top=-285 if side else -275; pane.offset_bottom=285 if side else 275
    for child in pane.get_children():
        pane.remove_child(child)
        child.queue_free()
    var outer := VBoxContainer.new()
    Ink.inset(pane,28,22).add_child(outer)
    outer.add_theme_constant_override("separation",8)
    Ink.label(outer, "附卷 07   /   " + section,16,Ink.GOLD)
    Ink.label(outer,title,30,Ink.PAPER,true)
    Ink.line(outer)
    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    scroll.follow_focus=true
    outer.add_child(scroll)
    stack=VBoxContainer.new()
    stack.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    stack.add_theme_constant_override("separation",8)
    scroll.add_child(stack)
    audio_badge=null
    media_art=null

func _para(words: String, tone:=Ink.TEXT) -> Label:
    var l := Ink.label(stack,words,options.body_size(),tone)
    l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    return l

func _btn(words: String, cb: Callable, first:=false) -> Button:
    var b:=Button.new()
    b.text=words
    Ink.button(b,17,36)
    stack.add_child(b)
    b.pressed.connect(cb)
    if first: b.grab_focus()
    return b

func _intro() -> void:
    _page("intro","怀声镇 · 独立短案","屋檐下的第二声铃")
    _para("店主把磁带盒搁在柜台上，封套上写着“街播”。\n\n“我爸以前在广播站，替人念过一回招领。那天我就在店门口，只记得喇叭响了一声。”他点点封套，“你帮我看看，这两个字写得对不对？”")
    _para("他往屋檐下一指：“试喇叭那张纸还挂着。带子归广播站管，喇叭线得问邮政所。看完回来，我就在这儿。”",Ink.MUTED)
    _para("WASD 走动，鼠标或方向键转身，F3 切换分步移动，E 调查。J 看案卷，M 看路线，H 开关指路。这个故事单独存档。",Ink.GOLD)
    if state.recovered: _para("已从备份接上进度。损坏的存档会保留。",Ink.GOLD)
    elif state.damaged: _para("番外存档打不开。先逛逛不会覆盖它；记下新进度时，旧文件会另外保留。",Ink.DANGER)
    _btn("回到现场" if not state.found.is_empty() else "接过录音盒",_roam,true)
    _btn("返回标题",_title)

func _roam() -> void:
    _stop_clip()
    pane.hide(); dot.show(); prompt.show()
    person.can_move=true
    Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
    stage="walk"; origin_journal=false
    _refresh()

func _refresh() -> void:
    if not is_instance_valid(status): return
    brief_status=Brief.side(state.found,state.completed,zone)
    status.text="附卷 07    /    "+Pages.NAMES[zone]+"    ·    原件 %d / 3"%state.found.size()
    if person.step_mode: status.text+="    ·    分步移动 F3"
    if stage=="walk": status.text += "\n"+str(brief_status.goal)+"\n下一步　"+str(brief_status.step)
    if state.reported_error: status.text+="    ·    存档失败"
    if state.completed: status.text+=("    ·    已结案" if not state.reported_error else "    ·    未归档")

func aimed() -> Dictionary:
    return Interaction.choose(eyes,spots,get_world_3d().direct_space_state)

func _physics_process(_delta: float) -> void:
    if stage!="walk": return
    if person.is_seated():
        prompt.text = "E / 空格　起身" if not person.seat_exit_blocked else "起身位置被挡，按 E 再试"
        return
    if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        var seat: Dictionary = person.seat_focus()
        if not seat.is_empty():
            prompt.text = "E　" + str(seat.get("display_name","坐下"))
            return
    var hit:=aimed()
    if not hit.is_empty(): prompt.text="E　"+str(hit.name)
    else: prompt.text="E 调查　 J 案卷　 M 路线　 H " + ("关闭指路" if bearing_help else "打开指路")

func _input(ev: InputEvent) -> void:
    if options.handle_fullscreen(ev, get_window()):
        get_viewport().set_input_as_handled()
        return
    if stage=="walk" and ev is InputEventMouseButton and ev.button_index==MOUSE_BUTTON_LEFT and ev.pressed:
        if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not person.seat_interact():
            var pointed:=aimed()
            if not pointed.is_empty(): interact(str(pointed.id))
        get_viewport().set_input_as_handled()
        return
    if not ev is InputEventKey or not ev.pressed or ev.echo: return
    var k:Key=ev.keycode
    if stage=="walk":
        if k in [KEY_E,KEY_F]:
            if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not person.seat_interact():
                var hit:=aimed()
                if not hit.is_empty(): interact(str(hit.id))
        elif k==KEY_F3:
            person.step_mode=not person.step_mode
            person.step_left=0.
            _refresh()
        elif k==KEY_F1: hud.visible = not hud.visible
        elif k==KEY_J: _journal()
        elif k==KEY_M: _route_slip()
        elif k==KEY_H: bearing_help = not bearing_help
        elif k==KEY_ESCAPE: _pause_page()
        else: return
    elif k==KEY_M and stage=="route": _roam()
    elif k==KEY_J and stage=="journal": _roam()
    elif k==KEY_ESCAPE:
        if stage=="intro" or stage=="ending": _title()
        elif stage=="evidence" and origin_journal: _journal()
        else: _roam()
    else: return
    get_viewport().set_input_as_handled()

func interact(id: String) -> void:
    if id in ["door_post","door_radio","exit"]:
        _zone("street" if id=="exit" else id.trim_prefix("door_"))
    elif id in Record.KEYS:
        active=id; origin_journal=false
        _inspect(id)

func _inspect(id: String) -> void:
    active=id
    _page("inspect","现场查证",Pages.TITLES[id])
    _para(Pages.FACE[id])
    _btn(Pages.VERBS[id],_take.bind(id),true)
    if id=="eaves_shop" and state.found.size()==3 and not state.completed:
        _btn("交回查证单 · 告诉店主",_claims)
    _btn("放下",_roam)

func _take(id:String) -> void:
    var fresh: bool = id not in state.found
    state.mark(id); _refresh()
    _evidence(id)
    if fresh:
        var receipt := _para(Brief.first_record_line(str(Pages.TITLES[id])) if not state.reported_error else "已读原件，存档尚未写入。", Ink.GOLD)
        stack.move_child(receipt,0)

func _evidence(id:String) -> void:
    active=id
    _page("evidence","原件　/　可复查",Pages.TITLES[id])
    if id=="eaves_shop" and ResourceLoader.exists("res://assets/second_bell/evidence.webp"):
        media_art=TextureRect.new()
        media_art.texture=load("res://assets/second_bell/evidence.webp")
        media_art.custom_minimum_size=Vector2(0,186)
        media_art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
        media_art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        stack.add_child(media_art)
    _para(Pages.TEXT[id])
    if id!="eaves_branch":
        _para("播放说明：只能听到复原的铃声。招领词见上方逐字稿，没有人声配音。" if id=="eaves_monitor" else "播放说明：铃声是复原的。静音也能查，上面有当时的记录。",Ink.MUTED)
        audio_badge=_para("",Ink.MUTED)
        _btn("重播放音片段",_play_clip.bind(id))
        if not origin_journal: _play_clip(id)
    _btn("收回案卷" if origin_journal else "合上原件",_journal if origin_journal else _roam,true)
    if not origin_journal and id=="eaves_shop" and state.found.size()==3 and not state.completed:
        _btn("交回查证单 · 告诉店主",_claims)

func _play_clip(id:String) -> void:
    var path: String="res://assets/second_bell/"+("test_bell.wav" if id=="eaves_shop" else "monitor_bell.wav")
    if not ResourceLoader.exists(path): return
    speaker.stop()
    speaker.stream=load(path)
    speaker.play()
    if is_instance_valid(deck) and id=="eaves_monitor": deck.call("set_playing",true)
    if is_instance_valid(audio_badge): audio_badge.text="▶ 正在播放复原铃声　/　静音时仍可看上方记录"

func _process(_delta:float) -> void:
    if not is_instance_valid(audio_badge) or not speaker.playing: return
    var t:=speaker.get_playback_position()
    if active=="eaves_shop":
        audio_badge.text="17:58   ·   试音记录" if t<0.20 else ("▲   ［店门号筒：短铃一响，尾音渐散。］" if t<1.35 else "─   试音记录到此为止。")
    elif active=="eaves_monitor":
        audio_badge.text="18:00   ·   室内监听" if t<0.23 else ("▲   ［监听带：一声铃，带底轻响。］" if t<1.35 else "［同期逐字稿 · 无配音］招领：蓝布套钥匙一串。")

func _clip_finished() -> void:
    if is_instance_valid(deck): deck.call("set_playing",false)
    if is_instance_valid(audio_badge): audio_badge.text="片段结束　/　可重播"

func _stop_clip() -> void:
    if is_instance_valid(speaker) and speaker.playing: speaker.stop()
    _clip_finished()

func _route_slip() -> void:
    _page("route","现场路线","旧街走访单")
    _para("西侧小卖部屋檐　／　东北侧广播站　／　东侧廊下邮政所。室内先从原门回街。",Ink.MUTED)
    _para(Brief.side_visits(state.found))
    _para("当前建议　"+str(brief_status.step),Ink.GOLD)
    _btn("关闭指路，回到现场" if bearing_help else "在小地图指路，回到现场",func(): bearing_help = not bearing_help; _roam())
    _btn("回到现场",_roam,true)

func _journal() -> void:
    _page("journal","随身案卷","查证夹")
    _para("店主问：封套上写着“街播”，可我在门口只记得一声铃。六点那段招领，真从旧街的喇叭里播出来了吗？",Ink.MUTED)
    _para(str(brief_status.goal)+"\n下一步　"+str(brief_status.step),Ink.GOLD)
    var first:=true
    for id in Record.KEYS:
        if id in state.found:
            _btn(Pages.TITLES[id],_review.bind(id),first)
            first=false
        else: _para("待查　"+Pages.TITLES[id],Ink.MUTED)
    _btn("回到现场",_roam,first)
func _review(id:String) -> void:
    origin_journal=true
    _evidence(id)

func _claims() -> void:
    _page("claims","小卖部　/　回单","你准备怎样告诉店主？")
    claim=-1; choices.clear()
    for i in Pages.CLAIMS.size():
        _btn(Pages.CLAIMS[i],_choose.bind(i),i==0)
    _btn("再想想",_roam)

func _choose(i:int) -> void:
    claim=i; choices.clear()
    _pick_sources()

func _pick_sources() -> void:
    _page("sources","对读依据","拿哪两份记录给店主看？")
    _para(Pages.CLAIMS[claim],Ink.GOLD)
    for id in Record.KEYS:
        _btn(("●　" if id in choices else "○　")+Pages.TITLES[id],_toggle.bind(id),id==Record.KEYS[0])
    var submit:=_btn("交给店主",_submit)
    submit.disabled=choices.size()!=2
    _btn("换个说法",_claims)

func _toggle(id:String) -> void:
    if choices.has(id): choices.erase(id)
    elif choices.size()<2: choices.append(id)
    _pick_sources()

func _submit() -> void:
    if not state.supports_claim(claim,choices):
        _page("retry","这张回单还有疑问","店主没有收下")
        var hint: String="“我家门口那声，我记得。可纸上写的是几点？跟带子上是同一刻吗？”" if claim==0 else ("“外头的线断了，我爸在屋里说的话，带子就录不下来吗？”" if claim==2 else "“我得把封套改对。你指给我看看，哪张写着从哪儿录的？哪张写着当时线通不通？”")
        _para(hint)
        _btn("重新填写",_claims,true)
        _btn("再看看手头的记录",_journal)
        return
    state.completed=true; state.save_record(); _refresh()
    _ending()

func _ending() -> void:
    _page("ending","附卷归档","屋檐下的第二声铃")
    _para(Pages.ENDS)
    _para("结案记录没存上。选“返回标题”会再试一次。" if state.reported_error else "番外已存好。第一案的进度和结局都照旧。",Ink.DANGER if state.reported_error else Ink.GOLD)
    _btn("返回标题",_title,true)
    _btn("重读三份原件",_journal)
    _btn("重新走访此附卷",_confirm_restart)

func _confirm_restart() -> void:
    _page("restart","只清空本附卷","重新走访？")
    _para("要从接过录音盒那一刻重来吗？番外的证物和结案记录会清空，第一案不变。")
    _btn("保留归档",_ending,true)
    _btn("确认重新走访",_restart)

func _restart() -> void:
    state.found.clear(); state.completed=false
    _zone("street",true); state.save_record(); _refresh(); _intro()

func _pause_page() -> void:
    _page("pause","现场暂停","屋檐下的第二声铃")
    _para("对准东西再按 E；看过的记录，按 J 就能翻。下次回来，你会站在离开地点的入口，查过的东西还在。")
    _btn("继续",_roam,true)
    _btn("查证夹",_journal)
    _btn("归档结语" if state.completed else "调查委托",_ending if state.completed else _intro)
    _btn("保存并返回标题",_title)

func _title() -> void:
    _stop_clip()
    if not state.save_record():
        _page("save_error","存档未写入","要先留在现场吗？")
        _para("未能写入个人存档目录。返回标题会丢失本次未保存的进度。")
        _btn("再试一次",_title,true)
        _btn("回到现场",_roam)
        _btn("仍然离开",_leave)
        return
    _leave()

func _leave() -> void:
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    get_tree().change_scene_to_file("res://scenes/title.tscn")