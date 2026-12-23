extends RefCounted
## Text is a view onto the existing case states, never a parallel quest/save system.
const CaseFile = preload("res://scripts/case/return_file.gd")
const Record = preload("res://scripts/second_bell/record.gd")
const SIDE_ZONES := {"eaves_shop":"street","eaves_monitor":"radio","eaves_branch":"post"}
const SIDE_SITES := {"street":"旧街西侧的小卖部屋檐","radio":"广播站监听室","post":"邮政所线务间"}
const SIDE_ACTIONS := {"eaves_shop":"翻读屋檐试音夹","eaves_monitor":"翻读监听工作单","eaves_branch":"翻读支路校时记录"}

static func main_question(found: Dictionary, timeline: bool) -> String:
    if not CaseFile.ending(found).is_empty(): return "本案已结"
    if found.has("return_verified"): return "该怎么把这个消息告诉街坊？"
    if timeline:
        if found.has("return_track"): return "这通电话说的孩子，和校册、回执对得上吗？"
        if found.has("withdrawal_note"): return "那通电话里的人，到底说了什么？"
        if found.has("ferry_receipt"): return "回执上写着通知过广播站。站里真收到了吗？"
        if found.has("ferry_manifest"):
            if not found.has("school_register"): return "夜航登记提到一张学生证。学校有记录吗？"
            return "夜航登记没写清孩子的名字。能查到那张回执吗？"
        if found.has("school_register"): return "小禾离校以后，还有人见过她的学生证吗？"
        return "喇叭什么时候响，我弄清了。那晚小禾人在哪儿？"
    if not found.has("poster"):
        if found.has("ledger"): return "汽水账上的名字，也写在镇口那张启事上吗？"
        if found.has("log"): return "镇口那张寻人启事，是哪天的？"
        if found.has("tape"): return "录音里的声音，跟镇口启事找的人有关吗？"
        return "旧磁带里那段寻人广播，在找谁？"
    if not found.has("ledger"):
        if found.has("shop_testimony"): return "吴婶说的那笔汽水账，账本上怎么写的？"
        return "听说有人用小禾的名字赊汽水。账本上真有吗？"
    if not found.has("log"): return "那天晚上，街上的喇叭是几点响的？"
    if not found.has("tape"): return "街上听见的，跟录音机里留下的是一回事吗？"
    return "录下那句话和播出寻人启事，哪件事在前？"


# Only an explicitly tracked enquiry changes the HUD question. J still asks
# main_question; merely finding a coat, visiting the studio or clearing the pin
# must not replace the main case. Use the route's current watch, not a new quest.
static func _tracked_question(found: Dictionary, goal: Dictionary, fallback: String) -> String:
    var watch := str(goal.get("watch",""))
    match str(goal.get("key","")):
        "roll":
            match watch:
                "lab_envelope":
                    return "雨衣里的取件联，对应哪袋底片？" if found.has("raincoat") else "照相馆里，还有没取走的底片吗？"
                "quay_print","threshold_print": return "这两张底片分别拍到了什么？"
                "coat_route": return "两张相纸上，哪些细节对得上？"
                "raincoat": return "照片里的细节，能在实物上找到吗？"
                "shop_testimony","coat_account": return "照片能和吴婶的说法对上吗？"
        "wire","wire_station":
            match watch:
                "wire_order": return "公话那头怎么响的？线务间还留着单子吗？" if found.has("wire_tag") else "线务间留了哪些试线记录？"
                "wire_tag": return "试线单提到的那部公话，机身上有什么记号？"
                "wire_shop": return "谁还认得公话上的铜牌？"
                "wire_radio": return "值班员记得当晚怎样试线吗？"
                "wire_strip": return "铜牌上的记号，能打成什么样的孔？"
                "wire_patch": return "照单子接线，铃声还对得上吗？"
                "wire_limit": return "这张副联上，哪一件事能说准？"
                "wire_home","wire_desk": return "这张副联，想交给谁保存？"
    return fallback

static func main(found: Dictionary, timeline: bool, current: String, goal: Dictionary, manual: bool = false) -> String:
    var question := main_question(found,timeline)
    if manual: question = _tracked_question(found,goal,question)
    if goal.is_empty(): return question + "　·　J 回看案卷"
    var zone := str(goal.get("zone",""))
    var where := str(goal.get("name",""))
    if zone != "" and zone != current:
        if current != "street":
            if zone == "street": where = "回到旧街：" + where
            elif not manual and not timeline and current == "shop" and zone == "radio" and found.has("ledger") and not found.has("log"):
                where = "回旧街，到旧广播站查值班日志，核对播出时间"
            elif not manual and timeline and zone == "radio" and found.has("ferry_receipt") and not found.has("withdrawal_note"):
                where = "回旧街，到旧广播站给陈站长看回执"
            elif manual and not str(goal.get("watch","")).is_empty() and where != str(CaseFile.ZONES[zone]):
                where = "回旧街，到" + str(CaseFile.ZONES[zone]) + "：" + where
            elif not manual and not where.is_empty() and where != str(CaseFile.ZONES[zone]):
                where = "回旧街，去" + str(CaseFile.ZONES[zone]) + "：" + where
            else: where = "先回旧街，再去" + str(CaseFile.ZONES[zone])
        else: where = "去" + str(CaseFile.ZONES[zone]) + "：" + where
    return question + "\n" + ("自选标记　" if manual else "下一步　") + where

static func first_record_line(label: String) -> String:
    return "新原件已收入案卷：" + label + "。按 J 可复查。"

static func side(found: Array, closed: bool, current: String) -> Dictionary:
    if closed: return {"goal":"附卷已结","step":"J 回看三份原件","spot":"","target":"","zone":""}
    # An already visited non-recommended room can be investigated immediately.
    # Do not report evidence just because the player opened the lid/walked in.
    var id := ""
    for clue in Record.KEYS:
        if clue not in found and str(SIDE_ZONES[clue]) == current:
            id = clue
            break
    if id == "":
        for clue in Record.KEYS:
            if clue not in found:
                id = clue
                break
    var all_read := id == ""
    var dest := "street" if all_read else str(SIDE_ZONES[id])
    var title := "回到店主屋檐下，交回查证单" if all_read else str(SIDE_ACTIONS[id])
    var spot := "eaves_shop" if all_read else id
    var step := title
    if all_read and current == "street": step = "去小卖部屋檐交回查证单"
    elif current == "street" and dest != current: step = "去" + str(SIDE_SITES[dest]) + "：" + title
    elif current != "street" and dest != current: step = "先回旧街，再到" + str(SIDE_SITES[dest])
    elif id == "eaves_shop": step = "到小卖部屋檐下，翻读试音夹"
    var nav_spot := spot if dest == current else ("door_"+dest if current == "street" else "exit")
    return {"goal":"回屋檐向店主交代" if all_read else "店门口到底听见了什么？","step":step,"spot":nav_spot,"target":spot,"zone":dest}

static func side_point(brief: Dictionary, spots: Array) -> Variant:
    # Resolve a *live* door, tabletop or exhibit: never assume deck coordinates.
    for hit in spots:
        if hit.get("id") == brief.get("spot"): return hit.get("position")
    return null

static func side_visits(found: Array) -> String:
    var lines: Array[String] = []
    for id in Record.KEYS:
        lines.append(("已收录　" if id in found else "待查　") + str(SIDE_SITES[SIDE_ZONES[id]]) + "　·　" + str(SIDE_ACTIONS[id]))
    return "\n".join(lines)
