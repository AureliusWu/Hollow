extends SceneTree
## Production reader with five isolated versioned paths. No user profile writes.
const Store=preload("res://scripts/save_store.gd")
const R=preload("res://scripts/side_cases/records.gd")
const G=preload("res://scripts/game.gd")
var store:=Store.new(G.EVIDENCE.keys(),G.REQUIRED)
var checks:=0
var fails:=0
var prefix:="user://qa/migrations-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]

func check(ok: bool, why: String) -> void:
    checks+=1
    if not ok:
        fails+=1
        push_error("MIGRATION "+why)

func paths(label: String) -> Array:
    var dir:=prefix.path_join(label)
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
    var slots:=[]
    for id in [Store.CURRENT,Store.PREVIOUS,Store.V2,Store.FIRST,Store.LEGACY]:
        slots.append(dir.path_join(id.get_file()))
    return slots

func put(path: String, words: String) -> String:
    var f:=FileAccess.open(path,FileAccess.WRITE)
    f.store_string(words)
    f.close()
    return FileAccess.get_sha256(path)

func _initialize() -> void:
    var partial:={"facts":["bike.loan","seat.plan","seat.letter","seat.dark","bowl.mark","bowl.chief"],
        "seen":["workshop","radio"],"pins":["radio","workshop"],"quiet":true,"track":"seat",
        "return_page":"seat.plan","zoomed":["seat.plan"],"details":{"seat.plan":true},"safe":"rear"}
    for j in range(1,5):
        for slot in Store.COPIES:
            var files:=paths("old-%d-%s"%[j,slot])
            var source: String=files[j]+slot
            var copy:=put(source,JSON.stringify({"found":["poster","ledger"],"finished":false,"zone":"shop"}))
            var report:=store.load_profile(files)
            check(report.path==source and report.data.found==["poster","ledger"],"old selection "+source)
            check(store.recovered==(slot!=""),"backup status "+source)
            check(not Store.has_record_files(files[0]),"read-only old")
            report.data["street_file"]=partial
            check(store.write_record(files[0],report.data),"promote partial")
            check(store.load_profile(files).data.street_file==partial,"resume mixed partial")
            check(store.write_record(files[0],{"found":[],"finished":false}),"restart to empty")
            check(store.load_profile(files).data=={"found":[],"finished":false},"avoid resurrection")
            check(copy==FileAccess.get_sha256(source),"preserve "+source)
    var file:=paths("chain")
    check(store.load_profile(file).is_empty(),"empty profile")
    put(file[0]+".pending",JSON.stringify({"found":["poster","ledger"]}))
    check(store.load_profile(file).is_empty(),"ignore pending")
    put(file[2]+".previous",JSON.stringify({"found":["poster"]}))
    var failed_v3:=put(file[1],"{corruption")
    var legacy:=store.load_profile(file)
    check(legacy.path==file[2]+".previous" and legacy.skipped==file[1] and store.recovered,"older valid selection with warning")
    var damaged:=put(file[0],"truncated")
    check(store.load_profile(file).is_empty(),"broken v4 never falls back to earlier investigation")
    put(file[0]+".previous",JSON.stringify({"found":["ledger"],"street_file":partial}))
    check(store.load_profile(file).data.street_file==partial and store.recovered,"prefer v4 previous")
    put(file[0]+".rollback",JSON.stringify({"found":["poster","ledger"],"street_file":partial}))
    check(store.load_profile(file).path==file[0]+".rollback","prefer interrupted v4 rotation")
    var bonus: String=file[0].get_base_dir().path_join("second-bell-v1.cfg")
    var settings: String=file[0].get_base_dir().path_join("player-options.cfg")
    var bytes:=[put(bonus,"[bell]\nend=true"),put(bonus+".previous","previous"),put(settings,"[options]\nvolume=0")]
    check(store.write_record(file[0],{"found":[],"finished":false}),"restart with corrupt primary")
    check(FileAccess.get_sha256(file[0]+".damaged-"+damaged)==damaged,"primary bytes preserved")
    check(FileAccess.get_sha256(file[1])==failed_v3,"unreadable legacy preserved")
    check([FileAccess.get_sha256(bonus),FileAccess.get_sha256(bonus+".previous"),FileAccess.get_sha256(settings)]==bytes,"separate archives")
    var bad:=R.new()
    bad.read({"facts":["bike.recognize","seat.sketch","seat.outside","bowl.chief"],"zoomed":[null,43,"seat.sketch"],"decisions":{"bike":2},"pins":[null,false]})
    check(bad.snapshot()=={},"orphan testimony, branches and unknown details removed")
    var valid:=R.new()
    valid.read(partial)
    check(valid.snapshot()==partial and not valid.complete("seat"),"retain partial on all three investigations")
    var mark:=R.new()
    mark.read({"facts":["bike.rim","seat.letter"],"bookmarks":{
        "not.found":[7,9],"bike.rim":[20,10],"seat.letter":[1,false],
        "seat.letter#back":[INF,-10],"seat.letter#front":[40,20]}})
    check(mark.bookmarks.is_empty(),"drop unknown, physical and malformed positions")
    for invalid in [[null,8],[1.25,0],[0,-22601],[19201,10],["10",4],[NAN,1],[],{}]:
        mark.read({"facts":["seat.letter"],"bookmarks":{"seat.letter":invalid}})
        check(mark.bookmarks.is_empty(),"drop unsafe position "+str(invalid))
    check(not mark.mark_page("bike.order",false,Vector2(4,3)),"cannot bookmark an undiscovered original")
    check(mark.mark_page("seat.letter",false,Vector2(-3.42,8.791)),"remember a line")
    check(mark.mark_page("seat.letter",true,Vector2(52.83,63.414)),"separate postscript position")
    var cursorfile:=paths("reading")
    check(store.write_record(cursorfile[0],{"found":[],"finished":false,"street_file":mark.snapshot()}),"save both points")
    var opened:=R.new()
    opened.read(store.load_profile(cursorfile).data.street_file)
    check(opened.snapshot()==mark.snapshot(),"v4 round trip keeps both faces")
    check(opened.page_point("seat.letter",false,Vector2.ZERO).distance_to(Vector2(-3.42,8.791))<.016,"front restored")
    check(opened.page_point("seat.letter",true,Vector2.ZERO).distance_to(Vector2(52.83,63.414))<.016,"back restored")
    opened.read(partial)
    check(opened.bookmarks.is_empty() and opened.snapshot()==partial,"pre-bookmark files keep default crop")
    print("V60_MIGRATION checks=",checks," failures=",fails)
    quit(1 if fails>0 else 0)
