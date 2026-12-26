extends RefCounted
## Walking notebook. No room or unseen material is listed as a quest.
const R = preload("res://scripts/side_cases/records.gd")
const C = preload("res://scripts/side_cases/catalog.gd")
const L = preload("res://scripts/side_cases/reasoning.gd")
const Ink = preload("res://scripts/ui/ink.gd")
const Sheet = preload("res://scripts/ui/street/original.gd")
var game
var file: R
var back:=Callable()
const DetailView = preload("res://scripts/ui/street/inspection.gd")
const PHYSICAL := R.PHYSICAL
var surface: Sheet
var pose: DetailView
var current:=""
var on_site:=false
var origin:=Callable()
var turn_button: Button
var zoom_button: Button
var transcript: Label
var claim:=""
var row:=0
var staged:=-1
var last:=""

func _init(host,state: R) -> void:
    game=host
    file=state

func reset() -> void:
    back=Callable()
    origin=Callable()
    surface=null
    pose=null
    current=""
    claim=""
    staged=-1
    last=""

func _page(title: String, index: String, go: Callable, wide:=false) -> Control:
    var stack: Control=game._begin_modal(title,false,wide)
    game.page="street_"+index
    game.folio.header_code.text="怀声镇    /    2026" if index=="home" else "街坊手记    /    旧街拾遗"
    back=go
    return stack

func _rubric(stack: Control, text: String) -> void:
    var label:=Ink.label(stack,text,maxi(15,game.options.body_size()-1),Ink.GOLD,true)
    label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    label.language="zh_CN"

func _text(stack: Control, words: String) -> void:
    game._add_text(stack,words,21)

func _button(stack: Control, words: String, action: Callable) -> Button:
    return game._add_button(stack,words,action)

func _recent(group: String) -> String:
    if file.return_page in file.facts and file.return_page.begins_with(group+"."): return file.return_page
    var all:=file.facts.keys()
    all.reverse()
    for id in all:
        if id.begins_with(group+"."): return id
    return ""

func journal(stack: Control) -> void:
    var title:="街坊手记  ·  自由走访"
    var key:=file.track
    if key=="" and not file.facts.is_empty(): key=str(file.facts.keys().back()).get_slice(".",0)
    if key!="":
        title="街坊手记  ·  "+str(R.TITLES[key])+"  /  "+file.status(key)
        if key==file.track:
            _rubric(stack,"跟查    /    "+R.QUESTIONS[key])
            var id:=_recent(key)
            _text(stack,"近记    "+C.PAPERS[id][0]+"    ·    "+C.PAPERS[id][1])
    _button(stack,title,case_page.bind(key) if key==file.track and key!="" else home)

func quiet_control(stack: Control, go: Callable) -> void:
    var label:="只留问题" if file.quiet else "保留下一步"
    _button(stack,"探索提示    /    "+label+"    ·    切换",toggle.bind(go))

func toggle(go: Callable) -> void:
    file.quiet=not file.quiet
    game._save()
    game._update_objective()
    go.call()

func home() -> void:
    var stack:=_page("街坊手记   /   旧街拾遗","home",game._journal)
    if file.facts.is_empty():
        _rubric(stack,"先走走看")
        _text(stack,"不必先读告示。留意小卖部檐下的补漆、墙边的车辙，或在等船时看看有没有来信。走过一处地方，不会替你记上结论。")
    else:
        var order:=R.ORDER.duplicate()
        if file.track!="":
            order.erase(file.track)
            order.push_front(file.track)
        for closed in [false,true]:
            var heading:=false
            for group in order:
                if not file.known(group) or file.complete(group)!=closed: continue
                if not heading:
                    _rubric(stack,"处理过的事    /    可回访" if closed else "还放在心上的事")
                    heading=true
                var label: String=("跟查 · " if file.track==group else "")+R.TITLES[group]
                _button(stack,label+"    /    "+file.status(group),case_page.bind(group))
                _text(stack,file.describe(group))
    quiet_control(stack,home)
    _button(stack,"个人图钉    /    已到的地方",pins)
    _button(stack,"返回主案笔记",game._journal)
    _button(stack,"收起手记",game._close_modal)

