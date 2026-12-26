extends Node3D
const Interiors = preload("res://scripts/sets/interiors.gd")
const Monsoon = preload("res://scripts/sets/monsoon.gd")
const PostOffice = preload("res://scripts/sets/post_office.gd")
const Rig = preload("res://scripts/sets/line_hardware.gd")
const Studio = preload("res://scripts/sets/photo_studio.gd")
const Puddle = preload("res://scripts/sets/puddle.gd")
const Characters = preload("res://scripts/characters.gd")
const TapeDeck = preload("res://scripts/sets/tape_deck.gd")
const RadioSet = preload("res://scripts/radio_set.gd")
const ShopSet = preload("res://scripts/shop_set.gd")
const ShrineSet = preload("res://scripts/shrine_set.gd")
const SchoolSet = preload("res://scripts/school_set.gd")
const OldStreet = preload("res://scripts/sets/old_street.gd")
const FerrySet = preload("res://scripts/sets/ferry.gd")
const TownSet = preload("res://scripts/town_set.gd")
const Landmarks = preload("res://scripts/landmarks.gd")
## The rooms use the same state as the street after the correction.
## Coordinates are in meters; interactable nodes are represented by stable hotspot IDs.
var hotspots: Array[Dictionary] = []
var current_zone: String = "street"
var haunted: bool = false
var resolution := ""
var reduced := false
var found := {}
var quality := 1
var deck: TapeDeck
var bench: Rig
var street_file: RefCounted
# At most one detached exterior per running case. It has no player, ambient
# emitters, cameras, interactable records, receipts or active physics while
# indoors. A changed sign, lighting state or accessibility setting rebuilds it.
var parked_street: Node3D
var street_signature: Array=[]
var reused_street:=false

func _discard_exterior() -> void:
    if is_instance_valid(parked_street):
        parked_street.free()
    parked_street=null

func _exit_tree() -> void:
    _discard_exterior()

var profiling:=OS.get_environment("HOLLOW_PROFILE_DOORS")=="1"
var _phase:=0
var timing: Dictionary={}

func trace(part: String) -> void:
    if not profiling: return
    var t:=Time.get_ticks_usec()
    if part=="":
        timing={}
    else:
        timing[part]=snappedf((t-_phase)/1000.,.01)
    _phase=t

func build_zone(zone: String) -> void:
    trace("")
    current_zone = zone
    reused_street=false
    deck = null
    bench = null
    for child in get_children():
        remove_child(child)
        if child.name=="TownSet" and zone!="street" and street_file!=null:
            _discard_exterior()
            parked_street=child
        else:
            child.queue_free()
    hotspots.clear()
    trace("detach")
    match zone:
        "street":
            _build_street()
        "shop":
            _build_shop()
        "radio":
            _build_radio()
        "shrine":
            _build_shrine()
        "school":
            _build_school()
        "post":
            bench = PostOffice.build(self,found,haunted and resolution.is_empty(),reduced,quality)
            _spot("exit","返回旧街",Landmarks.POST_EXIT)
            _spot("wire_order","阅读试线单",Landmarks.SERVICE_CARD)
            _spot("punch","操作打孔机",Landmarks.WIRE_PUNCH)
            _spot("patch","查看回铃试验台",Landmarks.PATCH_PANEL)
        "studio":
            Studio.build(self,found,reduced)
            _spot("exit", "返回旧街", Landmarks.STUDIO_EXIT)
            _spot("lab_envelope", "拆开取件台上的底片袋", Landmarks.LAB_ENVELOPE)
            _spot("enlarger", "操作放大机", Landmarks.LAB_ENLARGER)
            _spot("lightbox", "在灯箱上比对照片", Landmarks.LAB_LIGHTBOX)
        "ferry":
            FerrySet.build(self, haunted and resolution.is_empty(), reduced)
            _spot("exit", "返回旧街", Landmarks.FERRY_EXIT)
            _spot("ferry_manifest", "查阅渡口夜航登记", Landmarks.FERRY_MANIFEST)
            _spot("ferry_tray", "检索接诊回执", Landmarks.FERRY_TRAY)
        _:
            push_error("Unknown zone: " + zone)
    trace("structure")
    if zone in ["shop", "school", "radio", "ferry"]:
        Interiors.dress(self,zone,haunted and resolution.is_empty(),reduced,quality)
    trace("interior")
    if not reused_street: preload("res://scripts/sets/period_props.gd").build(self,zone)
    if street_file!=null:
        preload("res://scripts/sets/neighbourhood.gd").place(self)
    show_receipt()
    if zone=="street" and street_file!=null and DisplayServer.get_name()!="headless":
        preload("res://scripts/sets/street_detail.gd").finish(self)
    trace("dressing")

func show_receipt() -> void:
    if has_node("LeftReceipt"):
        return
    if (current_zone=="shop" and found.has("wire_home")) or (current_zone=="radio" and found.has("wire_desk")):
        PostOffice.leave_receipt(self,current_zone=="shop")

