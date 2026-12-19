extends RefCounted
## Two original, articulated town witnesses. Local forward points along +Z.
const P = preload("res://scripts/sets/prop.gd")
const Face = preload("res://scripts/sets/portrait.gd")
const CLOTH := Color("e2c79c")
const INK := Color("222826")
const SEAM := Color("8a6a4c")

static func build(scene: Node3D, person: String, origin: Vector3) -> Node3D:
    var root := Node3D.new()
    root.name = "Witness_" + person
    root.set_script(preload("res://scripts/witness_motion.gd"))
    root.position = origin
    scene.add_child(root)
    var keeper := person == "npc_shop"
    var coat := Color("466758") if keeper else Color("485961")
    var skin := Color("d19a74") if keeper else Color("c08965")
    _trousers(root,keeper)
    Face.loft(root,Vector3.ZERO,[[0.785,0.224,0.157,0.006],[0.806,0.228,0.162,0],
        [0.912,0.212,0.151,0],[1.015,0.197,0.147,0.001],[1.126,0.210,0.158,0.009],
        [1.218,0.220,0.164,0.012],[1.310,0.219,0.147,0.006],[1.369,0.229,0.128,0],
        [1.405,0.175,0.108,-0.001],[1.444,0.097,0.098,0]],coat,30,false,0.049)
    P.cylinder(root,Vector3(0,1.457,0),0.077,0.188,skin,"bakelite",0.065)
    P.cylinder(root,Vector3(0,1.392,0),0.126,0.068,CLOTH,"fabric",0.091)
    P.cylinder(root,Vector3(0,1.418,-0.002),0.106,0.047,coat,"fabric",0.090)
    for side in [-1.0,1.0]:
        var collar := P.box(root,Vector3(0.071*side,1.357,0.126),Vector3(0.088,0.123,0.016),coat.lightened(0.11),"fabric")
        collar.rotation = Vector3(-0.37,side*0.24,side*0.47)
    var hands := P.group(root,"HandsPivot",Vector3(0,1.096,0.033))
    for s in [-1.0,1.0]:
        _arm(root,hands,s,keeper,coat,skin)
    if keeper:
        _apron(root)
    else:
        _uniform(root,hands)
    Face.make(root,keeper,skin)
    var body := StaticBody3D.new()
    body.name = "Body"
    body.collision_layer = 1
    body.collision_mask = 0
    var collider := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.36
    capsule.height = 1.82
    collider.shape = capsule
    collider.position = Vector3(0,0.92,0)
    body.add_child(collider)
    root.add_child(body)
    return root

static func _trousers(root: Node3D, keeper: bool) -> void:
    var tint := Color("3e3633") if keeper else Color("303945")
    for s in [-1.0,1.0]:
        var leg := P.group(root,"",Vector3(0.115*s,0,-0.030*s),s*0.087)
        Face.loft(leg,Vector3.ZERO,[[0.092,0.088,0.086,0],[0.119,0.093,0.087,0.006],
            [0.145,0.088,0.079,0.0],[0.193,0.085,0.082,0.007],[0.292,0.087,0.089,0.008],
            [0.403,0.082,0.086,0.024],[0.427,0.083,0.084,0.016],[0.447,0.087,0.085,0.014],
            [0.604,0.097,0.120,0.018],[0.825,0.114,0.142,0.006],[0.88,0.111,0.125,0]],
            tint,22,false,0.087)
        var shoe := P.group(leg,"",Vector3(0,0,0.022),s*0.11)
        Face.loft(shoe,Vector3.ZERO,[[0.008,0.079,0.143,0.041],[0.027,0.082,0.148,0.041],
            [0.057,0.08,0.141,0.042],[0.076,0.073,0.120,0.026],[0.105,0.067,0.080,0.0],
            [0.135,0.063,0.069,0]],Color("211f1b"))
        P.globe(shoe,Vector3(0,0.019,0.047),Vector3(0.17,0.041,0.308),INK)
        if not keeper:
            for i in 3:
                P.line(shoe,Vector3(-0.035,0.084-i*0.005,0.064+i*0.018),Vector3(0.035,0.084-i*0.005,0.064+i*0.018),0.003,Color("68594c"))

