extends RefCounted
## Route controller. All physical operations require the correct room.
## Temporary selections live only for the lifetime of a device view.
const C = preload("res://scripts/lines/circuit.gd")
const Patch = preload("res://scripts/lines/patch.gd")
const Bench = preload("res://scripts/ui/lines/equipment.gd")
const Switchboard = preload("res://scripts/ui/lines/panel.gd")
const Press = preload("res://scripts/ui/lines/punch.gd")
const Book = preload("res://scripts/ui/lines/notes.gd")
const Ink = preload("res://scripts/ui/ink.gd")
var game
var sheet: Bench
var patch: Patch
var paper: Array=[]
var status: Label
var notes: Book

func _init(host: Node) -> void:
    game=host
    notes=Book.new(host)

func close() -> void:
    if game.page not in ["wire_board","wire_cut"]:
        return
    game.ambience.stop_tape()
    if is_instance_valid(game.world.bench):
        game.world.bench.restore(game.collected)
    sheet=null
    patch=null
    paper=[]
    status=null

func _add(id: String) -> bool:
    if id in C.RECIPIENTS or game.collected.has(id) or not C.can(id,game.collected):
        return false
    game.collected[id]=true
    game._save()
    game._update_location_label()
    game._update_objective()
    return true

func phone() -> void:
    if game.current_zone!="street":
        return
    var action := "复看公话侧面的铜牌" if game.collected.has("wire_tag") else "回铃 · 细看听筒下的铜牌"
    game._add_button(game.modal_stack,action,read_tag)

func read_tag() -> void:
    if game.current_zone!="street":
        return
    if _add("wire_tag"):
        game.ambience.effect("plug")
    notes.source("wire_tag")

func operate(id: String) -> void:
    if game.current_zone!="post" or not is_instance_valid(game.world.bench):
        return
    match id:
        "wire_order":
            if _add("wire_order"):
                game.ambience.effect("drawer")
            notes.source("wire_order")
        "punch":
            if game.collected.has("wire_strip"):
                notes.source("wire_strip")
            elif C.can("wire_strip",game.collected):
                _open(false)
            else:
                notes.need("打孔机","纸卷还卡在铁夹里。得先找一件知道从哪里读起的实物，才能给它打样。")
        "patch":
            if game.collected.has("wire_patch"):
                notes.source("wire_patch")
                if not game.collected.has("wire_limit"):
                    game._add_button(game.modal_stack,"核对接线副联",reason)
            elif C.can("wire_patch",game.collected):
                _open(true)
            else:
                notes.need("回铃试验台","三只孔的名牌已经磨掉。试验台需要一截公话纸带和另外两路的回铃记录。")

func _open(panel: bool) -> void:
    var box: VBoxContainer=game._begin_modal("线务间 · 回铃试验台" if panel else "线务间 · 铜牌打样",false,true)
    game.page="wire_board" if panel else "wire_cut"
    var small: bool=game.get_viewport().get_visible_rect().size.y<535
    status=game._add_text(box,"",20)
    status.add_theme_font_size_override("font_size",16 if small else game.options.body_size())
    if panel:
        patch=Patch.new()
        var face := Switchboard.new()
        face.patch=patch
        sheet=face
        _say("点右孔试铃。把左边的来线接到回铃相符的右孔。")
    else:
        paper=[]
        var punch := Press.new()
        punch.bits=paper
        sheet=punch
        _say("铜牌从铆钉旁读起，前两道槽短，末一道长。")
    sheet.setup(game.options)
    sheet.action.connect(_command)
    box.add_child(sheet)
    var guide := "右孔上的字已磨掉。先听回铃，再按纸带和证词恢复当年的接法。" if panel else "左上角铆钉朝上。打过头可以退一格。"
    var tip: Label=game._add_text(box,guide,23)
    Ink.type(tip,16 if small else game.options.body_size(),Ink.CYAN)
    if panel:
        tip.visible=not small
    game._add_button(box,"暂时离开试验台" if panel else "暂时离开打孔机",game._close_modal)
    game.folio.footer.text=("点按或拖线     1 至 6  选孔     退格  撤回     R  重置     空格  验线     Esc  收起" if panel else "1  短孔     2  长孔     退格  撤回     空格  核对     Esc  收起")
    game.folio.header_code.text="回 铃      /      03" if panel else "回 铃      /      02"
    game.folio.initial_button=null
    sheet.grab_focus()
    game.folio.scroll.scroll_vertical=0

