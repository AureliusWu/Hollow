extends RefCounted
## A small visibility graph for the street. Edges are capsule sweeps against
## the actual world. The final metres point at the object once a clear
## approach and line of sight are available. No teleport or player steering.
const C=preload("res://scripts/side_cases/catalog.gd")
const Gates:=[
    [C.SOUTH,"沿后巷向南"],[C.REAR,"修理铺后门"],[C.FRONT,"修理铺前门"],[C.TURN,"校墙边的巷口"],
    [Vector3(10.52,1.01,9.22),"邮政所南墙"],[Vector3(12.53,1.01,4.37),"取件夹边"],
    [Vector3(10.58,1.01,3.0),"修车铺过道"],[Vector3(9.27,1.01,3.0),"工作台前"],
    [Vector3(2.17,1.01,2.98),"修理铺对街"],[Vector3(2.17,1.01,9.22),"校墙转角"],
    [Vector3(2.17,1.01,6.16),"邮政所路口"],[Vector3(2.17,1.01,-.2),"照相馆路口"],
    [Vector3(6.094,1.01,6.16),"邮政所门前"],[Vector3(6.12,1.01,-.2),"照相馆门前"],
    [Vector3(1.35,1.01,14.),"小学门口"],[Vector3(1.85,1.01,16.4),"电话亭外"],
    [Vector3(-1.85,1.01,12.96),"告示栏前"],[Vector3(-2.08,1.01,7.82),"小卖部檐下"],
    [Vector3(-2.08,1.01,4.),"小卖部门前"],[Vector3(-2.2,1.01,-6.),"去西埠的路口"],
    [Vector3(2.2,1.01,-8.),"广播站路口"],[Vector3(0,1.01,-15.),"沿街往祠门走"],
    [Vector3(0,1.01,-25.8),"祠前石阶"],[Vector3(-2.29,1.01,-27.9),"祠前木架"],
    [Vector3(0,1.01,-28.81),"祠门口"],[Vector3(3.6,1.01,9.22),"巷口外"],
    [Vector3(0,1.01,1.1),"旧街中段"],[Vector3(0,1.01,10.6),"旧街南段"]
]
var space: PhysicsDirectSpaceState3D
var probe:=PhysicsShapeQueryParameters3D.new()
var graph:=AStar3D.new()
var previous:=Vector3.INF
var last_origin:=Vector3.INF
var routed:={}
var cache:={}
var source:=Gates.size()
var target:=source+1
var edges:=0

func _init(physics: PhysicsDirectSpaceState3D, omit: Array[RID]=[]) -> void:
    space=physics
    var capsule:=CapsuleShape3D.new()
    capsule.radius=.352
    capsule.height=1.8
    probe.shape=capsule
    probe.collision_mask=1
    probe.exclude=omit
    probe.margin=.006
    graph.reserve_space(target+1)
    for i in source:
        var a: Vector3=Gates[i][0]
        graph.add_point(i,a)
        for j in i:
            var b: Vector3=Gates[j][0]
            if a.distance_squared_to(b)>14.*14.: continue
            if clear(a,b):
                graph.connect_points(i,j)
                edges+=1

func clear(a: Vector3,b: Vector3) -> bool:
    if a.is_equal_approx(b): return true
    probe.transform=Transform3D(Basis.IDENTITY,a)
    probe.motion=b-a
    var result:=space.cast_motion(probe)
    return result.size()>=2 and result[0]>=.9999

func _approach(from: Vector3, goal: Vector3) -> bool:
    var delta:=goal-from
    delta.y=0.
    var stop:=from+delta.normalized()*maxf(0.,delta.length()-1.39)
    if not clear(from,stop): return false
    var eye:=stop+Vector3.UP*.51
    var query:=PhysicsRayQueryParameters3D.create(eye,goal,1,probe.exclude)
    var hit:=space.intersect_ray(query)
    return hit.is_empty() or goal.distance_to(hit.position)<.14

func _attach_target(goal: Vector3) -> void:
    if graph.has_point(target): graph.remove_point(target)
    graph.add_point(target,goal)
    for i in source:
        var node: Vector3=Gates[i][0]
        if _approach(node,goal): graph.connect_points(i,target,false)
    previous=goal

func via(task: Dictionary, at: Vector3) -> Dictionary:
    if task.get("zone","")!="street" or not task.has("at"): return task
    var origin:=Vector3(at.x,1.01,at.z)
    var goal: Vector3=task.at
    if origin.distance_squared_to(last_origin)<.14*.14 and task==cache:
        if not routed.has("at") or origin.distance_to(routed.at)>.30: return routed
    last_origin=origin
    cache=task.duplicate()
    routed=task.duplicate()
    if _approach(origin,goal): return routed
    if graph.has_point(source): graph.remove_point(source)
    if previous!=goal: _attach_target(goal)
    graph.add_point(source,origin)
    for i in source:
        var node: Vector3=Gates[i][0]
        if origin.distance_squared_to(node)>16.*16.: continue
        if clear(origin,node): graph.connect_points(source,i,false)
    var path:=graph.get_id_path(source,target)
    if path.size()<3:
        # Off-path, e.g. the player jumped onto the back of a seat. Avoid
        # drawing an impossible arrow. Recompute when back on the paving.
        routed={"zone":"","name":"回到旧街的石板路"}
        return routed
    for i in range(path.size()-2,0,-1):
        var k:=path[i]
        var gate: Vector3=Gates[k][0]
        if i>1 and not clear(origin,gate): continue
        routed.at=gate
        routed.name=Gates[k][1]
        if k==0 and goal.z<7.75: routed.name="邮政所背墙转角"
        if k==21 and goal.z>origin.z: routed.name="沿街往镇口走"
        return routed
    return routed
