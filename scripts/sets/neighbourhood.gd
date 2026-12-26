extends RefCounted
## The optional layer mounts only in the first case, never in the bonus case.
const C = preload("res://scripts/side_cases/catalog.gd")
const P = preload("res://scripts/sets/prop.gd")
const S = preload("res://scripts/sets/street_props.gd")
const Lane = preload("res://scripts/sets/repair_lane.gd")

static func place(world) -> void:
    var root := P.group(world,"StreetLife",Vector3.ZERO)
    match world.current_zone:
        "street":
            Lane.new().install(world)
            preload("res://scripts/sets/rain_awning.gd").new().install(root,world.reduced)
            _porch(root)
        "ferry": _station(root)
        "shop":
            S.card(root,C.SPOTS["bowl.slip"][1],0.,"借 碗","七月十二\n三 只",S.RED,.748).rotation.x=-.284
        "radio": _tea(root)
        "school": _pencil(root)
        "studio": _prints(root)
    for id in C.SPOTS:
        var mark: Array=C.SPOTS[id]
        if mark[0]!=world.current_zone: continue
        world.hotspots.append({"id":id,"name":mark[2],"position":mark[1],"local":true})
    if world.current_zone=="street":
        preload("res://scripts/sets/roadster_marks.gd").new().fit(root,world)
    receipts(world)

static func _porch(root: Node3D) -> void:
    var shelf:=S.trestle(root,Vector3(-2.744,.01,-30.044),2.281,.896,.694)
    for x in [-.75,.858]:
        var leg := P.group(shelf,"LowStool",Vector3(x,0,.759))
        P.solid(leg,Vector3(0,.195,0),Vector3(.425,.39,.354))
        P.box(leg,Vector3(0,.365,0),Vector3(.453,.063,.373),S.STRIP)
        for side in [-1.,1.]:
            P.box(leg,Vector3(side*.152,.179,0),Vector3(.076,.346,.295),S.GRAIN).rotation.z=side*.106
    P.box(shelf,Vector3(0,1.44,-.302),Vector3(2.21,1.01,.093),S.GRAIN)
    P.box(shelf,Vector3(0,1.957,-.151),Vector3(2.332,.092,.555),S.ENAMEL)
    P.text(shelf,Vector3(-.372,1.746,-.235),"夜 里 添 粥  ·  自 取",.124,S.CHALK)
    S.card(root,C.SPOTS["bowl.shift"][1],0.,"交 班","七月十二\n老  马",S.ENAMEL,.967)
    P.box(root,Vector3(-1.898,1.505,-30.175),Vector3(.481,.55,.262),S.GRAIN)
    for i in 2:
        var item:=S.bowl(shelf,Vector3(-.937+.334*i,.9,.02),false)
        item.rotation.y=PI
    # The anonymous strip carries no name or year. It is separate from the
    # dated duty slip, which is clipped to the opposite side of the rack.
    P.box(shelf,Vector3(-.497,1.244,-.248),Vector3(.991,.187,.012),S.CHALK,"paper")
    P.box(shelf,Vector3(-.497,1.339,-.226),Vector3(.154,.071,.032),P.BRASS,"brass")
    P.text(shelf,Vector3(-.497,1.236,-.235),"给没回来的人留着",.085,S.INK)
    P.light(root,Vector3(-2.81,1.698,-29.47),Color("ffd194"),1.31,2.156)
    P.box(shelf,Vector3(.297,.92,.051),Vector3(.097,.036,.471),S.STRIP)
    for i in 4:
        P.box(shelf,Vector3(-.298+i*.132,.922,.104),Vector3(.044,.038,.494),P.WOOD)

