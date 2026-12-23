extends RefCounted
## The investigator's 2026 working notes: a pure read-only view of existing records.
## Text in this script is never printed onto, or attributed to, the 2003 originals.
static func page(found: Dictionary, timeline: bool) -> Dictionary:
    if timeline or found.has("end_paper") or found.has("end_air"):
        return {}
    if not found.has("poster"):
        if found.has("ledger"):
            return {"source":"吉祥小卖部 · 七月赊账簿","fact":"7 月 20 日，有人赊了一瓶汽水。姓名栏里写着林小禾。","question":"镇口那张启事找的也是这个人吗？去看看上面的名字和日期。"}
        if found.has("log"):
            return {"source":"旧广播站 · 值班日志","fact":"值班员记了：那晚 22:16，往街上播了寻人启事。","question":"启事是什么时候写的？镇口木告示栏上还有那张纸。"}
        if found.has("tape"):
            return {"source":"旧广播站 · 内线监听带","fact":"盒上写着“监听”。我听清一句：“有人替我回家了。”","question":"先别急着认人。镇口的寻人启事上写着谁的名字？"}
        return {"source":"随身带的旧磁带","fact":"磁带快放完了，我听见自己的声音：“回来看看。”","question":"广播里找的是谁？镇口还有张寻人启事。"}
    if not found.has("ledger"):
        if found.has("shop_testimony"):
            return {"source":"镇口寻人启事 / 吴婶口述","fact":"启事找的是林小禾。吴婶说，有人隔着她家的门报过这个名字。","question":"那笔汽水钱是怎么记的？去绿雨棚下的小卖部，翻翻柜台上的账本。"}
        return {"source":"旧街镇口 · 寻人启事","fact":"启事上写着：林小禾，十一岁。落款是 7 月 17 日 21:10。","question":"听说后来有人用小禾的名字赊汽水。沿街向北找绿雨棚，柜台上应该有账本。"}
    if not found.has("log"):
        if found.has("shop_testimony"):
            return {"source":"镇口启事 / 赊账簿 / 吴婶口述","fact":"账上有小禾的名字。吴婶说，那名字是她丈夫隔着卷帘门听见的。","question":"17 号晚上，街坊几点听到寻人广播？去旧广播站翻值班日志。"}
        return {"source":"镇口寻人启事 / 小卖部赊账簿","fact":"17 号，街上在找林小禾。20 号，汽水账上又写了这个名字。","question":"先去旧广播站翻值班日志：17 号是几点开喇叭的？想再问那瓶汽水，就来找吴婶。"}
    if not found.has("tape"):
        return {"source":"旧广播站 · 值班日志","fact":"值班员把开喇叭的时间记下来了：22:16。","question":"站里的录音，是不是也在这个钟点？控制台上有盘带子，可以听，也可以读转录。"}
    return {"source":"镇口启事 / 赊账簿 / 值班日志 / 监听带","fact":"账上记的是 20 号。录音带和寻人广播，都在 17 号。","question":"把四份原件按日期和钟点排一排：录音记下的和街上听见的，哪一个在前？"}

static func field_note(id: String, found: Dictionary, timeline: bool) -> String:
    if timeline or not found.has(id): return ""
    if id == "poster" and not found.has("ledger"):
        return "告示栏底下夹着块退瓶牌：要对账，到店里找。沿街往北，找绿雨棚。"
    if id == "poster" and found.has("ledger"):
        return "纸上的名字和汽水账上的一模一样。可 20 号来买汽水的是谁？单凭这两个名字，我认不出来。"
    if id == "ledger" and not found.has("poster"):
        return "记下来了：林小禾，7 月 20 日。回镇口看看启事，先把两个名字对一对。"
    if id == "ledger" and not found.has("log"):
        return "这页只写了名字。先把 17 号晚上的事弄清：街上几点开喇叭？去旧广播站翻值班日志。"
    if id == "ledger" and not found.has("tape"):
        return "这笔是 20 号的账。17 号的日志我看过了，控制台上那盘带子还没听。"
    return ""
