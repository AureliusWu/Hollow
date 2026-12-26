extends SceneTree
## Full scene tests. These follow the real UI callbacks with fixture approaches;
## tests/v60_walk.gd is the separate no-teleport input test.
const R=preload("res://scripts/side_cases/records.gd")
const C=preload("res://scripts/side_cases/catalog.gd")
const L=preload("res://scripts/side_cases/reasoning.gd")
const Store=preload("res://scripts/save_store.gd")
var game
var walk
var folder:="user://qa/visits-%d"%OS.get_process_id()
var checks:=0
var failures:=0
var photography:=false
var sample:=false
var shots:=""
var missed:=[]
var route:=0

func _initialize() -> void:
    call_deferred("runner")

func ck(value: bool, hint: String) -> void:
    checks+=1
    if not value:
        failures+=1
        printerr("FAILED ",hint)

func frame_tick(count:=1) -> void:
    for i in count: await process_frame

func shot(tag: String, settle:=8) -> void:
    if not sample: return
    await frame_tick(settle)
    await RenderingServer.frame_post_draw
    var image:=get_root().get_texture().get_image()
    ck(image.save_png(shots.path_join(tag+".png"))==OK,"frame "+tag)
    print("STILL ",tag," ",image.get_size())

func travel(zone: String) -> void:
    if game.modal.visible: game._close_modal()
    if game.current_zone!=zone: game._go_to(zone)
    await frame_tick(3)
    if game.modal.visible: game._close_modal()

func open(id: String) -> void:
    if game.modal.visible: game._close_modal()
    game._interact(id)
    await frame_tick(2)
    ck(game.modal.visible and not game.player.can_move,"pause for "+id)

func start(slot: String) -> void:
    game=load("res://scenes/main.tscn").instantiate()
    game.save_path=folder.path_join(slot+".json")
    get_root().add_child(game)
    walk=game.neighbors
    await frame_tick(4)
    game._close_modal()

func stop() -> void:
    game.queue_free()
    await frame_tick(3)

