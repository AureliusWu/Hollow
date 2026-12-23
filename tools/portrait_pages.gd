extends SceneTree
## Photograph the optional, explicitly requested journal sketches. Keep this
## separate from the twelve uninterrupted, in-room captures in continuity.gd.
const OUT:="res://build/sketches"
var game: Node3D
var checks:=0
var failed:=false

func _initialize() -> void:
    run.call_deferred()

func check(ok:bool,why:String) -> void:
    checks+=1
    if not ok:
        failed=true
        push_error("SKETCHES_FAILED: "+why)

func settle() -> void:
    for i in 8:await process_frame

func button(words:String) -> Button:
    for child:Button in game.modal_stack.find_children("*","Button",true,false):
        if child.is_visible_in_tree() and child.text.contains(words):return child
    return null

func press(words:String) -> void:
    var pick:=button(words)
    check(pick!=null,"not found "+words)
    if pick==null:return
    pick.grab_focus()
    await settle()
    pick.pressed.emit()
    await settle()

func run() -> void:
    if DisplayServer.get_name()=="headless":
        quit(1)
        return
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
    game=load("res://scenes/main.tscn").instantiate()
    game.persistence_enabled=false
    game.options.apply_to_window(root)
    root.add_child(game)
    game._close_modal()
    game.player.set_physics_process(false)
    game.player.set_process_unhandled_input(false)
    root.size=Vector2i(1280,720)
    game._journal()
    await settle()
    check(not button("人物档案"),"locked before hearing testimony")
    game._close_modal()
    for area in ["radio","shop"]:
        game._go_to(area)
        var person:="npc_"+str(area)
        game._interview(person)
        game._interview_topic(person,"tape" if area=="radio" else "ledger")
        await settle()
        check(not game.folio.canvas.visible,"unexpected field illustration")
        game._close_modal()
        game._journal()
        await settle()
        await press("人物档案")
        check((button("吴婶")!=null)==(area=="shop") and button("陈站长")!=null,"only known witnesses")
        await press("陈站长" if area=="radio" else "吴婶")
        check(game.folio.canvas.visible and not game.conversation_stage.active,"separate journal sketch")
        for size in [Vector2i(1280,720),Vector2i(640,360)]:
            root.size=size
            await settle()
            await RenderingServer.frame_post_draw
            var frame:=root.get_texture().get_image()
            var path:=OUT+"/%s-%d.png"%[area,size.x]
            check(frame!=null and frame.save_png(path)==OK,"image "+path)
            check(Rect2(Vector2.ZERO,Vector2(size)).encloses(game.modal.get_global_rect()),"panel fit "+path)
            check(button("返回人物档案")!=null,"no back button")
        root.size=Vector2i(1280,720)
        await press("返回人物档案")
        check(not game.folio.canvas.visible,"sketch stays visible")
        await press("返回时间线")
        game._close_modal()
    game.queue_free()
    await settle()
    if not failed:print("SKETCHES_OK: ",checks," checks, 4 views")
    quit(1 if failed else 0)
