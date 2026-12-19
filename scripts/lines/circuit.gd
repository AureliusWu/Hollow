extends RefCounted
## The bench recreates a historical wiring TEST. The outdoor telephone stays cut.
## Entry points are independent. A duplicate or fabricated receipt is not evidence.
const L = preload("res://scripts/landmarks.gd")
const IDS := ["wire_order","wire_tag","wire_shop","wire_radio","wire_strip","wire_patch","wire_limit","wire_home","wire_desk"]
const RECIPIENTS := ["wire_home","wire_desk"]
const NEEDS := {
    "wire_order": [], "wire_tag": [],
    "wire_shop": ["wire_tag"], "wire_radio": ["wire_order"],
    "wire_strip": ["wire_order","wire_shop"],
    "wire_patch": ["wire_strip","wire_radio"],
    "wire_limit": ["wire_patch"],
    "wire_home": ["wire_limit"], "wire_desk": ["wire_limit"]
}
const RECORDS := {
    "wire_order": {
        "name": "线务间 · 被雨泡过的试线单",
        "text": "怀声邮政所   /   二〇〇三年七月十七日\n\n雷雨过后，三路临时改接。原孔名脱落，留存甲、乙、丙三段回铃。每路只接一孔。外放闸封存，不得试播。\n\n复核办法写在纸角。先拓下檐下公话的铜牌，去右手的打孔机做一截对照片。另两路请问当夜广播站的值班员。"
    },
    "wire_tag": {
        "name": "公话铜牌 · 红线打了两个结",
        "text": "听筒下方垂着一块薄铜牌，用褪色红线拴在旧螺钉上。左上角有一颗铆钉，三道槽从上到下，短、短、长。\n\n铜牌背面沾着一小片橘子糖纸。糖纸也是镇上小卖部的。电话外线早已剪断。"
    },
    "wire_shop": {
        "name": "吴婶 · 留灯的约定",
        "text": "吴婶一眼就认出了那个结。\n\n『我男人以前守夜渡。末班船靠了，他就绕到学校檐下找这部公话。站里有人替他听。两短一长，听见了就来铺子里说一声，我好熄灯。』\n\n『先读挨着铆钉的那道。雨打在铁皮棚上，短的那两下最容易漏。』"
    },
    "wire_radio": {
        "name": "陈站长 · 耳机里的一盏灯",
        "text": "『那天试线，镇小门房的铃是长、短、长。渡口水尺房就两下，长、短。公话那路转到我这副耳机，街上听不见。』\n\n他用指节在值班簿上轻轻点了一下。\n\n『有阵子我每晚走一趟小卖部。后来有一天，我没去。』"
    },
    "wire_strip": {
        "name": "打孔纸带 · 两短一长",
        "text": "两枚圆孔和一道长孔。铆钉一端在前，纸带上的三道孔刚好与公话铜牌重合。\n\n把纸带带到邮政所的试验台。看各孔留下的回铃，与公话、学校和渡口的记号逐个比对。"
    },
    "wire_patch": {
        "name": "接线副联 · 三路相合",
        "text": "公话接乙，镇小接丙，渡口接甲。试线单的背面透出一行复写字。\n\n“乙路送值班耳机。外放封条完好。”\n\n副联上没有通话人的名字，连来电时刻一栏也是空白的。试验台复现的是接法，街上的电话线仍断着。"
    },
    "wire_limit": {
        "name": "复核 · 传到哪儿",
        "text": "当年试线时，公话可以接进值班耳机。没有任何一条通话记录能把某个人放在听筒前。\n\n副联只有一张。交给等过消息的吴婶，或留给当晚值班的陈站长。正联和调查摘录都会留在案卷里。"
    },
    "wire_home": {
        "name": "回铃 · 灯留给晚归的人",
        "text": "『给我的？』\n\n吴婶在副联上写了“靠岸后，捎句话”。她取出一颗橘子糖，用糖纸把副联粘在柜边。\n\n『后来我才知道，那天他一直在渡口帮忙。他以为我早熄灯了。』\n\n柜台边的灯还亮着。这一次，灯下摆了两只杯子。"
    },
    "wire_desk": {
        "name": "回铃 · 值班簿上的空格",
        "text": "『那晚我顾着等下一通电话。有人在门口等了一夜。』\n\n他把“来电人”那一格留空，另起一行，写下“应去小卖部捎话”。落款处工工整整，写的是他自己的名字。\n\n陈站长把副联压在台灯下，笔尖又蘸了一回墨。"
    }
}
const INPUTS := ["檐下公话","镇小门房","渡口水尺房"]
const OUTPUTS := ["甲","乙","丙"]
const CALLS := [[1,0],[0,0,1],[1,0,1]]
const ROUTES := [1,2,0]
const ANSWERS := [
    "A. 可以确认那晚是谁拨了公话",
    "B. 试线时，公话可以接进值班耳机",
    "C. 今天的响声一定来自镇上的喇叭"
]
const WHY := ["副联上说了接到哪里。来电人的那一格写着什么？","","再看外放闸的封条和已经剪断的外线。试验台接通了哪一段？"]

