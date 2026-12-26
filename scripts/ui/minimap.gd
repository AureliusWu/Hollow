extends Control
## Survey overlay: north is world -Z, horizontal scale is uniform in metres.
## Streets and room shells only; props, evidence and unvisited plot points are never indexed.
const Ink = preload("res://scripts/ui/ink.gd")
const Atlas = preload("res://scripts/case/return_file.gd")
const STREET := Rect2(-14,-40,28,67) # town_set._boundaries
const SIZES := {"shop":Vector2(12,12),"radio":Vector2(12,12),"school":Vector2(12,12),"shrine":Vector2(12,12),"ferry":Vector2(12,12),"post":Vector2(9.641,10),"studio":Vector2(10.3,9.8)}
# Lithographed field slip. The off-white is intentionally dimmer than the story HUD.
const COVER := Color("253831")
const SHEET := Color("c6bd9e")
const BLOCK_PAPER := Color("b2aa8c")
const STRUCTURE := Color("536258")
const HATCH := Color("778170")
const ROAD_PAPER := Color("ded3ae")
const ROOM_PAPER := Color("d4c9a5")
const GRID_INK := Color("45564928")
const CART_INK := Color("30483f")
const LIGHT_INK := Color("a9ab8c")
const STAMP := Color("874030")
const GILT := Color("f4d39b")
const ROUTE := Color("783616")
const FIBRE := Color("605b3c23")
# Exterior body dimensions from TownSet._house, FerryGate and ShrineGateway;
# the photographed studio and post have a facade only, not a guessed floor plan.
const BLOCKS := {
    "shop": Rect2(-11.775,-2,6.43,12), "school":Rect2(5.345,10.6,6.43,9.6),
    "radio":Rect2(5.345,-14.75,6.43,12.7), "shrine":Rect2(-5.4,-32.84,10.8,1.28),
    "ferry":Rect2(-10.82,-9.97,5.6,7.94),
    "post":Rect2(8.04,4.575,3.47,3.17),"studio":Rect2(8.04,-1.785,3.47,3.17),
    "work_north":Rect2(8.04,1.395,3.47,.817),"work_south":Rect2(8.04,4.177,3.47,.388),
    "north_cap":Rect2(11.43,-.138,2.26,.234),"school_cap":Rect2(11.43,10.537,2.26,.234),
    "west_homes":Rect2(-11.775,-21.5,6.43,11.4),"east_homes":Rect2(5.345,-31.55,6.43,13.7),
    "south_homes":Rect2(-11.775,16.25,6.43,9.1)
}
const NAMES := {"shrine":"怀声祠","shop":"小卖部","school":"镇小学","post":"邮政所","radio":"广播站","studio":"照相馆","ferry":"候船室"}

# Input is world XZ. Only a pawn actually standing at this frontage gets the
# note. The repair shop is walkable street space between two solid blocks.
const REPAIR_FACE := Vector2(7.91,2.98) # OldStreet._alley: 8.015,0,-0.2 + 3.18
const REPAIR_BACK := Vector2(11.59,2.98)
static func frontage_at(at: Vector2) -> String:
    if at.x >= 11.56 and at.x <= 13.5:
        if at.y > .09 and at.y <= 1.78: return "东巷 · 北墙"
        if at.y >= 8.32 and at.y < 10.54: return "校墙 · 通旧街"
    if at.x >= 5.25 and at.x <= 13.5 and absf(at.y-REPAIR_FACE.y) <= 1.18:
        return "修理铺 · 通后巷" if at.x < 11.58 else "东巷 · 修理铺后门"
    if at.y >= 25.75 and absf(at.x) <= 3.88:
        return "南端 · 修路封闭"
    if at.y <= -37.50 and absf(at.x) <= 3.88:
        return "北端 · 院墙"
    if (at.x >= -5.45 and at.x <= -4.0 and ((at.y >= -20.8 and at.y <= -11.0) or (at.y >= 17.0 and at.y <= 24.0))) or (at.x >= 4.0 and at.x <= 5.45 and at.y >= -30.6 and at.y <= -19.0):
        return "民居 · 不开放"
    return ""

static func nearest_landmark(at: Vector2) -> String:
    var best := 12.0
    var selected := ""
    for key in NAMES:
        var world: Vector3 = Atlas.DOORS[key]
        var dist := at.distance_to(Vector2(world.x,world.z))
        if dist < best:
            best = dist
            selected = key
    return selected

