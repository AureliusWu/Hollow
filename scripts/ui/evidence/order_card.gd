extends Button
## A real focusable button keeps the same action available without a pointer.
const Ink = preload("res://scripts/ui/ink.gd")
const Photo = preload("res://scripts/ui/evidence/snapshot.gd")
const Sources = preload("res://scripts/case/exhibits.gd")
var source := ""
var slot := -1
var tone := Color("263839")

func setup(id: String, big: int) -> void:
    source = id
    text = Sources.ITEMS[id][3]
    accessibility_name = text + "  " + str(Sources.ITEMS[id][2])
    mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    add_theme_font_size_override("font_size",15+big)
    add_theme_font_override("font",Ink.TITLE)
    for state in ["normal","hover","focus","pressed","hover_pressed","disabled"]:
        add_theme_stylebox_override(state,StyleBoxEmpty.new())
    for key in ["font_color","font_disabled_color","font_focus_color","font_hover_color","font_pressed_color","font_hover_pressed_color"]:
        add_theme_color_override(key,Color.TRANSPARENT)
    focus_entered.connect(queue_redraw)
    focus_exited.connect(queue_redraw)
    mouse_entered.connect(queue_redraw)
    mouse_exited.connect(queue_redraw)
    texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func _draw() -> void:
    var rect := Rect2(Vector2.ZERO,size)
    var on := is_hovered() or has_focus()
    var selected := slot != -1
    var compact := size.y < 155
    draw_rect(rect,Color("c3c7ad") if selected else Color("f5e5c1"))
    draw_rect(rect,Color("fff1c9") if on else Color("b19d7a"),false,2.0)
    var side := minf(size.x-14.0,size.y-(47 if compact else 58))
    var destination := Rect2(Vector2((size.x-side)*0.5,7),Vector2.ONE*side)
    draw_texture_rect(Photo.shot(source),destination,false,Color("ffffffbd") if selected else Color.WHITE)
    var fs := get_theme_font_size("font_size")
    var y := side+(23 if compact else 29)
    draw_string(Ink.TITLE,Vector2(0,y),text,HORIZONTAL_ALIGNMENT_CENTER,size.x,fs,tone)
    draw_string(Ink.BODY,Vector2(0,y+(18 if compact else 21)),Sources.ITEMS[source][2],HORIZONTAL_ALIGNMENT_CENTER,size.x,13 if compact else 15,Photo.STAMP)
    if selected:
        draw_circle(Vector2(21,21),15,Photo.STAMP,true,-1,true)
        draw_string(Ink.TITLE,Vector2(5,27),str(slot+1),HORIZONTAL_ALIGNMENT_CENTER,32,17,Color.WHITE)
    if on:
        draw_rect(rect.grow(3.0),Ink.GOLD,false,3.0)
        draw_rect(Rect2(0,size.y-4,size.x,4),Photo.STAMP)
