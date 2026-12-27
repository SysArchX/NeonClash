extends Node3D
class_name WeaponTrail

# Ribbon trail that follows the real weapon mesh in the fighter's hand.
# The tip and base are measured from the weapon mesh AABB, so every weapon
# (sword, axe, staff, dagger, crossbow, bone blade) gets a trail from its
# own blade, not from a guessed offset.

var weapon: Node3D
var base_local := Vector3.ZERO
var tip_local := Vector3.ZERO
var tint := Color(1.0, 0.9, 0.7)
var boost := 0.0
var super_active := false
var ready_pulse := false
var _mesh: ImmediateMesh
var _mat: StandardMaterial3D
var _samples: Array = []
var _last_tip := Vector3.ZERO
var _has_last := false
var _time := 0.0

const TRAIL_LIFE := 0.17
const MAX_SAMPLES := 26

func _ready() -> void:
	top_level = true
	_mesh = ImmediateMesh.new()
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.vertex_color_use_as_albedo = true
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat.disable_receive_shadows = true
	var mi = MeshInstance3D.new()
	mi.mesh = _mesh
	mi.material_override = _mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 4.0
	add_child(mi)

func setup(weapon_node: Node3D) -> void:
	weapon = weapon_node
	if weapon == null:
		return
	var aabb := AABB()
	var first := true
	for mi in weapon.find_children("*", "MeshInstance3D", true, false) + ([weapon] if weapon is MeshInstance3D else []):
		var m = mi as MeshInstance3D
		if m == null:
			continue
		var xf := Transform3D.IDENTITY
		var cur: Node = m
		while cur != null and cur != weapon:
			if cur is Node3D:
				xf = (cur as Node3D).transform * xf
			cur = cur.get_parent()
		var bb: AABB = xf * m.get_aabb()
		if first:
			aabb = bb
			first = false
		else:
			aabb = aabb.merge(bb)
	if first:
		return
	# tip = corner farthest from the grip (origin) ; base = a bit up the handle
	var tip := Vector3.ZERO
	var best := 0.0
	for ix in 2:
		for iy in 2:
			for iz in 2:
				var c = aabb.position + Vector3(aabb.size.x * ix, aabb.size.y * iy, aabb.size.z * iz)
				if c.length() > best:
					best = c.length()
					tip = c
	tip_local = tip
	var dir = tip.normalized() if tip.length() > 0.001 else Vector3.UP
	var handle_len := 0.12
	base_local = dir * minf(handle_len, best * 0.35)

func set_boost(t: float, is_super: bool, ready: bool) -> void:
	_time = t
	boost = t
	super_active = is_super
	ready_pulse = ready

func _process(delta: float) -> void:
	if weapon == null or not is_instance_valid(weapon):
		return
	global_transform = Transform3D.IDENTITY
	var gt = weapon.global_transform
	var pb = gt * base_local
	var pt = gt * tip_local
	var tip_speed := 0.0
	if _has_last:
		tip_speed = (pt - _last_tip).length() / maxf(delta, 0.0001)
	_last_tip = pt
	_has_last = true
	if tip_speed > 2.0 and weapon.is_visible_in_tree():
		_samples.push_front([pb, pt, TRAIL_LIFE, TRAIL_LIFE])
		if _samples.size() > MAX_SAMPLES:
			_samples.resize(MAX_SAMPLES)
	for s in _samples:
		s[2] -= delta
	while _samples.size() > 0 and float(_samples[_samples.size() - 1][2]) <= 0.0:
		_samples.pop_back()
	_mesh.clear_surfaces()
	if _samples.size() < 2:
		return
	var col := _trail_color()
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for s in _samples:
		var a = clampf(float(s[2]) / float(s[3]), 0.0, 1.0)
		var glow = 0.85 if super_active else (0.72 if ready_pulse else 0.55)
		_mesh.surface_set_color(Color(col.r, col.g, col.b, a * a * glow * 0.75))
		_mesh.surface_add_vertex(s[0])
		_mesh.surface_set_color(Color(1.0, 1.0, 1.0, a * a * glow))
		_mesh.surface_add_vertex(s[1])
	_mesh.surface_end()

func _trail_color() -> Color:
	if super_active:
		return Color(1.0, 0.90, 0.58).lerp(tint.lightened(0.4), 0.30)
	if ready_pulse:
		return tint.lightened(0.45)
	return tint.lightened(0.30)
