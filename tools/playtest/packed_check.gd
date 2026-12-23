extends SceneTree
## Launch this externally with --main-pack in a freshly extracted product.
var faults:Array[String]=[]
var n:=0
func ck(ok:bool,label:String)->void:
    n+=1
    if not ok:
        faults.append(label)
        push_error(label)
func _initialize()->void:go.call_deferred()
func go()->void:
    var world=load("res://scripts/world.gd")
    var w:Node3D=world.new()
    root.add_child(w)
    w.call("build_zone","radio")
    var desk:=w.find_child("DutyRegister",true,false)
    ck(desk!=null,"the production broadcast station constructs a duty register")
    var paper:=w.find_child("PrintedRegister",true,false) as MeshInstance3D
    ck(paper!=null,"printed register mesh exported")
    if paper:
        var mat:=paper.material_override as StandardMaterial3D
        ck(mat!=null and mat.albedo_texture!=null and mat.albedo_texture.get_width()==896,"printed original form bound in pack")
    ck(w.find_child("DeskNameplate",true,false)!=null,"register faceplate present")
    var mini=load("res://scripts/ui/minimap.gd")
    var loc:Vector2=Vector2(-3.707263,14.00742)
    ck(mini.landmark_caption(loc,"school",["school"]).contains("附近"),"street position no longer reports a door underfoot")
    var guide=load("res://scripts/case/investigation_brief.gd")
    var bag={"poster":true,"ledger":true,"log":true,"tape":true}
    var question:String=guide.main_question(bag,true)
    ck(not question.contains("广播之后"),"lower-volume objective no longer asserts the wrong sequence")
    w.queue_free()
    await process_frame
    print("PLAYTEST_CLEAN_PACK checks=",n," failures=",faults.size())
    quit(int(not faults.is_empty()))
