extends Node3D
## Procedural eye contact and jaw motion. Phrases settle into listening at the
## end of a line. There is no frame-by-frame prerecorded facial performance.
var speaking := false
var keeper := false
var reduced := false
var initial_rotation := 0.0
var elapsed := 0.0
var voice_left := 0.0
var phrase_time := 0.0
var blink_delay := 2.1
var emotion := 0.0
var head_rest: Vector3
var head: Node3D
var chest: Node3D
var face: MeshInstance3D
var eyes: Array[Node3D]=[]
var blink_key := -1
var jaw_key := -1
var brow_key := -1

func _ready() -> void:
    initial_rotation = rotation.y
    head = get_node("HeadPivot")
    chest = get_node("HandsPivot")
    head_rest = head.position
    face = head.get_node("Visage")
    eyes.assign([head.get_node("EyeR"),head.get_node("EyeL")])
    blink_key = face.find_blend_shape_by_name("Blink")
    jaw_key = face.find_blend_shape_by_name("Speak")
    brow_key = face.find_blend_shape_by_name("Doubt")
    blink_delay = 3.18 if keeper else 2.72

func focus_height() -> float:
    return 1.486 if keeper else 1.594

func respond(text: String) -> void:
    phrase_time = 0.0
    voice_left = clampf(text.length() * .066,1.1,5.6)
    emotion = .78 if ("？" in text or "没" in text or "不" in text) else .34

func _process(delta: float) -> void:
    elapsed += delta
    var camera := get_viewport().get_camera_3d()
    var yaw := initial_rotation
    var target_pitch := 0.0
    var follow := 0.0
    if camera != null:
        var towards := camera.global_position - global_position
        var planar := Vector2(towards.x,towards.z).length()
        var target_yaw := atan2(towards.x,towards.z)
        var angle := angle_difference(initial_rotation,target_yaw)
        if speaking:
            yaw = target_yaw + (.095 if keeper else -.116)
        elif planar < 3.3 and absf(angle)<1.45:
            yaw += angle*.28
        var look := angle_difference(rotation.y,target_yaw)
        if speaking or (planar<3.45 and absf(look)<1.42):
            follow = clampf(look,-.51,.51)
            target_pitch = clampf(-atan2(towards.y-focus_height(),maxf(.25,planar)),-.18,.18)
    var speed := 1.0 if reduced else 1.0-exp(-delta*(10.5 if speaking else 3.1))
    rotation.y = lerp_angle(rotation.y,yaw,speed)
    if not speaking:
        voice_left = 0.
    phrase_time += delta
    voice_left = maxf(0.,voice_left-delta)
    var still := 0.0 if reduced else 1.0
    var talking := smoothstep(0.,.30,voice_left)*smoothstep(.11,.33,phrase_time)
    var breath := sin(elapsed*1.68 + (1.4 if keeper else 0.))*still
    var shift := sin(elapsed*.96)*still
    # A quick glance toward the counter / machine, then meet the player's eyes.
    var glance := (smoothstep(.42,.83,phrase_time)-smoothstep(1.03,1.51,phrase_time))*still*talking
    var aside := (.18 if keeper else -.16)*glance
    var gaze := -0.028 if keeper else 0.031
    var nod := talking*.043*sin(phrase_time*3.55)*still
    head.rotation.y = lerp_angle(head.rotation.y,follow*.74+shift*.035+aside*.62,speed)
    head.rotation.x = lerpf(head.rotation.x,target_pitch*.82+.017+nod+.014*breath,speed)
    head.rotation.z = lerpf(head.rotation.z,gaze*(.75+talking*.41)+.015*shift,speed)
    chest.rotation.x = .008*breath+talking*.015*still
    chest.rotation.z = .008*shift
    head.position = head_rest+Vector3(-chest.rotation.z*.55,breath*.0014,chest.rotation.x*.57)
    for index in eyes.size():
        var inward := (.044 if index==0 else -.044)
        eyes[index].rotation = Vector3(target_pitch*.18+.023+.023*shift,clampf(follow*.25+aside,-.23,.23)+inward,0)
    blink_delay -= delta
    if blink_delay < -.18:
        blink_delay = 2.25 + 2.12*absf(sin(elapsed*2.12))
    var blink := exp(-pow(blink_delay*21.,2.))
    face.set_blend_shape_value(blink_key,lerpf(.106 if keeper else .166,1.,blink))
    var articulation := (.21+.43*absf(sin(12.*phrase_time))+.17*sin(17.7*phrase_time))*smoothstep(-.98,-.46,sin(5.22*phrase_time))
    face.set_blend_shape_value(jaw_key,articulation*talking)
    face.set_blend_shape_value(brow_key,emotion*talking+(.07+.05*shift if speaking else .02))
