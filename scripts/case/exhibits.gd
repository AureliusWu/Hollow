extends RefCounted
## Physical sources and their limits. Witness opinions never create clock readings.
## Columns: image atlas index, location, docket time, title, reverse detail, attention.
const ITEMS := {
    "poster": [0,"镇口告示栏","07.17   /   21:10","寻人启事","纸角有两对钉眼，底下的一对已经生锈。","纸上写的是报失时间。她究竟几点离开学校？"],
    "ledger": [1,"吉祥小卖部","07.20","赊账簿","上下三笔都是同一种字迹。姓名栏也出自记账人的手。","谁看见来买汽水的人了？去问守柜台的吴婶。"],
    "log": [2,"广播站值班室","07.17   /   22:16","值班日志","“全镇”两字下方有一条红铅笔线。印在下一页的也只有这两个字。","值班表记的是送上街头喇叭的时刻。内线监听另有记录。"],
    "tape": [3,"监听机   /   A 面","07.17   /   21:47","内线监听带","带盒侧面有一片被反复贴过标签的毛边。正面写着“监听”。","盒上写着“监听”。那晚话筒另一头是谁？光凭声音认不准。"],
    "school_register": [12,"镇小学   /   讲台","07.17   /   20:43","校务交接簿","蓝印蹭到相邻的纸张上。对着光，能认出“渡运”的偏旁。","抄下学生证号，留意渡口有没有相同的编号。"],
    "school_notebook": [4,"镇小学   /   靠窗课桌","暑期播音组","练声簿","几行练习都写得很浅。到了“不说话的时候”，笔尖划破了纸。","小禾写自己停了，机器里还在念。还有谁亲耳听过？"],
    "phone_whisper": [5,"旧街   /   公用电话","走访当日","断线听筒","听筒里有水声。机身上的拆机告示盖住了退币口的一角。","断线之后的铃声和录音里的节拍相似。还找不到原因。"],
    "ritual": [13,"怀声祠   /   侧桌","无落款","封声残页","末行笔迹和正文不同。纸边是被人用手撕开的。","纸上劝人别喊全名。为什么这么忌讳，写这页的人没说。"],
    "tablet": [6,"怀声祠   /   正中","无名氏","无名牌位","刻痕里有灰，两道划痕的深浅差得很远。","没刻名字。两道刻痕一深一浅，单看深浅排不出先后。"],
    "calendar": [7,"吉祥小卖部","二〇〇三年七月","日历背面","纸边有一块深浅不匀的蓝墨迹。折起来，恰好能遮住“回家”两个字。","“不要再找她”是谁写的？吴婶或许知道。"],
    "ferry_manifest": [8,"河埠候船室","07.17   /   21:02","夜航登记","普通客票是红印，救护船用深蓝的长方印。","记下航次和送达点。姓名那一格已经被水泡烂。"],
    "ferry_receipt": [9,"东岸卫生院","07.17   /   21:26","接诊回执","底联上的勾很重，在下一张纸上也留下了痕迹。","家属到场一栏有人确认。广播站有没有接到电话？"],
    "broadcast_notice": [10,"广播站   /   墙上","07.18","正式停播通知","通知骑缝盖章，下方有半个比它更早的图钉孔。","通知写的是十八日。十七日晚值班时，站里收到过什么？问问陈站长。"],
    "return_track": [14,"返送线   /   B 面","07.17   /   22:31","撤寻来电","录音在复诵回执号之后又转了几秒。背景里，有人先说完了同一句话。","先核实录音里的回执号和船名，再写结论。"],
    "lab_envelope": [15,"红星照相馆","07.18   /   晨","卷三底片袋","两格底片的边号都在下沿。纸袋里夹了一截试条，墨水洇掉了半行。","纸袋上的档数每档代表两秒。放大机上的边号朝哪一面？"],
    "last_letter": [11,"公用电话   /   退币口","二〇二六年夏","一张明信片","落款只有一个字。邮戳上印着明天的日期。","只署了一个“禾”。再看看邮戳，那上面的日子还没到。"],
    "wire_order": [16,"邮政所   /   分拣桌","07.17","试线单","“外放闸封存”的红章压过了一个更早的印子。","旧试验台只供内部复核，不会接上街外的设备。"],
    "wire_tag": [17,"镇小檐下   /   公用电话","走访当日","回铃铜牌","一截糖纸缠在牌后，是小卖部的橘子糖。","三道槽有先后。谁记得哪头朝上？"],
    "wire_strip": [18,"线务间   /   打孔机","现场复核","纸带样片","圆孔、圆孔、长孔。带头有颗小钉印。","哪只插孔的回铃与纸带一致？"],
    "wire_patch": [19,"线务间   /   试验台","试线副联","接线副联","乙路去值班耳机。外放封条完好。接听人、来电时刻两栏空白。","一张副联能告诉我们哪些事？"]
}
const ORDER := ["poster","tape","log","ledger"]
const SHUFFLED := ["log","ledger","poster","tape"]
const SOURCE_NAMES := ["镇口告示","监听磁带","值班日志","小卖部账本"]

static func diagnose(sequence: Array) -> String:
    if sequence.size() != 4 or not ORDER.all(func(id): return sequence.count(id) == 1):
        return "还有材料没放好。每张只能用一次。"
    if sequence.back() != "ledger":
        return "别把两天当成一晚。再看一眼汽水记账的日期。"
    if sequence.find("log") < sequence.find("tape"):
        return "先分清内线和公放，再核对录音带和日志里的时刻。"
    if sequence.front() != "poster":
        return "告示右下方的报失时间，比值班室的两份记录都早。"
    return ""

static func place(order: Array, id: String, destination := -1) -> Array:
    var result := order.duplicate()
    if not ORDER.has(id) or destination < -1 or destination > 3:
        return result
    if destination == -1 and result.has(id):
        result.erase(id)
        return result
    result.erase(id)
    if destination == -1 or destination >= result.size():
        result.append(id)
    else:
        result.insert(destination,id)
    return result
