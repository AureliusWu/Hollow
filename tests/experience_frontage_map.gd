extends SceneTree
const Mini = preload("res://scripts/ui/minimap.gd")
func _initialize() -> void:
    var tests: Array = [
        [Vector2(12.53,9.22),"校墙 · 通旧街"], [Vector2(12.53,1.),"东巷 · 北墙"],
        [Vector2(12.54,3.0),"东巷 · 修理铺后门"], [Vector2(6.2,2.98),"修理铺 · 通后巷"], [Vector2(5.34,-23.0),"民居 · 不开放"],
        [Vector2(-4.8,20.0),"民居 · 不开放"], [Vector2(-5.0,-14.0),"民居 · 不开放"],
        [Vector2(0,26.0),"南端 · 修路封闭"], [Vector2(0,-38.8),"北端 · 院墙"],
        [Vector2(0,2.98),""], [Vector2(6.1,-0.2),""], [Vector2(6.1,6.16),""],
        [Vector2(-4.85,4.0),""], [Vector2(4.85,-8.0),""], [Vector2(0,-31.35),""],
        [Vector2(4.85,14.0),""], [Vector2(-4.85,-6.0),""],
    ]
    for v in tests:
        for room in [85.,109.,158.]:
            var px:=Mini.caption_size(v[1],room,11 if room<100 else 14)
            if Mini.Ink.BODY.get_string_size(v[1],HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>room:
                push_error("clipped "+v[1])
                quit(3)
                return
        if Mini.frontage_at(v[0]) != v[1]:
            push_error(str(v))
            quit(1)
            return
    if Mini.NAMES.size() != 7 or Mini.NAMES.has("repair"):
        quit(2)
        return
    print("SURVEY_FRONTAGE_OK ", tests.size()+1)
    quit(0)
