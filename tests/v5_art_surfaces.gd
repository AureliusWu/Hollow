extends SceneTree
## Material-source contract. Does not claim that a rendered scene looks good.
const Finish=preload("res://scripts/radio_finishes.gd")
const A=preload("res://scripts/art5_surface_set.gd")
var err: Array[String]=[]
var count:=0
func check(ok: bool, detail: String) -> void:
    count+=1
    if not ok: err.append(detail)
func _initialize() -> void:
    for k in A.SURFACES:
        var mat:=Finish.get_finish(k,Color("686a65"))
        var src:Texture2D=A.SURFACES[k][0]
        check(mat.albedo_texture==src and src.resource_path.begins_with("res://assets/surfaces/hs_"),"albedo source "+str(k))
        check(src.get_width()>=512 and src.get_height()>=512,"inadequate source "+str(k))
        check(mat.texture_repeat and mat.texture_filter == BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC, "sampling "+str(k))
        check(not mat.normal_enabled and mat.roughness_texture==null, "mismatching derived maps "+str(k))
        check(mat==Finish.get_finish(k,Color("686a65")),"material cache "+str(k))
    for k in ["fabric","brass"]:
        var mat:=Finish.get_finish(k,Color.WHITE)
        check(mat.albedo_texture is ImageTexture and mat.normal_enabled,"preserve procedural "+k)
    check(Finish.get_finish("glass",Color.WHITE).albedo_texture==null,"glass should not receive opaque paper texture")
    check(Finish.get_finish("plaster",Color.WHITE).albedo_texture.resource_path.ends_with("town_limewash_albedo.webp"),"existing plaster")
    if err.is_empty():
        print("ART5_SURFACE_PASS ",count,"/",count); quit(0)
    else:
        for e in err: push_error(e)
        quit(1)
