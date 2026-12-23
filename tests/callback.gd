extends SceneTree
## Device, witness and journal session. Independently exercise both handovers
## without granting any evidence or changing the user's save / preferences.
const C = preload("res://scripts/lines/circuit.gd")
const L = preload("res://scripts/landmarks.gd")
const OUT := "res://build/lines"
var game: Node3D
var actor: CharacterBody3D
var eye: Camera3D
var checks := 0
var captures := 0
var failed := false
var render := false
var snapshots := false
var small := false

func _initialize() -> void:
    run.call_deferred()

func check(state: bool,why: String) -> void:
    checks+=1
    if not state:
        failed=true
        push_error("CALLBACK_FAILED: "+why)

func tick(n:=4) -> void:
    for i in n:await process_frame

func shot(code: String) -> void:
    if not render:return
    if snapshots:
        RenderingServer.set_render_loop_enabled(true)
        await process_frame
    await RenderingServer.frame_post_draw
    if snapshots:RenderingServer.set_render_loop_enabled(false)
    var pixels := root.get_texture().get_image()
    var suffix := "-small" if small else ""
    check(pixels!=null and pixels.save_png(OUT+"/"+code+suffix+".png")==OK,"save "+code)
    captures+=1

func key(code: Key) -> void:
    for hit in [true,false]:
        var event:=InputEventKey.new()
        event.keycode=code
        event.pressed=hit
        Input.parse_input_event(event)
        await tick(2)
    await tick(2)

func click(words: String) -> void:
    var options: Array=[]
    for button in game.modal_stack.find_children("*","Button",true,false):
        if not button.is_visible_in_tree():continue
        options.append(button.text)
        if button.text.contains(words):
            button.grab_focus()
            await tick(3)
            await key(KEY_ENTER)
            await tick(4)
            return
    check(false,"missing "+words+" in "+str(options))

func place(zone: String,at: Vector3,target: Vector3) -> void:
    if game.modal.visible:game._close_modal()
    if game.current_zone!=zone:game._go_to(zone)
    actor.global_position=at
    eye.look_at(target)
    await physics_frame
    await tick(4)
    if render:
        Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
        await key(KEY_E)
    else:game._inspect_at_center()
    await tick(5)
    check(game.modal.visible,"approach "+zone+" "+str(target))

func station() -> void:
    await place("radio",Vector3(3.1,.94,2.55),Vector3(3.35,1.42,.5))
    check(game.active_witness=="npc_radio","reach station")

func shop() -> void:
    await place("shop",Vector3(-3.5,.94,2.07),L.SHOP_WITNESS+Vector3.UP*1.42)
    check(game.active_witness=="npc_shop","reach shop")

func phone() -> void:
    await place("street",Vector3(2.5,.97,16.45),L.PUBLIC_PHONE)
    await click("细看听筒")
    check(game.collected.has("wire_tag") and not game.collected.has("phone_whisper"),"tag before tape")
    await shot("02-tag")
    await click("翻看背面")
    check(game.archive.print_view.back,"tag reverse")
    await key(KEY_ESCAPE)

func order() -> void:
    await place("post",Vector3(-2.115,.957,1.11),L.SERVICE_CARD)
    check(game.collected.has("wire_order"),"order slip")
    await shot("01-order")
    await click("跟查回铃")
    check(game.guidance_enabled and game.tracked_goal().key=="wire","branch tracking")

func counter() -> void:
    await place("post",Vector3(2.17,.94,1.23),L.WIRE_PUNCH)

func board() -> void:
    await place("post",Vector3(0,.94,-.31),L.PATCH_PANEL)

func pointer(point: Vector2,button: bool,down: bool) -> void:
    if button:
        var click_event:=InputEventMouseButton.new()
        click_event.button_index=MOUSE_BUTTON_LEFT
        click_event.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
        click_event.pressed=down
        click_event.position=point
        click_event.global_position=point
        root.push_input(click_event,true)
    else:
        var motion:=InputEventMouseMotion.new()
        motion.position=point
        motion.global_position=point
        motion.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
        root.push_input(motion,true)
    await tick(2)

