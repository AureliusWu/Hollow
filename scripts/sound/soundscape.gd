extends Node
## Two alternating music beds, one layer of rain and a real, positional radio.
## The 1804 melodies are rendered offline. Rain and the cassette foley are independent.
const Landmarks = preload("res://scripts/landmarks.gd")
const NearField = preload("res://scripts/sound/slice_emitter.gd")
const CUES := {
    "empty_bench": preload("res://assets/sound/street/empty_bench.wav"),
    "between_columns": preload("res://assets/sound/v51_between_the_columns.wav"),
    "copy_at_closing": preload("res://assets/sound/carbon_copy_at_closing.wav"),
    "letter": preload("res://assets/sound/letter.ogg"),
    "tins": preload("res://assets/sound/tins.ogg"),
    "brass": preload("res://assets/sound/brass.ogg"),
    "coil": preload("res://assets/sound/coil.ogg"),
    "darkroom": preload("res://assets/sound/darkroom.ogg"),
    "ferryman": preload("res://assets/sound/ferryman.ogg"),
    "classroom": preload("res://assets/sound/classroom.ogg"),
    "after_rain": preload("res://assets/sound/after_rain.ogg"),
    "carbon": preload("res://assets/sound/carbon.ogg")
}
const STREET = preload("res://assets/sound/gutters.ogg")
const ROOM = preload("res://assets/sound/on_glass.ogg")
const RELAY = preload("res://assets/sound/signal.ogg")
const MUSIC := "Hollow Music"
const AIR := "Hollow Air"
const EFFECTS := "Hollow Effects"
const SILENT := -74.0
var beds: Array[AudioStreamPlayer] = []
var weather: Array[AudioStreamPlayer] = []
var near_field := NearField.new()
var speaker: AudioStreamPlayer3D
var slot := 0
var tune := ""
var playing_in := ""
var seen := {}
var title_gap := 0.0
var replay_time := 0.0
var duck := 0.0
var open_air := false
var settled := false
var active := true
var fading := false

static func _bus(label: String, amount: int) -> void:
    var id := AudioServer.get_bus_index(label)
    if id < 0:
        id = AudioServer.bus_count
        AudioServer.add_bus()
        AudioServer.set_bus_name(id, label)
    AudioServer.set_bus_mute(id, amount == 0)
    AudioServer.set_bus_volume_db(id, linear_to_db(maxf(0.01, amount * 0.25)))

static func mix(settings: Dictionary) -> void:
    _bus(MUSIC, settings.music)
    _bus(AIR, settings.ambient)
    _bus(EFFECTS, settings.get("effects",3))

func _ready() -> void:
    active = preload("res://scripts/sound/output.gd").available()
    for i in 2:
        var voice := AudioStreamPlayer.new()
        voice.bus = MUSIC
        voice.volume_db = SILENT
        add_child(voice)
        beds.append(voice)
        var rain := AudioStreamPlayer.new()
        rain.bus = AIR
        rain.volume_db = SILENT
        var clip := (STREET if i == 0 else ROOM).duplicate() as AudioStreamOggVorbis
        clip.loop = true
        rain.stream = clip
        add_child(rain)
        if active:
            rain.play(0.0 if i == 0 else 7.17)
        weather.append(rain)
    speaker = AudioStreamPlayer3D.new()
    speaker.bus = MUSIC
    speaker.stream = RELAY
    speaker.unit_size = 5.4
    speaker.max_distance = 32
    speaker.volume_db = -12
    add_child(speaker)
    add_child(near_field)
    set_process(active)

func reset() -> void:
    near_field.select_zone("", false, false)
    seen.clear()
    replay_time = 0
    settled = false
    playing_in = ""
    speaker.stop()
    cue("")

func studio() -> void:
    near_field.select_zone("", false, false)
    playing_in = "listening"
    cue("")
    for bed in beds:
        bed.stop()
    for layer in weather:
        layer.volume_db = SILENT
        layer.stream_paused = true

func cover() -> void:
    near_field.select_zone("", false, false)
    title_gap = 0.0
    playing_in = "title"
    open_air = true
    cue("letter")

func enter(area: String, eerie: bool, resolved: bool) -> void:
    if playing_in == area and settled == resolved:
        return
    speaker.stop()
    stop_street_cue()
    replay_time = 0
    open_air = area in ["street", "ferry"]
    playing_in = area
    settled = resolved
    near_field.select_zone(area, resolved, active)
    near_field.duck_to(duck)
    var next := ""
    if not resolved and not seen.has(area):
        next = {"school":"classroom","ferry":"ferryman","studio":"darkroom",
            "shop":"tins","post":"brass","radio":"coil"}.get(area,"")
        if not next.is_empty():
            seen[area] = true
    if area == "street" and not resolved and not eerie and not seen.has("pa"):
        speaker.position = Landmarks.RELAY_POLE + Landmarks.RELAY_HORN
        replay_time = 0.8
    if not (resolved and tune in ["after_rain", "carbon"]):
        cue(next)

func ending(outcome: String) -> void:
    if outcome == "":
        return
    settled = true
    near_field.select_zone("", true, false)
    replay_time = 0
    speaker.stop()
    cue("after_rain" if outcome == "end_air" else "carbon")

func ledger_opened() -> void:
    if playing_in == "shop" and not settled and not seen.has("ledger_score"):
        seen["ledger_score"] = true
        cue("between_columns")

func cue(key: String) -> void:
    if key == tune and (key.is_empty() or beds[slot].playing):
        return
    tune = key
    if key.is_empty():
        return
    slot = 1 - slot
    var voice := beds[slot]
    voice.stop()
    voice.stream = CUES[key]
    voice.volume_db = -32.0
    if active:
        voice.play()

func stop_street_cue() -> void:
    for layer in beds:
        if layer.stream==CUES.empty_bench: layer.stop()
    if tune=="empty_bench": tune=""

func listen(is_listening: bool, is_reading: bool) -> void:
    duck = -29.0 if is_listening else (-7.0 if is_reading else 0.0)
    near_field.duck_to(duck)
    if speaker.playing:
        speaker.volume_db = -12.0 + duck

func _process(dt: float) -> void:
    if playing_in == "title" and not beds[slot].playing and not fading:
        title_gap += dt
        if title_gap > 13.0:
            title_gap = 0
            cue("letter")
    if replay_time > 0 and not fading and duck == 0.0:
        replay_time -= dt
        if replay_time <= 0:
            seen["pa"] = true
            speaker.volume_db = -12.0
            speaker.play()
    for i in 2:
        var voice := beds[i]
        if voice.playing:
            var gain := -7.0 if playing_in == "title" or settled else -12.0
            var target := gain + duck if slot == i and tune != "" and not fading else SILENT
            voice.volume_db = move_toward(voice.volume_db, target, dt * (220.0 if fading else 26.0))
            if voice.volume_db <= SILENT:
                voice.stop()
        var rain := weather[i]
        var outside := i == 0
        var level := -12.0 if outside else -19.0
        if open_air != outside or settled or fading or playing_in == "listening":
            level = SILENT
        elif duck < -10:
            level -= 10
        rain.volume_db = move_toward(rain.volume_db, level, dt * (240.0 if fading else 42.0))
        var quiet := rain.volume_db <= SILENT
        if quiet != rain.stream_paused:
            rain.stream_paused = quiet

func _exit_tree() -> void:
    near_field.stop()
    near_field.stream = null
    for player in beds + weather:
        player.stop()
        player.stream = null
    speaker.stop()
    speaker.stream = null
