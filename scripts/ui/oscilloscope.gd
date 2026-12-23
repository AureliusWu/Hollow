extends Control
## A visual transcription of the three knocks, readable with sound muted.
const Ink = preload("res://scripts/ui/ink.gd")
const Case = preload("res://scripts/case/return_file.gd")
var offset := 0
var cassette := false
var samples := PackedFloat32Array()
var channel: AudioStreamPlayer
var reduced := false
var elapsed := 0.0

func _ready() -> void:
    _fit_height()
    get_viewport().size_changed.connect(_fit_height)
    size_flags_horizontal = Control.SIZE_EXPAND_FILL
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    set_process(cassette and not reduced)

func _fit_height() -> void:
    # A 360-pixel window can show both channels, the knob and its result.
    var short := get_viewport().get_visible_rect().size.y < 530
    custom_minimum_size = Vector2(0, 80 if cassette else (104 if short else 150))
    queue_redraw()

func from_pcm(player: AudioStreamPlayer) -> void:
    channel = player
    if not is_instance_valid(player) or not player.stream is AudioStreamWAV:
        return
    var data: PackedByteArray = player.stream.data
    var window := maxi(1, data.size() / 2 / 170)
    var peak := 0.01
    for i in range(0, data.size() - 1, 2 * window):
        var loudest := 0.0
        for j in range(i, mini(i + window * 2, data.size() - 1), 8):
            loudest = maxf(loudest, absf(data.decode_s16(j) / 32768.0))
        samples.append(loudest)
        peak = maxf(peak, loudest)
    for i in samples.size():
        samples[i] /= peak
    queue_redraw()

func _process(delta: float) -> void:
    elapsed += delta
    if elapsed > 2.6:
        set_process(false)
    queue_redraw()

func _draw() -> void:
    var bg := Rect2(Vector2.ZERO, size)
    draw_rect(bg, Color("081718"))
    draw_rect(bg, Color("597266"), false, 1)
    var print_key := cassette and size.x >= 250
    var start := (66.0 if print_key else 16.0) if cassette else 68.0
    if print_key:
        # Printed faceplate, not a fabricated signal, playback state or case clue.
        draw_rect(Rect2(6, 9, 50, 23), Ink.FORM)
        draw_string(Ink.BODY, Vector2(9, 26), "监听", HORIZONTAL_ALIGNMENT_CENTER, 44, 14, Ink.FORM_INK)
        draw_line(Vector2(60, 8),Vector2(60, size.y-8), Ink.LINE,1)
        for y in [40,45,50,55,60]:
            draw_line(Vector2(20,y), Vector2(42,y), Ink.LINE, 1)
    var length := size.x - start - 16.0
    for i in 25:
        var x := start + length * i / 24
        draw_line(Vector2(x, 8), Vector2(x, size.y - 8), Color("42605988") if i % 4 == 0 else Color("35564d55"))
    if cassette:
        var center := size.y / 2.0
        var progress := clampf(elapsed / 2.4, 0.0, 1.0)
        if is_instance_valid(channel) and channel.playing:
            progress = clampf(channel.get_playback_position() / 2.4, 0.0, 1.0)
        for n in samples.size():
            var t := float(n) / samples.size()
            var x := start + t * length
            var height := 1.5 + 29 * samples[n]
            draw_line(Vector2(x, center - height), Vector2(x, center + height), Ink.CYAN if reduced or t < progress else Color("577974"), 2)
        if not reduced:
            draw_line(Vector2(start + length * progress, 7), Vector2(start + length * progress, size.y - 7), Ink.GOLD, 2)
        return
    for lane in 2:
        var tint := Ink.GOLD if lane == 0 else Ink.CYAN
        var amp := size.y / 150.0
        var y := (39.0 + lane * 69) * amp
        draw_string(Ink.BODY, Vector2(13, y + 6), "来电" if lane == 0 else "返送", 0, -1, 17, tint)
        draw_line(Vector2(start, y), Vector2(start + length, y), Color("315351"), 1.0)
        var shift := 0 if lane == 0 else offset - Case.TRACK_OFFSET
        var points := PackedVector2Array()
        for i in range(481):
            var tick := float(i) / 20 - shift
            var strength := 0.04
            for hit in [9, 13, 19]:
                var d: float = tick - hit
                if d >= 0 and d < 2.8:
                    strength += exp(-1.40 * d)
            var signal_y := y - strength * amp * (20.0 * sin(tick * 18.0) + 10 * sin(tick * 33.0))
            points.append(Vector2(start + float(i) / 480.0 * length, signal_y))
        draw_polyline(points, tint, 1.6, true)
        for hit in [9, 13, 19]:
            var x: float = start + (hit + shift) / 24.0 * length
            draw_line(Vector2(x, y - 26 * amp), Vector2(x, y + 26 * amp), Color(tint, 0.52), 1.5)
            draw_circle(Vector2(x, y - 26 * amp), 3.5, tint, true, -1, true)
