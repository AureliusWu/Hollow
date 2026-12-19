extends Control
const Ink = preload("res://scripts/ui/ink.gd")
const L = preload("res://scripts/landmarks.gd")
const Case = preload("res://scripts/case/return_file.gd")
signal destination(key: String)
var hit_rects := {}
var hovered := ""
var zone := ""
var player_at := Vector3.ZERO
var yaw := 0.0
var task := {}
var collected := {}
const VISITS := {
    "shop": ["ledger", "calendar", "shop_testimony", "shop_door_account", "calendar_testimony"],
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
    var set_size := func():
        custom_minimum_size = Vector2(0, clampf(game.get_viewport().get_visible_rect().size.y - 114, 238, 405))
        queue_redraw()
    set_size.call()
    resized.connect(set_size)
    focus_mode = Control.FOCUS_ALL
    mouse_filter = Control.MOUSE_FILTER_PASS
    mouse_exited.connect(_hover.bind(""))

func _hover(key: String) -> void:
    if hovered == key:
        return
    hovered = key
    mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if not hovered.is_empty() else Control.CURSOR_ARROW
    queue_redraw()

func _gui_input(event: InputEvent) -> void:
    if not event is InputEventMouse:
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
    var faded := Color("60716b")
    var red := Color("a8402d")
    var blue := Color("196a69")
    draw_rect(Rect2(Vector2.ZERO, size), Color("e3d7b8"))
    for n in range(0, int(size.x), 23):
        draw_line(Vector2(n, 0), Vector2(n, size.y), Color("6a756c1b"))
    for n in range(0, int(size.y), 23):
        draw_line(Vector2(0, n), Vector2(size.x, n), Color("6a756c1b"))
    var middle := size.x * 0.5
    draw_rect(Rect2(middle - 38, 12, 76, size.y - 30), Color("c7c6a8"))
    draw_line(Vector2(middle, 52), Vector2(middle, size.y - 44), Color("8a8c73"), 1.0)
    draw_string(Ink.TITLE, Vector2(22, 31), "怀声镇  旧街", 0, -1, 19, ink)
    draw_string(Ink.TITLE, Vector2(size.x - 65, 30), "北 ↑", 0, -1, 17, ink)
    for key in Case.DOORS:
        var p := _point(Case.DOORS[key])
        var right := p.x > middle
        var top: bool = key == "shrine"
        var x := middle + 53 if right else middle - 203
        if top:
            x = middle - 75
        var at := Rect2(x, p.y - (14 if mini else (28 if top else 21)), 150, 28 if mini else 41)
        hit_rects[key] = at
        var count := 0
        for id in VISITS[key]:
            if collected.has(id):
                count += 1
        var current: bool = key == zone
        var next: bool = key == task.get("zone", "")
        var color := red if next else (blue if current else ink)
        draw_rect(at, color if next or current else Color("d2c9aa"))
        draw_rect(at, color, false, 1.2)
        var pen := Ink.PAPER if current or next else ink
        draw_string(Ink.TITLE, at.position + Vector2(9, 20 if mini else 26), Case.ZONES[key], 0, -1, 17, pen)
        draw_string(Ink.BODY, at.position + Vector2(109, 20 if mini else 25), "%d/%d" % [count, VISITS[key].size()], 0, -1, 14, pen)
        if not top:
            var start := Vector2(at.position.x if right else at.end.x, p.y)
            draw_line(start, p, color, 1.5)
            draw_circle(p, 4.0, color, true, -1, true)
    for item in [[L.STREET_POSTER, "告示栏", "poster"], [L.PUBLIC_PHONE, "公用电话", "phone_whisper"]]:
        var pos := _point(item[0])
        var to_right := pos.x > middle
        var goal: bool = task.get("zone", "") == "street" and task.get("at") == item[0]
        var delta := Vector2(65, 20 if mini else 34) if to_right else Vector2(-65, 15)
        var tint := red if goal else faded
        draw_circle(pos, 5, tint, true, -1, true)
        draw_line(pos, pos + delta, tint, 1.5)
        var offset := Vector2(-1, 13 if mini else 19) if to_right else Vector2(-107, 5)
        hit_rects[item[2]] = Rect2(pos+delta+offset-Vector2(4,17),Vector2(114,23))
        draw_string(Ink.BODY, pos + delta + offset, item[1] + (" · 已查" if collected.has(item[2]) else ""), 0, -1, 15, tint)
    if hit_rects.has(hovered):
        draw_rect(hit_rects[hovered].grow(2.0),red,false,2.0)
    var here := _point(player_at if zone == "street" else Case.DOORS[zone])
    if zone != "street":
        here += Vector2(0, 21) if zone == "shrine" else Vector2(14, 0) * signf(middle - here.x)
    var dir := Vector2.UP.rotated(-yaw if zone == "street" else 0.0)
    draw_circle(here, 11, Color("fcf4d5"), true, -1, true)
    draw_colored_polygon(PackedVector2Array([here + dir * 10, here - dir * 7 + dir.orthogonal() * 7, here - dir * 4, here - dir * 7 - dir.orthogonal() * 7]), blue)
    draw_string(Ink.BODY, Vector2(21, size.y - (8 if mini else 17)), "青色  你的位置      朱红  目标      点地名指路", 0, -1, 14, ink)