func _say(words: String,warning := false) -> void:
    status.text=words
    status.add_theme_color_override("font_color",Ink.DANGER if warning else Ink.PAPER)
    if is_instance_valid(sheet) and sheet.is_inside_tree():
        game.folio.scroll.scroll_vertical=0

func _command(action: String,index: int) -> void:
    if game.current_zone!="post" or not is_instance_valid(sheet) or not game.modal.visible:
        return
    if game.page=="wire_cut":
        _punch(action,index)
    elif game.page=="wire_board":
        _link(action,index)

func _punch(action: String,bit: int) -> void:
    if not C.can("wire_strip",game.collected) or game.collected.has("wire_strip"):
        return
    match action:
        "cut":
            if paper.size()>=3:
                _say("已经打了三道。可按空格核对，或退一格重打。",true)
                return
            if bit not in [0,1]:
                return
            paper.append(bit)
            game.world.bench.press(false)
            game.ambience.effect("paper_cut")
        "undo":
            if not paper.is_empty():paper.pop_back()
            game.ambience.effect("dial")
        "reset":
            paper.clear()
            game.ambience.effect("drawer")
        "test":
            var feedback := C.diagnose_strip(paper)
            if feedback.is_empty() and _add("wire_strip"):
                game.world.bench.press(true)
                game.ambience.effect("drawer")
                notes.source("wire_strip")
            elif feedback!="":
                _say(feedback,true)
                game.ambience.effect("open_line")
            return
        _:return
    sheet.queue_redraw()
    _say(("已打   "+C.symbols(paper)+"     /     空格核对") if not paper.is_empty() else "打样纸复位。从铆钉旁的短槽开始。")

func _link(action: String,index: int) -> void:
    if not C.can("wire_patch",game.collected) or game.collected.has("wire_patch"):
        return
    var bell := -1
    var connected := false
    match action:
        "port":
            if index not in range(6):
                return
            connected=patch.select(index)
            if index>=3:bell=index-3
        "bridge":
            if index not in range(9):
                return
            patch.held=-1
            patch.select(index/3)
            bell=index%3
            connected=patch.select(3+bell)
        "reset":
            patch.reset()
            _say("已拔下全部插头。听过的回铃保留在右侧。")
        "undo":
            _say("撤回了上一步。" if patch.undo() else "还没有接线。")
        "test":
            var feedback := patch.check()
            if feedback!="":
                _say(feedback,true)
                game.ambience.effect("open_line")
            elif _add("wire_patch"):
                game.ambience.effect("drawer")
                operate("patch")
            return
        _:return
    if bell>=0:
        var bits: Array=C.CALLS[bell]
        game.ambience.relay(bits)
        sheet.play(bits)
    game.ambience.effect("plug" if connected else "dial")
    if action in ["port","bridge"]:
        if patch.held==-1:
            var count := 3-patch.links.count(-1)
            _say("三路均已接好。按空格或点验线。" if count==3 else "已接 %d / 3 路。点左右两端接线，也可直接拖动。" % count)
        elif patch.held<3:
            _say("已选"+C.INPUTS[patch.held]+"。选右边的孔，再点一次可放下。")
        else:
            _say(C.OUTPUTS[bell]+"孔    "+C.symbols(C.CALLS[bell])+"     /     选择左边的一路。")
    game.world.bench.cables(patch.links)
    sheet.queue_redraw()