static func _arm(root: Node3D, hands: Node3D, s: float, keeper: bool, coat: Color, skin: Color) -> void:
    var shoulder := Vector3(0.212*s,1.318,0.006)
    var elbow := Vector3(0.255*s,1.096,0.032)
    var start := elbow - hands.position
    var relaxed := keeper and s < 0
    var wrist := Vector3(0.257*s,-0.266,0.085) if relaxed else Vector3(0.13*s,-0.133 if keeper else -0.052,0.211)
    P.globe(root,shoulder,Vector3(0.161,0.178,0.194),coat,"fabric")
    P.line(root,shoulder+Vector3(-s*0.066,0.012,0),shoulder+Vector3(s*0.019,0.008,0),0.089,coat,"fabric",0.074,18)
    P.line(root,shoulder,elbow,0.085,coat,"fabric",0.071,20)
    P.globe(hands,start,Vector3(0.144,0.156,0.144),coat,"fabric")
    var cuff := start.lerp(wrist,0.67 if keeper else 0.89)
    P.line(hands,start,cuff,0.075,coat,"fabric",0.061,20)
    P.line(hands,cuff,wrist,0.052,skin,"bakelite",0.034,16)
    P.line(hands,start.lerp(cuff,0.78),cuff,0.071,coat.lightened(0.10),"fabric",0.068,20)
    var palm := P.group(hands,"",wrist)
    if not relaxed:
        palm.rotation.z = -s * (0.52 if keeper else 1.36)
        palm.rotation.x = -0.34
    P.globe(palm,Vector3(0,-0.035,0.005),Vector3(0.076,0.101,0.057),skin)
    for n in 4:
        var x := (n-1.5)*0.016
        var end := Vector3(x,-0.135+absf(n-1.4)*0.015,0.006)
        P.line(palm,Vector3(x,-0.047,0.01),end,0.011,skin,"bakelite",0.008)
        P.globe(palm,end,Vector3.ONE*0.017,skin,"bakelite",10)
    P.line(palm,Vector3(-0.02*s,-0.025,0.015),Vector3(-0.046*s,-0.078,0.024),0.016,skin,"bakelite",0.012)

static func _apron(root: Node3D) -> void:
    var bib := P.group(root,"Apron",Vector3(0,1.0,0))
    for s in [-1.0,1.0]:
        P.line(bib,Vector3(s*0.105,0.398,0.107),Vector3(s*0.126,0.234,0.166),0.021,CLOTH,"fabric",0.020,10)
    var body := P.box(bib,Vector3(0,0.133,0.176),Vector3(0.29,0.305,0.023),CLOTH,"fabric")
    body.rotation.x = 0.046
    P.box(bib,Vector3(0,0.277,0.200),Vector3(0.294,0.018,0.009),SEAM,"fabric")
    Face.loft(bib,Vector3.ZERO,[[-0.389,0.243,0.189,0.021],[-0.369,0.245,0.19,0.021],
        [-0.182,0.237,0.168,0.014],[-0.069,0.225,0.161,0.017],[0.019,0.210,0.153,0.013]],CLOTH,36,false,0.063)
    P.box(bib,Vector3(0,-0.106,0.19),Vector3(0.265,0.133,0.013),Color("bc9d71"),"fabric")
    P.box(bib,Vector3(0,-0.044,0.201),Vector3(0.275,0.014,0.008),SEAM,"fabric")
    P.text(bib,Vector3(0,0.199,0.198),"吉  祥",0.049,Color("8c4534"))
    for s in [-1.0,1.0]:
        P.line(bib,Vector3(0.213*s,0.011,0.0),Vector3(0.126*s,0.011,0.176),0.016,CLOTH,"fabric")
        P.line(bib,Vector3(0.130*s,0.033,0.192),Vector3(0.130*s,0.269,0.198),0.005,SEAM,"fabric")
    P.box(bib,Vector3(-0.056,-0.002,0.188),Vector3(0.094,0.090,0.011),Color("94aba8"),"paper").rotation.z = 0.16

static func _uniform(root: Node3D, hands: Node3D) -> void:
    var tie := Color("6d352e")
    P.box(root,Vector3(0,1.23,0.188),Vector3(0.055,0.25,0.02),tie,"fabric").rotation.x = -0.036
    P.box(root,Vector3(0,1.353,0.155),Vector3(0.043,0.040,0.037),tie,"fabric").rotation.z = PI/4
    for s in [-1.0,1.0]:
        P.box(root,Vector3(0.101*s,1.213,0.158),Vector3(0.113,0.099,0.016),Color("46525a"),"fabric").rotation.y = s*0.32
        P.box(root,Vector3(0.101*s,1.253,0.168),Vector3(0.118,0.032,0.018),Color("758080"),"fabric").rotation.y = s*0.32
        P.box(root,Vector3(0.20*s,1.396,0.021),Vector3(0.105,0.025,0.083),Color("2f3b42"),"fabric").rotation.z = -s*0.18
    P.box(root,Vector3(-0.115,1.292,0.167),Vector3(0.104,0.042,0.011),CLOTH,"bakelite").rotation.y = -0.28
    P.text(root,Vector3(-0.115,1.292,0.176),"值 班",0.021,INK,-0.28)
    var clipboard := P.group(hands,"DutyBook",Vector3(0,0.034,0.18))
    clipboard.rotation.x = -0.37
    P.box(clipboard,Vector3.ZERO,Vector3(0.245,0.207,0.031),Color("71442e"))
    P.box(clipboard,Vector3(0,0,0.018),Vector3(0.22,0.168,0.009),Color("9e8763"),"paper")
    P.text(clipboard,Vector3(0,0.038,0.026),"值 班 簿",0.036,INK)
    for i in 3:
        P.box(clipboard,Vector3(0,-0.015-i*0.017,0.027),Vector3(0.174,0.002,0.002),INK)
    P.box(clipboard,Vector3(0,0.095,0.023),Vector3(0.069,0.036,0.02),P.STEEL,"steel")
