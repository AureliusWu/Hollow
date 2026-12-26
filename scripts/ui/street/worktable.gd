extends RefCounted
## Controls for the three physical tests. One input advances one detent. Nothing
## is recorded until the player chooses to read, align, or inspect that pose.
const R = preload("res://scripts/side_cases/records.gd")
const C = preload("res://scripts/side_cases/catalog.gd")
const Glass = preload("res://scripts/sets/side_window.gd")
const View = preload("res://scripts/ui/street/inspection.gd")
const Ink = preload("res://scripts/ui/ink.gd")
var game
var file: R
var view: View
var kind:=""
var group:=""
var step:=0
var right:=false
var covered:=false
var outside:=false
var large:=false
var showing_tube:=false
var message: Label
var feedback: Label
var compare: Button
var lamp: Button
var cloth: Button
var move_to: Button
var zoomer: Button
var frame: Button
var evidence: Button

func _init(host, state: R) -> void:
    game=host
    file=state

func clear() -> void:
    if is_instance_valid(view):
        if view.spin and view.spin.is_valid(): view.spin.kill()
        if is_instance_valid(view.view): view.view.render_target_update_mode=SubViewport.UPDATE_DISABLED
    view=null
    kind=""

func begin(which: String) -> void:
    if which not in ["glass","bowl","wheel"]: return
    clear()
    kind=which
    group={"glass":"seat","wheel":"bike","bowl":"bowl"}[kind]
    step=3 if kind=="wheel" else 0
    right=false
    covered=false
    outside=false
    large=false
    showing_tube=false
    var heading: String={"glass":"侧窗   /   两条凳子","wheel":"前轮   /   两种补漆","bowl":"木架   /   三只碗"}[kind]
    var stack: Control=game._begin_modal(heading,false,true)
    game.page="street_lab_"+kind
    game.folio.header_code.text="原位查看   /   "+("键盘与鼠标" if kind!="glass" else "2026 年夏")
    view=View.new()
    view.setup(kind,game.options.values.motion==1,game.options.values.contrast==1)
    view.move.connect(rotate)
    game.folio.add_side(view)
    if file.complete(group):
        Ink.label(stack,"回访  /  "+R.ENDINGS[group][file.decisions[group]],16,Ink.GOLD,true)
        game._add_text(stack,file.describe(group),36)
    message=game._add_text(stack,"",24)
    Ink.type(message,game.options.body_size(),Ink.PAPER)
    feedback=game._add_text(stack,"",21)
    Ink.type(feedback,maxi(16,game.options.body_size()-1),Ink.CYAN)
    if kind=="glass":
        if not _can_test():
            game._add_text(stack,"旧孔还在。先核对复原所需的依据，避免按自己的印象摆凳子。",48)
            if "seat.letter" not in file.facts: game._add_text(stack,"长凳边有一封信，信里夹着两张速写。",24)
            if "seat.plan" not in file.facts: game._add_text(stack,"窗框边的铭牌刻着「东巷修理铺，七月修窗」。",24)
            game._add_button(stack,"离开窗边",game._close_modal)
            if file.known(group): game._add_button(stack,"翻开走访手记",_notes)
            view.glass(false,true,false,false)
            view.legend.text="侧窗   /   待核位置"
            message.text="檐下也有一条木长凳。"
            feedback.text="玻璃上留着一道浅浅的白线。"
            return
        move_to=game._add_button(stack,"",rotate.bind(1))
        lamp=game._add_button(stack,"",switch)
        cloth=game._add_button(stack,"",change_knot)
        compare=game._add_button(stack,"记下所见    ·    E",inspect)
        game._add_button(stack,"对照许宁的两幅画",sketch)
    else:
        game._add_button(stack,"向右转一档   →" if kind=="wheel" else "往底面翻    →",rotate.bind(1))
        game._add_button(stack,"向左转一档   ←" if kind=="wheel" else "翻回碗沿    ←",rotate.bind(-1))
        compare=game._add_button(stack,"辨认冲印    ·    E" if kind=="wheel" else "查看底款    ·    E",inspect)
        if kind=="wheel":
            frame=game._add_button(stack,"掀开上管缠布   ·   F",read_frame)
    zoomer=game._add_button(stack,"",zoom)
    evidence=game._add_button(stack,"回看街坊手记   ·   J",_notes)
    game._add_button(stack,"放下  ·  Esc",game._close_modal)
    update()
    if kind=="bowl" and not file.complete("bowl"):
        feedback.text="夹条上写着「给没回来的人留着」。上面没有落款。"
    _footer()

func _footer() -> void:
    if kind=="glass":
        game.folio.footer.text="← →  换位      L  灯罩      F  换凳      E  记录      Z  放大      Esc  离开窗边"
    else:
        game.folio.footer.text="← →  分档翻动      E  辨认      Z  放大      ↑ ↓  选择      Enter  确认      Esc  放下"

func _can_test() -> bool:
    return kind!="glass" or file.facts.has_all(["seat.letter","seat.plan"])

func _notes() -> void:
    if file.known(group):
        clear()
        game.neighbors.notes.case_page(group)
    else:
        feedback.text="还没有能记下的观察。可先掀开上管的旧布。"

func sketch() -> void:
    if kind!="glass" or not _can_test(): return
    game.neighbors.record("seat.sketch")
    var printview:=preload("res://scripts/ui/street/original.gd").new()
    printview.setup("seat.sketch",false,false,game.options.values.contrast==1)
    var stack: Control=game._begin_modal("许宁的两幅画",false,true)
    game.page="street_lab_sketch"
    game.folio.add_side(printview)
    game._add_text(stack,C.PAPERS["seat.sketch"][2])
    game._add_text(stack,"玻璃上看不清人。先试屋里，再试檐下。")
    game._add_button(stack,"回到刚才的站位",resume)

