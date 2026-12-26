extends RefCounted
## The claim is evaluated only after the documents and experiments exist.
## Choices never create observations, and incorrect inferences are reversible.
const R = preload("res://scripts/side_cases/records.gd")
const C = preload("res://scripts/side_cases/catalog.gd")
const STEPS := {
    "bike":[
        ["先抄给修车师傅。周转簿上借出去的到底是什么？",[
            ["邮政所的一整辆车","你认出了「邮 07」。周转簿上，「一」后面的量词是什么？","bike.loan"],
            ["前轮一只，车架另列","",""],
            ["一对车轮，借给了修理铺","工单只说卸下裂圈。核对借出部件的数量。","bike.order"]]],
        ["代领格里有红指印。可以替吴婶写下哪句话？",[
            ["她认车也代领了轮子，谁骑过还不知道","",""],
            ["她在七月十七日骑去了邮政所","哪张纸登记过骑车人的去向？问话里提到的是领件，没提行程。","bike.owner"],
            ["邮政所把轮子送给了她","再看一眼周转簿的最后一栏。空着就等于不用还了吗？","bike.loan"]]]
    ],
    "seat":[
        ["同样一块白布，系在哪里能重现两幅速写？",[
            ["屋檐下，和铜钉贴在一起","换到檐下再往右站。布结和铜钉能被铜条分开吗？","seat.outside"],
            ["两种位置都行","只看白砖正中容易重合。试着盖住灯，再去右边。","seat.dark"],
            ["屋内，玻璃里看见的是倒影","",""]]],
        ["凭什么把这条凳子和许师傅连起来？",[
            ["白结就是许师傅的，图上画了他","图上没有画人。复原用的这块白布又是哪一年的？","seat.sketch"],
            ["交接簿说白结那头，存根把名字与 32 号对上","",""],
            ["从玻璃能看出他回头望见了女儿","那晚谁看见了谁，没有写进交接簿。","seat.shift"]]]
    ],
    "bowl":[
        ["先记下这只碗平常的用处。哪一笔有实物和交班笺作证？",[
            ["值夜时换班周转","",""],
            ["永远空着等人，谁也不能拿","第三只碗上打过补钉。七月十二的交班人让谁洗碗？","bowl.shift"],
            ["卖粥时收钱用的量碗","便条上记了几只。上面有价钱吗？","bowl.slip"]]],
        ["七月十七日，这只碗给了谁？",[
            ["给小禾了","那一栏写的是哪天？碗底没有人名。","bowl.mark"],
            ["给了刚下班的人","吴婶确实添过粥。她还记得准确日期吗？","bowl.aunt"],
            ["当夜使用者无记录","",""]]],
        ["最后一行怎样写「等人的碗」？",[
            ["陈站长亲眼见到的事","听谁说，和亲眼见，隔了几个人？","bowl.chief"],
            ["留下街坊转述，注明说话人","",""],
            ["已有换班用途，传闻必定是假的","知道一种用法，就能把另一种说法抹去吗？","bowl.rumour"]]]
    ]
}
const OPTIONS := {
    "bike":["把车架签留在车上，前轮签挂在修理铺轮架。后门夹一张分领联。","把两张签夹在后门同一块板上，约两家一起来认。"],
    "seat":["按许宁的意思，在室内长凳挂软布签。收船的人仍可坐下歇脚。","把她寄来的座位图贴在凳边。旅客仍可坐下等人。"],
    "bowl":["洗净缺口碗，倒扣在换班架上。把洗碗布搭在旁边。","在木架的卡片上抄下两个说法，分别写清出处。"]
}
const GAPS := {
    "bike.wheel":"两道旧印是否在同一件东西上？到小卖部檐下看这辆车。",
    "bike.order":"修车师傅拆了什么？东巷长工作台有一联工单。",
    "bike.loan":"纸上的「邮」字指向借用架。沿邮政所南墙找周转簿。",
    "npc_shop":"把手里的东西带到吉祥小卖部，听听吴婶怎么说。",
    "npc_radio":"问问广播站的陈站长，这个叫法是从哪儿来的。",
    "seat.letter":"候船室长椅旁的信封里有当年的画。",
    "seat.plan":"要复原窗边的位置，得先看修理铺墙上的旧测绘记录。",
    "seat.glass":"在候船室侧窗核对速写。动灯、换位，再换到檐下试一次。",
    "seat.stub":"一个寄物号能对上人名吗？看看候船室的寄物抽屉。",
    "seat.shift":"有没有人记下那晚等船的事？去候船室西墙看看。",
    "bowl.vessel":"怀声祠门外有只缺口碗。沿着两枚补钉翻看底圈。",
    "bowl.slip":"这批碗从哪里借的？小卖部柜沿夹着一张便条。",
    "bowl.shift":"平常怎么值夜？查一查祠门外木架上的交班笺。"
}

static func next_id(group: String, facts: Dictionary) -> String:
    if group == "bike" and facts.has("bike.tag") and not facts.has("bike.loan"): return "bike.loan"
    if group == "bike" and facts.has("bike.loan") and not facts.has("bike.owner"): return "bike.owner"
    if group == "bowl" and facts.has("bowl.mark") and not facts.has("bowl.shift"): return "bowl.shift"
    for id in R.PROOF.get(group,[]):
        if not facts.has(id): return id
    return ""