func runner() -> void:
    photography=OS.get_cmdline_user_args().has("--proof") and DisplayServer.get_name()!="headless"
    sample=photography
    folder+="-"+str(Time.get_ticks_usec())
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
    if sample:
        shots="res://build/qa60/stills-%dx%d"%[root.size.x,root.size.y]
        DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(shots))
    await start("first")
    game.options.values.motion=1
    game.options.values.contrast=1 if root.size.x<900 else 0
    game.options.values.volume=0
    game.options.values.quality=0
    game.options.apply_to_player(game.player,game.eye)
    var state: R=walk.file
    ck(state.facts.is_empty() and game.collected.is_empty(),"untouched")
    game._journal()
    await frame_tick()
    walk.notes.home()
    await shot("unseen")
    await open("bike.tag")
    await shot("tag")
    walk.notes.flip()
    walk.notes.zoom()
    ck(state.details.has("bike.tag") and state.zoomed.has("bike.tag"),"page state")
    walk.notes.test("bike",0)
    ck(game.page=="street_gap","cannot guess at the first clue")
    walk.focus("bike")
    ck(state.track=="bike" and game.tracked_goal().get("id")=="bike.loan","optional lead")
    state.quiet=true
    game._update_objective()
    ck(game.objective_label.text==R.QUESTIONS["bike"],"question only")
    await open("bike.wheel")
    walk.lab.inspect()
    ck(not state.facts.has("bike.rim"),"obstructed hub")
    await shot("wheel-hidden")
    walk.lab.read_frame()
    ck(state.facts.has("bike.frame"),"frame")
    await shot("bike-frame")
    for i in 3: walk.lab.handle(KEY_LEFT)
    walk.lab.handle(KEY_E)
    ck(state.facts.has("bike.rim"),"hub")
    await shot("wheel")
    walk.lab.handle(KEY_Z)
    await shot("wheel-zoom")
    var as_seen:=state.facts.duplicate(true)
    walk.notes.original("bike.rim")
    walk.notes.zoom()
    walk.notes.flip()
    await shot("rim-recalled")
    walk.notes.original("bike.frame")
    walk.notes.zoom()
    await shot("frame-recalled")
    ck(state.facts==as_seen,"revisiting a physical pose cannot award observations")
    await open("bike.order")
    await shot("work-order")
    await open("seat.plan")
    await shot("plan")
    walk.focus("seat")
    ck(state.track=="seat","changed focus")
    await travel("shop")
    await open("npc_shop")
    ck(walk.questions("npc_shop").has("bike.recognize") and not walk.questions("npc_shop").has("bike.owner"),"no signature before loan")
    walk.answer("npc_shop","bike.owner")
    ck(not state.facts.has("bike.owner"),"rejected unearned question")
    walk.answer("npc_shop","bike.recognize")
    await shot("wu-vehicle",34)
    await open("bowl.slip")
    await shot("bowl-slip")
    await travel("ferry")
    await open("seat.glass")
    walk.lab.inspect()
    ck(not state.facts.has("seat.center"),"cannot reconstruct without letter")
    await shot("window-before")
    await open("seat.letter")
    await shot("letter")
    var letter_front: String=walk.notes.transcript.text
    ck(letter_front.contains("玻璃画了两张") and not letter_front.contains("铜钉"),"letter front")
    walk.handle(KEY_F)
    var letter_back: String=walk.notes.transcript.text
    ck(letter_back.contains("父亲许成海") and letter_back.contains("收船的人也能坐一会儿") and not letter_back.contains("回头"),"folded letter back")
    await shot("letter-back")
    walk.handle(KEY_F)
    walk.notes.read_sketch()
    var drawing: String=walk.notes.transcript.text
    ck(drawing.contains("白结压住铜钉") and drawing!=letter_front,"enclosed drawing")
    await shot("sketch")
    walk.notes.surface.turned.emit()
    ck(walk.notes.transcript.text.contains("白砖") and not walk.notes.transcript.text.contains("收船"),"sketch back is a position plan")
    await shot("sketch-back")
    walk.handle(KEY_Z)
    ck(walk.notes.surface.zoom and walk.notes.surface.back and not state.details.has("seat.letter"),"separate sides and zoom")
    await shot("sketch-tiles")
    await open("seat.stub")
    await shot("stub")
    await open("seat.shift")
    await shot("ferry-shift")
    await open("seat.glass")
    walk.lab.switch()
    walk.lab.inspect()
    ck(state.facts.has("seat.dark"),"lamp first")
    await shot("glass-covered")
    walk.lab.switch()
    walk.lab.inspect()
    await shot("glass-front")
    walk.lab.rotate(1)
    walk.lab.inspect()
    await shot("glass-right")
    walk.lab.zoom()
    walk.lab.sketch()
    ck(walk.notes.surface.zoom and walk.notes.surface.back,"recover the same paper at the glass")
    walk.handle(KEY_Z)
    walk.handle(KEY_F)
    ck(walk.notes.transcript.text==drawing and not walk.notes.surface.zoom,"keyboard comparison at the glass")
    await shot("sketch-in-place")
    walk.handle(KEY_ESCAPE)
    ck(walk.lab.large and game.page=="street_lab_glass","resume the original magnification")
    ck(walk.lab.right and not walk.lab.covered and state.facts.has("seat.sketch"),"sketch preserves pose")
    walk.lab.change_knot()
    walk.lab.inspect()
    await shot("glass-outside")
    ck(R.fulfilled("seat",state.facts),"seat observations")
    await decide("seat",0,true)
    ck(state.track=="bike","prior thread restored")
    ck(game.sound.tune=="empty_bench","seat cue starts once committed")
    await open("seat.letter")
    walk.handle(KEY_F)
    ck(walk.notes.surface.unfolded and walk.notes.transcript.text.contains("就差一个回头"),"postscript at the fold")
    await shot("letter-return")
    await travel("street")
    await open("bike.loan")
    await shot("loan")
    walk.notes.flip()
    await shot("loan-back")
    walk.notes.flip()
    await open("bowl.vessel")
    walk.lab.inspect()
    ck(not state.facts.has("bowl.mark"),"cannot read through bowl")
    walk.lab.rotate(1)
    await shot("staples")
    walk.lab.inspect()
    ck(not state.facts.has("bowl.mark"),"the repair staples are not the inscription")
    walk.lab.rotate(1)
    walk.lab.zoom()
    ck(walk.lab.step==2 and not state.facts.has("bowl.mark") and "翻正" in walk.lab.compare.text,"only offer to read the visible base")
    await shot("slant")
    walk.lab.handle(KEY_E)
    ck(walk.lab.step==3 and state.facts.has("bowl.mark") and walk.lab.large,"steady and record from the oblique view")
    var count: int=state.facts.size()
    walk.lab.rotate(-1)
    walk.lab.rotate(1)
    walk.lab.zoom()
    walk.lab.inspect()
    ck(state.facts.size()==count and "复看" in walk.lab.feedback.text,"direct inspection and repeat do not duplicate")
    await shot("base")
    ck(state.facts.has("bowl.mark"),"bottom mark")
    await open("bowl.shift")
    await travel("radio")
    await open("npc_radio")
    walk.answer("npc_radio","bowl.chief")
    await shot("chen-cup",46)
    await travel("shop")
    await open("npc_shop")
    walk.answer("npc_shop","bowl.aunt")
    await shot("wu-cup",35)
    game._interview("npc_shop")
    walk.answer("npc_shop","bike.owner")
    await shot("wu-slip",47)
    ck(R.fulfilled("bowl",state.facts) and R.fulfilled("bike",state.facts),"cross-question both")
    ck(game.collected.is_empty() and not game.finished,"main untouched")
    game._close_modal()
    game._journal()
    await shot("journal")
    walk.notes.home()
    await shot("street-file")
    walk.notes.case_page("bike")
    await shot("bike-file")
    walk.notes.pins()
    walk.notes.pin("radio")
    walk.notes.pin("shop")
    walk.notes.pin("ferry")
    ck(state.pins==["radio","shop"],"two pins only")
    await shot("pins")
    if "workshop" not in state.seen: state.seen.append("workshop")
    game._town_map()
    await shot("town")
    game.modal_stack.get_child(0).flip_lane()
    await shot("lane-chart")
    await decide("bowl",1)
    await decide("bike",0)
    await travel("street")
    await open("bike.tag")
    ck(game.world.has_node("StreetReceipts"),"render return notices")
    await shot("return-tag")
    game._save()
    await stop()
    await start("first")
    state=walk.file
    ck(state.decisions=={"seat":0,"bowl":1,"bike":0},"fresh scene rereads all results")
    ck(state.pins==["radio","shop"] and state.quiet,"two pins and quiet survive")
    ck(state.details.has("bike.tag") and state.zoomed.has("bike.tag"),"zoom and back survive")
    ck(game.player.global_position.distance_to(C.REAR)<.38,"restart at rear safe point "+str(game.player.global_position))
    ck(game.collected.is_empty() and not game.finished,"post-restore no main grants")
    await open("bike.tag")
    walk.notes.handle(KEY_F)
    walk.notes.handle(KEY_Z)
    await shot("return-tag-front")
    await travel("radio")
    await open("npc_radio")
    walk.answer("npc_radio","bowl.follow")
    await shot("return-chen")
    await travel("shop")
    await open("npc_shop")
    walk.answer("npc_shop","bike.follow")
    await shot("return-wu")
    await open("ledger")
    game.archive.ledger()
    await shot("ledger")
    game.archive._flip_ledger(false)
    await shot("ledger-back")
    game._close_modal()
    game._confirm_restart()
    game._close_modal()
    ck(state.decisions.size()==3,"cancel restart")
    game._restart_case()
    ck(state.facts.is_empty() and state.decisions.is_empty() and game.collected.is_empty(),"actual clean restart")
    await stop()
    await start("first")
    ck(walk.file.facts.is_empty() and game.collected.is_empty(),"clean file does not revive old progress")
    await stop()
    if not photography:
        await permutations()
    print("V60_CASES checks=",checks," failures=",failures," permutations=",route)
    quit(1 if failures else 0)

