extends SceneTree
var out:=OS.get_environment("H5Q_OUT").replace("\\","/")
var phase:=OS.get_environment("H5Q_PHASE")
var failure:=false
var checks:=0
func _initialize() -> void:
	call_deferred("run")
func tick(n:int=4) -> void:
	for i in n: await process_frame
func test(ok:bool,msg:String)->bool:
	if ok:
		checks+=1
		print("QA_OK ",msg)
	else:
		failure=true
		push_error("QA_FAILED "+msg)
	return ok
func ev(code:Key,down:bool,alt:=false,ech:=false)->void:
	var e:=InputEventKey.new()
	e.keycode=code;e.physical_keycode=code;e.pressed=down;e.alt_pressed=alt;e.echo=ech
	Input.parse_input_event(e)
func key(code:Key,alt:=false) -> void:
	ev(code,true,alt);await tick(2);ev(code,false,alt);await tick(3)
func choose(word:String)->bool:
	for n in current_scene.find_children("*","Button",true,false):
		if n.is_visible_in_tree() and not n.disabled and n.text.contains(word):
			n.grab_focus()
			await tick()
			await key(KEY_ENTER)
			await tick(12)
			print("QA_CHOOSE ",word)
			return true
	return test(false,"expected visible action: "+word)
func shot(label:String)->void:
	await tick(4)
	await RenderingServer.frame_post_draw
	var im:=root.get_texture().get_image()
	test(im!=null and not im.is_empty() and im.save_png(out.path_join(phase+"_"+label+".png"))==OK,"framebuffer "+label+" "+str(im.get_size()))
func onscene(path:String)->bool:
	for i in 240:
		if current_scene and current_scene.scene_file_path=="res://scenes/"+path+".tscn":
			await tick();return true
		await process_frame
	return test(false,"main scene not reached: "+path)
func shrine()->void:
	var g=current_scene
	var actor:CharacterBody3D=g.get_node("Player")
	var eye:Camera3D=actor.get_node("Camera3D")
	var pos:=Vector3(-0.22,1.01,-23.4)
	var target:=Vector3(-0.32,2.65,-31.4)
	actor.set_physics_process(false)
	actor.set_process_unhandled_input(false)
	actor.position=pos;actor.velocity=Vector3.ZERO;actor.rotation=Vector3.ZERO
	eye.rotation=Vector3.ZERO;eye.look_at(target)
	await tick(24)
	print("QA_CAMERA actor=",actor.global_position," eye=",eye.global_position," target=",target," fov=",eye.fov," root=",root.size," viewport=",root.get_visible_rect())
	await shot("shrine")
	var marks:=[]
	for n in g.find_children("*","Label3D",true,false):
		var t:String=n.text
		if (t.contains("勿") or t.contains("封") or t.contains("怀声祠") or t.strip_edges() in ["应","夜","名","声","静","听","應","聲","聽"]) and n.global_position.distance_to(Vector3(0,2,-31.35))<5:
			marks.append([t,n.global_position,n.font_size])
	print("QA_SHRINE_LABELS ",marks)
	if phase!="v4":
		var gate=g.find_child("ShrineGateway",true,false)
		if not test(is_instance_valid(gate),"real shrine mesh group present"):return
		var counts:Dictionary={}
		for mesh in gate.find_children("*","MeshInstance3D",true,false):
			if not mesh.mesh:continue
			for i in mesh.mesh.get_surface_count():
				var mat=mesh.get_active_material(i)
				if mat is BaseMaterial3D and mat.albedo_texture!=null:
					var path:String=mat.albedo_texture.resource_path
					if not path.is_empty():counts[path]=int(counts.get(path,0))+1
		if test(counts.has("res://assets/surfaces/town_limewash_albedo.webp") and counts.has("res://assets/surfaces/shrine_lacquer_albedo.webp"),"two GPT textures bound to live shrine geometry"):
			print("QA_LIVE_MATERIALS ",counts)
		var pos0:=Vector3.ZERO
		for c in ["LeftCouplet","RightCouplet"]:
			var paper=gate.find_child(c,true,false)
			if not test(is_instance_valid(paper),"independent paper "+str(c)): continue
			var found=false
			for l in paper.find_children("*","Label3D",true,false):
				var expect="勿\n应\n夜\n名" if c=="LeftCouplet" else "封\n声\n静\n听"
				if l.text==expect and l.autowrap_mode==TextServer.AUTOWRAP_OFF:
					found=true
					if c=="LeftCouplet":pos0=l.global_position
					elif not test(l.global_position.x>pos0.x+2 and absf(l.global_position.y-pos0.y)<.03,"papers flank door at matched heights"):pass
			test(found,str(c)+" four characters, one column, no wrap")

