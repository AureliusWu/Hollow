extends RefCounted
## Shallow parallax behind physically modelled frames. No rooms or targets
## are hidden in this decoration. The last floor goes dark after playback.
const P = preload("res://scripts/sets/prop.gd")
const GLASS = preload("res://assets/shaders/sash.gdshader")
const SKY = preload("res://assets/surfaces/horizon.png")

static func glass(parent: Node3D, at: Vector3, extent: Vector2, yaw: float,
        light: bool, night: bool, variant: float) -> MeshInstance3D:
    var mesh := QuadMesh.new()
    mesh.size = extent
    var mat := ShaderMaterial.new()
    mat.shader = GLASS
    mat.set_shader_parameter("lit",light)
    mat.set_shader_parameter("night",night)
    mat.set_shader_parameter("seed",variant)
    mat.set_shader_parameter("sky",SKY)
    var pane := P.obj(parent,at,mesh,Color.WHITE,"")
    pane.name = "Sash"
    pane.rotation.y = yaw
    pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    pane.material_override = mat
    return pane
