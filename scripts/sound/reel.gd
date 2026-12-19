extends AudioStreamPlayer
## The same seven imported performances used by the town, in listening order.
const Ambience = preload("res://scripts/sound/soundscape.gd")
const TRACKS := [
    ["信箱里的夏天", "茉莉花   /   钢琴、拨弦", Ambience.CUES.letter],
    ["屋檐上的铜喉", "茉莉花   /   街头广播", Ambience.RELAY],
    ["空课桌", "中国流行曲 · 第二首   /   八音盒", Ambience.CUES.classroom],
    ["红灯下的两张相纸", "中国流行曲 · 第二首   /   吹管、玻璃", Ambience.CUES.darkroom],
    ["三号船", "中国流行曲 · 第二首   /   拨弦", Ambience.CUES.ferryman],
    ["雨停以前", "茉莉花   /   拨弦、吹管", Ambience.CUES.after_rain],
    ["复写纸", "茉莉花   /   钢琴、玻璃", Ambience.CUES.carbon]
]
signal changed
var current := 0
var at_end := false
var paused := false
var has_output := false

func _ready() -> void:
    has_output = AudioServer.get_driver_name() != "Dummy"
    bus = Ambience.MUSIC
    volume_db = -7.0
    finished.connect(_on_finished)

func choose(index: int) -> void:
    current = posmod(index, TRACKS.size())
    stop()
    stream = TRACKS[current][2]
    paused = false
    at_end = false
    # A no-output session still exposes the catalogue and controls. Avoid
    # allocating Ogg decoders whose last audio callback might never run.
    if has_output:
        stream_paused = false
        play()
    changed.emit()

func toggle() -> void:
    if at_end:
        choose(0)
    else:
        paused = not paused
        if has_output:
            stream_paused = paused
        changed.emit()

func _on_finished() -> void:
    if current == TRACKS.size()-1:
        at_end = true
        changed.emit()
    else:
        choose(current+1)

func position_seconds() -> float:
    if stream == null:
        return 0.0
    return stream.get_length() if at_end else clampf(get_playback_position(), 0.0, stream.get_length())

func wind(seconds: float) -> void:
    if not has_output:
        return
    var resume_paused := paused
    if at_end:
        choose(current)
    seek(clampf(seconds, 0.0, maxf(0.0,stream.get_length()-0.1)))
    stream_paused = resume_paused

static func clock(seconds: float) -> String:
    return "%02d:%02d" % [floori(seconds/60.0), floori(seconds)%60]

func _exit_tree() -> void:
    stop()
    stream = null
