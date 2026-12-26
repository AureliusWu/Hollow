extends Control
## Mechanical display. The meter follows the in-game music bus alone.
const Ink = preload("res://scripts/ui/ink.gd")
const Reel = preload("res://scripts/sound/reel.gd")
const PAPER = preload("res://assets/paintings/survey.png")
const RUST := Color("b94b30")
const GEAR := Color("dfd7bd")
const VOID := Color("10191b")
var player: Reel
var reduced := false
var meter := 0.0
var _clock := 0.0
var _music_bus := -1

func setup(deck: Reel, still: bool) -> void:
    player = deck
    reduced = still
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    _music_bus = AudioServer.get_bus_index(deck.bus)
    custom_minimum_size.y = 134.0
    texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func _process(delta: float) -> void:
    _clock += delta
    if _clock < (0.35 if reduced else 0.033):
        return
    if not reduced and _music_bus >= 0:
        var db := maxf(AudioServer.get_bus_peak_volume_left_db(_music_bus,0),AudioServer.get_bus_peak_volume_right_db(_music_bus,0))
        var peak := clampf((db+56.0)/51.0,0.0,1.0) if player.playing and not player.paused else 0.0
        meter = maxf(peak, meter - _clock * 1.45)
    _clock = 0.0
    queue_redraw()

func _draw() -> void:
    if not is_instance_valid(player) or player.stream == null:
        return
    var t := player.position_seconds()
    var total := player.stream.get_length()
    var progress := t / maxf(total,0.1)
    var area := Rect2(0,0,size.x,size.y)
    draw_rect(area,Color("091215"))
    draw_rect(area,Ink.LINE,false,1.0)
    var pos := Vector2(13,11)
    var face := Rect2(pos,Vector2(205,112))
    draw_texture_rect_region(PAPER,face,Rect2(657,70,562,314))
    draw_rect(Rect2(pos+Vector2(0,23),Vector2(205,8)),RUST)
    draw_rect(Rect2(pos+Vector2(0,33),Vector2(205,2)),RUST)
    draw_rect(Rect2(pos+Vector2(0,38),Vector2(205,47)),Color("26302f"))
    for i in [0,1]:
        var hub := pos + Vector2(54+97*i,62)
        var fraction := progress if i == 1 else (1.0-progress)
        var radius := sqrt(13*13+fraction*(26*26-13*13))
        var theta := 0.25 if reduced else t*2.3*21/radius
        _wheel(hub,radius,theta)
    draw_rect(Rect2(pos+Vector2(88,55),Vector2(29,15)),Color("aa9164"))
    draw_rect(Rect2(pos+Vector2(89,56),Vector2(27,13)),VOID)
    for i in 5:
        var line := pos+Vector2(92+i*5,59)
        draw_line(line,line+Vector2.DOWN*(7 if i==2 else 4),GEAR,1)
    draw_string(Ink.BODY,pos+Vector2(8,17),"HS      /      0%d"%[player.current+1],0,-1,13,VOID)
    draw_string(Ink.BODY,pos+Vector2(150,17),"STEREO",0,-1,11,VOID)
    draw_string(Ink.TITLE,pos+Vector2(9,105),"怀声镇广播站",0,-1,14,VOID)
    draw_string(Ink.BODY,pos+Vector2(155,105),"2026" if player.current>=10 else "1804",0,-1,13,VOID)
    var x := 238.0
    var item: Array = Reel.TRACKS[player.current]
    draw_string(Ink.TITLE,Vector2(x,33),str(item[0]),0,size.x-x-10,23,Ink.PAPER)
    draw_string(Ink.BODY,Vector2(x,62),str(item[1]),0,size.x-x-10,15,Ink.MUTED)
    var step := (size.x-x-19.0)/30.0
    for i in 30:
        var color := RUST if i>24 else Ink.GOLD
        draw_rect(Rect2(x+i*step,80,step-2,9),color if i < roundi(meter*30) else Color("29403b"))
    var state := "已结束" if player.at_end else ("暂停" if player.paused else "播放")
    if not player.has_output:
        state = "无声"
    draw_string(Ink.BODY,Vector2(x,116),state,0,-1,15,Ink.CYAN)
    draw_string(Ink.BODY,Vector2(x,116),Reel.clock(t)+"    /    "+Reel.clock(total),HORIZONTAL_ALIGNMENT_RIGHT,size.x-x-20,15,Ink.GOLD)

func _wheel(hub: Vector2, radius: float, angle: float) -> void:
    draw_circle(hub,27.5,Color("978e77"),true,-1,true)
    draw_circle(hub,radius,Color("381d10"),true,-1,true)
    draw_circle(hub,13.4,VOID,true,-1,true)
    draw_arc(hub,11.0,0,TAU,32,GEAR,2.7,true)
    for i in 6:
        var axis := Vector2.UP.rotated(angle+TAU*i/6)
        draw_line(hub+axis*7.0,hub+axis*11.0,GEAR,3,true)