static func _station(root: Node3D) -> void:
    S.trestle(root,Vector3(4.414,.01,3.955),.719,.957,.693,-PI/2)
    S.card(root,C.SPOTS["seat.letter"][1],-PI*.581,"许宁  亲笔","2026  夏\n附图两张",S.RED,1.018).rotation.x=-.231
    S.trestle(root,Vector3(-4.226,.01,4.18),1.007,1.061,.656,PI/2)
    S.card(root,C.SPOTS["seat.stub"][1],PI*.589,"旧寄物处","西寄 32\n油布包",S.ENAMEL,1.142)
    var tray:=P.group(root,"StubTray",Vector3.ZERO)
    for i in 3:
        var drawer:=tray if i==2 else root
        P.box(drawer,Vector3(-3.902,.482+i*.18,4.21),Vector3(.12,.174,.854),S.GRAIN)
        P.box(drawer,Vector3(-3.826,.472+i*.18,4.21),Vector3(.066,.053,.248),P.BRASS,"brass")
    P.box(tray,Vector3(-4.085,.774,4.21),Vector3(.285,.04,.835),S.STRIP)
    for z in [3.807,4.614]: P.box(tray,Vector3(-4.085,.836,z),Vector3(.285,.15,.037),S.STRIP)
    for z in [4.,4.38]:
        P.box(tray,Vector3(-4.056,.812,z),Vector3(.184,.042,.289),S.CHALK,"paper").rotation.y=.032
        P.box(tray,Vector3(-4.056,.837,z),Vector3(.046,.012,.296),S.RED,"paper").rotation.y=.032
    P.box(root,Vector3(-5.677,1.62,-.569),Vector3(.179,1.097,1.044),S.GRAIN)
    S.card(root,C.SPOTS["seat.shift"][1],PI/2,"交 接 簿","七月十七\n末   班",S.RED,1.49)
    S.placard(root,"候 船 室   /   值 班",Vector3(-5.633,2.332,-.557),PI/2,1.788,.138)
    P.light(root,Vector3(-4.751,2.235,-.613),Color("dfc39a"),1.13,2.8)

static func _tea(root: Node3D) -> void:
    var pos: Vector3=C.SPOTS["detail.mug"][1]
    S.trestle(root,Vector3(pos.x,0,pos.z),.42,1.,.523)
    var cup:=P.group(root,"LoanedMug",pos)
    P.cylinder(cup,Vector3.ZERO,.112,.227,S.CHALK,"steel")
    P.cylinder(cup,Vector3(0,.114,0),.091,.001,S.GRAIN,"")
    P.ring(cup,Vector3(0,.114,0),.107,.009,S.ENAMEL)
    P.ring(cup,Vector3(.121,.012,0),.069,.014,S.CHALK).rotation.x=PI*.5
    for j in 4:
        P.ring(cup,Vector3(.185,-.017+j*.012,0),.017,.004,S.RED)
    S.placard(cup,"借走了请放回来",Vector3(0,-.107,.155),0.,.471,.048)
    P.light(root,pos+Vector3(.137,.52,.05),S.WARM,.693,1.325)

static func _pencil(root: Node3D) -> void:
    var post:=P.group(root,"TwoGenerations",C.SPOTS["detail.notches"][1],.22)
    P.box(post,Vector3(0,-.219,-.066),Vector3(.386,1.67,.113),S.GRAIN)
    P.box(post,Vector3(0,-.298,.064),Vector3(.376,.066,.222),S.STRIP)
    for i in 11:
        P.box(post,Vector3(.074 if i%2 else -.074,-.303+i*.076,.001),Vector3(.183,.008,.008),S.INK if i%2 else S.CHALK)
    P.text(post,Vector3(0,.529,.005),"比爸高了",.063,S.CHALK)
    for j in 2:
        P.text(post,Vector3(j*.151-.078,.262-j*.229,.015),["七八","零三"][j],.064,S.CHALK)

static func _prints(root: Node3D) -> void:
    var base:=P.group(root,"DoublePrint",C.SPOTS["detail.frame"][1],-PI/2.)
    P.box(base,Vector3(0,0,-.127),Vector3(1.276,.06,.39),S.GRAIN)
    for i in 2:
        var frame:=P.group(base,"",Vector3(-.307+.614*i,.232,.014),.177-.334*i)
        P.box(frame,Vector3.ZERO,Vector3(.564,.418,.051),S.STRIP if i else S.IRON)
        P.box(frame,Vector3(0,0,.027),Vector3(.529,.389,.012),S.CHALK,"paper")
        preload("res://scripts/sets/print.gd").hang(frame,preload("res://assets/atelier/street/family.png"),Vector3(0,.014,.038),Vector2(.497,.332),0.,.27)
        P.text(frame,Vector3(0,-.17,.055),"红 星    /    加 印",.022,S.INK)
        P.text(frame,Vector3(0,0,-.032),["东街四号","堤下七号"][i],.058,S.INK,PI)