# A surveyed entrance is not the active investigation objective. In particular
# the school across the road is the nearest doorway to the town noticeboard.
static func landmark_caption(at: Vector2, id: String, open_doors: Array) -> String:
    if id.is_empty() or not NAMES.has(id): return "旧街 · 门址"
    var door: Vector3 = Atlas.DOORS[id]
    var metres := at.distance_to(Vector2(door.x,door.z))
    var name_text := str(NAMES[id])
    if id not in open_doors:
        return "地标 %s %dm" % [name_text,maxi(0,roundi(metres))]
    if metres <= 2.2:
        return "门前 · " + name_text
    return "附近 %s %dm" % [name_text,roundi(metres)]

# Relative bearings use the pawn's real horizontal facing, not screen or world north.
# This digest describes the physical exit already printed on the map. It never
# consults the optional case-navigation target or any plot state.
const EXIT_OCTANTS := ["正前","右前","右侧","右后","正后","左后","左侧","左前"]
static func exit_caption(area: String, at: Vector2, facing: Vector2) -> String:
    if not Atlas.EXITS.has(area): return ""
    var anchor: Vector3 = Atlas.EXITS[area]
    var to_exit := Vector2(anchor.x,anchor.z)-at
    var metres := to_exit.length()
    if metres <= 1.25: return "门边 · 回旧街"
    if facing.is_zero_approx(): return "出口 %dm" % roundi(metres)
    var sector := wrapi(roundi(facing.angle_to(to_exit)/(PI*.25)),0,8)
    return "出口 %s %dm" % [EXIT_OCTANTS[sector],roundi(metres)]

const StreetCatalog = preload("res://scripts/side_cases/catalog.gd")
var walking_file: RefCounted
var _pawn: Node3D
var _zone_reader: Callable
var _allow: Callable
var _target_reader: Callable
var _doors: Array
var _zone := ""
var _at := Vector2.ZERO
var _forward := Vector2.UP
var _target := Vector2.INF
var _tick := 1.0
var _reserved_top: Callable

func setup(host: Control, pawn: Node3D, zone_reader: Callable, allow: Callable, doors: Array, target_reader := Callable(), reserved_top := Callable()) -> void:
    name = "SurveyMiniMap"
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    focus_mode = Control.FOCUS_NONE
    clip_contents = true
    _pawn = pawn
    _zone_reader = zone_reader
    _allow = allow
    _target_reader = target_reader
    _reserved_top = reserved_top
    _doors = doors.duplicate()
    visible = false
    host.add_child(self)
    host.resized.connect(_layout)
    _layout()

func _layout() -> void:
    var host := get_parent_control()
    if not is_instance_valid(host): return
    var compact := host.size.x < 900 or host.size.y < 520
    var side := 107.0 if compact else clampf(roundf(host.size.y * 0.1917),135,184)
    var top_y := float(_reserved_top.call()) if _reserved_top.is_valid() else (22.0 if compact else 30.0)
    position = Vector2(roundf(host.size.x - side - (18 if compact else 30)),ceilf(top_y))
    size = Vector2(side,side + (15 if compact else 19))
    queue_redraw()

static func bounds_for(area: String) -> Rect2:
    if area == "street": return STREET
    if not SIZES.has(area): return Rect2()
    var span: Vector2 = SIZES[area]
    return Rect2(-span * 0.5,span)

func _process(delta: float) -> void:
    var can_show := is_instance_valid(_pawn) and _allow.is_valid() and bool(_allow.call())
    if not can_show or not get_parent_control().is_visible_in_tree():
        visible = false
        return
    var area := str(_zone_reader.call())
    if not bounds_for(area).has_area():
        visible = false
        return
    var p := _pawn.global_position
    var basis_forward := -_pawn.global_transform.basis.z
    var at := Vector2(p.x,p.z)
    var face := Vector2(basis_forward.x,basis_forward.z).normalized()
    var changed := area != _zone or not visible
    if changed: _tick = 1.0
    _tick += delta
    if changed or _tick >= .15:
        _tick = 0.0
        var t := Vector2.INF
        if _target_reader.is_valid():
            var goal: Variant = _target_reader.call()
            if goal is Vector3: t = Vector2(goal.x,goal.z)
        if t != _target:
            changed = true
            _target = t
        _layout_if_top_changed()
    if changed or at.distance_squared_to(_at) > .0001 or face.distance_squared_to(_forward) > .00001:
        _zone = area
        _at = at
        _forward = face if not face.is_zero_approx() else Vector2.UP
        queue_redraw()
    visible = true

