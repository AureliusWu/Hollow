extends RefCounted
## Additional paths for the release EXE. This driver can only request keyboard,
## pointing, walking, button selection and screenshots from journey_runner.
const L = preload("res://scripts/landmarks.gd")
var run

func _init(driver: Node) -> void:
    run = driver

func _walk(x: float, z: float) -> void:
    await run._walk(Vector3(x,0,z))

func _press(name: String) -> void:
    await run._click(name)

func _talk(topic: String, keep: bool) -> void:
    await _press(topic)
    await run._click("继续问话" if keep else "结束问话", true)

func school() -> void:
    await run._key(KEY_M)
    await run._snap("02b_map")
    await _press("选择走访地点")
    await _press("怀声镇小学")
    await _walk(2.6,14.0)
    await run._inspect(L.SCHOOL_DOOR, "enter_school")
    await run._snap("02c_school")
    await _walk(0,-2.73)
    await _walk(-1.76,-2.80)
    await run._inspect(L.SCHOOL_REGISTER,"school_register")
    await run._snap("02d_register")
    await _press("继续")
    await run._key(KEY_H)
    await _walk(1.15,-2.86)
    await _walk(1.46,-0.45)
    await run._inspect(L.SCHOOL_NOTEBOOK,"school_notebook")
    await _press("继续")
    await _walk(0,3.46)
    await run._inspect(L.SCHOOL_EXIT,"exit")

func shop_questions() -> void:
    await _walk(-2.65,1.92)
    await run._inspect(L.SHOP_WITNESS + Vector3(0,1.42,0),"npc_shop")
    await _talk("回铃 · 认一认",true)
    await _talk("出示账本",true)
    await _talk("出示日历",true)
    await _press("出示两张相纸")
    await run._snap("04c_lending")
    await _press("结束问话")
    await run._key(KEY_J)
    await _press("对照小学")
    await _press("B. 只有姓名")
    await run._snap("04b_identity")
    await _press("继续")

func radio_questions() -> void:
    await _walk(3.28,2.54)
    await run._inspect(Vector3(3.35,1.42,0.5),"npc_radio")
    await _talk("回铃 · 请看",true)
    await _talk("出示练声簿",true)
    await _talk("出示停播通知",false)
    await _walk(0,1.5)

func _pair(name: String, first: String, second: String, answer: String) -> void:
    await _press(name)
    await _press("＋ " + first)
    await _press("＋ " + second)
    await _press("核对这两份材料")
    await _press(answer)
    await _press("继续核对其他疑点")

func finish(paper: bool) -> void:
    await run._key(KEY_J)
    await _press("证据关联板")
    await _pair("声音出现", "广播站值班日志", "21:47 的录音", "B. 内线声音")
    await _pair("名字与本人", "小卖部账本", "吴婶的证词", "B. 有人报了")
    await _pair("练声与回声", "21:47 的录音", "林小禾的练声簿", "C. 可以追查")
    await _pair("播报与停播", "广播站停播通知", "陈站长的证词", "A. 7 月 18")
    await _pair("禁忌与电话", "封声残页", "无人的公用电话", "B. 残页")
    await run._snap("15_associations")
    await run._key(KEY_ESCAPE)
    await _walk(-2.46,-6.0)
    await run._look(L.FERRY_DOOR)
    await run._snap("16_gate")
    await run._inspect(L.FERRY_DOOR,"enter_ferry")
    await run._snap("17_ferry")
    await _walk(-3.12,0.05)
    await run._inspect(L.FERRY_MANIFEST,"ferry_manifest")
    await _press("继续")
    await _walk(2.65,0.04)
    await run._inspect(L.FERRY_TRAY,"ferry_tray")
    await _press("拉出回执")
    await run._snap("18_wrong_index")
    await _press("翻看交接簿")
    await run._snap("18b_notes")
    await _press("回到检索窗")
    await _press("学生证号")
    await _press("航次")
    await _press("航次")
    await _press("送达点")
    await _press("送达点")
    await _press("拉出回执")
    await run._snap("19_receipt")
    await _press("继续")
    await _walk(0,3.53)
    await run._inspect(L.FERRY_EXIT,"exit")
    await _walk(2.58,-8.0)
    await run._inspect(L.RADIO_DOOR,"enter_radio")
    await _walk(3.35,2.49)
    await run._inspect(Vector3(3.35,1.42,0.5),"npc_radio")
    await _press("出示回执")
    await run._snap("20_correction")
    await _press("结束问话")
    await _walk(1.93,2.0)
    await _walk(1.86,0.15)
    await run._inspect(L.RADIO_TAPE,"tape")
    await _press("翻到 B 面")
    await _press("核准并回放")
    await run._snap("21_misaligned")
    for i in 3:
        await run._key(KEY_RIGHT)
    await run._snap("22_aligned")
    await _press("核准并回放")
    await run._snap("23_call")
    await _press("核实小禾的去向")
    await _press("B. 内线录音")
    await run._snap("24_missing_person")
    await _press("C. 学校")
    await _press("决定如何")
    await run._snap("25_decision")
    await _press("写在告示")
    await _press("返回再想想")
    await _press("写在告示" if paper else "打开话筒")
    await _press("确认落款")
    await run._snap("26_paper" if paper else "26_air")
    await _press("继续走访")
    await _walk(-2.8,3.58)
    await run._inspect(L.RADIO_EXIT,"exit")
    await _walk(2,16.4)
    await run._inspect(L.PUBLIC_PHONE,"public_phone")
    await run._snap("27_letter")
    await _press("继续")
    if paper:
        await run.wires.after_ending()
    await _walk(-3.84,14.0)
    await run._look(L.STREET_POSTER)
    await run._snap("28_notice")
    await run._inspect(L.STREET_POSTER, "poster")
    await run._snap("28b_correction")
    await _press("继续")
    await run._key(KEY_J)
    await run._snap("29_completed_journal")
    await _press("回看调查卷宗")
    await run._snap("30_case_file")
    await run._key(KEY_ESCAPE)

