extends RefCounted
## Optional map pins never unlock evidence or bypass doors. Only keep a pin
## until the selected record is actually added, or the player switches routes.
const Circuit = preload("res://scripts/lines/circuit.gd")
const Roll = preload("res://scripts/darkroom/roll.gd")
const Case = preload("res://scripts/case/return_file.gd")
const L = preload("res://scripts/landmarks.gd")
const Inquiry = preload("res://scripts/inquiry.gd")
const LABELS := {
    "poster": "镇口告示栏", "school": "怀声镇小学", "shop": "吉祥小卖部",
    "ferry": "河埠候船室", "radio": "旧广播站", "shrine": "怀声祠", "phone_whisper": "公用电话",
    "studio": "红星照相馆", "post": "邮政所线务间", "raincoat": "檐下的雨衣"
}
const ITEMS := {
    "shop": [["ledger", L.SHOP_LEDGER, "柜台上的赊账簿"], ["calendar", L.SHOP_CALENDAR, "柜台后方的日历"],
        ["shop_testimony", L.SHOP_WITNESS+Vector3(0,1.42,0), "向吴婶询问赊账"]],
    "school": [["school_register", L.SCHOOL_REGISTER, "讲台上的交接簿"], ["school_notebook", L.SCHOOL_NOTEBOOK, "靠窗的练声簿"]],
    "radio": [["log", L.RADIO_LOG, "值班日志"], ["tape", L.RADIO_TAPE, "录音机"],
        ["broadcast_notice", L.RADIO_NOTICE, "墙上的停播通知"], ["radio_testimony", Vector3(3.35,1.42,0.5), "询问陈站长当夜的录音"]],
    "shrine": [["ritual", L.SHRINE_RITUAL, "侧桌上的封声残页"], ["tablet", L.SHRINE_TABLET, "无名牌位"]],
    "ferry": [["ferry_manifest", L.FERRY_MANIFEST, "夜航登记"]]
}

static func _pin(key: String, zone: String, at: Vector3, title: String, watch := "") -> Dictionary:
    return {"key":key, "zone":zone, "at":at, "name":title, "watch":watch, "detail":"手动标记  ·  "+title+"。打开地图可切回主线。"}

static func choose(key: String, found: Dictionary, finished: bool) -> Dictionary:
    if key in ["wire","wire_station"]:
        return Circuit.next(found,key=="wire_station")
    if key=="post":
        var line := Circuit.next(found)
        if line.get("zone")=="post":
            return line
        return _pin(key,key,Vector3.ZERO,LABELS[key])
    if key == "roll":
        return Roll.next(found)
    if key == "raincoat":
        return _pin(key,"street",L.RAINCOAT,LABELS[key],"" if found.has(key) else key)
    if key == "studio":
        var task := Roll.next(found)
        if task.get("zone") == "studio":
            return task
        return _pin(key, key, Vector3.ZERO, LABELS[key])
    if key == "poster":
        return _pin(key,"street",L.STREET_POSTER,LABELS[key],"" if found.has(key) else key)
    if key == "phone_whisper":
        var letter := Case.allowed("last_letter",found,finished) and not found.has("last_letter")
        var watch := "last_letter" if letter else ("" if found.has(key) else key)
        return _pin(key,"street",L.PUBLIC_PHONE,"公用电话的退币口" if letter else LABELS[key],watch)
    if not ITEMS.has(key):
        return {}
    for item in ITEMS[key]:
        if not found.has(item[0]):
            return _pin(key,key,item[1],item[2],item[0])
    if key == "ferry" and not found.has("ferry_receipt") and Case.allowed("ferry_receipt",found,finished):
        return _pin(key,key,L.FERRY_TRAY,"售票台的回执匣","ferry_receipt")
    if key == "radio":
        if not found.has("withdrawal_note") and Case.allowed("withdrawal_note",found,finished):
            return _pin(key,key,Vector3(3.35,1.42,0.5),"向陈站长出示接诊回执","withdrawal_note")
        if not found.has("return_track") and Case.allowed("return_track",found,finished):
            return _pin(key,key,L.RADIO_TAPE,"录音机的 B 面","return_track")
    if key in ["shop","radio"]:
        var person := "npc_"+key
        for item in Inquiry.FOLLOWUPS[person]:
            if not found.has(item.result) and Inquiry.has_all(found,item.requires):
                return _pin(key,key,ITEMS[key][-1][1],item.label.get_slice(" · ",0),item.result)
    # Later records can still be locked. Allow a visit without exposing them.
    return _pin(key,key,Vector3.ZERO,LABELS[key])