class Watcher extends Node:
	func _input(evt:InputEvent)->void:
		if evt is InputEventMouseMotion and evt.device not in [717,772] and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
			get_viewport().set_input_as_handled()
func fs(s:String)->void:
	var scene=current_scene
	var state:=root.mode
	var rect:=Rect2i(root.position,root.size)
	await key(KEY_ENTER,true)
	await tick(12)
	var mode1:=root.mode
	var native1:=DisplayServer.window_get_mode()
	var real_full:=DisplayServer.window_get_size()
	var screen:=DisplayServer.screen_get_size(DisplayServer.window_get_current_screen())
	await key(KEY_ENTER,true)
	await tick(12)
	test(mode1 in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN] and native1 in [DisplayServer.WINDOW_MODE_FULLSCREEN,DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN] and real_full==screen and root.mode==state and current_scene==scene and root.size==rect.size and root.position.distance_to(rect.position)<3,s+" native "+str(real_full)+" display="+str(screen)+" mode "+str(state)+"->"+str(mode1)+"->"+str(root.mode)+" saved rect="+str(rect)+" result="+str(Rect2i(root.position,root.size)))
func jumpcheck(s:String)->void:
	var a:CharacterBody3D=current_scene.get_node("Player")
	for i in 45: await physics_frame
	var y:=a.position.y
	var apex:=y
	var flights:=0
	var airborne:=false
	var lastv:=0.0
	var impulse2:=false
	ev(KEY_SPACE,true)
	for i in 100:
		await physics_frame
		if not a.is_on_floor() and not airborne:flights+=1
		airborne=not a.is_on_floor()
		apex=maxf(apex,a.position.y)
		if i==5:ev(KEY_SPACE,false)
		if i==8:ev(KEY_SPACE,true)
		if i==18:ev(KEY_SPACE,true,false,true)
		if i>3 and a.velocity.y>lastv+.25 and a.velocity.y>1.0:impulse2=true
		lastv=a.velocity.y
	ev(KEY_SPACE,false);await tick(2)
	test(flights==1 and a.is_on_floor() and apex-y>.35 and apex-y<.8 and not impulse2 and absf(a.position.y-y)<.03,s+" jump ground="+str(y)+" peak="+str(apex)+" end="+str(a.position.y)+" flights="+str(flights)+" second_impulse="+str(impulse2))
func minimap(s:String)->void:
	var a:CharacterBody3D=current_scene.get_node("Player")
	var map=current_scene.find_child("SurveyMiniMap",true,false)
	if not test(is_instance_valid(map) and map.is_visible_in_tree() and map._zone=="street" and map.position.x>640,s+" street map visible top right"):return
	var init:Vector2=map._at
	var face:Vector2=map._forward
	ev(KEY_W,true)
	for i in 9:await physics_frame
	ev(KEY_W,false)
	var mot:=InputEventMouseMotion.new();mot.device=717;mot.screen_relative=Vector2(110,0)
	Input.parse_input_event(mot);await tick(14)
	var relocated:float=init.distance_to(map._at)
	test(relocated>.10 and map._at.distance_to(Vector2(a.position.x,a.position.z))<.1 and face.dot(map._forward)<.995,s+" map follows W & look: movement="+str(relocated)+" heading "+str(face)+"->"+str(map._forward))
func modaljump(s:String,side:bool)->void:
	var a:CharacterBody3D=current_scene.get_node("Player")
	var map=current_scene.find_child("SurveyMiniMap",true,false)
	await key(KEY_J);await tick(5)
	if not test(not a.can_move and not map.is_visible_in_tree(),s+" journal modal hides map and locks movement"):return
	var y:=a.position.y
	var peak:=y
	var f:=root.gui_get_focus_owner();if f: f.release_focus()
	ev(KEY_SPACE,true)
	for i in 33:
		await physics_frame;peak=maxf(peak,a.position.y)
	ev(KEY_SPACE,false);await tick()
	test(peak-y<.02,s+" no jump behind journal, displacement="+str(peak-y))
	if side: await choose("回到现场")
	else:await key(KEY_ESCAPE)
