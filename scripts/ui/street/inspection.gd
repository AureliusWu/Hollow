extends Control
## Isolated, on-demand 3D close-up. No viewport continuously mirrors the main
## game. The original observation depends on pose, independently of frame rate.
const P = preload("res://scripts/sets/prop.gd")
const S = preload("res://scripts/sets/street_props.gd")
const Glass = preload("res://scripts/sets/side_window.gd")
const Ink = preload("res://scripts/ui/ink.gd")
signal move(delta: int)
var view: SubViewport
var cam: Camera3D
var panel: TextureRect
var model: Node3D
var rail: Node3D
var assembly: Node3D
var legend: Label
var title: Label
var kind := ""
var motion := true
var bold := false
var spin: Tween
var pose := -1
var zoom := false

func setup(key: String, reduce: bool, contrast: bool) -> void:
    kind=key
    motion=not reduce
    bold=contrast
    set_meta("inspection",true)
    clip_contents=true
    mouse_filter=Control.MOUSE_FILTER_STOP
    mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
    view=SubViewport.new()
    view.size=Vector2i(684,684)
    view.own_world_3d=true
    view.render_target_update_mode=SubViewport.UPDATE_ONCE
    view.msaa_3d=Viewport.MSAA_2X
    view.gui_disable_input=true
    add_child(view)
    panel=TextureRect.new()
    panel.texture=view.get_texture()
    panel.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    panel.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
    add_child(panel)
    title=Ink.label(self,"",16,Ink.GOLD,true)
    title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    legend=Ink.label(self,"",15,Ink.PAPER)
    legend.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    var env:=Environment.new()
    env.background_mode=Environment.BG_COLOR
    env.background_color=Color("11282b")
    env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color=Color("cde2ea")
    env.ambient_light_energy=.59 if not bold else .85
    cam=Camera3D.new()
    cam.environment=env
    cam.near=.012
    cam.far=8.
    view.add_child(cam)
    cam.current=true
    var sun:=DirectionalLight3D.new()
    sun.rotation_degrees=Vector3(-28.,-33.,0.)
    sun.light_color=Color("ffe1ba")
    sun.light_energy=.78 if kind=="bowl" else 1.12
    view.add_child(sun)
    assembly=P.group(viewer(),"Survey",Vector3.ZERO)
    if kind=="wheel":
        title.text="吉祥小卖部    /    前叉"
        cam.fov=43.
        cam.position=Vector3(0,0,1.056)
        model=S.wheel(assembly,Vector3.ZERO)
        _fork()
        P.light(assembly,Vector3(-.245,.317,.379),S.WARM,.46,.865)
    elif kind=="bowl":
        env.ambient_light_energy=.43
        title.text="怀声祠    /    缺口碗"
        cam.fov=37.
        cam.position=Vector3(0,.012,.421)
        model=P.group(assembly,"Pivot",Vector3.ZERO)
        S.bowl(model,Vector3(0,-.047,0),false,true)
        P.light(assembly,Vector3(.098,.174,.207),Color("ffe299"),.056,.526)
        P.light(assembly,Vector3(-.133,-.149,.118),Color("83c6da"),.031,.475)
    else:
        title.text="西埠侧窗    /    现场复原"
        cam.fov=76.
    resized.connect(_arrange)
    _arrange()

func viewer() -> Node3D:
    var scene:=Node3D.new()
    view.add_child(scene)
    return scene

func _fork() -> void:
    # The bright slit immediately above the hub is clear only when its
    # brass plate rotates between the fork and the two curved dust shields.
    for s in [-1.,1.]:
        P.line(assembly,Vector3(s*.076,-.012,.11),Vector3(s*.172,.388,.098),.018,S.ENAMEL)
        P.line(assembly,Vector3(s*.078,.084,.122),Vector3(s*.076,.118,.122),.006,S.CHALK)
        P.line(assembly,Vector3(s*.156,.303,.104),Vector3(s*.164,.35,.104),.019,S.RED)
        for i in 6:
            var a: float=(i+.5)*PI/8.+PI*.263
            var shell:=P.box(assembly,Vector3(s*sin(a)*.101,cos(a)*.101,.09),Vector3(.067,.071,.016),S.IRON,"steel")
            shell.rotation.z=s*(PI/2.-a)
            P.globe(assembly,Vector3(s*sin(a)*.101,cos(a)*.101,.102),Vector3(.01,.01,.006),P.BRASS)
    P.cylinder(assembly,Vector3(0,-.009,.109),.062,.023,S.ENAMEL,"steel").rotation.x=PI/2.
    P.cylinder(assembly,Vector3(0,0,.127),.029,.029,P.BRASS,"brass",-1,6).rotation.x=PI/2.

