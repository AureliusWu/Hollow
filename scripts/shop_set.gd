extends RefCounted
const Glazing = preload("res://scripts/sets/glazing.gd")
## Original 2003 corner shop. Modular transitional geometry, no borrowed brands/assets.
const P = preload("res://scripts/sets/prop.gd")
const Goods = preload("res://scripts/sets/grocer.gd")
const Fan = preload("res://scripts/sets/ceiling_fan.gd")
const Landmarks = preload("res://scripts/landmarks.gd")
const Geometry = preload("res://scripts/town_set.gd")
const GREEN := Color(0.28, 0.40, 0.35)
const WOOD := Color(0.44, 0.32, 0.23)
const PAPER := Color(0.79, 0.72, 0.55)

static func build(scene: Node3D, haunted: bool, still := false) -> void:
    var root := Node3D.new()
    root.name = "ShopSet"
    scene.add_child(root)
    _room(root, haunted, still)
    _counter(root)
    _stock(root)
    _wall_story(root)
    _lighting(root, haunted)
    Fan.new().mount(root, Vector3(0.34,2.77,-1.71),0.57,2.15 if haunted else 3.2,still)
    _small_goods(root)

static func _room(root: Node3D, haunted: bool, still: bool) -> void:
    _box(root, Vector3(0, -0.23, 0), Vector3(12, 0.46, 12),
        Color(0.40, 0.41, 0.34), "concrete", true)
    # Modest, worn cream/green floor, with the clear central aisle left open.
    var tiles := [[], []]
    for row in 12:
        for col in 12:
            tiles[(row+col)%2].append(Transform3D(Basis.IDENTITY, Vector3(-5.5+col, .012, -5.5+row)))
    var tile_mesh := P.block(Vector3(.97,.024,.97))
    var shades := [Color(.54,.52,.41), Color(.38,.43,.36)]
    for i in 2:
        preload("res://scripts/sets/static_rows.gd").draw(root,"FloorTiles"+str(i),tile_mesh,P.Finish.get_finish("concrete",shades[i]),tiles[i])
    for z in [-6.0, 6.0]:
        _box(root, Vector3(0, 1.7, z), Vector3(12, 3.4, 0.32),
            Color(0.64, 0.61, 0.48), "plaster", true)
        _box(root, Vector3(0, 0.58, z * 0.963), Vector3(11.7, 1.16, 0.08), GREEN, "plaster")
        _box(root, Vector3(0, 1.19, z * 0.96), Vector3(11.7, 0.06, 0.12), WOOD, "wood")
    for x in [-6.0, 6.0]:
        _box(root, Vector3(x, 1.7, 0), Vector3(0.32, 3.4, 12),
            Color(0.64, 0.61, 0.48), "plaster", true)
        _box(root, Vector3(x * 0.963, 0.58, 0), Vector3(0.08, 1.16, 11.7), GREEN, "plaster")
        _box(root, Vector3(x * 0.96, 1.19, 0), Vector3(0.12, 0.06, 11.7), WOOD, "wood")
    _box(root, Vector3(0, 3.43, 0), Vector3(12, 0.20, 12),
        Color(0.47, 0.48, 0.39), "plaster")
    for z in [-3.5, 0.0, 3.5]:
        _box(root, Vector3(0, 3.28, z), Vector3(11.6, 0.13, 0.17), WOOD, "wood")
    # Door slab, frame and a readable interior exit sign share the real hotspot.
    var door: Vector3 = Landmarks.SHOP_EXIT
    _box(root, Vector3(door.x, 1.12, 5.72), Vector3(1.70, 2.24, 0.10), GREEN, "wood")
    for x in [-0.91, 0.91]:
        _box(root, Vector3(x, 1.18, 5.62), Vector3(0.12, 2.38, 0.16), WOOD, "wood")
    _box(root, Vector3(0, 2.37, 5.62), Vector3(1.94, 0.13, 0.16), WOOD, "wood")
    _box(root, Vector3(0.58, 1.08, 5.59), Vector3(0.08, 0.19, 0.045), PAPER, "brass")
    _text(root, "返 回 街 道", Vector3(0, 2.65, 5.57), 23, PAPER, PI)
    # Two street windows with metal framing and blue dusk spill.
    for z in [-0.6, 2.0]:
        Glazing.pane(root,Vector3(-5.695,2.10,z),Vector2(1.94,1.55),PI/2,haunted,still,0.59-z*0.024)
        _box(root,Vector3(-5.58,1.26,z),Vector3(0.48,0.085,2.10),WOOD,"wood")
        for dz in [-0.97, 0.0, 0.97]:
            _box(root, Vector3(-5.64, 2.10, z + dz), Vector3(0.10, 1.58, 0.065), WOOD, "wood")
        for y in [1.31, 2.10, 2.89]:
            _box(root, Vector3(-5.64, y, z), Vector3(0.12, 0.065, 2.0), WOOD, "wood")