static func receipt(found: Dictionary) -> String:
    for id in RECIPIENTS:
        if found.has(id):
            return id
    return ""

static func can(id: String, found: Dictionary) -> bool:
    if not NEEDS.has(id):
        return false
    if id in RECIPIENTS and not receipt(found).is_empty():
        return false
    for step in NEEDS[id]:
        if not found.has(step):
            return false
    return true

static func validate(ids: Array) -> Array:
    var kept := {}
    var both := ids.has(RECIPIENTS[0]) and ids.has(RECIPIENTS[1])
    for id in IDS:
        if both and id in RECIPIENTS:
            continue
        if ids.has(id) and can(id,kept):
            kept[id]=true
    return ids.filter(func(k): return not NEEDS.has(k) or kept.has(k))

static func progress(found: Dictionary) -> int:
    var n := 0
    for key in IDS:
        n+=int(found.has(key))
    return n

static func symbols(bits: Array) -> String:
    var out := PackedStringArray()
    for bit in bits:
        out.append("长" if bit==1 else "短")
    return " · ".join(out)

static func diagnose_strip(bits: Array) -> String:
    if bits.size()!=3:
        return "铜牌上共三道槽，还差 %d 道。" % maxi(0,3-bits.size())
    if bits==CALLS[ROUTES[0]]:
        return ""
    if bits==[1,0,0]:
        return "方向反了。吴婶说先读靠近铆钉的那一道。"
    return "两张纸没能透光。再看铜牌上哪一道槽最长。"

static func diagnose_patch(links: Array) -> String:
    if links.size()!=3 or links.has(-1):
        return "还有插孔悬空。把三路都接好，再验线。"
    for i in 3:
        if links[i] not in [0,1,2] or links.count(links[i])>1:
            return "每一路只接一个孔。"
        if links[i]!=ROUTES[i]:
            return "%s 的回铃不符。%s" % [INPUTS[i],["取出纸带，看两枚圆孔在哪一头。","陈站长说，学校的回铃有三下。","陈站长说，渡口只响两下。"][i]]
    return ""

static func next(found: Dictionary, prefer_station := false) -> Dictionary:
    if not receipt(found).is_empty():
        return {}
    var route := [
        ["wire_order","post",L.SERVICE_CARD,"邮政所左侧的试线单"],
        ["wire_tag","street",L.PUBLIC_PHONE,"查看公话侧面的铜牌"],
        ["wire_shop","shop",L.SHOP_WITNESS+Vector3.UP*1.42,"请吴婶认一认铜牌"],
        ["wire_radio","radio",Vector3(3.35,1.42,.5),"向陈站长出示试线单"],
        ["wire_strip","post",L.WIRE_PUNCH,"用右手边的打孔机打样"],
        ["wire_patch","post",L.PATCH_PANEL,"把三路接上试验台"],
        ["wire_limit","post",L.PATCH_PANEL,"核对接线副联"]
    ]
    if prefer_station:
        route.append(["wire_desk","radio",Vector3(3.35,1.42,.5),"把副联带给陈站长"])
    else:
        route.append(["wire_home","shop",L.SHOP_WITNESS+Vector3.UP*1.42,"把副联带给吴婶"])
    for row in route:
        if not found.has(row[0]):
            return {"watch":row[0],"zone":row[1],"at":row[2],"name":row[3],
                    "key":"wire_station" if prefer_station else "wire","detail":"支线 · 回铃     "+str(row[3])}
    return {}
