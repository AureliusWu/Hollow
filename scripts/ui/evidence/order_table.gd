extends Control
const Card = preload("res://scripts/ui/evidence/order_card.gd")
const Photo = preload("res://scripts/ui/evidence/snapshot.gd")
const Sources = preload("res://scripts/case/exhibits.gd")
const Ink = preload("res://scripts/ui/ink.gd")
signal place_requested(id: String, index: int)
var cards: Array[Button] = []
var targets: Array[Rect2] = []
var order := []
var hover := -1
var pressed_card := -1
var down_at := Vector2.ZERO
var ghost: TextureRect

func setup(text_scale: int) -> void:
    name = "Sequence"
    mouse_filter = Control.MOUSE_FILTER_PASS
    mouse_exited.connect(func(): _hover(-1))
    for id in Sources.SHUFFLED:
        var card := Card.new()
        card.setup(id,text_scale)
        card.pressed.connect(_toggle.bind(id))
        add_child(card)
        cards.append(card)
    resized.connect(_layout)
    get_viewport().size_changed.connect(_fit)
    get_window().focus_exited.connect(_cancel_drag)
    _fit()

func _cancel_drag() -> void:
    pressed_card = -1
    if is_instance_valid(ghost):
        ghost.queue_free()
        ghost = null
    _hover(-1)

func _fit() -> void:
    _cancel_drag()
    var small := get_viewport_rect().size.y < 515
    custom_minimum_size.y = 177.0 if small else clampf(get_viewport_rect().size.y-380.0,244,341)
    _layout()

func _layout() -> void:
    if size.x < 300 or cards.size() != 4:
        return
    targets.clear()
    var mini := size.y <= 210
    var spacing := 8.0 if mini else 14.0
    var width := floorf((size.x - spacing*5)*0.25)
    var footer := 45 if mini else 69
    for i in 4:
        var button := cards[i]
        var x := spacing+(width+spacing)*i
        button.position = Vector2(x,7)
        button.size = Vector2(width,size.y-footer-22)
        targets.append(Rect2(x,size.y-footer-4,width,footer-2))
    queue_redraw()

func _toggle(id: String) -> void:
    place_requested.emit(id,-1)

func refresh(sequence: Array) -> void:
    order = sequence
    for i in 4:
        cards[i].set("slot",order.find(Sources.SHUFFLED[i]))
        cards[i].queue_redraw()
    queue_redraw()

func _at(p: Vector2) -> int:
    for i in targets.size():
        if targets[i].has_point(p):
            return i
    return -1

func _hover(at: int) -> void:
    if at != hover:
        hover = at
        mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if hover >= 0 else Control.CURSOR_ARROW
        queue_redraw()

# Use the delivered viewport coordinates for the whole gesture. The global
# desktop cursor can still be centred after releasing first-person capture.
func _input(event: InputEvent) -> void:
    if not is_visible_in_tree() or not event is InputEventMouse:
        return
    var p: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
    if event is InputEventMouseMotion and pressed_card >= 0:
        if not is_instance_valid(ghost) and down_at.distance_to(p) > 9:
            ghost = TextureRect.new()
            ghost.texture = Photo.shot(Sources.SHUFFLED[pressed_card])
            ghost.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
            ghost.size = Vector2(87,87)
            ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
            ghost.modulate.a = 0.86
            ghost.z_index = 4
            add_child(ghost)
        if is_instance_valid(ghost):
            ghost.position = p - ghost.size * 0.5
            _hover(_at(p))
        get_viewport().set_input_as_handled()
    if event is not InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT:
        return
    if event.pressed:
        if not (get_parent().get_parent() as Control).get_global_rect().has_point(event.position):
            return
        for i in cards.size():
            if cards[i].get_rect().has_point(p):
                pressed_card = i
                down_at = p
                cards[i].grab_focus()
                get_viewport().set_input_as_handled()
                return
    elif pressed_card >= 0:
        var last := pressed_card
        _cancel_drag()
        get_viewport().set_input_as_handled()
        var where := _at(p)
        if where >= 0:
            place_requested.emit(Sources.SHUFFLED[last],where)
        elif cards[last].get_rect().has_point(p):
            _toggle(Sources.SHUFFLED[last])
        _hover(-1)

func _gui_input(event: InputEvent) -> void:
    if event is InputEventMouse:
        var target := _at(event.position)
        _hover(target)
        if target >= 0 and target < order.size() and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
            _toggle(order[target])
            accept_event()

func _draw() -> void:
    if targets.size() != 4:
        return
    var compact := size.y <= 210
    for i in 4:
        var rect := targets[i]
        var chosen := i < order.size()
        var tone := Ink.GOLD if hover == i or i == order.size() else Ink.LINE
        draw_rect(rect,Color("1d3636") if chosen else Color("0d1515"))
        draw_rect(rect,tone,false,1.4)
        draw_string(Ink.TITLE,rect.position+Vector2(9,rect.size.y*0.5+6),str(i+1),0,-1,16,Ink.GOLD)
        if chosen:
            var data: Array = Sources.ITEMS[order[i]]
            var y := 17 if compact else 28
            draw_string(Ink.TITLE,rect.position+Vector2(12,y),data[3],HORIZONTAL_ALIGNMENT_CENTER,rect.size.x-20,14 if compact else 17,Ink.PAPER)
            draw_string(Ink.BODY,rect.position+Vector2(12,y+19),data[2],HORIZONTAL_ALIGNMENT_CENTER,rect.size.x-20,12 if compact else 14,Ink.CYAN)
        else:
            draw_string(Ink.BODY,rect.position+Vector2(6,rect.size.y*0.5+6),"最早" if i==0 else ("最后" if i==3 else "待放入"),HORIZONTAL_ALIGNMENT_CENTER,rect.size.x,14,Ink.MUTED)
        if i > 0:
            var middle := Vector2(rect.position.x-(4 if compact else 7),rect.get_center().y)
            draw_line(middle-Vector2(5,0),middle+Vector2(5,0),Ink.GOLD,1.4)
