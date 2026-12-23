extends SceneTree
## The copy may evolve; the original quotations, clocks and scope may not.
const Pages = preload("res://scripts/second_bell/pages.gd")
const Record = preload("res://scripts/second_bell/record.gd")
var checks := 0
var failed := 0

func check(ok: bool, label: String) -> void:
    checks += 1
    if not ok:
        failed += 1
        push_error("SECOND_BELL_COPY: " + label)

func _initialize() -> void:
    var shop: String = Pages.TEXT["eaves_shop"]
    var tape: String = Pages.TEXT["eaves_monitor"]
    var line: String = Pages.TEXT["eaves_branch"]
    check("17:58" in shop and "号筒响铃一次" in shop, "single earlier bell at the shop")
    check("18:00" in tape and "室内监听" in tape and "未接街道回传" in tape, "station input cannot establish street playback")
    check("逐字稿：[一声铃]「招领：蓝布套钥匙一串。」" in tape, "mute player can read the intact original")
    check("配音" not in tape and "播放说明" not in tape, "playback notes do not masquerade as a source")
    check("17:59" in line and "18:02" in line and "同步" in line and "仅旧街" in line, "calibrated outage only covers Old Street")
    check("旧街" in Pages.ENDS and "不知道" in Pages.ENDS and "台内留声" in Pages.ENDS, "ending limits the finding and corrects the sleeve")
    var case := Record.new()
    case.found.assign(Record.KEYS)
    check(case.supports_claim(1, ["eaves_branch","eaves_monitor"]), "reverse order of the proper pair")
    check(not case.supports_claim(1, ["eaves_shop","eaves_monitor"]), "doorway test cannot substitute for the line log")
    print("SECOND_BELL_COPY: %d checks | %d failures" % [checks, failed])
    quit(0 if failed == 0 else 1)
