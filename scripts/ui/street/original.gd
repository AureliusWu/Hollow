extends Control
## Type-set originals with legible fields and unfalsified blank cells. 2026
## pencil notes stay outside the 2003 form. Mouse and keyboard use one state.
const Ink = preload("res://scripts/ui/ink.gd")
const C = preload("res://scripts/side_cases/catalog.gd")
const Glass = preload("res://scripts/sets/side_window.gd")
const CONTENT := {
    "bike.order":["怀声修理铺   拆修联","2003  /  07  /  16","014",["车架","作业","参照联号"],["吉 14","拆下裂圈","邮 07"],"旧轮留修    ·    雨后取件",C.ORDER_BACK],
    "bike.loan":["怀声邮政所   周转簿","2003  /  07  /  16","邮 07",["整车","部件","数量"],["","前轮","一只"],"代领人                     归还",C.LOAN_NOTE],
    "bike.tag":["邮袋夹   取件签","雨水洇开","02",["取件号","代领人","日期"],["邮 07","",""],"",""],
    "seat.plan":["西埠    修窗记录","2003  /  07  /  14","西侧  2",["檐凳","里凳","铜条"],["0.50 m","1.50 m","0.45 m"],"凳脚孔照旧    ·    灯头朝里","白砖离窗 1 m   /   向右 0.75 m"],
    "seat.shift":["西埠    值班交接簿","2003  /  07  /  17","末班",["号头","称呼","位置"],["32","许师傅","白结那头"],"坐下等女儿，末班后替他收包。",""],
    "seat.stub":["怀声河客渡   寄物存根","2003  /  07  /  17","32",["寄物号","寄件人","件数"],["西寄 32","许成海","油布包 壹"],"西寄 32    凭号领物",""],
    "bowl.slip":["吉祥小卖部    借条","2003  /  07  /  12","祠前",["种类","数量","归还"],["搪瓷碗","三只",""],"缺口者一    ·    值夜借用",""],
    "bowl.shift":["值夜交班笺","2003  /  07  /  12","夜班",["每班","周转","交班人"],["两人","一只","老马"],"给换班的留一只。洗净倒扣。",""],
    "ledger":["吉祥小卖部   七月赊账簿","二〇〇三年","07",["日期","品名","姓名"],["7 月 20","汽水 壹瓶","林小禾"],"赊    /    未记取货人相貌","隔页压痕，三行同一笔迹。"]
}
signal turned
var item:=""
var back:=false
var zoom:=false:
    set(value):
        if zoom!=value:
            zoom=value
            place_detail()
var unfolded:=false
var bold:=false
# Coordinates in paper space. Keep the focus bounded at any window size.
const HALF := Vector2(192,226)
var focal_point:=Vector2.ZERO
var moved:=false
var pan: Vector2:
    get:
        var edge:=pan_limits()
        return focal_point.clamp(-edge,edge)
var holding:=false
var dragging:=false
var pressed_at:=Vector2.ZERO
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

func place_detail() -> void:
    # Start on the substantive lines, keeping both sketch captions and the
    # letter's postscript visible even if the date is initially above the edge.
    moved=false
    focal_point=Vector2(0,46) if zoom and item in ["seat.sketch","seat.letter"] else Vector2.ZERO
    queue_redraw()

func _scale_on_page() -> float:
    return minf((size.x-8.)/384.,(size.y-8.)/452.)*(1.39 if zoom else 1.)

func pan_limits() -> Vector2:
    var k:=_scale_on_page()
    if not zoom or k<=0.: return Vector2.ZERO
    return (HALF-(size-Vector2(8,8))/(2.*k)).max(Vector2.ZERO)

func _pan(delta: Vector2) -> void:
    var limit:=pan_limits()
    var before:=pan
    var next:=(before+delta).clamp(-limit,limit)
    if next.is_equal_approx(before): return
    # Preserve the other axis when resizing makes its full extent visible.
    if not is_equal_approx(next.x,before.x): focal_point.x=next.x
    if not is_equal_approx(next.y,before.y): focal_point.y=next.y
    moved=true
    queue_redraw()

func _input(event: InputEvent) -> void:
    if not zoom or not is_visible_in_tree() or is_queued_for_deletion(): return
    if event is InputEventKey and event.pressed:
        match event.keycode:
            KEY_W: _pan(Vector2.UP*38.)
            KEY_S: _pan(Vector2.DOWN*38.)
            KEY_A: _pan(Vector2.LEFT*38.)
            KEY_D: _pan(Vector2.RIGHT*38.)
            _: return
        get_viewport().set_input_as_handled()

