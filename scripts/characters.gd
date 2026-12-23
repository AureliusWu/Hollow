extends RefCounted
## Meter-scale, clothed witnesses. The same mesh, rig and collision body stay in
## the room while the player walks, opens a topic, takes notes and walks away.
const Cast = preload("res://scripts/people/palette.gd")
const Motion = preload("res://scripts/witness_motion.gd")
const P = preload("res://scripts/sets/prop.gd")
const ACTOR_LAYER := 16

static func build(scene: Node3D, person: String, origin: Vector3) -> Node3D:
    var keeper := person == "npc_shop"
    var root: Node3D = Cast.create(keeper)
    root.name = "Witness_" + person
    root.get_node("Head").name = "HeadPivot"
    root.get_node("Breath").name = "HandsPivot"
    root.set_script(Motion)
    root.set("keeper",keeper)
    root.set("reduced",bool(scene.get("reduced")))
    root.position = origin
    root.rotation.y = 0.34 if keeper else -0.27
    for mesh: MeshInstance3D in root.find_children("*","MeshInstance3D",true,false):
        mesh.layers = 1 | ACTOR_LAYER
    var body := StaticBody3D.new()
    body.name = "Body"
    body.collision_layer = 1
    body.collision_mask = 0
    var collider := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.36
    capsule.height = 1.64 if keeper else 1.76
    collider.name = "CollisionShape3D"
    collider.shape = capsule
    collider.position = Vector3(0,capsule.height*.5+.013,0)
    body.add_child(collider)
    root.add_child(body)
    scene.add_child(root)
    # Bounce from a desk lamp and the wet window. Lights stay in world space
    # when a witness turns, preserving the same key across the conversation.
    var glow := P.light(scene,origin+Vector3(-0.92,1.99,0.82),Color("ffcb94"),1.48,2.65)
    glow.light_cull_mask = ACTOR_LAYER
    glow.light_specular = .55
    var rim := P.light(scene,origin+Vector3(0.83,2.13,-0.72),Color("8abcd1"),1.84,2.55)
    rim.light_cull_mask = ACTOR_LAYER
    return root
