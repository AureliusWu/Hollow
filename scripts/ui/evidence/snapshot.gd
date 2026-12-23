extends Control
## Physical photograph front, stamped annotations on the back.
const Ink = preload("res://scripts/ui/ink.gd")
const Sources = preload("res://scripts/case/exhibits.gd")
const STOCK = preload("res://assets/paintings/survey.png")
const ATLAS = [preload("res://assets/paintings/artifacts.png"),preload("res://assets/paintings/traces.png"),preload("res://assets/paintings/dispatch.png"),preload("res://assets/paintings/remnants.png"),preload("res://assets/atelier/lines.png")]
const PEN := Color("243735")
const STAMP := Color("994633")
const SMOKE := Color("686851")
signal turned
var source := ""
var back := false
var scale_text := 0
var still := false
var hot := false
static var regions := {}

static func shot(id: String) -> Texture2D:
    var code: int = Sources.ITEMS[id][0]
    if not regions.has(code):
        var photo := AtlasTexture.new()
        photo.atlas = ATLAS[code/4]
        var extent := photo.atlas.get_size()/2.0
        var at := Vector2(code%2,(code%4)/2)*extent
        photo.region = Rect2(at+Vector2.ONE*2.0,extent-Vector2.ONE*4.0)
        photo.filter_clip = true
        regions[code] = photo
    return regions[code]

func setup(id: String, options: RefCounted) -> void:
    source = id
    scale_text = options.values.text
    still = options.values.motion == 1
    mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    mouse_filter = Control.MOUSE_FILTER_STOP
    mouse_entered.connect(func(): hot = true; queue_redraw())
    mouse_exited.connect(func(): hot = false; queue_redraw())
    texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    tooltip_text = "点照片翻面"
    queue_redraw()

func _gui_input(event: InputEvent) -> void:
    if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
        accept_event()
        flip()

func flip() -> void:
    back = not back
    turned.emit()
    queue_redraw()
    if not still:
        modulate = Color(0.65,0.66,0.64)
        create_tween().tween_property(self,"modulate",Color.WHITE,0.22)

func _draw() -> void:
    if source == "" or size.y < 140:
        return
    var item: Array = Sources.ITEMS[source]
    var w := minf(size.x-18.0,size.y-104.0)
    var at := (size-Vector2(w,w+82))*0.5
    var card := Rect2(at,Vector2(w,w+82))
    draw_rect(Rect2(at+Vector2(3,5),card.size),Color("02050571"))
    draw_texture_rect_region(STOCK,card,Rect2(626,45,674,757))
    draw_rect(card,Color("efdec6") if not hot else Ink.GOLD,false,2)
    draw_line(at+Vector2(15,w+41),at+Vector2(w-15,w+41),Color("96846885"),1.2)
    if not back:
        draw_texture_rect(shot(source),Rect2(at+Vector2(13,13),Vector2.ONE*(w-26)),false)
        draw_rect(Rect2(at+Vector2(13,13),Vector2.ONE*(w-26)),Color("412b1c99"),false,1.3)
    else:
        var top := at+Vector2(21,48)
        draw_string(Ink.TITLE,top,"背面    /    现场笔记",0,-1,19,STAMP)
        for j in range(63,int(w)-5,34):
            draw_line(at+Vector2(17,j),at+Vector2(w-13,j),Color("6773674b"))
        draw_multiline_string(Ink.TITLE,top+Vector2(0,42),item[4],HORIZONTAL_ALIGNMENT_LEFT,w-46,18+scale_text,5,PEN)
        if w > 258:
            _seal(at+Vector2(w-64,w-51))
    draw_string(Ink.TITLE,at+Vector2(16,w+29),item[3],0,-1,19+scale_text,PEN)
    draw_string(Ink.BODY,at+Vector2(16,w+65),item[1],0,-1,14,SMOKE)
    draw_string(Ink.BODY,at+Vector2(10,w+65),item[2],HORIZONTAL_ALIGNMENT_RIGHT,w-24,14,STAMP)
    draw_set_transform(at+Vector2(w*0.5,4),-0.079)
    draw_rect(Rect2(-46,-10,92,23),Color("d8c895cf"))
    for i in 4:
        draw_line(Vector2(-43+22*i,-9),Vector2(-39+22*i,11),Color("a67e4837"),2)
    draw_set_transform(Vector2.ZERO)

func _seal(at: Vector2) -> void:
    draw_set_transform(at,-0.18)
    for radius in [34.0,38.0]:
        draw_arc(Vector2.ZERO, radius,0.0,TAU,60,STAMP,1.3,true)
    draw_string(Ink.TITLE,Vector2(-26,-4),"怀 声",HORIZONTAL_ALIGNMENT_CENTER,52,15,STAMP)
    draw_string(Ink.TITLE,Vector2(-25,17),"存 档",HORIZONTAL_ALIGNMENT_CENTER,50,14,STAMP)
    draw_set_transform(Vector2.ZERO)
