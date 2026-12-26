extends Node3D
## Object sounds are placed in the world, not tied to the UI. A bounded pair
## of players handles overlap; pausing and zone changes drain all pending ticks.
const C = preload("res://scripts/side_cases/catalog.gd")
const Score = preload("res://scripts/sound/soundscape.gd")
const TAKES := {
    "click":preload("res://assets/sound/street/click.wav"),
    "cover":preload("res://assets/sound/street/cover.wav"),
    "seat":preload("res://assets/sound/street/seat.wav"),
    "chime":preload("res://assets/sound/street/chime.wav"),
    "linen":preload("res://assets/sound/street/linen.wav"),
    "hinge":preload("res://assets/sound/street/hinge.wav"),
    "paper":preload("res://assets/sound/v51_ledger_leaf.wav")
}
var emitters: Array[AudioStreamPlayer3D]=[]
var drain:=AudioStreamPlayer3D.new()
var enabled:=false
var zone:=""
var chosen:=0
var ticks:=0
var tick_in:=0.
var soaked:=false
var by_wheel:=false
var rested:=false
var first_turn:=false

func _ready() -> void:
    enabled=preload("res://scripts/sound/output.gd").available()
    for i in 2:
        var player:=AudioStreamPlayer3D.new()
        player.max_distance=6.9
        player.unit_size=1.7
        player.bus=Score.EFFECTS
        player.volume_db=-12.
        add_child(player)
        emitters.append(player)
    drain.bus=Score.AIR
    drain.position=Vector3(12.1,.38,8.19)
    drain.max_distance=6.32
    drain.unit_size=1.57
    drain.volume_db=-8.
    var wet:=Score.STREET.duplicate() as AudioStreamOggVorbis
    wet.loop=true
    drain.stream=wet
    add_child(drain)

func enter(key: String) -> void:
    stop()
    zone=key
    drain.volume_db=-8.
    by_wheel=false
    soaked=false
    rested=false

func stop() -> void:
    ticks=0
    for item in emitters: item.stop()
    drain.stop()

func play(key: String, at: Vector3, pitch := 1., db := -11.) -> void:
    if not enabled or not TAKES.has(key): return
    chosen=1-chosen
    var source:=emitters[chosen]
    source.stream=TAKES[key]
    source.position=at
    source.pitch_scale=pitch
    source.volume_db=db
    source.play()

func turn() -> void:
    ticks=12
    tick_in=0.

func listen(host, dt: float) -> void:
    var pos: Vector3=host.player.global_position
    if host.modal.visible:
        ticks=0
        if drain.playing: drain.stop()
        return
    if zone=="ferry":
        var sitting: bool=host.player.is_seated()
        if sitting and not rested: play("seat",pos,.91,-10.)
        rested=sitting
        return
    if zone!="street": return
    var close:=pos.distance_squared_to(drain.position)<35.
    if close:
        var shade=host.world.get_node_or_null("StreetLife/PostalAwning")
        var sheltered: bool=shade!=null and shade.covers(pos)
        drain.volume_db=move_toward(drain.volume_db,-15. if sheltered else -8.,dt*19.)
    if close and enabled and not drain.playing: drain.play(2.4)
    elif not close and drain.playing: drain.stop()
    var inside:=pos.x>8.09 and pos.x<11.43 and pos.z>1.41 and pos.z<4.57
    if inside and not by_wheel and not first_turn:
        first_turn=true
        if host.world.has_node("Passage"): host.world.get_node("Passage").spin()
        turn()
        host._show_notice("轮圈轻轻转动，棘响渐慢。",2700)
    by_wheel=inside
    if ticks>0:
        tick_in-=dt
        if tick_in<=0.:
            play("click",C.SPOTS["detail.spin"][1],.845+ticks*.023,-22.+ticks*.61)
            ticks-=1
            tick_in=.054+.355*pow(1.-ticks/12.,2.)

func _exit_tree() -> void:
    stop()
    for item in emitters: item.stream=null
    drain.stream=null
