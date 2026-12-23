extends SceneTree
const Brief = preload("res://scripts/case/investigation_brief.gd")
const CaseFile = preload("res://scripts/case/return_file.gd")
const Record = preload("res://scripts/second_bell/record.gd")
var checks := 0
var fails := 0
func _initialize() -> void: call_deferred("_run")
func ck(ok:bool, what:String) -> void:
    checks += 1
    if not ok:
        fails += 1; push_error("BRIEF_FAIL: "+what)

func _run() -> void:
    # Nonlinear combinations, all three side locations, including read/closed states.
    for mask in 8:
        var found := []
        for i in 3:
            if mask & (1<<i): found.append(Record.KEYS[i])
        for zone in Record.ZONES:
            var unchanged := found.duplicate()
            var g := Brief.side(found,false,zone)
            ck(g.step!="" and found==unchanged,"query cannot mutate saved originals")
            ck(mask==7 or g.target not in found,"no request for an already-read source")
            ck(mask!=7 or g.target=="eaves_shop","complete -> return")
            if zone==g.zone:
                ck(g.spot==g.target,"local destination is a live exhibit")
            elif zone=="street": ck(g.spot=="door_"+str(g.zone),"visit actual door")
            else: ck(g.spot=="exit","exit through the actual door")
            ck(Brief.side_point(g,[{"id":g.spot,"position":Vector3.ONE}])==Vector3.ONE and Brief.side_point(g,[])==null,"never fabricate point")
    var closed := Brief.side(Record.KEYS,true,"radio")
    ck(closed.spot=="" and closed.goal.contains("已结"),"closed -> revisit only")
    var found := {}
    var order := ["poster","ledger","log","tape"]
    for mask in 16:
        found.clear()
        for i in 4:
            if mask & (1<<i): found[order[i]]=true
        var g := CaseFile.goal(found,false)
        for loc in ["street","shop","radio"]:
            var text := Brief.main(found,false,loc,g)
            var q := text.get_slice("\n",0)
            var expected := ""
            if not found.has("poster"):
                if found.has("ledger"): expected="汽水账上的名字"
                elif found.has("log"): expected="哪天"
                elif found.has("tape"): expected="录音里的声音"
                else: expected="寻人广播"
            elif not found.has("ledger"): expected="赊汽水"
            elif not found.has("log"): expected="喇叭"
            elif not found.has("tape"): expected="录音机"
            else: expected="哪件事在前"
            ck(q.contains(expected) and text.contains("下一步") and not text.contains("已结"),"unresolved question matches this evidence subset "+str(mask))
            ck(q.length() <= 27 and q.ends_with("？") and "21:47" not in q and "22:16" not in q,"short question, no clock answer in HUD")
            ck(text.count("\n")==1,"one question, one actionable second line")
        if mask==15: ck(g.zone=="" and g.name.contains("J"),"timeline is in journal")
    found={"poster":true,"ledger":true,"log":true,"tape":true}
    for id in ["school_register","ferry_manifest","ferry_receipt","withdrawal_note","return_track","return_verified","end_air"]:
        var goal:=CaseFile.goal(found,true)
        ck(not goal.is_empty() and Brief.main(found,true,"street",goal).contains("下一步"),"later source "+id)
        found[id]=true
    ck(Brief.main(found,true,"radio",CaseFile.goal(found,true)).contains("已结"),"ending label")
    found.erase("end_air"); found.end_paper=true
    ck(Brief.main(found,true,"radio",CaseFile.goal(found,true)).contains("已结"),"paper ending label")
    print("EXPERIENCE_BRIEF %d checks | %d failures" % [checks,fails])
    quit(1 if fails else 0)