func resume() -> void:
    var state:=[right,covered,outside,large]
    begin("glass")
    right=state[0]
    covered=state[1]
    outside=state[2]
    large=state[3]
    update()

func rotate(direction: int) -> void:
    if not _can_test(): return
    match kind:
        "wheel":
            showing_tube=false
            step=posmod(step+direction,8)
            _play("click",.96+step*.027)
        "bowl":
            var next:=clampi(step+direction,0,3)
            if step!=next: _play("chime",.78+next*.048)
            step=next
        "glass":
            right=not right
            _play("seat",1.1)
    update()

func _play(key: String, pitch := 1.) -> void:
    var id: String={"glass":"seat.glass","wheel":"bike.wheel","bowl":"bowl.vessel"}[kind]
    game.neighbors.sound.play(key,C.SPOTS[id][1],pitch,-13.)

func switch() -> void:
    if kind!="glass" or not _can_test(): return
    covered=not covered
    _play("cover",.773 if covered else 1.032)
    update()
    feedback.text=("灯罩合拢  ·  " if covered else "灯罩打开  ·  ")+feedback.text

func change_knot() -> void:
    if kind!="glass" or not _can_test(): return
    outside=not outside
    _play("linen",.947)
    update()

func zoom() -> void:
    if not _can_test(): return
    large=not large
    update()

func read_frame() -> void:
    if kind!="wheel": return
    _play("linen")
    showing_tube=not showing_tube
    update()
    if showing_tube: _record("bike.frame")

func inspect() -> void:
    if not _can_test(): return
    match kind:
        "wheel":
            if showing_tube:
                _record("bike.frame")
                return
            if step==0: _record("bike.rim")
            else: feedback.text="冲印还在护片底下。沿着黄漆，把铜片转到两道白线之间。"
        "bowl":
            if step==3: _record("bowl.mark")
            else: feedback.text="字被包边压住了。顺着裂纹往碗底翻，直到看清底圈。"
        "glass":
            var id:=Glass.observation(right,covered,outside)
            if id.is_empty():
                feedback.text="角度和光源一起变了。让一个条件保持不变，再试一次。"
            else:
                _record(id)

func _record(id: String) -> void:
    var fresh: bool=game.neighbors.record(id)
    if not id in file.facts: return
    feedback.text=("折页已记    /    " if fresh else "复看    /    ")+C.PAPERS[id][2]

    if R.fulfilled(group,file.facts): evidence.text="核实走访记录   ·   J"

func update() -> void:
    if not is_instance_valid(view) or not _can_test(): return
    match kind:
        "wheel":
            frame.text="回到前轮    ·    F" if showing_tube else ("复看上管    ·    F" if file.facts.has("bike.frame") else "掀开上管缠布   ·   F")
            if showing_tube:
                view.show_tube(large)
                message.text="布边起了毛。底下是两层漆，一道月牙形的凹痕。"
                feedback.text=C.PAPERS["bike.frame"][2]
                zoomer.text="恢复全景    ·    Z" if large else "放大细节    ·    Z"
                return
            view.rotate_to(step,large)
            message.text="花鼓上有铜片。对齐前叉上的两道白漆，再辨认冲印。"
            feedback.text=["铜片在两道白线之间。按 E 读冲印。","离亮处还差一档，往左转。","黄漆在右侧。","辐条挡着一半。","黄漆在轮子下方。","护片挡住了字。","黄漆在左侧。","离亮处还差一档，往右转。"][step]
        "bowl":
            view.rotate_to(step,large)
            message.text="两只完好的。一只缺了口，沿着铜钉往下摸。"
            feedback.text=["旧裂口在蓝边下面。","两颗旧铜钉补在同一道裂纹上。","裂纹一直延到圈足，有两笔残墨。","底圈的两个字露全了。按 E 读底款。"][step]
        "glass":
            view.glass(right,covered,outside,large)
            move_to.text="移回白砖    ←" if right else "右挪到缺角砖    →"
            lamp.text="打开内灯    ·    L" if covered else "遮住内灯    ·    L"
            cloth.text="把新布换回室内    ·    F" if outside else "把新布系到檐下    ·    F"
            message.text="现场复原   /   新白布\n"+("缺角砖" if right else "白砖正中")+"  ·  "+("遮灯" if covered else "灯亮")+"  ·  "+("檐下" if outside else "室内")
            var id:=Glass.observation(right,covered,outside)
            feedback.text=str(C.PAPERS[id][2]) if id!="" else ("钉和白结仍在一起。再往右看。" if outside else "灯光收住了。正中能看清铜钉。")
    zoomer.text="恢复全景    ·    Z" if large else "放大细节    ·    Z"

func handle(key: Key) -> bool:
    if game.page=="street_lab_sketch":
        if key==KEY_ESCAPE:
            resume()
            return true
        return false
    if key==KEY_J:
        _notes()
        return true
    if not _can_test(): return false
    match key:
        KEY_LEFT,KEY_A:
            if kind!="glass" or right: rotate(-1)
        KEY_RIGHT,KEY_D:
            if kind!="glass" or not right: rotate(1)
        KEY_F when kind=="wheel": read_frame()
        KEY_F when kind=="glass": change_knot()
        KEY_E: inspect()
        KEY_L when kind=="glass": switch()
        KEY_Z: zoom()
        _: return false
    return true
