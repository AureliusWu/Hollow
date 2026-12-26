extends Control
## Type-set originals with legible fields and unfalsified blank cells. 2026
## pencil notes stay outside the 2003 form. Mouse and keyboard use one state.
const Ink = preload("res://scripts/ui/ink.gd")
const C = preload("res://scripts/side_cases/catalog.gd")
const CONTENT := {
    "bike.order":["怀声修理铺   拆修联","2003  /  07  /  16","014",["车架","作业","参照联号"],["吉 14","拆下裂圈","邮 07"],"旧轮留修    ·    雨后取件","分签核对，代领处盖指印。"],
    "bike.loan":["怀声邮政所   周转簿","2003  /  07  /  16","邮 07",["整车","部件","数量"],["","前轮","一只"],"代领人                     归还","吉 14   /   裂圈待补"],
    "bike.tag":["邮袋夹   取件签","雨水洇开","02",["取件号","代领人","日期"],["邮 07","",""],"","纸上有两滴油。"],
    "seat.plan":["西埠    修窗记录","2003  /  07  /  14","西侧  2",["檐凳","里凳","铜条"],["0.50 m","1.50 m","0.45 m"],"白砖离窗 1 m   /   向右 0.75 m","对齐原有凳脚孔，灯头朝里。"],
    "seat.shift":["西埠    值班交接簿","2003  /  07  /  17","末班",["号头","称呼","位置"],["32","许师傅","白结那头"],"坐下等女儿，末班后替他收包。","交班处有一道铅笔线。"],
    "seat.stub":["怀声河客渡   寄物存根","2003  /  07  /  17","32",["寄物号","寄件人","件数"],["西寄 32","许成海","油布包 壹"],"西寄 32    凭号领物","垫纸上也压着 32。"],
    "bowl.slip":["吉祥小卖部    借条","2003  /  07  /  12","祠前",["种类","数量","归还"],["搪瓷碗","三只",""],"缺口者一    ·    值夜借用","与柜台的货款分记。"],
    "bowl.shift":["值夜交班笺","2003  /  07  /  12","夜班",["在座","周转","交班人"],["两人","一只","老马"],"给换班的留一只。洗净倒扣。","背面未见续记。"],
    "ledger":["吉祥小卖部   七月赊账簿","二〇〇三年","07",["日期","品名","姓名"],["7 月 20","汽水 壹瓶","林小禾"],"赊    /    未记取货人相貌","隔页压痕，三行同一笔迹。"]
}
signal turned
var item:=""
var back:=false
var zoom:=false
var bold:=false
var pen:=Color("1f3933")
var ruled:=Color("577665")
var mark:=Color("9c392b")
var stock:=Color("e6d5ab")

func setup(id: String, reverse: bool, enlarged: bool, contrast: bool) -> void:
    item=id
    back=reverse
    zoom=enlarged
    bold=contrast
    set_meta("inspection",true)
    mouse_filter=Control.MOUSE_FILTER_STOP
    mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
    clip_contents=true
    if bold:
        pen=Color("0d221d")
        ruled=Color("283e37")
        mark=Color("781d1b")
        stock=Color("fff2d8")
    resized.connect(queue_redraw)

func _gui_input(event: InputEvent) -> void:
    if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
        accept_event()
        turned.emit()

func _type(x: float,y: float,s: String,points: int,color: Color,text_width := -1.,title := false) -> void:
    draw_string(Ink.TITLE if title else Ink.BODY,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_CENTER if text_width>0 else HORIZONTAL_ALIGNMENT_LEFT,text_width,points,color)

func _grain() -> void:
    draw_rect(Rect2(-6,6,384,453),Color("030a0d66"))
    draw_rect(Rect2(0,0,384,452),stock)
    draw_rect(Rect2(10,10,364,432),Color("8f79563d"),false,1.)
    var rng:=RandomNumberGenerator.new()
    rng.seed=379
    for i in 182:
        var start:=Vector2(rng.randf_range(3,357),rng.randf_range(0,452))
        draw_line(start,start+Vector2(rng.randf_range(1,23),rng.randf_range(-2,2)),Color("8159321a"),.85,true)
    for i in 7:
        draw_circle(Vector2(12,89+43*i),3,Color("766341"))
        draw_circle(Vector2(13,90+43*i),2.2,Color("253835"))
    draw_colored_polygon(PackedVector2Array([Vector2(348,452),Vector2(384,416),Vector2(384,452)]),Color("9e8867"))
    draw_colored_polygon(PackedVector2Array([Vector2(348,452),Vector2(384,416),Vector2(348,416)]),Color("f3e8c8"))
    draw_line(Vector2(32,114),Vector2(356,114),mark,1.8)

