extends RefCounted
## A contact sheet is not a timeline. Only two frames were exposed on this roll.
## This chain can be started, left alone and finished on either side of the ending.
const L = preload("res://scripts/landmarks.gd")
const IDS := ["raincoat","lab_envelope","quay_print","threshold_print","patch_link","hand_link","coat_route","coat_account"]
const PRINTS := ["quay_print","threshold_print"]
const LINKS := ["patch_link","hand_link"]
const NUMBERS := ["06","08"]
const TIMES := [6,4]
const NEEDS := {
    "raincoat": [], "lab_envelope": [],
    "quay_print": ["lab_envelope"], "threshold_print": ["lab_envelope"],
    "patch_link": ["quay_print","threshold_print"],
    "hand_link": ["quay_print","threshold_print"],
    "coat_route": ["patch_link","hand_link"],
    "coat_account": ["coat_route","raincoat","shop_testimony"]
}
const RECORDS := {
    "raincoat": {
        "name": "雨檐下的小红衣",
        "text": "自行车后面，钉子上挂着一件小号雨衣。胸前补了颗白布星，帽里缝着一条布签。\n\n“吉祥小卖部　借衣处”\n\n口袋里夹着一角取件联。对面照相馆，七月十八日，卷三。"
    },
    "lab_envelope": {
        "name": "卷三 · 留在暗房的底片",
        "text": "七月十八日晨，河埠到小卖部。两张都没洗出来。\n\n师傅的试条笔记\n“边号转到正着读。每档两秒，06 号印三档，08 号比它少一档。别把白线头印没了。”\n\n灯下的放大机还通着电。"
    },
    "quay_print": {
        "name": "06 号相纸 · 靠岸",
        "text": "晨雾里，一个穿工装的男人从靠岸的船上拎起一件小雨衣。袖口不停往下滴水。画面里看不到穿雨衣的人。"
    },
    "threshold_print": {
        "name": "08 号相纸 · 歇业",
        "text": "卷帘门还没拉起，门口停着一辆车。有人把一件小号雨衣挂在墙上。背后有一截河栏。"
    },
    "patch_link": {
        "name": "比对 · 胸口的白星",
        "text": "两张照片里，白布星都歪在第三粒扣子上方。星角的线头散开了。比起颜色，这道补丁更像同一件衣服的记号。"
    },
    "hand_link": {
        "name": "比对 · 拎起衣帽的手",
        "text": "一只手从船上拎起雨衣，另一张里有人正把帽子挂上钉子。两副背带、两截卷到手肘的袖口。两次，雨衣都是空的。"
    },
    "coat_route": {
        "name": "照片互证 · 回来的是雨衣",
        "text": "小卖部檐下的红影有了一种解释。清早，有人取下船上的空雨衣，把它挂回店门口。\n\n两张照片都看不到孩子，也没拍到三天后隔门赊账的人。把衣领上的布签和吴婶的证词放在一起，再问她一次。"
    },
    "coat_account": {
        "name": "借衣处 · 留给下一个人",
        "text": "『那是我缝的。补一次，缝一颗星。小禾来借过，船上也借，街坊谁家都借。』\n\n『他们指着门外，说你看，她都回来了。我想了好些年，怎么那天早上我就没问一句，你看见脸了吗？』\n\n吴婶拿出一块新剪的白布，问你借剪刀。她把“借衣处”三个字缝到了外面。"
    }
}

# Normalised coordinates on the two uncropped 3:2 prints. Inspectable details
# include competing explanations. Separate the physical selection from its meaning.
const DETAILS := [
    [
        ["cabin", Vector2(0.099,0.167), "船舱的灯", "舱门边还亮着灯。"],
        ["hand", Vector2(0.373,0.183), "拎帽子的手", "男人捏着衣帽，袖管垂直往下滴水。"],
        ["patch", Vector2(0.416,0.396), "衣襟白布星", "补丁缝在扣子旁边。"],
        ["ring", Vector2(0.819,0.695), "救生圈", "三块红漆，边上缠着麻绳。"]
    ],
    [
        ["shutter", Vector2(0.195,0.393), "卷帘门", "门没有打开。"],
        ["basket", Vector2(0.59,0.78), "自行车筐", "车筐里没放东西。"],
        ["hand", Vector2(0.724,0.119), "钉子旁的手", "他正把空衣帽挂在钉子上。"],
        ["patch", Vector2(0.786,0.36), "衣襟白布星", "同样的位置，星角有散开的线。"]
    ]
]
const CHOICES := ["A. 照片证明小禾已从东岸回到店门口", "B. 只看得到空雨衣被带回，穿过它的人仍待查", "C. 可以认定来赊账的人就是船工"]

static func eligible(id: String, found: Dictionary) -> bool:
    if not NEEDS.has(id):
        return false
    for key in NEEDS[id]:
        if not found.has(key):
            return false
    return true

static func validate(ids: Array) -> Array:
    var found := {}
    for id in ids:
        if not NEEDS.has(id):
            found[id] = true
    for id in IDS:
        if ids.has(id) and eligible(id,found):
            found[id] = true
    return ids.filter(func(id): return found.has(id))

static func exposure_feedback(index: int, seconds: int, emulsion_down: bool) -> String:
    if index not in [0,1] or seconds < 1 or seconds > 9:
        return "检查放大机上的秒数。"
    if not emulsion_down:
        return "底片边号反了。先翻面，让边号正着读。"
    if seconds < TIMES[index]:
        return "相纸偏白，影子没出来。再多曝一会儿。"
    if seconds > TIMES[index]:
        return "相纸太黑，布上的白线都糊了。缩短曝光。"
    return ""

static func link(a: int, b: int) -> String:
    if a not in range(4) or b not in range(4):
        return ""
    var left: String = DETAILS[0][a][0]
    if left != DETAILS[1][b][0]:
        return ""
    return {"patch":"patch_link", "hand":"hand_link"}.get(left, "")

static func next(found: Dictionary) -> Dictionary:
    var tasks := [
        ["lab_envelope","studio",L.LAB_ENVELOPE,"取件台上的底片袋"],
        ["quay_print","studio",L.LAB_ENLARGER,"在放大机上冲印 06 号"],
        ["threshold_print","studio",L.LAB_ENLARGER,"在放大机上冲印 08 号"],
        ["coat_route","studio",L.LAB_LIGHTBOX,"比对灯箱上的两张相纸"],
        ["raincoat","street",L.RAINCOAT,"小卖部自行车旁的雨衣"],
        ["shop_testimony","shop",L.SHOP_WITNESS+Vector3.UP*1.42,"向吴婶询问赊账"],
        ["coat_account","shop",L.SHOP_WITNESS+Vector3.UP*1.42,"向吴婶出示两张相纸"]
    ]
    for entry in tasks:
        if not found.has(entry[0]):
            return {"watch": entry[0], "zone": entry[1], "at": entry[2], "name": entry[3], "key":"roll", "detail":"支线 · 借衣处     " + str(entry[3])}
    return {}
