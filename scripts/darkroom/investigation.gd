extends RefCounted
## The branch is open before and after the broadcast. Transient exposure and
## cursor state die with a panel. Only earned records enter the durable file.
const Roll = preload("res://scripts/darkroom/roll.gd")
const Enlarger = preload("res://scripts/darkroom/enlarger.gd")
const Lightbox = preload("res://scripts/darkroom/lightbox.gd")
const Ink = preload("res://scripts/ui/ink.gd")
var game
var device: Enlarger
var plate: Lightbox
var prompt: Label
var inspect: Button
var frame_index := -1
var locked := false

func _init(parent) -> void:
    game = parent

func _archive(id: String) -> bool:
    if not Roll.eligible(id,game.collected):
        return false
    if game.collected.has(id):
        return true
    game.collected[id] = true
    game._save()
    game._update_location_label()
    game._update_objective()
    return true

func _message(text: String, warning := false) -> void:
    prompt.text = text
    prompt.add_theme_color_override("font_color",Ink.DANGER if warning else Ink.PAPER)

func _pin() -> void:
    if not Roll.next(game.collected).is_empty():
        game._track_location("roll")
    else:
        game._close_modal()

func _read(id: String, follow := true) -> void:
    var clue: Dictionary = Roll.RECORDS[id]
    if id == "lab_envelope":
        game.archive.read(id)
    else:
        game._message(clue.name,clue.text)
    if follow and not Roll.next(game.collected).is_empty():
        game._add_button(game.modal_stack,"沿着照片的线索走访",_pin)
    if Roll.eligible("patch_link",game.collected):
        game._add_button(game.modal_stack,"回看两张相纸",lightbox.bind(true))

func act(id: String) -> void:
    match id:
        "raincoat":
            if game.current_zone == "street" and _archive("raincoat"):
                game.ambience.effect("drawer")
                _read("raincoat")
        "lab_envelope":
            if game.current_zone == "studio" and _archive("lab_envelope"):
                var tag: Label3D = game.world.find_child("CollectLabel",true,false)
                if tag:
                    tag.text = "底片已取"
                game.ambience.effect("drawer")
                _read("lab_envelope")
        "enlarger": enlarge()
        "lightbox": lightbox(false)

func _need(note: String) -> void:
    game._message("红星照相馆  /  卷三",note)
    game._add_button(game.modal_stack,"标出位置",_pin)

func enlarge() -> void:
    if game.current_zone != "studio":
        return
    if not game.collected.has("lab_envelope"):
        _need("放大机的底片夹是空的。取件台上放着一个没拆封的牛皮纸袋。")
        return
    for i in 2:
        if not game.collected.has(Roll.PRINTS[i]):
            _load_frame(i)
            return
    _need("两张相纸都晾干了。去右边的灯箱比对细节。")
    game._add_button(game.modal_stack,"回看两张相纸",lightbox.bind(true))

func _load_frame(index: int) -> void:
    var stack: Control = game._begin_modal("放大机   /   卷三    ·    第 %s 格" % Roll.NUMBERS[index],false,true)
    game.page = "exposure"
    game.folio.footer.text = "点底片翻面      ← →  调整秒数      Tab  切换操作      Esc  离开"
    frame_index = index
    locked = false
    device = Enlarger.new()
    stack.add_child(device)
    device.setup(index,game.options.values.motion == 1)
    device.turned.connect(_exposure_caption)
    device.adjusted.connect(func(_seconds: int): _exposure_caption())
    prompt = game._add_text(stack,"")
    _exposure_caption()
    var bar := _row(stack)
    _control(bar,"翻转底片",device.turn)
    _control(bar,"－   一秒",device.move.bind(-1))
    _control(bar,"＋   一秒",device.move.bind(1))
    inspect = _control(bar,"按下快门",_print)
    inspect.grab_focus()
    game._add_button(stack,"重读试条笔记",_show_note)

func _show_note() -> void:
    if game.page == "exposure":
        _message("试条笔记    /    边号正读。每档两秒，06 号用三档，08 号少一档。")

