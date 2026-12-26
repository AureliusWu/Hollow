extends RefCounted
## Canonical state for optional street enquiries. No scene, UI or case01 dependencies.
## Only observations are collected. Leads and resolution state are derived from them.
const PHYSICAL := {
    "bike.frame":"wheel", "bike.rim":"wheel", "bowl.mark":"bowl",
    "seat.center":"glass", "seat.right":"glass", "seat.dark":"glass", "seat.outside":"glass"
}
const ORDER := ["bike", "seat", "bowl"]
const TITLES := {"bike":"一辆车，两张取件签","seat":"靠窗的空座","bowl":"第三只搪瓷碗"}
const QUESTIONS := {
    "bike":"借出去的是整辆车，还是一个零件？",
    "seat":"许宁记得的那条长凳在哪儿？",
    "bowl":"两张凳子，怎么多了一只碗？"
}
const PROOF := {
    "bike":["bike.rim","bike.frame","bike.order","bike.loan","bike.owner"],
    "seat":["seat.letter","seat.plan","seat.center","seat.right","seat.dark","seat.outside","seat.stub","seat.shift"],
    "bowl":["bowl.mark","bowl.slip","bowl.aunt","bowl.chief","bowl.shift"]
}
const EXTRA := ["bike.tag","bike.recognize","seat.sketch","bowl.rumour"]
const VISITS := ["shop","school","radio","ferry","shrine","post","studio","workshop","lane","phone","board"]
const SAFE := ["south","front","rear","shop","ferry","school","post","radio","shrine","studio","phone","board","bike"]
const ENDINGS := {
    "bike":["分别挂签","相约认领"],
    "seat":["留给家属","留在西埠"],
    "bowl":["洗净倒扣","抄下两种说法"]
}
const FEEDBACK := {
    "bike":["一张写着车架号，一张写着轮号。取件时，谁也不会多领一件。","蓝木夹里添了回条。\n『明天我推车来。他把旧轮子也带上。』"],
    "seat":["靠背上多了一条软布签。许宁说要等最后一班收船的人都歇过脚，再来搬它。","许宁的座位图留在窗边。她用铅笔把等人的凳子圈了两次。"],
    "bowl":["碗沿干了，旁边搭着一块新洗的布。","卡片上留下了两个名字。“听人说的”那行，陈站长亲手描了一遍。"]
}
const RESULTS := {
    "bike":"车架是吉祥小卖部的。邮政所借出前轮一只。谁在那天骑过它，工单上没写。",
    "seat":"玻璃映出的白结在室内。寄物号和交接簿对上了，许师傅坐在屋里等女儿。",
    "bowl":"平常供换班的人周转。七月十七日谁用过这只碗，没有留下记录。"
}
const PREREQUISITES := {
    "bike.recognize":["bike.frame"],"seat.sketch":["seat.letter"],
    "bike.owner":["bike.loan"],"bowl.aunt":["bowl.mark"],"bowl.chief":["bowl.mark"],
    "seat.center":["seat.plan","seat.letter"],"seat.right":["seat.plan","seat.letter"],
    "seat.dark":["seat.plan","seat.letter"],"seat.outside":["seat.plan","seat.letter"]
}
var facts: Dictionary = {}
var verified: Dictionary = {}
var decisions: Dictionary = {}
var pins: Array = []
var seen: Array = []
var track := ""
var quiet := false
var safe := ""
var return_page := ""
var details: Dictionary = {}
var zoomed: Dictionary = {}
# Store a focus point in the original's coordinate system. Use the
# 384 by 452 paper layout, in hundredths of a unit around its midpoint.
var bookmarks: Dictionary = {}

static func _face(id: String, reverse: bool) -> String:
    return id+"#back" if reverse else id

func mark_page(id: String, reverse: bool, point: Vector2) -> bool:
    if id not in facts or id in PHYSICAL or not point.is_finite(): return false
    var key:=_face(id,reverse)
    # Round outwards so a corner remains exactly reachable after a reload.
    var offset:=(point.abs()*100.).ceil()*point.sign()
    if absf(offset.x)>19200. or absf(offset.y)>22600.: return false
    var pair:=[int(offset.x),int(offset.y)]
    if bookmarks.get(key,[])==pair: return false
    bookmarks[key]=pair
    return true

func page_point(id: String, reverse: bool, fallback: Vector2) -> Vector2:
    var coords: Array=bookmarks.get(_face(id,reverse),[])
    return Vector2(coords[0],coords[1])*.01 if coords.size()==2 else fallback

static func _valid_offset(axis: Variant, bound: int) -> bool:
    return (axis is int or axis is float) and is_finite(axis) and absf(axis)<=bound and float(axis)==floorf(axis)

