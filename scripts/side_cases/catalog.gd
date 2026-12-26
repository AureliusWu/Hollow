extends RefCounted
## One survey in street coordinates (+x east, -z north). Used for geometry,
## interaction, navigation and regression tests. Room coordinates are local.
const L = preload("res://scripts/landmarks.gd")
const FRONT := Vector3(6.43,1.01,2.98)
const REAR := Vector3(12.53,1.01,2.98)
const SOUTH := Vector3(12.53,1.01,9.22)
const TURN := Vector3(6.26,1.01,9.22)
const PARK := Vector3(-2.77,1.01,7.83)
const REST := {"front":FRONT,"rear":REAR,"south":SOUTH,"bike":PARK,"shrine":L.SHRINE_RETURN}
const PLACES := {
    "workshop":["修理铺",FRONT],"lane":["东巷",REAR],"shop":["吉祥小卖部",L.SHOP_DOOR],
    "phone":["公话亭",L.PUBLIC_PHONE],"board":["告示栏",L.STREET_POSTER],
    "school":["怀声小学",L.SCHOOL_DOOR],"post":["邮政所",L.POST_DOOR],
    "radio":["广播站",L.RADIO_DOOR],"ferry":["西埠候船室",L.FERRY_DOOR],
    "studio":["红星照相馆",L.STUDIO_DOOR],"shrine":["怀声祠",L.SHRINE_DOOR]
}
# ID → zone, line-of-sight anchor, action, closest safe return.
const SPOTS := {
    "bike.tube":["street",Vector3(-4.294,1.056,8.153),"掀开车架缠布","bike"],
    "bike.wheel":["street",Vector3(-4.29,.635,7.89),"转动自行车前轮","bike"],
    "bike.order":["street",Vector3(9.34,1.19,1.99),"翻开修车工单","front"],
    "bike.tag":["street",Vector3(11.64,1.49,4.107),"看夹子里的取件签","rear"],
    "bike.loan":["street",Vector3(10.52,1.37,7.876),"翻阅邮政周转簿","south"],
    "seat.plan":["street",Vector3(10.53,1.52,4.244),"读修窗记录","rear"],
    "seat.letter":["ferry",Vector3(4.07,1.21,3.82),"读长凳边的来信","ferry"],
    "seat.glass":["ferry",Vector3(5.33,1.56,-.64),"比一比侧窗","ferry"],
    "seat.stub":["ferry",Vector3(-3.89,1.36,4.22),"打开寄物抽屉","ferry"],
    "seat.shift":["ferry",Vector3(-5.56,1.62,-.57),"读墙上交接簿","ferry"],
    "bowl.vessel":["street",Vector3(-2.87,.97,-29.694),"翻看缺口碗","shrine"],
    "bowl.shift":["street",Vector3(-1.89,1.5,-30.014),"读值夜交班便签","shrine"],
    "bowl.slip":["shop",Vector3(-.478,1.296,-1.497),"看柜沿的借碗便条","shop"],
    "detail.spin":["street",Vector3(8.88,1.59,4.26),"轻碰挂轮","front"],
    "detail.awning":["street",Vector3(9.481,1.878,7.995),"拉环撑开雨篷","south"],
    "detail.gutter":["street",Vector3(9.55,.07,9.18),"沿着水痕看","south"],
    "detail.notches":["school",Vector3(-3.448,1.084,.897),"近看两排刻痕","school"],
    "detail.frame":["studio",Vector3(4.47,1.46,2.63),"侧看取照夹","studio"],
    "detail.mug":["radio",Vector3(2.039,1.13,-4.08),"看椅边的搪瓷缸","radio"],
    "detail.eaves":["street",Vector3(.02,2.24,-27.26),"顺着檐线望向旧街","shrine"]
}
const ORIGIN := {
    "bike.rim":"bike.wheel","bike.frame":"bike.tube","bike.recognize":"npc_shop",
    "bike.owner":"npc_shop","seat.sketch":"seat.letter","seat.center":"seat.glass",
    "seat.right":"seat.glass","seat.dark":"seat.glass","seat.outside":"seat.glass",
    "bowl.mark":"bowl.vessel","bowl.aunt":"npc_shop","bowl.chief":"npc_radio","bowl.rumour":"bowl.vessel"
}
const WITNESS := {
    "npc_shop":["shop",L.SHOP_WITNESS+Vector3.UP*1.42,"询问吴婶","shop"],
    "npc_radio":["radio",Vector3(3.35,1.42,.5),"询问陈站长","radio"]
}
# Keep the typeset letter and the accessible reading on the same source.
const LETTER_1 := "听说旧凳子要换了。"
const LETTER_2 := "爸来等我的那晚，我对着玻璃"
const LETTER_3 := "画了两张。往右挪一步，白布结"
const LETTER_4 := "就让那根铜条挡住了。"
const LETTER_5 := "能替我认认吗？"
const LETTER_6 := "你们若还坐，就留下我的图。"
const LETTER_7 := "要是没人要了，挂个布签，"
const LETTER_8 := "我来接它。搬走以前，"
const LETTER_9 := "让最后一班收船的人"
const LETTER_10 := "也能坐一会儿。"
const LETTER_SENDER := "父亲许成海"
const LETTER_PS := "那天他离我，原来就差一个回头。"
const SKETCH_A := "正中，白结压住铜钉。"
const SKETCH_B := "往右一步，钉在框左，布结不见了。"
const SKETCH_C := "站在白砖上，再去缺角的那块。"
const SKETCH_D := "图上标的小箭头都朝着玻璃。"
const ORDER_BACK := "修妥后，取件签分别核对。"
const ORDER_INK := "代领处盖指印。"
const LOAN_NOTE := "吉 14，裂圈待补"
# Name, provenance, literal observation, question or limit, reverse / closer reading.
const PAPERS := {
    "bike.tag":["半张取件签","东巷 · 修理铺后门","邮 07。蓝色邮袋夹里压着半截红线，纸边泡掉了一角。","这个号写的是谁的东西？","背面渗着两滴链条油。铅笔写的箭头朝向巷南，旁边剩下「周转」二字。"],
    "bike.frame":["车架烙号","吉祥小卖部 · 檐下","上管下侧烙着「吉 14」。黑漆盖了两遍，刻字更早。","车架和轮子是不是一套？","提梁用的旧布缠在新漆外。右边有一道像月牙的凹痕。"],
    "bike.rim":["前轮冲印","吉祥小卖部 · 前轮","一块黄铜片铆在花鼓上，刻的是「邮 07」。","轮上有邮号，车架上也有吗？","两粒圆铆钉都在轮子一侧。转轮时，号码跟着轮子走。"],
    "bike.order":["修车工单  014","修理铺 · 长工作台","七月十六。吉 14，前圈裂，拆下留修。参照联号「邮 07」。","有联号，工单却没写借用的数量。","师傅的铅笔批注　「"+ORDER_BACK+ORDER_INK+"」"],
    "bike.loan":["周转簿  邮 07","邮政所 · 南墙借用架","七月十六。整车栏空白，部件「前轮」，数量「一只」。代领栏压着红指印，归还未填。","指印是谁按下的？","纸角用蓝墨记着「"+LOAN_NOTE+"」。归还那格没有擦掉重填的痕迹。"],
    "bike.recognize":["认车","吴婶 · 当面辨认","『提梁上那块布是我缠的。你看，底下磕掉一弯漆，跟月牙似的。』","她能认车，单凭这个还分不清前轮。","说着，她拿拇指在柜沿上比了一道弯。"],
    "bike.owner":["代领指印","吴婶 · 出示周转簿","『我按的是这个格。车是我的，轮子人家还要用哩。那几天下雨，修车师傅没少借我东西。』","她记得代领的东西。谁骑过这辆车仍无记录。","她把手指放在「代领人」下面，又轻轻挪回了「归还」那格。"],
    "seat.letter":["寄往西埠的信","许宁 · 2026 年夏","「"+LETTER_1+LETTER_2+LETTER_3+LETTER_4+LETTER_5+"」","她画的是屋里的凳子，还是窗外那条？","「"+LETTER_6+LETTER_7+LETTER_8+LETTER_9+LETTER_10+"」附记「"+LETTER_SENDER+"」。"],
    "seat.sketch":["两张速写","许宁 · 2003 年 7 月 17 日",SKETCH_A+SKETCH_B,"速写只画了凳子，画里没有人。",SKETCH_C+SKETCH_D],
    "seat.plan":["候船室修窗记录","东巷修理铺 · 墙板","七月十四。铜条距中线四十五公分。檐凳距玻璃半米，屋里一米半。灯头朝里。","在原有固定孔上用新布做一次复原。","中心白砖离窗一米。右面缺角砖横移七十五公分。两排凳背都碰得到这条水平线。"],
    "seat.center":["正中 · 亮灯","西埠 · 现场复原","站在白砖上，白结刚好压住铜钉。","光看正面，两条长凳难以区分。","同高的两处标记叠在一条视线上。"],
    "seat.right":["右移 · 亮灯","西埠 · 现场复原","右移到缺角砖，铜钉留在框左。白结藏在铜条后。","两个记号相对铜条的移动不同。","从缺角砖看，铜钉和白结在玻璃上的位置差了二十公分。"],
    "seat.dark":["正中 · 遮灯","西埠 · 现场复原","回到正中，遮住屋里的灯，另一层椅背暗了。只剩下铜钉。","哪一层影子随灯消失了？","即使看不见灯光变化，白结的轮廓也跟着消失了。"],
    "seat.outside":["换凳 · 反证","西埠 · 现场复原","改把新布系在檐下，右移时它仍贴着铜钉。","檐下的位置难以重现第二张画。","记号跟着钉子走，铜条挡不住它。"],
    "seat.stub":["寄物存根","西埠 · 旧寄物处","西寄 32。七月十七日，许成海。随身物件，油布包一件。","当班的人有没有记下这个号？","号码垫纸上也压着一个 32。存根只记领物的凭据，没有记下座位。"],
    "seat.shift":["交接簿","西埠 · 等候席西墙","七月十七。32 号的许师傅在白结那头坐下了，说等女儿。末班后替他把包收好。","交接簿能证明他在等人，不能证明他看见了谁。","纸背透得出交班人的签字，没有写离开的时间。"],
    "bowl.rumour":["多出来的碗","怀声祠 · 檐下","两张凳子，三只碗。夹条上有人写，缺口的那只，一直给没回来的人留着。","写纸条的人没留名字。","纸条没有年份，也没有写下当夜谁在场。"],
    "bowl.mark":["底款与补钉","怀声祠 · 木架","两枚铜钉跨过同一道裂口。顺着它们翻到底圈，旧墨里露出「换班」。","小卖部和广播站的人还认得这只碗吗？","裂纹绕到圈足。两个旧字都写在蓝圈里，旁边没有落款。"],
    "bowl.slip":["借碗便条","吉祥小卖部 · 柜沿","七月十二。祠前值夜，借出搪瓷碗三只，缺口者一。归还空白。","借了三只，平时有几个人值夜？","便条夹在柜沿，没记价钱。和旁边的赊账簿分开。"],
    "bowl.aunt":["添过的粥","吴婶 · 亲见","『我添过两回粥。第二回来的是个刚换下来的，手一直捂着那两颗铜钉。你问十七号？我记不得是哪天了。』","她记得换班的人，没认出特定日期。","吴婶把掌心合拢，像还捧着那只烫手的碗。"],
    "bowl.chief":["等人的碗","陈站长 · 转述","『老辈人管它叫等人的碗。怎么个等法，我也是听别人讲的。』","没有当事人的名字，也没有日期。","问到当夜，他摇了摇头。『我没去祠门口。』"],
    "bowl.shift":["值夜交班笺","怀声祠 · 木架右侧","七月十二。前后各坐两人。留一只给换班的周转，用毕洗净倒扣。交班人，老马。","这张纸只写了十二日的安排。","背面无字。没有七月十七日的交接记录。"]
}

static func spot(id: String) -> Array:
    var key: String = ORIGIN.get(id,id)
    return SPOTS.get(key, WITNESS.get(key,[]))
