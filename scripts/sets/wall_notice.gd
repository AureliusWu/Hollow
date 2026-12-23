extends RefCounted
## The formal 18 July paper in the station (not the earlier unsigned reminder).
const P = preload("res://scripts/sets/prop.gd")
const FORM = preload("res://assets/atelier/hs_station_notice.webp")

static func build(parent:Node3D, at:Vector3) -> void:
    var mount := P.group(parent, "StationNotice", at)
    # Existing backing board is at z -5.73; this sheet is secured to it.
    P.box(mount, Vector3(.006,-.006,-.165), Vector3(1.064,1.330,.006), Color("aaa086"), "paper")
    # Soft 2 mm fold with a loose 14 mm bottom corner; no floating label or invisible hit box.
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var grid := 10
    var w := 1.055
    var h := 1.315
    for row in range(grid):
        for col in range(grid):
            for corner in [Vector2i(0,0),Vector2i(1,0),Vector2i(0,1),Vector2i(1,0),Vector2i(1,1),Vector2i(0,1)]:
                var u := float(col+corner.x)/grid
                var v := float(row+corner.y)/grid
                var edge := maxf((u-.76)/.24,0) * maxf((v-.63)/.37,0)
                var dip := maxf(0,1.0-absf(v-.6)*grid)
                st.set_normal(Vector3.BACK)
                st.set_uv(Vector2(u,v))
                st.add_vertex(Vector3((u-.5)*w,(.5-v)*h,-.156 + .014*edge*edge-.002*dip))
    var mesh := P.obj(mount,Vector3.ZERO,st.commit(),Color.WHITE,"")
    mesh.name = "PinnedNotice"
    var mat := StandardMaterial3D.new()
    mat.albedo_texture = FORM
    mat.albedo_color = Color("dfd9cd")
    mat.roughness = .97
    mat.metallic_specular = .11
    mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
    mesh.material_override = mat
    for x in [-.469,.469]:
        P.line(mount,Vector3(x,.621,-.154),Vector3(x,.621,-.143),.012,Color("877558"),"brass",-.1,10)
