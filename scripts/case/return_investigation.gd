extends RefCounted
## The player opens the ferry drawer, gets a signed correction, synchronizes a
## return track, then chooses whether the town hears the correction over the air.
const Case = preload("res://scripts/case/return_file.gd")
const Devices = preload("res://scripts/ui/return_devices.gd")
const Ink = preload("res://scripts/ui/ink.gd")
var game
var devices := Devices.new()
var picks := [0, 0, 1]
var offset := 0
var proposed_ending := ""

func _init(owner: Node) -> void:
    game = owner

func reset() -> void:
    picks = [0, 0, 1]
    offset = 0
    proposed_ending = ""

func _allowed(id: String) -> bool:
    return Case.allowed(id, game.collected, game.finished)

func _record(id: String) -> bool:
    if not _allowed(id):
        return false
    if game.collected.has(id):
        return true
    game.collected[id] = true
    game._save()
    game._update_objective()
    return true

func tray() -> void:
    if game.current_zone != "ferry":
        return
    if game.collected.has("ferry_receipt"):
        _read("ferry_receipt")
        return
    if not _allowed("ferry_receipt"):
        var hint := "挡板上压着一张便条。“先核实寻人广播的先后，再凭校册和夜航记录调阅。”"
        if game.finished:
            hint = "有张回执和校册订在一起。去镇小讲桌上查证号。" if not game.collected.has("school_register") else "空白的航次和送达点，要从窗边那本夜航登记里找。"
        game._message("渡运站  /  回执匣", hint)
        return
    picks = [0, 0, 1]
    _ticket_face()

func _ticket_face() -> void:
    var stack: Control = game._begin_modal("回执匣  /  调取底联")
    game.page = "ticket"
    game._add_text(stack, "铁匣上钉着一张褪色的索引卡。\n\n凭学校发的证号、当晚航次和送达点检索。忘记哪一项，可以随时翻看手边的材料。")
    devices.show_ticket(stack, _turn_ticket)
    devices.set_ticket(picks)
    game.folio.initial_button = devices.selectors[0]
    game._add_button(stack, "拉出回执", check_ticket)
    game._add_button(stack, "翻看交接簿和夜航登记", _paperwork)
    game._add_button(stack, "合上抽屉", game._close_modal)

func _paperwork() -> void:
    if game.current_zone != "ferry" or game.page != "ticket" or not _allowed("ferry_receipt"):
        return
    var stack: Control = game._begin_modal("回执匣  /  原始材料")
    for id in ["school_register", "ferry_manifest"]:
        var item: Dictionary = game.EVIDENCE[id]
        game._add_text(stack, "【" + item.name + "】\n" + item.text)
    game._add_button(stack, "回到检索窗 · 保留读数", _ticket_face)

func _turn_ticket(direction: int, index: int) -> void:
    if game.page != "ticket" or index not in [0, 1, 2]:
        return
    picks[index] = posmod(int(picks[index]) + direction, Case.OPTIONS[index].size())
    devices.set_ticket(picks)
    game.ambience.effect("dial")

func check_ticket() -> void:
    if game.page != "ticket" or game.current_zone != "ferry" or not _allowed("ferry_receipt"):
        return
    if picks != Case.MATCH:
        var correct := 0
        for i in 3:
            correct += int(picks[i] == Case.MATCH[i])
        devices.set_ticket(picks, "卡榫没有松开。%d / 3 项对上了，再核对纸上的字。" % correct)
        devices.selectors[0].grab_focus()
        return
    if _record("ferry_receipt"):
        game.ambience.effect("drawer")
        _read("ferry_receipt")

func _read(id: String) -> void:
    if not game.collected.has(id):
        return
    var evidence: Dictionary = Case.CASE_RECORDS[id]
    if game.archive.Sources.ITEMS.has(id):
        game.archive.read(id)
    else:
        game._message(str(evidence.name), str(evidence.text))

func interview_action(stack: Control, person: String) -> void:
    if person == "npc_radio" and _allowed("withdrawal_note"):
        var words := "出示回执 · 那晚东岸来过电话吗？"
        if game.collected.has("withdrawal_note"):
            words += " · 已记录"
        game._add_button(stack, words, show_receipt)

