extends "res://scripts/ui/illustration.gd"
## Reading and viewing are independent. The illustration never receives input.
const Ink = preload("res://scripts/ui/ink.gd")
const SCENES := {
    "arrival": ["arrival", 0.31, 0.436, "怀声镇", "二〇二六年   /   夏"],
    "end_air": ["air", 0.24, 0.44, "最后一次开麦", "怀声镇   /   终章"],
    "end_paper": ["paper", 0.29, 0.50, "一张更正", "怀声镇   /   终章"],
    "npc_shop": ["keeper", 0.35, 0.316, "吉祥小卖部", "问话记录   /   01"],
    "npc_radio": ["operator", 0.355, 0.31, "旧广播站", "问话记录   /   02"]
}
var scene := ""

func play(key: String) -> void:
    if not SCENES.has(key):
        scene = ""
        clear()
        return
    scene = key
    shadow_right = true
    var info: Array = SCENES[key]
    var texture: Texture2D = load("res://assets/paintings/%s.png" % info[0])
    display(texture, Vector2(info[1],info[2]), Vector2(0.35,0.34))
    compose()

func compose() -> void:
    if not visible or scene == "":
        return
    var area := get_viewport_rect().size
    under = area.x < 1100
    aim = Vector2(0.5,0.20) if under else Vector2(0.33,0.38)
    queue_redraw()

func _draw() -> void:
    super._draw()
    if scene == "" or under:
        return
    var info: Array = SCENES[scene]
    var pos := Vector2(size.x*0.064, size.y-94)
    var edge := Color(0.016,0.046,0.055,0.72)
    var n := Vector2(0,size.y-219)
    draw_polygon(PackedVector2Array([n,Vector2(size.x,n.y),size,Vector2(0,size.y)]),PackedColorArray([Color(edge,0.0),Color(edge,0.0),edge,edge]))
    draw_rect(Rect2(pos.x,pos.y-12,3,62),Color("d46748"))
    draw_string(Ink.BODY,pos+Vector2(15,3),info[4],HORIZONTAL_ALIGNMENT_LEFT,-1,15,Ink.GOLD)
    draw_string(Ink.TITLE,pos+Vector2(15,41),info[3],HORIZONTAL_ALIGNMENT_LEFT,-1,27,Ink.PAPER)
