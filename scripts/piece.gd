extends Node3D
## A chess piece: a rigged, animated war machine modelled in Blender (assets/models/*.glb).
## The model's materials Main / Accent / Glow are recoloured per team. On death the
## currently posed mesh is cut into chunks that fly apart as rigid bodies.

const TEAM := {
	"w": {"main": Color(0.80, 0.84, 0.90), "accent": Color(0.13, 0.16, 0.21), "glow": Color(0.25, 0.85, 1.0)},
	"b": {"main": Color(0.20, 0.20, 0.23), "accent": Color(0.40, 0.07, 0.05), "glow": Color(1.0, 0.33, 0.10)},
}

const MODELS := {
	"P": preload("res://assets/models/pawn.glb"),
	"N": preload("res://assets/models/knight.glb"),
	"B": preload("res://assets/models/bishop.glb"),
	"R": preload("res://assets/models/rook.glb"),
	"Q": preload("res://assets/models/queen.glb"),
	"K": preload("res://assets/models/king.glb"),
}

## weapon bone and how far past it (along the facing) the shot starts
const WEAPON := {
	"P": ["Rifle", 0.2], "N": ["Head", 0.12], "B": ["Beam", 0.0],
	"R": ["Cannon", 0.22], "Q": ["Orb.R", 0.0], "K": ["Sword", 0.15],
}

## seconds into "Attack" at which the blow lands (keyed at frame 25 of 36)
const HIT_TIME := 25.0 / 30.0

## Frames (30 fps) of the "Attack" clip where the effects belong, measured from the
## animation curves with tests/anim_probe.gd (weapon tip height and barrel pitch):
## P: the barrel comes down on target (21) and the two recoil kicks (24, 28)
## B: the staff thrust starts (19) and ends (28) · R: recoil of the cannon (22)
## Q: the two throwing motions (18, 21) · K: the sword reaches the target (22)
const FX_FRAMES := {"P": [21, 24, 28], "B": [19, 28], "R": [22], "Q": [18, 21], "K": [22], "N": [25]}

const Fx = preload("res://scripts/fx.gd")

static var _mats := {}
## per piece type: weapon tip in the weapon bone's local space (measured from the mesh)
static var _tips := {}

var type := "P"
var color := "w"
var body: Node3D
var model: Node3D
var mesh: MeshInstance3D
var skel: Skeleton3D
var anim: AnimationPlayer
var muzzle: Node3D
var orbs: Array = []
var orb_mod: SkeletonModifier3D   ## queen only: hides thrown orbs
var t := 0.0
var idle := true

static func mat(c: String, kind: String) -> StandardMaterial3D:
	var key := c + kind
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	var tc: Dictionary = TEAM[c]
	match kind:
		"main":
			m.albedo_color = tc.main
			m.metallic = 0.75 if c == "w" else 0.92
			m.roughness = 0.26 if c == "w" else 0.3
		"accent":
			m.albedo_color = tc.accent
			m.metallic = 0.6
			m.roughness = 0.42
		"glow":
			m.albedo_color = tc.glow
			m.emission_enabled = true
			m.emission = tc.glow
			m.emission_energy_multiplier = 3.2
	_mats[key] = m
	return m

func setup(piece_type: String, piece_color: String) -> void:
	type = piece_type
	color = piece_color
	t = randf() * TAU
	body = Node3D.new()
	add_child(body)
	model = MODELS[type].instantiate()
	model.rotation.y = PI  # models face +Z, the game's forward is -Z
	body.add_child(model)
	mesh = model.find_children("*", "MeshInstance3D", true, false)[0]
	skel = model.find_children("*", "Skeleton3D", true, false)[0]
	anim = model.find_children("*", "AnimationPlayer", true, false)[0]
	for i in mesh.mesh.get_surface_count():
		var mname: String = mesh.mesh.surface_get_material(i).resource_name.to_lower()
		mesh.set_surface_override_material(i, mat(color, mname if mname in ["main", "accent", "glow"] else "main"))
	for a in ["Idle", "Walk"]:
		anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	anim.play("Idle", 0.0)
	anim.seek(randf() * 2.0, true)
	muzzle = Node3D.new()
	add_child(muzzle)
	if type == "Q":
		for b in ["Orb.L", "Orb.R"]:
			var o := Node3D.new()
			o.set_meta("bone", b)
			add_child(o)
			orbs.append(o)
		orb_mod = preload("res://scripts/orb_hider.gd").new()
		skel.add_child(orb_mod)
	rotation.y = 0.0 if color == "w" else PI
	# track the weapon after the animation has posed the skeleton (no one-frame lag)
	skel.skeleton_updated.connect(func():
		if is_inside_tree():
			_track_bones())

