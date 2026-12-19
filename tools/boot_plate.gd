extends SceneTree
## Render a static first frame while the real game initialises. No save, no
## input, and no dependency on the user's video settings or desktop contents.
const Ink=preload("res://scripts/ui/ink.gd")
const Desk=preload("res://scripts/title/desk.gd")
const LETTERS=preload("res://assets/paintings/hollow.png")
const FILM=preload("res://assets/shaders/film.gdshader")

func _initialize() -> void:
    _render.call_deferred()

func _render()->void:
    if DisplayServer.get_name()=="headless":
        push_error("Please use a graphics renderer.")
        quit(1)
        return
    root.content_scale_size=Vector2i.ZERO
    root.size=Vector2i(1920,1080)
    root.msaa_3d=Viewport.MSAA_4X
    var desk:=Desk.new()
    desk.still=true
    root.add_child(desk)
    var canvas:=CanvasLayer.new()
    root.add_child(canvas)
    var grain:=ColorRect.new()
    var film:=ShaderMaterial.new()
    film.shader=FILM
    film.set_shader_parameter("is_title",true)
    film.set_shader_parameter("still",true)
    grain.material=film
    grain.size=Vector2(1920,1080)
    canvas.add_child(grain)
    var logo:=TextureRect.new()
    logo.texture=LETTERS
    logo.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    logo.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    logo.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    logo.position=Vector2(111,307)
    logo.size=Vector2(491,196)
    canvas.add_child(logo)
    var line:=Ink.line(canvas,Ink.GOLD)
    line.position=Vector2(151,267)
    line.size=Vector2(47,2)
    Ink.label(canvas,"H O L L O W      /      2 0 0 3",22,Ink.GOLD).position=Vector2(219,252)
    Ink.label(canvas,"广 播 里 的 人",44,Ink.PAPER,true).position=Vector2(154,524)
    var divider:=Ink.line(canvas,Color("836c48"))
    divider.position=Vector2(152,671)
    divider.size=Vector2(392,2)
    Ink.label(canvas,"正在准备调查",30,Ink.PAPER,true).position=Vector2(152,716)
    Ink.label(canvas,"首次启动需要一些时间，请稍候。",24,Ink.MUTED).position=Vector2(152,787)
    for i in 9:
        await process_frame
    desk.baseline=Vector3(-.64,-3.81,7.69)
    desk.aim=Vector3(.25,-.27,.06)
    desk._update_camera()
    for i in 8:
        await process_frame
    await RenderingServer.frame_post_draw
    var picture:=root.get_texture().get_image()
    var destination:="res://build/boot-frame.png"
    if picture==null or picture.get_size()!=Vector2i(1920,1080) or picture.save_png(destination)!=OK:
        push_error("Incomplete splash frame")
        quit(1)
        return
    print("BOOT_PLATE_OK: ",picture.get_size())
    desk.queue_free()
    canvas.queue_free()
    await process_frame
    quit()
