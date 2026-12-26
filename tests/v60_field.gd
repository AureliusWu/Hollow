extends SceneTree
## Camera and focus regression stills only; this is not the walk test.
const C=preload("res://scripts/side_cases/catalog.gd")
const S=preload("res://scripts/sets/neighbourhood.gd")
var game
var folder:=""
var view_count:=0
var fail:=0

# Inspect the actual draw calls, not a second copy of the field widths. No
# assertions about local machine fonts: both typefaces ship in the package.
class ProofSheet extends "res://scripts/ui/street/original.gd":
    var overflow:=[]
    var words:=""
    func _draw() -> void:
        overflow.clear()
        words=""
        super()
    func _type(x: float,y: float,s: String,points: int,color: Color,text_width := -1.,title := false) -> void:
        var face: Font=Ink.TITLE if title else Ink.BODY
        var span:=face.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x
        var allowance:=text_width if text_width>0. else 374.-x
        if span>allowance+.5 or x<10 or y-points<6 or y+points*.35>444:
            overflow.append("%s (%d available, %d requested)"%[s,allowance,span])
        words+=s
        super(x,y,s,points,color,text_width,title)

func proof_pages() -> void:
    var paper:=ProofSheet.new()
    paper.setup("seat.letter",false,false,false)
    paper.size=Vector2(392,460)
    paper.position=(Vector2(root.size)-paper.size)*.5
    root.add_child(paper)
    var leafs:=C.PAPERS.keys()
    leafs.append("ledger")
    var figures:={}
    var faces:=0
    for id in leafs:
        if id in preload("res://scripts/ui/street/field_notes.gd").PHYSICAL: continue
        paper.item=id
        for reverse in [false,true]:
            paper.back=reverse
            paper.queue_redraw()
            await process_frame
            await RenderingServer.frame_post_draw
            faces+=1
            if paper.words.is_empty() or not paper.overflow.is_empty():
                printerr("PAPER ",id," back=",reverse," ",paper.overflow)
                fail+=1
            if id in ["seat.letter","seat.sketch"]:
                var frame_data:=root.get_texture().get_image().get_region(Rect2i(Vector2i(paper.position),Vector2i(paper.size))).get_data()
                var fingerprint:=hash(frame_data)
                var transcript: String=C.PAPERS[id][4 if reverse else 2]
                if figures.has(fingerprint) or not paper.words.contains(transcript.get_slice("」",0).trim_prefix("「")):
                    printerr("PAPER repeated face or missing text ",id," ",reverse," ",paper.words)
                    fail+=1
                figures[fingerprint]=true
    if figures.size()!=4 or faces<30: fail+=1
    # Simulate a drag and a click on the very same page. Only the click flips.
    paper.item="seat.letter"
    paper.zoom=true
    paper.turned.connect(func(): paper.back=not paper.back)
    var click:=InputEventMouseButton.new()
    click.position=paper.size*.5
    click.button_index=MOUSE_BUTTON_LEFT
    click.pressed=true
    paper._gui_input(click)
    var motion:=InputEventMouseMotion.new()
    motion.button_mask=MOUSE_BUTTON_MASK_LEFT
    motion.relative=Vector2(-110,-115)
    motion.position=click.position+motion.relative
    paper._gui_input(motion)
    click.pressed=false
    paper._gui_input(click)
    if not paper.back or not paper.pan.is_equal_approx(paper.pan_limits()):
        printerr("PAPER drag pan ",paper.pan," limits ",paper.pan_limits()," back ",paper.back," dragging ",paper.dragging)
        fail+=1
    var original:=paper.pan
    var old_size:=paper.size
    for extent in [Vector2(600,320),Vector2(280,530),old_size]:
        paper.size=extent
        await process_frame
        await RenderingServer.frame_post_draw
        if not paper.pan.is_equal_approx(paper.pan_limits()) or not paper.focal_point.is_equal_approx(original):
            printerr("PAPER lost focus after resizing ",extent)
            fail+=1
    click.pressed=true
    paper._gui_input(click)
    click.pressed=false
    paper._gui_input(click)
    if paper.back:
        printerr("PAPER click did not flip")
        fail+=1
    print("PAPER faces=",faces," unique letter/drawings=",figures.size()," drag+click resize=3")
    paper.queue_free()
    await process_frame

func _initialize() -> void:
    run.call_deferred()

func take(label: String, wait:=6) -> void:
    for i in wait: await process_frame
    await RenderingServer.frame_post_draw
    var shot:=root.get_texture().get_image()
    print("VIEW ",label,"  ",game.focus_id)
    if shot.save_png(folder.path_join(label+".png"))!=OK: fail+=1
    view_count+=1

func frame(label: String, at: Vector3, goal: Variant, wait:=6) -> void:
    if game.modal.visible: game._close_modal()
    game.player.global_position=at
    game.player.safe_position=at
    game.player.velocity=Vector3.ZERO
    for i in 12: await physics_frame
    var target: Vector3=goal if goal is Vector3 else C.SPOTS[goal][1]
    var delta: Vector3=target-game.eye.global_position
    game.player.rotation.y=atan2(-delta.x,-delta.z)
    game.eye.rotation.x=atan2(delta.y,Vector2(delta.x,delta.z).length())
    await take(label,wait)
    if goal is String and game.focus_id!=goal:
        printerr("AIM ",label," expected ",goal," got ",game.focus_id)
        fail+=1

