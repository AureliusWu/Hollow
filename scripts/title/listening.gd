extends VBoxContainer
## A player separate from the investigation. No save slot or story unlocks.
const Ink = preload("res://scripts/ui/ink.gd")
const Reel = preload("res://scripts/sound/reel.gd")
const Face = preload("res://scripts/title/reel_face.gd")
var player := Reel.new()
var face := Face.new()
var rows: Array[Button] = []
var toggle: Button
var seekbar: HSlider

func build(preferences: RefCounted, close: Callable) -> void:
    size_flags_horizontal = Control.SIZE_EXPAND_FILL
    add_theme_constant_override("separation",4)
    add_child(player)
    face.setup(player,preferences.values.motion == 1)
    add_child(face)
    seekbar = HSlider.new()
    seekbar.step = 0.1
    seekbar.custom_minimum_size.y = 24
    seekbar.accessibility_name = "播放位置"
    seekbar.tooltip_text = "点击或拖动进度条。左右键快进、快退 5 秒。"
    seekbar.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    seekbar.value_changed.connect(player.wind)
    add_child(seekbar)
    var bar := HBoxContainer.new()
    bar.add_theme_constant_override("separation",6)
    add_child(bar)
    _key(bar,"上一段",func(): player.choose(player.current-1))
    toggle = _key(bar,"暂停",player.toggle)
    _key(bar,"下一段",func(): player.choose(player.current+1))
    _key(bar,"返回标题",close)
    var silent: bool = preferences.values.music == 0 or preferences.values.volume == 0
    var guide := "当前静音，可在游戏设置中调高总音量和配乐音量。" if silent else "空格  暂停或播放      ← →  快退或快进      ↑ ↓  选择曲目"
    if not player.has_output:
        guide = "未检测到声音输出设备。接好音箱或耳机后重启游戏。"
    Ink.label(self,guide,14,Ink.DANGER if silent or not player.has_output else Ink.MUTED)
    var rack := GridContainer.new()
    rack.columns=2
    rack.add_theme_constant_override("h_separation",8)
    rack.add_theme_constant_override("v_separation",5)
    add_child(rack)
    for i in Reel.TRACKS.size():
        var row := _key(rack,"",player.choose.bind(i))
        row.custom_minimum_size.y=40
        row.add_theme_font_size_override("font_size",15)
        row.alignment = HORIZONTAL_ALIGNMENT_LEFT
        row.accessibility_name = str(Reel.TRACKS[i][0])
        var duration := Ink.label(row,Reel.clock(Reel.TRACKS[i][2].get_length()),14,Ink.MUTED)
        duration.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
        duration.position.x -= 16
        rows.append(row)
    var source := Ink.label(self,"前十曲改编自 John Barrow《Travels in China》1804 年刊本。末两曲为走访短曲。",14,Ink.MUTED)
    source.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    player.changed.connect(_refresh)
    player.choose(0)
    toggle.grab_focus()

func _key(parent_node: Node, label: String, action: Callable) -> Button:
    var key := Button.new()
    key.text = label
    Ink.button(key,16,34)
    key.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    key.alignment = HORIZONTAL_ALIGNMENT_CENTER
    key.pressed.connect(action)
    parent_node.add_child(key)
    return key

func _refresh() -> void:
    seekbar.max_value = player.stream.get_length()
    toggle.text = "从头播放" if player.at_end else ("播放" if player.paused else "暂停")
    for i in rows.size():
        var row := rows[i]
        var mark := player.current == i
        row.text = "%02d     "%[i+1]+str(Reel.TRACKS[i][0])+("   ·   当前" if mark else "")
        row.add_theme_color_override("font_color",Ink.GOLD if mark else Ink.TEXT)
    face.queue_redraw()

func _input(event: InputEvent) -> void:
    if not is_visible_in_tree() or event is not InputEventKey or not event.pressed:
        return
    match event.keycode:
        KEY_LEFT, KEY_RIGHT:
            player.wind(player.position_seconds() + (-5.0 if event.keycode==KEY_LEFT else 5.0))
        KEY_SPACE:
            if not event.echo:
                player.toggle()
        _:
            return
    get_viewport().set_input_as_handled()

func _process(_delta: float) -> void:
    seekbar.set_value_no_signal(player.position_seconds())