func height() -> float:
	return {"P": 0.6, "N": 0.8, "B": 0.95, "R": 0.7, "Q": 1.0, "K": 1.1}[type]

func center() -> Vector3:
	return global_position + Vector3.UP * height() * 0.5

# ---------------------------------------------------------------- animation

func play(a: String, blend := 0.12) -> void:
	if anim == null:
		return
	anim.play(a, blend)
	if a == "Attack" or a == "Hit" or a == "Victory":
		anim.queue("Idle")

## Waits until the running "Attack" clip has reached `frame` (follows blends and time scale).
func until_frame(frame: int) -> void:
	while is_inside_tree() and anim.current_animation == "Attack" and anim.current_animation_position < frame / 30.0:
		await get_tree().process_frame

## starts the attack animation and returns once the blow should land
func attack() -> void:
	play("Attack", 0.08)
	await get_tree().create_timer(HIT_TIME, false).timeout

## Finds the front-most vertices skinned to the weapon bone (the muzzle / tip) once per
## type and stores them in bone space, so the tip follows every pose of the animation.
func _tip_local() -> Variant:
	if _tips.has(type):
		return _tips[type]
	_tips[type] = null
	var bone: String = WEAPON[type][0]
	var skin: Skin = mesh.skin
	if skin == null:
		return null
	var bind := -1
	for j in skin.get_bind_count():
		var bi := skin.get_bind_bone(j)
		var bn := skel.get_bone_name(bi) if bi >= 0 else String(skin.get_bind_name(j))
		if bn == bone:
			bind = j
			break
	if bind < 0:
		return null
	var pts: Array[Vector3] = []
	for si in mesh.mesh.get_surface_count():
		var arr := mesh.mesh.surface_get_arrays(si)
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var bones = arr[Mesh.ARRAY_BONES]
		var wts = arr[Mesh.ARRAY_WEIGHTS]
		if bones == null or wts == null or verts.is_empty():
			continue
		var per: int = bones.size() / verts.size()
		for v in verts.size():
			var best := -1
			var bw := 0.0
			for k in per:
				if wts[v * per + k] > bw:
					bw = wts[v * per + k]
					best = bones[v * per + k]
			if best == bind and bw > 0.5:
				pts.append(verts[v])
	if pts.is_empty():
		return null
	# the model faces +Z: the muzzle is the front-most part of the weapon
	var zmax := -INF
	for p in pts:
		zmax = maxf(zmax, p.z)
	var acc := Vector3.ZERO
	var n := 0
	for p in pts:
		if p.z > zmax - 0.02:
			acc += p
			n += 1
	var tip_mesh := acc / n
	var tip_bone: Vector3 = skin.get_bind_pose(bind) * tip_mesh
	_tips[type] = tip_bone
	return tip_bone

## World position of the weapon tip in the current animation pose.
func weapon_tip() -> Vector3:
	var w: Array = WEAPON[type]
	var bi := skel.find_bone(w[0])
	var tl = _tip_local()
	if bi < 0 or tl == null:
		return _bone_pos(w[0]) + (-global_basis.z.normalized()) * float(w[1])
	return skel.global_transform * (skel.get_bone_global_pose(bi) * (tl as Vector3))

func _bone_pos(bone: String) -> Vector3:
	var i := skel.find_bone(bone)
	if i < 0:
		return center()
	return skel.global_transform * skel.get_bone_global_pose(i).origin

