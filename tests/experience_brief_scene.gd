extends SceneTree
## Godot scene/input/state fixture. No real player save paths, no claim of human play.
const Main = preload("res://scenes/main.tscn")
const Bell = preload("res://scenes/second_bell.tscn")
var checks := 0
var fails := 0
func _initialize() -> void: call_deferred("_run")
func ck(ok:bool,title:String) -> void:
    checks+=1
    if not ok: fails+=1;push_error("BRIEF_SCENE_FAIL: "+title)
func key(host:Node,k:Key) -> void:
    var e:=InputEventKey.new()
    e.keycode=k; e.pressed=true
    host._input(e)
func has_text(parent:Node,term:String) -> bool:
    for label in parent.find_children("*","Label",true,false):
        if term in label.text: return true
    return false

func _run() -> void:
    var temp:="user://qa/brief-"+str(Time.get_ticks_usec())
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(temp))
    var n=Main.instantiate()
    n.save_path=temp+"/main.json"
    n.persistence_enabled=false
    root.add_child(n);await process_frame
    ck(has_text(n.modal,"先看看纸上找的是谁"),"opening gives narrative motive + initial object")
    n._close_modal()
    ck("木告示栏" in n.objective_label.text and "广播" in n.objective_label.text,"source and question on HUD")
    n._investigate("poster")
    ck(has_text(n.modal,"新原件已收入案卷"),"first read affirmative receipt")
    n._close_modal();n._investigate("poster")
    ck(not has_text(n.modal,"新原件已收入案卷"),"reread not newly claimed")
    n._close_modal();key(n,KEY_J)
    ck(n.page=="journal" and has_text(n.modal,"下一步") and has_text(n.modal,"赊账簿"),"J: new actionable next step")
    key(n,KEY_M);ck(n.page=="map","main M actual map")
    key(n,KEY_M);key(n,KEY_H)
    ck(n.guidance_enabled and n._survey_goal()!=null,"main H turns on real waypoint")
    n.queue_free();await process_frame;await process_frame

    var b=Bell.instantiate()
    b.state.path=temp+"/side.cfg"
    root.add_child(b);await process_frame
    b._roam()
    ck(b.brief_status.target=="eaves_shop" and b._survey_goal()==null,"side question, no unsolicited map answer")
    key(b,KEY_H);ck(b._survey_goal()!=null,"side H real live spot")
    key(b,KEY_M);ck(b.stage=="route" and has_text(b.stack,"线务间"),"M route slip lists valid sites")
    key(b,KEY_M);ck(b.stage=="walk","M closes route")
    b._zone("post");b.interact("eaves_branch")
    ck(b.state.found.is_empty(),"mere inspection doesn't mark")
    b._take("eaves_branch")
    ck(b.state.found==["eaves_branch"] and has_text(b.stack,"新原件已收入案卷"),"out-of-order actual read")
    b._roam();ck(b.brief_status.spot=="exit","leave room when local original done")
    b.interact("eaves_branch");b._take("eaves_branch")
    ck(not has_text(b.stack,"新原件已收入案卷"),"reread not new")
    b._roam();key(b,KEY_J);ck(b.stage=="journal" and has_text(b.stack,"下一步"),"side J next step")
    key(b,KEY_J);b._zone("radio");b._take("eaves_monitor");b._roam();b._zone("street");b._take("eaves_shop");b._roam()
    ck("交回查证单" in b.status.text,"all originals triggers report")
    b._claims();b.claim=0;b.choices.assign(["eaves_monitor","eaves_branch"]);b._submit()
    ck(b.stage=="retry" and b.state.found.size()==3 and not b.state.completed,"bad conclusion, evidence retained")
    b._claims();b.claim=1;b.choices.assign(["eaves_monitor","eaves_branch"]);b._submit()
    ck(b.state.completed and b.stage=="ending","good conclusion closes")
    b._roam();ck("附卷已结" in b.status.text and b._survey_goal()==null,"closed no new mission or destination")
    b.queue_free();await process_frame;await process_frame
    print("EXPERIENCE_BRIEF_SCENE %d checks | %d failures" % [checks,fails])
    quit(1 if fails else 0)
