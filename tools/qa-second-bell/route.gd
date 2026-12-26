extends SceneTree
const MAIN_FILE=preload("res://scripts/save_store.gd").CURRENT

class Watcher extends Node:
    var mouse_suppressed := 0
    func _input(event: InputEvent) -> void:
        if event is InputEventMouseMotion and event.device != 717 and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
            mouse_suppressed += 1
            get_viewport().set_input_as_handled()

class Inputs extends "res://tests/journey_runner.gd":
    func _ready() -> void:
        pass

var dir := OS.get_environment("H4I_OUT").replace("\\","/").trim_suffix("/")
var phase := OS.get_environment("H4I_PHASE")
var watcher:=Watcher.new()
var abort:=false
var marks:Array[String]=[]
var total_walk := 0.0

func _initialize() -> void:
    call_deferred("run_qa")

func bad(reason:String) -> void:
    if abort: return
    abort=true
    push_error("IQA_FAIL %s phase=%s scene=%s focus=%s visible=%s" % [reason,phase,current_scene.scene_file_path if current_scene else "none",root.gui_get_focus_owner(),texts()])
    quit(31)

func mark(t:String) -> void:
    marks.append(t)
    print("IQA_PASS ",t)

func testsafe() -> bool:
    var userdir:=ProjectSettings.globalize_path("user://").replace("\\","/").to_lower()
    return not dir.is_empty() and userdir.begins_with(dir.to_lower()+"/profile/") and DisplayServer.get_name()!="headless"

func waitf(n:int=3) -> void:
    for i in n:
        await process_frame

func texts() -> String:
    if not is_instance_valid(current_scene): return ""
    var arr:Array[String]=[]
    for node in current_scene.find_children("*","Control",true,false):
        if node.is_visible_in_tree() and (node is Label or node is Button or node is RichTextLabel):
            arr.append(str(node.text))
    return "|".join(arr).left(2000)

func check_text(needle:String) -> bool:
    if not texts().contains(needle):
        bad("visible text missing "+needle)
        return false
    return true

func key(k:Key) -> void:
    var e:=InputEventKey.new()
    e.keycode=k; e.physical_keycode=k; e.pressed=true
    Input.parse_input_event(e)
    await waitf(2)
    e=e.duplicate(); e.pressed=false
    Input.parse_input_event(e)
    await waitf(3)

func find_button(needle:String) -> Button:
    if current_scene:
        for n in current_scene.find_children("*","Button",true,false):
            if n.is_visible_in_tree() and n.text.contains(needle) and not n.disabled:
                return n
    return null

func choose(needle:String) -> void:
    if abort: return
    await waitf(4)
    var btn:=find_button(needle)
    if btn==null:
        bad("no enabled visible button "+needle); return
    var original:=root.gui_get_focus_owner()
    for i in 34:
        if root.gui_get_focus_owner()==btn: break
        await key(KEY_TAB)
    if root.gui_get_focus_owner()!=btn:
        bad("keyboard unreachable button "+needle+" initial "+str(original)); return
    print("IQA_UI ",btn.text)
    await key(KEY_ENTER)
    await waitf(6)

func shot(name:String) -> void:
    if abort:return
    await waitf(2)
    await RenderingServer.frame_post_draw
    var img:=root.get_texture().get_image()
    if img==null or img.is_empty() or img.save_png(dir.path_join(phase+"_"+name+".png"))!=OK:
        bad("missing real framebuffer at "+name); return
    print("IQA_FRAME ",name," ",img.get_size())

func look(at:Vector3) -> void:
    var actor:CharacterBody3D=current_scene.get_node("Player")
    var eye:Camera3D=actor.get_node("Camera3D")
    var d:=at-eye.global_position
    var target_yaw:=atan2(-d.x,-d.z)
    var target_pitch:=atan2(d.y,Vector2(d.x,d.z).length())
    var motion:=InputEventMouseMotion.new()
    motion.device=717
    motion.screen_relative=Vector2(-angle_difference(actor.rotation.y,target_yaw),-(target_pitch-eye.rotation.x))/float(actor.get("look_sensitivity"))
    Input.parse_input_event(motion)
    await waitf(3)

