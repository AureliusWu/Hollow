extends RefCounted
## Journal pages, map and inquiry views. Progress and answers belong to the case.
const Slip = preload("res://scripts/ui/journal/field_slip.gd")
const Notes = preload("res://scripts/case/opening_notes.gd")
const CaseBoard = preload("res://scripts/case_board.gd")
const Inquiry = preload("res://scripts/inquiry.gd")
const ReturnFile = preload("res://scripts/case/return_file.gd")
const Timeline = preload("res://scripts/ui/timeline.gd")
const FieldRoutes = preload("res://scripts/case/field_routes.gd")
const TownMap = preload("res://scripts/ui/town_map.gd")
const EVIDENCE = preload("res://scripts/case/evidence.gd").ENTRIES
var game

func _init(host: Node) -> void:
    game = host

func journal() -> void:
    var stack: VBoxContainer = game._begin_modal("调查笔记 · 时间线", false, true)
    game.page = "journal"
    var timeline := Timeline.new()
    timeline.found = game.collected
    timeline.scale_text = game.options.values.text
    timeline.verified = game.finished
    game.folio.add_side(timeline)
    var main_lead := ReturnFile.goal(game.collected,game.finished)
    var words := preload("res://scripts/case/investigation_brief.gd").main(game.collected,game.finished,game.current_zone,main_lead)
    var note := Notes.page(game.collected,game.finished)
    var first_read: PanelContainer
    if not note.is_empty():
        first_read=Slip.place(stack,note,game.options.body_size())
        # The slip already separates what we know and what remains open.
        # Leave the route line visible; its source is the live case, not the map pin.
        game._add_text(stack,words.get_slice("\n",1) if words.contains("\n") else words,52)
    else:
        game._add_text(stack,words,52)
    game._add_text(stack, "关键证据 " + str(game._required_found()) + " / 4  ·  已记录 " + str(game.collected.size()) + " 条线索", 30)
    if not game.neighbors.file.facts.is_empty(): game.neighbors.notes.journal(stack)
    game.continuation.journal_actions(stack)
    if game._ready_to_deduce():
        game._add_button(stack, "回顾时间推理" if game.finished else "整理时间线 · 开始推理", game._deduction if game.finished else game.reconstruction.begin)
    else:
        game._add_text(stack, "还需调查：" + CaseBoard.missing(game.collected), 58)
    game._add_button(stack, "证据关联板", game._inquiry_board)
    if game.neighbors.file.facts.is_empty(): game.neighbors.notes.journal(stack)
    game.darkroom.journal(stack)
    game.lines.notes.journal(stack)
    game._add_button(stack, "调查线索 · 下一步去哪里", game._inquiry_leads)
    game._add_button(stack, "回看调查卷宗", game._dossier)
    game._add_button(stack, "原件夹 · 翻看实物", game.archive.catalog)
    if game.collected.has("radio_testimony") or game.collected.has("shop_testimony"):
        game._add_button(stack,"人物档案 · 走访手记",people)
    if game.finished:
        game._add_button(stack, "重排四份记录", game.reconstruction.begin)
    game._add_button(stack, "查看证据摘录", game._journal_evidence)
    if CaseBoard.can_crosscheck(game.collected):
        game._add_button(stack, "回看账本互证" if game.collected.has("ledger_crosscheck") else "核对账本与证词", game._crosscheck)
    elif game.collected.has("ledger"):
        game._add_text(stack, "可选调查 · 账本的署名仍有疑点，向吴婶询问 7 月 20 日。", 58)
    if game._can_corroborate():
        game._add_button(stack, "回看小学互证" if game.collected.has("identity_check") else "对照小学交接簿与人证", game._corroboration)
    var compact: Label = game._add_text(stack, CaseBoard.timeline(game.collected), 180)
    compact.visible = not timeline.visible
    timeline.visibility_changed.connect(func():
        if is_instance_valid(compact) and is_instance_valid(timeline):
            compact.visible = not timeline.visible
    )
    game._add_button(stack, "怀声镇地图  ·  M", game._town_map)
    game._add_button(stack, "返回调查", game._close_modal)
    if is_instance_valid(first_read):
        # Start at the actual top of this reading page immediately. Deferring
        # the reposition can steal focus just as a keyboard player presses Tab.
        game.folio.reading=first_read
        first_read.grab_focus()
        game.folio.scroll.scroll_vertical=0

func people() -> void:
    var stack: VBoxContainer = game._begin_modal("人物档案 · 走访手记")
    game._add_text(stack,"我照着记忆画下他们的样子。纸上总容易把没看清的地方补齐。证词还得跟实物对着看。",52)
    for person in ["npc_shop","npc_radio"]:
        var id := "shop_testimony" if person=="npc_shop" else "radio_testimony"
        if game.collected.has(id):
            var who := "01  吴婶  /  吉祥小卖部" if person=="npc_shop" else "02  陈站长  /  旧广播站"
            game._add_button(stack,who,portrait.bind(person,id))
    game._add_button(stack,"返回时间线",journal)

