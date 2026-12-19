extends Control
## Both prints are always shown uncropped. The loupe samples the full-resolution
## source, not the already-downscaled framebuffer. Keyboard and mouse share picks.
const Roll = preload("res://scripts/darkroom/roll.gd")
const Ink = preload("res://scripts/ui/ink.gd")
const Enlarger = preload("res://scripts/darkroom/enlarger.gd")
signal picked
var selected := [-1,-1]
var frames: Array[Rect2] = [Rect2(),Rect2()]
var loupe := Vector2.ZERO
var current := -1
var cursor := 0
var keyboard := false
var archived := {}
var locked := false

func setup(found: Dictionary, read_only := false) -> void:
    name = "Lightbox"
    archived = found
    locked = read_only
    mouse_filter = Control.MOUSE_FILTER_PASS
    mouse_default_cursor_shape = Control.CURSOR_CROSS
    focus_mode = Control.FOCUS_ALL
    mouse_exited.connect(_leave)
    focus_exited.connect(_leave)
    focus_entered.connect(_focus)
    resized.connect(_layout)
    get_viewport().size_changed.connect(_fit)
    _fit()

func _fit() -> void:
    var h := get_viewport_rect().size.y
    custom_minimum_size.y = clampf(h-345.0,178.0,348.0)
    _layout()

func _layout() -> void:
    if size.x < 100:
        return
    var margin := 13.0 if size.y < 250 else 22.0
    var width := minf(size.x*0.5-margin*1.6,(size.y-margin*2.6)*1.5)
    var h := width/1.50
    if width < 0.0:
        return
    for i in 2:
        frames[i] = Rect2(Vector2((size.x*0.5-width)*0.5+i*size.x*0.5,(size.y-h)*0.5-margin*0.34),Vector2(width,h))
    queue_redraw()

func _leave() -> void:
    current = -1
    queue_redraw()

func _focus() -> void:
    if current < 0:
        cursor = 0
        keyboard = true
        _aim()

func _aim() -> void:
    current = cursor / 4
    var point: Vector2 = Roll.DETAILS[current][cursor%4][1]
    loupe = frames[current].position + frames[current].size * point
    queue_redraw()

func inspect_at(where: Vector2) -> void:
    current = -1
    for i in 2:
        if frames[i].has_point(where):
            current = i
            loupe = where
            break
    queue_redraw()

func _nearest() -> int:
    if current == -1:
        return -1
    var local := (loupe-frames[current].position)/frames[current].size
    var nearest := -1
    var radius := 0.105 if size.y < 250 else 0.079
    for i in 4:
        var p: Vector2 = Roll.DETAILS[current][i][1]
        var distance := ((local-p)*Vector2(1.0,0.80)).length()
        if distance < radius:
            nearest = i
            radius = distance
    return nearest

func _sample() -> void:
    if current == -1 or locked:
        return
    var item := _nearest()
    selected[current] = item if selected[current] != item else -1
    if item >= 0:
        cursor = current*4+item
    picked.emit()
    queue_redraw()

func _gui_input(event: InputEvent) -> void:
    if event is InputEventMouseMotion:
        keyboard = false
        inspect_at(event.position)
    if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
        keyboard = false
        inspect_at(event.position)
        _sample()
        accept_event()
    if event is InputEventKey and event.pressed and not event.echo:
        match event.keycode:
            KEY_DOWN,KEY_RIGHT,KEY_UP,KEY_LEFT:
                cursor = posmod(cursor+(1 if event.keycode in [KEY_RIGHT,KEY_DOWN] else -1),8)
                keyboard = true
                _aim()
                accept_event()
            KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:
                _aim()
                _sample()
                accept_event()

func describe() -> String:
    var words: Array[String] = []
    for i in 2:
        var chosen: int = selected[i]
        if chosen != -1:
            words.append(str(Roll.DETAILS[i][chosen][3]))
    return "  ".join(words) if words.size() else "移动放大镜，在两张相纸上各取一处能互相印证的细节。"

func _draw() -> void:
    if frames[0].size.x <= 0:
        return
    draw_rect(Rect2(Vector2.ZERO,size),Color("4a6764"))
    draw_rect(Rect2(Vector2.ONE*3,size-Vector2.ONE*6),Color("a2c5bd"))
    for i in 2:
        var rect := frames[i]
        var rim := 7.0 if size.y < 250 else 10.0
        var mat := rect.grow_individual(rim,rim,rim,2.65*rim)
        draw_rect(Rect2(mat.position+Vector2(2,3),mat.size), Color("36484a98"))
        draw_rect(mat,Color("efe3ca"))
        draw_texture_rect(Enlarger.SHOTS[i],rect,false)
        var choice: int = selected[i]
        var tag: String = Roll.NUMBERS[i] + "     " + ("未取样" if choice == -1 else str(Roll.DETAILS[i][choice][2]))
        draw_string(Ink.BODY,Vector2(rect.position.x,rect.end.y+rim*2.0),tag,0,-1,13 if rim < 9 else 15,Ink.CARBON)
        if choice != -1:
            var point: Vector2 = rect.position + rect.size * Roll.DETAILS[i][choice][1]
            draw_arc(point,15,0,TAU,36,Color("111311"),4.5,true)
            draw_arc(point,15,0,TAU,36,Ink.GOLD,2.3,true)
        for k in 4:
            var feature: Array = Roll.DETAILS[i][k]
            if archived.has(str(feature[0])+"_link"):
                var point: Vector2 = rect.position + rect.size*feature[1]
                draw_arc(point,18,0,TAU,40,Ink.CYAN,1.4,true)
    if current == -1:
        return
    var frame := frames[current]
    var radius := minf(74.0,size.y*0.248)
    var focus := (loupe-frame.position)/frame.size
    var spot := loupe.clamp(frame.position+Vector2.ONE*radius,frame.end-Vector2.ONE*radius)
    var ratio := Vector2.ONE*radius/(frame.size*2.42)
    var uv := focus.clamp(ratio,Vector2.ONE-ratio)
    var ink: Color = Ink.GOLD if _nearest() >= 0 else Color("acbbb1")
    draw_line(spot+Vector2(0.48,0.55)*radius,spot+Vector2(0.91,1.03)*radius,Ink.CARBON,11.0,true)
    draw_circle(spot,radius+4,Ink.CARBON,true,-1,true)
    var corners := PackedVector2Array()
    var tex := PackedVector2Array()
    for i in 60:
        var ray := Vector2.RIGHT.rotated(TAU*i/60.0)
        corners.append(spot+ray*radius)
        tex.append(uv+ray*ratio)
    draw_polygon(corners,PackedColorArray([Color.WHITE]),tex,Enlarger.SHOTS[current])
    draw_arc(spot,radius,0,TAU,64,ink,2.0,true)
    var reticle := spot+(focus-uv)*frame.size*2.42
    draw_arc(reticle,6.0,0,TAU,24,ink,1.6,true)
    if keyboard or _nearest() >= 0:
        var item := _nearest()
        if item >= 0:
            var word: String = Roll.DETAILS[current][item][2]
            var anchor := Vector2(spot.x,clampf(spot.y+radius+7,23,size.y-16))
            draw_rect(Rect2(anchor-Vector2(58,16),Vector2(116,29)),Ink.CARBON)
            draw_string(Ink.BODY,anchor+Vector2(-57,4),word,HORIZONTAL_ALIGNMENT_CENTER,114,14,Ink.PAPER)