func walk(p:Vector2) -> void:
    if abort:return
    var actor:CharacterBody3D=current_scene.get_node("Player")
    var eye:Camera3D=actor.get_node("Camera3D")
    var start:Vector3=actor.global_position
    await look(Vector3(p.x,eye.global_position.y,p.y))
    var e:=InputEventKey.new()
    e.keycode=KEY_W; e.physical_keycode=KEY_W; e.pressed=true
    Input.parse_input_event(e)
    var ok:=false
    for t in 750:
        await physics_frame
        if Vector2(actor.global_position.x,actor.global_position.z).distance_to(p)<0.26:
            ok=true
            break
        if t%15==10:
            if not Input.is_key_pressed(KEY_W):Input.parse_input_event(e.duplicate())
            var target_ang:=atan2(-(p.x-actor.position.x),-(p.y-actor.position.z))
            if absf(angle_difference(actor.rotation.y,target_ang))>0.04:
                await look(Vector3(p.x,eye.global_position.y,p.y))
    e=e.duplicate();e.pressed=false
    Input.parse_input_event(e)
    await waitf(3)
    if not ok: bad("walk stuck at %s want %s" %[actor.global_position,p]); return
    total_walk+=Vector2(actor.global_position.x,actor.global_position.z).distance_to(Vector2(start.x,start.z))
    print("IQA_WALK ",start," -> ",actor.global_position," sum=",total_walk)

func scene_is(path:String) -> bool:
    for i in range(300):
        if is_instance_valid(current_scene) and current_scene.scene_file_path==path:
            await waitf(6)
            return true
        await process_frame
    bad("scene not reached "+path)
    return false

func startup() -> void:
    if not testsafe(): bad("not isolated or renderer is headless"); return
    print("IQA_START phase=",phase," pid=",OS.get_process_id()," profile=",OS.get_user_data_dir()," adapter=",RenderingServer.get_video_adapter_name()," render=",RenderingServer.get_current_rendering_method()," version=",Engine.get_version_info().string)
    root.add_child(watcher)
    AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"),true)
    if change_scene_to_file(str(ProjectSettings.get_setting("application/run/main_scene")))!=OK:
        bad("project entry load failed"); return
    if not await scene_is("res://scenes/title.tscn"):return
    if current_scene.preview or current_scene.journey: bad("wrong title entry"); return
    await shot("title")
    if phase == "first":
        if FileAccess.file_exists(MAIN_FILE): bad("dirty QA profile");return
        await choose("开始调查")
        if not await scene_is("res://scenes/main.tscn"):return
        var driver:= Inputs.new()
        root.add_child(driver)
        driver.game=current_scene
        driver.actor=current_scene.player
        driver.eye=current_scene.eye
        driver.output_dir=dir
        await driver._click("继续",true)
        await driver._walk(Vector3(0,0,14))
        await driver._walk(Vector3(-3.9,0,14))
        await driver._inspect(Vector3(-4.55,1.5,12.13),"poster")
        if not FileAccess.file_exists(MAIN_FILE) or current_scene.collected.size()!=1:bad("old case first normal clue/save failed"); return
        await shot("old_case_poster")
        await driver._click("继续",true)
        await driver._key(KEY_ESCAPE)
        var opts:=texts()
        print("IQA_OLD_MENU ",opts)
        var gohome:=find_button("返回标题")
        if gohome==null:gohome=find_button("回到标题")
        if gohome==null:bad("old pause missing title");return
        await choose(gohome.text)
        if not await scene_is("res://scenes/title.tscn"):return
        if not current_scene.continuing:bad("old clue not detected on returned title");return
        mark("old original case playable, one clue saved through physics+E")
        var hashfile:=FileAccess.open(dir.path_join("old.sha"),FileAccess.WRITE)
        hashfile.store_string(FileAccess.get_sha256(MAIN_FILE))
        hashfile.close()
        driver.queue_free()
    if not FileAccess.file_exists(dir.path_join("old.sha")) or not FileAccess.file_exists(MAIN_FILE) or FileAccess.get_sha256(MAIN_FILE)!=FileAccess.get_file_as_string(dir.path_join("old.sha")):
        bad("old first case record checksum mismatch"); return
    await choose("第二声铃")
    if not await scene_is("res://scenes/second_bell.tscn"):return
    mark("normal title -> addendum by Tab/Enter")
    AudioServer.set_bus_mute(0,true)
    if AudioServer.get_driver_name()!="Dummy" or not AudioServer.is_bus_mute(0):bad("isolated silence precondition failed");return

