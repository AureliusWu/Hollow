extends Control
## Present the destination before a synchronous location build reaches the GPU.
## No timer, fake progress percentage or extra screen after the room is ready.
const Ink = preload("res://scripts/ui/ink.gd")
var destination := ""
var opening := false
var first_visit := false

static func present(host: Node, heading: String, beginning := false, initial := false) -> CanvasLayer:
    var layer:=CanvasLayer.new()
    layer.name="Passage"
    layer.layer=44
    var label:=new()
    label.opening=beginning
    label.first_visit=initial
    label.destination=heading
    label.accessibility_name=heading
    label.mouse_filter=Control.MOUSE_FILTER_STOP
    host.add_child(layer)
    layer.add_child(label)
    label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    return layer

func _draw() -> void:
    var scale_factor:=clampf(minf(size.x/980.,size.y/610.),.74,1.4)
    var width:=minf(size.x-26.,(471. if opening else 343.)*scale_factor)
    var height:=(110. if opening else 83.)*scale_factor
    var origin:=Vector2((size.x-width)*.5,size.y-height-maxf(20.,size.y*.068))
    draw_rect(Rect2(Vector2.ZERO,size),Color(.012,.044,.046,.26 if opening else .42))
    draw_rect(Rect2(origin,Vector2(width,height)),Color(.026,.082,.087,1.))
    draw_line(origin,origin+Vector2(0,height),Ink.GOLD,3.)
    var icon:=origin+Vector2(44.*scale_factor,height*.5)
    draw_set_transform(icon,0.,Vector2.ONE*scale_factor)
    draw_rect(Rect2(-22,-15,44,30),Ink.GOLD,false,1.6,true)
    for s in [-1.,1.]:
        var center:=Vector2(s*10.,-2.)
        draw_arc(center,5.2,0.,TAU,25,Ink.PAPER,1.25,true)
        draw_circle(center,1.4,Ink.GOLD)
    draw_line(Vector2(-7,10),Vector2(7,10),Ink.GOLD,1.3,true)
    draw_line(Vector2(-4,-2),Vector2(4,-2),Ink.GOLD,1.4,true)
    draw_set_transform(Vector2.ZERO)
    var inset:=Vector2(85.*scale_factor,0.)
    var left:=width-inset.x-9.*scale_factor
    var text_at:=origin+inset
    var sub:="正在前往   /   怀声镇"
    if opening:
        sub="正在打开调查记录" if not first_visit else "正在进入怀声镇"
    draw_string(Ink.BODY,text_at+Vector2(0.,25.*scale_factor),sub,HORIZONTAL_ALIGNMENT_LEFT,left,roundi(14*scale_factor),Ink.CYAN)
    draw_string(Ink.TITLE,text_at+Vector2(0.,60.*scale_factor),destination,HORIZONTAL_ALIGNMENT_LEFT,left,roundi(24*scale_factor),Ink.PAPER)
    if opening:
        var info:="首次进入时，准备场景和光照需要一些时间。"
        draw_string(Ink.BODY,text_at+Vector2(0.,88.*scale_factor),info,HORIZONTAL_ALIGNMENT_LEFT,left,roundi(15*scale_factor),Ink.MUTED)