func show_receipt() -> void:
    if game.current_zone != "radio" or game.active_witness != "npc_radio" or not game.modal.visible:
        return
    if not _record("withdrawal_note"):
        return
    var stack: Control = game._begin_modal("陈站长  /  漏掉的一页", true)
    game._add_text(stack, Case.CASE_RECORDS.withdrawal_note.text)
    game._add_button(stack, "结束问话", game._close_modal)
    game._add_button(stack, "继续问话", game._interview.bind("npc_radio"))

func console_actions(stack: Control) -> void:
    if game.current_zone != "radio":
        return
    var ending := Case.ending(game.collected)
    if not ending.is_empty():
        game._add_button(stack, "回看结案记录", epilogue)
    elif game.collected.has("return_verified"):
        game._add_button(stack, "决定如何送出更正", choose_ending)
    elif game.collected.has("return_track"):
        game._add_button(stack, "核实小禾的去向", reconcile)
    if _allowed("return_track"):
        game._add_button(stack, "翻到 B 面 · 对齐撤寻来电", align_tape)

func align_tape() -> void:
    if game.current_zone != "radio" or not _allowed("return_track"):
        return
    offset = 0
    var stack: Control = game._begin_modal("B 面  /  返送校准")
    game.page = "sync"
    game._add_text(stack, "屏幕上有两份错开的记录。移动下方的返送轨，让三次敲门声在同一时刻出现。可只看图形和文字完成。")
    devices.show_tape(stack, _shift)
    game.folio.initial_button = devices.selectors[0]
    devices.set_tape(offset)
    game._add_button(stack, "核准并回放", check_sync)
    game._add_button(stack, "试听两轨的敲击", listen)
    game._add_button(stack, "停止校准", game._close_modal)
    listen()

func listen() -> void:
    if game.page == "sync":
        game.ambience.knocks(offset - Case.TRACK_OFFSET)

func _shift(direction: int) -> void:
    if game.page != "sync":
        return
    offset = posmod(offset + direction + 5, 11) - 5
    devices.set_tape(offset)
    game.ambience.effect("dial")

func check_sync() -> void:
    if game.current_zone != "radio" or game.page != "sync" or not _allowed("return_track"):
        return
    if offset != Case.TRACK_OFFSET:
        devices.set_tape(offset, "两轨仍有重影。")
        devices.selectors[0].grab_focus()
        return
    if _record("return_track"):
        _read("return_track")
        game.ambience.play_tape_stage("tape_line")
        game.options.speak("老师也在，我女儿林小禾找着了。三号船送来的，校牌是零一七。她刚睡着。麻烦你告诉街坊，都回家吧。")
        game._add_button(game.modal_stack, "核实小禾的去向", reconcile)

func journal_actions(stack: Control) -> void:
    var ending := Case.ending(game.collected)
    if not ending.is_empty():
        game._add_button(stack, "回看结案记录", epilogue)
        if not game.collected.has("last_letter"):
            game._add_text(stack, "余音  ·  五个疑点都归档后，回公用电话旁听听。")
    elif game.collected.has("return_verified"):
        game._add_button(stack, "决定如何送出更正" if game.current_zone == "radio" else "查阅更正底稿", choose_ending)
    elif _allowed("return_verified"):
        game._add_button(stack, "核实小禾的去向", reconcile)
    elif game.finished:
        var goal := Case.goal(game.collected, true)
        game._add_text(stack, str(goal.get("detail", "")))

func reconcile(feedback := "") -> void:
    if not _allowed("return_verified"):
        return
    var stack: Control = game._begin_modal("复核  /  那晚，小禾在哪儿")
    game.page = "review"
    if feedback != "":
        var warning: Label = game._add_text(stack, feedback)
        warning.add_theme_color_override("font_color", Ink.DANGER)
    game._add_text(stack, "20:43  ·  学校登记林小禾离校，证号 017\n21:02  ·  救护三号开往东岸\n21:26  ·  东岸卫生院接诊，同一证号\n22:31  ·  东岸来电：孩子找到了，老师也在，请撤寻\n\n要给当晚找过孩子的人回个话，哪一句有凭据？")
    for i in Case.ANSWERS.size():
        game._add_button(stack, Case.ANSWERS[i], verify.bind(i))
    game._add_button(stack, "再看一遍证据", game._journal_evidence)

