extends Node3D
## Install on the actual bicycle's axes, outside the parked exterior and
## static batching. Reading the hub and uncovering the tube are independent.
const C = preload("res://scripts/side_cases/catalog.gd")
const P = preload("res://scripts/sets/prop.gd")
const S = preload("res://scripts/sets/street_props.gd")
const Fabric = preload("res://scripts/sets/period_props.gd")
var band: Node3D
var stamp: Label3D
var disk: Node3D
var numbers: Label3D

func fit(parent: Node3D, world) -> void:
    name="RoadsterMarks"
    parent.add_child(self)
    var bike: Node3D=world.get_node("TownSet/Roadster")
    transform=bike.get_parent().transform*bike.transform
    # Follow the sloping top tube between the seatpost and the head tube.
    var rail:=S.top_tube(self,Vector3(.102,.812,.002))
    rail.rotation.z=atan2(.05,.744)
    stamp=rail.get_node("Stamp")
    band=P.group(rail,"Wrapping",Vector3.ZERO)
    var canvas:=Fabric.textile(Color("edce97"))
    var trim:=Fabric.textile(Color("c9a16b"))
    var binding:=P.cylinder(band,Vector3.ZERO,.045,.242,S.CHALK,"")
    binding.rotation.z=PI/2.
    binding.material_override=canvas
    for i in 6:
        var seam:=P.cylinder(band,Vector3((i-2.5)*.039,0,0),.0465,.009,S.CHALK,"")
        seam.rotation.z=PI/2.+.209
        seam.material_override=trim
    var tail:=P.box(band,Vector3(-.092,-.032,.044),Vector3(.032,.089,.006),S.CHALK,"")
    tail.rotation.z=-.291
    tail.material_override=canvas
    _front_axle()
    update_marks(world)

func _front_axle() -> void:
    var fork:=P.group(self,"FrontAxle",Vector3(.6,.356,0))
    disk=P.group(fork,"BrassPlate",Vector3(0,0,.063))
    P.box(disk,Vector3(0,.087,0),Vector3(.133,.045,.009),P.BRASS,"brass")
    numbers=P.text(disk,Vector3(0,.087,.006),"邮 07",.029,S.INK,0,false)
    for side in [-1.,1.]:
        P.cylinder(disk,Vector3(side*.058,.087,.006),.005,.005,S.IRON,"steel").rotation.x=PI/2.
        var x: float=side*.078
        P.line(fork,Vector3(x,-.02,.088),Vector3(x*.63,.163,.069),.013,S.ENAMEL)
        P.line(fork,Vector3(x,.076,.099),Vector3(x,.119,.099),.007,S.CHALK)
        var guard:=P.box(fork,Vector3(side*.051,-.059,.081),Vector3(.117,.077,.016),S.IRON,"steel")
        guard.rotation.z=side*.72
    P.cylinder(fork,Vector3(0,0,.071),.052,.053,S.ENAMEL,"steel").rotation.x=PI/2.
    P.cylinder(fork,Vector3(0,0,.103),.024,.024,P.BRASS,"brass",-1,6).rotation.x=PI/2.

func update_marks(world) -> void:
    var facts: Dictionary=world.street_file.facts
    stamp.visible="bike.frame" in facts
    band.visible=not stamp.visible
    numbers.visible="bike.rim" in facts
    disk.rotation.z=0. if numbers.visible else -3.*TAU/8.
    for h in world.hotspots:
        if h.id=="bike.tube": h.name="复看车架烙号" if stamp.visible else C.SPOTS[h.id][2]
        if h.id=="bike.wheel": h.name="复看前轮冲印" if numbers.visible else C.SPOTS[h.id][2]
