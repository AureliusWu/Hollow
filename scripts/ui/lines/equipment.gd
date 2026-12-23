extends Control
## The operator faceplate. Wires and validation live in the circuit model.
const Ink = preload("res://scripts/ui/ink.gd")
const Relay = preload("res://scripts/sound/relay.gd")
const C = preload("res://scripts/lines/circuit.gd")
const ENAMEL = preload("res://assets/surfaces/hs_enamel_albedo.webp")
const PAPER := Color("e8cca0")
const INK := Color("2c332b")
const DARK := Color("0d2324")
const BLACK := Color("071819")
const BRASS := Color("c79152")
const COPPER := Color("81512e")
const JADE := Color("204044")
const RED := Color("9c4235")
const AMBER := Color("ffcc76")
signal action(code: String,index: int)
var still := false
var contrast := false
var tiny := false
var point := 18
var cursor := 0
var hover := -1
var keys: Array[Rect2]=[]
var running_time := -1.
var sequence: Array = []
var lit := -1

func setup(options) -> void:
    focus_mode=Control.FOCUS_ALL
    mouse_filter=Control.MOUSE_FILTER_STOP
    size_flags_horizontal=Control.SIZE_EXPAND_FILL
    point=options.body_size()
    still=options.values.motion==1
    contrast=options.values.contrast==1
    resized.connect(_fit)
    mouse_exited.connect(func():
        hover=-1
        queue_redraw()
    )
    focus_entered.connect(queue_redraw)
    focus_exited.connect(queue_redraw)
    set_process(false)
    _fit()

func _ready() -> void:
    _fit()

func _fit() -> void:
    if not is_inside_tree():return
    tiny=get_viewport_rect().size.y<535 or get_viewport_rect().size.x<762
    custom_minimum_size.y=height_for_mode()
    _layout()
    queue_redraw()

func height_for_mode() -> float:
    return 204 if tiny else 326

func _layout() -> void:
    keys.clear()

func at(pos: Vector2) -> int:
    for i in keys.size():
        if keys[i].has_point(pos):
            return i
    return -1

func play(bits: Array) -> void:
    sequence=bits.duplicate()
    running_time=0. if not still else -1.
    lit=-1
    set_process(not still and not bits.is_empty())
    queue_redraw()

func _process(delta: float) -> void:
    running_time+=delta
    var old := lit
    var t := running_time
    lit=-1
    for i in sequence.size():
        var duration := Relay.LONG if sequence[i] else Relay.SHORT
        if t>=0. and t<=duration:
            lit=i
            break
        t-=duration+Relay.GAP
    if lit<0 and t>.18:
        set_process(false)
    if lit!=old:
        queue_redraw()

func lettering(words: String, box: Rect2, px: int, tint: Color, left := false, serif := false) -> void:
    var face := Ink.TITLE if serif else Ink.BODY
    var start := Vector2(box.position.x,box.get_center().y + (face.get_ascent(px)-face.get_descent(px))*.5)
    draw_string(face,start.round(),words,HORIZONTAL_ALIGNMENT_LEFT if left else HORIZONTAL_ALIGNMENT_CENTER,box.size.x,px,tint)

func round_plate(box: Rect2, fill: Color, border: Color, edge := 1, radius := 4) -> void:
    draw_style_box(Ink.box(fill,border,edge,radius),box)

func plate() -> void:
    var outer := Rect2(Vector2.ZERO,size)
    round_plate(outer,Color("422f21"),Color("815837"),2,6)
    round_plate(outer.grow(-6),JADE,Color("998061"),1,5)
    draw_texture_rect(ENAMEL,outer.grow(-8),false,Color(1,1,1,.055 if contrast else .128))
    if has_focus():
        draw_rect(outer.grow(-2),Ink.GOLD,false,1.5)
    for x in [17.,size.x-17.]:
        for y in [17.,size.y-17.]:
            var p := Vector2(x,y)
            draw_circle(p,6.,COPPER,true,-1,true)
            draw_circle(p,4.,BRASS,true,-1,true)
            draw_line(p+Vector2(-2,2),p+Vector2(2,-2),DARK,1.25,true)

func cap(key: int,title: String,hot: bool,main := false) -> void:
    var box := keys[key]
    var base := Color("8e4936") if main else Color("152b2d")
    if hot:base=base.lightened(.11)
    round_plate(Rect2(box.position+Vector2(0,3),box.size),BLACK,BLACK)
    round_plate(box,base,AMBER if hot else (BRASS if main else Color("7b9287")),2 if hot else 1)
    lettering(title,box,mini(point,17 if tiny else 21),Color.WHITE if hot or contrast else Ink.PAPER)

func _hovering(pos: Vector2) -> void:
    var id := at(pos)
    if id!=hover:
        hover=id
        mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND if hover!=-1 else Control.CURSOR_ARROW
        queue_redraw()

func _mouse_click(index: int) -> void:
    if index<0:return
    cursor=index
    grab_focus()
    activate(cursor)
    queue_redraw()

func activate(_index: int) -> void:
    pass

func _gui_input(event: InputEvent) -> void:
    if event is InputEventMouseMotion:
        _hovering(event.position)
    if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
        _mouse_click(at(event.position))
        accept_event()
    if event is InputEventKey and event.pressed and not event.echo:
        match event.keycode:
            KEY_LEFT,KEY_UP: cursor=posmod(cursor-1,keys.size())
            KEY_RIGHT,KEY_DOWN: cursor=posmod(cursor+1,keys.size())
            KEY_ENTER,KEY_KP_ENTER,KEY_SPACE: activate(cursor)
            _:return
        accept_event()
        queue_redraw()