func case_page(group: String) -> void:
    if not file.known(group): return
    last=group
    var stack:=_page(R.TITLES[group],"case",home)
    _rubric(stack,file.status(group)+"    /    "+R.QUESTIONS[group])
    var newest:=_recent(group)
    if file.complete(group):
        _text(stack,R.RESULTS[group]+"\n"+file.describe(group))
        if group=="seat": _text(stack,"信背还有一行小字。\n「"+C.LETTER_PS+"」")
    else:
        if file.verified.has(group):
            _text(stack,R.RESULTS[group])
            _button(stack,"决定如何处理",choose.bind(group))
        else:
            _text(stack,"出处   "+C.PAPERS[newest][1]+"\n已知   "+C.PAPERS[newest][2])
            _text(stack,"待核   "+L.question(group,file.facts))
            _button(stack,"核实判断" if R.fulfilled(group,file.facts) else "换个办法核实",test.bind(group,0))
        _button(stack,"暂放这件事  ·  回主案" if file.track==group else "跟查这件事  ·  H 可指路",game.neighbors.focus.bind(group))
    _button(stack,"翻到其他街坊记录",home)
    _rubric(stack,"原件与访谈   /   最近翻过的在前")
    var ids:=file.facts.keys()
    ids.reverse()
    ids.erase(newest)
    ids.push_front(newest)
    for id in ids:
        if id.get_slice(".",0)!=group: continue
        _button(stack,C.PAPERS[id][0]+"   ·   "+C.PAPERS[id][1],original.bind(id,false))
    _button(stack,"返回主案笔记",game._journal)
    _button(stack,"收起继续走访",game._close_modal)

func original(id: String, field:=false, return_to:=Callable(), return_label:="回到刚才的判断") -> void:
    if id not in file.facts: return
    var group:=id.get_slice(".",0)
    var data: Array=C.PAPERS[id]
    if file.return_page!=id:
        file.return_page=id
        game._save()
    current=id
    on_site=field
    origin=return_to if return_to.is_valid() else (game._close_modal if field else case_page.bind(group))
    var stack:=_page(data[0],"original",origin,true)
    surface=null
    pose=null
    if PHYSICAL.has(id):
        pose=DetailView.new()
        pose.setup(PHYSICAL[id],true,game.options.values.contrast==1)
        pose.move.connect(func(_direction): zoom())
        game.folio.add_side(pose)
    else:
        surface=Sheet.new()
        surface.unfolded=group=="seat" and file.complete(group)
        surface.setup(id,file.details.has(id),file.zoomed.has(id),game.options.values.contrast==1)
        surface.turned.connect(flip)
        game.folio.add_side(surface)
    _rubric(stack,"出处   /   "+data[1])
    if file.complete(group) and field:
        _text(stack,file.describe(group))
        if group=="seat" and id=="seat.letter":
            _text(stack,"信背的折角已经摊开了。")
    transcript=game._add_text(stack,"",24)
    _text(stack,"走访旁注    /    "+L.limit(group,file.facts))
    turn_button=_button(stack,"",flip)
    zoom_button=_button(stack,"",zoom)
    if id=="seat.letter":
        _button(stack,"取出两幅速写",read_sketch)
    _button(stack,return_label if return_to.is_valid() else "收好原件" if field else "回到手记",origin)
    if field or return_to.is_valid(): _button(stack,"查看走访记录   ·   J",case_page.bind(group))
    if field and not file.complete(group) and file.track!=group:
        _button(stack,"开始跟查",game.neighbors.focus.bind(group))
    _refresh()

func _refresh() -> void:
    if is_instance_valid(pose):
        var reverse:=file.details.has(current)
        var big:=file.zoomed.has(current)
        pose.readback(current,big)
        transcript.text=("手记补注    " if reverse else "当时所见    ")+C.PAPERS[current][4 if reverse else 2]
        turn_button.text="回看当时所见    ·    F" if reverse else "读手记补注    ·    F"
        zoom_button.text="还原视角    ·    Z" if big else "放大细节    ·    Z"
        return
    surface.back=file.details.has(current)
    surface.zoom=file.zoomed.has(current)
    surface.place_detail()
    if surface.zoom:
        surface.focal_point=file.page_point(current,surface.back,surface.focal_point)
    surface.queue_redraw()
    transcript.text=surface.reading()
    turn_button.text="翻到正面    ·    F" if surface.back else "翻到背面    ·    F"
    zoom_button.text="整张 Z  ·  拖动或 WASD 移纸" if surface.zoom else "放大局部    ·    Z"

