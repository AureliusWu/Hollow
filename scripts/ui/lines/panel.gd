extends "res://scripts/ui/lines/equipment.gd"
## A patch panel with paired keyboard controls, click-to-connect and dragging.
## Names, numbers and pulse lengths stay readable if the sound or motion is off.
const Wiring = preload("res://scripts/lines/patch.gd")
const CORDS := [Color("df624b"),Color("ecc25f"),Color("60ccbe")]
var patch: Wiring
var down := -1
var down_at := Vector2.ZERO
var pointer := Vector2.ZERO
var dragged := false
var ringing := -1

func height_for_mode() -> float:
    return 222 if tiny else 342

func _layout() -> void:
    keys.clear()
    var margin := 27
    var h := 33 if tiny else 49
    var spacing: float=(size.y-h-(43 if tiny else 68))/3.
    var w := minf(252.,size.x*.323)
    for i in 6:
        var x: float = margin if i<3 else size.x-w-margin
        keys.append(Rect2(x,(16 if tiny else 27)+(i%3)*spacing,w,spacing-5))
    w=(size.x-margin*2-20.)/3.
    for j in 3:
        keys.append(Rect2(margin+(w+10)*j,size.y-h-(16 if tiny else 26),w,h))

func jack(id: int) -> Vector2:
    var b:=keys[id]
    return Vector2(b.end.x-(23. if tiny else 34.) if id<3 else b.position.x+(23. if tiny else 34.),b.get_center().y)

func _draw() -> void:
    if keys.size()!=9 or size.x<130 or patch==null:return
    plate()
    var small := tiny or size.x<670
    var font_size := mini(point,16 if small else 21)
    var radius := 12. if small else 19.
    var field := keys[3].position.x-keys[0].end.x-22
    var vcenter := keys[1].get_center().y
    var count := 3-patch.links.count(-1)
    for n in range(-3,4):
        var half := field*(.355-absi(n)*.041)
        draw_line(Vector2(size.x*.5-half,vcenter+n*5),Vector2(size.x*.5+half,vcenter+n*5),DARK,2.5)
    for j in [-1.,1.]:
        for i in 4:
            var x := (size.x-field*.61)*.5
            var y: float=vcenter+j*((23 if tiny else 34)+i*(4 if tiny else 7))
            draw_line(Vector2(x,y),Vector2(x+field*.61,y),DARK,2.5)
    for i in 6:
        var b := keys[i]
        var hot := i==hover or i==down or (i==cursor and has_focus())
        var x := jack(i)
        var picked := i==patch.held
        var paired := i if i<3 else patch.links.find(i-3)
        var linked: bool=paired!=-1 and patch.links[paired]!=-1
        var active: Color=CORDS[paired] if linked else Color("92ac9e")
        round_plate(b,Color("335557") if hot else Color("183235"),AMBER if picked or hot else (active if linked else Color("567374")),2 if picked else 1)
        var offset := 10. if small else 14.
        var label: Rect2
        if i<3:
            label=Rect2(b.position+Vector2(offset,0),Vector2(b.size.x-(50 if small else 81),b.size.y))
            label.size.y*=.5
            lettering(str(i+1)+"   "+str(C.INPUTS[i]),label,font_size,Color.WHITE if contrast else PAPER,true,true)
            label.position.y+=label.size.y-2
            lettering(C.symbols(C.CALLS[C.ROUTES[i]]),label,14 if small else 17,Ink.CYAN,true)
        else:
            var visible_code: bool=patch.readouts[i-3]
            var margin := 45. if small else 71.
            label=Rect2(b.position+Vector2(margin,0.),Vector2(b.size.x-margin-5,b.size.y*.5))
            lettering(str(i+1)+"   "+str(C.OUTPUTS[i-3])+" 孔",label,font_size,Ink.PAPER,true,true)
            label.position.y+=label.size.y-2
            if not visible_code:
                lettering("点按试铃",label,14 if small else 16,Ink.MUTED,true)
            else:
                var bits: Array=C.CALLS[i-3]
                var tag: String=C.symbols(bits)
                lettering(tag,label,14 if small else 17,Ink.CYAN,true)
                if i==ringing and lit>=0:
                    var px := Ink.BODY.get_string_size(tag,HORIZONTAL_ALIGNMENT_LEFT,-1,14 if small else 17).x
                    var f: float=label.position.x+px*(lit+.5)/bits.size()
                    draw_line(Vector2(f-8,label.end.y-2),Vector2(f+8,label.end.y-2),AMBER,3.)
        draw_circle(x,radius+4.,BLACK,true,-1,true)
        draw_circle(x,radius+2.,COPPER,true,-1,true)
        draw_circle(x-Vector2(0,1),radius,BRASS,true,-1,true)
        draw_circle(x,radius*.74,BLACK,true,-1,true)
        draw_arc(x,radius-.87,PI+.18,TAU-.23,25,Ink.PAPER,2.,true)
        if linked:
            draw_circle(x,radius*.51,active,true,-1,true)
        if picked or i==down:
            draw_arc(x,radius+6.,0,TAU,48,AMBER,2.5,true)
    for i in 3:
        if patch.links[i]!=-1:
            _cord(jack(i),jack(int(patch.links[i])+3),CORDS[i],i)
    if dragged and down>=0 and down<6:
        _cord(jack(down),pointer,AMBER,0,true)
    for i in 3:
        cap(i+6,["撤回","全部拔下","验线   %d / 3" % count][i],i+6==hover or (i+6==cursor and has_focus()),i==2)

