extends Node
## Original synthesised ambience. No borrowed tracks or externally licensed sound files.
## Compact, reproducible PCM effects. The worker generates data only.

const SAMPLE_RATE := 16000
const LOOP_SECONDS := 4.0
const ROOM_ZONES := ["street","school","shop","post","radio","studio","ferry","shrine"]
const ROOM_DIR := "res://assets/sound/rooms/"
var ambient_player: AudioStreamPlayer
var event_player: AudioStreamPlayer
var tracks: Dictionary = {}
var tape_tracks: Dictionary = {}
var zone: String = ""
var foley_player: AudioStreamPlayer
var foley := {
    "ledger_leaf": preload("res://assets/sound/v51_ledger_leaf.wav"),
    "paper_cut": preload("res://assets/sound/press_stock.wav"),
    "plug": preload("res://assets/sound/sleeve_contact.wav")
}
var step_distance := 0.0
var left := true
var warmer := Thread.new()

func _ready() -> void:
    foley_player = AudioStreamPlayer.new()
    foley_player.name = "FootstepsAndObjects"
    foley_player.bus = "Hollow Effects"
    foley_player.volume_db = -12.0
    add_child(foley_player)
    ambient_player = AudioStreamPlayer.new()
    ambient_player.name = "AmbientBed"
    ambient_player.bus = "Hollow Air"
    ambient_player.volume_db = -15.0
    add_child(ambient_player)

    event_player = AudioStreamPlayer.new()
    event_player.name = "UncannySting"
    event_player.bus = "Hollow Effects"
    event_player.volume_db = -12.0
    add_child(event_player)
    set_process(false)

func play_zone(new_zone: String) -> void:
    if new_zone not in ROOM_ZONES:
        push_error("No authored room tone: "+new_zone)
        return
    if new_zone == zone and ambient_player.playing:
        return
    # Bake deterministic four-second loops offline. On the old path, a fast
    # doorway could synthesize the same 64,000 samples on both the UI and audio
    # preparation threads. Keep the score, ambience bus and original PCM intact.
    if not tracks.has(new_zone):
        var clip := load(ROOM_DIR+new_zone+".res") as AudioStreamWAV
        if clip == null:
            push_error("Missing room tone: "+new_zone)
            return
        tracks[new_zone] = clip
    var first := zone.is_empty()
    zone = new_zone
    step_distance = 0.0
    if first and preload("res://scripts/sound/output.gd").available():
        if warmer.start(_prepare, Thread.PRIORITY_LOW) == OK:
            set_process(true)
    ambient_player.stop()
    ambient_player.stream = tracks[zone]
    ambient_player.volume_db = -18.0 if zone == "shrine" else -16.0
    _start(ambient_player)

# Precompute remaining narrative one-shots while the player explores.
static func _prepare() -> Dictionary:
    var bank := {}
    for cue in ["tape_leader", "tape_line", "tape_echo", "tape_stop"]:
        bank[cue] = _make_clip(cue, 2.4, false)
    bank.transmission = _make_clip("transmission", 2.25, false)
    bank.last_call = _make_clip("last_call", 3.0, false)
    return bank

func _process(_delta: float) -> void:
    if warmer.is_alive():
        return
    set_process(false)
    var bank: Dictionary = warmer.wait_to_finish()
    for key in bank:
        if key.begins_with("tape_"):
            tape_tracks[key] = bank[key]
        else:
            tracks[key] = bank[key]

func _start(channel: AudioStreamPlayer) -> void:
    # With no output device, retain the PCM and stream state for validation
    # without allocating asynchronous playback that can outlive a short test.
    if preload("res://scripts/sound/output.gd").available():
        channel.play()

func _exit_tree() -> void:
    if warmer.is_started():
        warmer.wait_to_finish()
    for channel in [ambient_player, event_player, foley_player]:
        if is_instance_valid(channel):
            channel.stop()
            channel.stream = null

func play_radio_anomaly() -> void:
    event_player.stop()
    event_player.volume_db = -11.0
    if not tracks.has("transmission"):
        tracks.transmission = _make_clip("transmission", 2.25, false)
    event_player.stream = tracks.transmission
    _start(event_player)

func play_last_call() -> void:
    event_player.stop()
    if not tracks.has("last_call"):
        tracks.last_call = _make_clip("last_call", 3.0, false)
    event_player.stream = tracks.last_call
    _start(event_player)

func play_tape_stage(kind: String) -> void:
    # One original non-vocal texture per narrative beat, cached across replays.
    if not kind.begins_with("tape_"):
        return
    if not tape_tracks.has(kind):
        tape_tracks[kind] = _make_clip(kind, 2.4, false)
    event_player.stop()
    event_player.stream = tape_tracks[kind]
    event_player.volume_db = -11.0
    _start(event_player)

func stop_tape() -> void:
    if event_player != null:
        event_player.stop()

func walk(distance: float) -> void:
    step_distance += distance
    if step_distance < 1.58:
        return
    step_distance = 0.0
    left = not left
    var ground := "shoe" if zone in ["street", "shop", "school"] else "board"
    effect(ground + ("_a" if left else "_b"))

