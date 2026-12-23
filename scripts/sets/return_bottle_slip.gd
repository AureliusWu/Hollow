extends RefCounted
## A tradesman's practical notice, physically distinct from the 2003 missing-person sheet.
## No evidence ID, prompt or collision: the existing poster ray and free route are untouched.
const P = preload("res://scripts/sets/prop.gd")
const L = preload("res://scripts/landmarks.gd")
static func mount(street: Node3D) -> void:
    var plate := P.group(street,"ShopBottleReturnSlip",Vector3(L.STREET_POSTER.x,0.72,12.013))
    var green := Color("254740")
    var cream := Color("ded1a8")
    # The two wooden noticeboard supports are 1.26 m apart. The board bridges them.
    P.box(plate,Vector3.ZERO,Vector3(1.37,.30,.025),cream,"steel")
    P.box(plate,Vector3(0,.116,.016),Vector3(1.26,.012,.006),green,"steel")
    P.text(plate,Vector3(0,.046,.019),"吉祥小卖部 · 空瓶回收",.067,green,0,false)
    P.text(plate,Vector3(0,-.075,.019),"赊账对单请到柜台　沿街向北",.052,green,0,false)
    for side in [-1.0,1.0]:
        P.box(plate,Vector3(.625*side,0,.019),Vector3(.022,.022,.009),Color("906c4e"),"steel")