func handle(code: Key) -> bool:
    if game.page not in ["wire_board","wire_cut"] or not is_instance_valid(sheet):
        return false
    var panel: bool=game.page=="wire_board"
    var digit: int=code-KEY_1
    if code>=KEY_KP_1 and code<=KEY_KP_9:digit=code-KEY_KP_1
    if digit>=0 and digit<(6 if panel else 2):
        sheet.grab_focus()
        sheet.cursor=digit
        sheet.activate(digit)
        return true
    match code:
        KEY_R: _command("reset",0)
        KEY_BACKSPACE: _command("undo",0)
        KEY_SPACE when sheet.has_focus(): _command("test",0)
        _: return false
    return true

func reason(feedback := "") -> void:
    if not C.can("wire_limit",game.collected) or game.current_zone!="post":
        return
    var stack: VBoxContainer=game._begin_modal("回铃 · 一张没有署名的副联")
    if feedback!="":
        var warning: Label=game._add_text(stack,feedback,40)
        Ink.type(warning,game.options.body_size(),Ink.DANGER)
    game._add_text(stack,"纸上写着“乙路送值班耳机”。当晚的试线单与今天的复核，能一起证明什么？",58)
    for i in C.ANSWERS.size():
        game._add_button(stack,C.ANSWERS[i],answer.bind(i))
    game._add_button(stack,"再看副联",operate.bind("patch"))

func answer(which: int) -> void:
    if game.current_zone!="post" or which not in range(3) or not C.can("wire_limit",game.collected):
        return
    if C.WHY[which]!="":
        reason(C.WHY[which])
        return
    if _add("wire_limit"):
        game.ambience.effect("drawer")
        if not game.sound.settled:
            game.sound.cue("copy_at_closing")
    notes.record("wire_limit")

func interview(stack: VBoxContainer,person: String) -> void:
    var shop := person=="npc_shop"
    var statement := "wire_shop" if shop else "wire_radio"
    if not C.can(statement,game.collected):
        return
    var result := "wire_home" if shop else "wire_desk"
    if C.can(result,game.collected):
        game._add_button(stack,"回铃 · 把副联交给"+("吴婶" if shop else "陈站长"),offer.bind(person,result))
    elif game.collected.has(result):
        game._add_button(stack,"回铃 · 重读副联的去向",notes.testimony.bind(person,result))
    var label := "回铃 · 认一认公话铜牌" if shop else "回铃 · 请看邮政所试线单"
    if game.collected.has(statement):label+="   /   已记录"
    game._add_button(stack,label,ask.bind(person,statement))

func _here(person: String) -> bool:
    return game.active_witness==person and game.current_zone==person.trim_prefix("npc_") and game.world.has_node("Witness_"+person)

func ask(person: String,id: String) -> void:
    if not _here(person) or id!=("wire_shop" if person=="npc_shop" else "wire_radio"):
        return
    if game.collected.has(id) or _add(id):
        notes.testimony(person,id)

func offer(person: String,id: String) -> void:
    if not _here(person) or not C.can(id,game.collected) or id!=("wire_home" if person=="npc_shop" else "wire_desk"):
        return
    var who := "吴婶" if id=="wire_home" else "陈站长"
    var stack: VBoxContainer=game._begin_modal("回铃 · 唯一的副联",true)
    game.page="wire_offer"
    game.folio.paragraph(stack,"副联只有这一张。交给"+who+"后就不能再交给另一人。调查笔记仍保留摘录。",62.)
    game._add_button(stack,"先留在案卷里",game._interview.bind(person))
    game._add_button(stack,"确定交给"+who,deliver.bind(person,id))

func deliver(person: String,id: String) -> void:
    if not _here(person) or id!=("wire_home" if person=="npc_shop" else "wire_desk"):
        return
    if game.page!="wire_offer" or not game.modal.visible or not C.can(id,game.collected):
        return
    if not game._commit_decision(id):
        var box:VBoxContainer=game._begin_modal("副联还在你手里",true)
        game.folio.paragraph(box,"无法保存。"+game.save_error+"。接收人还未选定，修复存档目录后可以重试。",68.)
        game._add_button(box,"重新确认",offer.bind(person,id))
        game._add_button(box,"先留在案卷里",game._interview.bind(person))
        return
    game._update_location_label()
    game._update_objective()
    game.world.show_receipt()
    game.ambience.effect("drawer")
    notes.testimony(person,id)
