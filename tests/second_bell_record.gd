extends SceneTree
const R=preload("res://scripts/second_bell/record.gd")
var fails:=0
var checks:=0
func ck(ok:bool, label:String)->void:
    checks+=1
    if not ok:
        fails+=1
        push_error("SECOND_BELL_RECORD: "+label)
func _initialize()->void:
    var dir:="user://qa/second-bell-contract-"+str(Time.get_ticks_usec())
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
    var path:=dir+"/test.cfg"
    var r:=R.new()
    r.path=path;r.read_record()
    ck(r.save_record() and not FileAccess.file_exists(path),"blank exit preserves disk")
    ck(r.mark("eaves_shop") and FileAccess.file_exists(path),"first evidence")
    var first:=FileAccess.get_sha256(path)
    r.mark("eaves_shop")
    ck(r.found.size()==1 and first==FileAccess.get_sha256(path),"duplicate idempotent")
    r.mark("eaves_monitor")
    ck(FileAccess.get_sha256(path+".bak")==first,"last good backup")
    var damage:=FileAccess.open(path,FileAccess.WRITE);damage.store_string("[file]\nid=\"bad.schema\"\n");damage.close()
    var bad:=FileAccess.get_sha256(path)
    r.read_record()
    ck(r.recovered and r.found==["eaves_shop"],"recover from backup")
    ck(r.save_record() and FileAccess.get_sha256(path)==bad,"no-op does not erase damaged primary")
    ck(r.mark("eaves_branch") and FileAccess.get_sha256(path+".bak")==first,"save after recovery preserves backup")
    var kept:=false
    for f in DirAccess.get_files_at(dir):
        if ".damaged-" in f and FileAccess.get_sha256(dir+"/"+f)==bad:kept=true
    ck(kept,"retained original bytes")
    r.mark("eaves_monitor")
    ck(not r.supports_claim(1,["eaves_monitor","eaves_shop"]) and r.supports_claim(1,["eaves_monitor","eaves_branch"]),"two relevant sources only")
    r.completed=true;r.save_record();r.read_record()
    ck(r.completed and r.found.size()==3,"closed archive reload")
    var no:=R.new()
    no.path=dir+"/missing/never-created.cfg";no.read_record()
    ck(not no.mark("eaves_shop") and no.reported_error,"write failure is reported")
    print("SECOND_BELL_RECORD: %d checks | %d failures"%[checks,fails])
    quit(1 if fails else 0)