func drag(plug: int,destination: int) -> void:
    var device: Control=game.lines.sheet
    var a: Vector2=device.global_position+device.jack(plug)
    var b: Vector2=device.global_position+device.jack(destination)
    await pointer(a,false,false)
    await pointer(a,true,true)
    await pointer(a.lerp(b,.43),false,true)
    if plug==0:await shot("09a-drag")
    await pointer(b,false,true)
    await pointer(b,true,false)

func fit() -> void:
    var device: Control=game.lines.sheet
    var outer:=Rect2(Vector2.ZERO,root.size)
    check(outer.grow(1).encloses(game.modal.get_global_rect()),"window overflow "+str(game.modal.get_global_rect()))
    check(outer.grow(1).encloses(device.get_global_rect()),"machine overflow "+str(device.get_global_rect()))
    for box in device.keys:
        check(Rect2(Vector2.ZERO,device.size).encloses(box),"key overflow "+str(box))

func session() -> void:
    game=load("res://scenes/main.tscn").instantiate()
    game.persistence_enabled=false
    game.options.apply_to_window(root)
    root.add_child(game)
    actor=game.player
    eye=game.eye
    actor.set_physics_process(false)
    actor.set_process_unhandled_input(false)
    game._close_modal()
    game.options.values.text=2 if small else 0
    game.options.values.contrast=1 if small else 0
    game.options.values.motion=1 if small else 0
    await tick()
    # Both branches are independently discoverable. No panel awards remote progress.
    game.lines.operate("wire_order")
    check(game.collected.is_empty(),"gave remote clue")
    await counter()
    check(game.lines.sheet==null and game.collected.is_empty(),"ungated press")
    if small:
        await phone()
        await shop()
        await click("认一认公话铜牌")
        await order()
    else:
        await order()
        await phone()
        await shop()
        await click("认一认公话铜牌")
    check(game.collected.has("wire_shop"),"shop statement")
    if not small:
        await shot("03-shop")
    await station()
    await click("请看邮政所")
    check(C.progress(game.collected)==4 and game.collected.has("wire_radio"),"radio statement")
    await tick(15)
    await shot("04-station")
    await board()
    check(game.lines.sheet==null and not game.collected.has("wire_patch"),"early panel")
    await counter()
    check(game.page=="wire_cut","open punch")
    if game.page!="wire_cut":return
    fit()
    await key(KEY_2)
    await key(KEY_1)
    await key(KEY_1)
    await key(KEY_SPACE)
    check(game.lines.status.text.contains("反了") and not game.collected.has("wire_strip"),"reversed strip")
    await shot("05-mirror")
    await key(KEY_BACKSPACE)
    check(game.lines.paper==[1,0],"undo")
    await key(KEY_ESCAPE)
    await counter()
    check(game.lines.paper.is_empty(),"cancel")
    await key(KEY_1)
    await key(KEY_1)
    await key(KEY_2)
    await shot("06-paper")
    await key(KEY_SPACE)
    check(game.collected.has("wire_strip") and game.world.bench.receipt.visible,"strip recorded")
    await shot("07-source")
    await board()
    check(game.page=="wire_board","open patch")
    if game.page!="wire_board":return
    fit()
    await key(KEY_4)
    check(game.lines.patch.held==3 and game.lines.patch.readouts[0],"read bell")
    await key(KEY_1)
    await key(KEY_2)
    await key(KEY_5)
    await key(KEY_3)
    await key(KEY_6)
    await key(KEY_SPACE)
    check(not game.collected.has("wire_patch") and game.lines.status.text.contains("不符"),"wrong wiring")
    await shot("08-wrong")
    await key(KEY_BACKSPACE)
    check(game.lines.patch.links==[0,1,-1],"undo after failed test")
    await key(KEY_R)
    check(game.lines.patch.links==[-1,-1,-1],"reset")
    await key(KEY_ESCAPE)
    check(game.world.bench.cords.get_child_count()==0,"live reset")
    await board()
    if render and not small:
        await drag(0,4)
        await drag(5,1)
        check(game.lines.patch.links==[1,2,-1],"mouse cable")
    else:
        for k in [KEY_1,KEY_5,KEY_6,KEY_2]:
            await key(k)
    await key(KEY_3)
    await key(KEY_4)
    await shot("09-wiring")
    check(game.lines.patch.links==[1,2,0],"jack match")
    await key(KEY_SPACE)
    check(game.collected.has("wire_patch") and game.world.bench.cords.get_child_count()>0,"accepted")
    await shot("10-carbon")
    await click("核对接线副联")
    await click("可以确认那晚")
    check(not game.collected.has("wire_limit"),"invalid conclusion")
    await click("试线时，公话")
    check(game.collected.has("wire_limit"),"inference")
    await shot("11-where")
    await click("指路 · 去广播站" if small else "指路 · 去小卖部")
    check(game.tracked_goal().zone==("radio" if small else "shop"),"destination")
    if small:await station()
    else:await shop()
    await click("把副联交给")
    await click("先留在案卷")
    check(C.receipt(game.collected)=="","cancel delivery")
    var outcome := "wire_desk" if small else "wire_home"
    await exercise_delivery(outcome)
    check(C.receipt(game.collected)==outcome and C.progress(game.collected)==8,"hand over")
    check(game.world.has_node("LeftReceipt") and game.collected.size()==8,"physical payoff")
    check(not game.finished and game._required_found()==0 and game.tracked_goal().zone=="street","mainline independent")
    await tick(12)
    await shot("12-receipt")
    await key(KEY_ESCAPE)
    if small:await shop()
    else:await station()
    check(not game.modal_stack.find_children("*","Button",true,false).any(func(b):return b.text.contains("把副联交给")),"second recipient")
    await key(KEY_ESCAPE)
    await key(KEY_J)
    await click("回铃 · 邮政所")
    await shot("13-notes")
    check(game.page=="wire_notes","task sheet")
    await key(KEY_ESCAPE)
    game.queue_free()
    await tick(6)

