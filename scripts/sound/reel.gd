extends AudioStreamPlayer
## Ten arrangements and two original interludes from the game.
const Ambience = preload("res://scripts/sound/soundscape.gd")
const TRACKS := [
    ["信箱里的夏天", "茉莉花   /   钢琴、拨弦", Ambience.CUES.letter],
    ["屋檐上的铜喉", "茉莉花   /   街头广播", Ambience.RELAY],
    ["空课桌", "中国流行曲 · 第二首   /   八音盒", Ambience.CUES.classroom],
    ["红灯下的两张相纸", "中国流行曲 · 第二首   /   吹管、玻璃", Ambience.CUES.darkroom],
    ["三号船", "中国流行曲 · 第二首   /   拨弦", Ambience.CUES.ferryman],
    ["柜边的灯", "中国流行曲 · 第一首   /   拨弦、毡琴", Ambience.CUES.tins],
    ["檐下的回铃", "中国流行曲 · 第一首   /   簧片、毡琴", Ambience.CUES.brass],
    ["空着的一栏", "中国流行曲 · 第一首   /   风箱、毡琴", Ambience.CUES.coil],
    ["雨停以前", "茉莉花   /   拨弦、吹管", Ambience.CUES.after_rain],
    ["复写纸", "茉莉花   /   钢琴、玻璃", Ambience.CUES.carbon],
    ["账页之间", "小卖部   /   走访短曲", Ambience.CUES.between_columns],
    ["空座", "西埠候船室   /   走访短曲", Ambience.CUES.empty_bench]
]
signal changed
var current := 0
var at_end := false
var paused := false
var has_output := false
var _held_seconds := 0.0
var _seek_on_resume := false

func _ready() -> void:
    has_output = preload("res://scripts/sound/output.gd").available()
    bus = Ambience.MUSIC
    volume_db = -7.0
    finished.connect(_on_finished)

func choose(index: int) -> void:
    current = posmod(index, TRACKS.size())
    stop()
    stream = TRACKS[current][2]
    paused = false
    at_end = false
    _held_seconds = 0.0
    _seek_on_resume = false
    # A no-output session still exposes the catalogue and controls. Avoid
    # allocating Ogg decoders whose last audio callback might never run.
    if has_output:
        stream_paused = false
        play()
    changed.emit()

func toggle() -> void:
    if at_end:
        choose(0)
        return
    if not paused:
        _held_seconds = position_seconds()
        paused = true
        if has_output:
            stream_paused = true
    else:
        paused = false
        if has_output:
            stream_paused = false
            if _seek_on_resume:
                seek(_held_seconds)
        _seek_on_resume = false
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
    if paused:
        return _held_seconds
    return stream.get_length() if at_end else clampf(get_playback_position(), 0.0, stream.get_length())

func wind(seconds: float) -> void:
    if stream == null:
        return
    var target := clampf(seconds, 0.0, maxf(0.0,stream.get_length()-0.1))
    if paused:
        # Some backends ignore seek until mixing resumes. The readout and
        # consecutive key presses must follow the user's requested position.
        _held_seconds = target
        _seek_on_resume = true
        return
    if at_end:
        choose(current)
    if has_output:
        seek(target)

static func clock(seconds: float) -> String:
    return "%02d:%02d" % [floori(seconds/60.0), floori(seconds)%60]

func _exit_tree() -> void:
    stop()
    stream = null
