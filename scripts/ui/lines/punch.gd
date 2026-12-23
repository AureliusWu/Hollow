extends "res://scripts/ui/lines/equipment.gd"
## A paper template, its physical registration pin and punch keys.
const STOCK_FIBRE = preload("res://assets/surfaces/hs_paper_albedo.webp")
var bits: Array=[]

func activate(index: int) -> void:
    if index in [0,1]:
        action.emit("cut",index)
    elif index==2:
        action.emit("undo",0)
    elif index==3:
        action.emit("test",0)

func _layout() -> void:
    keys.clear()
    var gap := 7 if tiny else 11
    var w := (size.x-58-3*gap)/4.
    var h := 36 if tiny else 49
    for index in 4:
        keys.append(Rect2(29+index*(w+gap),size.y-h-(17 if tiny else 25),w,h))

func _draw() -> void:
    if size.x<120 or keys.size()!=4:return
    plate()
    var h := 30 if tiny else 45
    var metal := Rect2(35,18 if tiny else 26,size.x*.28,h)
    round_plate(metal,BRASS,Color("efbd74"))
    lettering("样片    /    07 · 17",metal,15 if tiny else 18,INK,false,true)
    var last := Rect2(metal.end.x+15,metal.position.y,size.x-metal.end.x-47,h)
    lettering("先打靠近铆钉的一道    ·    已打 %d / 3" % bits.size(),last,15 if tiny else mini(20,point),Ink.PAPER)
    var y := metal.end.y+(9 if tiny else 24)
    var paper := Rect2(34,y,size.x-68,keys[0].position.y-y-(12 if tiny else 28))
    draw_rect(paper.grow(3),BLACK)
    draw_rect(paper,PAPER)
    draw_texture_rect(STOCK_FIBRE,paper,false,Color(.96,.81,.61,.51))
    var steps := floori((paper.size.x-28.)/16.)
    for j in steps:
        for dy in [6,paper.size.y-6]:
            draw_circle(Vector2(paper.position.x+15.+16*j,paper.position.y+dy),2.3,INK,true,-1,true)
    var rivet := Vector2(54,paper.get_center().y)
    draw_circle(rivet,9,COPPER,true,-1,true)
    draw_circle(rivet,6,BRASS,true,-1,true)
    draw_circle(rivet,3,DARK,true,-1,true)
    for j in 3:
        var center := Vector2(67+(j+.5)*(paper.size.x-66)/3.,paper.get_center().y)
        if j>0:
            var x:=center.x-(paper.size.x-66)/6.
            draw_dashed_line(Vector2(x,paper.position.y+11),Vector2(x,paper.end.y-11),Color("85503580"),1.,4.)
        var unit := minf(10,paper.size.y*.103)
        var wide := .0
        if j<bits.size():
            wide=unit*2.2 if bits[j] else .0
            var hole := center-Vector2(0,unit*1.01)
            draw_line(hole-Vector2(wide,0),hole+Vector2(wide,0),BLACK,2*unit,true)
            for s in [-1.,1.]:
                draw_circle(hole+Vector2(wide*s,0),unit,BLACK,true,-1,true)
            lettering("长" if bits[j] else "短",Rect2(center.x-30,center.y,60,unit*2.84),16 if tiny else 20,INK,false,true)
        else:
            draw_circle(center,unit*1.19,RED if bits.size()==j else COPPER,false,1.4,true)
    for i in 4:
        cap(i,["1   短孔","2   长孔","退一格","核对纸带"][i],i==hover or (i==cursor and has_focus()),i==3)