func _gui_input(event: InputEvent) -> void:
    if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
        accept_event()
        if event.pressed:
            pressed_at=event.position
            holding=true
            dragging=false
        elif holding:
            holding=false
            if not dragging: turned.emit()
    elif zoom and holding and event is InputEventMouseMotion:
        if (event.button_mask & MOUSE_BUTTON_MASK_LEFT)==0:
            holding=false
            return
        if event.position.distance_squared_to(pressed_at)>16.: dragging=true
        if dragging:
            _pan(-event.relative/maxf(_scale_on_page(),.01))
            accept_event()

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
    var k:=_scale_on_page()
    if k<=0.: return
    draw_set_transform(size*.5-(HALF+pan)*k,0.,Vector2.ONE*k)
    _grain()
    if item in CONTENT:
        _form(CONTENT[item])
    elif item=="seat.letter":
        _letter()
    elif item=="seat.sketch":
        _sketch()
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
        _form_back(data)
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
    if item=="seat.shift":
        _shift_sign(false)
        _type(197,409,"离开时间",15,ruled)
        draw_line(Vector2(264,411),Vector2(343,411),ruled)
    elif item=="seat.stub":
        draw_dashed_line(Vector2(25,381),Vector2(353,381),ruled,1.,5.)
        _type(30,413,"西寄 32     /    客存联",20,mark,318,true)
    elif item!="bike.tag":
        _type(27,408,"怀 声 镇    ·    二 〇 〇 三",14,ruled,327)

func _shift_sign(translucent: bool) -> void:
    var ink:=Color(pen,.6 if translucent else 1.)
    var x:=275 if translucent else 104
    if not translucent: _type(33,409,"交班",15,ruled)
    for stroke in [[-27,-10,-17,-13,-22,2,0,-16,-7,-1,-13,-3],[-4,-21,1,-14,10,-11,0,-1,6,-3,12,1,30,-4]]:
        var line:=PackedVector2Array()
        for i in range(0,stroke.size(),2):
            line.append(Vector2(x+(-1 if translucent else 1)*stroke[i],408+stroke[i+1]))
        draw_polyline(line,ink,1.45,true)

func _form_back(data: Array) -> void:
    # Reproduce evidence, including empty fields. Editorial notes stay in the facing column.
    _type(28,158,"背 页    /    透 光",17,ruled)
    for row in 5:
        draw_line(Vector2(32,197+row*37),Vector2(355,197+row*37),Color("7a69426a"))
    match item:
        "ledger":
            _ledger_ink(data,true)
            _type(28,350,str(data[6]),19,pen,328,true)
        "bike.tag":
            draw_circle(Vector2(137,187),29,Color("473a1f40"))
            draw_circle(Vector2(192,231),14,Color("473a1f66"))
            _type(54,279,"周 转     →",24,pen)
        "bike.order":
            _type(39,250,data[6],21,pen,-1.,true)
            _type(39,287,C.ORDER_INK,21,pen,-1.,true)
        "bike.loan":
            _type(117,325,data[6],20,Color("173d65"),-1.,true)
        "seat.shift":
            _shift_sign(true)
        "seat.stub":
            _type(30,251,"32",54,Color("fff0c5"),324,true)
            _type(28,249,"32",54,Color("655434bc"),324,true)
        "seat.plan":
            _type(28,225,data[6],19,pen,328,true)
            _type(28,263,"两排凳背    /    同高",19,pen,328,true)
            _type(28,303,"缺角砖在白砖右面",19,pen,328,true)

# Fold the letter shut until the player has chosen how to return the bench.
# The postscript changes neither the proof nor the author's account.
func reading() -> String:
    var words: String=C.PAPERS[item][4 if back else 2]
    if item=="seat.letter":
        if back and unfolded: words+="　折角下　「"+C.LETTER_PS+"」"
        return ("背页誊本    " if back else "正面誊本    ")+words
    if item=="seat.sketch":
        return ("图背标注    " if back else "速写图说    ")+words
    if item in CONTENT:
        return ("背页细读    " if back else "正面摘记    ")+words
    return ("走访补记    " if back else "当时所记    ")+words