func _track_bones() -> void:
	muzzle.global_position = weapon_tip()
	for o in orbs:
		o.global_position = _bone_pos(o.get_meta("bone"))

func _process(delta: float) -> void:
	t += delta
	if skel and is_inside_tree():
		_track_bones()

func face_point(p: Vector3, dur := 0.25) -> void:
	var d := p - global_position
	d.y = 0
	if d.length() < 0.01:
		return
	var target_y := atan2(-d.x, -d.z)
	var diff := wrapf(target_y - rotation.y, -PI, PI)
	if absf(diff) < 0.02:
		return
	var tw := create_tween()
	tw.tween_property(self, "rotation:y", rotation.y + diff, dur).set_trans(Tween.TRANS_SINE)
	await tw.finished

func home_facing(dur := 0.3) -> void:
	var target_y := 0.0 if color == "w" else PI
	var diff := wrapf(target_y - rotation.y, -PI, PI)
	var tw := create_tween()
	tw.tween_property(self, "rotation:y", rotation.y + diff, dur).set_trans(Tween.TRANS_SINE)
	await tw.finished

func walk_to(p: Vector3, speed := 2.4) -> void:
	await face_point(p, 0.2)
	var start := position
	var dist := start.distance_to(p)
	if dist < 0.01:
		return
	var dur := clampf(dist / speed, 0.25, 1.4)
	play("Walk", 0.15)
	var tw := create_tween()
	if type == "N":
		tw.tween_method(func(k: float): position = start.lerp(p, k) + Vector3.UP * sin(k * PI) * 0.55, 0.0, 1.0, dur).set_trans(Tween.TRANS_SINE)
	else:
		tw.tween_property(self, "position", p, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	Sfx.play("servo", 0.8 + randf() * 0.4)
	await tw.finished
	play("Idle", 0.2)
	if type == "N":
		Sfx.play("move", 0.8)

func shake(amount := 0.06, dur := 0.3) -> void:
	if anim and anim.current_animation != "Hit":
		play("Hit", 0.05)
	var tw := create_tween()
	var base := body.position
	for i in 6:
		tw.tween_property(body, "position", base + Vector3(randf_range(-amount, amount), 0, randf_range(-amount, amount)), dur / 6.0)
	tw.tween_property(body, "position", base, 0.05)

# ---------------------------------------------------------------- death

## cuts the posed mesh into grid cells; returns [[local_center, ArrayMesh, size], ...]
## Splits the posed mesh into grid cells. Pure array work so it can run on a worker thread:
## returns [[centre, size, [[surface, verts, normals], ...]], ...]
static func _chunk_data(surfs: Array, cell: float) -> Array:
	var groups := {}
	for s in surfs.size():
		var v: PackedVector3Array = surfs[s][0]
		var idx: PackedInt32Array = surfs[s][2]
		for tri in range(0, idx.size(), 3):
			var c := (v[idx[tri]] + v[idx[tri + 1]] + v[idx[tri + 2]]) / 3.0
			var key := Vector3i(floori(c.x / cell), floori(c.y / cell), floori(c.z / cell))
			if not groups.has(key):
				groups[key] = {}
			var g: Dictionary = groups[key]
			if not g.has(s):
				g[s] = PackedInt32Array()
			var tris: PackedInt32Array = g[s]
			tris.append(tri)
			g[s] = tris
	var out := []
	for key in groups:
		var g: Dictionary = groups[key]
		var lo := Vector3(INF, INF, INF)
		var hi := -lo
		for s in g:
			var v: PackedVector3Array = surfs[s][0]
			var idx: PackedInt32Array = surfs[s][2]
			for tri in g[s]:
				for k in 3:
					var p := v[idx[tri + k]]
					lo = lo.min(p)
					hi = hi.max(p)
		var ctr := (lo + hi) * 0.5
		var parts := []
		for s in g:
			var v: PackedVector3Array = surfs[s][0]
			var nn: PackedVector3Array = surfs[s][1]
			var idx: PackedInt32Array = surfs[s][2]
			var tris: PackedInt32Array = g[s]
			var ov := PackedVector3Array()
			var on := PackedVector3Array()
			ov.resize(tris.size() * 3)
			if not nn.is_empty():
				on.resize(tris.size() * 3)
			var o := 0
			for tri in tris:
				for k in 3:
					var vi := idx[tri + k]
					ov[o] = v[vi] - ctr
					if not nn.is_empty():
						on[o] = nn[vi]
					o += 1
			parts.append([s, ov, on])
		out.append([ctr, hi - lo, parts])
	return out

func _baked_surfaces() -> Array:
	var baked: ArrayMesh = mesh.bake_mesh_from_current_skeleton_pose()
	var surfs := []
	for s in baked.get_surface_count():
		var arr := baked.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL] if arr[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		if idx.is_empty():
			idx = PackedInt32Array(range(v.size()))
		surfs.append([v, n, idx])
	return surfs

## Breaks the piece into flying chunks. The heavy splitting runs on a worker thread so the
## frame of the hit does not stall; the intact piece stays visible until the chunks are ready.
func shatter(from: Vector3, power := 1.0) -> void:
	var root := get_parent()
	var xf := mesh.global_transform
	var surfs := _baked_surfaces()
	var result := []
	var task := WorkerThreadPool.add_task(func(): result.append(_chunk_data(surfs, 0.17)))
	while not WorkerThreadPool.is_task_completed(task):
		await get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(task)
	if not is_inside_tree() or root == null or not is_instance_valid(root):
		queue_free()
		return
	for ch in result[0]:
		var am := ArrayMesh.new()
		for part in ch[2]:
			var arrays := []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = part[1]
			if not (part[2] as PackedVector3Array).is_empty():
				arrays[Mesh.ARRAY_NORMAL] = part[2]
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			am.surface_set_material(am.get_surface_count() - 1, mesh.get_surface_override_material(part[0]))
		var rb := RigidBody3D.new()
		var col := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = (ch[1] as Vector3).max(Vector3(0.03, 0.03, 0.03))
		col.shape = bs
		rb.add_child(col)
		var m2 := MeshInstance3D.new()
		m2.mesh = am
		rb.add_child(m2)
		rb.mass = 0.15
		root.add_child(rb)
		rb.global_transform = Transform3D(xf.basis.orthonormalized(), xf * (ch[0] as Vector3))
		var dir: Vector3 = rb.global_position - from
		dir.y = 0.0
		dir = dir.normalized() * 1.2 + Vector3(randf_range(-0.6, 0.6), randf_range(0.9, 1.9), randf_range(-0.6, 0.6))
		rb.linear_velocity = dir * 2.4 * power
		rb.angular_velocity = Vector3(randf_range(-12, 12), randf_range(-12, 12), randf_range(-12, 12))
		var tw := rb.create_tween()
		tw.tween_interval(2.2 + randf() * 1.2)
		tw.tween_property(m2, "scale", Vector3.ONE * 0.01, 0.5)
		tw.tween_callback(rb.queue_free)
	queue_free()


# ---------------------------------------------------------------- queen orbs

func _orb_bone(i: int) -> int:
	return skel.find_bone(orbs[i].get_meta("bone"))

## The orb leaves the hand: it disappears from the model at once.
func orb_throw(i: int) -> void:
	if orb_mod:
		orb_mod.scales[_orb_bone(i)] = 0.0

## Both orbs grow back with a small flare.
func orbs_return(fx_root: Node3D) -> void:
	if orb_mod == null:
		return
	var c: Color = TEAM[color].glow
	for i in orbs.size():
		var b := _orb_bone(i)
		if orb_mod.scales.get(b, 1.0) > 0.999:
			continue
		Fx.flash(fx_root, orbs[i].global_position, c, 4.0, 1.6, 0.5)
		Fx.sparks(fx_root, orbs[i].global_position, c, 18, 1.2)
		var tw := create_tween()
		tw.tween_method(func(k: float): orb_mod.scales[b] = k, 0.0, 1.0, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		await get_tree().create_timer(0.18).timeout