func decide(group: String, choice: int, failure:=false) -> void:
    var state: R=walk.file
    var before:=state.facts.keys()
    var notes=walk.notes
    notes.test(group,0)
    var solutions: Array={"bike":[1,0],"bowl":[0,2,1],"seat":[2,1]}[group]
    for i in solutions.size():
        var valid: int=solutions[i]
        notes.respond(posmod(valid+1,3))
        ck(game.page=="street_retry" and state.facts.keys()==before and not state.complete(group),"error retains all originals "+group)
        if i==0:
            await shot(group+"-retry")
            var page=game.folio.side
            if page.has_signal("move"): page.move.emit(1)
            else: page.turned.emit()
            ck(game.page=="street_original" and state.facts.keys()==before,"open source directly from mismatch "+group)
            notes.handle(KEY_ESCAPE)
        else:
            notes.handle(KEY_ESCAPE)
        ck(game.page=="street_test" and notes.row==i,"return to the same judgment")
        notes.respond(valid)
    ck(game.page=="street_choose" and state.verified.has(group) and not state.complete(group),"verified "+group)
    notes.preview(group,1-choice)
    notes.handle(KEY_ESCAPE)
    ck(not state.complete(group),"cancel "+group)
    notes.preview(group,choice)
    if failure:
        var file_name: String=game.save_path
        var previous:=FileAccess.get_sha256(file_name)
        var stuck:=ProjectSettings.globalize_path(file_name+".pending")
        DirAccess.make_dir_absolute(stuck)
        notes.confirm()
        ck(not state.complete(group) and game.save_error!="" and not game.world.has_node("StreetReceipts/FamilyTag"),"failure keeps choice unstaged")
        ck(previous==FileAccess.get_sha256(file_name),"failed save leaves active file")
        await shot("write-blocked")
        DirAccess.remove_absolute(stuck)
    notes.confirm()
    ck(game.page=="street_receipt" and state.decisions.get(group)==choice,"receipt "+group)
    await shot(group+"-receipt")
    ck(not walk.commit(group,1-choice),"exclusive "+group)
    game._close_modal()

func permutations() -> void:
    for order in [["bike","bowl","seat"],["bike","seat","bowl"],["seat","bowl","bike"],["seat","bike","bowl"],["bowl","seat","bike"],["bowl","bike","seat"]]:
        await start("order"+str(route))
        for group in order:
            var proof: Array=R.PROOF[group].duplicate()
            if route%2: proof.reverse()
            for trial in 3:
                for item in proof: walk.record(item,false)
            ck(R.fulfilled(group,walk.file.facts),"independent proof "+group)
            await decide(group,route%2)
        ck(walk.file.decisions.size()==3 and game.collected.is_empty(),"all three independent "+str(order))
        await stop()
        route+=1
