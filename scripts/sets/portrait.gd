extends RefCounted
## Original sculpted silhouettes. A ring is [height, half width, half depth, z displacement].
const P = preload("res://scripts/sets/prop.gd")
const HAIR := Color("211e1b")
const BROW := Color("473129")
const IRIS := Color("231b19")
const LINEN := Color("e5d4ab")
const ROSE := Color("9b5944")
static var surfaces := {}

static func _material(tint: Color) -> StandardMaterial3D:
    var key := tint.to_html()
    if not surfaces.has(key):
        var mat := StandardMaterial3D.new()
        mat.albedo_color = tint
        mat.roughness = 0.85
        mat.metallic_specular = 0.25
        mat.cull_mode = BaseMaterial3D.CULL_DISABLED
        surfaces[key] = mat
    return surfaces[key]

static func loft(root: Node3D, at: Vector3, rings: Array, color: Color, segments := 24, sculpt := false, folds := 0.0) -> MeshInstance3D:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    for row in rings.size():
        var section: Array = rings[row]
        for col in segments:
            var angle := TAU*col/segments
            var drape := 1.0 + folds*sin(7*angle+section[0]*2.9)*sin(4*angle+section[0]*1.8)
            var point := Vector3(sin(angle)*section[1]*drape,section[0],cos(angle)*section[2]*drape+section[3])
            if sculpt and cos(angle)>0.0:
                point.z += _sculpt(point)*smoothstep(0.05,0.69,cos(angle))
            st.add_vertex(point)
            if row == 0:
                continue
            var a := (row-1)*segments + col
            var b := (row-1)*segments + (col+1)%segments
            for index in [a, a+segments, b+segments, a, b+segments, b]:
                st.add_index(index)
    st.generate_normals()
    var node := P.obj(root,at,st.commit(),color,"")
    node.material_override = _material(color)
    return node

static func _sculpt(point: Vector3) -> float:
    var x := absf(point.x)
    var y := point.y
    var bridge := 0.035*exp(-pow(x/0.022,2)-pow((y-0.185)/0.072,2))
    var nose := 0.043*exp(-pow(x/0.032,2)-pow((y-0.132)/0.024,2))
    var orbit := -0.012*exp(-pow((x-0.061)/0.046,2)-pow((y-0.20)/0.025,2))
    var cheek := 0.014*exp(-pow((x-0.084)/0.059,2)-pow((y-0.14)/0.042,2))
    var lips := 0.010*exp(-pow(x/0.068,2)-pow((y-0.080)/0.030,2))
    return bridge+nose+orbit+cheek+lips

static func make(root: Node3D, keeper: bool, skin: Color) -> void:
    var head := P.group(root,"HeadPivot",Vector3(0,1.464 if keeper else 1.487,0.012))
    head.scale = Vector3(0.732 if keeper else 0.710,0.696 if keeper else 0.766,0.718)
    var profile := [[-0.004,0.021,0.030,0.064],[0.004,0.056,0.067,0.053],[0.019,0.078,0.094,0.040],
        [0.038,0.103,0.120,0.024],[0.064,0.121,0.133,0.018],[0.079,0.128,0.143,0.011],
        [0.094,0.133,0.149,0.006],[0.113,0.139,0.158,-0.002],[0.126,0.145,0.164,-0.009],
        [0.136,0.150,0.167,-0.011],[0.149,0.153,0.173,-0.014],[0.162,0.157,0.177,-0.014],
        [0.177,0.158,0.178,-0.013],[0.190,0.157,0.180,-0.016],[0.203,0.155,0.181,-0.016],
        [0.214,0.154,0.179,-0.014],[0.231,0.153,0.179,-0.012],[0.25,0.151,0.177,-0.013],
        [0.280,0.147,0.168,-0.017],[0.306,0.144,0.163,-0.018],[0.340,0.133,0.153,-0.023],
        [0.38,0.105,0.121,-0.024],[0.405,0.068,0.076,-0.024],[0.415,0.002,0.002,-0.025]]
    if not keeper:
        for i in range(1,8):
            profile[i][1] *= 1.0 + 0.22*(1.0-float(i)/8.0)
    loft(head,Vector3.ZERO,profile,skin,64,true)
    var eyes := P.group(head,"Eyes",Vector3(0,0.199,0))
    for s in [-1.0,1.0]:
        var ear := P.group(head,"",Vector3(0.154*s,0.151,0.003),s*0.61)
        P.globe(ear,Vector3.ZERO,Vector3(0.063,0.102,0.036),skin)
        P.globe(ear,Vector3(0,0.007,0.016),Vector3(0.034,0.059,0.010),skin.darkened(0.20))
        if keeper:
            P.globe(ear,Vector3(0,-0.040,0.017),Vector3.ONE*0.014,P.BRASS,"brass")
        var eye := P.group(eyes,"",Vector3(s*0.061,0,0.144),s*0.39)
        var socket := P.globe(eye,Vector3.ZERO,Vector3(0.078,0.031,0.012),skin.darkened(0.17))
        socket.rotation.z = s*0.025
        P.globe(eye,Vector3(0,0,0.005),Vector3(0.067,0.021,0.012),Color("d8c9af"))
        P.globe(eye,Vector3(-0.004*s,0,0.011),Vector3(0.026,0.022,0.009),IRIS)
        P.luminous(P.globe(eye,Vector3(-0.009*s,0.004,0.016),Vector3.ONE*0.005,LINEN),LINEN,0.35)
        P.line(eye,Vector3(-0.035,-0.001,0.006),Vector3(-0.013,0.010,0.014),0.003,BROW,"fabric",0.004)
        P.line(eye,Vector3(-0.013,0.010,0.014),Vector3(0.014,0.010,0.014),0.004,BROW)
        P.line(eye,Vector3(0.014,0.010,0.014),Vector3(0.036,0.001,0.006),0.004,BROW,"fabric",0.002)
        var raise := 0.010 if keeper else -0.004
        var brow := 0.005 if keeper else 0.008
        P.line(head,Vector3(s*0.028,0.229+raise,0.172),Vector3(s*0.075,0.242,0.155),brow,BROW,"fabric",brow)
        P.line(head,Vector3(s*0.075,0.242,0.155),Vector3(s*0.114,0.231,0.117),brow,BROW,"fabric",0.002)
        P.globe(head,Vector3(s*0.018,0.124,0.195),Vector3(0.014,0.006,0.009),skin.darkened(0.47))
        var lip := P.globe(head,Vector3(s*0.019,0.081,0.162),Vector3(0.052,0.012 if keeper else 0.010,0.009),ROSE if keeper else skin.darkened(0.18))
        lip.rotation.z = s*(0.028 if keeper else -0.11)
        lip.rotation.y = s*0.18
    P.globe(head,Vector3(0,0.075,0.164),Vector3(0.081,0.006,0.009),Color("552f28"))
    var chin := P.group(head,"Lip",Vector3(0,0.068,0.161))
    P.globe(chin,Vector3.ZERO,Vector3(0.067,0.012,0.014),Color("bc7257") if keeper else skin.darkened(0.17))
    if keeper:
        P.globe(head,Vector3(-0.085,0.144,0.147),Vector3.ONE*0.008,BROW,"fabric")
    _hair(head,keeper)
    if not keeper:
        _glasses(head)
    var key := P.light(root,Vector3(-0.38,1.92,0.76),Color("ffdfb6"),0.47,1.73)
    key.light_specular = 0.14
    P.light(root,Vector3(0.37,1.76,-0.32),Color("a2c9ce"),0.16,1.10).light_specular = 0.18

