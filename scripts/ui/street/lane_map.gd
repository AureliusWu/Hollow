extends RefCounted
## Fold-out on the street survey. Dimensions use the same X/Z landmarks as
## the physical passage. Nothing here creates a discovery, pin or waypoint.
const Ink = preload("res://scripts/ui/ink.gd")
const C = preload("res://scripts/side_cases/catalog.gd")
const BLUE:=Color("135e5d")
const INK:=Color("233934")
const RUST:=Color("a33c29")
const PAPER:=Color("f6e7c8")
const WASH:=Color("c5b18d")
const BOUNDS:=Rect2(2.5,-.31,11.7,11.78)
var chart: Control
var sheet: Rect2

func point(at: Vector3) -> Vector2:
    return sheet.position+(Vector2(at.x,at.z)-BOUNDS.position)*sheet.size/BOUNDS.size

func slab(ax: float, az: float, bx: float, bz: float, tint: Color) -> void:
    var a:=point(Vector3(ax,0,az))
    var b:=point(Vector3(bx,0,bz))
    chart.draw_rect(Rect2(a,b-a),tint)
    chart.draw_rect(Rect2(a,b-a),INK,false,1.3)

func label(text: String, x: float, z: float, width:=96., pen:=INK, px:=15) -> void:
    chart.draw_string(Ink.TITLE,point(Vector3(x,0,z))+Vector2(-width*.5,px*.32),text,HORIZONTAL_ALIGNMENT_CENTER,width,px,pen)

static func contains(at: Vector3) -> bool:
    return BOUNDS.has_point(Vector2(at.x,at.z))

func draw(view: Control, here: Vector3, yaw: float, on_street: bool, pins: Array, task: Dictionary) -> void:
    chart=view
    var w:=minf(680.,view.size.x-34)
    var compact:=view.size.y<315.
    sheet=Rect2((view.size.x-w)*.5,11.,w,view.size.y-50.)
    var left:=point(Vector3(4.75,0,0)).x
    chart.draw_rect(sheet,Color("f3e1bcf1"))
    chart.draw_rect(sheet,Color("846e49"),false,1.2)
    chart.draw_dashed_line(Vector2(left,sheet.position.y+3),Vector2(left,sheet.end.y-3),Color("706957"),1.3,7.)
    # The two breaks in the end walls are walkable. The post office is not.
    slab(7.805,-.15,11.44,1.45,WASH)
    slab(7.805,4.51,11.51,7.74,WASH)
    slab(6.44,10.54,13.61,11.43,Color("bfa583"))
    slab(13.52,-.15,13.78,10.54,INK)
    slab(11.44,-.15,13.52,.12,INK)
    for x in [7.81,11.29]:
        for z in [1.45,3.92]:
            slab(x,z,x+.16,z+.59,INK)
    label("照相馆",9.62,.61)
    label("邮政所",9.62,6.09)
    label("校  墙",9.98,10.99,94.,INK,12 if compact else 13)
    label("旧街",3.61,5.31,62.,BLUE,18)
    label("修理铺",9.62,2.18,97.,BLUE,15)
    label("前门",6.50,1.93,63.)
    label("后门",12.41,1.93,67.)
    label("南口",6.17,8.26,62.)
    var route:=PackedVector2Array([point(C.FRONT),point(C.REAR),point(C.SOUTH),point(C.TURN)])
    chart.draw_polyline(route,BLUE,2.8,true)
    for node in route:
        chart.draw_circle(node,3.45,BLUE,true,-1,true)
    for x in [C.FRONT,C.TURN]:
        chart.draw_dashed_line(point(x),point(Vector3(4.75,0,x.z)),BLUE,2.,5.)
    for id in pins:
        var loc: Vector3=C.PLACES[id][1]
        if contains(loc): chart.draw_arc(point(loc),12.8,0,TAU,32,INK,2.6,true)
    if task.get("zone","")=="street" and task.has("at") and contains(task.at):
        var target:=point(task.at)
        chart.draw_circle(target,7.,PAPER,true,-1,true)
        chart.draw_circle(target,5.4,RUST,true,-1,true)
        chart.draw_circle(target,9.8,RUST,false,1.8,true)
    var present:=on_street and contains(here)
    if present:
        var pos:=point(here)
        var dir:=Vector2.UP.rotated(-yaw)
        var tri:=PackedVector2Array([pos+dir*9,pos-dir*6+dir.orthogonal()*6,pos-dir*3,pos-dir*6-dir.orthogonal()*6])
        chart.draw_circle(pos,9.,PAPER,true,-1,true)
        chart.draw_colored_polygon(tri,BLUE)
    var note:="▲ 你在这里" if present else "你在图外"
    var legend:=Vector2(view.size.x*.5-226.,sheet.end.y+24)
    chart.draw_rect(Rect2(legend.x,legend.y-19.,262.,28.),Color("f9e7c9e3"))
    chart.draw_string(Ink.BODY,legend,note+"     ○ 图钉    ● 目标      北 ↑",HORIZONTAL_ALIGNMENT_CENTER,262,14,INK)
