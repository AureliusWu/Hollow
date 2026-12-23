extends SceneTree
## Independent of the scene. Exercise every subset and every six-click full patch.
const C = preload("res://scripts/lines/circuit.gd")
const Patch = preload("res://scripts/lines/patch.gd")
const Case = preload("res://scripts/case/return_file.gd")
const Evidence = preload("res://scripts/case/evidence.gd")
const Routes = preload("res://scripts/case/field_routes.gd")
var checked := 0
var failed := false
var matching := 0
var complete := 0
var paths := 0

func permute(prefix: Array, ports: Array) -> void:
    if ports.is_empty():
        var panel := Patch.new()
        for p in prefix:
            panel.select(p)
        paths+=1
        if panel.check()=="":
            complete+=1
            expect(panel.links==[1,2,0],"wrong wiring verified")
        return
    for p in ports:
        var pool := ports.duplicate()
        pool.erase(p)
        permute(prefix+[p],pool)

func expect(condition: bool,reason: String) -> void:
    checked+=1
    if not condition and not failed:
        push_error("LINES_LOGIC_FAILED: "+reason)
        failed=true

func _initialize() -> void:
    for id in C.IDS:
        expect(Evidence.ENTRIES.has(id) and C.RECORDS.has(id) and C.NEEDS.has(id),"text "+id)
    for mask in range(1<<C.IDS.size()):
        var ids := ["raincoat","ledger","log"]
        for i in C.IDS.size():
            if mask&(1<<i):
                ids.push_front(C.IDS[i])
        var clean := Case.validate_ids(ids,false)
        var found := {}
        for key in clean:
            found[key]=true
        expect(clean.has("raincoat") and clean.has("ledger") and clean.has("log"),"legacy ids")
        expect(not (clean.has("wire_home") and clean.has("wire_desk")),"duplicate receipt")
        expect(Case.validate_ids(clean,true)==clean,"timeline changed subset")
        for id in C.IDS:
            if found.has(id):
                for need in C.NEEDS[id]:
                    expect(found.has(need),"missing prerequisite "+id)
        for key in ["wire","wire_station"]:
            var next := Routes.choose(key,found,false)
            if C.receipt(found)!="":
                expect(next.is_empty(),"finished walk")
                expect(C.progress(found)==8,"missing piece")
            else:
                expect(not next.is_empty() and not found.has(next.watch) and C.can(next.watch,found),"dead end "+str(mask))
                expect(Case.ZONES.has(next.zone),"lost place")
    expect(not C.diagnose_strip([]).is_empty(),"empty paper")
    for i in 8:
        var bits := [i/4,(i/2)%2,i%2]
        expect(C.diagnose_strip(bits).is_empty()==(bits==[0,0,1]),"strip "+str(i))
    for a in 3:
        for b in 3:
            for c in 3:
                var set := [a,b,c]
                if C.diagnose_patch(set)=="":
                    matching+=1
                    expect(set==[1,2,0],"bad contact "+str(set))
    expect(matching==1,"multiple valid solutions")
    permute([],range(6))
    expect(paths==720 and complete==48,"missing plug orders")
    var model := Patch.new()
    for port in [-1,6,18]:
        expect(not model.select(port) and model.held<0,"bad port selected")
    for seed_value in 10:
        var rng := RandomNumberGenerator.new()
        rng.seed=seed_value
        model.reset()
        for step in 180:
            var last := model.links.duplicate()
            var click := rng.randi_range(0,8)
            if click==7:
                model.undo()
            elif click==8:
                model.reset()
            else:
                var changed := model.select(click)
                expect(changed==(last!=model.links),"unreported write")
            expect(model.links.size()==3 and model.history.size()<=24,"unbounded")
            for end in 3:
                expect(model.links.count(end)<=1,"two plugs in one hole")
    for direction in 2:
        model=Patch.new()
        for i in 3:
            var pair := [i,C.ROUTES[i]+3]
            if direction:
                pair.reverse()
            model.select(pair[0])
            model.select(pair[1])
        expect(model.check()=="" and model.readouts==[true,true,true],"full patch")
        model.reset()
        expect(model.undo() and model.check()=="","reset is reversible")
        model.select(0)
        expect(model.undo() and model.held==-1,"cancel half cable")
    var sealed := Patch.new(true)
    sealed.reset()
    expect(not sealed.undo() and not sealed.select(4) and sealed.check()=="","read-only archive")
    if not failed:
        print("LINES_LOGIC_OK: ",checked," checks. All 512 subsets, six ports, bell codes and both receipt destinations")
    quit(1 if failed else 0)
