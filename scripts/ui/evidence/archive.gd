extends RefCounted
## Only known physical records are available for re-reading. On narrow displays
## the caption and the entire back annotation also appear in the reading column.
const Snapshot = preload("res://scripts/ui/evidence/snapshot.gd")
const Ink = preload("res://scripts/ui/ink.gd")
const Sources = preload("res://scripts/case/exhibits.gd")
var game
var print_view: Snapshot
var page_button: Button
var annotation: Label
var current := ""

func _init(host) -> void:
    game = host

func read(id: String, content := "", returning := false) -> void:
    if not game.collected.has(id) or not Sources.ITEMS.has(id):
        return
    current = id
    var record: Dictionary = game.EVIDENCE[id]
    var item: Array = Sources.ITEMS[id]
    var stack: Control = game._begin_modal(record.name,false,true)
    game.page = "source"
    game.folio.header_code.text = "原件夹    /    %02d" % (Sources.ITEMS.keys().find(id)+1)
    print_view = Snapshot.new()
    print_view.setup(id,game.options)
    print_view.turned.connect(_turn)
    game.folio.add_side(print_view)
    var docket := Ink.docket(stack,"原件登记   /   来源与题记",str(item[1])+"    ·    "+str(item[2]),false,game.options.body_size())
    docket.focus_mode = Control.FOCUS_ALL
    docket.accessibility_name = "原件登记：" + str(item[1]) + "，" + str(item[2])
    game._add_text(stack,content if content != "" else str(record.text))
    annotation = game._add_text(stack,"")
    Ink.type(annotation,game.options.body_size(),Ink.CYAN,true)
    if returning:
        game._add_button(stack,"返回原件夹",catalog.bind(id))
    else:
        game._add_button(stack,"继续",game._close_modal)
    page_button = game._add_button(stack,"翻看背面",print_view.flip)
    print_view.visibility_changed.connect(_refresh)
    _refresh()

func _turn() -> void:
    game.ambience.effect("drawer")
    _refresh()

func _refresh() -> void:
    if not is_instance_valid(page_button) or not is_instance_valid(print_view) or not print_view.is_inside_tree():
        return
    var item: Array = Sources.ITEMS[current]
    page_button.icon = null if print_view.visible else Snapshot.shot(current)
    page_button.add_theme_constant_override("icon_max_width",44)
    page_button.add_theme_constant_override("h_separation",14)
    page_button.text = "回到正面" if print_view.back else "翻看背面"
    annotation.visible = print_view.back
    if print_view.back:
        var detail := "" if print_view.visible else "背面    /    "+str(item[4])+"\n\n"
        annotation.text = detail+"待查    /    "+str(item[5])
        annotation.accessibility_description = str(item[4])
    else:
        annotation.text = ""

func catalog(focus := "") -> void:
    var stack: Control = game._begin_modal("原件夹   /   按来源查阅")
    var any := false
    game._add_button(stack,"回到调查笔记",game._journal)
    for id in Sources.ITEMS:
        if not game.collected.has(id):
            continue
        any = true
        var item: Array = Sources.ITEMS[id]
        var button: Button = game._add_button(stack,str(item[3])+"     /     "+str(item[1]),read.bind(id,"",true))
        button.icon = Snapshot.shot(id)
        button.add_theme_constant_override("icon_max_width",54)
        button.add_theme_constant_override("h_separation",18)
        if focus == id:
            game._focus_choice(button)
    if not any:
        game._add_text(stack,"这里会留下每件实物的正面和背面。先去镇口的告示栏看看。")