func savedir()->String:return OS.get_user_data_dir()
var savehash:=""
func existing_wall()->void:
	var a:CharacterBody3D=current_scene.get_node("Player")
	var home:=a.position
	var safe:Vector3=a.safe_position
	var yaw:=a.rotation.y
	a.position=Vector3(-3.8,1.01,-28.45);a.safe_position=a.position;a.rotation.y=0;a.velocity=Vector3.ZERO
	for i in 12:await physics_frame
	ev(KEY_W,true)
	for i in 75:await physics_frame
	var contact:=a.position
	for i in 30:await physics_frame
	var final:=a.position
	ev(KEY_W,false);await tick(3)
	test(contact.z < -30.6 and final.z > -31.65 and absf(contact.z-final.z)<0.05 and a.is_on_floor(),"ACTUAL existing shrine facade, physical W held into wall at x=-3.8: "+str(contact)+" -> "+str(final))
	a.position=home;a.safe_position=safe;a.rotation.y=yaw;a.velocity=Vector3.ZERO;await tick(4)

func doorstep()->void:
	var g=current_scene
	var actor:CharacterBody3D=g.get_node("Player")
	var prior:=actor.position;var yaw:=actor.rotation.y
	var block:=StaticBody3D.new()
	var col:=CollisionShape3D.new()
	var box:=BoxShape3D.new();box.size=Vector3(1.8,.40,.32)
	col.shape=box;block.add_child(col);g.add_child(block);block.position=Vector3(0,.20,14.0)
	actor.position=Vector3(0,1.0,15.3);actor.rotation.y=0;actor.velocity=Vector3.ZERO
	for i in 25:await physics_frame
	ev(KEY_W,true)
	for i in 30:await physics_frame
	var blocked:=actor.position.z
	ev(KEY_SPACE,true)
	for i in 41:await physics_frame
	ev(KEY_SPACE,false);ev(KEY_W,false)
	for i in 16:await physics_frame
	var after:=actor.position.z
	test(blocked>14.36 and after<13.60 and actor.is_on_floor(),"controlled 0.40m sill in live level: walking stopped z="+str(blocked)+", Space+W passed z="+str(after)+" (QA-only collider)")
	block.queue_free();actor.position=prior;actor.rotation.y=yaw;actor.velocity=Vector3.ZERO
	await tick(3)

func field(actor:CharacterBody3D, start:Vector3, target:Vector3) -> void:
	actor.global_position=start
	actor.safe_position=start
	actor.velocity=Vector3.ZERO
	actor.reset_physics_interpolation()
	for i in 15: await physics_frame
	var eye:=actor.get_node("Camera3D") as Camera3D
	var d:=target-eye.global_position
	actor.rotation.y=atan2(-d.x,-d.z)
	eye.rotation.x=atan2(d.y,Vector2(d.x,d.z).length())
	await tick(4)
func check_sitting(g)->void:
	var a:CharacterBody3D=g.person
	var target:=Vector3(2.61,.554,-4.00)
	# In the narrow aisle behind the console. Aim at the actual original upholstered surface.
	var approach:=[Vector3(1.65,.92,-3.71),Vector3(3.38,.96,-3.53),Vector3(3.33,.96,-3.67),Vector3(1.84,.96,-3.44),Vector3(1.87,.96,-3.83),Vector3(2.60,.96,-3.33)]
	for pos in approach:
		await field(a,pos,target)
		if not a.seat_focus().is_empty():break
	if not test(not a.seat_focus().is_empty(),"real radio chair in unoccluded 2m aim (HUD "+g.prompt.text+") from "+str(a.position)):return
	var p0:=a.position
	var eye0:float=a.eyes.global_position.y
	await shot("radio-chair-approach")
	await key(KEY_E)
	var chair_y:float=a.eyes.global_position.y
	test(a.is_seated() and (a.get_node("CollisionShape3D").shape as CapsuleShape3D).height < 1.0 and absf(chair_y-(.555+.41+.018+.31))<.025 and chair_y<eye0,"E sits, live physical eye lowers: %.3f -> %.3f"%[eye0,chair_y])
	var pos1:=a.position
	ev(KEY_W,true)
	for i in 18:await physics_frame
	ev(KEY_W,false)
	test(pos1.distance_to(a.position)<.01,"W cannot walk through furniture when seated")
	await shot("radio-chair-seated")
	await key(KEY_SPACE)
	for i in 25:await physics_frame
	test(not a.is_seated() and a.is_on_floor() and a.position.distance_to(p0)<.17,"Space stands on free floor, not in furniture")
	test(g.world.get_node_or_null("RadioSet/OperatorSeatCanvas")!=null and g.world.get_node_or_null("RadioSet/SparePatchCable")!=null and g.world.get_node_or_null("RadioSet/NightShiftEnamelCup")!=null,"actual station contains patched upholstery + cup + cable")
	var cloth=g.world.get_node("RadioSet/OperatorSeatCanvas").material_override.albedo_texture
	test(cloth.resource_path=="res://assets/surfaces/hs_handmended_canvas_albedo.webp","authored canvas bound in live mesh")
