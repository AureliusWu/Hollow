extends SceneTree
## Godot physics + real authored furniture. Never opens case saves or a graphics window.
const World = preload("res://scripts/world.gd")
const Walker = preload("res://scripts/player.gd")
const Seat = preload("res://scripts/sets/seat.gd")
const P = preload("res://scripts/sets/prop.gd")
var failed: Array[String] = []
var count := 0
var pen: Node3D
var world
var person

func _initialize() -> void:
    run.call_deferred()

func check(ok: bool, tag: String) -> void:
    count+=1
    if not ok: failed.append(tag)

func ticks(n: int) -> void:
    for _i in n: await physics_frame

func key(k: Key) -> InputEventKey:
    var e:=InputEventKey.new()
    e.keycode=k; e.physical_keycode=k; e.pressed=true
    return e

func point(at: Vector3) -> void:
    var d: Vector3=(at-person.eyes.global_position).normalized()
    person.rotation.y=atan2(-d.x,-d.z)
    person.eyes.rotation=Vector3(asin(d.y),0,0)

func run() -> void:
    if DisplayServer.get_name()!="headless": quit(2); return
    pen=Node3D.new(); root.add_child(pen)
    world=World.new(); pen.add_child(world)
    world.quality=0; world.reduced=true
    person=Walker.new()
    person.collision_layer=2; person.collision_mask=1
    var hull:=CollisionShape3D.new()
    var capsule:=CapsuleShape3D.new()
    capsule.radius=.32; capsule.height=1.8
    hull.name="CollisionShape3D"; hull.shape=capsule; person.add_child(hull)
    var eye:=Camera3D.new()
    eye.name="Camera3D"; eye.position.y=.62; person.add_child(eye)
    pen.add_child(person)
    var cases: Array = [
        ["school",Vector3(-1.70,.92,-.70),Vector3(-2.80,.489,-.70),"木凳",5],
        ["school",Vector3(1.70,.92,-.70),Vector3(2.80,.489,-.70),"木凳",5],
        ["school",Vector3(-1.70,.92,1.70),Vector3(-2.80,.489,1.70),"木凳",5],
        ["school",Vector3(1.70,.92,1.70),Vector3(2.80,.489,1.70),"木凳",5],
        ["school",Vector3(-1.70,.92,3.90),Vector3(-2.80,.489,3.90),"木凳",5],
        ["studio",Vector3(2.79,.92,.94),Vector3(4.00,.70,.94),"坐垫",2],
        ["ferry",Vector3(-3.55,.92,1.96),Vector3(-4.68,.51,1.96),"长椅",4],
        ["ferry",Vector3(3.55,.92,1.96),Vector3(4.68,.51,1.96),"长椅",4],
        ["studio",Vector3(2.79,.92,2.55),Vector3(4.00,.70,2.55),"坐垫",2],
        ["radio",Vector3(1.65,.92,-3.71),Vector3(2.61,.554,-4.00),"值机员",2],
    ]
    for item in cases:
        var room:=str(item[0]); world.build_zone(room)
        person.global_position=item[1]; person.velocity=Vector3.ZERO
        await ticks(12)
        var bound:=0
        for body in world.find_children("*","StaticBody3D",true,false):
            if body.has_meta(Seat.TAG): bound+=1
        check(bound==int(item[4]),room+" physical targets "+str(bound))
        point(item[2])
        var original: Vector3=person.global_position
        var focus: Dictionary=person.seat_focus()
        check(str(focus.get("display_name","")).contains(str(item[3])),room+" actual occlusion/range and label: "+str(focus))
        if focus.is_empty():
            var a: Vector3=person.eyes.global_position
            var hit: Dictionary=world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,a-person.eyes.global_basis.z*Seat.REACH,1))
            print("SEAT_DEBUG ",room," floor=",person.is_on_floor()," from=",a," ray=",hit)
            if not hit.is_empty() and hit.collider.has_meta(Seat.TAG):
                var body: StaticBody3D=hit.collider
                var data: Dictionary=body.get_meta(Seat.TAG)
                var side: Vector3=data.side
                var t: Vector3=body.to_global(data.anchor+side*clampf((body.to_local(hit.position)-Vector3(data.anchor)).dot(side),-float(data.span),float(data.span)))
                var torso:=t+Vector3.UP*(Seat.HEIGHT*.5+.018)
                print("SEAT_VOLUME target=",t," standing=",person.global_position," clear_end=",Seat.room_for(person,Seat.small_capsule(),torso)," clear_eye=",Seat.unobstructed(person,a,torso+Vector3.UP*.31)," clear_path=",Seat.torso_path(person,Seat.small_capsule(),person.global_position,torso))
            continue
        var standing_y: float=person.eyes.global_position.y
        check(person.seat_interact() and person.is_seated(),room+" accepted")
        var seated: Vector3=person.global_position
        check(seated.distance_to(focus.torso)<.005 and absf(hull.shape.height-.82)<.001,room+" physical hull seated, not camera-only")
        check(person.eyes.global_position.y < standing_y-.055,room+" camera height")
        check(Seat.room_for(person,hull.shape,seated),room+" no intersecting furniture")
        var walk:=key(KEY_W)
        Input.parse_input_event(walk)
        Input.flush_buffered_events()
        check(Input.is_key_pressed(KEY_W),room+" W is physically held in input state")
        person._jump_requested=true; person._move_tick(.016,true)
        walk=key(KEY_W); walk.pressed=false
        Input.parse_input_event(walk); Input.flush_buffered_events()
        check(person.global_position.distance_to(seated)<.002 and person.velocity.is_zero_approx() and not person._jump_requested,room+" motion and jump inhibited")
        var turn:=InputEventMouseMotion.new(); turn.screen_relative=Vector2(120,20)
        var yaw: float=person.rotation.y
        person._playfield_input(turn,true)
        check(absf(angle_difference(yaw,person.rotation.y))>.01,room+" seated look")
        person.can_move=false
        person._playfield_input(key(KEY_SPACE),true)
        check(person.is_seated() and not person.seat_interact(),room+" modal blocks interact and Space")
        person.can_move=true
        if room=="studio":
            person._playfield_input(key(KEY_SPACE),true)
        else: person.seat_interact()
        check(not person.is_seated() and not person._jump_requested,room+" stand, not jump")
        check(hull.shape==capsule and person.global_position.distance_to(original)<.035,room+" restores actual entry point and original hull")
        print("SEAT_WALK room=",room," actor=",seated," seated eye=",seated.y+.31," origin=",original)
    world.build_zone("school"); person.global_position=Vector3(1.70,.92,3.90)
    await ticks(12); point(Vector3(2.8,.49,3.90))
    check(person.seat_focus().is_empty(),"occupied satchel stool has no seat cue")
    person.global_position=Vector3(-.40,.92,-.70); await ticks(8); point(Vector3(-2.8,.49,-.70))
    check(person.seat_focus().is_empty(),"out of reach")
    person.global_position=Vector3(-1.7,.92,-.70); await ticks(8)
    var wall:=P.solid(pen,Vector3(-2.13,.99,-.70),Vector3(.13,1.98,1.35))
    await ticks(2); point(Vector3(-2.8,.49,-.70))
    check(person.seat_focus().is_empty(),"intervening wall blocks sit")
    pen.remove_child(wall); wall.free(); await ticks(3)
    point(Vector3(-2.8,.49,-.70))
    check(person.seat_interact() and person.is_seated(),"safe exit setup")
    if person.is_seated():
        # Block the actual entry and all three front alternatives without touching the seat.
        var a:=P.solid(pen,Vector3(-1.70,.98,-.70),Vector3(.67,1.96,.67))
        var b:=P.solid(pen,Vector3(-2.80,.98,-1.62),Vector3(1.65,1.96,.78))
        await ticks(3)
        check(not person.stand_from_seat() and person.is_seated() and person.seat_exit_blocked,"blocked egress refuses clipping")
        pen.remove_child(a); a.free(); pen.remove_child(b); b.free(); await ticks(2)
        check(person.stand_from_seat() and not person.is_seated(),"retry after egress clears")
    if failed.is_empty():
        print("EXPERIENCE_SEATS_PASS ",count," checks"); quit(0)
    else:
        for err in failed: push_error("EXPERIENCE_SEATS_FAIL "+err)
        quit(1)
