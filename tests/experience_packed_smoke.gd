extends SceneTree
## Run by --main-pack and --script with an empty separate APPDATA and output directory.
var errors:=0
var checks:=0
func _initialize()->void: _run.call_deferred()
func check(v:bool, s:String)->void:
    checks+=1
    if not v: errors+=1; push_error("EXPERIENCE_PACK: "+s)
func _run()->void:
    var cli:=OS.get_cmdline_user_args()
    if cli.size()!=2 or cli[0]!="--capture-here":
        push_error("Requires -- --capture-here <isolated QA directory>")
        quit(2); return
    var output:=cli[1]
    if DisplayServer.get_name()=="headless" or not DirAccess.dir_exists_absolute(output):
        quit(2); return
    root.size=Vector2i(1280,720)
    var background:=load("res://scenes/title.tscn") as PackedScene
    check(background!=null,"title scene present")
    var title:=background.instantiate()
    title.set("preview",true)
    root.add_child(title)
    for n in 8: await process_frame
    await RenderingServer.frame_post_draw
    var frame:=root.get_texture().get_image()
    check(frame!=null and frame.get_size()==Vector2i(1280,720),"1280 title framebuffer")
    check(frame.save_png(output.path_join("pack-title.png"))==OK,"actual packed title screenshot")
    for path in ["res://scripts/case/investigation_brief.gd","res://scripts/sets/seat.gd",
        "res://scripts/sets/street_wayfinding.gd","res://scripts/sets/period_props.gd",
        "res://assets/surfaces/hs_handmended_canvas_albedo.webp","res://scenes/main.tscn",
        "res://scenes/second_bell.tscn","res://scripts/ui/archive_mark.gd","res://scripts/ui/minimap.gd"]:
        check(ResourceLoader.exists(path) and load(path)!=null,"load "+path)
    print("EXPERIENCE_PACK_TITLE %d checks, %d errors, renderer %s GPU %s"%[checks,errors,RenderingServer.get_current_rendering_method(),RenderingServer.get_video_adapter_name()])
    quit(0 if errors==0 else 1)
