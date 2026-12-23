extends RefCounted
## 2026 field note. An observation is distinct from the 2003 source material.
const Ink = preload("res://scripts/ui/ink.gd")

static func place(parent: Control, page: Dictionary, points: int) -> PanelContainer:
    var card := PanelContainer.new()
    card.name = "FieldSlip"
    card.focus_mode = Control.FOCUS_ALL
    card.mouse_filter = Control.MOUSE_FILTER_PASS
    card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    var paper := Ink.box(Ink.FORM, Ink.VERMILION, 0, 0)
    paper.border_width_left = 4
    paper.set_content_margin_all(9.0)
    var marked := paper.duplicate() as StyleBoxFlat
    marked.set_border_width_all(2)
    marked.border_width_left = 4
    card.add_theme_stylebox_override("panel",paper)
    card.focus_entered.connect(card.add_theme_stylebox_override.bind("panel",marked))
    card.focus_exited.connect(card.add_theme_stylebox_override.bind("panel",paper))
    parent.add_child(card)
    var fields := VBoxContainer.new()
    fields.mouse_filter = Control.MOUSE_FILTER_IGNORE
    fields.add_theme_constant_override("separation",4)
    card.add_child(fields)
    _line(fields,"走访手记  /  2026",points-2,Ink.VERMILION,"SlipTitle",true)
    _line(fields,"出处  /  " + str(page.source),points-2,Ink.FORM_INK,"SlipSource")
    Ink.line(fields,Color("8a8872"))
    _line(fields,"已知  /  " + str(page.fact),points,Ink.FORM_INK,"SlipFact")
    _line(fields,"待核  /  " + str(page.question),points,Ink.VERMILION,"SlipQuestion")
    return card

static func _line(host: Node, words: String, points: int, color: Color, id: String, display := false) -> void:
    var row := Ink.label(host,words,maxi(14,points),color,display)
    row.name = id
    row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    row.language = "zh_CN"