static func _hair(head: Node3D, keeper: bool) -> void:
    var dark := HAIR if keeper else Color("464540")
    loft(head,Vector3.ZERO,[[0.083,0.113,0.089,-0.081],[0.130,0.146,0.124,-0.089],
            [0.232,0.167,0.147,-0.064],[0.30,0.172,0.183 if keeper else 0.143,-0.032],[0.348,0.168,0.193 if keeper else 0.155,-0.029],
        [0.409,0.125,0.155,-0.033],[0.445,0.047,0.082,-0.029],[0.45,0.004,0.005,-0.021]],dark,34,false,0.013)
    for s in [-1.0,1.0]:
        var lock := P.globe(head,Vector3(s*0.143,0.253,0.031),Vector3(0.041,0.188,0.123),dark if keeper else Color("716f62"),"fabric")
        lock.rotation.x = 0.17
        for k in 4:
            P.line(head,Vector3(s*(0.142+0.003*k),0.209,0.08-0.019*k),Vector3(s*0.123,0.315,0.121-0.021*k),0.004,Color("574b39") if keeper else Color("827966"),"fabric",0.002)
    if keeper:
        var fringe := P.globe(head,Vector3(0.032,0.343,0.120),Vector3(0.254,0.118,0.105),dark,"fabric")
        fringe.rotation.z=-0.23
        fringe.rotation.y=0.27
        var wing := P.globe(head,Vector3(-0.106,0.327,0.087),Vector3(0.134,0.12,0.11),dark,"fabric")
        wing.rotation.z = 0.65
        P.globe(head,Vector3(0,0.276,-0.236),Vector3(0.222,0.214,0.145),HAIR,"fabric")
        var pin := P.line(head,Vector3(-0.136,0.233,-0.245),Vector3(0.146,0.331,-0.245),0.008,P.WOOD,"wood")
        pin.name = "Hairpin"
        P.globe(head,Vector3(0.143,0.331,-0.245),Vector3.ONE*0.034,Color("60807a"),"glass")
    else:
        for i in 2:
            P.line(head,Vector3(-0.059,0.274+i*0.017,0.146-0.007*i),Vector3(0.0,0.275+i*0.017,0.155-0.007*i),0.0018,Color("9a6a4d"),"fabric")
            P.line(head,Vector3(0.0,0.275+i*0.017,0.155-0.007*i),Vector3(0.058,0.273+i*0.017,0.145-0.007*i),0.0016,Color("9a6a4d"),"fabric")
        for i in 11:
            var s := float(i)/10.0-0.5
            P.line(head,Vector3(s*0.14,0.359+absf(s)*0.04,0.114-absf(s)*0.067),Vector3(s*0.13+0.018,0.423,-0.025),0.004,Color("737368"),"fabric",0.002)

static func _glasses(head: Node3D) -> void:
    var dark := Color("3e3226")
    for s in [-1.0,1.0]:
        var lens := P.group(head,"",Vector3(0.069*s,0.202,0.182),0.22*s)
        var last := Vector3(0.058,0,0)
        for i in range(1,21):
            var a := TAU*i/20.0
            var next := Vector3(0.058*signf(cos(a))*pow(absf(cos(a)),0.66),0.039*signf(sin(a))*pow(absf(sin(a)),0.66),0)
            P.line(lens,last,next,0.0049 if next.y>0 else 0.0035,dark,"brass", -1,8)
            last = next
        P.line(head,Vector3(0.124*s,0.224,0.166),Vector3(0.165*s,0.196,0.014),0.005,dark,"brass")
        P.globe(head,Vector3(0.124*s,0.224,0.166),Vector3.ONE*0.013,P.BRASS,"brass")
    P.line(head,Vector3(-0.019,0.211,0.191),Vector3(0.019,0.211,0.191),0.005,dark,"brass")
