extends SceneTree
const Brief = preload("res://scripts/case/investigation_brief.gd")
const CaseFile = preload("res://scripts/case/return_file.gd")
const Routes = preload("res://scripts/case/field_routes.gd")
var checks := 0
var fails := 0

func ck(ok: bool, label: String) -> void:
    checks += 1
    if not ok:
        fails += 1
        push_error("LOOP_STORY: " + label)

func _initialize() -> void:
    var found := {"poster":true,"ledger":true,"log":true,"tape":true}
    var states := ["", "school_register", "ferry_manifest", "ferry_receipt", "withdrawal_note", "return_track", "return_verified"]
    var expected := ["小禾人在哪儿","离校以后","夜航登记","通知过广播站","那通电话","校册、回执","告诉街坊"]
    for i in states.size():
        if i>0: found[states[i]]=true
        var before := found.duplicate()
        var question := Brief.main_question(found,true)
        ck(question.contains(expected[i]) and not question.contains("广播之后"), "question follows disclosed evidence "+str(states[i]))
        ck(not question.contains("21:26") and not question.contains("还活着"), "HUD is a question, not a solution")
        var goal := CaseFile.goal(found,true)
        var text := Brief.main(found,true,"ferry",goal)
        if states[i]=="ferry_receipt":
            ck(text.contains("陈站长") and text.contains("回执"), "handover recipient and object survive a cross-room transition")
            ck(not Brief.main(found,true,"ferry",goal,true).contains("给陈站长看回执"), "automatic handover does not override manual pins")
        ck(found==before,"guide never writes evidence")
    for ending in ["end_air","end_paper"]:
        var completed := found.duplicate()
        completed[ending]=true
        var after := Brief.main(completed,true,"radio",{"zone":"street","name":"检查公用电话退币口"})
        ck(after.contains("已结") and after.contains("回到旧街：检查公用电话退币口"),"street destination after "+ending)
    var reverse_found := {"poster":true,"ledger":true,"log":true,"tape":true,"ferry_manifest":true}
    var backwards := Brief.main(reverse_found,true,"ferry",CaseFile.goal(reverse_found,true))
    ck(backwards.contains("学生证。学校有记录吗") and backwards.contains("讲桌上的校务交接簿"),"reading the ferry register before school keeps the right question and school object, even across rooms")
    ck(not backwards.contains("017") and not backwards.contains("回执匣"),"no gated destination or student number before the school register")
    _optional_marks()
    _ledger_to_radio()
    print("LOOP_STORY %d checks | %d failures" % [checks,fails])
    quit(1 if fails else 0)

func _optional_marks() -> void:
    var found := {"raincoat":true}
    var roll: Dictionary = Routes.choose("roll",found,false)
    var hud := Brief.main(found,false,"studio",roll,true)
    ck(hud.contains("取件联") and hud.contains("底片袋") and not hud.contains("旧磁带里那段寻人广播"),"R1 02f follows the photographed clue")
    var journal := Brief.main(found,false,"studio",CaseFile.goal(found,false))
    ck(journal.begins_with("旧磁带里那段寻人广播") and not journal.contains("自选标记"),"J or clearing M returns to the main case")
    for evidence in ["lab_envelope","quay_print","threshold_print","patch_link","hand_link","coat_route","shop_testimony"]:
        found[evidence]=true
        roll = Routes.choose("roll",found,false)
        var snapshot := found.duplicate()
        hud = Brief.main(found,false,"post",roll,true)
        ck(hud.get_slice("\n",1).contains(str(roll.name)),"cross-room preserves the concrete action "+evidence)
        ck(not hud.contains("回来的是雨衣") and not hud.contains("21:26") and found==snapshot,"no answer or evidence mutation "+evidence)
        if evidence=="lab_envelope": ck(hud.contains("底片") and hud.contains("冲印"),"why print the negatives")
        if evidence=="threshold_print": ck(hud.contains("比对") and hud.contains("相纸"),"two prints can now be compared")
        if evidence=="coat_route": ck(hud.contains("吴婶") and hud.contains("赊账"),"R1 02l keeps recipient and object across interiors")
    found={"wire_order":true,"wire_tag":true}
    for route in ["wire","wire_station"]:
        var pin: Dictionary=Routes.choose(route,found,false)
        hud=Brief.main(found,false,"studio",pin,true)
        ck(hud.contains("铜牌") and hud.contains("吴婶") and not hud.contains("旧磁带里那段寻人广播"),"switch to active wire enquiry "+route)
        ck(not hud.contains("乙路") and not hud.contains("值班耳机") and not hud.contains("来电人是"),"no wiring answer or caller attribution")
    var ready := {"wire_order":true,"wire_tag":true,"wire_shop":true,"wire_radio":true}
    var wire_pin: Dictionary=Routes.choose("wire",ready,false)
    var punch := Brief.main(ready,false,"post",wire_pin,true)
    ck(punch.contains("什么样的孔") and punch.contains("打孔机") and not punch.contains("圆孔"),"punch the card before the patchboard without printing the answer")
    ready.wire_strip=true
    wire_pin=Routes.choose("wire",ready,false)
    var patch := Brief.main(ready,false,"post",wire_pin,true)
    ck(patch.contains("接线") and patch.contains("试验台") and not patch.contains("丙"),"when the strip exists the question follows the patchboard")
    var blind: Dictionary=Routes.choose("roll",{},false)
    ck(not Brief.main({},false,"street",blind,true).contains("取件联"),"entering photo studio first cannot reveal a coat-pocket stub")
    var generic: Dictionary=Routes.choose("school",{},false)
    ck(Brief.main({},false,"post",generic,true).contains(str(generic.name)),"specific map stop survives crossing two rooms")
    var visit: Dictionary=Routes.choose("studio",{"lab_envelope":true,"quay_print":true,"threshold_print":true,"patch_link":true,"hand_link":true,"coat_route":true},false)
    ck(not Brief.main({},false,"post",visit,true).contains("红星照相馆：红星照相馆"),"empty destination does not duplicate itself")

func _ledger_to_radio() -> void:
    # R2 r2-perf-b/07_next.png: no pin, H off, player has just read the shop ledger.
    var found := {"poster":true,"ledger":true}
    var baseline := found.duplicate()
    var goal := CaseFile.goal(found,false)
    var hud := Brief.main(found,false,"shop",goal)
    ck(hud.contains("旧广播站") and hud.contains("值班日志") and hud.contains("核对播出时间"),"R2 07_next keeps the source and purpose crossing rooms after the ledger")
    ck(hud.count("\n")==1 and not hud.contains("22:16") and found==baseline,"two lines; no solution, no added evidence")
    var pinned := Routes.choose("roll",found,false)
    ck(not Brief.main(found,false,"shop",pinned,true).contains("核对播出时间"),"cross-room suggestion respects a manual optional pin")
    found.log=true
    ck(not Brief.main(found,false,"shop",CaseFile.goal(found,false)).contains("核对播出时间"),"reverse order or read log never sends back for the log")
    found.erase("log")
    ck(not Brief.main(found,false,"radio",CaseFile.goal(found,false)).contains("回旧街"),"inside the station, guide to the actual record instead of its door")
