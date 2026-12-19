extends RefCounted
const Table = preload("res://scripts/ui/evidence/order_table.gd")
const Sources = preload("res://scripts/case/exhibits.gd")
const Ink = preload("res://scripts/ui/ink.gd")
var game
var desk: Table
var placed := []
var feedback: Label
var verify: Button

func _init(parent: Node) -> void:
    game = parent

func begin() -> void:
    if not game._ready_to_deduce():
        return
    var stack: Control = game._begin_modal("整理原件   /   四份记录",false,true)
    game.page = "sequence"
    game.folio.footer.text = "按 1 至 4 或点击照片选取     拖入下方调整次序     再点取回     Enter  确认"
    placed = []
    desk = Table.new()
    stack.add_child(desk)
    desk.setup(game.options.values.text)
    desk.place_requested.connect(_place)
    feedback = game._add_text(stack,"按发生时间从早到晚点选照片。注意月份和日期。")
    var actions := HBoxContainer.new()
    actions.add_theme_constant_override("separation",9)
    stack.add_child(actions)
    verify = game._add_button(actions,"核对顺序",_verify)
    verify.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    for pair in [["撤回上一张",_undo],["重新排列",_reset],["回到笔记",game._journal]]:
        var child: Button = game._add_button(actions,pair[0],pair[1])
        child.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    desk.cards[0].grab_focus()

func handle(key: Key) -> bool:
    if game.page != "sequence":
        return false
    if key in [KEY_1,KEY_2,KEY_3,KEY_4]:
        _place(Sources.SHUFFLED[key-KEY_1],-1)
    elif key == KEY_BACKSPACE:
        _undo()
    else:
        return false
    return true

func _place(id: String, destination: int) -> void:
    if game.page != "sequence" or not game.collected.has(id):
        return
    placed = Sources.place(placed,id,destination)
    _update()

func _undo() -> void:
    if not placed.is_empty():
        placed.pop_back()
    _update()

func _reset() -> void:
    placed.clear()
    _update()

func _update() -> void:
    game.ambience.effect("page")
    desk.refresh(placed)
    feedback.add_theme_color_override("font_color",Ink.PAPER)
    if placed.size() == 4:
        feedback.text = "四份记录已放好。内线与公开广播，哪个更早？"
        verify.grab_focus()
    else:
        feedback.text = "已放入 %d / 4    ·    点照片放入，再点取回。" % placed.size()

func _verify() -> void:
    if game.page != "sequence" or not game._ready_to_deduce():
        return
    var problem := Sources.diagnose(placed)
    if problem != "":
        feedback.text = problem
        feedback.add_theme_color_override("font_color",Ink.DANGER)
        return
    game._deduction()
