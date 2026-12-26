extends SceneTree
const C = preload("res://scripts/side_cases/catalog.gd")
const R = preload("res://scripts/side_cases/records.gd")
const A = preload("res://scripts/side_cases/reasoning.gd")
const W = preload("res://scripts/world.gd")
const I = preload("res://scripts/interaction.gd")
const G = preload("res://scripts/sets/side_window.gd")
var failed:=0
var tests:=0
var world: W
const Paths=preload("res://scripts/side_cases/footpath.gd")
var cam: Camera3D
var paths: Paths

func check(ok: bool, msg: String) -> void:
    tests+=1
    if not ok:
        failed+=1
        printerr("FAILED ",msg)

func _initialize() -> void:
    call_deferred("survey")

func focus(pos: Vector3, key: String) -> String:
    cam.global_position=pos
    for h in world.hotspots:
        if h.id!=key: continue
        cam.look_at(h.position)
        return I.choose(cam,world.hotspots,world.get_world_3d().direct_space_state).get("id","none")
    return "absent"

func check_shelf() -> void:
    const Props=preload("res://scripts/sets/street_props.gd")
    const Dressing=preload("res://scripts/sets/neighbourhood.gd")
    var intact: Array=[]
    for mesh: MeshInstance3D in world.get_node("StreetLife").find_children("*","MeshInstance3D",true,false):
        if mesh.mesh==Props.intact: intact.append(mesh)
    check(intact.size()==2 and Props.intact.get_surface_count()==5,"two matching intact bowls")
    for i in Props.intact.get_surface_count():
        check(Props.intact.surface_get_name(i) not in Props.REPAIR_LAYERS,"no staples on the unbroken pair")
    for choice in [-1,0,1,-1]:
        world.street_file.decisions={} if choice<0 else {"bowl":choice}
        Dressing.receipts(world)
        var bowl: Node3D=world.get_node("StreetReceipts/BowlState/Enamel")
        check(bowl.global_basis.y.dot(Vector3.UP)*(-1. if choice==0 else 1.)>.999,"only turn over after washing")
        var restored:=0
        for mesh: MeshInstance3D in bowl.find_children("*","MeshInstance3D",true,false):
            if not mesh.mesh is ArrayMesh: continue
            for i in mesh.mesh.get_surface_count():
                if mesh.mesh.surface_get_name(i) in Props.REPAIR_LAYERS: restored+=1
        check(restored==2,"restored chip and staple layers "+str(choice))