func _arrange() -> void:
    if not is_instance_valid(panel): return
    var top:=31. if size.y>260. else 25.
    panel.position=Vector2(0,top)
    panel.size=Vector2(size.x,maxf(1.,size.y-top*2.))
    title.position=Vector2(0,2)
    legend.position=Vector2(0,size.y-top+2)
    title.size=Vector2(size.x,top-4.)
    legend.size=title.size
    for label in [title,legend]:
        label.add_theme_font_size_override("font_size",13 if size.x<304 or size.y<260 else 16)
    queue_redraw()

func _draw() -> void:
    draw_rect(Rect2(Vector2.ZERO,size),Color("0e2325"))
    draw_rect(Rect2(Vector2.ZERO,size),Ink.GOLD if bold else Ink.LINE,false,1.2)
    var arm:=minf(size.x,size.y)*.071
    for x in [1.,-1.]:
        for y in [1.,-1.]:
            var v:=Vector2(7 if x>0 else size.x-7,7 if y>0 else size.y-7)
            draw_line(v,v+Vector2(arm*x,0),Ink.GOLD,1.)
            draw_line(v,v+Vector2(0,arm*y),Ink.GOLD,1.)

func _gui_input(event: InputEvent) -> void:
    if event is InputEventMouseButton and event.pressed:
        if event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
            accept_event()
            move.emit(-1 if event.button_index==MOUSE_BUTTON_RIGHT or event.position.x<size.x*.5 else 1)

func show_tube(enlarged: bool) -> void:
    if kind!="wheel": return
    if not is_instance_valid(rail):
        rail=S.top_tube(assembly.get_parent(),Vector3.ZERO,true)
        P.light(rail,Vector3(-.094,.135,.224),Color("ffdfae"),.15,.495)
    if spin and spin.is_valid(): spin.kill()
    assembly.visible=false
    rail.visible=true
    cam.position=Vector3(0.,-.009,.452)
    cam.fov=27. if enlarged else 47.
    title.text="吉祥小卖部    /    上管下侧"
    legend.text="旧布下的烙号    ·    转一档回到前轮"
    view.render_target_update_mode=SubViewport.UPDATE_ONCE

func readback(id: String, enlarged: bool) -> void:
    # Read-only reproduction of a previously observed pose. Never
    # creates a fact or modifies a still-open on-site arrangement.
    match id:
        "bike.frame":
            show_tube(enlarged)
            legend.text="上管下侧   ·   右边是月牙凹痕"
        "bike.rim":
            rotate_to(0,enlarged)
            legend.text="轮毂上方    /    铆接铜片"
        "bowl.mark": rotate_to(3,enlarged)
        _: glass(id in ["seat.right","seat.outside"],id=="seat.dark",id=="seat.outside",enlarged)

func rotate_to(step: int, enlarged: bool) -> void:
    if kind=="glass": return
    var wheel:=kind=="wheel"
    if is_instance_valid(rail):
        assembly.visible=true
        rail.visible=false
        title.text="吉祥小卖部    /    前叉"
        cam.position.z=1.056
    var target: float=(-step*TAU/8.) if wheel else [.36,-.127,-.867,-PI/2.][step]
    var axis: String="rotation:z" if wheel else "rotation:x"
    var now: float=model.rotation.z if wheel else model.rotation.x
    zoom=enlarged
    cam.fov=(17. if zoom else 43.) if wheel else (23. if zoom else 37.)
    cam.position.y=(.061 if zoom else 0.) if wheel else .012
    legend.text=("齿位 %d / 8    ·    取两道白漆之间"%(step+1)) if wheel else ["缺口朝上","两枚补钉","沿裂口向下","翻到底圈"][step]
    if spin and spin.is_valid(): spin.kill()
    if motion and pose!=-1 and step!=pose and is_inside_tree():
        spin=create_tween()
        spin.tween_method(_apply.bind(axis),now,now+angle_difference(now,target),.218).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
    else:
        _apply(target,axis)
    pose=step

func _apply(value: float, axis: String) -> void:
    model.set_indexed(NodePath(axis),value)
    view.render_target_update_mode=SubViewport.UPDATE_ONCE

func glass(right: bool, covered: bool, outside: bool, enlarged: bool) -> void:
    if is_instance_valid(model):
        assembly.remove_child(model)
        model.queue_free()
    model=P.group(assembly,"Window",Vector3.ZERO)
    Glass.build(model,covered,outside,true)
    Glass.place_image(model,right)
    var x:=Glass.STEP if right else 0.
    cam.position=Vector3(x,Glass.EYE,1.)
    cam.rotation.y=atan2(x-.14,1.)
    cam.fov=44. if enlarged else 69.
    legend.text=("缺角砖" if right else "白砖")+"  /  "+("遮灯" if covered else "亮灯")+"  /  "+("檐下" if outside else "屋内")
    view.render_target_update_mode=SubViewport.UPDATE_ONCE