func _draw() -> void:
    draw_rect(Rect2(Vector2.ZERO,size),Color("0b1e1f"))
    var k:=minf((size.x-8.)/384.,(size.y-8.)/452.)*(1.39 if zoom else 1.)
    if k<=0.: return
    draw_set_transform(size*.5-Vector2(192,226)*k,0.,Vector2.ONE*k)
    _grain()
    if item in CONTENT:
        _form(CONTENT[item])
    elif item in ["seat.letter","seat.sketch"]:
        _letter()
    elif item.begins_with("seat."):
        _window_sketch(166,item in ["seat.right","seat.outside"],item)
        _type(28,86,"西埠侧窗   /   现场复原",24,pen,328,true)
        _type(28,352,C.PAPERS[item][0],21,mark,328,true)
        _type(28,397,"怀声河   ·   2026 年夏",15,ruled,328)
    else:
        _memo()
    if item=="bike.tag": _torn_corner()
    draw_set_transform(Vector2.ZERO)

func _torn_corner() -> void:
    # Missing corner interrupts the ruling itself. Flipping reverses the tear
    # and the eyelet, so the player can check which side was still attached.
    var edge:=PackedVector2Array([Vector2(384,248),Vector2(363,267),Vector2(365,275),
        Vector2(341,286),Vector2(325,318),Vector2(299,322),Vector2(294,340),
        Vector2(278,344),Vector2(267,361),Vector2(247,363),Vector2(250,378),
        Vector2(209,398),Vector2(202,413),Vector2(166,432),Vector2(156,452)])
    if back:
        for j in edge.size(): edge[j].x=384.-edge[j].x
    var cut:=edge.duplicate()
    cut.append(Vector2(0. if back else 384.,452))
    draw_colored_polygon(cut,Color("0b1e1f"))
    draw_polyline(edge,Color("b99e69"),2.6,true)
    var hole:=Vector2(40 if not back else 344,74)
    draw_circle(hole,13.,Color("aa8145"))
    draw_circle(hole,8.,Color("0b1e1f"))
    var end:=hole+Vector2(31. if back else -31.,-60.)
    draw_line(hole,end,Color("932617"),4.2,true)
    draw_line(hole,end+Vector2(-1,8),Color("ce4731"),1.4,true)
    if not back:
        draw_arc(Vector2(337.,288.),56.,2.42,5.5,31,Color("6b603a44"),3.,true)
        _type(34,356,"周转联",17,ruled)
        _type(102,373,"南墙",15,ruled)

func _form(data: Array) -> void:
    _type(28,44,str(data[1]),16,ruled)
    _type(246,44,str(data[2]),18,mark,105)
    _type(20,92,str(data[0]),24,pen,344,true)
    if back:
        _type(28,158,"背 页    /    透 光",17,ruled)
        for row in 5:
            draw_line(Vector2(32,197+row*37),Vector2(355,197+row*37),Color("7a69426a"))
        if item=="ledger":
            _ledger_ink(data,true)
        elif item=="bike.tag":
            draw_circle(Vector2(137,187),29,Color("473a1f40"))
            draw_circle(Vector2(192,231),14,Color("473a1f66"))
            _type(54,279,"周 转     →",24,pen)
        _type(28,350 if item=="ledger" else 325,str(data[6]),19,pen,328,true)
        return
    var y0:=162 if item!="ledger" else 127
    var section:=70 if item!="ledger" else 47
    var rows:=2 if item!="ledger" else 4
    for i in 4:
        draw_line(Vector2(30+108*i,y0),Vector2(30+108*i,y0+rows*section),ruled,1.4)
    for i in rows+1:
        draw_line(Vector2(30,y0+i*section),Vector2(354,y0+i*section),ruled,1.3)
    draw_rect(Rect2(31,y0+1,322,section-2),Color("33645c1c"))
    if item=="ledger":
        _ledger_ink(data,false)
    for col in 3:
        _type(30+col*108,y0+section*.5+7,data[3][col],19,pen,108)
        if item!="ledger": _type(30+col*108,y0+section*1.5+8,data[4][col],21,Color("163e54"),108,true)
    _type(31,357,data[5],18,pen,322,true)
    if item=="bike.loan":
        for i in 7:
            draw_arc(Vector2(158,352),5.+i*2.1,-2.66+i*.37,2.74+i*.26,32,Color("a33529cb"),1.4,true)
        draw_line(Vector2(281,365),Vector2(347,365),ruled)
    if item=="seat.stub":
        draw_dashed_line(Vector2(25,381),Vector2(353,381),ruled,1.,5.)
        _type(30,413,"西寄 32     /    客存联",20,mark,318,true)
    elif item!="bike.tag":
        _type(27,408,"怀 声 镇    ·    二 〇 〇 三",14,ruled,327)