func use_item(id:String) -> void:
    if abort:return
    var item:Dictionary={}
    for x in current_scene.spots:
        if x.id==id:item=x;break
    if item.is_empty():bad("no spot "+id);return
    await look(item.position)
    await physics_frame
    await waitf(2)
    if str(current_scene.aimed().get("id",""))!=id:
        bad("spot not targetable "+id+" at "+str(current_scene.person.position)+" aim="+str(current_scene.aimed()));return
    if id=="eaves_monitor":
        var tags: Array[String]=[]
        for tag in current_scene.world.find_children("*","Label3D",true,false):
            tags.append(tag.text)
        if not tags.has("CH 01\n待 机") or tags.has("CH 01\n21:47") or tags.has("内线 21:47"):
            bad("old CRT time leaked into active archive room");return
        if not is_instance_valid(current_scene.deck):
            bad("fallback shape instead of actual tape deck");return
        mark("real deck loaded, CRT now shows standby not 21:47")
        await shot("radio_archival_deck")
    print("IQA_RAY ",id," prompt=",current_scene.prompt.text)
    await key(KEY_E)
    await waitf(8)

func collider_test() -> void:
    if abort:return
    var actor:CharacterBody3D=current_scene.person
    await look(Vector3(-1.02,current_scene.eyes.global_position.y,0.15))
    var e:=InputEventKey.new(); e.physical_keycode=KEY_W;e.keycode=KEY_W;e.pressed=true
    Input.parse_input_event(e)
    var touched:=false
    var obstacle:=""
    for i in 125:
        await physics_frame
        if i%24==10 and not Input.is_key_pressed(KEY_W):Input.parse_input_event(e.duplicate())
        for j in actor.get_slide_collision_count():
            var col:=actor.get_slide_collision(j)
            if absf(col.get_normal().y)<0.5 and col.get_collider() is Node:
                obstacle=str(col.get_collider().get_path())
                if "BellExhibit" in obstacle:touched=true
    e=e.duplicate();e.pressed=false; Input.parse_input_event(e); await waitf(2)
    if not touched:bad("desk collision not observed; obstacle="+obstacle+" pos="+str(actor.global_position));return
    mark("exhibit physically stopped sustained W: "+obstacle)
    await walk(Vector2(-1.02,2.45))

