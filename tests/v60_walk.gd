extends RefCounted
## Windows player route shared by the export and the editor.
## All state changes use keyboard, look motion, physics and visible menu choices.
## No private game actions, supplied item IDs, warp, inventory setup or savedata edits.
const C=preload("res://scripts/side_cases/catalog.gd")
const R=preload("res://scripts/side_cases/records.gd")
const L=preload("res://scripts/landmarks.gd")
var run
var game
var alt:=false
var movie:=false
var part:=""
var before: Array=[]

func _init(controller) -> void:
    run=controller
    game=controller.game

func walk(x: float,z: float) -> void:
    if run.failed: return
    if game.modal.visible:
        run._fail("Unexpected modal "+game.page+" before walking "+part)
        return
    await run._walk(Vector3(x,0,z))

func shot(label: String) -> void:
    if run.failed: return
    part=label
    for frame in (22 if movie else 14):
        await run.get_tree().process_frame
    await run._snap("s_"+label)
    if movie:
        for i in 53: await run.get_tree().process_frame

func key(code: Key) -> void:
    await run._key(code)

func click(prefix: String) -> void:
    await run._click(prefix)

func check(state: bool, hint: String) -> bool:
    if run.failed: return false
    if not state: run._fail("Street walk "+part+" "+hint)
    return state

func see(id: String, save: String="") -> void:
    if run.failed: return
    if game.modal.visible:
        run._fail("Modal did not close before "+id+" after "+part)
        return
    await run._inspect(C.spot(id)[1],id)
    if save!="": await shot(save)

func source(id: String, label: String, flip:=false) -> void:
    await see(id,label)
    if flip:
        await key(KEY_F)
        await key(KEY_Z)
        await shot(label+"_back")
        await key(KEY_F)
        await key(KEY_Z)
    await key(KEY_ESCAPE)

func passage(front: bool) -> void:
    if front:
        await walk(1.7,10.7)
        await walk(2.2,3.03)
        await run._look(C.FRONT)
        await shot("02_front")
        await walk(6.6,2.94)
        await walk(9.91,3.0)
        await walk(12.55,3.01)
        if not check(game.neighbors.file.facts.is_empty(),"passage alone granted material"): return
        await walk(12.54,8.91)
        await walk(10.72,9.22)
    else:
        await walk(1.82,10.58)
        await walk(3.3,9.24)
        await run._look(Vector3(10.52,1.21,8.661))
        await shot("02_south")
        await walk(6.21,9.22)
        await walk(8.325,9.29)
        await see("detail.gutter","03_rain")
        await walk(10.576,9.26)
    if not check(game.neighbors.file.facts.is_empty() and not game.guidance_enabled,"involuntary task"): return
    await see("detail.awning")
    await run._look(Vector3(9.827,2.136,7.975))
    await run.get_tree().create_timer(.82).timeout
    await shot("03_shelter")
    var cover=game.world.get_node("StreetLife/PostalAwning")
    if not check(cover.covers(game.player.global_position) and game.neighbors.file.facts.is_empty(),"shelter did not open or advanced case"): return
    if front: await see("detail.awning")
    if not front: await source("bike.loan","04_unit",true)
    await walk(12.609,9.159)
    await run._look(Vector3(12.162,1.717,3.54))
    await shot("05_lamp")
    await walk(12.644,4.499)
    await see("bike.tag","06_tag")
    await click("开始跟查")
    await key(KEY_H)
    await shot("07_opt_in")
    await key(KEY_H)
    if front:
        await walk(12.578,9.237)
        await walk(10.527,9.219)
        await source("bike.loan","04_unit",true)
        await walk(12.609,9.157)
    await walk(12.49,3.01)
    await walk(10.568,2.996)
    await source("seat.plan","08_drawing")
    await walk(9.503,3.019)
    await see("detail.spin")
    await run._look(C.SPOTS["detail.spin"][1])
    await shot("09_wheel")
    await source("bike.order","10_repair")
    await walk(6.29,2.957)
    await walk(2.736,3.02)
    if not check(game.current_zone=="street" and game.neighbors.file.facts.has_all(["bike.order","bike.tag","bike.loan","seat.plan"]),"missing workshop papers"): return
    await key(KEY_M)
    await click("个人图钉")
    await click("留图钉  ·  修理铺")
    await click("留图钉  ·  东巷")
    await click("返回地图")
    await shot("11_pins")
    await key(KEY_Q)
    if not check(game.modal_stack.get_child(0).expanded,"unfold after walking the route"): return
    await shot("11_map")
    await key(KEY_ESCAPE)
    await key(KEY_M)
    await walk(-2.161,6.203)
    await walk(-2.45,7.861)
    await run._look(C.SPOTS["bike.wheel"][1])
    await shot("12_fork")
    await see("bike.wheel","13_turn")
    await key(KEY_E)
    await key(KEY_F)
    await shot("13_paint")
    for i in (5 if front else 3):
        await key(KEY_RIGHT if front else KEY_LEFT)
        if movie:
            for f in 15: await run.get_tree().process_frame
    await key(KEY_E)
    await key(KEY_Z)
    await shot("14_hub")
    await key(KEY_ESCAPE)