static func _counter(root: Node3D) -> void:
    _box(root, Vector3(-1.9, 0.54, -2.36), Vector3(3.40, 1.08, 1.30), WOOD, "wood", true)
    _box(root, Vector3(-1.9, 1.10, -2.30), Vector3(3.52, 0.10, 1.52),
        Color(0.59, 0.55, 0.40), "wood")
    # Glazed display front, inset mullions, drawers and a scuffed brass footrail.
    for x in [-3.0, -1.9, -0.8]:
        _box(root, Vector3(x, 0.65, -1.69), Vector3(0.96, 0.56, 0.025),
            Color(0.19, 0.28, 0.26), "glass")
        _box(root, Vector3(x, 0.29, -1.66), Vector3(1.0, 0.055, 0.05), PAPER, "wood")
    _box(root, Vector3(-1.9, 0.16, -1.44), Vector3(3.1, 0.055, 0.055), PAPER, "brass")
    # The actual open ledger is at the investigation point, on the near countertop.
    preload("res://scripts/sets/shop_identity.gd").ledger(root)
    preload("res://scripts/sets/shop_identity.gd").task_lamp(root)
    # Mechanical scale, enamel cup, cash drawer and a modest tabletop radio.
    _box(root, Vector3(-2.95, 1.28, -2.42), Vector3(0.52, 0.27, 0.46), GREEN, "steel")
    Geometry._cylinder(root, Vector3(-2.95, 1.45, -2.42), 0.30, 0.055, PAPER, "steel")
    Geometry._cylinder(root, Vector3(-0.67, 1.31, -2.44), 0.12, 0.30, PAPER, "steel")
    _box(root, Vector3(-1.55, 1.36, -2.73), Vector3(0.64, 0.40, 0.21),
        Color(0.38, 0.28, 0.20), "wood")
    for i in range(6):
        _box(root, Vector3(-1.76 + i * 0.065, 1.35, -2.61), Vector3(0.025, 0.25, 0.012),
            Color(0.18, 0.20, 0.17), "steel")

static func _stock(root: Node3D, draw_batch: Callable = Callable()) -> void:
    if not draw_batch.is_valid():
        draw_batch = preload("res://scripts/sets/static_rows.gd").draw
    var shelf_bottles := [[], []]
    var cooler_bottles := [[], []]
    # Low back-wall shelving; bins and products have distinct recognisable silhouettes.
    for section in range(3):
        var cx: float = -1.75 + section * 2.12
        for side in [-0.94, 0.94]:
            _box(root, Vector3(cx + side, 1.27, -5.10), Vector3(0.065, 2.54, 0.72),
                GREEN, "steel")
        _box(root, Vector3(cx, 1.25, -5.46), Vector3(1.95, 2.45, 0.065), WOOD, "wood")
        var shelf := StaticBody3D.new()
        shelf.collision_layer = 1
        shelf.collision_mask = 0
        var collision := CollisionShape3D.new()
        var volume := BoxShape3D.new()
        volume.size = Vector3(1.95, 2.45, 0.77)
        collision.shape = volume
        shelf.position = Vector3(cx, 1.25, -5.10)
        shelf.add_child(collision)
        root.add_child(shelf)
        for row in range(3):
            var y: float = 0.36 + row * 0.72
            _box(root, Vector3(cx, y, -5.10), Vector3(1.95, 0.065, 0.77), PAPER, "wood")
            for i in range(5):
                var x: float = cx - 0.72 + i * 0.36
                if row == 0:
                    shelf_bottles[(i + section) % 2].append(Vector3(x, y + 0.19, -4.98))
                else:
                    _dry_goods(root,Vector3(x,y+0.034,-4.98),section*10+row*5+i)
            _text(root, "汽水 五角" if row == 0 else ("饼干 / 糖果" if row == 1 else "日用百货"),
                Vector3(cx, y - 0.07, -4.69), 15, PAPER)
    _bottle_rack(root, shelf_bottles, "ShelfBottles", false, draw_batch)
    # Short side rack, fridge, crates: no central aisle obstruction.
    _box(root, Vector3(4.80, 1.05, -1.80), Vector3(1.20, 2.10, 0.95),
        Color(0.53, 0.61, 0.53), "steel", true)
    _box(root, Vector3(4.80, 1.18, -1.30), Vector3(1.02, 1.58, 0.035),
        Color(0.17, 0.30, 0.28), "glass")
    for y in [0.55, 1.05, 1.55]:
        _box(root, Vector3(4.80, y, -1.26), Vector3(1.0, 0.04, 0.025), PAPER, "steel")
        for i in range(3):
            cooler_bottles[i % 2].append(Vector3(4.48 + i * 0.30, y + 0.16, -1.20))
    _bottle_rack(root, cooler_bottles, "CoolerBottles", true, draw_batch)
    _cooler(root)
    for i in range(3):
        _box(root, Vector3(4.7, 0.29 + i * 0.56, 1.50), Vector3(1.02, 0.53, 0.83), WOOD, "wood", true)
        for j in range(4):
            _box(root, Vector3(4.30 + j * 0.26, 0.30 + i * 0.56, 1.94),
                Vector3(0.17, 0.36, 0.025), PAPER, "wood")
    # Cardboard cartons are placed along the wall, away from entry and witness.
    for i in range(3):
        _box(root, Vector3(2.6 + i * 0.75, 0.35, 4.7), Vector3(0.67, 0.70, 0.63),
            Color(0.58, 0.47, 0.31), "paper", true)

