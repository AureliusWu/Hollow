extends Control
## Two original one-ink register marks. UI only: no textures, input or fixed-rate redraw.
var tape := false

func _ready() -> void:
    custom_minimum_size = Vector2(34, 32)
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    resized.connect(queue_redraw)

func _draw() -> void:
    var k := minf(size.x / 34.0, size.y / 32.0)
    if k <= 0.0:
        return
    draw_set_transform((size - Vector2(34,32)*k)*0.5, 0, Vector2.ONE*k)
    var rust := Color("794432")
    if tape:
        draw_rect(Rect2(2,6,30,20), rust, false, 1.7, true)
        draw_rect(Rect2(6,10,22,9), rust, false, 1.1, true)
        for x in [11,23]:
            draw_circle(Vector2(x,14.5), 2.4, rust, false, 1.15, true)
        draw_line(Vector2(13.5,15), Vector2(20.5,15), rust, 1.1, true)
        draw_polyline(PackedVector2Array([Vector2(8,26),Vector2(10,22),Vector2(24,22),Vector2(26,26)]), rust, 1.25, true)
    else:
        draw_rect(Rect2(5,5,24,22), rust, false, 1.4, true)
        draw_line(Vector2(6,11),Vector2(28,11),rust,1.3)
        draw_line(Vector2(12,12),Vector2(12,26),rust,1.0)
        for y in [16,21]:
            draw_line(Vector2(6,y),Vector2(28,y),rust,1)
        draw_line(Vector2(8,4),Vector2(8,8),rust,1.4)
        draw_line(Vector2(26,4),Vector2(26,8),rust,1.4)
