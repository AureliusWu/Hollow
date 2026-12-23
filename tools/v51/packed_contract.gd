extends SceneTree
## Run with --main-pack from an empty extraction that does not contain project.godot.
var failures:Array[String]=[]
var total:=0
func verify(ok:bool,why:String)->void:
    total+=1
    if not ok:failures.append(why)
func _initialize()->void:run.call_deferred()
func run()->void:
    verify(ProjectSettings.get_setting("application/config/version")=="5.1.0","pack version")
    verify(str(ProjectSettings.get_setting("application/run/main_scene"))=="res://scenes/title.tscn","production title")
    for rel in ["scenes/title.tscn","scenes/main.tscn","scenes/second_bell.tscn","scripts/ui/journal/field_slip.gd","scripts/case/opening_notes.gd","scripts/sets/return_bottle_slip.gd","scripts/sound/slice_emitter.gd"]:
        verify(load("res://"+rel)!=null,"load "+rel)
    for name in ["notice_canopy","counter_fan","ledger_leaf","between_the_columns"]:
        var wav:=load("res://assets/sound/v51_"+name+".wav") as AudioStreamWAV
        verify(wav!=null and wav.get_length()>.4 and wav.mix_rate==24000,"audio "+name)
    var WorldScript=load("res://scripts/world.gd")
    var w:Node3D=WorldScript.new()
    root.add_child(w);w.call("build_zone","street")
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
    verify(not ResourceLoader.exists("res://build/v51-lead/manifest.log"),"no local QA logs in package")
    w.queue_free();await process_frame
    for e in failures: push_error(e)
    print("V51_CLEAN_PACK ",total," checks | ",failures.size()," errors")
    quit(0 if failures.is_empty() else 1)