func exercise_delivery(outcome:String) -> void:
    # A stale confirm button cannot bypass a cancelled offer. No ordinary
    # evidence collection method should be able to choose a destination.
    var person:String=game.active_witness
    game.lines.deliver(person,outcome)
    check(C.receipt(game.collected)=="" and not game.lines._add(outcome),"confirm required")
    var test_path:="user://wire-qa-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
    var previous:String=game.save_path
    game.save_path=test_path
    game.persistence_enabled=true
    var store=preload("res://scripts/save_store.gd").new(game.EVIDENCE.keys(),game.REQUIRED)
    check(game._save(),"fixture")
    var blocked:=ProjectSettings.globalize_path(test_path+".pending")
    check(DirAccess.make_dir_absolute(blocked)==OK,"obstruct staging file")
    await click("把副联交给")
    await click("确定交给")
    check(not game.save_error.is_empty() and C.receipt(game.collected)=="","failed handover rolled back")
    check(not game.world.has_node("LeftReceipt"),"no physical receipt on write failure")
    check(not store.load_record(test_path).data.found.has(outcome),"old save unchanged")
    check(DirAccess.remove_absolute(blocked)==OK,"restore write access")
    await click("重新确认")
    check(game.page=="wire_offer" and C.receipt(game.collected)=="","retry still needs confirmation")
    await click("确定交给")
    check(game.save_error.is_empty() and store.load_record(test_path).data.found.has(outcome),"retry persists")
    check(not store.load_record(test_path+".previous").data.found.has(outcome),"pre-choice backup")
    game.persistence_enabled=false
    game.save_path=previous
    for suffix in ["",".previous"]:
        check(DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path+suffix))==OK,"remove isolated file")

func run() -> void:
    render=DisplayServer.get_name()!="headless"
    snapshots=render and OS.get_cmdline_user_args().has("--snapshots")
    if snapshots:RenderingServer.set_render_loop_enabled(false)
    if render:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
    for compact in [false,true]:
        small=compact
        root.size=Vector2i(640,360) if small else Vector2i(1280,720)
        await tick()
        await session()
    if not failed:
        print("CALLBACK_OK: ",checks," checks; ",captures," captures; both handovers and broken attempts")
    if snapshots:RenderingServer.set_render_loop_enabled(true)
    quit(1 if failed else 0)