func _layout_if_top_changed() -> void:
    if _reserved_top.is_valid() and absf(position.y - ceilf(float(_reserved_top.call()))) > .5:
        _layout()

static func view_for(area: String, at: Vector2) -> Rect2:
    var limits := bounds_for(area)
    if not limits.has_area(): return Rect2()
    if area != "street":
        var extent := maxf(limits.size.x,limits.size.y) + 1.8
        return Rect2(Vector2(-extent,-extent)*.5,Vector2(extent,extent))
    # 30-metre local survey with stable edges when the player reaches either end.
    var z := clampf(at.y,STREET.position.y+15,STREET.end.y-15)
    return Rect2(-15,z-15,30,30)

static func project_xz(at: Vector2, view: Rect2, pane: Rect2) -> Vector2:
    return pane.position + (at-view.position)*pane.size/view.size

func _draw() -> void:
    if _zone.is_empty(): return
    var compact := size.x < 130
    var label_size := 11 if compact else 14
    var font := Ink.BODY
    var pad := 6.0 if compact else 8.0
    var extent := size.x-pad*2.0
    var map := Rect2(pad,pad,extent,extent)
    var view := view_for(_zone,_at)
    var edge := Rect2(Vector2(.5,.5),size-Vector2.ONE)
    draw_rect(edge,COVER)
    draw_rect(edge,HATCH,false,1)
    draw_rect(map.grow(2),CART_INK)
    draw_rect(map.grow(1),LIGHT_INK)
    draw_rect(map,SHEET)
    var limits := bounds_for(_zone)
    if _zone == "street":
        # Main lane and its two kerbs correspond to the existing town geometry.
        _world_rect(Rect2(-3.875,STREET.position.y,7.75,STREET.size.y),view,map,ROAD_PAPER)
        for x in [-4.88,4.88]:
            draw_line(project_xz(Vector2(x,view.position.y),view,map),project_xz(Vector2(x,view.end.y),view,map),HATCH,1,true)
        for z in [STREET.position.y,STREET.end.y]:
            if z >= view.position.y and z <= view.end.y:
                draw_line(project_xz(Vector2(-14,z),view,map),project_xz(Vector2(14,z),view,map),STRUCTURE,1)
        for key in BLOCKS:
            var footprint: Rect2 = BLOCKS[key]
            var cropped := footprint.intersection(view)
            if not cropped.has_area(): continue
            var shape := Rect2(project_xz(cropped.position,view,map),cropped.size*map.size/view.size)
            draw_rect(shape,BLOCK_PAPER)
            # Survey hatching denotes built fabric, not additional walls or doorways.
            _roof_hatch(shape)
            draw_rect(shape,STRUCTURE,false,1)
        for entry in [REPAIR_FACE,REPAIR_BACK]:
            if not view.has_point(entry): continue
            var mouth := project_xz(entry,view,map)
            for dz in [-1.,1.]:
                draw_line(mouth+Vector2(-2.2,dz*3.4),mouth+Vector2(2.2,dz*3.4),CART_INK,1.5,true)
    else:
        _world_rect(limits,view,map,ROOM_PAPER)
        var frame := Rect2(project_xz(limits.position,view,map),limits.size*map.size/view.size)
        # Light 2 m grid marks actual metres; do not draw speculative furnishings.
        for axis in range(-4,5,2):
            if axis > limits.position.x and axis < limits.end.x:
                draw_line(project_xz(Vector2(axis,limits.position.y),view,map),project_xz(Vector2(axis,limits.end.y),view,map),GRID_INK,1)
            if axis > limits.position.y and axis < limits.end.y:
                draw_line(project_xz(Vector2(limits.position.x,axis),view,map),project_xz(Vector2(limits.end.x,axis),view,map),GRID_INK,1)
        draw_rect(frame,STRUCTURE,false,2.0)
        draw_rect(frame.grow(-2.6),HATCH,false,1.0)
    _paper_fibres(map)
    var caption := "旧街 · 门址"
    var marker_point := project_xz(_at,view,map)
    var nearest := ""
    var frontage := frontage_at(_at) if _zone == "street" else ""
    if _zone == "street":
        nearest = nearest_landmark(_at)
        for id in NAMES:
            var world: Vector3 = Atlas.DOORS[id]
            var loc := Vector2(world.x,world.z)
            if not view.has_point(loc): continue
            var dot := project_xz(loc,view,map)
            if id in _doors:
                _door_mark(dot)
            else:
                # Open circle is a landmark, distinct from the square entrance stamp.
                draw_circle(dot,2.9,ROAD_PAPER)
                draw_arc(dot,2.9,0,TAU,14,STRUCTURE,1.2,true)
        # A through-shop does not cause a zone transition.
        if not frontage.is_empty():
            caption = frontage
            if frontage.contains("修理铺") and view.has_point(REPAIR_FACE):
                var dot := project_xz(REPAIR_FACE,view,map)
                _name_plate("修车",dot,marker_point,map,compact)
        elif not nearest.is_empty():
            caption = landmark_caption(_at,nearest,_doors)
            var d: Vector3 = Atlas.DOORS[nearest]
            var at_door := Vector2(d.x,d.z)
            if view.has_point(at_door):
                _name_plate(str(NAMES[nearest]),project_xz(at_door,view,map),marker_point,map,compact)
    else:
        var exit: Vector3 = Atlas.EXITS[_zone]
        var exit_dot := project_xz(Vector2(exit.x,exit.z),view,map)
        _door_mark(exit_dot)
        _name_plate("出口",exit_dot,marker_point,map,compact)
        caption = current_room_exit_caption()
    if _zone=="street" and walking_file!=null:
        for place in walking_file.pins:
            var site: Vector3=StreetCatalog.PLACES[place][1]
            var cut:=Vector2(site.x,site.z)
            if not view.has_point(cut): continue
            var at_pin:=project_xz(cut,view,map)
            draw_arc(at_pin,6.2,0.,TAU,24,ROAD_PAPER,3.3,true)
            draw_arc(at_pin,6.2,0.,TAU,24,CART_INK,1.8,true)
    if _target.is_finite():
        # Only the pre-existing opt-in navigation goal may use this symbol.
        var raw := project_xz(_target,view,map)
        var pin := raw.clamp(map.position+Vector2(4,4),map.end-Vector2(4,4))
        if map.has_point(raw):
            draw_arc(pin,4.3,0,TAU,18,ROAD_PAPER,3.0,true)
            draw_circle(pin,4.24,ROUTE,true,-1.,true)
        else:
            var dir := (raw-pin).normalized()
            var orth := dir.orthogonal()
            var chevron := PackedVector2Array([pin-dir*4+orth*3,pin,pin-dir*4-orth*3])
            draw_polyline(chevron,ROAD_PAPER,3.2,true)
            draw_polyline(chevron,ROUTE,1.6,true)
    _compass_and_scale(map,view,compact,marker_point)
    # Player always drawn last: moving/rotating it cannot be covered by a caption.
    if map.has_point(marker_point):
        var p := marker_point
        var f := _forward
        var t := f.orthogonal()
        var points := PackedVector2Array([p+f*7,p-f*4.8+t*4.3,p-f*2.5,p-f*4.8-t*4.3])
        draw_colored_polygon(points,STAMP)
        points.append(points[0])
        draw_polyline(points,Color("fff2d3"),1.3,true)
        draw_line(p-f*.5,p+f*4.1,Color("ffdbab"),1,true)
    var base := Vector2(pad,size.y-6)
    if not frontage.is_empty():
        # An open horizontal bar reads as closed; do not repurpose the entrance stamp.
        draw_line(base+Vector2(.5,-4),base+Vector2(6,-4),Ink.PAPER,1.6,true)
    elif caption.begins_with("地标"):
        draw_arc(base+Vector2(3,-4),2.7,0,TAU,15,Ink.PAPER,1.3,true)
    else:
        draw_rect(Rect2(base+Vector2(.5,-7),Vector2(5,5)),GILT)
    var room:=size.x-2*pad-10
    draw_string(font,base+Vector2(10,0),caption,HORIZONTAL_ALIGNMENT_LEFT,room,caption_size(caption,room,label_size),Ink.PAPER)

