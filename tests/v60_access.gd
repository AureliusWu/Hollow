extends SceneTree
## Real viewport, keyboard-only arrival. Keep in a disposable APPDATA tree.
## No warps, recorded discoveries, mouse events, or direct menu callbacks.
var game
var failures:=0
var checks:=0

func _initialize() -> void:
    call_deferred("run")

func expect(value: bool, why: String) -> void:
    checks+=1
    if not value:
        failures+=1
        push_error("ACCESS "+why+" page="+str(game.page)+" position="+str(game.player.global_position))

func tick(n:=1) -> void:
    for j in n: await process_frame

func key(code: Key, shift:=false, count:=2) -> void:
    for pressed in [true,false]:
        var event:=InputEventKey.new()
        event.keycode=code
        event.physical_keycode=code
        event.shift_pressed=shift
        event.pressed=pressed
        Input.parse_input_event(event)
        await process_frame
    await tick(count)

func select_button(prefix: String) -> bool:
    for i in 60:
        var focused:=root.gui_get_focus_owner()
        if focused is Button and focused.text.begins_with(prefix):
            await tick(4)
            var r:=focused.get_global_rect()
            var box: Rect2=game.folio.scroll.get_global_rect()
            expect(box.grow(3.).encloses(r),"control visible "+prefix+" "+str(r)+" in "+str(box))
            await key(KEY_ENTER,false,6)
            return true
        await key(KEY_TAB)
    expect(false,"Tab cannot reach "+prefix)
    return false

