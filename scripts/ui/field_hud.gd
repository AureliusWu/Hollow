extends Control
const Ink = preload("res://scripts/ui/ink.gd")
const ReturnFile = preload("res://scripts/case/return_file.gd")
var location: Label
var objective: Label
var controls: Label
var tools: Label
var first_steps := true
var message: Label
var guidance: Label
var crosshair: Label
var prompt: Label
var step: Label
var accent := Ink.GOLD
var active := false
var in_dialog := true
var enhanced := false
var bearing := 0.0
var show_bearing := false
var found_count := 0
var can_aim := false

func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    step = Ink.label(self, "", 13, Ink.GOLD)
    location = Ink.label(self, "", 25, Ink.PAPER, true)
    objective = Ink.label(self, "", 17, Ink.PAPER)
    objective.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    controls = Ink.label(self, "", 15, Ink.TEXT)
    tools = Ink.label(self,"",15,Ink.PAPER)
    tools.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
    guidance = Ink.label(self, "", 17, Ink.CYAN)
    guidance.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    guidance.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    message = Ink.label(self, "", 16, Ink.PAPER)
    message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    message.visible = false
    message.visibility_changed.connect(arrange)
    message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    crosshair = Ink.label(self, "", 18, Ink.GOLD)
    prompt = Ink.label(self, "", 20, Ink.PAPER)
    prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    prompt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    for label in [location, objective, controls, tools, guidance, prompt, message, step]:
        Ink.shadow_text(label)
    resized.connect(arrange)
    arrange()

func _place(label: Label, x: float, y: float, width: float, height: float) -> void:
    label.position = Vector2(x, y)
    label.size = Vector2(width, height)

func _hints() -> void:
    var small := size.x<900 or size.y<520
    controls.text = ("WASD 移动    E 调查" if small else "WASD  移动      左键 / E  调查      右键  近看") if first_steps else ("右键  近看" if active else "F1  隐藏界面")
    tools.text = "J 笔记    M 地图    H 指路    Esc 菜单" if small else "J  笔记        M  地图        H  指路        Esc  菜单"

func arrange() -> void:
    if location == null:
        return
    var small := size.x < 900.0 or size.y < 520.0
    var edge := 18.0 if small else 30.0
    var scale := clampf(size.y / 820.0, 1.0, 1.45)
    var prompt_y := size.y * (0.74 if small else 0.80)
    location.add_theme_font_size_override("font_size", 19 if small else roundi(24 * scale))
    objective.add_theme_font_size_override("font_size", 14 if small else roundi(17 * scale))
    controls.add_theme_font_size_override("font_size", 13 if small else roundi(15 * scale))
    prompt.add_theme_font_size_override("font_size", 17 if small else roundi(20 * scale))
    tools.add_theme_font_size_override("font_size", 13 if small else roundi(15 * scale))
    _hints()
    _place(step, edge, 10 if small else 21, size.x * 0.47, 22)
    _place(location, edge, 30 if small else 42, size.x * 0.52, 42 * scale)
    _place(objective, size.x * 0.49, 18 if small else 35, size.x * 0.51 - edge, 60 * scale)
    _place(controls, edge, size.y - (32 if small else 46 * scale), size.x - edge * 2, 24 * scale)
    _place(tools, edge, controls.position.y, size.x - edge * 2, 24 * scale)
    # Leave both the action plate and the two-line caption visible at 360p.
    var caption_h:=51 if small else 58
    var caption_top:=controls.position.y-caption_h-12
    var prompt_h:=37. if small else 48.*scale
    if message.visible: prompt_y=minf(prompt_y,caption_top-prompt_h-8.)
    _place(prompt, edge, prompt_y, size.x - edge * 2, prompt_h)
    _place(guidance, edge, 68 if small else 92 * scale, size.x - edge * 2, 58)
    _place(message, edge, caption_top, size.x - edge * 2, caption_h)
    queue_redraw()

func set_zone(zone: String, found: Dictionary, finished: bool) -> void:
    location.text = ReturnFile.ZONES[zone]
    first_steps = zone=="street" and found.is_empty()
    _hints()
    step.text = "案卷 01    /    " + ReturnFile.chapter(found, finished)
    found_count = 0
    for id in ["poster", "ledger", "log", "tape"]:
        if found.has(id):
            found_count += 1
    accent = Ink.CYAN if finished else Ink.GOLD
    step.add_theme_color_override("font_color", accent)
    queue_redraw()