func portrait(person: String,id: String) -> void:
    if not game.collected.has(id):
        return
    var shop := person=="npc_shop"
    var stack: VBoxContainer = game._begin_modal("吴婶 · 围裙边的线头" if shop else "陈站长 · 胸袋里的钢笔",false,false,person)
    game._add_text(stack,"她把围裙上卷起的线头理平，又把账簿往怀里收了收。她替丈夫守着这本账，却不肯替他认人。" if shop else "衣袋里露着一小截铜笔夹。那晚他写下了两个钟点，写得比别处都重。",57)
    game._add_text(stack,"摘录  /  "+str(EVIDENCE[id]["name"])+"\n"+str(EVIDENCE[id]["text"]),56)
    game._add_button(stack,"返回人物档案",people)
    game._add_button(stack,"回到调查笔记",journal)

func journal_evidence() -> void:
    var stack: VBoxContainer = game._begin_modal("调查笔记 · 证据摘录")
    game._add_button(stack, "返回时间线", game._journal)
    var evidence_list := VBoxContainer.new()
    evidence_list.add_theme_constant_override("separation", 10)
    evidence_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    stack.add_child(evidence_list)
    # Keep the text in place when moving the reading marker between entries.
    var paper := StyleBoxFlat.new()
    paper.set_content_margin_all(8.0)
    paper.bg_color = Color(0.85, 0.87, 0.83, 0.04)
    var marker := paper.duplicate() as StyleBoxFlat
    marker.bg_color = Color(0.98, 0.83, 0.58, 0.13)
    marker.border_color = Color(0.98, 0.83, 0.58)
    marker.border_width_left = 3
    var discovered_count: int = 0
    for id in EVIDENCE.keys():
        if not game.collected.has(id):
            continue
        discovered_count += 1
        var item: Dictionary = EVIDENCE[id]
        var entry: Label = game._add_text(evidence_list, "【" + item["name"] + "】\n" + item["text"], 82)
        entry.focus_mode = Control.FOCUS_ALL
        entry.add_theme_stylebox_override("normal", paper)
        entry.focus_entered.connect(entry.add_theme_stylebox_override.bind("normal", marker))
        entry.focus_exited.connect(entry.add_theme_stylebox_override.bind("normal", paper))
    if discovered_count == 0:
        game._add_text(evidence_list, "还没有收集任何线索。先调查街道上的寻人启事。", 100)
    game._add_button(stack, "返回调查", game._close_modal)

func town_map() -> void:
    var stack: VBoxContainer = game._begin_modal("旧街地图", false, true)
    game.page = "map"
    var chart := TownMap.new()
    chart.setup(game)
    chart.pins_requested.connect(game.neighbors.notes.pins)
    chart.destination.connect(game._track_location)
    stack.add_child(chart)
    var task: Dictionary = game.tracked_goal()
    var here: String = "旧街，图上三角为你的朝向" if game.current_zone == "street" else str(ReturnFile.ZONES.get(game.current_zone,"旧街"))+"，空心圆标在本屋入口"
    var mode: String = "自选地点" if not game.map_pin.is_empty() else "调查目标"
    game._add_text(stack,"当前位置  /  "+here+"。")
    game._add_text(stack,mode+"  /  "+str(task.get("detail","当前无标记，可自由走访。")))
    if "workshop" in game.neighbors.file.seen or "lane" in game.neighbors.file.seen:
        game._add_text(stack,"东巷详图  ·  Q    青线从修理铺前门穿到后门，再沿邮政所南墙绕回旧街。",24)
    for place in game.neighbors.file.pins:
        game._add_text(stack,"○   自留图钉    "+str(game.neighbors.C.PLACES[place][0]),24)
    game._add_button(stack, "收起地图  ·  M", game._close_modal)
    if not game.map_pin.is_empty():
        game._add_button(stack, "清除标记 · 恢复主线指路", game._track_location.bind(""))
    game._add_button(stack, "选择走访地点", game._choose_route)
    game._add_button(stack, "个人图钉   /   %d 枚   ·   P"%game.neighbors.file.pins.size(), game.neighbors.notes.pins)
    game.neighbors.notes.quiet_control(stack,game._town_map)
    game._add_button(stack, "查阅笔记  ·  J", game._journal)
    _focus_chart.call_deferred(chart)

func _focus_chart(chart: Control) -> void:
    if is_instance_valid(chart) and chart.is_inside_tree() and chart.is_visible_in_tree() and game.page=="map":
        chart.grab_focus()
        # Reset once on open. Subsequent scrolling belongs to the reader.
        game.folio.scroll.scroll_vertical=0

func choose_route() -> void:
    var stack: VBoxContainer = game._begin_modal("走访标记")
    game._add_text(stack, "选一个地点，沿箭头步行前往。新记录归档后自动恢复主线指路。")
    for key in FieldRoutes.LABELS:
        var pin := FieldRoutes.choose(key, game.collected, game.finished)
        var note: String = "" if pin.name == FieldRoutes.LABELS[key] else "    /    " + str(pin.name)
        game._add_button(stack, str(FieldRoutes.LABELS[key]) + note, game._track_location.bind(key))
    game._add_button(stack, "返回地图", game._town_map)

