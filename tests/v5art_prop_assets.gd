extends SceneTree
## Resource/real-node test only; does not establish GPU frame rate or visual approval.
const Finish = preload("res://scripts/radio_finishes.gd")
const Rig = preload("res://scripts/sets/line_hardware.gd")
const Interior = preload("res://scripts/sets/interiors.gd")
var lost := 0

func check(condition: bool, tag: String) -> void:
    if not condition:
        print("FAIL " + tag)
        lost += 1

func _initialize() -> void:
    for kind in ["paper", "steel", "bakelite", "sign_enamel"]:
        var texture := "hs_" + ("enamel" if kind == "sign_enamel" else str(kind)) + "_albedo.webp"
        var mat := Finish.get_finish(kind, Color("eedfc3"))
        check(mat.albedo_texture != null and mat.albedo_texture.resource_path.ends_with(texture), "binding "+kind)
        check(mat.albedo_texture != null and mat.albedo_texture.get_width() == 512, "resolution "+kind)
        check(mat.texture_repeat and mat.texture_filter == BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC, "sampling "+kind)
    var root_node := Node3D.new()
    get_root().add_child(root_node)
    var shell := Rig.enamel(root_node,Vector3.ZERO,Vector3(.359,.191,.079),Color("245655"))
    var shell_mat := shell.material_override as ShaderMaterial
    var enamel := shell_mat.get_shader_parameter("base_map") as Texture2D
    check(enamel != null and enamel.resource_path.ends_with("hs_enamel_albedo.webp"), "switchboard-case")
    var captions := ["怀声小学    /    自然课","奶油冰棍    /    两角","广播器材    /    收音机","西埠    /    东岸"]
    for index in 4:
        Interior._poster(root_node,index,Vector3.ZERO,1.5,0.0,captions[index])
        var group := root_node.get_child(root_node.get_child_count()-1)
        var sheet := group.get_child(2) as MeshInstance3D
        var print_mat := sheet.material_override as StandardMaterial3D
        check(not print_mat.emission_enabled and print_mat.albedo_texture.resource_path.ends_with("hs_wallprints.webp"),"paper-print "+str(index))
        check(print_mat.albedo_texture.get_width() == 1254 and print_mat.albedo_texture.get_height() == 1254,"print-resolution")
        var title := group.get_child(3) as Label3D
        check(title.text == captions[index] and title.font != null,"live-caption "+str(index))
        check(absf(print_mat.uv1_offset.x-(.5*(index%2)+.005))<.0001 and absf(print_mat.uv1_offset.y-(.5*floori(float(index)/2.0)+.005))<.0001,"atlas-region "+str(index))
    root_node.free()
    print("PROP_ART_RESULT checked=29 failures="+str(lost))
    quit(0 if lost==0 else 1)
