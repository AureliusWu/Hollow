extends Node3D
## Lightweight procedural witness performance. No skeletal rig or recorded voice.
var speaking: bool = false
var elapsed: float = 0.0
var initial_rotation: float = 0.0

func _ready() -> void:
    initial_rotation = rotation.y

func _process(delta: float) -> void:
    elapsed += delta
    var head: Node3D = get_node_or_null("HeadPivot") as Node3D
    if head != null:
        head.rotation.y = sin(elapsed * (2.3 if speaking else 0.6)) * (0.10 if speaking else 0.025)
        head.rotation.x = sin(elapsed * (3.0 if speaking else 0.8)) * (0.045 if speaking else 0.012)
        var eyes := head.get_node_or_null("Eyes") as Node3D
        var lip := head.get_node_or_null("Lip") as Node3D
        if eyes != null:
            var phase := fmod(elapsed + (0.53 if speaking else 0.0), 4.14)
            eyes.scale.y = 1.0 - 0.94 * exp(-pow((phase-3.38)*21.0,2.0))
        if lip != null:
            lip.position.y = 0.068 - (0.005 * absf(sin(elapsed*13.4)) if speaking else 0.0)
    var hands: Node3D = get_node_or_null("HandsPivot") as Node3D
    if hands != null:
        hands.rotation.x = sin(elapsed * (2.6 if speaking else 1.2)) * (0.065 if speaking else 0.019)
    var yaw: float = initial_rotation + sin(elapsed * 0.4) * 0.012
    var camera: Camera3D = get_viewport().get_camera_3d()
    if speaking and camera != null:
        var toward: Vector3 = camera.global_position - global_position
        yaw = atan2(toward.x, toward.z)
    rotation.y = lerp_angle(rotation.y, yaw, minf(1.0, delta * 5.0))
