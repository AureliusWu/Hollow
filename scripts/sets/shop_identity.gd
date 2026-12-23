extends RefCounted
## Visible, static retail fixtures. No new trigger, collision, light, save state or evidence.
const P = preload("res://scripts/sets/prop.gd")
const Prints = preload("res://scripts/sets/print.gd")
const L = preload("res://scripts/landmarks.gd")
const SODA: Texture2D = preload("res://assets/atelier/hs_soda_tin_print.webp")
const FORM: Texture2D = preload("res://assets/atelier/hs_shop_ledger_form.webp")
const IRON := Color("454a43")
const ENAMEL := Color("30584b")
const EDGE := Color("b9aa85")
const FACE := Color("ebd9ae")
static var print_paper: StandardMaterial3D
static var spread: ArrayMesh

static func awning(parent: Node3D) -> void:
    # Model cloth as a single continuous pitched, sagging canopy. No collision or new doorway.
    var cloth := P.group(parent,"GrocerCanvasAwning",Vector3(-5.19,3.46,4.0))
    var builder:=SurfaceTool.new()
    builder.begin(Mesh.PRIMITIVE_TRIANGLES)
    var columns:=40
    for ix in 4:
        for iz in columns:
            for c: Vector2 in [Vector2(0,0),Vector2(0,1),Vector2(1,0),Vector2(0,1),Vector2(1,1),Vector2(1,0)]:
                var u:float=(ix+c.x)/4.0
                var v:float=(iz+c.y)/float(columns)
                var y:float=-.43*u-.048*sin(u*PI)-.021*absf(sin(v*PI*5.0))*sin(u*PI)
                var tint:=.94 if iz%8 in [0,7] else 1.0
                builder.set_color(Color(tint,tint,tint))
                builder.set_uv(Vector2(u*.74,v*2.2))
                builder.set_normal(Vector3(.34,1.0,0).normalized())
                builder.add_vertex(Vector3(u*1.22,y,5.0*(v-.5)))
    # A stitched wave hem follows the same front rail; below the roof, behind the name board.
    for iz in columns:
        for c: Vector2 in [Vector2(0,0),Vector2(1,0),Vector2(0,1),Vector2(0,1),Vector2(1,0),Vector2(1,1)]:
            var v:float=(iz+c.x)/float(columns)
            var drop:=.085+.075*absf(sin(v*PI*10.0))
            builder.set_color(Color(.89,.89,.89))
            builder.set_normal(Vector3.RIGHT)
            builder.set_uv(Vector2(.74+c.y*.13,v*2.2))
            builder.add_vertex(Vector3(1.22,-.43-drop*c.y,5.0*(v-.5)))
    builder.index()
    var cover:=P.obj(cloth,Vector3.ZERO,builder.commit(),Color.WHITE,"")
    cover.name="PitchedClothAndHem"
    var fabric:=StandardMaterial3D.new()
    fabric.albedo_texture=preload("res://assets/surfaces/hs_handmended_canvas_albedo.webp")
    fabric.albedo_color=Color("779782")
    fabric.vertex_color_use_as_albedo=true
    fabric.cull_mode=BaseMaterial3D.CULL_DISABLED
    fabric.roughness=.97
    fabric.metallic_specular=.13
    fabric.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
    cover.material_override=fabric
    P.line(cloth,Vector3(0,-.017,-2.52),Vector3(0,-.017,2.52),.032,IRON,"steel")
    P.line(cloth,Vector3(1.209,-.456,-2.49),Vector3(1.209,-.456,2.49),.032,EDGE,"steel")
    for z in [-2.30,0,2.30]:
        P.line(cloth,Vector3(.006,-.022,z),Vector3(1.207,-.455,z),.023,IRON,"steel")
        P.line(cloth,Vector3(.008,-.802,z),Vector3(.995,-.390,z),.020,IRON,"steel")
        P.box(cloth,Vector3(.0,-.76,z),Vector3(.07,.16,.13),EDGE,"steel")

static func frontage(parent: Node3D) -> void:
    # Front return of the west canopy at z 6.28. Perpendicular to the facade:
    # unlike the shop name across the fascia, this can be seen up/down the lane.
    var sign := P.group(parent,"SodaBlade",Vector3(-3.86,2.54,6.23))
    P.box(sign,Vector3(-.63,.46,0),Vector3(.11,.24,.13),IRON,"steel")
    P.line(sign,Vector3(-.70,.47,0),Vector3(.39,.47,0),.022,IRON,"steel")
    P.line(sign,Vector3(-.70,.58,0),Vector3(-.36,.47,0),.018,IRON,"steel")
    for x in [-.22,.22]:
        P.line(sign,Vector3(x,.47,0),Vector3(x,.38,0),.010,IRON,"steel")
    P.box(sign,Vector3(0,-.08,0),Vector3(.72,.91,.045),EDGE,"steel")
    P.box(sign,Vector3(0,-.08,0),Vector3(.703,.892,.047),ENAMEL,"sign_enamel")
    for side: int in [1,-1]:
        var spin := 0.0 if side == 1 else PI
        var panel := Prints.hang(sign,SODA,Vector3(0,.015,.028*side),Vector2(.674,.674),spin)
        panel.name = "OrangeMarkSouth" if side == 1 else "OrangeMarkNorth"
        var label := P.text(sign,Vector3(0,-.417,.030*side),"吉祥冷饮",.112,FACE,spin,false)
        label.name = "TradeNameSouth" if side == 1 else "TradeNameNorth"
    # Stencilled return mark belongs to the top slat of the existing crate, not a new target.
    var tag := P.group(parent,"SodaCrateStamps",Vector3(-4.459,.42,6.75),PI*.5)
    Prints.hang(tag,SODA,Vector3(0,.04,0),Vector2(.22,.22))
    P.text(tag,Vector3(0,-.114,.002),"周 转 筐",.042,FACE,0.0,false)