func _exposure_caption() -> void:
    _message("每档两秒。06 号三档，08 号少一档。   ·   %s   /   %d 秒" % [
        "边号正读" if device.emulsion_down else "边号反读", device.seconds])

func _print() -> void:
    if locked or game.page != "exposure" or game.current_zone != "studio" or not is_instance_valid(device):
        return
    var id: String = Roll.PRINTS[frame_index]
    if not Roll.eligible(id,game.collected) or game.collected.has(id):
        return
    var error := device.expose()
    game.ambience.effect("drawer")
    if not error.is_empty():
        _message(error,true)
        return
    if not _archive(id):
        return
    locked = true
    _message("已收录    /    "+str(Roll.RECORDS[id].name)+"     ·     "+str(Roll.RECORDS[id].text))
    var physical: Node = game.world.find_child("Print%d"%frame_index,true,false)
    if physical:
        physical.get_node("Photo").visible = true
        physical.get_node("Placeholder").visible = false
    device.mouse_filter = Control.MOUSE_FILTER_IGNORE
    for b in inspect.get_parent().get_children():
        if b != inspect:
            b.visible = false
    inspect.pressed.disconnect(_print)
    if Roll.eligible("patch_link",game.collected):
        inspect.text = "拿到灯箱旁比对"
        inspect.pressed.connect(_pin)
    else:
        inspect.text = "换下一格底片"
        inspect.pressed.connect(enlarge)
    game.folio.footer.text = "Enter  继续      Esc  离开放大机"
    inspect.grab_focus()
    game.modal_stack.get_child(-1).visible = false

func handle(code: Key) -> bool:
    if game.page == "exposure" and not locked and code in [KEY_LEFT,KEY_RIGHT]:
        device.move(1 if code == KEY_RIGHT else -1)
        return true
    return false

func lightbox(read_only := false) -> void:
    if game.current_zone != "studio" and not read_only:
        return
    if not Roll.eligible("patch_link",game.collected):
        if not read_only:
            _need("需要同一卷的 06、08 两张相纸。先取出底片袋，到左侧的放大机冲印。")
        return
    var done: bool = game.collected.has("coat_route")
    var stack: Control = game._begin_modal("相纸夹   /   七月十八日" if read_only else "对照灯箱   /   七月十八日",false,true)
    game.page = "roll_review" if read_only else "lightbox"
    game.folio.footer.text = "鼠标点取细节     方向键  移动放大镜     Enter  取样     Tab  切换操作     Esc  离开"
    plate = Lightbox.new()
    stack.add_child(plate)
    plate.setup(game.collected,read_only or done)
    plate.picked.connect(_picked)
    prompt = game._add_text(stack,"")
    if read_only or done:
        _message(Roll.RECORDS.coat_route.text if done else "06 号  ·  靠岸        /        08 号  ·  歇业。要比对细节，请使用照相馆的灯箱。")
        if not Roll.next(game.collected).is_empty():
            game._add_button(stack,"沿着照片的线索走访",_pin)
        game._add_button(stack,"收起照片",game._close_modal)
        game.folio.footer.text = "移动鼠标或用方向键放大细节       Tab  切换操作       Esc  收起"
        return
    _refresh_box(stack)

func _progress() -> int:
    var count := 0
    for id in Roll.LINKS:
        if game.collected.has(id):
            count += 1
    return count

func _refresh_box(stack: Control) -> void:
    var ready := _progress() == 2
    _message("已核对两处细节。用照片回答最后一个问题。" if ready else plate.describe())
    inspect = game._add_button(stack,"写下比对结论" if ready else "核对两处细节    ·    已归档 %d / 2" % _progress(),_compare)
    if not ready:
        game._add_button(stack,"查看师傅的提示",_hint)
    game._add_button(stack,"离开灯箱",game._close_modal)

func _picked() -> void:
    _message(plate.describe())
    if -1 not in plate.selected and not plate.keyboard:
        inspect.grab_focus()

func _hint() -> void:
    _message("先找衣服上能认出同一件衣服的标记。再看两张相纸上，是什么把衣服提起来的。")