func run() -> void:
    if DisplayServer.get_name()=="headless":
        quit(2)
        return
    folder="res://build/qa60/field-%dx%d"%[root.size.x,root.size.y]
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
    if OS.get_cmdline_user_args().has("--papers"):
        await proof_pages()
        quit(1 if fail else 0)
        return
    game=load("res://scenes/main.tscn").instantiate()
    game.persistence_enabled=false
    get_root().add_child(game)
    game._close_modal()
    # Take all three at the same position, before entering the wheel's earshot.
    var shelf:=Vector3(-2.645,1.01,-27.968)
    await frame("bowls",shelf,"bowl.vessel")
    for i in 2:
        game.neighbors.file.decisions={"bowl":i}
        S.receipts(game.world)
        await frame("bowls-"+str(i),shelf,"bowl.vessel")
    game.neighbors.file.decisions={}
    S.receipts(game.world)
    await frame("front",Vector3(2.1,1.01,3.89),Vector3(9.05,1.585,3.13))
    await frame("through",C.FRONT,Vector3(10.4,1.44,2.94))
    await frame("entrance",Vector3(1.01,1.01,9.2),Vector3(11.643,1.11,8.4))
    await frame("south",Vector3(6.42,1.01,9.27),Vector3(11.48,1.03,8.25))
    await frame("gutter",Vector3(8.435,1.01,9.41),"detail.gutter")
    var side_on:=Vector3(8.763,1.01,10.019)
    var cloth:=Vector3(10.31,2.302,8.393)
    await frame("canopy-tucked",side_on,cloth)
    await frame("cord",Vector3(9.5,1.01,9.466),"detail.awning")
    game.neighbors.act("detail.awning")
    await frame("canopy",side_on,cloth,52)
    await frame("under-cover",Vector3(10.38,1.01,9.227),Vector3(10.311,2.099,7.903))
    await frame("loan",Vector3(10.43,1.01,9.44),"bike.loan")
    await frame("cap-south",Vector3(12.53,1.01,8.89),Vector3(12.53,1.51,10.62))
    await frame("cap-north",Vector3(12.53,1.01,2.98),Vector3(12.53,1.52,.1))
    await frame("alley",C.SOUTH,Vector3(12.244,1.21,3.08))
    await frame("tag",Vector3(12.815,1.01,4.799),"bike.tag")
    await frame("rear",C.REAR,Vector3(8.44,1.446,2.99))
    await frame("plan",Vector3(10.29,1.01,2.738),"seat.plan")
    await frame("order",Vector3(9.54,1.01,3.437),"bike.order")
    await frame("spin",Vector3(9.89,1.01,2.583),"detail.spin")
    var bike_view:=Vector3(-2.38,1.01,7.91)
    await frame("bike",bike_view,"bike.wheel")
    await frame("covered-angle",Vector3(-3.349,1.01,9.103),"bike.tube")
    game.neighbors.record("bike.frame",false)
    await frame("bike-lifted",bike_view,"bike.wheel")
    game.neighbors.record("bike.rim",false)
    await frame("bike-marks",bike_view,"bike.wheel")
    await frame("read-angle",Vector3(-3.349,1.01,9.103),"bike.tube")
    await frame("shifts",Vector3(-1.547,1.01,-28.64),"bowl.shift")
    await frame("eaves",Vector3(0,1.01,-29.67),"detail.eaves")
    for i in 2:
        game.neighbors.file.decisions={"bike":i,"bowl":i,"seat":i}
        S.receipts(game.world)
        await frame("back-"+str(i),Vector3(12.857,1.01,4.553),"bike.tag")
    game._go_to("ferry")
    await frame("ferry",Vector3(0,1.01,3.22),Vector3(0,1.36,-4.132))
    await frame("glass",Vector3(3.54,1.01,-.625),"seat.glass")
    await frame("letter",Vector3(2.039,1.01,3.493),"seat.letter")
    await frame("stub",Vector3(-2.37,1.01,3.94),"seat.stub")
    await frame("log",Vector3(-3.633,1.01,-.484),"seat.shift")
    for i in 2:
        game.neighbors.file.decisions.seat=i
        S.receipts(game.world)
        await frame("seat-"+str(i),Vector3(2.381,1.01,2.249),Vector3(4.811,1.112,1.926))
    game._go_to("shop")
    await frame("slip",Vector3(-.56,1.01,.547),"bowl.slip")
    game._go_to("radio")
    await frame("cup",Vector3(1.732,1.01,-3.109),"detail.mug")
    game._go_to("school")
    await frame("mark",Vector3(-3.82,1.01,1.95),"detail.notches")
    game._go_to("studio")
    await frame("frame",Vector3(2.623,1.01,2.314),"detail.frame")
    await proof_pages()
    print("V60_FIELD views=",view_count," failed=",fail)
    quit(1 if fail else 0)
