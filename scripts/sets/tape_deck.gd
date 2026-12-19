extends Node3D
## Physical controls on the right of the studio desk, and a pair of VU needles.
## The game owns the transport state. Closing the interface cuts power to the motor.
const P = preload("res://scripts/sets/prop.gd")
var reels: Array[Node3D] = []
var needles: Array[Node3D] = []
var still := false
var running := false
var age := 0.0
var rpm := 0.0
var led: MeshInstance3D

func build(parent: Node3D, resolution: String, reduced: bool) -> void:
    name = "Transport"
    parent.add_child(self)
    still = reduced
    for x in [1.48,2.23]:
        var reel := P.group(self,"",Vector3(x,2.02,-2.184))
        reels.append(reel)
        P.ring(reel,Vector3.ZERO,0.282,0.016,Color("acac9a")).rotation.x=PI/2
        P.ring(reel,Vector3.ZERO,0.091,0.013,P.BRASS).rotation.x=PI/2
        for i in 3:
            var spoke := P.group(reel,"",Vector3.ZERO)
            spoke.rotation.z=TAU*i/3+0.24
            P.box(spoke,Vector3(0,0.178,0.003),Vector3(0.059,0.185,0.016),Color("a3a397"),"steel")
            P.box(spoke,Vector3(0,0.257,0.012),Vector3(0.046,0.022,0.009),P.IVORY if i else P.RED,"bakelite")
        P.cylinder(reel,Vector3(0,0,0.027),0.035,0.042,P.BLACK).rotation.x=PI/2
        var capstan := Vector3(1.347 if x<1.86 else 2.367,1.604,-2.206)
        P.cylinder(self,capstan,0.037,0.052,P.BRASS).rotation.x=PI/2
        P.line(self,capstan,Vector3(1.246 if x<1.86 else 2.464,1.955,-2.214),0.011,P.BLACK,"fabric")
    P.line(self,Vector3(1.347,1.58,-2.205),Vector3(2.367,1.58,-2.205),0.012,P.BLACK,"fabric")
    led = P.globe(self,Vector3(2.433,1.658,-2.26),Vector3.ONE*0.051,P.BLACK)
    P.luminous(led,Color("ab472e"),0.24)
    P.text(self,Vector3(1.86,1.689,-2.139),"停      倒      放      进      录",0.042,P.IVORY,0,false)
    for x in [-0.40,0.40]:
        var frame := P.group(self,"",Vector3(x,1.64,-2.19))
        P.box(frame,Vector3.ZERO,Vector3(0.63,0.218,0.042),P.BLACK,"bakelite")
        P.luminous(P.box(frame,Vector3(0,0,0.025),Vector3(0.57,0.172,0.018),P.IVORY,""),Color("e6b35f"),0.86)
        for i in range(-6,7):
            var a := i*0.133
            P.box(frame,Vector3(0.33*sin(a),0.131*cos(a)-0.08,0.040),Vector3(0.011,0.034 if i%3==0 else 0.019,0.008),P.RED if i>=4 else P.BLACK,"bakelite").rotation.z=-a
        var pivot := P.group(frame,"",Vector3(0,-0.074,0.046))
        P.line(pivot,Vector3.ZERO,Vector3(0,0.137,0),0.007,P.BLACK,"bakelite",0.003)
        pivot.rotation.z=0.85
        needles.append(pivot)
    _microphone(resolution)
    _binders()
    P.light(self,Vector3(1.62,2.18,-1.71),Color("ffcb78"),0.41,2.1).light_specular = 0.16
    P.light(self,Vector3(-1.87,2.16,-1.80),Color("5bd8cb"),0.22,1.70).light_specular = 0.12

func _microphone(resolution: String) -> void:
    var stand := P.group(self,"Talkback",Vector3(1.02,1.421,-2.025))
    P.cylinder(stand,Vector3.UP*0.036,0.122,0.072,P.BLACK,"bakelite",0.104)
    P.line(stand,Vector3.UP*0.056,Vector3(0,0.55,-0.04),0.021,P.STEEL)
    P.line(stand,Vector3(0,0.55,-0.04),Vector3(-0.049,0.748,0.025),0.021,P.BLACK)
    var mike := P.group(stand,"",Vector3(-0.06,0.876,0.045))
    mike.rotation.x=0.22
    P.globe(mike,Vector3.ZERO,Vector3(0.194,0.338,0.16),Color("8b938a"),"steel")
    for k in range(-3,4):
        var radius := 0.093*sqrt(1-pow(k*0.037/0.165,2))
        P.ring(mike,Vector3(0,k*0.037,0),radius,0.009,P.BLACK,"bakelite").scale.z=0.85
    P.box(mike,Vector3(0,0,0.083),Vector3(0.019,0.254,0.012),P.BRASS,"brass")
    var label := P.group(self,"OnAir",Vector3(-0.06,3.16,-2.96))
    for s in [-1.0,1.0]:
        P.line(label,Vector3(s*0.538,0.178,0),Vector3(s*0.538,0.54,0),0.013,P.BLACK)
    P.box(label,Vector3.ZERO,Vector3(1.42,0.38,0.135),P.BLACK,"bakelite")
    var tint := Color("cc4727") if resolution=="end_air" else Color("733429")
    P.luminous(P.box(label,Vector3(0,0,0.072),Vector3(1.34,0.295,0.027),tint,""),tint,1.3 if resolution=="end_air" else 0.38)
    var words := "更 正 已 播" if resolution=="end_air" else ("已 断 线" if resolution=="end_paper" else "请 保 持 安 静")
    P.text(label,Vector3(0,0,0.093),words,0.149,P.IVORY)

func _binders() -> void:
    for i in 4:
        for k in 6:
            var pos := Vector3(4.07+0.17*k,0.45+0.49*i+0.23,-2.657)
            P.box(self,pos,Vector3(0.089,0.251,0.009),P.IVORY,"paper")
            P.box(self,pos+Vector3(0,0.079,0.007),Vector3(0.088,0.029,0.009),P.RED if i==2 else P.TEAL,"paper")
            P.text(self,pos+Vector3(0,-0.025,0.012),"%02d" % (i*6+k+1),0.047,P.BLACK,0,false).rotation.z=PI/2

func _process(delta: float) -> void:
    if still:
        return
    if not running and rpm == 0.0:
        return
    age += delta
    var before := rpm
    rpm = move_toward(rpm,1.0 if running else 0.0,delta*3.8)
    if (before == 0.0) != (rpm == 0.0):
        P.luminous(led,Color("ec5624") if rpm>0.0 else Color("ab472e"),2.9 if rpm>0.0 else 0.24)
    for i in 2:
        reels[i].rotate_z(-delta*rpm*(3.0+i*0.7))
        var signal_level := 0.70+0.33*sin(age*9.0+i)+0.21*sin(age*22.0+i)
        needles[i].rotation.z=0.85-signal_level*rpm
