extends Control
const SURVEY = preload("res://assets/paintings/survey.png")
const Ink = preload("res://scripts/ui/ink.gd")
const L = preload("res://scripts/landmarks.gd")
const Case = preload("res://scripts/case/return_file.gd")
signal destination(key: String)
signal pins_requested
const Lane = preload("res://scripts/ui/street/lane_map.gd")
var expanded:=false
var lane_toggle:=Rect2()
var pins_toggle:=Rect2()
var paper_area: ScrollContainer

func flip_lane() -> void:
    expanded=show_lane and not expanded
    if is_inside_tree() and is_visible_in_tree():
        grab_focus()
        paper_area.scroll_vertical=0
    _hover("")
    queue_redraw()

# Stable walking order, from the entrance towards the shrine.
# Left/right browse. Tab and vertical arrows remain available for leaving the chart.
const WALK_ORDER := ["phone_whisper","school","poster","raincoat","post","shop","studio","ferry","radio","shrine"]
var key_mark := "poster"
var hit_rects := {}
var hovered := ""
var zone := ""
var player_at := Vector3.ZERO
const C = preload("res://scripts/side_cases/catalog.gd")
var pin_sheet: Array=[]
var show_lane:=false
var yaw := 0.0
var task := {}
var collected := {}
const VISITS := {
    "post": ["wire_order","wire_strip","wire_patch","wire_limit"],
    "studio": ["lab_envelope", "quay_print", "threshold_print", "patch_link", "hand_link", "coat_route"],
    "shop": ["ledger", "calendar", "shop_testimony", "shop_door_account", "calendar_testimony", "coat_account"],
    "school": ["school_register", "school_notebook"],
    "radio": ["tape", "log", "broadcast_notice", "radio_testimony", "practice_testimony", "notice_testimony", "withdrawal_note", "return_track"],
    "shrine": ["ritual", "tablet"],
    "ferry": ["ferry_manifest", "ferry_receipt"]
}

func setup(game: Node) -> void:
    zone = game.current_zone
    player_at = game.player.global_position
    yaw = game.player.rotation.y
    collected = game.collected
    task = game.tracked_goal()
    if "neighbors" in game and game.neighbors!=null:
        pin_sheet=game.neighbors.file.pins.duplicate()
        show_lane="workshop" in game.neighbors.file.seen or "lane" in game.neighbors.file.seen
    key_mark = zone if zone in WALK_ORDER else "poster"
    if str(task.get("zone","")) in WALK_ORDER:
        key_mark = str(task.zone)
    elif task.get("zone","") == "street":
        var places := {L.STREET_POSTER:"poster",L.RAINCOAT:"raincoat",L.PUBLIC_PHONE:"phone_whisper"}
        key_mark = str(places.get(task.get("at"),key_mark))
    focus_entered.connect(queue_redraw)
    focus_exited.connect(queue_redraw)
    # The folio changes its margins at the compact breakpoint. Use the
    # actual post-layout reading area, including any accessibility scaling.
    paper_area=game.folio.scroll
    paper_area.resized.connect(_fit_in_folio)
    _fit_in_folio()
    resized.connect(queue_redraw)
    focus_mode = Control.FOCUS_ALL
    mouse_filter = Control.MOUSE_FILTER_PASS
    mouse_exited.connect(_hover.bind(""))

func _fit_in_folio() -> void:
    custom_minimum_size = Vector2(0,clampf(paper_area.size.y-4.,218.,405.))

func _hover(key: String) -> void:
    if hovered == key:
        return
    hovered = key
    mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if not hovered.is_empty() else Control.CURSOR_ARROW
    queue_redraw()

func _gui_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo and has_focus():
        if expanded:
            if event.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_LEFT,KEY_RIGHT,KEY_SPACE]:
                accept_event()
                flip_lane()
            return
        if event.keycode in [KEY_LEFT,KEY_RIGHT]:
            key_mark = WALK_ORDER[posmod(WALK_ORDER.find(key_mark) + (1 if event.keycode == KEY_RIGHT else -1),WALK_ORDER.size())]
            _hover("")
            queue_redraw()
            accept_event()
            return
        if event.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
            accept_event()
            destination.emit(key_mark)
            return
    if not event is InputEventMouse:
        return
    if lane_toggle.has_point(event.position) or pins_toggle.has_point(event.position):
        var lane:=lane_toggle.has_point(event.position)
        _hover("lane_fold" if lane else "pins")
        if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
            accept_event()
            if lane: flip_lane()
            else: pins_requested.emit()
        return
    var key := ""
    for id in hit_rects:
        if hit_rects[id].has_point(event.position):
            key = id
            break
    _hover(key)
    if not key.is_empty() and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
        accept_event()
        destination.emit(key)

func _point(world: Vector3) -> Vector2:
    var top := 19 if size.y < 360 else 39
    var span := size.y - 53.0 if size.y < 360 else size.y - 95.0
    return Vector2(size.x * 0.5 + world.x * 7, top + (world.z + 31.35) * span / 58.0)

