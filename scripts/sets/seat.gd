extends RefCounted
## Bind to an actual opaque piece of furniture, never a trigger behind a wall.
## anchor, forward and the optional bench-slide axis are in collider-local metres.
const TAG := &"hollow_seat"
const REACH := 2.05
const HEIGHT := 0.82
const RADIUS := 0.23
static var _probe: CapsuleShape3D

static func mark(body: StaticBody3D, label: String, anchor: Vector3, forward: Vector3,
        side := Vector3.RIGHT, half_span := 0.0, front_only := true) -> void:
    body.set_meta(TAG, {"display_name": label, "anchor":anchor, "forward":forward.normalized(),
        "side":side.normalized(), "span":half_span, "front_only":front_only})

static func pick(person: CharacterBody3D, eye: Camera3D) -> Dictionary:
    if not person.is_inside_tree() or not person.is_on_floor():
        return {}
    var w := person.get_world_3d().direct_space_state
    var from := eye.global_position
    var q := PhysicsRayQueryParameters3D.create(from, from-eye.global_basis.z*REACH, 1, [person.get_rid()])
    var hit := w.intersect_ray(q)
    if hit.is_empty(): return {}
    var body := hit.collider as StaticBody3D
    if not body or not body.has_meta(TAG): return {}
    var data: Dictionary = body.get_meta(TAG)
    var side: Vector3 = data.side
    var anchor: Vector3 = data.anchor
    var offset := clampf((body.to_local(hit.position)-anchor).dot(side),-float(data.span),float(data.span))
    var point := body.to_global(anchor + side*offset)
    var forward: Vector3 = (body.global_basis * Vector3(data.forward)).normalized()
    # Access from adjacent floor only, not the other side of a counter/backrest.
    var offset2 := person.global_position - point
    if offset2.length() > 1.95 or (bool(data.front_only) and offset2.dot(forward) < -0.40):
        return {}
    var capsule := small_capsule()
    var torso := point + Vector3.UP*(HEIGHT*0.5+.018)
    if not room_for(person,capsule,torso): return {}
    if not unobstructed(person,from,torso+Vector3.UP*.31): return {}
    if not torso_path(person,capsule,person.global_position,torso): return {}
    return {"display_name":data.display_name, "point":point, "forward":forward, "torso":torso}

static func small_capsule() -> CapsuleShape3D:
    if _probe==null:
        _probe=CapsuleShape3D.new()
        _probe.radius=RADIUS
        _probe.height=HEIGHT
    return _probe

static func room_for(person: CharacterBody3D, capsule: Shape3D, at: Vector3) -> bool:
    var q := PhysicsShapeQueryParameters3D.new()
    q.shape=capsule
    q.transform=Transform3D(Basis.IDENTITY,at)
    q.collision_mask=1
    q.exclude=[person.get_rid()]
    q.margin=.002
    return person.get_world_3d().direct_space_state.intersect_shape(q,1).is_empty()

# Sweep the compact torso too; an unobstructed eye ray alone can miss a low partition.
static func torso_path(person: CharacterBody3D, shape: Shape3D, a: Vector3, b: Vector3) -> bool:
    if a.distance_squared_to(b)<.0001: return true
    var h:=maxf(a.y,b.y)+.12
    var high_a:=Vector3(a.x,h,a.z)
    var high_b:=Vector3(b.x,h,b.z)
    return sweep_leg(person,shape,a,high_a) and sweep_leg(person,shape,high_a,high_b) and sweep_leg(person,shape,high_b,b)

static func sweep_leg(person: CharacterBody3D, shape: Shape3D, a: Vector3, b: Vector3) -> bool:
    if a.distance_squared_to(b)<.0001: return true
    var q:=PhysicsShapeQueryParameters3D.new()
    q.shape=shape
    q.transform=Transform3D(Basis.IDENTITY,a)
    q.motion=b-a
    q.collision_mask=1
    q.exclude=[person.get_rid()]
    q.margin=.001
    var swept:=person.get_world_3d().direct_space_state.cast_motion(q)
    return swept.size()==2 and swept[0]>=.999

static func unobstructed(person: CharacterBody3D, a: Vector3, b: Vector3) -> bool:
    if a.distance_squared_to(b)<.0001: return true
    var q:=PhysicsRayQueryParameters3D.create(a,b,1,[person.get_rid()])
    q.hit_from_inside=true
    return person.get_world_3d().direct_space_state.intersect_ray(q).is_empty()

static func exit_point(person: CharacterBody3D, original: Vector3, point: Vector3,
        forward: Vector3, standing: CapsuleShape3D) -> Variant:
    var side:=forward.cross(Vector3.UP).normalized()
    # Prefer the actual entry point; fallback approaches stay on this side of the furniture.
    var spots: Array[Vector3] = [original,point+forward*.92,point+forward*.82+side*.48,
        point+forward*.82-side*.48]
    for i in spots.size():
        var s:=spots[i]
        var floor_y:=original.y-standing.height*.5
        var ray:=PhysicsRayQueryParameters3D.create(Vector3(s.x,floor_y+.28,s.z),
            Vector3(s.x,floor_y-.32,s.z),1,[person.get_rid()])
        var land:=person.get_world_3d().direct_space_state.intersect_ray(ray)
        if land.is_empty() or Vector3(land.normal).y<.85 or land.collider.has_meta(TAG): continue
        var target:=Vector3(s.x,Vector3(land.position).y+standing.height*.5+.012,s.z)
        if not room_for(person,standing,target): continue
        if not unobstructed(person,person.global_position+Vector3.UP*.32,target+Vector3.UP*.32): continue
        if not torso_path(person,small_capsule(),person.global_position,target): continue
        return target
    return null
