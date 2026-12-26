extends SceneTree
## Round-trip the cartesian product, using the real file promotion and validation.
const Inference = preload("res://scripts/side_cases/reasoning.gd")
const Notes = preload("res://scripts/side_cases/records.gd")
const Save = preload("res://scripts/save_store.gd")
const Game = preload("res://scripts/game.gd")
const Slot := "user://qa/v60/matrix.json"
var checks := 0
var errors := 0

func expect(condition:bool, reason:String) -> void:
    checks+=1
    if not condition:
        errors+=1
        push_error("V60_RECORDS "+reason)

func _initialize() -> void:
    var store := Save.new(Game.EVIDENCE.keys(),Game.REQUIRED)
    for group in Notes.ORDER:
        # Check every subset. The bowl's nearest lead changes to the shift
        # note when the base is read, regardless of the canonical save order.
        var required: Array=Notes.PROOF[group]
        for bits in range(1 << required.size()):
            var seen: Dictionary={}
            for i in required.size():
                if bits & (1 << i): seen[required[i]]=true
            var before:=Inference.question(group,seen)
            var id:=Inference.next_id(group,seen)
            expect(not before.is_empty() and not Inference.limit(group,seen).is_empty(),"prompt "+group)
            if id.is_empty():
                expect(Notes.fulfilled(group,seen),"nothing else due "+group)
                continue
            expect(id in required and id not in seen,"unanswered "+id)
            seen[id]=true
            expect(Inference.question(group,seen)!=before,"retire answered question "+id)
    expect(Inference.next_id("bowl",{"bowl.mark":true})=="bowl.shift","notice by the shelf")
    var numbers:={"bike.frame":true,"bike.rim":true}
    expect("卸下" in Inference.question("bike",numbers) and "不同" in Inference.limit("bike",numbers),"both bicycle numbers independently read")
    expect("十七日" in Inference.limit("bowl",{"bowl.aunt":true,"bowl.chief":true}),"no date inferred")
    var outcomes := 0
    for result in ["","end_air","end_paper"]:
        var main := []
        if result != "":
            main = Game.EVIDENCE.keys()
            main.erase("end_paper" if result=="end_air" else "end_air")
            main.erase("wire_desk")
        for i in 27:
            var facts := Notes.new()
            var code := i
            for group in Notes.ORDER:
                var digit := code % 3
                code = floori(code/3.0)
                for id in Notes.PROOF[group]:
                    expect(facts.add(id),str(id))
                    expect(not facts.add(id),"idempotent "+str(id))
                if digit:
                    facts.verified[group] = true
                    var next := facts.proposed(group,digit-1)
                    expect(not next.is_empty() and not facts.complete(group),"no precommit")
                    facts.read(next)
                    expect(facts.proposed(group,2-digit).is_empty(),"exclusive result")
            var v := {"found":main,"finished":not result.is_empty(),"street_file":facts.snapshot()}
            expect(store.write_record(Slot,v),"commit "+str(i))
            var loaded := store.load_record(Slot)
            expect(loaded.get("data",{}).get("street_file",{})==v.street_file,"state "+str(i))
            expect(loaded.data.finished==v.finished and (result=="" or result in loaded.data.found),"main chain")
            outcomes+=1
    var corrupt:=Notes.new()
    corrupt.read({"facts":["bike.owner","bowl.aunt","seat.right","seat.plan","xyz",false],"decisions":{"bike":0,"seat":1,"bowl":2},"verified":Notes.ORDER,"pins":["lane","lane","radio","shop","bogus"],"seen":["lane","shop","radio"],"track":"liar","safe":"inside-wall"})
    expect(corrupt.facts.keys()==["seat.plan"] and corrupt.decisions.is_empty() and corrupt.verified.is_empty(),"orphan facts and impossible outcome")
    expect(corrupt.pins==["lane","radio"] and corrupt.track=="" and corrupt.safe=="","two unique known pins only")
    expect(store.write_record(Slot,{"found":[],"finished":false}),"restart")
    expect(not store.load_record(Slot).data.has("street_file"),"no resurrection")
    print("V60_RECORDS combinations=",outcomes," checks=",checks," failures=",errors)
    quit(1 if errors else 0)