static func receipts(world) -> void:
    if world.has_node("StreetReceipts"):
        var old: Node=world.get_node("StreetReceipts")
        world.remove_child(old)
        old.queue_free()
    var root:=P.group(world,"StreetReceipts",Vector3.ZERO)
    var choices: Dictionary=world.street_file.decisions
    if world.current_zone=="street":
        var shelf:=P.group(root,"BowlState",Vector3(-2.879,.953,-29.867))
        S.bowl(shelf,Vector3.ZERO,choices.get("bowl")==0,true)
        if choices.get("bowl")==0:
            P.box(shelf,Vector3(.517,-.018,.012),Vector3(.302,.036,.376),Color("9ac2ac"),"fabric")
            P.box(shelf,Vector3(.517,-.119,.188),Vector3(.302,.227,.047),Color("9ac2ac"),"fabric")
            P.box(shelf,Vector3(.517,-.182,.214),Vector3(.301,.019,.009),S.ENAMEL,"fabric")
            P.box(shelf,Vector3(.468,.301,-.425),Vector3(.464,.178,.012),S.ENAMEL,"paper")
            P.box(shelf,Vector3(.468,.397,-.412),Vector3(.105,.054,.021),P.BRASS,"brass")
            P.text(shelf,Vector3(.468,.297,-.407),"已 洗 净",.078,S.CHALK,0.,false)
        elif choices.get("bowl")==1:
            S.card(shelf,Vector3(.489,.274,.103),0.,"两 家 说","亲见  吴婶\n转述  陈站长",S.RED,.795)
        if choices.get("bike")==0:
            S.card(root,Vector3(-4.185,.93,8.495),PI/2.,"车 架","吉 14",S.RED,.55)
            S.card(root,Vector3(9.57,1.444,4.281),PI,"前 轮","邮 07",S.ENAMEL,.78)
            S.placard(root,"两 家 分 领",Vector3(11.676,1.893,4.085),PI/2,.649,.08)
        elif choices.get("bike")==1:
            S.card(root,Vector3(11.697,1.064,4.009),PI/2.,"约见回条","明天  同来",S.RED,.672)
            S.card(root,Vector3(11.7,1.923,4.16),PI/2.,"吉 14","请一同核对",S.ENAMEL,.68)
        if world.found.has("coat_route"):
            S.placard(root,"借 衣 处  ·  晾干挂回",Vector3(-4.95,2.246,8.049),PI/2,1.465,.1)
    elif world.current_zone=="ferry" and choices.has("seat"):
        if choices.seat==0:
            var ribbon:=P.group(root,"FamilyTag",Vector3(4.935,1.,1.283),-PI/2)
            P.box(ribbon,Vector3(0,-.086,0),Vector3(.244,.506,.052),S.CHALK,"fabric")
            P.text(ribbon,Vector3(0,-.08,.035),"留给\n家属",.08,S.RED)
            S.model(ribbon,S.KNOT,Vector3(0,.186,.029))
        else:
            var chart := S.card(root,Vector3(4.939,1.362,2.032),-PI/2,"手绘座位图","西埠  ·  许宁",S.ENAMEL,1.4)
            for i in 5:
                P.box(chart,Vector3(-.139+i*.068,-.145,.019),Vector3(.046,.046,.004),S.INK,"paper")
            P.ring(chart,Vector3(-.071,-.145,.025),.044,.004,S.RED,"paper").rotation.x=PI/2
            P.ring(chart,Vector3(-.069,-.142,.026),.037,.002,S.RED,"paper").rotation.x=PI/2
    if world.current_zone=="shop" and world.found.has("wire_home"):
        S.placard(root,"试 线 已 收  ·  留 在 家 里",Vector3(-2.894,1.285,-1.692),0.,.954,.059)
    if world.current_zone=="radio" and world.found.has("wire_desk"):
        S.placard(root,"试 线 留 底  ·  无 人 名",Vector3(-1.732,1.324,-1.745),0.,.904,.064)
