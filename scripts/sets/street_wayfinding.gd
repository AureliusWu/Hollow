extends RefCounted
## Ordinary enamel locality plates tied to already solid poles (not evidence or new doors).
const P = preload("res://scripts/sets/prop.gd")
const GREEN := Color("25453f")
const WHITE := Color("e4d9b3")
const INK := Color("3d5246")
static func install(street: Node3D) -> void:
    var boards := P.group(street,"StreetAddressPlates",Vector3.ZERO)
    preload("res://scripts/sets/return_bottle_slip.gd").mount(street)
    # Approach from the south, facing north (negative Z). The notice board is up the left.
    _plate(boards,"SouthLamp",Vector3(-4.38,2.11,15.912),0.0,
        "怀声旧街", "北行  ·  左侧告示栏","镇口段")
    # Existing relay/utility pole at x=4.9,z=1. When facing east into the lane,
    # the studio is to the camera's LEFT (-Z), the post office to the RIGHT (+Z).
    _plate(boards,"EastLane",Vector3(4.764,2.12,1.0),-PI/2,
        "旧街东巷", "左  照相馆    邮政所  右","支巷口")

static func _plate(parent:Node3D,id:String,at:Vector3,angle:float,street:String,route:String,district:String)->void:
    var sheet := P.group(parent,id,at,angle)
    # Stand-off brackets and a returned lower edge; the dark margin follows physical enamel.
    P.box(sheet,Vector3(0,.13,-.037),Vector3(.17,.06,.085),INK,"steel")
    P.box(sheet,Vector3(0,-.12,-.037),Vector3(.17,.06,.085),INK,"steel")
    P.box(sheet,Vector3.ZERO,Vector3(1.16,.58,.040),GREEN,"steel")
    for side in [-1.0,1.0]:
        P.box(sheet,Vector3(0,.265*side,.023),Vector3(1.10,.008,.005),WHITE,"steel")
        P.box(sheet,Vector3(.55*side,0,.023),Vector3(.009,.531,.005),WHITE,"steel")
        for y in [-.218,.218]:
            P.box(sheet,Vector3(.509*side,y,.026),Vector3(.018,.018,.006),INK,"steel")
    P.box(sheet,Vector3(0,-.051,.024),Vector3(1.02,.009,.006),WHITE,"steel")
    P.text(sheet,Vector3(-.12,.105,.030),street,.113,WHITE,0,false)
    P.text(sheet,Vector3(.36,.11,.031),district,.052,WHITE,0,false)
    P.text(sheet,Vector3(0,-.158,.030),route,.065,WHITE,0,false)