func read_sketch() -> void:
    game.neighbors.record("seat.sketch")
    original("seat.sketch",on_site)

# Save once at the reading boundary, not once for every pixel of a drag.
# Use the displayed sheet's ID even if a different document was just requested.
func keep_place(write_now:=true) -> bool:
    if not is_instance_valid(surface) or not surface.moved or game.page!="street_original": return true
    surface.moved=false
    if not file.mark_page(surface.item,surface.back,surface.focal_point): return true
    return not write_now or game._save()

func flip() -> void:
    if current not in file.facts: return
    keep_place(false)
    if file.details.has(current): file.details.erase(current)
    else: file.details[current]=true
    game._save()
    _refresh()

func zoom() -> void:
    if current not in file.facts: return
    keep_place(false)
    if file.zoomed.has(current): file.zoomed.erase(current)
    else: file.zoomed[current]=true
    game._save()
    _refresh()

func test(group: String, n: int) -> void:
    if not file.known(group) or file.complete(group): return
    if not R.fulfilled(group,file.facts):
        var gap:=_page("换个办法核实","gap",case_page.bind(group))
        _rubric(gap,"下一处要核对的材料")
        _text(gap,L.missing(group,file.facts))
        _text(gap,"眼下能确定的    /    "+L.limit(group,file.facts))
        _button(gap,"先回手记",case_page.bind(group))
        if file.track!=group: _button(gap,"跟查这件事",game.neighbors.focus.bind(group))
        _button(gap,"回到现场",game._close_modal)
        return
    if n<0 or n>=L.STEPS[group].size(): return
    claim=group
    row=n
    var data: Array=L.STEPS[group][n]
    var stack:=_page("核对原件   /   "+R.TITLES[group],"test",case_page.bind(group))
    _rubric(stack,"第 %d 笔   /   共 %d 笔"%[n+1,L.STEPS[group].size()])
    _text(stack,data[0])
    if group=="seat" and row==1:
        _text(stack,"许宁的信背    /    「"+C.LETTER_SENDER+"」")
    for i in data[1].size():
        _button(stack,data[1][i][0],respond.bind(i))
    _button(stack,"返回原件与访谈",case_page.bind(group))

func respond(index: int) -> void:
    if game.page!="street_test" or not R.fulfilled(claim,file.facts): return
    if index<0 or index>=L.STEPS[claim][row][1].size(): return
    var decision: Array=L.STEPS[claim][row][1][index]
    if decision[1]!="":
        var resume:=test.bind(claim,row)
        var stack:=_page("这句话还缺依据","retry",resume,true)
        _rubric(stack,"刚才的判断    /    "+decision[0])
        _text(stack,decision[1])
        var source: String=decision[2]
        if source=="seat.sketch" and source not in file.facts: source="seat.letter"
        if source not in file.facts: source=_recent(claim)
        var check_again:=original.bind(source,false,resume)
        if source in PHYSICAL:
            var model:=DetailView.new()
            model.setup(PHYSICAL[source],true,game.options.values.contrast==1)
            model.move.connect(check_again.unbind(1))
            game.folio.add_side(model)
            model.readback(source,false)
        else:
            var paper:=Sheet.new()
            paper.setup(source,false,false,game.options.values.contrast==1)
            paper.turned.connect(check_again)
            game.folio.add_side(paper)
        _text(stack,"原件    "+C.PAPERS[source][2])
        if claim=="bike":
            _text(stack,"实物    "+C.PAPERS["bike.rim"][2]+" "+C.PAPERS["bike.frame"][2])
        _button(stack,"换个判断",resume)
        _button(stack,"翻看原件  ·  "+C.PAPERS[source][0],original.bind(source,false,resume))
        _button(stack,"先回现场",game._close_modal)
        return
    if row+1<L.STEPS[claim].size():
        test(claim,row+1)
    else:
        file.verified[claim]=true
        game._save()
        choose(claim)

func choose(group: String) -> void:
    if not file.verified.has(group) or file.complete(group): return
    var stack:=_page("写在手记上的话","choose",case_page.bind(group))
    _rubric(stack,"已经核实   /   "+R.TITLES[group])
    _text(stack,R.RESULTS[group])
    _text(stack,"事情可以留到以后再办。先看看两种安排会改变什么。")
    for i in 2:
        _button(stack,"预览   ·   "+R.ENDINGS[group][i],preview.bind(group,i))
    _button(stack,"先不决定  ·  回到手记",case_page.bind(group))