# Exercise the *visible* pictures in the actual viewport. These are points on the
# rendered photos, not the answer IDs or the investigation's private state.
func _sample(side: int, point: Vector2) -> void:
    if run.failed:
        return
    var box: Control = run.game.modal.find_child("Lightbox",true,false)
    if box == null:
        run._fail("No photographic lightbox")
        return
    var rect: Rect2 = box.frames[side]
    var pos := box.global_position + rect.position + rect.size*point
    if not run.game.folio.scroll.get_global_rect().has_point(pos):
        run._fail("Sample point scrolled outside the lightbox")
        return
    var move := InputEventMouseMotion.new()
    move.position = pos
    move.global_position = pos
    Input.parse_input_event(move)
    await run.get_tree().process_frame
    for down in [true,false]:
        var pick := InputEventMouseButton.new()
        pick.position = pos
        pick.global_position = pos
        pick.button_index = MOUSE_BUTTON_LEFT
        pick.pressed = down
        Input.parse_input_event(pick)
        await run.get_tree().process_frame

func studio() -> void:
    await _walk(-2.52,8.54)
    await run._look(L.RAINCOAT)
    await run._snap("02e_coat")
    await run._inspect(L.RAINCOAT,"raincoat")
    await _press("沿着照片")
    await _walk(1.49,-0.32)
    await _walk(5.67,-0.24)
    await run._inspect(L.STUDIO_DOOR,"enter_studio")
    await run._snap("02f_studio")
    await _walk(-1.77,1.98)
    await run._inspect(L.LAB_ENVELOPE,"lab_envelope")
    await _press("继续")
    await _walk(-0.78,0.08)
    await _walk(-1.43,-0.76)
    await run._inspect(L.LAB_ENLARGER,"enlarger")
    await run._snap("02g_negative")
    await _press("按下快门")
    await _press("翻转底片")
    for i in 4:
        await run._key(KEY_RIGHT)
    await _press("按下快门")
    for i in 64:
        await run.get_tree().process_frame
    await run._snap("02h_quay")
    await _press("换下一格")
    await _press("翻转底片")
    for i in 2:
        await _press("＋")
    await _press("按下快门")
    await _press("拿到灯箱")
    await _walk(2.13,-0.53)
    await run._look(L.LAB_LIGHTBOX)
    await run._snap("02i_lightbox")
    await run._inspect(L.LAB_LIGHTBOX,"lightbox")
    await _sample(0,Vector2(0.42,0.39))
    await _sample(1,Vector2(0.78,0.36))
    await _press("核对两处")
    await _sample(0,Vector2(0.37,0.17))
    await run._snap("02j_loupe")
    await _sample(1,Vector2(0.72,0.12))
    await _press("核对两处")
    await _press("写下比对")
    await _press("C. 可以认定")
    await run._snap("02k_negative_evidence")
    await _press("B. 只看得到")
    await _press("沿着照片")
    await _walk(0,2.89)
    await run._inspect(L.STUDIO_EXIT,"exit")
    await _walk(2.38,-0.23)
    await run._key(KEY_H)
