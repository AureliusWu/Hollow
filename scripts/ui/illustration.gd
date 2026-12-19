extends Control
## Fixed painted plates, framed against a point of interest. A wide monitor
## keeps the roof-mounted horn in view. Narrow screens favour a witness's eyes.
var picture: Texture2D
var focus := Vector2(0.5, 0.5)
var aim := Vector2(0.5, 0.5)
var shadow_right := false
var under := false

func _init() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    clip_contents = true

func display(texture: Texture2D, point: Vector2, placement: Vector2) -> void:
    picture = texture
    focus = point
    aim = placement
    visible = true
    queue_redraw()

func clear() -> void:
    picture = null
    visible = false

func _draw() -> void:
    if picture == null or size.x < 1 or size.y < 1:
        return
    var source := picture.get_size()
    var factor := maxf(size.x / source.x, size.y / source.y)
    var extent := source * factor
    var position_on_screen := (size * aim - extent * focus).clamp(size - extent, Vector2.ZERO)
    draw_texture_rect(picture, Rect2(position_on_screen, extent), false)
    if shadow_right:
        if under:
            _gradient(Rect2(0, size.y*0.20, size.x, size.y*0.80), true)
        else:
            _gradient(Rect2(size.x*0.42, 0, size.x*0.58, size.y), false)

func _gradient(area: Rect2, vertical: bool) -> void:
    var top := Color(0.008,0.035,0.043,0)
    var ink := Color(0.008,0.032,0.04,0.90)
    var points := PackedVector2Array([area.position, Vector2(area.end.x,area.position.y), area.end, Vector2(area.position.x,area.end.y)])
    draw_polygon(points, PackedColorArray([top, top, ink, ink] if vertical else [top, ink, ink, top]))
