extends Control
## Location caption for the real-time camera. No image layer and no input events.
const Ink = preload("res://scripts/ui/ink.gd")
var keeper := false

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    set_anchors_and_offsets_preset(PRESET_FULL_RECT)
    resized.connect(queue_redraw)
    visible = false

func stage(who: String) -> void:
    keeper = who == "npc_shop"
    visible = who in ["npc_radio","npc_shop"]
    queue_redraw()

func _draw() -> void:
    if size.x < 1100 or size.y < 550:
        return
    var clear := Color("06151900")
    var shadow := Color("051314cf")
    var bottom := Vector2(0,size.y)
    var left := size.y - minf(217.,size.y*.255)
    draw_polygon(PackedVector2Array([Vector2(0,left),Vector2(size.x,left),size,bottom]),PackedColorArray([clear,clear,shadow,shadow]))
    var start := Vector2(roundf(size.x*.042),size.y-69)
    var gold := Ink.GOLD if not keeper else Ink.CYAN
    draw_rect(Rect2(start.x,start.y-14,3,53),gold)
    var code := "01    /    吉祥小卖部" if keeper else "02    /    旧广播站"
    draw_string(Ink.BODY,start+Vector2(17,0),"走访    "+code,HORIZONTAL_ALIGNMENT_LEFT,-1,15,gold)
    draw_string(Ink.TITLE,start+Vector2(15,35),"吴婶" if keeper else "陈站长",HORIZONTAL_ALIGNMENT_LEFT,-1,29,Ink.PAPER)

static func dialogue(folio, parent: Node, words: String, minimum: float) -> Label:
    var open := words.find("『")
    var end := words.rfind("』")
    if open<0 or end<=open:
        return folio.paragraph(parent,words,minimum)
    var prefix := words.left(open).strip_edges()
    var body := words.substr(open+1,end-open-1).strip_edges()
    var note := words.substr(end+1).strip_edges()
    var size: int = folio.game.options.body_size()
    var high: bool = folio.game.options.values.contrast==1
    if prefix!="":
        var setup: Label = folio.paragraph(parent,prefix,22)
        Ink.type(setup,size-1,Ink.TEXT if high else Color("bdcec7"))
    var line: Label = folio.paragraph(parent,"“"+body.replace("\n\n","\n")+"”",27.)
    Ink.type(line,size+1,Color.WHITE if high else Color("f6e5bd"),true)
    var rest := Ink.box(Color("173131"),Color("ba9b62"))
    rest.border_width_left=2
    rest.content_margin_left=14
    rest.content_margin_right=11
    rest.content_margin_top=12
    rest.content_margin_bottom=12
    line.add_theme_stylebox_override("normal",rest)
    for piece in note.split("\n\n",false):
        var observation: Label = folio.paragraph(parent,piece,22.)
        var entered := piece.begins_with("（")
        Ink.type(observation,size-1,Ink.CYAN if entered else Ink.TEXT)
    return line