func _letter() -> void:
    _type(34,46,"许  宁     /     2026  年夏",16,ruled)
    _type(31,93,"西埠候船室的师傅们",23,pen,-1.,true)
    # The wire passes over the envelope on one side and doubles back beneath.
    var clamp:=Color("785c36")
    if not back:
        draw_arc(Vector2(331,61),11.,0.,PI,19,clamp,3.2,true)
        draw_line(Vector2(320,-1),Vector2(320,61),clamp,3.2,true)
        draw_line(Vector2(342,26),Vector2(342,61),clamp,3.2,true)
        draw_line(Vector2(322,3),Vector2(322,58),Color("fff0c4"),.86,true)
    else:
        draw_arc(Vector2(54,10),8.,PI,TAU,17,clamp,2.5,true)
        for x in [46,62]: draw_line(Vector2(x,10),Vector2(x,24),clamp,2.5,true)
    var lines: Array=[C.LETTER_6,C.LETTER_7,C.LETTER_8,C.LETTER_9,C.LETTER_10] if back else [C.LETTER_1,C.LETTER_2,C.LETTER_3,C.LETTER_4,C.LETTER_5]
    for i in lines.size():
        var y:=159.+i*38.
        draw_line(Vector2(32,y+8),Vector2(352,y+8),Color("85614772"),1.,true)
        var indent:=i in [0,3] if back else i in [0,4]
        _type(51 if indent else 32,y,lines[i],21,pen,-1.,true)
    if back:
        _type(34,360,"附记    /    "+C.LETTER_SENDER,18,mark)
        draw_dashed_line(Vector2(30,378),Vector2(349,378),Color("835d406f"),1.,5.)
        if unfolded:
            _type(34,409,C.LETTER_PS,18,pen,-1.,true)
        else:
            draw_colored_polygon(PackedVector2Array([Vector2(19,379),Vector2(365,379),Vector2(345,430),Vector2(19,422)]),Color("d7c69f"))
            draw_line(Vector2(19,422),Vector2(345,430),Color("835d404c"),2.,true)
    else:
        _type(259,364,"许  宁",24,pen,-1.,true)
        _type(34,408,"随信附上    /    速写两张",16,mark)

func _sketch() -> void:
    _type(29,43,"许  宁   /   2003 . 07 . 17",16,ruled)
    _type(223,43,"西埠",16,mark,128)
    _type(26,91,"两块地砖" if back else "候船室的侧窗",24,pen,332,true)
    if not back:
        _window_sketch(133,false)
        _window_sketch(275,true)
        _type(26,260,C.SKETCH_A,17,pen,332)
        _type(26,402,C.SKETCH_B,17,pen,332)
        return
    _type(28,153,"玻    璃",18,ruled,328,true)
    for y in [167,171]:
        draw_line(Vector2(41,y),Vector2(342,y),ruled,1.8,true)
    for x in [114,270]:
        # Both viewing arrows face the glass. Only the right tile is chipped.
        draw_line(Vector2(x,252),Vector2(x,186),mark,3.4,true)
        draw_polyline(PackedVector2Array([Vector2(x-12,206),Vector2(x,185),Vector2(x+12,206)]),mark,3.4,true)
        var tile:=PackedVector2Array([Vector2(x-45,244),Vector2(x+45,244)])
        if x==270:
            tile.append_array(PackedVector2Array([Vector2(x+45,293),Vector2(x+26,293),Vector2(x+26,313)]))
        else:
            tile.append(Vector2(x+45,313))
        tile.append(Vector2(x-45,313))
        tile.append(tile[0])
        draw_colored_polygon(tile,Color("fff6de") if x==114 else Color("ad9e7f60"))
        draw_polyline(tile,pen,2.4,true)
        _type(x-45,285,"白砖" if x==114 else "缺角砖",18,pen,90,true)
    _type(26,361,C.SKETCH_C,19,pen,332,true)
    _type(26,396,C.SKETCH_D,17,ruled,332)

func _window_sketch(y: float,right: bool) -> void:
    # Use the same projection as the window test. The drawing only records
    # what could be seen, never which side of the glass the knot was on.
    var anchor:=171.+Glass.ray_x(Glass.STEP if right else 0.,Glass.PIER)*157.
    var bar:=171.+Glass.COPPER*157.
    draw_rect(Rect2(48,y,288,98),Color("36564c11"))
    draw_rect(Rect2(48,y,288,98),ruled,false,1.5)
    for i in 3:
        draw_line(Vector2(56,y+47+i*17),Vector2(329,y+49+i*17),ruled,1.8,true)
    for x in [65,311]:
        draw_line(Vector2(x,y+45),Vector2(x,y+98),pen,2.,true)
    if not right:
        for d in [-1.,1.]:
            draw_circle(Vector2(anchor+d*14,y+39),13,Color("fffae2"))
            draw_arc(Vector2(anchor+d*14,y+39),13,0,TAU,24,pen,2.,true)
            draw_line(Vector2(anchor,y+43),Vector2(anchor+d*9,y+79),pen,4.,true)
            draw_line(Vector2(anchor,y+43),Vector2(anchor+d*9,y+79),Color("fffae2"),2.2,true)
    draw_circle(Vector2(anchor,y+42),8,mark)
    draw_line(Vector2(anchor-4,y+42),Vector2(anchor+4,y+42),stock,1.8)
    draw_rect(Rect2(bar-6,y,12,98),ruled)
    _type(61,y+23,"右一步" if right else "正中",16,pen)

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