static func caption_size(words: String, room: float, nominal: int) -> int:
    # Always retain the final character (门, 墙) and distance unit on compact maps.
    var px:=nominal
    while px>9 and Ink.BODY.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>room-1.:
        px-=1
    return px

func current_room_exit_caption() -> String:
    return exit_caption(_zone,_at,_forward)

func _door_mark(point: Vector2) -> void:
    var stamp := Rect2((point-Vector2(3,3)).round(),Vector2(6,6))
    draw_rect(stamp.grow(1),ROAD_PAPER)
    draw_rect(stamp,STAMP)
    draw_line(stamp.position+Vector2(2,2),stamp.position+Vector2(4,2),GILT,1)

func _roof_hatch(shape: Rect2) -> void:
    if shape.size.x < 5 or shape.size.y < 5: return
    # Lines clipped inside the rectangle; avoid aliased roof patterns in thin facades.
    var r := shape.grow(-1.5)
    var k := 4.0
    while k < r.size.x+r.size.y:
        var a := Vector2(maxf(0,k-r.size.y),minf(k,r.size.y))
        var b := Vector2(minf(k,r.size.x),maxf(0,k-r.size.x))
        draw_line(r.position+a,r.position+b,HATCH,1,true)
        k += 7

func _paper_fibres(map: Rect2) -> void:
    # A few fixed misprinted fibres. No oscillation, random grain, or per-frame GPU noise.
    for i in range(15):
        var x := 3.0 + posmod(i*29+9,int(map.size.x)-8)
        var y := 3.0 + posmod(i*47+5,int(map.size.y)-8)
        var a := map.position+Vector2(x,y)
        draw_line(a,a+Vector2(2+i%3,0),FIBRE,1)

