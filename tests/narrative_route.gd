extends SceneTree
## Checks the scene the player reads, including listening before ever meeting a witness.
const Main = preload("res://scenes/main.tscn")
const Evidence = preload("res://scripts/case/evidence.gd")
const Sources = preload("res://scripts/case/exhibits.gd")
const Return = preload("res://scripts/case/return_file.gd")
var checks := 0
var failures := 0
func check(ok: bool, label: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        push_error("NARRATIVE_ROUTE: "+label)
func words(node: Node) -> String:
    var out := []
    for el in node.find_children("*", "Label", true, false):
        if el.is_visible_in_tree(): out.append(el.text)
    return "\n".join(out)
func _initialize() -> void: call_deferred("run")
func run() -> void:
    var g = Main.instantiate()
    g.persistence_enabled = false
    g.save_path = "user://qa/narrative-route.json"
    root.add_child(g)
    await process_frame
    check("你把带子倒回去" in words(g.modal) and "木告示栏" in words(g.modal),"arrival ties the voice to a physical first action")
    g._close_modal()
    g._go_to("radio")
    g._tape_intro()
    check("陈站长说" not in words(g.modal) and "直接看文字记录" in words(g.modal),"no testimony before an interview; silent playback remains")
    g._tape_start()
    g._tape_next()
    g._tape_next()
    check("有人替我回家了" in words(g.modal) and "就是小禾" not in words(g.modal),"the unaltered quotation does not identify its speaker")
    g._tape_next()
    check("22:16" not in words(g.modal) and "值班日志" in words(g.modal),"tape-first final beat routes to the unread log")
    g._tape_next()
    check(g.collected.has("tape") and not g.collected.has("log") and not g.collected.has("radio_testimony"),"tape-first never grants an interview or a log")
    g._close_modal()
    g._investigate("log")
    g._close_modal()
    g._tape_start()
    for _i in 3: g._tape_next()
    check("22:16" in words(g.modal) and "21:47" in words(g.modal),"known log changes what can be compared")
    check(Evidence.ENTRIES.size()==49 and Sources.ITEMS.size()==20,"stable record and original counts")
    check("21:10" in Evidence.ENTRIES.poster.text and "21:47" in Evidence.ENTRIES.tape.text and "22:16" in Evidence.ENTRIES.log.text,"source clocks")
    check("22:31" in Return.CASE_RECORDS.return_track.text and "都回家吧" in Return.CASE_RECORDS.return_track.text,"unchanged family transcript")
    check(Return.ENDINGS==["end_paper","end_air"] and Return.allowed("end_air",{"return_verified":true},true) and not Return.allowed("end_paper",{"return_verified":true,"end_air":true},true),"ending exclusivity")
    g.queue_free()
    await process_frame
    print("NARRATIVE_ROUTE: ",checks," checks; failures=",failures)
    quit(int(failures>0))