func preview(group: String, index: int, error := "") -> void:
    if file.proposed(group,index).is_empty(): return
    claim=group
    staged=index
    var stack:=_page("落笔前    /    "+R.ENDINGS[group][index],"preview",choose.bind(group))
    if error!="":
        _rubric(stack,"这一次没能保存，现场仍保持原样。")
        _text(stack,error)
    _text(stack,L.OPTIONS[group][index])
    _text(stack,"确认后会留下这次安排。主案和其他街坊的事仍可以继续。")
    _button(stack,"再想一想",choose.bind(group))
    _button(stack,"确认  ·  "+R.ENDINGS[group][index],confirm)

func confirm() -> void:
    if game.page!="street_preview" or file.proposed(claim,staged).is_empty(): return
    var group:=claim
    var index:=staged
    if not game.neighbors.commit(group,index):
        preview(group,index,game.save_error)
        return
    var stack:=_page(R.ENDINGS[group][index],"receipt",game._close_modal)
    _rubric(stack,"已经落笔    /    回到旧地方看看")
    _text(stack,file.describe(group))
    if group=="seat":
        _text(stack,"信纸背面，许宁还有一句话。\n「"+C.LETTER_PS+"」")
    _button(stack,"收好手记，继续走",game._close_modal)
    _button(stack,"查看其他街坊记录",home)

func pins(note: String="") -> void:
    var stack:=_page("个人图钉   /   已到过的地方","pins",game._town_map)
    _rubric(stack,"空心图钉    %d / 2    ·    跟查目标另记"%file.pins.size())
    _text(stack,note if note!="" else "到过的门前可以留一枚图钉。指路时先到门前，再恢复跟查。")
    for key in file.pins:
        _button(stack,"指路到  ·  "+C.PLACES[key][0],follow.bind(key))
        _button(stack,"取下  ·  "+C.PLACES[key][0],pin.bind(key))
    for key in file.seen:
        if key not in file.pins:
            _button(stack,"留图钉  ·  "+C.PLACES[key][0],pin.bind(key))
    _button(stack,"返回地图",game._town_map)

func pin(place: String) -> void:
    if place not in file.seen: return
    if place in file.pins:
        file.pins.erase(place)
        if game.neighbors.marked==place: game.neighbors.marked=""
    elif file.pins.size()<2:
        file.pins.append(place)
    else:
        pins("两枚都在使用。先取下一枚，再放到这里。")
        return
    game._save()
    pins()

func follow(place: String) -> void:
    if place not in file.pins: return
    game.neighbors.marked=place
    game.map_pin.clear()
    game.guidance_enabled=true
    game._close_modal()

func handle(key: Key) -> bool:
    if key==KEY_ESCAPE and back.is_valid():
        back.call()
        return true
    if key==KEY_J:
        if game.page=="street_original": case_page(current.get_slice(".",0))
        elif game.page=="street_home": game._journal()
        else: home()
        return true
    if game.page=="street_original":
        if key==KEY_F:
            flip()
            return true
        if key==KEY_Z:
            zoom()
            return true
    return false

func prints() -> void:
    var stack:=_page("红星照相馆   /   双份加印","prints",game._close_modal,true)
    var photos:=preload("res://scripts/ui/street/prints.gd").new()
    game.folio.add_side(photos)
    _rubric(stack,"取照夹里的两张合影")
    _text(stack,"老人坐在中间，儿女一左一右扶着他的肩。连闭眼的那个人都一样。")
    var reply: Label=game._add_text(stack,"相框背后写了什么？",42)
    var turn:=func(i: int):
        if i==0: photos.left=not photos.left
        else: photos.right=not photos.right
        photos.queue_redraw()
        if photos.left and photos.right: reply.text="东街四号，堤下七号。背面都盖着「已取」。"
        elif photos.left: reply.text="头一张，东街四号。"
        elif photos.right: reply.text="第二张，堤下七号。"
        else: reply.text="取照夹上原来是两个地址。"
    photos.flip.connect(turn)
    _button(stack,"翻看第一张",turn.bind(0))
    _button(stack,"翻看第二张",turn.bind(1))
    _button(stack,"放回取照夹",game._close_modal)
