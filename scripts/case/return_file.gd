extends RefCounted
## The return slip is a second chain of proof. "finished" retains its legacy
## meaning: the four-clue timeline, not the decision about correcting the record.
const Circuit = preload("res://scripts/lines/circuit.gd")
const Roll = preload("res://scripts/darkroom/roll.gd")
const L = preload("res://scripts/landmarks.gd")
const Inquiry = preload("res://scripts/inquiry.gd")
const FIELDS := ["学生证号", "航次", "送达点"]
const OPTIONS := [["071", "017", "107"], ["常班一号", "加班二号", "救护三号"], ["东岸卫生院", "西埠车站", "镇小门房"]]
const MATCH := [1, 2, 0]
const TRACK_OFFSET := 3
const ANSWERS := [
    "A. 赊账那天，小禾本人回到了镇上",
    "B. 内线录音里是小禾，那晚她还在镇上",
    "C. 学校发的证号对上了。小禾当晚在东岸见到了家人",
]
const ENDINGS := ["end_paper", "end_air"]
const REQUIREMENTS := {
    "ferry_receipt": ["school_register", "ferry_manifest"],
    "withdrawal_note": ["ferry_receipt"],
    "return_track": ["withdrawal_note"],
    "return_verified": ["return_track", "ferry_receipt", "school_register"],
    "end_paper": ["return_verified"],
    "end_air": ["return_verified"],
    "last_letter": ["broadcast_crosscheck", "ledger_crosscheck", "voice_boundary", "notice_crosscheck", "ritual_boundary"]
}
const ZONES := {"street": "怀声镇", "shop": "吉祥小卖部", "radio": "旧广播站",
    "school": "怀声镇小学", "shrine": "怀声祠", "ferry": "河埠候船室", "studio": "红星照相馆", "post": "邮政所线务间"}
const DOORS := {"shop": L.SHOP_DOOR, "radio": L.RADIO_DOOR, "school": L.SCHOOL_DOOR,
    "shrine": L.SHRINE_DOOR, "ferry": L.FERRY_DOOR, "studio": L.STUDIO_DOOR, "post": L.POST_DOOR}
const EXITS := {"shop": L.SHOP_EXIT, "radio": L.RADIO_EXIT, "school": L.SCHOOL_EXIT,
    "shrine": L.SHRINE_EXIT, "ferry": L.FERRY_EXIT, "studio": L.STUDIO_EXIT, "post": L.POST_EXIT}
const CASE_RECORDS := {
    "ferry_manifest": {
        "name": "渡口夜航登记",
        "text": "七月十七日，末班早已收船。21:02，救护三号临时开航，送一名淋雨昏厥的孩子去东岸卫生院。姓名栏被水浸透。\n\n随船物品写着“镇小播音组学生证”。存根右下角有一行小字，“按证号、航次、送达点调取回执”。"
    },
    "ferry_receipt": {
        "name": "东岸卫生院接诊回执",
        "text": "蓝色复写纸，存根和底联有同一处撕口。\n\n7 月 17 日 21:26，东岸卫生院接诊。随身证件为怀声镇小学播音组 017 号。值班护士在“家属到场”一栏打了勾，背面抄着“已通知广播站，等撤寻”。\n\n证件和校册对得上。谁来接的，还得问当夜值班的人。"
    },
    "withdrawal_note": {
        "name": "未播出的撤寻底稿",
        "text": "陈站长把蓝纸举到灯下，抽出值班簿的封底。里面夹着一张没念过的稿子。\n\n『十点半刚过，孩子妈妈和班主任从东岸打来电话。人找到了。可我拿起话筒，先听见自己说了句“别念”。我把稿子扣住了。』\n\n底稿上有卫生院回执号和两个人的签名。来电留在磁带 B 面，要把两轨的敲门声对齐。"
    },
    "return_track": {
        "name": "B 面 · 22:31 撤寻来电",
        "text": "7 月 17 日 22:31，东岸卫生院来电。\n\n『老师也在，我女儿林小禾找着了。三号船送来的，校牌是零一七。她刚睡着。麻烦你告诉街坊，都回家吧。』\n\n值班员复诵了回执号。磁带尽头，另一个稍早响起的声音，已经说完了这句话。"
    },
    "return_verified": {
        "name": "核实 · 当晚的去向",
        "text": "校册上，小禾的证号是 017。东岸卫生院的接诊回执也是 017。再听 B 面：她妈妈说，三号船把孩子送到了，老师也在。十七日那晚，小禾已经和家人在一起。\n\n广播站留着撤寻稿，一直没播。录音里那个像她的声音，还有三天后在门外赊账的人，都还认不准。"
    },
    "end_air": {
        "name": "结案 · 最后一次开麦",
        "text": "你压住送话键，没有念出她的姓名。\n\n“七月十七日，广播里找的那个孩子，当晚就找到了。劳烦大家找了那么久。都回家吧。”\n\n镇上一扇接一扇地亮了灯。手刚松开，耳机里有人接了一句。你认得自己的嗓音。可你还没开口。\n\n『我已经在家了。』"
    },
    "end_paper": {
        "name": "结案 · 一张更正",
        "text": "你拔下返送线，把更正写在寻人启事的背面。\n\n“启事上找的孩子，七月十七日当晚就找到了。家人在东岸卫生院见到了她。谢谢帮忙找过她的街坊。”\n\n雨停时，纸背上多了一行蓝色的复写字。你用拇指擦了擦，指腹沾了墨。\n\n『这一次，是我自己回来的。』"
    },
    "last_letter": {
        "name": "余音 · 二十三年的回信",
        "text": "公用电话的退币口里，卡着一张 2026 年寄出的明信片。\n\n“那天我一直在东岸。妈妈说，找我的人挨家挨户喊到天亮。后来我见过好多次那张告示。上面的我一直十一岁。谢谢你，让街坊知道我已经回家了。”\n\n落款写着一个“禾”字。邮戳上是明天的日期。"
    }
}

