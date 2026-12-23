extends RefCounted
## Entirely independent from the first case. The path override is for isolated contract tests.
const PATH := "user://second-bell-v1.cfg"
const KEYS := ["eaves_shop","eaves_monitor","eaves_branch"]
const ZONES := ["street","radio","post"]
var found: Array[String] = []
var completed := false
var zone := "street"
var reported_error := false
var path := PATH
var baseline := ""
var damaged := false
var recovered := false

func _raw(file:String) -> Dictionary:
    if not FileAccess.file_exists(file): return {}
    var cfg:=ConfigFile.new()
    if cfg.load(file)!=OK or cfg.get_value("file","id","")!="side.second-bell.v1": return {}
    var raw:Variant=cfg.get_value("file","evidence",null)
    var loc:Variant=cfg.get_value("file","zone",null)
    var done:Variant=cfg.get_value("file","closed",null)
    if not raw is Array or loc not in ZONES or not done is bool or raw.size()>3: return {}
    var valid:Array[String]=[]
    for id in raw:
        if id not in KEYS or id in valid: return {}
        valid.append(id)
    if done and valid.size()!=3: return {}
    return {"evidence":valid,"zone":loc,"closed":done}

func _signature() -> String:
    return JSON.stringify([found,zone,completed])

func read_record() -> void:
    found.clear();completed=false;zone="street";reported_error=false;damaged=false;recovered=false
    for file in [path,path+".bak"]:
        if not FileAccess.file_exists(file): continue
        var data:=_raw(file)
        if data.is_empty():
            damaged=true
            continue
        found.assign(data.evidence)
        zone=data.zone
        completed=data.closed
        recovered=file!=path
        break
    baseline=_signature()

func save_record() -> bool:
    if baseline==_signature(): return not reported_error
    if damaged and found.is_empty() and not completed and not recovered:
        # No useful progress: never replace broken player data just by opening/visiting.
        return true
    var cfg := ConfigFile.new()
    cfg.set_value("file","id","side.second-bell.v1")
    cfg.set_value("file","evidence",found)
    cfg.set_value("file","closed",completed)
    cfg.set_value("file","zone",zone)
    var dest := ProjectSettings.globalize_path(path)
    var tmp := dest+".new"
    var backup := dest+".bak"
    var parked := ""
    reported_error = true
    if cfg.save(tmp)!=OK: return false
    var verify:=_raw(tmp)
    if verify.is_empty() or verify.evidence!=found or verify.zone!=zone or verify.closed!=completed: return false
    if FileAccess.file_exists(dest):
        if _raw(dest).is_empty():
            # Never discard a valid .bak or silently overwrite the broken bytes.
            parked = dest+".damaged-"+str(Time.get_unix_time_from_system()).replace(".","-")+"-"+str(Time.get_ticks_usec())
            if DirAccess.rename_absolute(dest,parked)!=OK: return false
        else:
            if FileAccess.file_exists(backup):
                if _raw(backup).is_empty():
                    var damaged_bak:=backup+".damaged-"+str(Time.get_ticks_usec())
                    if DirAccess.rename_absolute(backup,damaged_bak)!=OK:return false
                elif DirAccess.remove_absolute(backup)!=OK: return false
            parked=backup
            if DirAccess.rename_absolute(dest,backup)!=OK: return false
    if DirAccess.rename_absolute(tmp,dest)!=OK:
        if not parked.is_empty() and FileAccess.file_exists(parked) and not FileAccess.file_exists(dest):
            DirAccess.rename_absolute(parked,dest)
        return false
    reported_error=false; damaged=false; recovered=false
    baseline=_signature()
    return true

func mark(id: String) -> bool:
    if id not in KEYS: return false
    if id not in found: found.append(id)
    return save_record()

func supports_claim(claim: int, clues: Array) -> bool:
    return found.size()==3 and claim==1 and clues.size()==2 and "eaves_monitor" in clues and "eaves_branch" in clues