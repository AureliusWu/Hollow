extends RefCounted
const GLASS = preload("res://assets/shaders/rain_glass.gdshader")
const STREET = preload("res://assets/paintings/monsoon.png")
const HILLS = preload("res://assets/surfaces/horizon.png")

static func pane(root: Node3D, at: Vector3, extent: Vector2, spin: float, night: bool, still: bool, framing: float, river := false) -> MeshInstance3D:
    var node := MeshInstance3D.new()
    node.name = "RainGlass"
    var mesh := QuadMesh.new()
    mesh.size = extent
    node.mesh = mesh
    node.position = at
    node.rotation.y = spin
    node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    var glass := ShaderMaterial.new()
    glass.shader = GLASS
    glass.set_shader_parameter("shape", extent)
    glass.set_shader_parameter("exterior", HILLS if river else STREET)
    glass.set_shader_parameter("center", framing)
    glass.set_shader_parameter("night", night)
    glass.set_shader_parameter("still", still)
    glass.set_shader_parameter("offset", at.x + at.z + 17.0 * framing)
    node.material_override = glass
    root.add_child(node)
    return node