# Keep the original observation verbatim. Write the margin in the present
# tense from the entire folder, never from whichever page was turned last.
const QUESTIONS_BY_GAP := {
    "bike.rim":"前轮上打的是什么号？",
    "bike.frame":"轮上有邮号，车架上也有吗？",
    "bike.order":"修车那天，师傅从这辆车上卸下了什么？",
    "bike.loan":"周转簿把那个号写在整车栏，还是部件栏？",
    "bike.owner":"代领栏里是谁的指印？",
    "seat.letter":"两条长凳都在窗边。来信要找的是哪一条？",
    "seat.plan":"修窗时量过没有？要知道凳脚和玻璃隔了多远。",
    "seat.center":"站回正中的白砖，白结和铜钉离得有多远？",
    "seat.right":"往右挪一块砖，白结和铜钉还在一起吗？",
    "seat.dark":"正中遮住灯，玻璃上的两层影子还在吗？",
    "seat.outside":"把布换到檐下，再往右挪，还能看见画里的样子吗？",
    "seat.stub":"寄物号能对上人名吗？",
    "seat.shift":"交班的人记不记得那位旅客坐在哪一头？",
    "bowl.mark":"缺口下有两枚补钉。顺着裂纹能找到记号吗？",
    "bowl.slip":"那批碗是什么时候借的？借了多少只？",
    "bowl.aunt":"给值夜人添过粥的人，还认得这两颗铜钉吗？",
    "bowl.chief":"谁管它叫等人的碗？那人当时在场吗？",
    "bowl.shift":"值夜的人怎样分那几只碗？"
}
const READY_QUESTIONS := {
    "bike":"哪张签跟车，哪张签跟轮？指印又能证明什么？",
    "seat":"哪条长凳对得上两张画？还有哪一笔能对上人？",
    "bowl":"平常的用处、十七日的事、街坊的话，哪些能写在一起？"
}

static func question(group: String, facts: Dictionary) -> String:
    return str(QUESTIONS_BY_GAP.get(next_id(group,facts),READY_QUESTIONS.get(group,"")))

static func limit(group: String, facts: Dictionary) -> String:
    match group:
        "bike":
            if facts.has("bike.owner"): return "代领人认了指印。谁骑过车，仍然没有凭据。"
            if facts.has("bike.loan"): return "整车栏空着。部件栏和数量栏要连起来读。"
            if facts.has("bike.order"): return "工单记的是拆下的旧件，参照联号没有写出借的数量。"
            if facts.has_all(["bike.rim","bike.frame"]): return "两个号刻在不同的地方，光凭一个号认不出整辆车。"
            if facts.has("bike.frame"): return "车架认得出来，前轮是不是一起配的，还说不准。"
            if facts.has("bike.rim"): return "铜片跟着轮子转，车架未必用同一个号。"
            return "取件签只剩半张。一个号码说明不了借的是什么。"
        "seat":
            if facts.has_all(["seat.shift","seat.stub"]): return "寄物号能对上等人的旅客。那晚他望见了谁，簿子没说。"
            if facts.has("seat.outside") and facts.has("seat.right"): return "同一块布换了地方，右移时和铜钉的距离就变了。"
            if facts.has("seat.right"): return "右移时两个记号分开了。画上看不见布结，不等于布被人取走。"
            if facts.has("seat.center"): return "正面两处记号重叠，单凭这一眼分不出远近。"
            if facts.has("seat.shift"): return "交接簿留了寄物号，没有画下靠窗的座次。"
            if facts.has("seat.stub"): return "存根上有名字和包裹，没有写他坐在哪条凳子上。"
            if facts.has("seat.letter"): return "两张画里都没有人。先对位置，再核姓名。"
            return "修窗留下了尺寸，没留下哪一晚是谁在等。"
        "bowl":
            if facts.has_all(["bowl.aunt","bowl.chief"]): return "吴婶亲眼见过添粥，陈站长听过叫法。两人都没指明十七日。"
            if facts.has("bowl.aunt"): return "吴婶记得那两颗铜钉，记不准添粥的日子。"
            if facts.has("bowl.chief"): return "陈站长记得的是别人的说法。"
            if facts.has("bowl.shift"): return "值夜安排写的是七月十二日，往后几天怎样用，没有记载。"
            if facts.has("bowl.slip"): return "便条记了借碗的数目。不能据此推算有几个人同时坐着。"
            if facts.has("bowl.mark"): return "底圈的旧字没有日期，也没有人名。"
            return "夹条上没署名，也没写是哪一年。"
    return ""

static func missing(group: String, facts: Dictionary) -> String:
    var id := next_id(group,facts)
    if id == "bike.rim" and facts.has("bike.frame"): return "车架号有了。前轮花鼓也有一道旧印，转到亮处才能看清。"
    if id == "seat.center": return "在候船室侧窗，把布系在屋里、开灯，站回正中再看。"
    if id == "seat.right": return "保留屋里的白结和内灯，站到右边的缺角砖上看。"
    if id == "seat.dark": return "侧窗的布留在屋里。回到正中，遮住内灯再看。"
    if id == "seat.outside": return "在侧窗把白布换到檐下。开灯，移到右边再看一次。"
    if id == "bike.frame": return "车架上的烙号还没对过。再看一次小卖部檐下那辆车。"
    return str(GAPS.get(C.ORIGIN.get(id,id),"把手里的原件摊开，可以写下自己的判断了。"))

static func lead(group: String, file: R) -> Dictionary:
    if group == "" or not file.known(group) or file.complete(group): return {}
    var id := next_id(group,file.facts)
    var form := {"key":group,"watch":"","zone":"","name":"按 J 查街坊手记","detail":"按 J 查街坊手记，核实后再决定如何处理。"}
    if id.is_empty(): return form
    var site := C.spot(id)
    form.zone=site[0]
    form.at=site[1]
    form.name=site[2]
    form.detail=missing(group,file.facts)
    form["id"]=C.ORIGIN.get(id,id)
    return form