func _spot(id: String, name: String, pos: Vector3, body: CollisionObject3D = null) -> void:
    var entry := {"id": id, "name": name, "position": pos}
    if body != null:
        entry["target_rid"] = body.get_rid()
    hotspots.append(entry)

func _build_street() -> void:
    var signature:=[haunted,resolution,quality,reduced,found.has("wire_patch"),found.has("coat_account"),street_file!=null]
    if is_instance_valid(parked_street) and street_signature==signature:
        var exterior:=parked_street
        parked_street=null
        add_child(exterior)
        reused_street=true
    else:
        _discard_exterior()
        street_signature=signature
        TownSet.build(self, haunted and resolution.is_empty(), resolution == "end_air")
        FerrySet.facade(get_node("TownSet"))
        OldStreet.build(get_node("TownSet"), haunted and resolution.is_empty(), resolution, street_file!=null)
        preload("res://scripts/sets/street_wayfinding.gd").install(get_node("TownSet"))
        Studio.front(get_node("TownSet"))
        PostOffice.facade(get_node("TownSet"),found)
        PostOffice.tag(get_node("TownSet"))
        Monsoon.dress(get_node("TownSet"),haunted and resolution.is_empty(),not resolution.is_empty(),reduced,found.has("coat_account"))
    var paving: ShaderMaterial = get_node("TownSet/Slate").material_override
    paving.set_shader_parameter("animate", not reduced and resolution.is_empty())
    if quality > 0 and DisplayServer.get_name() != "headless":
        var puddle := Puddle.new()
        add_child(puddle)
        puddle.mount(paving, quality)
    _spot("enter_post","进入邮政所线务间",Landmarks.POST_DOOR)
    _spot("enter_studio", "进入红星照相馆", Landmarks.STUDIO_DOOR)
    _spot("raincoat", "检查檐下的红雨衣", Landmarks.RAINCOAT)
    # Saves use IDs, not positions. Keep targets on their visible object surfaces.
    _spot("poster", "查看寻人启事" if resolution.is_empty() else "查看更正告示", Landmarks.STREET_POSTER)
    _spot("public_phone", "查看公用电话", Landmarks.PUBLIC_PHONE)
    _spot("enter_shop", "进入小卖部", Landmarks.SHOP_DOOR)
    _spot("enter_radio", "进入广播站", Landmarks.RADIO_DOOR)
    _spot("enter_shrine", "进入祠堂", Landmarks.SHRINE_DOOR)
    _spot("enter_school", "进入镇小学", Landmarks.SCHOOL_DOOR)
    _spot("enter_ferry", "进入河埠候船室", Landmarks.FERRY_DOOR)

func _build_shop() -> void:
    ShopSet.build(self, haunted and resolution.is_empty(), reduced)
    trace("shop")
    _spot("exit", "返回街道", Landmarks.SHOP_EXIT)
    _spot("ledger", "翻阅旧账本", Landmarks.SHOP_LEDGER)
    _spot("calendar", "查看墙上旧日历", Landmarks.SHOP_CALENDAR)
    var witness: Node3D = Characters.build(self, "npc_shop", Landmarks.SHOP_WITNESS)
    trace("person")
    _spot("npc_shop", "询问吴婶", Landmarks.SHOP_WITNESS + Vector3(0, 1.42, 0), witness.get_node("Body"))

func _build_radio() -> void:
    # One complete art-directed slice; no legacy greybox boxes underneath it.
    RadioSet.build(self, haunted and resolution.is_empty(),reduced)
    deck = TapeDeck.new()
    deck.build(get_node("RadioSet"), resolution, reduced)
    # Stable hotspot IDs preserve quest logic, dialogue and existing save files.
    _spot("exit", "返回街道", Landmarks.RADIO_EXIT)
    _spot("log", "阅读值班日志", Landmarks.RADIO_LOG)
    _spot("tape", "播放旧录音", Landmarks.RADIO_TAPE)
    _spot("broadcast_notice", "查看停播通知", Landmarks.RADIO_NOTICE)
    var witness: Node3D = Characters.build(self, "npc_radio", Vector3(3.35, 0.0, 0.5))
    _spot("npc_radio", "询问陈站长", Vector3(3.35, 1.42, 0.5), witness.get_node("Body"))

func _build_shrine() -> void:
    ShrineSet.build(self, haunted and resolution.is_empty(), reduced, not resolution.is_empty())
    _spot("exit", "返回街道", Landmarks.SHRINE_EXIT)
    _spot("ritual", "阅读封声残页", Landmarks.SHRINE_RITUAL)
    _spot("tablet", "查看无名牌位", Landmarks.SHRINE_TABLET)

func _build_school() -> void:
    SchoolSet.build(self, haunted and resolution.is_empty(), reduced)
    _spot("exit", "返回街道", Landmarks.SCHOOL_EXIT)
    _spot("school_register", "查阅校务交接簿", Landmarks.SCHOOL_REGISTER)
    _spot("school_notebook", "翻开练声簿", Landmarks.SCHOOL_NOTEBOOK)