# Keep shelf and cooler batches separate so they can be culled independently.
# Geometry/material are taken from the same authored seven-piece bottle.
static func _bottle_rack(root: Node3D, palettes: Array, label: String, lettered: bool, draw_batch: Callable) -> void:
    for variant in palettes.size():
        var origins: Array = palettes[variant]
        if origins.is_empty():
            continue
        var template := Node3D.new()
        _bottle_parts(template, variant)
        for i in template.get_child_count():
            var piece := template.get_child(i) as MeshInstance3D
            var poses: Array[Transform3D] = []
            for origin: Vector3 in origins:
                var pose := piece.transform
                pose.origin += origin
                poses.append(pose)
            draw_batch.call(root, label+str(variant)+"Part"+str(i), piece.mesh, piece.material_override, poses)
        template.free()
        if lettered:
            for origin: Vector3 in origins:
                P.text(root,origin+Vector3(0,-0.014,0.083),"橘" if variant%2 else "柠",0.048,P.IVORY)

static func _bottle_parts(bottle: Node3D, variant: int) -> void:
    var shade := Color("215c40") if variant % 2 == 0 else Color("aa4e21")
    P.cylinder(bottle,Vector3.ZERO,0.079,0.237,shade,"glass",0.077,14)
    P.cylinder(bottle,Vector3(0,0.154,0),0.077,0.074,shade,"glass",0.029,14)
    P.cylinder(bottle,Vector3(0,0.223,0),0.029,0.068,shade,"glass")
    P.cylinder(bottle,Vector3(0,0.257,0),0.037,0.026,P.BRASS if variant%2 else P.RED,"steel")
    P.cylinder(bottle,Vector3(0,-0.014,0),0.081,0.115,Color("e2cf9a"),"paper", -1, 14)
    P.cylinder(bottle,Vector3(0,-0.014,0),0.082,0.066,P.RED if variant%2 else P.TEAL,"paper", -1, 14)
    P.cylinder(bottle,Vector3(0,-0.128,0),0.081,0.023,shade,"glass",-1,14)

