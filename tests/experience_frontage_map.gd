extends SceneTree
const Mini = preload("res://scripts/ui/minimap.gd")
func _initialize() -> void:
    var tests: Array = [
        [Vector2(6.2,2.98),"歇业 · 修理铺"], [Vector2(5.34,-23.0),"民居 · 不开放"],
        [Vector2(-4.8,20.0),"民居 · 不开放"], [Vector2(-5.0,-14.0),"民居 · 不开放"],
        [Vector2(0,26.0),"南端 · 修路封闭"], [Vector2(0,-38.8),"北端 · 院墙"],
        [Vector2(0,2.98),""], [Vector2(6.1,-0.2),""], [Vector2(6.1,6.16),""],
        [Vector2(-4.85,4.0),""], [Vector2(4.85,-8.0),""], [Vector2(0,-31.35),""],
        [Vector2(4.85,14.0),""], [Vector2(-4.85,-6.0),""],
    ]
    for v in tests:
        if Mini.frontage_at(v[0]) != v[1]:
            push_error(str(v))
            quit(1)
            return
    if Mini.NAMES.size() != 7 or Mini.NAMES.has("repair"):
        quit(2)
        return
    print("SURVEY_FRONTAGE_OK ", tests.size()+1)
    quit(0)