func run() -> void:
    if DisplayServer.get_name()=="headless":
        push_error("This route needs a window and rendering driver")
        quit(2)
        return
    game=load("res://scenes/main.tscn").instantiate()
    game.save_path="user://qa/accessible-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
    root.add_child(game)
    game.options.values.merge({"text":1,"contrast":1,"motion":1,"quality":0,"ambient":0,"music":0,"effects":0,"volume":0},true)
    game.options.apply_to_player(game.player,game.eye)
    await tick(10)
    await key(KEY_ESCAPE)
    await key(KEY_F3)
    expect(game.player.step_mode,"toggle stepped movement")
    for i in 4: await key(KEY_W,true,27)
    expect(absf(game.player.global_position.z-9.)<.18,"four long steps")
    await key(KEY_RIGHT)
    await key(KEY_RIGHT)
    for i in 4: await key(KEY_W,true,27)
    for i in 2: await key(KEY_W,false,13)
    await key(KEY_LEFT)
    await key(KEY_LEFT)
    await key(KEY_DOWN)
    await key(KEY_HOME)
    expect(absf(game.eye.rotation.x)<.001,"level camera")
    expect(game.focus_id=="bike.loan","south wall on approach")
    await key(KEY_E)
    expect(game.page=="street_original","opened with E")
    if failures: quit(1); return
    await key(KEY_F)
    await key(KEY_Z)
    var state=game.neighbors.file
    expect(state.facts.size()==1 and state.zoomed.has("bike.loan") and state.details.has("bike.loan"),"read flip zoom")
    var here: Vector3=game.player.global_position
    var old: float=game.player.rotation.y
    await key(KEY_RIGHT)
    await key(KEY_W,true,29)
    var sheet=game.neighbors.notes.surface
    var edge: Vector2=sheet.pan_limits()
    expect(edge.length()>0.,"zoomed paper is larger than its frame")
    for k in [KEY_W,KEY_W,KEY_A,KEY_A]:
        await key(k)
    expect(sheet.pan.is_equal_approx(-edge),"top left of enlarged paper")
    for i in 4:
        await key(KEY_S)
        await key(KEY_D)
    expect(sheet.pan.is_equal_approx(edge),"bottom right of enlarged paper")
    await key(KEY_Z)
    expect(sheet.pan==Vector2.ZERO,"centred on return to full page")
    await key(KEY_Z)
    expect(sheet.pan.is_equal_approx(edge),"restore the enlarged corner")
    await key(KEY_F)
    expect(not sheet.back and sheet.pan==Vector2.ZERO,"first view of front independent of back")
    await key(KEY_W)
    await key(KEY_A)
    var note: Vector2=sheet.pan
    expect(note.length()>0.,"different position on the front")
    await key(KEY_F)
    expect(sheet.back and sheet.pan.is_equal_approx(edge),"own position on each face")
    await key(KEY_F)
    expect(sheet.pan.distance_to(note)<.016,"front position after two flips")
    for k in [KEY_A,KEY_A,KEY_W,KEY_W]: await key(k)
    await key(KEY_ESCAPE,false,6)
    expect(not game.modal.visible and game.focus_id=="bike.loan","back at the cabinet after viewing a sheet")
    var disk=game.SaveStore.new(game.EVIDENCE.keys(),game.REQUIRED).load_record(game.save_path)
    expect(disk.data.street_file.bookmarks.size()==2 and game.save_error=="","same two bookmarks on disk")
    await key(KEY_E,false,6)
    sheet=game.neighbors.notes.surface
    expect(sheet.zoom and not sheet.back and sheet.pan.is_equal_approx(-edge),"reopen at the front corner")
    await key(KEY_F)
    expect(sheet.pan.is_equal_approx(edge),"back corner persists across exit")
    expect(here.distance_to(game.player.global_position)<.01 and is_equal_approx(old,game.player.rotation.y),"paused walking and look")
    # Exercise the ordinary focus notification path without writing user settings.
    game.normal_session=true
    game.notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
    game.notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_IN)
    await tick(3)
    game.normal_session=false
    expect(game.page=="street_original" and state.facts.size()==1,"retained original across focus")
    await select_button("开始跟查")
    await key(KEY_H)
    expect(game.guidance_enabled and state.track=="bike","deliberate follow")
    await key(KEY_H)
    await key(KEY_J)
    await select_button("街坊手记")
    if game.page=="street_home": await select_button("一辆车")
    await select_button("换个办法核实")
    expect(game.page=="street_gap","missing evidence")
    await key(KEY_ESCAPE)
    expect(game.page=="street_case","back from gap")
    await key(KEY_ESCAPE)
    await select_button("收起手记")
    var earlier: int=state.facts.size()
    if "lane" not in state.seen: state.seen.append("lane")
    await key(KEY_M,false,6)
    var chart: Control=game.modal_stack.get_child(0)
    var clip: Rect2=game.folio.scroll.get_global_rect()
    expect(chart.has_focus() and clip.grow(1.).encloses(chart.get_global_rect()),"map on open %s in %s"%[chart.get_global_rect(),clip])
    await key(KEY_PAGEDOWN)
    expect(game.folio.scroll.scroll_vertical>0,"can read below map")
    await key(KEY_Q,false,4)
    expect(game.folio.scroll.scroll_vertical==0,"unfold returns to the chart")
    expect(chart.has_focus() and clip.grow(1.).encloses(chart.get_global_rect()),"lane on unfold")
    expect(game.page=="map" and game.modal_stack.get_child(0).expanded,"unfold east lane")
    await key(KEY_ESCAPE)
    expect(game.page=="map" and not game.modal_stack.get_child(0).expanded,"fold east lane")
    await key(KEY_P)
    expect(game.page=="street_pins","personal pins shortcut")
    await key(KEY_ESCAPE)
    await key(KEY_M)
    expect(not game.modal.visible and state.facts.size()==earlier,"no discovery by map")
    await key(KEY_W,true,8)
    await key(KEY_ESCAPE)
    await tick(4)
    expect(game.player.step_left==0.,"pause cancels step")
    await key(KEY_ESCAPE)
    var at: Vector3=game.player.global_position
    await tick(23)
    expect(at.distance_to(game.player.global_position)<.01,"no movement on resume")
    await key(KEY_F3)
    expect(not game.player.step_mode and game.collected.is_empty(),"normal controls, no main record")
    game.queue_free()
    await tick(4)
    print("V60_ACCESS ",root.size," checks=",checks," failures=",failures)
    quit(1 if failures else 0)