static func _dry_goods(root: Node3D, at: Vector3, index: int) -> void:
    var tints := [Color("b05732"),Color("297173"),Color("969044"),Color("a23625"),Color("cc8e3f")]
    var tag: Color = tints[(index + index/5) % 5]
    var stock := P.group(root,"",at,sin(index*2.6)*0.14)
    if index % 4 == 0:
        # Stacked tins on the shelf beside printed cartons.
        for i in 2:
            P.cylinder(stock,Vector3(0,0.105+0.214*i,0),0.132,0.205,tag,"paper")
            P.cylinder(stock,Vector3(0,0.106+0.214*i,0),0.133,0.085,P.IVORY,"paper")
            P.cylinder(stock,Vector3(0,0.203+0.214*i,0),0.137,0.016,P.BRASS,"steel")
            P.text(stock,Vector3(0,0.107+0.214*i,0.135),"麦 乳",0.047,P.BLACK)
        return
    var h := 0.32 + (index%3)*0.061
    P.box(stock,Vector3(0,h*0.5,0),Vector3(0.26,h,0.207),tag,"paper")
    if index%10>=5:
        Goods.carton(stock,Vector3(0,h*.5,.105),index%4,Vector2(.256,h-.023))
    else:
        P.box(stock,Vector3(0,h*.53,.109),Vector3(.206,.134,.009),P.IVORY,"paper")
        for y in [h-.04,.04]:
            P.box(stock,Vector3(0,y,.107),Vector3(.254,.015,.011),P.IVORY,"paper")
        var label: String = ["桃酥","冰糖","饼干","奶糖","瓜子"][index%5]
        P.text(stock,Vector3(0,h*.53,.116),label,.064,P.BLACK)

static func _cooler(root: Node3D) -> void:
    var ice := P.group(root,"ColdDrinks",Vector3(4.80,0,-1.055))
    # Recessed front with door trim, seals, a strip lamp and ventilation grille.
    for x in [-0.57,0.57]:
        P.box(ice,Vector3(x,1.15,-0.104),Vector3(0.103,1.86,0.31),P.IVORY,"bakelite")
        P.box(ice,Vector3(x*0.91,1.15,0.026),Vector3(0.026,1.86,0.048),P.BLACK,"bakelite")
    for y in [0.55,1.05,1.55]:
        P.box(ice,Vector3(0,y-0.003,-0.109),Vector3(1.08,0.05,0.266),P.IVORY,"bakelite")
    P.box(ice,Vector3(0,0.215,-0.094),Vector3(1.2,0.41,0.31),P.IVORY,"bakelite")
    for j in 5:
        P.box(ice,Vector3(0,0.10+0.05*j,0.068),Vector3(1.02,0.024,0.009),P.BLACK,"bakelite")
    P.box(ice,Vector3(0,2.14,-0.12),Vector3(1.22,0.38,0.39),P.TEAL,"steel")
    P.luminous(P.box(ice,Vector3(0,2.14,0.081),Vector3(1.14,0.30,0.02),P.IVORY,""),Color("a6ebd1"),0.93)
    P.text(ice,Vector3(0,2.14,0.10),"冰  汽  水",0.182,P.BLACK)
    P.line(ice,Vector3(-0.56,0.92,0.11),Vector3(-0.56,1.48,0.11),0.023,P.STEEL)
    for y in [0.92,1.48]:
        P.line(ice,Vector3(-0.56,y,0),Vector3(-0.56,y,0.11),0.023,P.STEEL)
    P.light(ice,Vector3(0,1.32,0.38),Color("98e9d2"),0.70,2.25).light_specular=0.15
    var sign := P.group(root,"PriceList",Vector3(4.59,2.17,-5.71))
    P.box(sign, Vector3.ZERO,Vector3(1.38,1.73,0.09),P.WOOD)
    P.box(sign, Vector3(0,0,0.05),Vector3(1.27,1.63,0.02),P.IVORY,"paper")
    P.text(sign,Vector3(0,0.48,0.071),"夏 令 价",0.214,Color("922f20"))
    P.text(sign,Vector3(0,-0.17,0.073),"冰棍    二角\n汽水    五角\n押瓶    三角",0.147,P.BLACK)

