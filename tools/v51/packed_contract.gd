extends SceneTree
## Run with --main-pack from an empty extraction that does not contain project.godot.
var failures:Array[String]=[]
var total:=0
func verify(ok:bool,why:String)->void:
    total+=1
    if not ok:failures.append(why)
func _initialize()->void:run.call_deferred()
func run()->void:
    verify(ProjectSettings.get_setting("application/config/version")=="6.0.0","pack version")
    verify(str(ProjectSettings.get_setting("application/run/main_scene"))=="res://scenes/title.tscn","production title")
    for rel in ["scenes/title.tscn","scenes/main.tscn","scenes/second_bell.tscn","scripts/ui/journal/field_slip.gd","scripts/case/opening_notes.gd","scripts/sets/return_bottle_slip.gd","scripts/sound/slice_emitter.gd"]:
        verify(load("res://"+rel)!=null,"load "+rel)
    for name in ["notice_canopy","counter_fan","ledger_leaf","between_the_columns"]:
        var wav:=load("res://assets/sound/v51_"+name+".wav") as AudioStreamWAV
        verify(wav!=null and wav.get_length()>.4 and wav.mix_rate==24000,"audio "+name)
    var WorldScript=load("res://scripts/world.gd")
    var w:Node3D=WorldScript.new()
    for stem in ["EnamelBowl","PostWheel","HandTools","SwitchShade","LampCover","NewLinen"]:
        var scene:=load("res://assets/atelier/street/"+stem+".glb") as PackedScene
        verify(scene!=null and scene.can_instantiate(),"3D object "+stem)
    # Source PNGs are both 1536x1024. Small contact prints use a deliberately
    # smaller size limit; require both axes exactly, including the full mural.
    var expected:={"mural":Vector2(1536,1024),"family":Vector2(768,512)}
    for photo in expected:
        var page:=load("res://assets/atelier/street/"+photo+".png") as Texture2D
        if page: print("PACK_ART ",photo," ",page.get_size())
        verify(page!=null and page.get_size()==expected[photo],"art "+photo)
    for sound in ["click","seat","cover","linen","hinge","chime","empty_bench"]:
        var clip:=load("res://assets/sound/street/"+sound+".wav") as AudioStreamWAV
        verify(clip!=null and clip.get_length()>.05 and clip.loop_mode==AudioStreamWAV.LOOP_DISABLED,"clip "+sound)
    var state=load("res://scripts/side_cases/records.gd").new()
    w.set("street_file",state)
    root.add_child(w);w.call("build_zone","street")
    verify(w.has_node("Passage") and w.has_node("StreetLife"),"workshop and neighbours")
    for key in ["bike.loan","bike.order","bike.tag","seat.plan","bike.tube","bike.wheel","bowl.vessel","bowl.shift"]:
        verify(w.get("hotspots").any(func(x):return x.id==key),"street hotspot "+key)
    w.call("build_zone","ferry")
    verify(w.has_node("StreetLife/StubTray"),"deposit tray")
    for key in ["seat.letter","seat.glass","seat.stub","seat.shift"]:
        verify(w.get("hotspots").any(func(x):return x.id==key),"ferry hotspot "+key)
    w.call("build_zone","street")
    for item in ["GrocerCanvasAwning","SodaBlade","OrangeMarkNorth","OrangeMarkSouth","ShopBottleReturnSlip"]:
        verify(w.find_child(item,true,false)!=null,"actual street fixture "+item)
    w.call("build_zone","shop")
    var sheet:=w.find_child("CurvedPrintedFolio",true,false) as MeshInstance3D
    verify(sheet!=null and sheet.material_override!=null,"physical ledger present")
    if sheet and sheet.material_override is StandardMaterial3D:
        var m:=sheet.material_override as StandardMaterial3D
        verify(m.albedo_texture!=null and m.albedo_texture.get_width()==1024,"bound 1024 form")
        verify(m.albedo_color.is_equal_approx(Color(0.55,0.57,0.60)),"latest calibrated exposure")
    verify(w.find_child("GreenShade",true,false)!=null,"desk lamp")
    for entry in ["scripts/ui/street/lane_map.gd","scripts/sets/neighbourhood.gd","scripts/side_cases/footpath.gd","scripts/sound/output.gd","assets/atelier/street/family.png","assets/atelier/street/mural.png"]:
        verify(load("res://"+entry)!=null,"packed "+entry)
    verify(not ResourceLoader.exists("res://docs/v60/screens/hub.png"),"no documentation screenshots in package")
    verify(not ResourceLoader.exists("res://build/v51-lead/manifest.log"),"no local QA logs in package")
    w.queue_free();await process_frame
    for e in failures: push_error(e)
    print("V51_CLEAN_PACK ",total," checks | ",failures.size()," errors")
    quit(0 if failures.is_empty() else 1)