static func ending(found: Dictionary) -> String:
    for id in ENDINGS:
        if found.has(id):
            return id
    return ""

static func allowed(id: String, found: Dictionary, timeline: bool) -> bool:
    if id == "ferry_manifest":
        return true
    if not timeline or not REQUIREMENTS.has(id) or not Inquiry.has_all(found, REQUIREMENTS[id]):
        return false
    if ENDINGS.has(id):
        return ending(found).is_empty()
    if id == "last_letter":
        return not ending(found).is_empty()
    return true

static func validate_ids(ids: Array, timeline: bool) -> Array:
    # Original 0.x evidence is untouched. Reject out-of-order additions, dual
    # endings and false completion, regardless of JSON field or ID order.
    var result := ids.duplicate()
    var valid := {}
    for id in ids:
        if not REQUIREMENTS.has(id):
            valid[id] = true
    for id in REQUIREMENTS:
        if not result.has(id):
            continue
        if (ENDINGS.has(id) and ids.has(ENDINGS[0]) and ids.has(ENDINGS[1])) or not allowed(id, valid, timeline):
            result.erase(id)
        else:
            valid[id] = true
    return Circuit.validate(Roll.validate(result))

static func _task(zone: String, at: Vector3, title: String, detail: String) -> Dictionary:
    return {"zone": zone, "at": at, "name": title, "detail": detail}

static func goal(found: Dictionary, timeline: bool) -> Dictionary:
    if not timeline:
        if not found.has("poster"):
            return _task("street", L.STREET_POSTER, "镇口左侧木告示栏", "先读那张还没被雨淋透的寻人启事。")
        if not found.has("ledger"):
            return _task("shop", L.SHOP_LEDGER, "柜台上的赊账簿", "听说有人用失踪孩子的名字买过汽水。")
        if not found.has("log"):
            return _task("radio", L.RADIO_LOG, "控制台左侧的值班日志", "核实寻人启事何时播出。")
        if not found.has("tape"):
            return _task("radio", L.RADIO_TAPE, "控制台右侧的录音机", "找出磁带上的第一处人声。")
        return _task("", Vector3.ZERO, "按 J 整理时间线", "四份材料已齐。它们记录的是同一次广播吗？")
    if not found.has("school_register"):
        return _task("school", L.SCHOOL_REGISTER, "讲桌上的校务交接簿", "声音无法带路。先查清她离校时随身带着什么。")
    if not found.has("ferry_manifest"):
        return _task("ferry", L.FERRY_MANIFEST, "窗边的夜航登记", "交接簿背面有一个蓝色船印。去小卖部往北的河埠候船室。")
    if not found.has("ferry_receipt"):
        return _task("ferry", L.FERRY_TRAY, "售票台的回执匣", "对照学生证号、夜航航次和送达地点，取出存根的另一半。")
    if not found.has("withdrawal_note"):
        return _task("radio", Vector3(3.35, 1.42, 0.5), "向陈站长出示接诊回执", "那晚收到的回电，有人记过吗？")
    if not found.has("return_track"):
        return _task("radio", L.RADIO_TAPE, "翻面校准录音机", "对齐两轨的三个敲击标记，核对没有播出的来电。")
    if not found.has("return_verified"):
        return _task("", Vector3.ZERO, "按 J 核实小禾的去向", "把接诊回执与撤寻底稿放在一起。")
    if ending(found).is_empty():
        return _task("radio", L.RADIO_TAPE, "在录音机前作出选择", "还有一次机会，让镇上的人知道寻人启事的下半句。")
    if allowed("last_letter", found, timeline) and not found.has("last_letter"):
        return _task("street", L.PUBLIC_PHONE, "检查公用电话退币口", "五个疑点都有了着落。电话亭里响了一声。")
    return {}

static func directions(task: Dictionary, current: String) -> Dictionary:
    if task.is_empty() or current == task["zone"] or task["zone"] == "":
        return task
    if current == "street":
        var target: String = task["zone"]
        return {"at": DOORS[target], "name": ZONES[target]}
    return {"at": EXITS[current], "name": "返回街道"}

static func chapter(found: Dictionary, timeline: bool) -> String:
    if not ending(found).is_empty():
        return "结案"
    if found.has("return_verified"):
        return "终章"
    if timeline:
        return "下卷"
    return "上卷"

static func epilogue_notes(found: Dictionary) -> String:
    var lines: Array[String] = []
    if found.has("wire_home"):
        lines.append("小卖部的玻璃罐旁多了张纸条。听到回铃的人，请记得去给等船的人捎个信。")
    elif found.has("wire_desk"):
        lines.append("试线副联留在控制台边。广播站的最后一笔值班记录，写的是值班员自己的名字。")
    if found.has("coat_account"):
        lines.append("第二天，门口那件雨衣翻过来晾了。白布签缝在外面，每个路过的人都读得到。")
    if found.has("identity_check") or found.has("ledger_crosscheck"):
        lines.append("吴婶把“林小禾”三个字圈了起来，在一旁补写了“来人未见”。")
    if found.has("voice_boundary") and found.has("practice_testimony"):
        lines.append("陈站长把练声簿退回学校。纸边有人新画了一列错开的声纹。")
    if found.has("ritual_boundary") and found.has("tablet"):
        lines.append("祠堂那块无名牌位上，第三道刻痕只刻了一半。")
    if found.has("notice_crosscheck") and found.has("notice_testimony"):
        lines.append("次日的正式通知仍在墙上。十七日那张没盖章的提醒，还是没人找到。")
    return "\n\n".join(lines)
