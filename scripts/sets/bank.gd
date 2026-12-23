extends RefCounted
## Opposite shore at dusk. Low-detail gables, quays, telegraph lines and
## shutters share one instance batch per material, including the windows.
const P = preload("res://scripts/sets/prop.gd")
const TIMBER:=Color("2e2822")
const DARK:=Color("203034")
const SLATE:=Color("314043")
const ROOF:=Color("3c3836")
const PAINT:=[Color("9a9382"),Color("677673"),Color("887460"),Color("777562")]
const LAMPS:=[Color("bb8d54"),Color("829ca1"),Color("f3a74d")]
var groups:Dictionary={}

static func build(root: Node3D,night: bool) -> void:
    var bank:=new()
    bank._shore(P.group(root,"EastBank",Vector3(0,0,-31.9)),night)

func _piece(at: Vector3, size: Vector3, tint: Color,angle:=.0,tilt:=.0) -> void:
    if not groups.has(tint):
        groups[tint]=[]
    var local:=Basis(Vector3.RIGHT,tilt)*Basis(Vector3.BACK,angle)
    groups[tint].append(Transform3D(local.scaled_local(size),at))

func _shore(root: Node3D,night: bool) -> void:
    _piece(Vector3(0,.046,-2.1),Vector3(84.,.796,11.63),SLATE)
    _piece(Vector3(0,.455,3.67),Vector3(84.,.19,.221),PAINT[1])
    for i in range(-10,11):
        var at:=Vector3(i*3.76,.394,.82*cos(i*4.39))
        var h:=4.13 if (i+2)%5 in [0,1,-2] else (2.63+.31*sin(i*.7))
        var width:=3.22+.31*sin(i*5.61)
        var tint:Color=PAINT[absi(i+3)%4]
        _piece(at+Vector3(0,h*.5,0),Vector3(width,h,3.88),tint)
        for side in [-1.,1.]:
            if i%3:
                _piece(at+Vector3(0,h+.274,1.232*side),Vector3(width+.358,.143,2.641),ROOF,0,.336*side)
            else:
                _piece(at+Vector3(side*(width*.25+.061),h+.236,0),Vector3(width*.5+.35,.181,4.76),DARK,-.434*side)
            _piece(at+Vector3(side*(width*.5-.083),h*.5,1.943),Vector3(.112,h+.082,.129),TIMBER)
        if i%3==0:
            _piece(at+Vector3(0,h-.129,2.181),Vector3(width+.212,.08,.981),SLATE,0,.176)
        _piece(at+Vector3(0,.783,1.95),Vector3(.806,1.587,.04),TIMBER)
        if h>3.6:
            _piece(at+Vector3(0,1.965,2.168),Vector3(width+.062,.16,.764),DARK)
        if i%5==0:
            _piece(at+Vector3(.783,h+.285,-.96),Vector3(.464,2.231,.443),DARK)
        for floor_id in (2 if h>3.61 else 1):
            for dir in [-1.,1.]:
                var win:=at+Vector3(dir*.911,1.19+floor_id*1.79,1.971)
                _piece(win,Vector3(.767,1.138,.046),TIMBER)
                if sin(dir+i*6.182+floor_id*3.46)>-.413 or (i+floor_id)%4==0:
                    var light:Color=LAMPS[absi(2*i+floor_id)%3]
                    _piece(win+Vector3(0,0,.035),Vector3(.621,.856,.033),light)
                    _piece(win+Vector3(0,.12,.067),Vector3(.661,.051,.064),DARK)
                    _piece(win+Vector3(0,0,.068),Vector3(.047,.922,.051),DARK)
        if i%5==1 or i%5==-3:
            _piece(Vector3(at.x,.413,5.686),Vector3(2.43,.205,4.226),TIMBER)
            for j in 3:
                for side in [-1.,1.]:
                    _piece(Vector3(at.x+side*1.131,.37,4.45+j*1.597),Vector3(.182,1.695,.186),DARK)
        if i%3==0:
            for j in 2:
                _piece(at+Vector3(.36,5.33+j*.317,-.81),Vector3(1.482,.046,.042),TIMBER)
            _piece(at+Vector3(.36,4.35,-.81),Vector3(.062,3.07,.053),TIMBER)
    for i in range(-4,5):
        var base:=Vector3(i*8.75+3.32,0,3.224)
        _piece(base+Vector3(0,3.084,0),Vector3(.138,5.485,.127),TIMBER)
        _piece(base+Vector3(0,5.557,0),Vector3(1.067,.116,.122),TIMBER)
        _piece(base+Vector3(.406,3.192,0),Vector3(.917,.052,.074),DARK)
        _piece(base+Vector3(.827,3.086,0),Vector3(.257,.172,.104),LAMPS[2])
        var start:=base+Vector3.UP*5.71
        for k in 9:
            var t:=(k+1)/9.
            var end:=base+Vector3(8.75*t,5.71-.724*sin(PI*t),0)
            var d:=end-start
            _piece((start+end)*.5,Vector3(d.length()+.018,.029,.028),DARK,atan2(d.y,d.x))
            start=end
    for tint:Color in groups:
        var batch:=MultiMesh.new()
        batch.transform_format=MultiMesh.TRANSFORM_3D
        batch.mesh=P.block(Vector3.ONE)
        batch.instance_count=groups[tint].size()
        for i in batch.instance_count:
            batch.set_instance_transform(i,groups[tint][i])
        var block:=MultiMeshInstance3D.new()
        block.multimesh=batch
        block.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        var finish:=StandardMaterial3D.new()
        finish.roughness=.95
        finish.albedo_color=tint
        if tint in LAMPS:
            finish.emission_enabled=true
            finish.emission=tint
            finish.emission_energy_multiplier=1.63 if night else .66
        block.material_override=finish
        root.add_child(block)
