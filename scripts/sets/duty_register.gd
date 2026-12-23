extends RefCounted
## Reading station within the 2003 broadcast console. Keep its original query volume.
const P = preload("res://scripts/sets/prop.gd")
const FORM = preload("res://assets/atelier/hs_radio_register_form.webp")

static func build(parent: Node3D, at: Vector3) -> void:
    var root := P.group(parent, "DutyRegister", at)
    var slant := P.group(root, "ReadingBoard", Vector3(0, .051, -.295))
    slant.rotation.x = .38
    for x in [-.30, .30]:
        P.line(root, Vector3(x,-.056,-.44), Vector3(x,.108,-.44), .019, Color("544532"), "wood", -.1, 10)
    P.box(slant, Vector3.ZERO, Vector3(.86,.035,.470), Color("41544a"), "wood")
    P.box(slant, Vector3(.001,.024,.008), Vector3(.803,.017,.420), Color("a29b7d"), "paper")
    var printed := QuadMesh.new()
    printed.size = Vector2(.797,.408)
    var surface := P.obj(slant, Vector3(0,.034,.008), printed, Color.WHITE, "")
    surface.name = "PrintedRegister"
    surface.rotation.x = -PI/2
    var mat := StandardMaterial3D.new()
    mat.roughness = 1.0
    mat.metallic_specular = .035
    # Aged uncoated stock absorbs the practical lamp; never alter room exposure to fix one page.
    mat.albedo_color = Color("858784")
    mat.albedo_texture = FORM
    mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
    surface.material_override = mat
    P.box(slant, Vector3(0,.043,-.197), Vector3(.21,.011,.042), Color("8b7651"), "brass")
    P.line(slant, Vector3(-.086,.054,-.207), Vector3(.086,.054,-.207), .010, Color("beab76"), "brass", -.1, 12)
    # Name plate is attached to the desk edge, not to the paper, so it also reads from the doorway.
    var face := P.group(root, "DeskNameplate", Vector3(0,-.143,-.058))
    P.box(face, Vector3.ZERO, Vector3(.76,.174,.017), Color("26463b"), "enamel")
    P.text(face, Vector3(0,.001,.0105), "值班日志", .123, Color("f0e6c6"), 0.0, false)
    for x in [-.349,.349]:
        P.line(face, Vector3(x,0,.008), Vector3(x,0,.013), .011, Color("a39372"), "brass", -.1, 8)
