extends RefCounted
## Visual language shared by the printed case file and the field controls.
const BODY = preload("res://assets/fonts/HuaishengSans.ttf")
const TITLE = preload("res://assets/fonts/HuaishengSerif.ttf")
const PAPER := Color("f6e8c8")
const TEXT := Color("e2e3d9")
const MUTED := Color("a6bcb5")
const GOLD := Color("e6bc75")
const CYAN := Color("91d7c5")
const DANGER := Color("ffa88d")
const CARBON := Color("111f22")
const LINE := Color("59736c")

static func box(base: Color, edge := Color.TRANSPARENT, line := 0, radius := 2) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = base
    style.border_color = edge
    style.set_border_width_all(line)
    style.set_corner_radius_all(radius)
    return style

static func type(node: Control, points: int, ink := TEXT, display := false) -> void:
    node.add_theme_font_override("font", TITLE if display else BODY)
    node.add_theme_font_size_override("font_size", points)
    node.add_theme_color_override("font_color", ink)

static func label(parent: Node, words: String, points: int, ink := TEXT, display := false) -> Label:
    var text := Label.new()
    text.text = words
    type(text, points, ink, display)
    text.mouse_filter = Control.MOUSE_FILTER_IGNORE
    parent.add_child(text)
    return text

static func line(parent: Node, ink: Color = LINE) -> ColorRect:
    var rule := ColorRect.new()
    rule.color = ink
    rule.custom_minimum_size = Vector2(0, 1)
    rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
    parent.add_child(rule)
    return rule

static func inset(parent: Node, x: int, y: int) -> MarginContainer:
    var node := MarginContainer.new()
    for side in ["left", "right"]:
        node.add_theme_constant_override("margin_" + side, x)
    for side in ["top", "bottom"]:
        node.add_theme_constant_override("margin_" + side, y)
    parent.add_child(node)
    return node

static func button(node: Button, size: int, height: float = 43.0) -> void:
    type(node, size, TEXT)
    node.alignment = HORIZONTAL_ALIGNMENT_LEFT
    node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    node.custom_minimum_size.y = height
    node.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    for state in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
        var base := Color("213436")
        var edge := Color("405550")
        if state == "hover":
            base = Color("304746")
            edge = CYAN
        if state in ["pressed", "hover_pressed"]:
            base = Color("34504c")
            edge = GOLD
        if state == "disabled":
            base = Color("1a2a2d")
            edge = Color("31403f")
        var style := box(base, edge, 0, 2)
        style.border_width_left = 3
        style.content_margin_left = 15
        style.content_margin_right = 12
        style.content_margin_top = 6
        style.content_margin_bottom = 6
        node.add_theme_stylebox_override(state, style)
    for key in ["font_hover_color", "font_hover_pressed_color", "font_pressed_color"]:
        node.add_theme_color_override(key, Color.WHITE)
    node.add_theme_color_override("font_focus_color", Color("ffdf9e"))
    node.add_theme_color_override("font_disabled_color", Color("849793"))
    var focus := box(Color(0.85, 0.65, 0.35, 0.08), GOLD, 1, 2)
    focus.border_width_left = 4
    node.add_theme_stylebox_override("focus", focus)
    node.add_theme_constant_override("outline_size", 0)

static func shadow_text(node: Control) -> void:
    node.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
    node.add_theme_constant_override("shadow_offset_y", 2)
    node.add_theme_constant_override("shadow_offset_x", 1)
    node.add_theme_constant_override("shadow_outline_size", 3)

static func decorate_panel(panel: PanelContainer) -> void:
    var bg := box(Color("101e20fa"), Color("748175"), 1, 3)
    bg.border_width_top = 3
    bg.shadow_color = Color(0, 0, 0, 0.33)
    bg.shadow_size = 18
    bg.shadow_offset = Vector2(0, 8)
    panel.add_theme_stylebox_override("panel", bg)

static func scroll_bar(scroll: ScrollContainer) -> void:
    var bar := scroll.get_v_scroll_bar()
    var track := box(Color("1c2c2d"), Color.TRANSPARENT, 0, 4)
    track.content_margin_left = 4.0
    track.content_margin_right = 4.0
    bar.add_theme_stylebox_override("scroll", track)
    for state in ["grabber", "grabber_highlight", "grabber_pressed"]:
        var grip := box(Color("70887d") if state == "grabber" else GOLD, Color.TRANSPARENT, 0, 4)
        grip.content_margin_left = 4.0
        grip.content_margin_right = 4.0
        grip.content_margin_top = 9.0
        grip.content_margin_bottom = 9.0
        bar.add_theme_stylebox_override(state, grip)