func survey() -> void:
    world=W.new()
    world.street_file=R.new()
    get_root().add_child(world)
    cam=Camera3D.new()
    get_root().add_child(cam)
    world.build_zone("street")
    await physics_frame
    await physics_frame
    check_shelf()
    var roof=world.get_node("StreetLife/PostalAwning")
    var under:=Vector3(10.4,1.01,9.22)
    check(not roof.covers(under) and not roof.is_processing(),"rain shade starts rolled")
    roof.toggle()
    roof._process(.2)
    check(roof.amount>0. and roof.amount<1.,"roll in motion")
    roof.toggle()
    roof._process(.55)
    check(roof.amount==0. and not roof.is_processing(),"change direction and rest")
    roof.toggle()
    roof._process(.8)
    check(roof.covers(under) and not roof.covers(under+Vector3.RIGHT*1.28),"under canvas only")
    check(roof.hem.global_position.y-.17>2.39 and roof.hem.global_position.z<9.8,"standing and jump clearance")
    check(focus(Vector3(10.43,1.64,9.44),"bike.loan")=="bike.loan","ledger under canopy")
    check(roof.rain.size()==6 and roof.rain[0].visible,"runoff at both edges")
    roof.toggle()
    roof._process(.8)
    check(not roof.rain[0].visible and not roof.is_processing(),"no drifting runoff")
    check(world.street_file.facts.is_empty(),"rain grants no evidence")
    var quiet:=preload("res://scripts/sets/rain_awning.gd").new()
    quiet.install(world,true)
    quiet.toggle()
    check(quiet.covers(under) and quiet.rain.is_empty() and not quiet.is_processing(),"reduced motion immediate")
    quiet.toggle()
    check(not quiet.covers(under),"reduced motion return")
    quiet.free()
    # A tree shares a single opaque offshoot mesh. Its trunk and collider
    # remain separate so this optimization cannot open a path through a tree.
    var wood:=world.get_node("TownSet").find_children("Branches","MeshInstance3D",true,false)
    check(wood.size()==5,"five original crowns")
    for branch: MeshInstance3D in wood:
        var box:=branch.get_aabb()
        check(branch.mesh.get_surface_count()==1 and box.size.is_finite() and box.size.y>1. and box.size.x>2. and box.size.z>2.,"complete crown with one branch surface")
        check(branch.get_parent().find_children("*","CollisionShape3D",true,false).size()==1,"tree trunk collision")
    var probe:=PhysicsShapeQueryParameters3D.new()
    var capsule:=CapsuleShape3D.new()
    capsule.radius=.32
    capsule.height=1.80
    probe.shape=capsule
    probe.collision_mask=1
    var state:=world.get_world_3d().direct_space_state
    var slots:=0
    var blocked: Array=[]
    for x in range(141):
        for z in range(-40,121):
            probe.transform=Transform3D(Basis(),Vector3(x*.1,1.01,z*.1))
            var open:=state.intersect_shape(probe,1).is_empty()
            if open: slots+=1
            if x>=54 and x<=126 and z>=28 and z<=32 or x>=123 and x<=127 and z>=29 and z<=93 or x>=40 and x<=125 and z>=91 and z<=93:
                if not open: blocked.append(Vector2(x,z))
    print("SURVEY 22701 clear=",slots," path blocked=",blocked.slice(0,10))
    check(blocked.is_empty(),"full capsule pass through both entrances and the south alley")
    for z in [-.021,10.654]:
        for x in [11.725,12.27,12.853,13.29]:
            probe.transform=Transform3D(Basis(),Vector3(x,1.01,z))
            check(not state.intersect_shape(probe,1).is_empty(),"no false passage through end wall %s/%s"%[x,z])
    for safe in C.REST.values():
        probe.transform=Transform3D(Basis(),safe)
        check(state.intersect_shape(probe,1).is_empty(),"return "+str(safe))
    var shots: Dictionary={
        "enter_post":Vector3(5.85,1.64,6.13),"enter_studio":Vector3(5.703,1.64,-.1),
        "raincoat":Vector3(-2.5,1.64,7.87),"bike.wheel":Vector3(-2.5,1.64,7.87),
        "bike.tube":Vector3(-2.5,1.64,7.87),
        "bike.loan":Vector3(10.43,1.64,9.44),"bike.tag":Vector3(12.83,1.64,3.81),
        "bike.order":Vector3(9.27,1.64,3.37),"detail.spin":Vector3(9.16,1.64,2.77),
        "seat.plan":Vector3(10.41,1.64,2.828),"bowl.vessel":Vector3(-2.709,1.64,-27.917),
        "bowl.shift":Vector3(-2.709,1.64,-27.917),"enter_shrine":Vector3(0,1.64,-29.217),
        "detail.awning":Vector3(9.466,1.64,9.37),
        "detail.gutter":Vector3(9.34,1.64,8.46),"detail.eaves":Vector3(0,1.64,-29.42)
    }
    for key in shots:
        var got:=focus(shots[key],key)
        check(got==key,"sight line %s got %s"%[key,got])
    var fittings=world.get_node("StreetLife/RoadsterMarks")
    for observer in [Vector3(-2.25,1.516,8.25),Vector3(-3.35,1.516,9.10),Vector3(-3.94,1.516,7.67),Vector3(-3.94,1.516,8.13),Vector3(-3.03,1.516,6.805)]:
        cam.global_position=observer
        for mark in [["bike.tube",fittings.stamp.global_position],["bike.wheel",fittings.disk.global_position]]:
            cam.look_at(mark[1])
            var got: String=I.choose(cam,world.hotspots,state).get("id","none")
            check(got==mark[0],"aim at mounted %s from %s got %s"%[mark[0],observer,got])
    # Real F3 stop: three pitches on one heading, no strafing or fine aim.
    cam.global_position=Vector3(-2.25,1.5158,8.25)
    for pair in [[0,"raincoat"],[12,"bike.tube"],[24,"bike.wheel"]]:
        var pitch:=deg_to_rad(float(pair[0]))
        cam.look_at(cam.global_position+Vector3(-cos(pitch),-sin(pitch),0))
        var selected: String=I.choose(cam,world.hotspots,state).get("id","none")
        check(selected==pair[1],"pitch %s expected %s, got %s"%[pair[0],pair[1],selected])
    for pair in [["bike.tag",Vector3(10.,1.64,3.98)],["seat.plan",Vector3(12.43,1.64,5.57)],["bike.order",Vector3(7.47,1.64,1.64)],["detail.eaves",Vector3(0,1.64,-26.32)]]:
        check(focus(pair[1],pair[0])!=pair[0],"blocked by wall or wrong side "+str(pair[0]))
    check(G.observation(false,false,false)=="seat.center","front lit")
    check(G.observation(true,false,false)=="seat.right","right lit")
    check(G.observation(false,true,false)=="seat.dark","front dark")
    check(G.observation(true,false,true)=="seat.outside","control")
    check(is_equal_approx(G.ray_x(.75,.5),.25) and is_equal_approx(G.ray_x(.75,1.5),.45),"glass geometry")
    var f:=R.new()
    f.add("bike.tag")
    var task:=A.lead("bike",f)
    paths=Paths.new(state)
    var leg:=paths.via(task,C.REAR)
    check(leg.has("at") and leg.at.z>8. and leg.at.x>11.,"follows south passage")
    directions(probe,state)
    for zone in ["shop","ferry","radio","school","studio"]:
        world.build_zone(zone)
        await physics_frame
        await physics_frame
        var indoor:={
            "bowl.slip":Vector3(-.36,1.64,.247),"ledger":Vector3(-1.43,1.64,.247),
            "seat.letter":Vector3(2.46,1.64,3.63),"seat.stub":Vector3(-2.48,1.64,3.76),
            "seat.shift":Vector3(-4.013,1.64,-.24),"seat.glass":Vector3(4.42,1.64,-.74),
            "detail.notches":Vector3(-2.74,1.18,1.7),"detail.mug":Vector3(1.72,1.64,-3.06),
            "detail.frame":Vector3(2.977,1.64,2.373)
        }
        for key in indoor:
            if key=="ledger" and zone!="shop" or key!="ledger" and C.SPOTS[key][0]!=zone: continue
            var got:=focus(indoor[key],key)
            check(got==key,"room %s got %s"%[key,got])
    print("V60_PASSAGE tests=",tests," failed=",failed)
    quit(1 if failed else 0)

