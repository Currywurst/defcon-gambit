extends RefCounted
## Visual effects: projectiles, beams, flashes, sparks and shockwaves.

static func glow_mat(c: Color, energy := 5.0, alpha := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(c, alpha)
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m

const PULSE = preload("res://assets/fx/pulse.gdshader")
const PLUME = preload("res://assets/fx/plume.gdshader")

static func _node(root: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	root.add_child(n)
	n.top_level = true
	n.global_position = pos
	return n

static func _mesh(parent: Node3D, shape: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = shape
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

static func _light(parent: Node3D, c: Color, energy: float, rng: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.light_color = c
	light.light_energy = energy
	light.omni_range = rng
	parent.add_child(light)
	return light

# Local Y runs from the tail to the head, also for vertical beams.
static func _axis(n: Node3D, delta: Vector3) -> void:
	if delta.length_squared() > 0.000001:
		var y := delta.normalized()
		var x := y.cross(Vector3.UP if absf(y.y) < 0.95 else Vector3.FORWARD).normalized()
		n.basis = Basis(x, y, x.cross(y))

static func _tube(parent: Node3D, c: Color, radius: float, length: float, alpha: float, taper := 1.0) -> MeshInstance3D:
	var shape := CylinderMesh.new()
	shape.top_radius = radius
	shape.bottom_radius = radius * taper
	shape.height = maxf(0.001, length)
	shape.radial_segments = 12
	var mat := glow_mat(c, 6.0 if alpha == 1.0 else 2.0, alpha)
	if alpha < 1.0:
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return _mesh(parent, shape, mat)

static func _halo(parent: Node3D, c: Color, size: float) -> MeshInstance3D:
	var mat := ShaderMaterial.new()
	mat.shader = PULSE
	mat.set_shader_parameter("tint", c)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * size
	return _mesh(parent, quad, mat)

static func bolt(root: Node3D, from: Vector3, to: Vector3, c: Color, dur := 0.16, radius := 0.022, length := 0.26) -> Tween:
	var n := _node(root, from)
	_axis(n, to - from)
	_tube(n, c.lerp(Color.WHITE, 0.58), radius * 0.72, length, 1.0, 0.22).position.y = -length * 0.5
	_tube(n, c, radius * 2.1, length * 1.7, 0.34, 0.02).position.y = -length * 0.85
	_halo(n, c, radius * 19.0)
	var tw := n.create_tween()
	tw.tween_property(n, "global_position", to, dur)
	tw.tween_callback(n.queue_free)
	return tw

static func lob(root: Node3D, from: Vector3, to: Vector3, c: Color, dur := 0.5, arc := 1.2) -> Tween:
	var n := _node(root, from)
	var ball := SphereMesh.new()
	ball.radius = 0.062
	ball.height = 0.124
	_mesh(n, ball, glow_mat(c.lerp(Color.WHITE, 0.42), 7.0))
	_halo(n, c, 0.86)
	_light(n, c, 1.3, 1.4)
	var tail := _tube(n, c, 0.061, 1.0, 0.51, 0.01)
	var tw := n.create_tween()
	tw.tween_method(func(k: float):
		n.global_position = from.lerp(to, k) + Vector3.UP * sin(k * PI) * arc
		var tangent := to - from + Vector3.UP * PI * cos(k * PI) * arc
		_axis(n, tangent)
		tail.scale.y = maxf(0.001, tangent.length() * minf(k, 0.14))
		tail.position.y = -tail.scale.y * 0.5
	, 0.0, 1.0, dur)
	tw.tween_callback(n.queue_free)
	return tw

## `src` (optional): a node the beam stays attached to while the shooter keeps moving.
static func beam(root: Node3D, from: Vector3, to: Vector3, c: Color, dur := 0.8, src: Node3D = null) -> Tween:
	var n := _node(root, (from + to) * 0.5)
	var length := from.distance_to(to)
	_axis(n, to - from)
	var core := _tube(n, c.lerp(Color.WHITE, 0.62), 0.023, length, 1.0)
	_tube(n, c, 0.052, length, 0.39)
	_tube(n, c, 0.096, length, 0.105)
	for side in [-0.5, 0.5]:
		_halo(n, c, 1.15).position.y = length * side
	var light := _light(n, c, 3.0, 2.6)
	light.position.y = length * 0.43
	var tw := n.create_tween()
	tw.tween_method(func(k: float):
		var pulse := 1.0 + 0.14 * sin(113.0 * k) + 0.08 * sin(211.0 * k)
		var width := 0.002 + pulse * smoothstep(0.0, 0.09, k) * (1.0 - smoothstep(0.78, 1.0, k))
		var stretch := 1.0
		if src and is_instance_valid(src):
			var f := src.global_position
			n.global_position = (f + to) * 0.5
			_axis(n, to - f)
			stretch = f.distance_to(to) / maxf(length, 0.001)
		n.scale = Vector3(width, stretch, width)
		core.scale = Vector3(pulse, 1.0, pulse)
		light.light_energy = width * 3.0
	, 0.0, 1.0, dur)
	tw.tween_callback(n.queue_free)
	return tw

static func flash(root: Node3D, pos: Vector3, c: Color, energy := 8.0, rng := 3.5, dur := 0.45) -> void:
	var n := _node(root, pos)
	var light := _light(n, c, energy, rng)
	var flare := _halo(n, c, 0.38 + rng * 0.29)
	var tw := n.create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(light, "light_energy", 0.0, dur)
	tw.tween_method(func(t: float): flare.material_override.set_shader_parameter("age", t), 0.0, 1.0, dur * 0.85)
	tw.chain().tween_callback(n.queue_free)

static func sparks(root: Node3D, pos: Vector3, c: Color, amount := 70, speed := 4.0) -> void:
	var n := _node(root, pos)
	var p := CPUParticles3D.new()
	var shape := BoxMesh.new()
	shape.size = Vector3(0.012, 0.024 * speed, 0.012)
	var mat := glow_mat(Color.WHITE, 0.0)
	mat.vertex_color_use_as_albedo = true
	mat.emission_enabled = false
	shape.material = mat
	p.mesh = shape
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.amount = maxi(1, amount)
	p.one_shot = true
	p.explosiveness = 1.0
	p.lifetime = 0.72
	p.lifetime_randomness = 0.54
	p.direction = Vector3.UP
	p.spread = 108.0
	p.particle_flag_align_y = true
	p.initial_velocity_min = speed * 0.32
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -8, 0)
	p.damping_min = 1.0
	p.damping_max = 3.0
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.45
	p.scale_amount_curve = Curve.new()
	p.scale_amount_curve.add_point(Vector2(0, 1))
	p.scale_amount_curve.add_point(Vector2(1, 0))
	p.color_ramp = Gradient.new()
	p.color_ramp.set_color(0, Color(4.0, 4.0, 4.0))
	p.color_ramp.set_color(1, Color(1.0, 0.21, 0.04))
	p.color_ramp.add_point(0.23, Color(c * 3.0, 1.0))
	n.add_child(p)
	p.emitting = true
	var tw := n.create_tween()
	tw.tween_interval(0.9)
	tw.tween_callback(n.queue_free)

static func _cloud(root: Node3D, pos: Vector3, c: Color, size: float, dur: float, drift: Vector3, floor_mode: String) -> void:
	var n := _node(root, pos)
	var mat := ShaderMaterial.new()
	mat.shader = PULSE if floor_mode == "ground" else PLUME
	mat.set_shader_parameter("tint", c)
	if mat.shader == PLUME:
		mat.set_shader_parameter("offset", randf() * 70.0)
	if floor_mode:
		mat.set_shader_parameter(floor_mode, true)
		var plane := PlaneMesh.new()
		plane.size = Vector2.ONE * size
		_mesh(n, plane, mat)
	else:
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE * size
		_mesh(n, quad, mat)
	var tw := n.create_tween().set_parallel()
	tw.tween_method(func(t: float): mat.set_shader_parameter("age", t), 0.0, 1.0, dur)
	tw.tween_property(n, "global_position", pos + drift, dur)
	var expand := 0.09 if floor_mode == "scorch" else dur
	tw.tween_property(n, "scale", Vector3.ONE, expand).from(Vector3.ONE * 0.12).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.chain().tween_callback(n.queue_free)

static func shockwave(root: Node3D, pos: Vector3, c: Color, size := 2.6) -> void:
	_cloud(root, Vector3(pos.x, 0.052, pos.z), c, size, 0.59, Vector3.ZERO, "ground")

static func fireball(root: Node3D, pos: Vector3, c: Color, size := 0.6) -> void:
	_cloud(root, Vector3(pos.x, 0.014, pos.z), c, size * 1.66, 3.8, Vector3.ZERO, "scorch")
	_cloud(root, pos, c, size * 2.65, 0.91, Vector3.UP * size * 0.86, "")
	for i in 5:
		var dir := Vector3.RIGHT.rotated(Vector3.UP, TAU * i/5.0)
		var drift := (dir * 0.55 + Vector3.UP * randf_range(0.62, 1.62)) * size
		_cloud(root, pos + dir * size * 0.19, c, size * 1.73, randf_range(0.82, 1.36), drift, "")
	sparks(root, pos, Color(1.0, 0.38, 0.075), 24, 1.85)
