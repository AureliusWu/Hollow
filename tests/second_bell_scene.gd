extends SceneTree
## Fixture-level integration: place the eye at a plausible contact point to test real collision/ray,
## not a claim of walking a route. The independent player traversal is a different test.
const BellScene=preload("res://scenes/second_bell.tscn")
const L=preload("res://scripts/landmarks.gd")
var n:Node
var fails:=0
var checks:=0
var tmp_path:=""
func _initialize(): run.call_deferred()
func ck(ok:bool, words:String):
    checks+=1
    if not ok:
        fails+=1;push_error("SECOND_BELL_FIXTURE: "+words)
func wait_for_world():
    for i in 4: await physics_frame
func hit(id:String,stand:Vector3):
    var pos:=Vector3.ZERO
    for entry in n.spots:
        if entry.id==id: pos=entry.position
    ck(pos!=Vector3.ZERO,"exists "+id)
    n.person.position=stand
    n.eyes.look_at(pos,Vector3.UP)
    await wait_for_world()
    var actual:Dictionary=n.aimed()
    ck(actual.get("id","")==id,"aim "+id+" got "+str(actual))
    if actual.get("id","")==id: n.interact(id)
func press(prefix:String):
    for child in n.stack.get_children():
        if child is Button and prefix in child.text and not child.disabled:
            child.pressed.emit()
            return
    ck(false,"no button "+prefix+" at "+n.stage)
func launch():
    n=BellScene.instantiate()
    n.state.path=tmp_path
    root.add_child(n)
    n.person.set_physics_process(false)
    await wait_for_world()
func run():
    var d:="user://qa/sb-scene-"+str(Time.get_ticks_usec())
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(d))
    tmp_path=d+"/fixture.cfg"
    await launch()
    ck(n.stage=="intro" and n.state.found.is_empty(),"fresh chapter")
    ck(n.world.find_child("ArchiveShutter",true,false)!=null and not n.world.has_node("Passage"),"independent short case retains closed workshop")
    press("接过录音盒")
    await hit("eaves_shop",Vector3(-2.64,1.01,3.4))
    press("翻开夹页")
    ck(n.stage=="evidence" and n.state.found.size()==1 and n.speaker.stream!=null and n.media_art!=null,"art and original sound mounted")
    press("合上原件")
    await hit("door_radio",Vector3(3.34,1.01,-8.0))
    ck(n.zone=="radio","enter station")
    var neutral:=false
    var obsolete:=false
    for tag in n.world.find_children("*","Label3D",true,false):
        if tag.text=="CH 01\n待 机":neutral=true
        if tag.text=="CH 01\n21:47":obsolete=true
    ck(neutral and not obsolete,"borrowed CRT cannot supply false case time")
    await hit("eaves_monitor",Vector3(-1.02,1.01,2.78))
    press("翻工作单")
    ck(n.stage=="evidence" and is_instance_valid(n.deck) and n.state.found.size()==2,"observe physical deck")
    press("合上原件")
    await hit("exit",Vector3(-2.8,1.01,4.0))
    await hit("door_post",Vector3(6.1,1.01,6.16))
    await hit("eaves_branch",Vector3(1.05,1.01,2.36))
    press("翻开校时栏")
    ck(n.state.found.size()==3,"three source folders")
    press("合上原件")
    await hit("exit",Vector3(0,1.01,3.1))
    await hit("eaves_shop",Vector3(-2.64,1.01,3.4))
    press("交回查证单");press("整座镇子");press("小卖部");press("广播站");press("交给店主")
    ck(n.stage=="retry" and n.state.found.size()==3,"wrong answer recoverable")
    press("重新填写");press("站内录下");press("广播站");press("邮政所");press("交给店主")
    ck(n.stage=="ending" and n.state.completed,"closed with two sound sources")
    n.queue_free()
    await process_frame; await process_frame
    await launch()
    ck(n.stage=="ending" and n.state.found.size()==3,"fresh scene reads archived state")
    print("SECOND_BELL_SCENE: %d checks | %d failures"%[checks,fails])
    n.queue_free()
    await process_frame; await process_frame
    quit(1 if fails else 0)