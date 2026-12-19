extends Control
## Enlarger face and two-sided carrier. Parent handles the case progression.
const Roll = preload("res://scripts/darkroom/roll.gd")
const Ink = preload("res://scripts/ui/ink.gd")
const SHOTS = [preload("res://assets/paintings/quay.png"),preload("res://assets/paintings/threshold.png")]
const FILM = preload("res://assets/shaders/print.gdshader")
const AMBER := Color("ffc073")
const FRAME := Color("261b13")
const BG := Color("080f11")
signal turned
signal adjusted(seconds: int)
var index := 0
var seconds := 2
var emulsion_down := false
var still := false
var exposed := false
var slider := Rect2()
var carrier := Rect2()
var paper: TextureRect
var film: ShaderMaterial
var printing: Tween

func setup(number: int, reduced: bool) -> void:
    index = number
    still = reduced
    name = "Enlarger"
    focus_mode = Control.FOCUS_NONE
    mouse_filter = Control.MOUSE_FILTER_PASS
    film = ShaderMaterial.new()
    film.shader = FILM
    paper = TextureRect.new()
    paper.texture = SHOTS[index]
    paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
    paper.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    paper.stretch_mode = TextureRect.STRETCH_SCALE
    paper.material = film
    add_child(paper)
    _fit()
    get_viewport().size_changed.connect(_fit)
    resized.connect(_place)
    preview()

func _fit() -> void:
    custom_minimum_size.y = clampf(get_viewport_rect().size.y-399,142,364)
    _place()

func _place() -> void:
    var w := minf(size.x*0.625-24,(size.y-50)*1.5)
    if w < 1:
        return
    var h := w/1.5
    var mid := Vector2(size.x*0.322, size.y*0.5)
    var square := Vector2(w,h)
    paper.position = (mid-square*0.5).round()
    paper.size = square.round()
    carrier = Rect2(paper.position,paper.size).grow_individual(13,22,13,22)
    slider = Rect2(size.x*0.676,size.y*0.73,size.x*0.253,22)
    queue_redraw()

func preview() -> void:
    exposed = false
    if is_instance_valid(printing):
        printing.kill()
    film.set_shader_parameter("reversed", not emulsion_down)
    film.set_shader_parameter("negative", true)
    film.set_shader_parameter("emergence", 0.0)
    queue_redraw()

func turn() -> void:
    emulsion_down = not emulsion_down
    preview()
    turned.emit()

func move(delta: int) -> void:
    seconds = clampi(seconds+delta,1,9)
    preview()
    adjusted.emit(seconds)

func expose() -> String:
    exposed = true
    var feedback := Roll.exposure_feedback(index,seconds,emulsion_down)
    film.set_shader_parameter("negative", false)
    film.set_shader_parameter("error",float(seconds-Roll.TIMES[index]))
    if is_instance_valid(printing):
        printing.kill()
    if still:
        film.set_shader_parameter("emergence",1.0)
    else:
        printing = create_tween()
        printing.tween_method(func(d: float): film.set_shader_parameter("emergence",d),0.12,1.0,0.92)
    queue_redraw()
    return feedback

func _gui_input(event: InputEvent) -> void:
    if event is InputEventMouseMotion:
        mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if carrier.has_point(event.position) or slider.grow(13).has_point(event.position) else Control.CURSOR_ARROW
    if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
        if carrier.has_point(event.position):
            turn()
            accept_event()
        elif slider.grow(13).has_point(event.position):
            move(1+roundi((event.position.x-slider.position.x)/slider.size.x*8)-seconds)
            accept_event()

func _draw() -> void:
    if not is_instance_valid(paper) or carrier.size.x == 0:
        return
    var tiny := size.y < 223
    var h := size.y
    var x := size.x*0.659
    draw_rect(Rect2(Vector2.ZERO,size),BG)
    draw_rect(Rect2(0,0,size.x*0.64,h),Color("341615"))
    draw_rect(carrier,FRAME)
    draw_rect(carrier,Color("95603b"),false,1.0)
    var holes := maxi(8,int(carrier.size.x/21.0))
    for i in holes:
        for y in [carrier.position.y+7,carrier.end.y-13]:
            var px := carrier.position.x+(i+0.5)*carrier.size.x/holes
            if y < carrier.position.y+19 and px < carrier.position.x+83:
                continue
            draw_rect(Rect2(px-3.5,y,7,7),Color("b58458"))
    var edge := carrier.position + Vector2(11,16)
    draw_set_transform(edge+Vector2(0 if emulsion_down else 63,0),0,Vector2(1.0 if emulsion_down else -1.0,1))
    draw_string(Ink.BODY,Vector2.ZERO,"HS   "+Roll.NUMBERS[index],0,-1,14,AMBER)
    draw_set_transform(Vector2.ZERO)
    var font := 14 if tiny else 17
    draw_string(Ink.TITLE,Vector2(x,h*0.16), "底片    " + Roll.NUMBERS[index],0,-1,font,AMBER)
    draw_string(Ink.BODY,Vector2(x,h*0.30),"相纸  /  试印" if exposed else "暗红灯  /  底片",0,-1,font,Ink.MUTED)
    var baseline := Vector2(x,h*0.58)
    draw_string(Ink.TITLE,baseline,"0%d" % seconds,0,-1,32 if tiny else 62,Ink.PAPER)
    draw_string(Ink.BODY,baseline+Vector2(52 if tiny else 96,0),"秒",0,-1,font,AMBER)
    for i in 9:
        var px := slider.position.x + i*slider.size.x/8.0
        var selected := (i+1) == seconds
        var color := AMBER if selected else Ink.MUTED
        draw_line(Vector2(px,slider.position.y-(9 if selected else 2)), Vector2(px,slider.position.y+7),color,4 if selected else 1)
        draw_string(Ink.BODY,Vector2(px-4,slider.position.y+25),str(i+1),0,-1,13,color)
    if not tiny:
        draw_string(Ink.BODY,Vector2(x,h-14),"点底片翻面     点刻度定时",0,-1,14,Ink.MUTED)
