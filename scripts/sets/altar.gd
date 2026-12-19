extends Node3D
## Copper fittings, offering plates, incense and the blank middle tablet.
const P = preload("res://scripts/sets/prop.gd")
const Street = preload("res://scripts/sets/old_street.gd")
const SMOKE = preload("res://assets/shaders/incense.gdshader")
const L = preload("res://scripts/landmarks.gd")
var flames: Array[Node3D] = []
var lights: Array[OmniLight3D] = []
var age := 0.0

func furnish(room: Node3D, unsettled: bool, still: bool, sealed: bool) -> void:
    room.add_child(self)
    name = "Offering"
    for s in [-1.0,1.0]:
        var lantern := P.group(self,"",Vector3(3.42*s,2.68,-2.51))
        lantern.scale = Vector3.ONE*0.79
        Street.lantern(lantern,Vector3.ZERO,unsettled)
        P.box(self,Vector3(4.4*s,1.94,-2.297),Vector3(0.31,2.30,0.04),Color("6e2017"))
        P.text(self,Vector3(4.4*s,1.94,-2.269),"风\n过\n堂\n前\n留\n旧\n影" if s<0 else "雨\n收\n檐\n下\n听\n归\n人",0.186,Color("f6c678"))
        for y in [0.26,3.24]:
            P.box(self,Vector3(4.4*s,y,-2.50),Vector3(0.42,0.15,0.42),Color("ad804c"),"brass")
        P.line(self,Vector3(4.4*s,2.85,-2.5),Vector3(3.7*s,3.54,-2.5),0.087,P.WOOD,"wood")
        P.box(self,Vector3(3.48*s,2.26,-5.644),Vector3(2.18,2.23,0.067),Color("351e16"))
        for k in range(-4,5):
            P.box(self,Vector3(3.48*s+0.223*k,2.26,-5.578),Vector3(0.060,2.11,0.039),P.WOOD)
            for direction in [-1,1]:
                P.box(self,Vector3(3.48*s+0.223*k,2.26+0.55*direction,-5.55),Vector3(0.164,0.68,0.022),Color("903421"))
        for h in [-0.97,-0.21,0.21,0.97]:
            P.box(self,Vector3(3.48*s,2.26+h,-5.535),Vector3(2.13,0.05,0.065),Color("896142"))
        _flame(Vector3(s*1.85,1.772,-3.92))
        _plate(Vector3(s*0.59,1.311,-3.87))
    for x in [-1.51,0.0,1.51]:
        P.box(self,Vector3(x,0.64,-3.729),Vector3(1.37,0.89,0.056),Color("7e3021"))
        P.box(self,Vector3(x,0.64,-3.686),Vector3(1.27,0.785,0.046),Color("4f281d"))
        for d in [-1.0,1.0]:
            P.box(self,Vector3(x,0.64+d*0.354,-3.651),Vector3(1.19,0.012,0.026),P.BRASS,"brass")
            P.box(self,Vector3(x+d*0.589,0.64,-3.65),Vector3(0.012,0.721,0.026),P.BRASS,"brass")
        P.ring(self,Vector3(x,0.64,-3.635),0.216,0.023,P.BRASS,"brass").rotation.x=PI/2
        for i in 4:
            P.box(self,Vector3(x,0.64,-3.641),Vector3(0.025,0.38,0.032),P.BRASS,"brass").rotation.z=i*PI/4
    for x in [-1.1,0.0,1.1]:
        for s in [-1.0,1.0]:
            P.box(self,Vector3(x+0.195*s,1.90,-3.912),Vector3(0.017,0.952,0.018),P.BRASS,"brass")
        P.box(self,Vector3(x,2.40,-3.905),Vector3(0.421,0.037,0.02),P.BRASS,"brass")
    for i in range(3 if sealed else 2):
        var length := 0.058 if i==2 else 0.109
        P.line(self,Vector3(-0.064,2.187-0.074*i,-3.918),Vector3(-0.064+length,2.212-0.074*i,-3.918),0.009,Color("bf8e5f"),"wood",0.004)
    P.cylinder(self,Vector3(0,1.493,-3.84),0.203,0.024,Color("978570"),"concrete")
    P.ring(self,Vector3(0,1.486,-3.84),0.216,0.023,P.BRASS,"brass")
    for x in [-0.08,0.0,0.08]:
        var at := Vector3(x,1.876,-3.84)
        P.luminous(P.globe(self,at,Vector3.ONE*0.019,P.RED,""),Color("ff5712"),2.8)
        var quad := QuadMesh.new()
        quad.size=Vector2(0.6,1.15)
        var plume := P.obj(self,at+Vector3.UP*0.565,quad,Color.WHITE,"")
        plume.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        plume.rotation.y = x*8.4
        var wisps := ShaderMaterial.new()
        wisps.shader=SMOKE
        wisps.set_shader_parameter("speed",0.0 if still else 1.0)
        wisps.set_shader_parameter("seed",x*17.0)
        plume.material_override=wisps
    var paper := L.SHRINE_RITUAL
    P.box(self,paper+Vector3(0.0,0.112,-0.56),Vector3(0.82,0.25,0.065),P.WOOD)
    P.text(self,paper+Vector3(0.0,0.117,-0.518),"封 声 残 页",0.123)
    P.cylinder(self,paper+Vector3(0.51,0.02,-0.40),0.111,0.068,P.BLACK,"bakelite")
    P.line(self,paper+Vector3(-0.43,0.019,0.065),paper+Vector3(-0.5,0.019,-0.405),0.014,P.WOOD,"wood",0.009)
    P.light(self,paper+Vector3(-0.24,0.64,-0.11),Color("ffd28b"),0.51,2.1)
    set_process(not still)

func _plate(at: Vector3) -> void:
    P.cylinder(self,at+Vector3.UP*0.041,0.108,0.08,P.IVORY,"bakelite",0.174)
    for i in 3:
        var center := at+Vector3(0.089*cos(i*TAU/3),0.139,0.081*sin(i*TAU/3))
        P.globe(self,center,Vector3(0.121,0.109,0.121),Color("c96d1e"),"paper")
        P.cylinder(self,center+Vector3.UP*0.053,0.015,0.012,Color("615527"),"wood")

func _flame(at: Vector3) -> void:
    var wick := P.group(self,"",at)
    flames.append(wick)
    P.luminous(P.globe(wick,Vector3.UP*0.029,Vector3(0.043,0.082,0.043),P.IVORY,""),Color("ffc859"),3.7)
    P.luminous(P.cylinder(wick,Vector3.UP*0.077,0.019,0.078,P.IVORY,"",0.0001),Color("ff821b"),2.7)
    lights.append(P.light(self,at+Vector3(0,0.056,0.098),Color("ff983e"),0.61,3.1))

func _process(delta: float) -> void:
    age += delta
    for i in 2:
        var breeze := 0.063*sin(age*6+i*3.1)+0.046*cos(age*11.0+i)
        flames[i].rotation.z=breeze*1.7
        flames[i].scale.y=1.0+breeze
        lights[i].light_energy=0.61+breeze*0.43
