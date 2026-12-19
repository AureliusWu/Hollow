extends RefCounted
## The ticket index and two-track scope share adjustable, keyboard-accessible rows.
const Ink = preload("res://scripts/ui/ink.gd")
const Scope = preload("res://scripts/ui/oscilloscope.gd")
const Case = preload("res://scripts/case/return_file.gd")
var selectors: Array[Button] = []
var scope: Control
var feedback: Label

func _knob(parent: Control, label: String, step: Callable) -> Button:
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 8)
    parent.add_child(row)
    var center: Button
    for i in [-1, 0, 1]:
        var b := Button.new()
        Ink.button(b, 18, 45)
        b.alignment = HORIZONTAL_ALIGNMENT_CENTER
        row.add_child(b)
        if i == 0:
            b.text = label
            b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
            b.pressed.connect(step.bind(1))
            b.gui_input.connect(_adjust.bind(b, step))
            selectors.append(b)
            center = b
            if selectors.size() == 1:
                b.grab_focus()
        else:
            b.text = "−" if i < 0 else "＋"
            b.custom_minimum_size.x = 54
            b.focus_mode = Control.FOCUS_NONE
            b.pressed.connect(step.bind(i))
    return center

func _adjust(event: InputEvent, button: Button, step: Callable) -> void:
    if event is InputEventKey and event.pressed and event.keycode in [KEY_LEFT, KEY_RIGHT]:
        button.accept_event()
        step.call(-1 if event.keycode == KEY_LEFT else 1)

func _feedback(parent: Control) -> void:
    feedback = Ink.label(parent, "", 16, Ink.CYAN)
    feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    feedback.custom_minimum_size.y = 30

func show_ticket(parent: Control, adjust: Callable) -> void:
    selectors.clear()
    for index in 3:
        _knob(parent, "", adjust.bind(index))
    _feedback(parent)

func set_ticket(picks: Array, error := "") -> void:
    for i in picks.size():
        selectors[i].text = str(Case.FIELDS[i]) + "     /     " + str(Case.OPTIONS[i][picks[i]])
    _status(error if error != "" else "用左右键或两侧的加减键调整。Tab 切换索引。", error != "")

func show_tape(parent: Control, adjust: Callable) -> void:
    selectors.clear()
    scope = Scope.new()
    parent.add_child(scope)
    _knob(parent, "", adjust)
    _feedback(parent)

func set_tape(offset: int, error := "") -> void:
    scope.offset = offset
    scope.queue_redraw()
    selectors[0].text = "移动返送轨     /     %+d 格" % offset
    var distance := absi(Case.TRACK_OFFSET - offset)
    var caption := "三个敲击标记已重合，可以核准并回放。" if distance == 0 else "返送轨比来电%s %d 格。" % ["早" if offset < Case.TRACK_OFFSET else "晚", distance]
    _status(error + caption, error != "")

func _status(words: String, failed: bool) -> void:
    feedback.text = words
    feedback.add_theme_color_override("font_color", Ink.DANGER if failed else Ink.CYAN)
