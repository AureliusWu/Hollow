extends RefCounted
## Optional inference rules. Only discovered evidence can enter a pair.
const THREADS := {
    "broadcast": {
        "title": "声音出现与全镇传播", "requires": ["tape", "log"],
        "result": "broadcast_crosscheck",
        "question": "街上的喇叭响起来之前，站里已经听见那个声音了吗？",
        "choices": ["A. 公开广播一响，内线才有了那个声音", "B. 内线声音先录下，寻人启事后播", "C. 对了时间，就知道是谁在说话"],
        "correct": 1,
        "feedback": "再比比带盒和日志上的时间。耳机里听见了，街上的喇叭就一定开着吗？",
        "text": "21:47，内线已经录到了人声。22:16，街上的喇叭才开始播寻人启事。那声音在广播前就有了。谁说的，带子里听不出来。"
    },
    "identity": {
        "title": "名字与本人", "requires": ["ledger", "shop_testimony"],
        "result": "ledger_crosscheck",
        "question": "七月二十日，吴婶能认出买汽水的人吗？",
        "choices": ["A. 林小禾在失踪后亲自到过店里", "B. 有人报了小禾的名字，守店的人没看清是谁", "C. 吴婶能肯定是账上的日期记错了"],
        "correct": 1, "feedback": "吴婶丈夫是隔着卷帘门听人报名的。他看见门外那张脸了吗？",
        "text": "七月二十日，门外的人报了“林小禾”，吴婶丈夫把名字记在汽水那一栏。谁也没看清来的人。"
    },
    "origin": {
        "title": "练声与回声", "requires": ["school_notebook", "tape"],
        "result": "voice_boundary",
        "question": "小禾写自己停了，机器里还在念。听过磁带，这句话该怎么记？",
        "choices": ["A. 已经证明机器里住着另一个人", "B. 已经证明小禾故意伪造录音", "C. 可以追查慢半拍的回声，还不知道声音打哪儿来"],
        "correct": 2, "feedback": "小禾写下的是她听见的事。带子也录到了人声，可谁听见了第一声？",
        "text": "小禾写过，自己闭了嘴，机器里还在念。监听带上也有相似的人声。可以顺着这点往下查，还说不清声音从哪儿来。"
    },
    "notice": {
        "title": "播报与停播通知", "requires": ["broadcast_notice", "radio_testimony"],
        "result": "notice_crosscheck",
        "question": "墙上那张停播通知，十七日晚播寻人启事时就到了吗？",
        "choices": ["A. 7 月 18 日才收到这张通知，不能拿它算前一晚的账", "B. 7 月 17 日就有这张正式停播通知", "C. 停播通知证明异常声音来自祠堂"],
        "correct": 0, "feedback": "陈站长说的是十七日值夜班的事。墙上那张通知，写的是哪天？",
        "text": "墙上那张通知是七月十八日到的。陈站长说，寻人启事前一夜就播了。光看墙上这张纸，说不清十七日值班的人有没有接过别的通知。"
    },
    "folklore": {
        "title": "禁忌与电话", "requires": ["ritual", "phone_whisper"],
        "result": "ritual_boundary",
        "question": "祠里忌讳喊全名。那只断了线的电话怎么会响？",
        "choices": ["A. 念出全名必然招来某种东西", "B. 残页提过喊名字的忌讳，电话为什么响还不知道", "C. 祠堂里所有记载都已被电话证实"],
        "correct": 1, "feedback": "纸上写的是忌讳。听筒里有声音，可有人听见当时谁喊过名字吗？",
        "text": "残页叫人夏夜别喊全名。电话线已经剪断，听筒里却有和磁带相似的断续声。两件事都记下，电话为什么响，先空着。"
    }
}

const FOLLOWUPS := {
    "npc_shop": [
        {"id": "ledger", "requires": ["ledger"], "result": "shop_door_account",
         "label": "出示账本 · 这一行是谁的字？",
         "text": "吴婶用指甲按住「林小禾」三个字。『我家那口子的字。他记的账，我认得。』\n\n『可那天隔着门说话的是他。我是第二天才听他说起的。』"},
        {"id": "calendar", "requires": ["calendar", "shop_testimony"], "result": "calendar_testimony",
         "label": "出示日历 · 背面这行字，你认得吗？",
         "text": "『这句话我见过。谁的字，我认不出。』吴婶没接挂历。\n\n『谁写的、哪天挂回去的，我都没瞧见。你问她回的是哪儿，我也说不上来。』"}
    ],
    "npc_radio": [
        {"id": "school_notebook", "requires": ["school_notebook", "tape"], "result": "practice_testimony",
         "label": "出示练声簿 · 人停了，机器还会往下念吗？",
         "text": "『练广播的时候，会把刚念的那段放一遍。哪个字没念清，孩子自己一听就知道。』陈站长又看了一眼那行铅笔字。\n\n『她说她停了，那边还在念。这一回我没在教室听见，不知道是怎么回事。』"},
        {"id": "broadcast_notice", "requires": ["broadcast_notice", "radio_testimony"], "result": "notice_testimony",
         "label": "出示停播通知 · 十七号晚上，站里收到过什么吗？",
         "text": "『有张手写的条子，没章，后来找不着了。』他指了指墙上那张。\n\n『你看落款，七月十八号。这张才是正式通知。前一晚那张，我没东西能拿给你看了。』"}
    ]
}