func _cord(a: Vector2,b: Vector2,tint: Color,order: int,drag := false) -> void:
    var span := (b.x-a.x)*.30
    var bend := (18. if tiny else 32.)+order*4.
    if drag:bend*=.55
    var p := PackedVector2Array()
    for k in 27:
        p.append(a.bezier_interpolate(a+Vector2(span,bend),b+Vector2(-span,bend*1.2),b,k/26.))
    var w := 5. if tiny else 8.
    draw_polyline(p,Color("041515b8"),w+4,true)
    draw_polyline(p,tint.darkened(.23),w,true)
    draw_polyline(p,tint,w*.51,true)
    draw_polyline(p,tint.lightened(.49),1.2,true)
    for end in [a,b]:
        draw_circle(end,w*1.12,BLACK,true,-1,true)
        draw_circle(end,w*.85,tint,true,-1,true)

func activate(index: int) -> void:
    if index in range(6):
        ringing=index if index>=3 else -1
        action.emit("port",index)
    elif index in range(6,9):
        action.emit(["undo","reset","test"][index-6],0)

func _gui_input(event: InputEvent) -> void:
    if event is InputEventMouseMotion:
        _hovering(event.position)
        if down in range(6):
            pointer=event.position.clamp(Vector2(8,8),size-Vector2(8,8))
            dragged=dragged or pointer.distance_to(down_at)>6.
            queue_redraw()
        return
    if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
        var slot := at(event.position)
        if event.pressed:
            grab_focus()
            down=slot
            down_at=event.position
            dragged=false
        elif down>=0:
            var previous:=down
            down=-1
            if dragged and previous<6 and slot in range(6) and (slot<3)!=(previous<3):
                cursor=slot
                ringing=maxi(previous,slot)
                action.emit("bridge",mini(previous,slot)*3+maxi(previous,slot)-3)
            elif previous==slot:
                _mouse_click(slot)
            dragged=false
        queue_redraw()
        accept_event()
        return
    if event is InputEventKey and event.pressed and not event.echo and cursor<6:
        match event.keycode:
            KEY_LEFT: cursor=cursor%3
            KEY_RIGHT: cursor=cursor%3+3
            KEY_UP: cursor=posmod(cursor-1,3)+(3 if cursor>=3 else 0)
            KEY_DOWN: cursor=6+cursor/3 if cursor%3==2 else cursor+1
            _:
                super._gui_input(event)
                return
        accept_event()
        queue_redraw()
        return
    super._gui_input(event)
