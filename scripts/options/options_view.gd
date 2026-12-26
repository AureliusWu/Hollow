extends RefCounted
const Ink = preload("res://scripts/ui/ink.gd")
const Options = preload("res://scripts/options/player_options.gd")

# Both the title and the investigation menu use this same keyboard-operable page.
static func build(parent: VBoxContainer, options: Options, change: Callable, done: Callable, focus: String = "window") -> Button:
    var selected: Button
    # Shared register headings at the title and in the field. Keep display
    # options first so Down/Tab still takes a keyboard player to quality.
    var sections := [
        ["01  /  画面与阅读",["window","quality","text","contrast","portraits"]],
        ["02  /  行走与镜头",["sensitivity","fov","motion"]],
        ["03  /  监听与字幕",["volume","ambient","effects","music","voice"]]
    ]
    for section in sections:
        var heading := Ink.label(parent,str(section[0]),maxi(14,options.body_size()-2),Ink.GOLD,true)
        heading.name = "RegisterHeading" + str(section[0]).left(2)
        heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        for key in section[1]:
            var row := Button.new()
            var voice_missing: bool = key == "voice" and options.voice_id.is_empty()
            var value := str(Options.VALUES[key][options.values[key]])
            row.text = str(Options.LABELS[key]) + "    /    " + ("未检测到系统中文语音" if voice_missing else value)
            row.name = "Option_" + key
            Ink.button(row, options.body_size() - 1)
            row.disabled = voice_missing
            row.pressed.connect(change.bind(key, 1))
            row.gui_input.connect(_horizontal.bind(row, change, key))
            parent.add_child(row)
            if focus == key and not voice_missing:
                selected = row
    var back := Button.new()
    back.text = "完成设置"
    Ink.button(back, options.body_size())
    back.pressed.connect(done)
    parent.add_child(back)
    var reset := Button.new()
    reset.text = "恢复默认设置"
    Ink.button(reset, options.body_size() - 1)
    reset.pressed.connect(change.bind("reset", 0))
    parent.add_child(reset)
    if selected == null:
        selected = reset
    selected.grab_focus()
    return selected

static func _horizontal(event: InputEvent, row: Button, change: Callable, key: String) -> void:
    if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_LEFT, KEY_RIGHT]:
        row.accept_event()
        change.call(key, 1 if event.keycode == KEY_RIGHT else -1)