func directions(probe: PhysicsShapeQueryParameters3D, state: PhysicsDirectSpaceState3D) -> void:
    var gates: Array=[C.FRONT,C.REAR,C.TURN,C.SOUTH,Vector3(9.58,1.01,3.),Vector3(0,1.01,18),Vector3(-3.4,1.01,4),Vector3(6.094,1.01,6.16),Vector3(3.4,1.01,-8),Vector3(.1,1.01,-28.8)]
    var goals: Array=["seat.plan","bike.order","bike.loan","bike.tag","bike.tube","bike.wheel","bowl.vessel","bowl.shift","shop","school","radio","ferry","studio","post","board","workshop","lane","phone"]
    for key in goals:
        var goal: Vector3=C.SPOTS[key][1] if C.SPOTS.has(key) else C.PLACES[key][1]
        var todo:={"at":goal,"name":key,"zone":"street"}
        var missed:=[]
        for begin: Vector3 in gates:
            var p:=begin
            var valid:=false
            for j in 380:
                var hop:=paths.via(todo,p)
                if not hop.has("at"): break
                var target: Vector3=hop.at
                var spot:=Vector3(goal.x,p.y,goal.z)
                if target==goal and p.distance_to(spot)<1.53:
                    valid=true
                    break
                p=p.move_toward(Vector3(target.x,p.y,target.z),.182)
                probe.transform=Transform3D(Basis(),p)
                if not state.intersect_shape(probe,1).is_empty(): break
            if not valid: missed.append("%s>%s"%[Vector2(begin.x,begin.z).snappedf(.1),Vector2(p.x,p.z).snappedf(.1)])
        check(missed.is_empty(),"H "+key+" "+str(missed))
    print("H_PATHS ",gates.size()*goals.size())
