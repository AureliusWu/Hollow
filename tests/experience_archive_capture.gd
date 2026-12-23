extends SceneTree
## Capture the real title and evidence page (not a concept render or fake evidence).
const OUT := "res://build/experience-ui/"
var failures := 0

func _initialize() -> void:
    run.call_deferred()

func check(ok: bool, desc: String) -> void:
    if not ok:
        failures += 1
        push_error(desc)

func snap(file: String) -> void:
    for i in 5:
        await process_frame
    await RenderingServer.frame_post_draw
    var im := root.get_texture().get_image()
    check(im != null and not im.is_empty() and im.get_size()==Vector2i(1280,720),"bad framebuffer "+file)
    if im != null and not im.is_empty():
        check(im.save_png(OUT+file)==OK,"cannot write "+file)

func run() -> void:
    if DisplayServer.get_name()=="headless":
        print("ARCHIVE_UI_CAPTURES_SKIPPED: headless has no framebuffer")
        quit(0)
        return
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
    var title = load("res://scenes/title.tscn").instantiate()
    title.preview = true
    root.add_child(title)
    root.size = Vector2i(1280,720)
    root.warp_mouse(Vector2(900,100))
    await snap("01-title.png")
    var ticket: Control = title.menu.get_node("ArchiveDocket")
    check(ticket.get_global_rect().end.y <= title.title_text.get_global_rect().position.y,"title docket overlaps lettering")
    title.busy = true
    root.remove_child(title)
    title.queue_free()
    await process_frame
    var game = load("res://scenes/main.tscn").instantiate()
    game.persistence_enabled = false
    root.add_child(game)
    game.player.set_process_unhandled_input(false)
    game._close_modal()
    game._investigate("poster")
    root.size = Vector2i(1280,720)
    await snap("02-poster.png")
    check(game.folio.header_code.text.contains("原件夹"),"catalog pointer lost after layout")
    check(game.archive.current=="poster" and game.archive.print_view.visible,"no real poster")
    var docket := game.folio.stack.get_node("ArchiveDocket") as Control
    var field := docket.find_child("FieldValue",true,false) as Label
    check(docket.get_global_rect().size.x>150 and field.text.contains("21:10"),"source/time hidden")
    check(docket.get_global_rect().encloses(field.get_global_rect()),"source exceeds docket width")
    print("ARCHIVE_UI_SCREENSHOTS: ",RenderingServer.get_current_rendering_method()," / ",RenderingServer.get_video_adapter_name()," / 1280x720 / ",failures," failures")
    quit(1 if failures else 0)
