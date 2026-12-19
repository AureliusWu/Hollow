extends Control
## Separate eave drips and splashes. The underlying illustration remains still.
var drops: Array[Vector4] = []
var runtime := 0.0
var still: bool = false:
    set(value):
        still = value
        visible = not still
        set_process(not still)

func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    var rng := RandomNumberGenerator.new()
    rng.seed = 717
    for i in 105:
        drops.append(Vector4(rng.randf_range(0.41,1.0),rng.randf_range(0,1),rng.randf_range(0.48,0.90),rng.randf_range(0.74,1.05)))

func _process(delta: float) -> void:
    runtime += delta
    queue_redraw()

func _draw() -> void:
    var width := maxf(0.84, size.x / 1500.0)
    for item in drops:
        var k := fposmod(item.y + runtime * item.z * 0.65, 1.0)
        var p := Vector2(item.x - k*0.045, minf(k*1.3,1.0) * item.w) * size
        var strength := (item.z - 0.41) * 0.38
        if k < 0.77:
            draw_line(p, p + Vector2(0.58,-11)*width*item.z, Color(0.75,0.88,0.94,strength),width)
        elif k < 0.88 and item.x < 0.79 and item.w > 0.80:
            var stage := (k-0.77)*9.0
            draw_set_transform(p, 0, Vector2(1.0,0.26))
            draw_arc(Vector2.ZERO, (1.0 + 9.0*stage)*width, 0, TAU, 16, Color(1,0.86,0.64,0.22*(1.0-stage)),2.3*width)
            draw_set_transform(Vector2.ZERO)