static func valid_fact(id: String) -> bool:
    return id in EXTRA or id in PROOF.get(id.get_slice(".",0),[])

static func fulfilled(group: String, src: Dictionary) -> bool:
    return group in PROOF and src.has_all(PROOF[group])

func known(group: String) -> bool:
    for id in facts:
        if str(id).begins_with(group+"."):
            return true
    return false

func complete(group: String) -> bool:
    return decisions.has(group)

func add(id: String) -> bool:
    if not valid_fact(id) or facts.has(id) or not facts.has_all(PREREQUISITES.get(id,[])):
        return false
    facts[id] = true
    return true

func status(group: String) -> String:
    if complete(group): return "已办 · "+ENDINGS[group][decisions[group]]
    if verified.has(group): return "待处理"
    if fulfilled(group,facts): return "可以核实"
    return "走访中"

func snapshot() -> Dictionary:
    var v := {}
    if not facts.is_empty(): v["facts"] = facts.keys()
    if not verified.is_empty(): v["verified"] = verified.keys()
    if not decisions.is_empty(): v["decisions"] = decisions.duplicate()
    if not pins.is_empty(): v["pins"] = pins.duplicate()
    if not seen.is_empty(): v["seen"] = seen.duplicate()
    if track != "": v["track"] = track
    if quiet: v["quiet"] = true
    if safe != "": v["safe"] = safe
    if return_page in facts: v["return_page"]=return_page
    if not zoomed.is_empty(): v["zoomed"]=zoomed.keys()
    if not bookmarks.is_empty(): v["bookmarks"]=bookmarks.duplicate(true)
    if not details.is_empty(): v["details"] = details.duplicate()
    return v

func read(value: Variant) -> void:
    facts.clear()
    verified.clear()
    decisions.clear()
    seen.clear()
    pins.clear()
    details.clear()
    zoomed.clear()
    bookmarks.clear()
    track = ""
    return_page = ""
    quiet = false
    safe = ""
    if not value is Dictionary: return
    var raw: Variant = value.get("facts",[])
    if raw is Array:
        # Filter prerequisites after assembling the set, regardless of discovery order.
        for id in raw:
            if id is String and valid_fact(id): facts[id] = true
        for dep in PREREQUISITES:
            if not facts.has_all(PREREQUISITES[dep]): facts.erase(dep)
    var proof: Variant = value.get("verified",[])
    var results: Variant = value.get("decisions",{})
    for group in ORDER:
        if proof is Array and group in proof and fulfilled(group,facts):
            verified[group] = true
            var outcome: Variant = results.get(group) if results is Dictionary else null
            if (outcome is int or outcome is float) and (outcome == 0 or outcome == 1):
                decisions[group] = int(outcome)
    var focus: Variant = value.get("track")
    if focus is String and focus in ORDER and known(focus) and not complete(focus): track = focus
    quiet = value.get("quiet") is bool and value.quiet
    var marker: Variant = value.get("safe")
    if marker is String and marker in SAFE: safe = marker
    if value.get("seen") is Array:
        for place in value.seen:
            if place is String and place in VISITS and place not in seen: seen.append(place)
    if value.get("pins") is Array:
        for place in value.pins:
            if place is String and place in seen and place not in pins and pins.size()<2: pins.append(place)
    if value.get("return_page") is String and value.return_page in facts: return_page=value.return_page
    if value.get("zoomed") is Array:
        for id in value.zoomed:
            if id in facts: zoomed[id]=true
    if value.get("bookmarks") is Dictionary:
        for key in value.bookmarks:
            if not key is String: continue
            var item: String=key.trim_suffix("#back")
            if item not in facts or item in PHYSICAL: continue
            var xy: Variant=value.bookmarks[key]
            if xy is Array and xy.size()==2 and _valid_offset(xy[0],19200) and _valid_offset(xy[1],22600):
                bookmarks[key]=[int(xy[0]),int(xy[1])]
    if value.get("details") is Dictionary:
        for id in value.details:
            if id in facts and value.details[id] is bool and value.details[id]: details[id]=true

func proposed(group: String, choice: int) -> Dictionary:
    if not verified.has(group) or complete(group) or not fulfilled(group,facts) or choice not in [0,1]:
        return {}
    var next := snapshot()
    var outcomes := decisions.duplicate()
    outcomes[group] = choice
    next["decisions"] = outcomes
    if track == group: next.erase("track")
    return next

func describe(group: String) -> String:
    if not known(group): return ""
    if complete(group): return FEEDBACK[group][decisions[group]]
    if verified.has(group): return RESULTS[group]
    return QUESTIONS[group]
