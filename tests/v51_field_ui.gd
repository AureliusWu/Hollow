extends SceneTree
## Focus, data binding and navigation via normal key events. Not a framebuffer capture.
const Main := preload("res://scenes/main.tscn")
const Notes := preload("res://scripts/case/opening_notes.gd")
const Map := preload("res://scripts/ui/town_map.gd")
const Options := preload("res://scripts/options/player_options.gd")
var count := 0
var failures := 0
func _initialize() -> void: call_deferred("run")
func check(ok: bool, text:String) -> void:
    count += 1
    if not ok:
        failures += 1
        push_error("V51_UI_FAIL "+text)
func settle() -> void:
    for i in 5: await process_frame
func key(k:Key) -> void:
    for down in [true,false]:
        var e:=InputEventKey.new()
        e.keycode=k
        e.pressed=down
        Input.parse_input_event(e)
        await process_frame
    await settle()
func run() -> void:
    var game=Main.instantiate()
    game.persistence_enabled=false
    root.add_child(game)
    await settle()
    game._close_modal()
    for display in [Vector2i(640,360),Vector2i(1280,720),Vector2i(1920,1080)]:
        root.size=display
        await settle()
        game.options.values.volume=0
        game.options.values.text=2 if display.x==640 else 0
        for seen in [{},{"poster":true},{"ledger":true},{"poster":true,"ledger":true}]:
            game.collected=seen.duplicate()
            await key(KEY_J)
            var slip=game.modal.find_child("FieldSlip",true,false)
            check(slip!=null,"Ctrl present "+str(display)+str(seen))
            if slip==null: continue
            var expected:=Notes.page(seen,false)
            for field in ["Source","Fact","Question"]:
                var label=slip.find_child("Slip"+field,true,false)
                var label_text=expected[field.to_lower()]
                check(label!=null and str(label.text).ends_with(label_text),field+" data binding "+str(seen))
                check(label!=null and label.size.x<=game.folio.scroll.size.x+1 and label.size.y>0,field+" narrow fit")
            check(game.collected==seen,"no evidence granted by opening J")
            await key(KEY_J)
        game.collected={}
        await key(KEY_M)
        var chart=game.modal_stack.get_child(0)
        check(chart is Map and chart.has_focus(),"map opens keyboard-ready "+str(display))
        var old_key:String=chart.key_mark
        await key(KEY_RIGHT)
        check(chart.key_mark!=old_key and game.map_pin.is_empty(),"arrow previews only")
        await key(KEY_LEFT)
        check(chart.key_mark==old_key,"arrow restores selection")
        await key(KEY_TAB)
        check(not chart.has_focus() and game.page=="map","Tab exits chart without trapping focus")
        chart.grab_focus()
        await key(KEY_RIGHT)
        var selected:String=chart.key_mark
        await key(KEY_ENTER)
        check(not game.modal.visible and game.map_pin.get("key")==selected,"Enter sets only selected map pin")
        check(game.collected.is_empty(),"map selection does not give evidence")
        game._track_location("phone_whisper")
        await key(KEY_M)
        var phone_chart=game.modal_stack.get_child(0)
        check(phone_chart.key_mark=="phone_whisper","street pin remains selected after reopening")
        await key(KEY_M)
        game._track_location("")
        if game.modal.visible: game._close_modal()
        game._options()
        await settle()
        var groups:Array=game.modal.find_children("RegisterHeading*","Label",true,false)
        check(groups.size()==3,"shared settings section count")
        for id in Options.DEFAULTS:
            check(game.modal.find_child("Option_"+id,true,false)!=null,"settings row "+str(id))
        check(root.gui_get_focus_owner()!=null and root.gui_get_focus_owner().name=="Option_window","default row focus")
        await key(KEY_TAB)
        check(root.gui_get_focus_owner()!=null and root.gui_get_focus_owner().name=="Option_quality","Tab to quality")
        var old:int=game.options.values.quality
        await key(KEY_RIGHT)
        check(game.options.values.quality==posmod(old+1,Options.VALUES.quality.size()),"right changes setting")
        await key(KEY_LEFT)
        check(game.options.values.quality==old,"left restores setting")
        game._close_modal()
    game.queue_free()
    await settle()
    print("V51_FIELD_UI: %d checks, %d failures. 640x360/1280x720/1920x1080; headless UI." % [count,failures])
    quit(1 if failures else 0)