func _draw() -> void:
    hit_rects.clear()
    var mini := size.y < 360
    var ink := Color("223e3c")
    var red := Color("a8402d")
    var blue := Color("196a69")
    draw_texture_rect(SURVEY,Rect2(Vector2.ZERO,size),false)
    draw_rect(Rect2(Vector2(5,5),size-Vector2(10,10)),Color("5c4c3173"),false,1.2)
    lane_toggle=Rect2()
    pins_toggle=Rect2()
    if expanded:
        Lane.new().draw(self,player_at,yaw,zone=="street",pin_sheet,task)
        lane_toggle=Rect2(size.x*.5+119,size.y-34,110,28)
        pins_toggle=Rect2(size.x*.5+43,size.y-34,69,28)
        for pair in [[pins_toggle,"pins","P 图钉"],[lane_toggle,"lane_fold","Q 合起详图"]]:
            var region: Rect2=pair[0]
            draw_rect(region,red if hovered==pair[1] else blue)
            draw_string(Ink.BODY,region.position+Vector2(0,19),pair[2],HORIZONTAL_ALIGNMENT_CENTER,region.size.x,14,Ink.PAPER)
        return
    var middle := size.x * 0.5
    draw_rect(Rect2(middle - 38, 19, 76, size.y - 47), Color("847a4852"))
    for s in [-1,1]:
        draw_line(Vector2(middle+s*38,26),Vector2(middle+s*38,size.y-34),Color("89795174"),1.2)
    draw_dashed_line(Vector2(middle,52),Vector2(middle,size.y-44),Color("65614182"),1.3,7.0)
    draw_rect(Rect2(13,11,135,32),Color("feebc5eb"))
    draw_string(Ink.TITLE, Vector2(22, 34), "怀声镇  旧街", 0, -1, 19, ink)
    if show_lane:
        lane_toggle=Rect2(13,47,131,30)
        draw_rect(lane_toggle,red if hovered=="lane_fold" else blue)
        draw_string(Ink.BODY,lane_toggle.position+Vector2(0,21),"东巷详图  ·  Q",HORIZONTAL_ALIGNMENT_CENTER,131,16,Ink.PAPER)
    draw_circle(Vector2(size.x-41,37),24,Color("fceac6f0"))
    draw_arc(Vector2(size.x-41,37),24,0,TAU,48,ink,1.3,true)
    draw_string(Ink.TITLE, Vector2(size.x - 56, 43), "北 ↑", 0, -1, 16, ink)
    for key in Case.DOORS:
        var p := _point(Case.DOORS[key])
        var right := p.x > middle
        var top: bool = key == "shrine"
        var x := middle + (minf(112.,middle-159.) if show_lane else 53.) if right else middle - 203
        if top:
            x = middle - 75
        var box_y := p.y
        if key in ["radio","studio","post","school"]:
            # The two new neighbouring doors share one arcade. Allocate four
            # distinct labels and connect each to its exact endpoint.
            var row := ["radio","studio","post","school"].find(key)
            var available := size.y-(63 if mini else 90)
            var dy := minf(48.,available/4.45) if not mini else minf(32.,available/4.55)
            box_y=size.y-(77 if mini else 95)-(3-row)*dy
        elif key == "shop":
            box_y -= 4 if mini else 2
        var at := Rect2(x, box_y - (14 if mini else (28 if top else 21)), 150, 28 if mini else 41)
        hit_rects[key] = at
        var count := 0
        for id in VISITS[key]:
            if collected.has(id):
                count += 1
        var current: bool = key == zone
        var next: bool = key == task.get("zone", "")
        var color := red if next else (blue if current else ink)
        draw_rect(at, color if next or current else Color("f0ddb7"))
        draw_rect(at, color, false, 1.2)
        var pen := Ink.PAPER if current or next else ink
        draw_string(Ink.TITLE, at.position + Vector2(9, 20 if mini else 26), "邮政所" if key=="post" else Case.ZONES[key], 0, -1, 17, pen)
        draw_string(Ink.BODY, at.position + Vector2(109, 20 if mini else 25), "%d/%d" % [count, VISITS[key].size()], 0, -1, 14, pen)
        if not top:
            var start := Vector2(at.position.x if right else at.end.x, at.get_center().y)
            draw_line(start, p, color, 1.5)
            draw_circle(p, 4.0, color, true, -1, true)
    for item in [[L.STREET_POSTER, "告示栏", "poster"], [L.PUBLIC_PHONE, "公用电话", "phone_whisper"], [L.RAINCOAT, "雨衣", "raincoat"]]:
        var pos := _point(item[0])
        var to_right := pos.x > middle
        var goal: bool = task.get("zone", "") == "street" and task.get("at") == item[0]
        var pin: Rect2 = hit_rects["school" if to_right else "shop"]
        var box_top := pin.end.y + (4 if mini else 8)
        var extra := (26 if mini else 30) if item[2] == "poster" else 0
        var at := Rect2(Vector2(pin.position.x+17,box_top+extra),Vector2(122,23))
        hit_rects[item[2]] = at
        var tint := red if goal else ink
        var tail := Vector2(at.position.x if to_right else at.end.x,at.get_center().y)
        draw_circle(pos, 4.2, tint, true, -1, true)
        draw_line(pos, tail, tint, 1.2)
        draw_rect(at,Color("f1e9cecd"))
        draw_rect(Rect2(at.position.x,at.position.y,2,23), tint)
        draw_string(Ink.BODY, at.position+Vector2(6,17), item[1] + (" · 已查" if collected.has(item[2]) else ""), 0, -1, 15, tint)
    if show_lane:
        var mouth:=_point(C.FRONT)
        var far:=_point(C.REAR)
        var foot:=_point(C.SOUTH)
        var turn:=_point(C.TURN)
        var shop_top:=_point(Vector3(7.8,0,1.45))
        var shop_bottom:=_point(Vector3(11.46,0,4.51))
        draw_rect(Rect2(shop_top,shop_bottom-shop_top),Color("f2e5c1"))
        for y in [shop_top.y,shop_bottom.y]:
            draw_line(Vector2(shop_top.x,y),Vector2(shop_bottom.x,y),ink,1.4,true)
        draw_rect(Rect2(shop_top.x,shop_bottom.y,shop_bottom.x-shop_top.x,foot.y-shop_bottom.y-3),Color("907d5cb3"))
        draw_line(far+Vector2(7,-16),foot+Vector2(7,0),ink,1.7)
        var track:=PackedVector2Array([mouth,far,foot,turn])
        draw_polyline(track,Color("ecdcb3"),6.,true)
        draw_polyline(track,blue,2.,true)
    for id in pin_sheet:
        var entry:=_point(C.PLACES[id][1])
        var radius:=13.5 if zone=="street" and entry.distance_to(_point(player_at))<12 else 7.5
        draw_arc(entry,radius,0,TAU,28,Color("f7eec9"),4.1,true)
        draw_arc(entry,radius,0,TAU,28,ink,2.2,true)
    if task.get("zone","")=="street" and (task.has("id") or task.has("personal")):
        var p:=_point(task.at)
        draw_circle(p,5.1,red,true,-1,true)
        draw_arc(p,5.1,0,TAU,24,Ink.PAPER,1.6,true)
        var r:=Rect2(Vector2(17,size.y-68),Vector2(minf(size.x*.248,176.),30))
        if r.end.x<middle-207:
            draw_rect(r,red)
            draw_string(Ink.BODY,r.position+Vector2(4,20),task.name,HORIZONTAL_ALIGNMENT_CENTER,r.size.x-8,14,Ink.PAPER)
    if hit_rects.has(hovered):
        draw_rect(hit_rects[hovered].grow(2.0),red,false,2.0)
    if has_focus() and hit_rects.has(key_mark):
        var box: Rect2 = hit_rects[key_mark]
        draw_rect(box.grow(2), Color("203735"),false,2)
        draw_rect(box.grow(4), Color("f7ebc8"),false,1)
    var here := _point(player_at if zone == "street" else Case.DOORS[zone])
    if zone != "street":
        here += Vector2(0, 21) if zone == "shrine" else Vector2(14, 0) * signf(middle - here.x)
    draw_circle(here, 11, Color("fcf4d5"), true, -1, true)
    if zone == "street":
        var dir := Vector2.UP.rotated(-yaw)
        draw_colored_polygon(PackedVector2Array([here + dir * 10, here - dir * 7 + dir.orthogonal() * 7, here - dir * 4, here - dir * 7 - dir.orthogonal() * 7]), blue)
    else:
        # This sheet is the street, not a stitched-up floorplan. Indoor yaw is
        # unrelated to geographic north. Show the entrance, not a false heading.
        draw_circle(here,7,blue,false,2.2,true)
        draw_circle(here,2.5,blue,true,-1,true)
    var legend := Vector2(middle, size.y - (11 if mini else 16))
    draw_rect(Rect2(legend.x-185,legend.y-17,370,22),Color("f9e7c9e3"))
    pins_toggle=Rect2(legend.x+124,legend.y-19,68,25)
    draw_rect(pins_toggle,red if hovered=="pins" else blue)
    draw_string(Ink.BODY,pins_toggle.position+Vector2(0,18),"P 图钉",HORIZONTAL_ALIGNMENT_CENTER,68,14,Ink.PAPER)
    draw_string(Ink.BODY, legend-Vector2(182,0), ("街上 ▲" if zone == "street" else "所在入口 ◎") + "  朱红目标   ← → 选点   Enter 标记", HORIZONTAL_ALIGNMENT_CENTER, 302, 14, ink)
