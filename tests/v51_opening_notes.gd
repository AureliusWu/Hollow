extends SceneTree
## Exercises journal projection for 16 legal upper-case evidence subsets in two insertion orders.
## Uses a temporary isolated test profile only. No scene warps claim to be played input.
const Notes = preload("res://scripts/case/opening_notes.gd")
const File = preload("res://scripts/case/return_file.gd")
const Board = preload("res://scripts/case/exhibits.gd")
const Store = preload("res://scripts/save_store.gd")
const Evidence = preload("res://scripts/case/evidence.gd")
const Main = preload("res://scenes/main.tscn")
const FirstFour = ["poster","ledger","log","tape"]
var total := 0
var errors := 0
func ck(ok:bool, what:String)->void:
    total+=1
    if not ok:
        errors+=1
        push_error("V51_NOTE_FAIL: "+what)
func _initialize()->void:
    call_deferred("run")
func describes(root_node: Node, words: String) -> bool:
    for label in root_node.find_children("*","Label",true,false):
        if words in label.text: return true
    return false
func run()->void:
    for mask in 16:
        var found := {}
        var reverse := {}
        for i in 4:
            if mask & (1<<i): found[FirstFour[i]]=true
        for i in [3,2,1,0]:
            if mask & (1<<i): reverse[FirstFour[i]]=true
        var snapshot := found.duplicate(true)
        var notes:=Notes.page(found,false)
        ck(notes==Notes.page(reverse,false),"note independent of order")
        ck(snapshot==found and not str(notes.source).is_empty() and not str(notes.fact).is_empty() and not str(notes.question).is_empty(),"complete and read only")
        if not found.has("ledger"): ck("7 月 20 日" not in notes.fact,"uncollected ledger never cited")
        ck("东岸" not in str(notes) and "22:31" not in str(notes),"no late answer")
        for id in FirstFour:
            if not found.has(id): ck(Notes.field_note(id,found,false).is_empty(),"never annotate unread original")
    ck(Notes.page({"poster":true}, false).source.contains("镇口"),"first original")
    ck(Notes.page({"poster":true}, false).question.contains("柜台"),"reader can choose where and why")
    ck(Notes.page({"ledger":true}, false).question.contains("镇口"),"reverse-order leads back to missing original")
    ck(Notes.page({"ledger":true,"poster":true},false).question.contains("旧广播站"),"cross-date question")
    ck(Notes.page({"ledger":true,"poster":true,"shop_testimony":true},false).question.find("另问吴婶")==-1,"do not assign known testimony")
    ck(Notes.page({"end_paper":true},false).is_empty() and Notes.page({"end_air":true},false).is_empty() and Notes.page({},true).is_empty(),"do not override lower chapter or closed cases")
    var heard_first:=Notes.page({"shop_testimony":true,"poster":true},false)
    ck("吴婶" in heard_first.source and "隔着" in heard_first.fact and "柜台" in heard_first.question,"already heard the witness: cite what she said and seek the actual ledger")
    var no_log:=Notes.page({"ledger":true,"poster":true,"tape":true},false)
    ck("22:16" not in no_log.fact and "值班日志" in no_log.question,"hearing the tape does not disclose broadcast time")
    var log_first:=Notes.page({"log":true},false)
    ck("22:16" in log_first.fact and "镇口" in log_first.question and "小禾" not in log_first.fact,"log alone does not supply a name or claim the poster read")
    var tape_left:=Notes.page({"poster":true,"ledger":true,"log":true},false)
    ck("22:16" in tape_left.fact and "读转录" in tape_left.question and "21:47" not in tape_left.question,"existing non-audio route is visible without revealing the tape's time")
    var base: String="user://qa/v51-notes-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()]
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(base))
    var path:=base+"/test-main.json"
    var g=Main.instantiate()
    g.save_path=path
    root.add_child(g)
    await process_frame
    ck(not g.guidance_enabled and g.world.has_node("TownSet/ShopBottleReturnSlip"),"real street includes service notice, no H arrow")
    var plank=g.world.get_node("TownSet/ShopBottleReturnSlip")
    ck(plank.position.y<1.0 and plank.find_children("*","CollisionObject3D",true,false).is_empty(),"plank below archive and cannot steal ray")
    g._close_modal()
    g._investigate("ledger")
    ck(describes(g.modal,"走访旁注 · 2026") and describes(g.modal,"回镇口看看启事"),"ledger-first source UI no poster assumption")
    g._close_modal();g._investigate("poster")
    ck(describes(g.modal,"纸上的名字和汽水账上的一模一样") and not describes(g.modal,"要对账，到店里找"),"poster-second no repeat")
    ck(g._save() and not g.finished,"mid-case save")
    var expected:Dictionary=g.collected.duplicate()
    g.queue_free();await process_frame;await process_frame
    var restored=Main.instantiate();restored.save_path=path;root.add_child(restored)
    await process_frame
    ck(restored.collected==expected and restored.current_zone=="street" and not restored.finished,"isolated file restore")
    ck(Notes.page(restored.collected,restored.finished).question.contains("值班日志"),"recomputed working note after reload")
    restored._close_modal();restored._answer("C")
    ck(not restored.finished and restored.collected==expected,"early wrong answer does not skip or erase")
    ck(not Board.diagnose(["ledger","tape","log","poster"]).is_empty(),"wrong time ordering gets retry")
    ck(Board.diagnose(Board.ORDER).is_empty(),"correct order unaffected")
    restored.queue_free();await process_frame
    print("V51_OPENING_NOTES %d checks | %d failures" % [total, errors])
    quit(1 if errors else 0)