static func _paper() -> StandardMaterial3D:
    if print_paper == null:
        print_paper=StandardMaterial3D.new()
        print_paper.albedo_texture=FORM
        # The warm shop practical strikes the angled paper almost face-on. Tint
        # this physical sheet only; original 2003 scan and E-reading UI stay untouched.
        print_paper.albedo_color=Color(0.55,0.57,0.60)
        print_paper.texture_repeat=false
        print_paper.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
        print_paper.roughness=.94
        print_paper.metallic_specular=.18
        print_paper.cull_mode=BaseMaterial3D.CULL_DISABLED
    return print_paper

static func _height(u: float) -> float:
    var q := absf(u*2.0-1.0)
    return .013 + .016*sin(PI*q) + .015*(1.0-exp(-q*17.0))

static func _spread() -> ArrayMesh:
    if spread != null:
        return spread
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var n := 24
    for col in n:
        for v: Vector2 in [Vector2(0,0),Vector2(1,0),Vector2(0,1),Vector2(0,1),Vector2(1,0),Vector2(1,1)]:
            var u := (col+v.x)/float(n)
            st.set_uv(Vector2(u,v.y))
            var slope := (_height(minf(1.0,u+.001))-_height(maxf(0.0,u-.001)))/.0012
            st.set_normal(Vector3(-slope,1,0).normalized())
            st.add_vertex(Vector3((u-.5)*.60,_height(u),(v.y-.5)*.386))
    st.index()
    spread=st.commit()
    return spread

static func ledger(parent: Node3D) -> void:
    # Preserve named investigation landmark and existing Area3D position in world.gd.
    var book := P.group(parent,"OpenLedger",L.SHOP_LEDGER)
    var board := P.group(book,"SlopedWritingBoard",Vector3(0,.030,-.153))
    board.rotation.x=.20
    P.box(board,Vector3(0,-.014,0),Vector3(.702,.032,.441),Color("785b40"),"wood")
    # A solid wedge supports the tilt at the back of the board.
    P.box(book,Vector3(0,.019,-.326),Vector3(.63,.090,.040),Color("665343"),"wood")
    P.box(board,Vector3(0,.009,0),Vector3(.635,.018,.404),Color("344541"),"fabric")
    for edge in [-1,1]:
        P.box(board,Vector3(edge*.155,.021,0),Vector3(.303,.018,.385),Color("c4b48b"),"paper")
    var leaf := P.obj(board,Vector3(0,.019,0),_spread(),Color.WHITE,"")
    leaf.name="CurvedPrintedFolio"
    leaf.material_override=_paper()
    # Bookmark and a pencil sit on the support, not through the original document.
    P.box(board,Vector3(.101,.020,.202),Vector3(.018,.004,.056),Color("914937"),"fabric")
    var a := Vector3(.328,.013,-.092)
    var b := Vector3(.328,.013,.071)
    P.line(board,a,b,.0056,Color("af7036"),"wood",-1,6)
    P.line(board,b,b+Vector3(0,0,.019),.0056,EDGE,"wood",.0011,6)
    P.line(board,b+Vector3(0,0,.016),b+Vector3(0,0,.021),.0017,IRON,"steel",.0002,6)

static func task_lamp(parent: Node3D) -> void:
    # A familiar two-pivot counter lamp directs the eye from entry to the ledger.
    # Its muted shade reflects existing shop practical light; no additional shadow/light cost.
    var lamp := P.group(parent,"LedgerLamp",Vector3(-1.12,1.150,-2.42))
    P.cylinder(lamp,Vector3(0,.030,0),.104,.058,ENAMEL,"sign_enamel",.097,24)
    P.cylinder(lamp,Vector3(0,.063,0),.052,.040,EDGE,"steel",.044,16)
    var hinge := Vector3(.018,.343,.025)
    var crown := Vector3(-.196,.525,.126)
    P.line(lamp,Vector3(0,.073,0),hinge,.016,IRON,"steel")
    P.line(lamp,hinge,crown,.015,EDGE,"steel")
    P.line(lamp,hinge-Vector3(.024,0,0),hinge+Vector3(.024,0,0),.026,ENAMEL,"steel",-1,14)
    var head := P.group(lamp,"GreenShade",crown)
    head.rotation.z=-.22
    P.cylinder(head,Vector3(0,-.035,0),.048,.065,ENAMEL,"sign_enamel",.031,24)
    P.cylinder(head,Vector3(0,-.091,0),.137,.072,ENAMEL,"sign_enamel",.046,32)
    P.ring(head,Vector3(0,-.127,0),.137,.005,EDGE,"steel")
    var diffuser := P.cylinder(head,Vector3(0,-.130,0),.128,.005,FACE,"",-1,32)
    P.luminous(diffuser,Color("eed5a7"),.42)