func shop() -> void:
    await walk(-2.652,4.145)
    await run._inspect(L.SHOP_DOOR,"enter_shop")
    await walk(-.574,.437)
    await source("bowl.slip","15_slip")
    await walk(-2.421,1.965)
    await see("npc_shop")
    await click("出示周转簿")
    await shot("16_wu")
    await click("结束问话")
    if not check(R.fulfilled("bike",game.neighbors.file.facts),"incomplete bike "+str(game.neighbors.file.facts)): return
    await walk(0,3.516)
    await run._inspect(L.SHOP_EXIT,"exit")
    await resolve("bike",1 if alt else 0)
    await walk(1.94,3.09)
    await walk(6.41,3.018)
    await walk(9.233,3.03)
    await run._look(Vector3(9.061,1.435,4.056))
    await shot("17_rack")
    await walk(12.524,3.094)
    await run._look(C.SPOTS["bike.tag"][1])
    await shot("18_carbon")
    await source("bike.tag","19_callback")
    await walk(9.661,3.015)
    await walk(6.121,3.019)
    await walk(2.51,3.015)

func west() -> void:
    await walk(-2.671,-5.939)
    await run._inspect(L.FERRY_DOOR,"enter_ferry")
    await walk(2.694,3.628)
    await source("seat.letter","20_letter",true)
    await walk(2.946,.24)
    await walk(3.992,-.562)
    await run._look(C.SPOTS["seat.glass"][1])
    await shot("21_window")
    await see("seat.glass")
    if alt:
        await key(KEY_L)
        await key(KEY_E)
        await shot("24_dark")
        await key(KEY_L)
    await key(KEY_E)
    await shot("22_centre")
    await key(KEY_RIGHT)
    await key(KEY_E)
    await shot("23_right")
    if not alt:
        await key(KEY_LEFT)
        await key(KEY_L)
        await key(KEY_E)
        await shot("24_dark")
        await key(KEY_L)
        await key(KEY_RIGHT)
    await key(KEY_F)
    await key(KEY_E)
    await shot("25_outside")
    await click("对照许宁")
    await shot("26_sketches")
    await key(KEY_F)
    await key(KEY_Z)
    await shot("26_tiles")
    await key(KEY_W)
    await key(KEY_A)
    var focus: Vector2=game.neighbors.notes.surface.pan
    await key(KEY_Z)
    await key(KEY_Z)
    if not check(game.neighbors.notes.surface.pan.distance_to(focus)<.016,"lost place on sketch"): return
    await key(KEY_Z)
    await key(KEY_F)
    await key(KEY_ESCAPE)
    if not check(game.page=="street_lab_glass" and game.neighbors.lab.right and game.neighbors.lab.outside,"lost the viewing point"): return
    await key(KEY_ESCAPE)
    await walk(1.232,-.31)
    await walk(-3.895,-.45)
    await source("seat.shift","27_watch")
    await walk(-2.54,.581)
    await walk(-2.455,3.911)
    await source("seat.stub","28_ticket")
    if not check(R.fulfilled("seat",game.neighbors.file.facts),"missing glass evidence"): return
    await resolve("seat",0 if alt else 1)
    await walk(.2,3.7)
    await walk(3.52,2.164)
    await run._look(Vector3(4.75,1.02,1.675))
    await shot("29_return")
    await run._look(Vector3(4.653,.486,2.177))
    await key(KEY_E)
    if not check(game.player.is_seated(),"chair unavailable"): return
    await shot("30_sit")
    await key(KEY_SPACE)
    if not check(not game.player.is_seated(),"chair exit"): return
    await walk(.032,3.655)
    await run._inspect(L.FERRY_EXIT,"exit")