static func _small_goods(root: Node3D) -> void:
    # Enamel mug, dial of the scale and station markings on a pocket radio.
    P.ring(root,Vector3(-0.525,1.32,-2.445),0.075,0.018,P.IVORY,"bakelite").rotation.x=PI/2
    P.cylinder(root,Vector3(-0.67,1.465,-2.44),0.121,0.011,P.RED,"bakelite")
    P.cylinder(root,Vector3(-0.67,1.472,-2.44),0.099,0.01,Color("553721"),"glass")
    P.text(root,Vector3(-0.67,1.31,-2.311),"奖",0.107,P.RED)
    P.cylinder(root,Vector3(-2.95,1.285,-2.17),0.131,0.062,P.IVORY,"paper").rotation.x=PI/2
    P.ring(root,Vector3(-2.95,1.285,-2.133),0.13,0.012,P.BRASS).rotation.x=PI/2
    P.line(root,Vector3(-2.95,1.285,-2.13),Vector3(-2.987,1.372,-2.13),0.009,P.RED,"bakelite")
    for i in 9:
        var a := i*PI/6 - PI/6
        P.box(root,Vector3(-2.95+cos(a)*0.1,1.285+sin(a)*0.1,-2.135),Vector3(0.008,0.019,0.007),P.BLACK).rotation.z=a-PI/2
    P.box(root,Vector3(-1.326,1.456,-2.609),Vector3(0.128,0.054,0.019),P.IVORY,"paper")
    for y in [1.24,1.352]:
        P.cylinder(root,Vector3(-1.321,y,-2.603),0.041,0.039,P.IVORY,"bakelite").rotation.x=PI/2
    P.line(root,Vector3(-1.801,1.558,-2.77),Vector3(-2.036,2.092,-2.77),0.009,P.STEEL,"steel",0.005)
    P.globe(root,Vector3(-2.036,2.092,-2.77),Vector3.ONE*0.022,P.RED)
    Goods.jars(root)
    Goods.shade(root)
    P.box(root,Vector3(-1.82,0.72,-1.63),Vector3(1.21,0.335,0.039),P.IVORY,"paper")
    P.text(root,Vector3(-1.82,0.72,-1.598),"凭 本 结 账",0.157,P.RED)

static func _wall_story(root: Node3D) -> void:
    var at: Vector3 = Landmarks.SHOP_CALENDAR
    _box(root, at + Vector3(0, 0, -0.09), Vector3(0.92, 1.20, 0.09), WOOD, "wood")
    _box(root, at + Vector3(0, 0, -0.025), Vector3(0.81, 1.08, 0.025), PAPER, "paper")
    _text(root, "2003 年\n七 月\n17", at + Vector3(0, 0.04, 0.01), 24,
        Color(0.46, 0.25, 0.18))
    _box(root, Vector3(-1.7, 2.79, -5.61), Vector3(4.5, 0.58, 0.07), GREEN, "wood")
    _text(root, "吉 祥 小 卖 部", Vector3(-1.7, 2.79, -5.54), 32, PAPER)
    _box(root, Vector3(-0.4, 0.74, -1.63), Vector3(0.38, 0.48, 0.025), PAPER, "paper")
    _text(root, "请 勿\n赊 账", Vector3(-0.4, 0.74, -1.60), 16, WOOD)
    # A circular clock faces the aisle, hands frozen at 21:47, no floating time label.
    P.wall_clock(root,Vector3(1.4,2.82,-5.58),47,9,0.323)

static func _lighting(root: Node3D, haunted: bool) -> void:
    # Fluorescent fill, warm counter practical, and the cool street stay distinct.
    for x in [-1.8, 2.4]:
        P.luminous(P.box(root,Vector3(x,3.195,-1.3),Vector3(0.17,0.03,1.6),P.IVORY,""),Color("fff5d5"),1.32)
        _box(root, Vector3(x, 3.24, -1.3), Vector3(0.22, 0.07, 1.65), PAPER, "steel")
        _light(root, Vector3(x, 2.98, -1.3), Color(0.82, 0.91, 0.77),
            1.15 if not haunted else 0.92, 7.2)
    P.light(root, Vector3(-2.4, 2.6, -0.5), Color(1.0, 0.78, 0.48), 1.62, 5.5,true)
    P.light(root, Vector3(1.3,2.66,-3.81), Color("ffb971"),1.56,4.8)
    _light(root, Vector3(-5.0, 2.2, 1.0), Color(0.45, 0.66, 0.72), 0.90, 5.3)

static func _box(root: Node3D, at: Vector3, size: Vector3, tint: Color,
    surface: String, solid: bool = false) -> void:
    Geometry._box(root, at, size, tint, surface, solid)

static func _text(root: Node3D, text: String, at: Vector3, size: int, tint: Color,
    yaw: float = 0.0, pitch: float = 0.0) -> void:
    var label := Label3D.new()
    label.text = text
    label.position = at
    label.rotation.y = yaw
    label.rotation.x = pitch
    label.font = P.Ink.TITLE
    label.font_size = size * 2
    label.pixel_size = 0.0025
    label.modulate = tint
    label.outline_size = 1
    root.add_child(label)

static func _light(root: Node3D, at: Vector3, color: Color, energy: float, reach: float) -> void:
    Geometry._light(root, at, color, energy, reach, false)