func verify(choice: int) -> void:
    if game.page != "review" or not _allowed("return_verified"):
        return
    if choice != 2:
        reconcile("账上有小禾的名字，可光看账上这一行，认得出门外的人吗？再看看十七日的接诊回执。" if choice == 0 else "内线录到了声音，没录下说话的人在哪儿。再对对校册和接诊回执上的号码。")
        return
    if _record("return_verified"):
        _read("return_verified")
        game._add_button(game.modal_stack, "决定如何送出更正", choose_ending)

func choose_ending() -> void:
    if not _allowed("end_paper"):
        return
    if game.current_zone != "radio":
        game._message("尚未落款的更正稿", "更正稿还在广播站。带上回执，去控制台右边的磁带机。")
        return
    proposed_ending = ""
    var stack: Control = game._begin_modal("更正稿  /  落款前")
    game.page = "decision"
    game._add_text(stack, "当晚，广播站播了寻人启事。那通报平安的电话到了，撤寻稿却夹在值班簿封底，没播。\n\n话筒在手边，桌上还有张复写纸。怎么把这个消息告诉当年找过她的人？")
    game._add_button(stack, "写在告示背面  ·  拔掉返送线", propose.bind("end_paper"))
    game._add_button(stack, "打开话筒  ·  不念姓名，只播一次", propose.bind("end_air"))
    game._add_button(stack, "先收起底稿，继续走访", game._close_modal)

func propose(id: String) -> void:
    if game.page != "decision" or id not in Case.ENDINGS or not _allowed(id):
        return
    proposed_ending = id
    var stack: Control = game._begin_modal("确认落款")
    game.page = "confirm_ending"
    var words := "只把更正写在纸上。" if id == "end_paper" else "只用广播念一遍更正。"
    game._add_text(stack, words + "\n\n结案方式会记入本次存档。你仍可以自由走访、补齐证词和余音。")
    game._add_button(stack, "返回再想想", choose_ending)
    game._add_button(stack, "确认落款并结案", commit)

func commit() -> void:
    var id := proposed_ending
    if game.page != "confirm_ending" or game.current_zone != "radio" or id not in Case.ENDINGS or not _allowed(id):
        return
    if not game._commit_decision(id):
        game._message("落款未保存", "结案方式尚未写入。请保留当前调查，修复存档目录后再回录音机前决定。")
        return
    proposed_ending = ""
    game._apply_resolution()
    game._update_objective()
    game._update_location_label()
    game.ambience.effect("drawer" if id == "end_paper" else "transmit")
    epilogue()
    if id == "end_air":
        game.options.speak("七月十七日，广播里找的那个孩子，当晚就找到了。劳烦大家找了那么久。都回家吧。")

func epilogue() -> void:
    var id := Case.ending(game.collected)
    if id.is_empty():
        return
    game.sound.ending(id)
    var item: Dictionary = Case.CASE_RECORDS[id]
    var stack: Control = game._begin_modal(str(item.name), false, false, id)
    game._add_text(stack, item.text)
    var notes := Case.epilogue_notes(game.collected)
    if not notes.is_empty():
        game._add_text(stack, notes)
    var mark: Label = game._add_text(stack, "第一案  ·  广播里的人     /     完")
    Ink.type(mark, 21, Ink.GOLD, true)
    game._add_button(stack, "继续走访", game._close_modal)
    game._add_button(stack, "回看调查卷宗", game._dossier)
    game._add_button(stack, "制作与许可", game._credits)

func letter() -> bool:
    if game.current_zone != "street" or not _allowed("last_letter") or game.collected.has("last_letter"):
        return false
    if _record("last_letter"):
        game.ambience.effect("drawer")
        _read("last_letter")
        return true
    return false
