extends RefCounted
## A task card can describe a place or point to it. It cannot award a clue.
const C = preload("res://scripts/lines/circuit.gd")
const Ink = preload("res://scripts/ui/ink.gd")
var game

func _init(host: Node) -> void:
    game=host

func _destinations(box: VBoxContainer) -> void:
    if not C.receipt(game.collected).is_empty():return
    if game.collected.has("wire_limit"):
        game._add_button(box,"指路 · 去小卖部找吴婶",game._track_location.bind("wire"))
        game._add_button(box,"指路 · 去广播站找陈站长",game._track_location.bind("wire_station"))
    else:
        var next := C.next(game.collected)
        if not next.is_empty():
            game._add_button(box,"跟查回铃 · "+str(next.name),game._track_location.bind("wire"))

func source(id: String) -> void:
    if not game.collected.has(id):return
    game.archive.read(id)
    if id!="wire_patch" or game.collected.has("wire_limit"):
        _destinations(game.modal_stack)

func need(title: String,what: String) -> void:
    var box: VBoxContainer=game._begin_modal("回铃 · "+title)
    game._add_text(box,what,59)
    _destinations(box)
    game._add_button(box,"收起",game._close_modal)

func record(id: String) -> void:
    if not game.collected.has(id):return
    var data: Dictionary=C.RECORDS[id]
    var box: VBoxContainer=game._begin_modal(data.name)
    game._add_text(box,data.text,62)
    _destinations(box)
    game._add_button(box,"回到回铃手记",index)
    game._add_button(box,"继续走访",game._close_modal)

func testimony(person: String,id: String) -> void:
    if not game.collected.has(id) or game.active_witness!=person:return
    var data: Dictionary=C.RECORDS[id]
    var box: VBoxContainer=game._begin_modal(data.name,true)
    game._add_text(box,data.text,64)
    game._add_button(box,"继续问话",game._interview.bind(person))
    game._add_button(box,"结束问话",game._close_modal)

func journal(box: VBoxContainer) -> void:
    var n := C.progress(game.collected)
    game._add_button(box,"回铃 · 邮政所旧案     %d / 8" % n,index)

func index() -> void:
    var box: VBoxContainer=game._begin_modal("支线调查 · 回铃")
    game.page="wire_notes"
    var n := C.progress(game.collected)
    var done := C.receipt(game.collected)!=""
    var sub: Label=game._add_text(box,"走访记录     %d / 8     ·     "%n+("已交付" if done else "不影响主案，可在结案后继续"),28)
    Ink.type(sub,game.options.body_size()-1,Ink.CYAN)
    if not done:
        game._add_text(box,"学校檐下那部电话早就断线了。从旧街照相馆往镇口走，修理铺隔壁的邮政所还留着一台试验机。",58)
        if game.collected.has("wire_limit"):
            game._add_text(box,"副联只有一张。可以先去见任意一位证人，再决定是否交出。",46)
        _destinations(box)
    game._add_button(box,"回到调查笔记",game._journal)
    for j in C.IDS.size():
        var id: String=C.IDS[j]
        if game.collected.has(id):
            game._add_button(box,"%02d    %s" % [mini(j+1,8),C.RECORDS[id].name],record.bind(id))
    game._add_button(box,"继续走访",game._close_modal)