func _compare() -> void:
    if game.page != "lightbox" or game.current_zone != "studio" or not Roll.eligible("patch_link",game.collected):
        return
    if _progress() == 2:
        _conclusion()
        return
    if -1 in plate.selected:
        _message("每张照片各选一个位置。移动鼠标，放大镜的圆边变成金色时可以取样。",true)
        return
    var link := Roll.link(plate.selected[0],plate.selected[1])
    if link.is_empty():
        _message("这两处讲的不是同一件事。保留一个位置，再换掉另一个。",true)
        return
    if game.collected.has(link):
        _message("这一对已经核实了，试试另一个角度。",true)
        return
    if _archive(link):
        _message(Roll.RECORDS[link].text)
        game.ambience.effect("drawer")
        plate.selected = [-1,-1]
        plate.queue_redraw()
        if _progress() == 2:
            inspect.text = "写下比对结论"
            plate.locked = true
            inspect.grab_focus()
        else:
            inspect.text = "核对两处细节    ·    已归档 1 / 2"

func _conclusion(note := "") -> void:
    var stack: Control = game._begin_modal("借衣处   /   两张相纸")
    game.page = "coat_route"
    if note != "":
        var hint: Label = game._add_text(stack,note)
        hint.add_theme_color_override("font_color",Ink.DANGER)
    game._add_text(stack,"同样的白星补丁。有人从船上拎起它，又有人把它挂在小卖部门口。\n\n照片能证明哪一件事？")
    for i in 3:
        game._add_button(stack,Roll.CHOICES[i],_answer.bind(i))
    game._add_button(stack,"再看灯箱",lightbox.bind(false))

func _answer(choice: int) -> void:
    if game.page != "coat_route" or game.current_zone != "studio" or not Roll.eligible("coat_route",game.collected):
        return
    if choice != 1:
        _conclusion("卷三拍的是十八日清晨。两张相纸里都没看见穿上它的人。")
    elif _archive("coat_route"):
        _read("coat_route")

func interview(stack: Control, person: String) -> void:
    if person != "npc_shop" or not game.collected.has("coat_route"):
        return
    if Roll.eligible("coat_account",game.collected):
        var label := "出示两张相纸  ·  雨衣是借给谁的？"
        game._add_button(stack,label+("  ·  已记录" if game.collected.has("coat_account") else ""),_ask)
    else:
        game._add_text(stack,"另有一笔旧账。核对门外的红雨衣，再问吴婶那天谁来赊账。")

func _ask() -> void:
    if game.current_zone != "shop" or game.active_witness != "npc_shop" or not game.modal.visible:
        return
    if _archive("coat_account"):
        var stack: Control = game._begin_modal(Roll.RECORDS.coat_account.name,true)
        game._add_text(stack,Roll.RECORDS.coat_account.text)
        game._add_button(stack,"继续问话",game._interview.bind("npc_shop"))
        game._add_button(stack,"结束问话",game._close_modal)

func journal(stack: Control) -> void:
    var count := 0
    for id in Roll.IDS:
        if game.collected.has(id):
            count += 1
    game._add_button(stack,"借衣处    /    红星照相馆    %d / 8" % count,_album)

func _album() -> void:
    var stack: Control = game._begin_modal("借衣处  /  卷三")
    var task := Roll.next(game.collected)
    game._add_text(stack,str(task.get("detail","已归档。吴婶把布签缝到了外面。")))
    if not task.is_empty():
        game._add_button(stack,"标记下一站",_pin)
    if Roll.eligible("patch_link",game.collected):
        game._add_button(stack,"放大两张相纸",lightbox.bind(true))
    game._add_button(stack,"返回笔记",game._journal)
    for id in Roll.IDS:
        if game.collected.has(id):
            var label: Label = game._add_text(stack,Roll.RECORDS[id].name)
            Ink.type(label,game.options.body_size()+2,Ink.GOLD,true)
            game._add_text(stack,Roll.RECORDS[id].text)

static func _row(stack: Control) -> HBoxContainer:
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation",8)
    stack.add_child(row)
    return row

func _control(row: HBoxContainer, words: String, callback: Callable) -> Button:
    var button: Button = game._add_button(row,words,callback)
    button.alignment = HORIZONTAL_ALIGNMENT_CENTER
    button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    return button