func effect(kind: String) -> void:
    if not foley.has(kind):
        var duration := 0.24
        if kind == "drawer":
            duration = 0.63
        elif kind == "transmit":
            duration = 1.5
        foley[kind] = _make_clip(kind, duration, false)
    foley_player.stop()
    # Environment slider also silences this optional archive-paper effect.
    foley_player.bus = "Hollow Air" if kind == "ledger_leaf" else "Hollow Effects"
    foley_player.stream = foley[kind]
    foley_player.volume_db = -15.0 if kind.begins_with("shoe") or kind.begins_with("board") else -10.0
    _start(foley_player)

func relay(bits: Array) -> void:
    if bits.is_empty() or bits.size()>3:
        return
    var key := "relay"+str(bits)
    if not foley.has(key):
        foley[key]=preload("res://scripts/sound/relay.gd").render(bits)
    event_player.stop()
    event_player.stream=foley[key]
    event_player.volume_db=-6.
    _start(event_player)

func knocks(shift: int) -> void:
    # Two recordings of the same impacts. Match the exact scope markers.
    var key := "knock_" + str(shift)
    if not foley.has(key):
        var data := PackedByteArray()
        data.resize(SAMPLE_RATE * 2 * 3)
        var rng := RandomNumberGenerator.new()
        rng.seed = 317
        for track in 2:
            for tick in [9, 13, 19]:
                var first := int((tick + shift * track) * 0.105 * SAMPLE_RATE)
                var noise := 0.0
                for n in 2500:
                    var t := float(n) / SAMPLE_RATE
                    var index := 2 * (first + n)
                    noise = lerpf(noise, rng.randf_range(-1.0, 1.0), 0.33)
                    var thud := (0.60 * noise + 0.22 * sin(t * (720.0 if track else 880.0))) * exp(-34 * t)
                    data.encode_s16(index, clampi(data.decode_s16(index) + int(23600 * thud), -32767, 32767))
        var recording := AudioStreamWAV.new()
        recording.data = data
        recording.format = AudioStreamWAV.FORMAT_16_BITS
        recording.mix_rate = SAMPLE_RATE
        foley[key] = recording
    event_player.stop()
    event_player.stream = foley[key]
    event_player.volume_db = -9
    _start(event_player)

