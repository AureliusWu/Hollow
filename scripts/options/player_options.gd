extends RefCounted
## Device preferences are independent of the case record and survive a case restart.
const PATH := "user://player-options.cfg"
const DEFAULTS := {
    "window": 0, "quality": 1, "volume": 3, "sensitivity": 2,
    "fov": 1, "text": 0, "motion": 0, "voice": 0, "contrast": 0,
    "music": 3, "ambient": 3, "portraits": 0
}
const VALUES := {
    "window": ["窗口", "无边框全屏"],
    "quality": ["流畅", "标准", "精细"],
    "volume": ["静音", "25%", "50%", "75%", "100%"],
    "sensitivity": ["0.5 倍", "0.75 倍", "1 倍", "1.25 倍", "1.6 倍"],
    "fov": ["62°", "72°", "82°", "92°"],
    "text": ["标准", "大字", "特大"],
    "motion": ["正常", "减少镜头运动"],
    "voice": ["字幕与音效", "系统中文朗读与字幕"],
    "contrast": ["标准", "增强"],
    "music": ["静音", "25%", "50%", "75%", "100%"],
    "ambient": ["静音", "25%", "50%", "75%", "100%"],
    "portraits": ["现场近景", "现场半身"]
}
const LABELS := {
    "window": "显示模式", "quality": "画面质量", "volume": "总音量",
    "sensitivity": "鼠标灵敏度", "fov": "视野", "text": "阅读字号",
    "motion": "动态效果", "voice": "广播读白", "contrast": "界面对比度",
    "music": "配乐音量", "ambient": "环境音量", "portraits": "问话画面"
}
var values: Dictionary = DEFAULTS.duplicate()
var voice_id := ""
var allow_disk := false

func initialize(enabled: bool) -> void:
    allow_disk = enabled
    if not enabled:
        return
    var cfg := ConfigFile.new()
    if FileAccess.file_exists(PATH) and cfg.load(PATH) == OK:
        for key in DEFAULTS:
            var raw: Variant = cfg.get_value("options", key, DEFAULTS[key])
            if raw is int and raw >= 0 and raw < VALUES[key].size():
                values[key] = raw
    if DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
        var voices := DisplayServer.tts_get_voices_for_language("zh")
        if not voices.is_empty():
            voice_id = str(voices[0])
    if voice_id.is_empty():
        values.voice = 0

func cycle(key: String, direction := 1) -> void:
    if VALUES.has(key):
        values[key] = posmod(int(values[key]) + direction, VALUES[key].size())

func persist() -> bool:
    if not allow_disk:
        return true
    var cfg := ConfigFile.new()
    for key in DEFAULTS:
        cfg.set_value("options", key, values[key])
    return cfg.save(PATH) == OK

func body_size() -> int:
    return 18 + int(values.text) * 3

func apply_to_player(player: CharacterBody3D, camera: Camera3D) -> void:
    player.reset_lens()
    player.set("reduced_motion", values.motion == 1)
    player.set("look_sensitivity", 0.0021 * [0.5, 0.75, 1.0, 1.25, 1.6][values.sensitivity])
    camera.fov = [62.0, 72.0, 82.0, 92.0][values.fov]

func apply_to_window(window: Window, change_mode := false) -> void:
    if DisplayServer.get_name() == "headless":
        return
    if change_mode and allow_disk:
        var wanted := Window.MODE_FULLSCREEN if values.window == 1 else Window.MODE_WINDOWED
        if window.mode != wanted:
            window.mode = wanted
    var forward := RenderingServer.get_current_rendering_method() == "forward_plus"
    # Compatibility has no FXAA. Use 2x MSAA there for Standard and 4x for Fine.
    if forward:
        window.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if values.quality == 1 else Viewport.SCREEN_SPACE_AA_DISABLED
        window.msaa_3d = Viewport.MSAA_2X if values.quality == 2 else Viewport.MSAA_DISABLED
        window.scaling_3d_scale = 0.75 if values.quality == 0 else 1.0
    else:
        window.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][values.quality]
    var bus := AudioServer.get_bus_index("Master")
    AudioServer.set_bus_mute(bus, values.volume == 0)
    AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(0.01, float(values.volume) * 0.25)))

func speak(words: String) -> void:
    if values.voice == 1 and values.volume > 0 and not voice_id.is_empty():
        DisplayServer.tts_speak(words, voice_id, int(values.volume) * 17, 0.95, 0.93, 717, true)

func stop_voice() -> void:
    if not voice_id.is_empty() and values.voice == 1 and DisplayServer.tts_is_speaking():
        DisplayServer.tts_stop()