func inquiry_board() -> void:
    game.inquiry_thread = ""
    game.inquiry_pair.clear()
    var stack: VBoxContainer = game._begin_modal("证据关联板")
    game._add_text(stack, "选一个疑点，再选两份已经发现的材料。\n材料相似时，仍需判断它们究竟证明了什么。", 64)
    for id in Inquiry.THREADS:
        var thread: Dictionary = Inquiry.THREADS[id]
        var state: String = "已归档" if game.collected.has(thread["result"]) else "可核对" if Inquiry.has_all(game.collected, thread["requires"]) else "待调查"
        game._add_button(stack, str(thread["title"]) + " · " + state, game._inquiry_select.bind(str(id)))
    game._add_button(stack, "返回时间线", game._journal)

func inquiry_picker(feedback: String = "", focus_material: String = "") -> void:
    if not Inquiry.THREADS.has(game.inquiry_thread):
        return
    var stack: VBoxContainer = game._begin_modal("关联 · " + str(Inquiry.THREADS[game.inquiry_thread]["title"]))
    game._add_text(stack, feedback if feedback != "" else "选择两份材料 · 再点一次可取消。不同顺序不影响核对。", 50)
    for id in game.inquiry_pair:
        game._add_text(stack, "已选：" + str(EVIDENCE[id]["name"]), 28)
    var count: int = 0
    for id in EVIDENCE:
        if not game.collected.has(id) or not Inquiry.is_material(id):
            continue
        count += 1
        var button: Button = game._add_button(stack, ("✓ " if game.inquiry_pair.has(id) else "＋ ") + str(EVIDENCE[id]["name"]), game._inquiry_toggle.bind(str(id)))
        button.tooltip_text = str(EVIDENCE[id]["text"])
        if id == focus_material:
            game._focus_choice.call_deferred(button)
    if count == 0:
        game._add_text(stack, "还没有可以关联的材料。先回镇口调查木告示栏。", 70)
    if game.inquiry_pair.size() == 2:
        game._add_button(stack, "核对这两份材料", game._inquiry_compare)
    game._add_button(stack, "返回关联板", game._inquiry_board)

func inquiry_compare(feedback: String = "") -> void:
    if not Inquiry.valid_pair(game.inquiry_thread, game.inquiry_pair, game.collected):
        game._inquiry_picker("这两份材料还不能回答所选疑点。可返回线索页，寻找对应记录或向证人问话。")
        return
    var thread: Dictionary = Inquiry.THREADS[game.inquiry_thread]
    var stack: VBoxContainer = game._begin_modal("核对 · " + str(thread["title"]))
    if feedback != "":
        game._add_text(stack, feedback, 65)
    for id in game.inquiry_pair:
        game._add_text(stack, "【" + str(EVIDENCE[id]["name"]) + "】\n" + str(EVIDENCE[id]["text"]), 95)
    game._add_text(stack, str(thread["question"]), 55)
    for i in range(thread["choices"].size()):
        game._add_button(stack, str(thread["choices"][i]), game._inquiry_answer.bind(i))
    game._add_button(stack, "重新选择材料", game._inquiry_picker)
    game._add_button(stack, "返回关联板", game._inquiry_board)

func inquiry_leads() -> void:
    var stack: VBoxContainer = game._begin_modal("调查线索 · 下一步去哪里")
    game._add_button(stack, "返回时间线", game._journal)
    var task := ReturnFile.goal(game.collected, game.finished)
    if not task.is_empty():
        game._add_text(stack, "当前疑点  /  " + str(task.name) + "\n" + str(task.detail))
    game._add_text(stack, Inquiry.leads(game.collected), 190)
    game._add_button(stack, "怀声镇地图  ·  M", game._town_map)
    game._add_button(stack, "返回调查", game._close_modal)

func dossier() -> void:
    var stack: VBoxContainer = game._begin_modal("调查卷宗 · 广播里的人")
    game._add_button(stack, "返回时间线", game._journal)
    var end_id := ReturnFile.ending(game.collected)
    if not end_id.is_empty():
        game._add_button(stack, "回看结案记录", game.continuation.epilogue)
    game._add_text(stack, Inquiry.dossier(game.collected, game.finished), 240)
    for id in ["ferry_manifest", "ferry_receipt", "withdrawal_note", "return_track", "return_verified", "last_letter"]:
        if game.collected.has(id):
            game._add_text(stack, "【" + str(EVIDENCE[id]["name"]) + "】\n" + str(EVIDENCE[id]["text"]))
    game._add_button(stack, "继续核对证据", game._inquiry_board)
    game._add_button(stack, "查看尚可追查的线索", game._inquiry_leads)
    game._add_button(stack, "返回调查", game._close_modal)