static func _make_clip(kind: String, seconds: float, loop: bool) -> AudioStreamWAV:
    var length: int = int(SAMPLE_RATE * seconds)
    var data := PackedByteArray()
    data.resize(length * 2)
    var rng := RandomNumberGenerator.new()
    rng.seed = 20030717 + absi(hash(kind)) % 2003
    var noise_state: float = 0.0
    for i in range(length):
        var t: float = float(i) / float(SAMPLE_RATE)
        noise_state = noise_state * 0.965 + rng.randf_range(-1.0, 1.0) * 0.035
        var sound: float = 0.0
        match kind:
            "ferry":
                # Waves washing against timber and rain tapping the iron awning.
                sound = (0.29 + 0.14 * sin(3.35 * t) + 0.09 * sin(1.51 * t)) * noise_state
                sound += 0.032 * rng.randf_range(-1, 1) * pow(maxf(sin(6.0 * t), 0.0), 4)
            "post":
                # Slow fan and a rain leak hitting the metal sill.
                var beat := fmod(t+.153,2.)
                sound=.19*noise_state+.028*sin(TAU*50.*t)*(.82+.18*sin(PI*t))
                sound+=.42*noise_state*exp(-43.*beat)
            "plug", "paper_cut", "open_line":
                var strike := .029 if kind=="plug" else .053
                var force := exp(-92.*absf(t-strike))+.56*exp(-69.*absf(t-strike-.073))
                sound=(.81*noise_state+.128*sin(875.*t))*force
                if kind=="paper_cut":
                    sound+=.46*noise_state*exp(-18.*absf(t-.103))
                elif kind=="open_line":
                    sound+=.29*rng.randf_range(-1.,1.)*sin(PI*t/seconds)
            "dial":
                var delta := absf(t - 0.051)
                sound = (0.53 * rng.randf_range(-1.0, 1.0) + 0.20 * noise_state) * exp(-152.0 * delta)
            "drawer":
                sound = 0.48 * noise_state * sin(PI * t / seconds)
                sound += 0.52 * rng.randf_range(-1.0, 1.0) * exp(-90.0 * absf(t - 0.43))
            "shoe_a", "shoe_b", "board_a", "board_b":
                var heel := 0.041 if kind.ends_with("_a") else 0.052
                var decay := exp(-33 * absf(t - heel)) + 0.44 * exp(-40 * absf(t - heel - 0.09))
                sound = decay * (1.17 * noise_state + rng.randf_range(-0.067, 0.067))
                if kind.begins_with("board"):
                    sound += decay * 0.10 * sin(t * (782.0 - 435.0 * t))
            "transmit":
                sound = 0.20 * noise_state + 0.13 * rng.randf_range(-1.0, 1.0) * (1.0 - t / seconds)
            "street":
                # A distant electrical mains hum and cicada-like evening shimmer.
                var cicada: float = sin(TAU * 2380.0 * t) * sin(TAU * 9.2 * t)
                var pulse: float = pow(maxf(0.0, sin(TAU * 0.37 * t)), 2.0)
                sound = 0.17 * noise_state + 0.042 * sin(TAU * 60.0 * t)
                sound += 0.075 * cicada * pulse
            "studio":
                # A slow extractor, an old ballast and the drip tray.
                var pulse := exp(-16.0 * fmod(t, 2.0))
                sound = 0.19 * noise_state + 0.031 * sin(TAU * 50.0 * t)
                sound += 0.14 * pulse * noise_state + 0.012 * sin(TAU * 101.0 * t)
            "shop":
                # Rotary fan, old refrigerator and fluorescent light ballast.
                var rotary: float = 0.65 + 0.35 * sin(TAU * 4.7 * t)
                sound = 0.28 * noise_state + 0.078 * sin(TAU * 51.0 * t) * rotary
                sound += 0.035 * sin(TAU * 118.0 * t)
            "radio":
                # Low electronic room tone with irregular amplitude-modulated interference.
                var crackle: float = pow(maxf(0.0, sin(TAU * 3.7 * t)), 18.0)
                sound = 0.18 * noise_state + 0.066 * sin(TAU * 63.0 * t)
                sound += crackle * 0.12 * rng.randf_range(-1.0, 1.0)
            "school":
                var fan_pulse: float = 0.64 + 0.36 * sin(TAU * 3.3 * t)
                sound = 0.18 * noise_state + 0.055 * sin(TAU * 49.8 * t) * fan_pulse
                sound += 0.025 * sin(TAU * 2100.0 * t) * maxf(0.0, sin(TAU * 0.53 * t))
            "shrine":
                # Distant wind and a slightly detuned low drone.
                sound = 0.45 * noise_state + 0.055 * sin(TAU * 75.5 * t)
                sound += 0.058 * sin(TAU * 76.1 * t)
            "tape_leader":
                # Mechanical spool wobble and subtle tape hiss.
                sound = 0.10 * noise_state + 0.040 * sin(TAU * 46.0 * t)
                sound += 0.025 * sin(TAU * 6.3 * t) * sin(TAU * 120.0 * t)
            "page":
                var brush := exp(-pow((t-0.083)*23.0,2.0))
                var flick := exp(-pow((t-0.045)*106.0,2.0))
                sound = 0.36 * noise_state * brush + (0.043*brush+0.15*flick)*rng.randf_range(-1,1)
            "tape_line":
                # The monitor's vacant carrier: quiet ticks, not a human voice.
                var tick: float = pow(maxf(0.0, sin(TAU * 2.15 * t)), 30.0)
                sound = 0.17 * noise_state + 0.06 * sin(TAU * 117.0 * t)
                sound += tick * 0.12 * rng.randf_range(-1.0, 1.0)
            "tape_echo":
                # Detuned carrier and air between syllables; no spoken performance.
                var pulse: float = 0.6 + 0.4 * sin(TAU * 1.65 * t)
                sound = pulse * (0.18 * noise_state + 0.065 * sin(TAU * 181.0 * t))
                sound += 0.025 * sin(TAU * 182.6 * t)
            "tape_stop":
                # A click and a quickly fading motor winding down.
                var fade: float = pow(maxf(0.0, 1.0 - t / seconds), 2.5)
                sound = fade * (0.24 * noise_state + 0.09 * sin(TAU * (64.0 - 13.0 * t) * t))
            "transmission":
                # A short interrupted broadcast. Intentionally non-verbal.
                var fade: float = pow(maxf(0.0, 1.0 - t / seconds), 1.8)
                var crackle: float = rng.randf_range(-1.0, 1.0)
                sound = fade * (0.21 * crackle + 0.13 * sin(TAU * 900.0 * t) * sin(TAU * 13.0 * t))
            "last_call":
                # Unsettling radio carrier without human voice imitation.
                var envelope: float = sin(PI * t / seconds)
                sound = envelope * (0.21 * sin(TAU * (140.0 + 21.0 * t) * t))
                sound += envelope * 0.13 * noise_state
            _:
                sound = noise_state * 0.2
        var edge: float = 1.0
        if loop:
            edge = minf(1.0, minf(t, seconds - t) / 0.06)
        else:
            edge = minf(1.0, minf(t / 0.045, (seconds - t) / 0.12))
        var raw_sample: int = int(clampf(sound * edge, -1.0, 1.0) * 32767.0)
        data[i * 2] = raw_sample & 255
        data[i * 2 + 1] = (raw_sample >> 8) & 255
    var result := AudioStreamWAV.new()
    result.mix_rate = SAMPLE_RATE
    result.format = AudioStreamWAV.FORMAT_16_BITS
    result.stereo = false
    result.data = data
    if loop:
        result.loop_mode = AudioStreamWAV.LOOP_FORWARD
        result.loop_begin = 0
        result.loop_end = length
    return result