func _letter() -> void:
    _type(33,45,"许  宁   /   西埠收",16,ruled)
    _type(22,91,"夹在信里的两张速写",24,pen,338,true)
    _window_sketch(136,false,"seat.center")
    _window_sketch(286,true,"seat.right")
    if back:
        draw_rect(Rect2(24,164,337,134),Color("ebd9aef5"))
        _type(28,217,"「让最后一班收船的人",21,pen,328,true)
        _type(28,257,"也能坐一会儿。」",21,pen,328,true)
    _type(26,424,"七月十七    ·    白砖与缺角砖",16,ruled,328)

func _window_sketch(y: float,right: bool,id: String) -> void:
    var bar := 257.
    var anchor:=205. if right else 143.
    draw_rect(Rect2(51,y,280,109),Color("36564c14"))
    draw_rect(Rect2(51,y,280,109),ruled,false,1.5)
    for i in 3:
        draw_line(Vector2(61,y+47+i*17),Vector2(324,y+49+i*17),ruled,1.8,true)
    if id!="seat.dark" and id!="seat.right":
        for d in [-1.,1.]:
            draw_arc(Vector2(anchor+d*13,y+38),12,0,TAU,24,pen,2.,true)
            draw_line(Vector2(anchor,y+41),Vector2(anchor+d*8,y+77),pen,2.,true)
    draw_circle(Vector2(anchor,y+42),7,mark)
    draw_line(Vector2(anchor-4,y+42),Vector2(anchor+4,y+42),stock,1.8)
    draw_rect(Rect2(bar-6,y,12,109),ruled)
    _type(64,y+23,"右一步" if right else "正中",16,pen)

func _memo() -> void:
    var entry:Array=C.PAPERS[item]
    _type(31,43,"走 访 手 记    /    2026",16,ruled)
    _type(26,93,entry[0],24,pen,328,true)
    for i in 7:
        draw_line(Vector2(33,170+34*i),Vector2(354,170+34*i),Color("48665770"))
    var text:=str(entry[4] if back else entry[2])
    for i in mini(7,ceili(text.length()/15.)):
        _type(40,161+i*34,text.substr(i*15,15),20,pen,-1.,true)
    _type(30,410,entry[1],16,mark,319)


# Backlight shows the same page in registration. Hand pressure is drawn twice
# with one-pixel relief; the neighbouring names stay intentionally unreadable.
func _ledger_ink(data: Array, relief: bool) -> void:
    for layer in (2 if relief else 1):
        var deep:=relief and layer==0
        var offset:=Vector2(1.25,1.5) if deep else Vector2.ZERO
        var ink:=Color("ffedbe") if deep else Color("645839b0") if relief else Color("163e54")
        for col in 3:
            _type(30+col*108+offset.x,252.5+offset.y,data[4][col],21,ink,108,true)
        var faint:=Color(ink,.4 if relief else .51)
        for row in [0,2]:
            var line: int=198+row*47
            _type(52+offset.x,line+6+offset.y,"7 月",19,faint,-1.,true)
            _type(138+offset.x,line+6+offset.y,"火柴 贰盒" if row==0 else "咸盐 壹包",19,faint,108,true)
            # Only fragments of the day and the neighbouring signatures have
            # survived. Each stroke is repeated in register on the back.
            for k in 4:
                var origin:=Vector2(99 if k==0 else 243+22*k,line+sin(k*2.31+row)*1.86)+offset
                var flourish:=float((row+k)%3)
                var width:=.83 if k==0 or k==3 else 1.
                var strokes: Array
                match (k+row)%4:
                    0: strokes=[[-1,-5,9,-7,5,-3,2,3,5,6,11,-1]]
                    1: strokes=[[0,-5,7,-6,2,6],[-1,0,12,-1,9,3,7,-3],[10,-9,11,6,16,3]]
                    2: strokes=[[4,-9,-1,1],[3,-4,2,7],[6,-1,12,-7,9,1,12,6,17,3]]
                    _: strokes=[[-2,-5,14,-8,6,2,3,-2,14,-1],[7,-8,3,6,12,2,17,1]]
                for trace in strokes:
                    var stroke:=PackedVector2Array()
                    for t in range(0,trace.size(),2):
                        stroke.append(origin+Vector2(float(trace[t])*width+float(trace[t+1])*.144,float(trace[t+1])+flourish))
                    draw_polyline(stroke,faint,1.54,true)
        # Three repeatable strokes tie the centre line to the rest of the page.
        for j in 3:
            var at:=Vector2(332.,206.+47*j)+offset
            draw_polyline(PackedVector2Array([at,at+Vector2(6,-3),at+Vector2(9,-7),at+Vector2(15,-5)]),faint,1.4,true)