func run_qa() -> void:
    await startup()
    if abort:return
    var g:=current_scene
    if phase=="done":
        if g.stage!="ending" or not g.state.completed or g.state.found.size()!=3:bad("completed case not restored");return
        await shot("completed_restore")
        await choose("重读三份原件")
        if g.stage!="journal":bad("completed case cannot review");return
        await choose("监听带")
        if not check_text("18:00"):return
        mark("third process: completed status retained; original evidence reread")
        if FileAccess.get_sha256(MAIN_FILE)!=FileAccess.get_file_as_string(dir.path_join("old.sha")):bad("old first-case save changed");return
        print("IQA_DONE phase=",phase," marks=",marks," physics_walk_m=",total_walk)
        quit(0);return
    if phase=="first":
        if g.state.found.size()!=0:bad("not an empty new case");return
        await choose("接过录音盒")
        await key(KEY_F3)
        if not g.person.step_mode or not check_text("分步移动"):bad("step walking indicator");return
        await key(KEY_F3)
        if g.person.step_mode:bad("continuous walking not restored");return
        await walk(Vector2(-2.75,3.65))
        await use_item("eaves_shop")
        await choose("放下")
        if g.state.found.size()!=0:bad("empty inspect awarded clue");return
        mark("unread original not recorded")
        await use_item("eaves_shop")
        await choose("读试音记录")
        if not check_text("17:58") or not check_text("号筒"):return
        if g.state.found.size()!=1:bad("wrong clue count");return
        if not is_instance_valid(g.media_art) or g.media_art.size.y<184:
            bad("evidence drawing not visible at revised size");return
        mark("expanded original evidence texture "+str(g.media_art.size))
        await shot("evidence_1758")
        await choose("合上原件")
        await key(KEY_ESCAPE)
        await choose("保存并返回标题")
        if not await scene_is("res://scenes/title.tscn"):return
        mark("first case SHA unchanged and addendum one item autosaved")
        if FileAccess.get_sha256(MAIN_FILE)!=FileAccess.get_file_as_string(dir.path_join("old.sha")):bad("old first-case save changed");return
        print("IQA_DONE phase=",phase," marks=",marks," physics_walk_m=",total_walk)
        await choose("退出游戏")
        return
    if not g.state.found.has("eaves_shop") or g.state.found.size()!=1 or g.state.completed:bad("fresh process did not recover one clue");return
    mark("second process: exactly shop retained")
    await choose("回到现场")
    await key(KEY_J)
    await choose("屋檐试音夹")
    if not check_text("17:58"):return
    if g.speaker.playing:bad("journal unexpectedly autoplayed");return
    mark("journal reread: artwork + accessible text, no surprise autoplay")
    await choose("收回案卷")
    await choose("回到现场")
    await walk(Vector2(2.2,5.8)); await walk(Vector2(2.65,-8))
    await use_item("door_radio")
    if abort:return
    if g.zone!="radio":bad("radio doorway failed");return
    await walk(Vector2(-1.02,2.45))
    await collider_test()
    await use_item("eaves_monitor")
    await choose("翻工作单")
    if not check_text("18:00") or not check_text("室内监听") or not check_text("蓝布套钥匙"):return
    await shot("radio_transcript")
    await choose("重播放音")
    if not check_text("蓝布套钥匙"):return
    await choose("合上原件")
    await walk(Vector2(-2.65,3.7))
    await use_item("exit")
    if abort:return
    await walk(Vector2(2.4,-8));await walk(Vector2(2.32,6.16));await walk(Vector2(5.612,6.16))
    await use_item("door_post")
    if abort:return
    if g.zone!="post":bad("post doorway failed");return
    await walk(Vector2(1.05,2.15))
    await use_item("eaves_branch")
    await choose("翻开校时栏")
    if not check_text("17:59") or not check_text("18:02") or not check_text("同步"):return
    await shot("post_record")
    await choose("合上原件")
    await walk(Vector2(0,2.926));await use_item("exit")
    if abort:return
    await walk(Vector2(2.346,6.16));await walk(Vector2(-2.75,3.65))
    await use_item("eaves_shop")
    await choose("交回查证单")
    await choose("整座镇子")
    await choose("试听夹" if find_button("试听夹") else "屋檐试音夹");await choose("广播站");await choose("交给店主")
    if not check_text("店主没有收下") or g.state.completed or g.state.found.size()!=3:bad("wrong claim did not preserve evidence");return
    await shot("wrong_claim")
    await choose("重新填写"); await choose("站内录下")
    await choose("屋檐试音夹");await choose("广播站");await choose("交给店主")
    if g.stage!="retry":bad("wrong evidence pair falsely accepted");return
    mark("wrong claim and wrong evidence pair each rejected; progress preserved")
    await choose("重新填写");await choose("站内录下")
    await choose("广播站");await choose("邮政所");await choose("交给店主")
    if g.stage!="ending" or not g.state.completed or g.state.found.size()!=3:bad("proper scoped claim with monitor+branch failed");return
    if not AudioServer.is_bus_mute(0) or AudioServer.get_driver_name()!="Dummy":bad("silent test invalid");return
    await shot("ending")
    mark("actual 3-D rooms, 3 readings, correct scoped conclusion in silence")
    await choose("返回标题")
    if not await scene_is("res://scenes/title.tscn"):return
    if FileAccess.get_sha256(MAIN_FILE)!=FileAccess.get_file_as_string(dir.path_join("old.sha")):bad("old save not preserved");return
    print("IQA_DONE phase=",phase," marks=",marks," physics_walk_m=",total_walk)
    await choose("退出游戏")
