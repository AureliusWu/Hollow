extends Control
## Both contact prints use one negative. Addresses are written on their backs.
const Ink=preload("res://scripts/ui/ink.gd")
const FAMILY=preload("res://assets/atelier/street/family.png")
var left:=false
var right:=false
signal flip(index: int)

func _init() -> void:
    clip_contents=true
    set_meta("inspection",true)
    mouse_filter=Control.MOUSE_FILTER_STOP
    mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
    resized.connect(queue_redraw)

func _draw() -> void:
    var k:=minf((size.x-16.)/384.,(size.y-4.)/506.)
    for i in 2:
        var origin:=size*.5+Vector2(7-i*14,(i*252.-126.)*k)
        draw_set_transform(origin,.033 if i else -.032,Vector2(k,k))
        var paper:=Rect2(-173,-118,346,236)
        draw_rect(paper.grow(4),Color("493428"))
        draw_rect(paper,Color("ebdfba") if i==0 else Color("decfa9"))
        if (i==0 and left) or (i==1 and right):
            for j in 5:
                draw_line(Vector2(-144,5+j*21),Vector2(140,5+j*21),Color("a69473"),1.)
            draw_string(Ink.TITLE,Vector2(-145,-65),"红 星   ·   加 印",HORIZONTAL_ALIGNMENT_LEFT,285,19,Ink.VERMILION)
            draw_string(Ink.TITLE,Vector2(-145,21),["东街四号","堤下七号"][i],HORIZONTAL_ALIGNMENT_CENTER,284,30,Ink.FORM_INK)
            draw_string(Ink.BODY,Vector2(68,76),"已 取",HORIZONTAL_ALIGNMENT_CENTER,76,17,Ink.VERMILION)
        else:
            draw_texture_rect(FAMILY,Rect2(-158,-107,316,211),false)
    draw_set_transform(Vector2.ZERO)

func _gui_input(ev: InputEvent) -> void:
    if ev is InputEventMouseButton and ev.pressed and ev.button_index==MOUSE_BUTTON_LEFT:
        accept_event()
        flip.emit(int(ev.position.y>size.y*.5))