func _name_plate(words: String, dot: Vector2, pawn: Vector2, map: Rect2, compact: bool) -> void:
    var ts := 10 if compact else 12
    var w := ceilf(Ink.BODY.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,ts).x)+6
    var dims := Vector2(w,ts+4)
    var a := (dot+Vector2(-w*.5,-dims.y-6)).clamp(map.position+Vector2(1,1),map.end-dims-Vector2(1,1)).round()
    var plate := Rect2(a,dims)
    if plate.grow(6).has_point(pawn) or plate.intersects(Rect2(map.position,Vector2(17,17))):
        plate.position = (dot+Vector2(-w*.5,6)).clamp(map.position+Vector2(1,1),map.end-dims-Vector2(1,1)).round()
    # Footer retains the label when locations are too crowded.
    if plate.grow(4).has_point(pawn): return
    draw_rect(plate,ROAD_PAPER)
    draw_line(plate.position+Vector2(1,dims.y),plate.end,STRUCTURE,1)
    draw_string(Ink.BODY,plate.position+Vector2(3,ts+1),words,HORIZONTAL_ALIGNMENT_LEFT,w-4,ts,CART_INK)

func _compass_and_scale(map: Rect2, view: Rect2, compact: bool, pawn: Vector2) -> void:
    var c := map.position+Vector2(2,2)
    draw_rect(Rect2(c,Vector2(13,14)),COVER)
    draw_string(Ink.BODY,c+Vector2(2,11),"N",HORIZONTAL_ALIGNMENT_LEFT,11,11,Ink.PAPER)
    var metres := 5 if _zone=="street" else 2
    var length := map.size.x*metres/view.size.x
    var bottom := map.end-Vector2(3,3)
    var scale_rect := Rect2(bottom-Vector2(length+4,13),Vector2(length+4,13))
    if scale_rect.grow(6).has_point(pawn): return
    # Do not mask an entrance under a scale. On compact panes the north stamp suffices.
    if compact: return
    if _target.is_finite() and scale_rect.grow(6).has_point(project_xz(_target,view,map)): return
    if _zone == "street":
        for id in NAMES:
            var d: Vector3 = Atlas.DOORS[id]
            if scale_rect.grow(4).has_point(project_xz(Vector2(d.x,d.z),view,map)): return
    else:
        var e: Vector3 = Atlas.EXITS[_zone]
        if scale_rect.grow(4).has_point(project_xz(Vector2(e.x,e.z),view,map)): return
    draw_rect(scale_rect,ROAD_PAPER)
    draw_string(Ink.BODY,bottom+Vector2(-length,-3),str(metres)+"m",HORIZONTAL_ALIGNMENT_LEFT,length+2,9,CART_INK)
    draw_line(bottom-Vector2(length,0),bottom,CART_INK,1)
    draw_line(bottom-Vector2(length,0),bottom-Vector2(length,3),CART_INK,1)
    draw_line(bottom,bottom-Vector2(0,3),CART_INK,1)

func _world_rect(world_rect: Rect2, view: Rect2, map: Rect2, tint: Color) -> void:
    var clipped := world_rect.intersection(view)
    if clipped.has_area():
        draw_rect(Rect2(project_xz(clipped.position,view,map),clipped.size*map.size/view.size),tint)