static func has_all(found: Dictionary, ids: Array) -> bool:
    for id in ids:
        if not found.has(id):
            return false
    return true

static func valid_pair(thread: String, pair: Array, found: Dictionary) -> bool:
    if not THREADS.has(thread) or pair.size() != 2 or pair[0] == pair[1]:
        return false
    var needed: Array = THREADS[thread]["requires"]
    return has_all(found, pair) and needed.has(pair[0]) and needed.has(pair[1])

static func resolve(thread: String, pair: Array, choice: int, found: Dictionary) -> String:
    if not valid_pair(thread, pair, found) or choice != THREADS[thread]["correct"]:
        return ""
    return str(THREADS[thread]["result"])

static func followup(person: String, id: String, found: Dictionary) -> Dictionary:
    for item in FOLLOWUPS.get(person, []):
        if item["id"] == id and has_all(found, item["requires"]):
            return item
    return {}

static func is_material(id: String) -> bool:
    return id in ["poster", "ledger", "log", "tape", "ritual", "calendar", "broadcast_notice",
        "tablet", "shop_testimony", "radio_testimony", "town_echo", "phone_whisper",
        "school_register", "school_notebook"]

static func leads(found: Dictionary) -> String:
    var lines: Array[String] = []
    if not found.has("poster"):
        lines.append("镇口 · 木告示栏上留有一份寻人记录。")
    if not found.has("ledger") or not found.has("calendar"):
        lines.append("小卖部 · 柜台账本与墙上日历可分别检查。")
    if not found.has("shop_testimony"):
        lines.append("小卖部 · 问吴婶失踪之后是否有人来赊账。")
    if not found.has("log") or not found.has("tape") or not found.has("broadcast_notice"):
        lines.append("广播站 · 检查控制台记录、磁带与墙上通知。")
    if not found.has("radio_testimony"):
        lines.append("广播站 · 请陈站长说明内线设备和公开播报。")
    if not found.has("school_register") or not found.has("school_notebook"):
        lines.append("镇小学 · 教室的交接簿与练习本仍可调查。")
    if not found.has("ritual"):
        lines.append("祠堂 · 桌上的残页可帮助理解当地的说法。")
    if not found.has("tablet"):
        lines.append("祠堂 · 留意供桌正中的牌位。")
    if not found.has("ferry_manifest"):
        lines.append("河埠候船室 · 靠窗的桌上有渡船开航记录。")
    if found.has("tape") and not found.has("phone_whisper"):
        lines.append("镇中心 · 回到公用电话旁，核查听到的动静。")
    for person in FOLLOWUPS:
        for item in FOLLOWUPS[person]:
            if has_all(found, item["requires"]) and not found.has(item["result"]):
                lines.append(("吴婶 · " if person == "npc_shop" else "陈站长 · ") + item["label"])
    if lines.is_empty():
        return "六处旧址的走访和追问已经记录。到关联板检查尚未归档的疑点。"
    return "\n\n".join(lines)

static func dossier(found: Dictionary, finished: bool) -> String:
    var lines: Array[String] = ["【已确认】"]
    lines.append("广播传播了此前已出现的声音。" if finished else "主线时间关系仍待整理。")
    for thread in THREADS.values():
        if found.has(thread["result"]):
            lines.append(thread["text"])
    lines.append("\n【材料与证词】")
    lines.append("已记录 %d / 4 条出示材料后的补充证词。" % followup_count(found))
    if found.has("return_verified"):
        lines.append("【已核实的去向】\n接诊与撤寻记录互相印证。林小禾当晚在东岸与家属会合。")
    elif finished:
        lines.append("【去向待核实】\n去镇小查校务交接簿，沿救护渡船的记录追查孩子的下落。")
    else:
        lines.append("从镇口记录开始，分别检查实物与证词，再建立关联。")
    if finished:
        lines.append("【仍待核查】\n相似声音的来源和门外来人的身份仍未得到证明。")
    return "\n\n".join(lines)

static func followup_count(found: Dictionary) -> int:
    var count: int = 0
    for items in FOLLOWUPS.values():
        for item in items:
            if found.has(item["result"]):
                count += 1
    return count