func run()->void:
	if not test(DisplayServer.get_name()!="headless" and OS.get_user_data_dir().replace("\\","/").to_lower().begins_with(out.to_lower()+"/profile-"),"isolated rendered run"):quit(2);return
	print("QA_START ",Engine.get_version_info().string," ",RenderingServer.get_video_adapter_name()," ",RenderingServer.get_current_rendering_method()," ",OS.get_user_data_dir()," root=",root.size)
	AudioServer.set_bus_mute(0,true)
	change_scene_to_file(str(ProjectSettings.get_setting("application/run/main_scene")))
	if not await onscene("title"):quit(3);return
	root.add_child(Watcher.new())
	await shot("title")
	await fs("title")
	if not await choose("开始调查") or not await onscene("main"):quit(3);return
	if not await choose("继续"):quit(3);return
	var g=current_scene
	var a:CharacterBody3D=g.get_node("Player")
	var next1:String=g.objective_label.text
	test(next1.contains("下一步") and (next1.contains("告示") or next1.contains("寻人")),"main question + actionable first object: "+next1)
	test(g.find_child("PatchedMailPannier",true,false)!=null,"street roadster carries actual model")
	await shot("main-arrival")
	await jumpcheck("main")
	await existing_wall()
	await minimap("main")
	await modaljump("main",false)
	await field(a,Vector3(-3.9,1.01,14),Vector3(-4.55,1.50,12.13))
	await key(KEY_E);await tick(10)
	if not test(FileAccess.file_exists("user://case01-v3.json") and g.collected.size()==1,"real E archived the poster and created independent save"):quit(4);return
	if not await choose("继续"):quit(4);return
	await tick(8)
	var next2:String=g.objective_label.text
	test(next2!=next1 and next2.contains("下一步"),"reading poster changes actual HUD action: "+next2)
	await shot("main-after-evidence")
	await key(KEY_ESCAPE)
	if not await choose("返回标题") or not await onscene("title"):quit(4);return
	var savehash:=FileAccess.get_sha256("user://case01-v3.json")
	if not await choose("第二声铃") or not await onscene("second_bell") or not await choose("接过录音盒"):quit(5);return
	g=current_scene;a=g.person
	test(g.stage=="walk" and g.status.text.contains("屋檐") and g.status.text.contains("下一步"),"actual side case opens with different errand")
	var goal:String=g.status.text
	await field(a,Vector3(-3.18,1.01,3.4),Vector3(-4.13,1.34,3.40))
	print("SIDE_AIM ",g.aimed())
	await key(KEY_E);await tick(10)
	test(g.stage=="inspect" and g.state.found.is_empty(),"finding closed folder does not give unexamined evidence")
	if not await choose("翻开夹页"):quit(6);return
	test(g.state.found.size()==1 and g.stage=="evidence","actually reading the folder registers exactly one side original")
	await shot("side-exhibit")
	if not await choose("合上原件"):quit(6);return
	test(g.status.text!=goal and g.status.text.contains("广播站"),"side guide now sends player to radio office: "+g.status.text)
	await key(KEY_M);await tick(8)
	test(g.stage!="walk","M opens actual side route, not decor")
	await shot("side-map")
	await key(KEY_ESCAPE);await tick(5)
	if g.stage!="walk": await choose("回到现场")
	await field(a,Vector3(3.40,1.01,-8),Vector3(4.85,1.20,-8))
	await key(KEY_E);await tick(20)
	if not test(g.zone=="radio" and g.find_child("SurveyMiniMap",true,false)._zone=="radio","physical E at doorway -> radio interior"):quit(7);return
	await check_sitting(g)
	test(FileAccess.file_exists("user://second-bell-v1.cfg") and not savehash.is_empty() and FileAccess.get_sha256("user://case01-v3.json")==savehash,"side evidence + seating did not mutate main save bytes")
	print("QA_DONE checks=",checks," errors=",failure)
	quit(9 if failure else 0)