func set_modal(open: bool) -> void:
    in_dialog = open
    for item in [location, step, controls, tools, objective, crosshair]:
        item.visible = not open
    if open:
        guidance.visible = false
        prompt.text = ""
        active = false
    queue_redraw()

func set_focus(text: String, recorded: bool) -> void:
    var words := ("[ E ]    " + text + ("    ·    已记录" if recorded else "")) if text != "" else ""
    var captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
    if words != prompt.text or can_aim != captured or active != (not words.is_empty()):
        prompt.text = words
        active = not words.is_empty()
        can_aim = captured
        _hints()
        queue_redraw()

func guide(words: String, angle: float = 0.0, arrow := false) -> void:
    if guidance.text == words and absf(bearing - angle) < 0.008 and guidance.visible == (not words.is_empty()) and show_bearing == arrow:
        return
    guidance.text = words
    guidance.visible = not words.is_empty()
    bearing = angle
    show_bearing = arrow
    queue_redraw()

func _draw() -> void:
    if in_dialog:
        return
    var small := size.x < 900.0 or size.y < 520.0
    var top := 84.0 if small else 130.0
    var strength := 0.94 if enhanced else 0.69
    var ink := Color(0.016, 0.045, 0.054, strength)
    var clear := Color(ink, 0.0)
    for i in 2:
        var outside := size.y if i else 0.0
        var inside := size.y - top * 0.7 if i else top
        draw_polygon(PackedVector2Array([Vector2(0, outside), Vector2(size.x, outside), Vector2(size.x, inside), Vector2(0, inside)]),
            PackedColorArray([ink, ink, clear, clear]))
    var edge := 18.0 if small else 30.0
    var bottom: float = size.y-(38 if small else 53*clampf(size.y/820.,1.,1.45))
    var k := controls.get_minimum_size().x
    var z := tools.get_minimum_size().x
    draw_line(Vector2(edge,bottom),Vector2(edge+k,bottom),Color(accent,.53),1.)
    draw_line(Vector2(size.x-edge-z,bottom),Vector2(size.x-edge,bottom),Color(accent,.53),1.)
    var top_y := 12 if small else 23
    for n in 4:
        draw_rect(Rect2(size.x - edge - 80 + n * 21, top_y, 17, 3), accent if n < found_count else Color("62736f"))
    var center := size * 0.5
    if can_aim:
        draw_circle(center, 3.6, Color("132123aa"), true, -1, true)
        draw_circle(center, 2.2, Ink.PAPER, true, -1, true)
    if active and can_aim:
        for offset in [0, 1, 2, 3]:
            draw_arc(center, 10.5, PI * (offset * 0.5 + 0.02), PI * (offset * 0.5 + 0.36), 13, accent, 2.0, true)
        var w := minf(size.x - 2 * edge, prompt.get_minimum_size().x + 56)
        var plate := Rect2((size.x - w) * 0.5, prompt.position.y, w, prompt.size.y)
        draw_rect(plate, Color("0c191ae8"))
        draw_line(plate.position, plate.position + Vector2(0, plate.size.y), accent, 3)
    if guidance.visible:
        var at := Vector2(center.x, guidance.position.y)
        var span := Ink.BODY.get_string_size(guidance.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
        draw_rect(Rect2(at.x - span / 2.0 - 19, at.y - 4, span + 38, 34), Color("0e2022e0"))
        if show_bearing:
            var p := at + Vector2.DOWN * 49
            var dir := Vector2.UP.rotated(-bearing)
            var perp := dir.orthogonal()
            draw_circle(p, 16, Color("0e2022dc"), true, -1, true)
            draw_colored_polygon(PackedVector2Array([p + dir * 11, p - dir * 7 + perp * 6, p - dir * 4, p - dir * 7 - perp * 6]), Ink.CYAN)
    if message.visible:
        draw_rect(Rect2(0, message.position.y - 4, size.x, message.size.y + 6), Color("0c191ae8"))
