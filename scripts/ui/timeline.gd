extends Control
## A bound page. Unknown times remain blank until the corresponding item is read.
const Ink = preload("res://scripts/ui/ink.gd")
var found: Dictionary = {}
var verified := false
var scale_text := 0

func _draw() -> void:
    var paper := Color("ded2b2")
    var pen := Color("203634")
    var dry := Color("687365")
    var red := Color("9a4636")
    draw_rect(Rect2(Vector2.ZERO, size), paper)
    for n in range(5):
        draw_rect(Rect2(2 + n * 2, 0, 2, size.y), Color(0.16, 0.12, 0.06, 0.07 - n * 0.01))
    for y in range(92, int(size.y) - 6, 26):
        draw_line(Vector2(10, y), Vector2(size.x - 8, y), Color(0.21, 0.29, 0.22, 0.12))
    draw_line(Vector2(21, 0), Vector2(21, size.y), Color("92463860"))
    draw_string(Ink.TITLE, Vector2(34, 40), "七月十七日", HORIZONTAL_ALIGNMENT_LEFT, -1, 25, pen)
    draw_string(Ink.BODY, Vector2(size.x - 82, 38), "2003", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, dry)
    draw_line(Vector2(32, 55), Vector2(size.x - 22, 55), pen, 1.4)
    var entries := [
        ["school_register", "20:43", "校务登记离校", "离校记录"],
        ["ferry_manifest", "21:02", "救护三号开航", "渡运记录"],
        ["poster", "21:10", "镇上报失踪", "寻人启事"],
        ["ferry_receipt", "21:26", "卫生院接诊", "接诊回执"],
        ["tape", "21:47", "内线出现人声", "内线磁带"],
        ["log", "22:16", "全镇播出寻人启事", "值班日志"],
        ["return_track", "22:31", "撤寻来电", "返送线路"]
    ]
    var step := clampf((size.y - 125) / 7.0, 29, 52)
    var fs := 16 + scale_text
    for i in entries.size():
        var item: Array = entries[i]
        var known := found.has(item[0])
        var y := 86.0 + i * step
        var tone := (red if item[0] in ["tape", "log"] else pen) if known else dry
        draw_circle(Vector2(36, y - 6), 3.5, tone, known, -1.0 if known else 1.2, true)
        draw_string(Ink.BODY, Vector2(50, y), item[1] if known else "— —", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, tone)
        draw_string(Ink.TITLE, Vector2(125, y), item[2] if known else item[3] + "  ·  待查", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, tone)
    var y := size.y - 45
    draw_line(Vector2(32, y - 16), Vector2(size.x - 22, y - 16), dry)
    var last := "07.20    赊账簿待查"
    if found.has("ledger"):
        last = "07.20    隔门报出姓名" if found.has("ledger_crosscheck") else "07.20    账上出现姓名"
    draw_string(Ink.BODY, Vector2(32, y + 11), last, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, pen)
    if verified:
        draw_set_transform(Vector2(size.x - 60, y + 6), -0.14)
        draw_rect(Rect2(-33, -16, 66, 31), red, false, 1.6)
        draw_string(Ink.TITLE, Vector2(-25, 6), "已复核", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, red)
        draw_set_transform(Vector2.ZERO)