func porch() -> void:
    await walk(-1.193,-8.6)
    await walk(-2.117,-27.92)
    await run._look(C.SPOTS["bowl.vessel"][1])
    await shot("31_shelf")
    await source("bowl.shift","32_assignment")
    await see("bowl.vessel")
    await key(KEY_RIGHT)
    await shot("33_staples")
    await key(KEY_RIGHT)
    await shot("33_readable")
    if not alt: await key(KEY_RIGHT)
    await key(KEY_E)
    if not check("bowl.mark" in game.neighbors.file.facts,"oblique or straight inscription not recorded"): return
    await shot("34_bottom")
    await key(KEY_ESCAPE)
    await walk(.036,-28.222)
    await walk(.036,-29.46)
    await see("detail.eaves","35_eaves")
    await walk(.101,-26.803)
    if alt:
        await aunt()
        await chief()
    else:
        await chief()
        await aunt()
    if not check(R.fulfilled("bowl",game.neighbors.file.facts),"missing witness"): return
    await resolve("bowl",1 if alt else 0)
    if alt: await chief(true)
    await walk(0,-8.663)
    await walk(-2.43,-27.82)
    await run._look(C.SPOTS["bowl.vessel"][1])
    await shot("38_cloth")
    await see("bowl.vessel","38_visit")
    await key(KEY_ESCAPE)

func chief(revisit:=false) -> void:
    await walk(2.513,-7.974)
    await run._inspect(L.RADIO_DOOR,"enter_radio")
    await walk(3.29,2.514)
    await see("npc_radio")
    await click("回访  ·  问换班架" if revisit else "出示底款")
    await shot("37_revisit" if revisit else "37_radio")
    await click("结束问话")
    await walk(-2.831,3.613)
    await run._inspect(L.RADIO_EXIT,"exit")

func aunt() -> void:
    await walk(-2.412,4.05)
    await run._inspect(L.SHOP_DOOR,"enter_shop")
    await walk(-2.603,1.86)
    await see("npc_shop")
    await click("指给她看")
    await shot("36_aunt")
    await click("继续问话")
    await click("问取件签")
    await shot("36_revisit")
    await click("结束问话")
    await walk(0,3.519)
    await run._inspect(L.SHOP_EXIT,"exit")

func resolve(group: String, index: int) -> void:
    if run.failed: return
    await key(KEY_J)
    await click("街坊手记")
    if game.page=="street_home":
        await click(R.TITLES[group])
    await shot(group+"_notes")
    await click("核实判断")
    var actions: Array={
        "bike":["邮政所的一整辆车","前轮一只","她认车也代领"],
        "seat":["屋檐下","屋内，玻璃里","交接簿说白结"],
        "bowl":["永远空着","值夜时","当夜使用者","留下街坊转述"]
    }[group]
    await click(actions[0])
    await shot(group+"_wrong")
    await click("换个判断")
    for i in range(1,actions.size()):
        await click(actions[i])
    await click("预览   ·   "+str(R.ENDINGS[group][1-index]))
    await key(KEY_ESCAPE)
    if not check(not game.neighbors.file.complete(group),"preview should not commit"): return
    await click("预览   ·   "+str(R.ENDINGS[group][index]))
    await click("确认  ·  "+str(R.ENDINGS[group][index]))
    await shot(group+"_receipt")
    await click("收好手记")
    check(game.neighbors.file.decisions.get(group)==index,"missing result "+group)

func verify() -> bool:
    var record: Dictionary=game.SaveStore.new(game.EVIDENCE.keys(),game.REQUIRED).load_record(game.save_path)
    if not check(not record.is_empty(),"missing save"): return false
    var actual:=R.new()
    actual.read(record.data.get("street_file",{}))
    if not check("seat.sketch#back" in actual.bookmarks and actual.bookmarks==game.neighbors.file.bookmarks,"missing reading position on disk"): return false
    return check(record.data.found==game.collected.keys() and actual.decisions.size()==3 and actual.pins.size()==2 and actual.decisions==game.neighbors.file.decisions,"disk readback differs")

func tour(revisit:=false) -> void:
    alt=run.paper_outcome
    movie=OS.get_cmdline_user_args().has("--street-movie")
    before=game.collected.keys()
    if revisit:
        if not verify(): return
        await key(KEY_J)
        await click("街坊手记")
        await shot("resume")
        await click("收起手记")
        return
    if game.modal.visible: await key(KEY_ESCAPE)
    if game.finished:
        await walk(-2.84,13.865)
        await walk(0,13.62)
    await key(KEY_ESCAPE)
    await click("探索提示")
    await click("继续调查")
    await shot("01_quiet")
    await passage(alt)
    if run.failed: return
    await shop()
    if run.failed: return
    await west()
    if run.failed: return
    await porch()
    if run.failed: return
    await walk(.174,-26.619)
    await walk(.063,15.328)
    await walk(.039,17.899)
    await run._look(Vector3(0,1.55,6.86))
    if not check(game.collected.keys()==before,"side path changed main facts") or not verify(): return
    await key(KEY_J)
    await click("街坊手记")
    await shot("39_closed")
    await click("收起手记")
    await key(KEY_ESCAPE)
    await click("探索提示")
    await click("继续调查")
    await shot("40_town")
    print("STREET_WALK_OK decisions=",game.neighbors.file.decisions," facts=",game.neighbors.file.facts.size()," main=",game.collected.size())
