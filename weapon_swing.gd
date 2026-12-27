extends SkeletonModifier3D
class_name WeaponSwing

# Overrides the weapon arm pose in character space so the strike comes from
# the weapon itself: horizontal slash, overhead chop, gun aim/thrust and a
# multi-hit super flurry. Runs after the AnimationPlayer as a SkeletonModifier3D.

var char_idx := 0
var swinging := false
var kind := ""
var duration := 0.30
var t := 0.0

var _idx := {}
var _rest_dir := {}
var _ready_ok := false
var _super_keys: Array = []
var _dbg := false

const SLASH_H := [
	# rising cut: drawn low behind the hip, swept forward and up
	[0.00, Vector3(-0.30, -0.40, 0.65), Vector3(-0.05, -0.10, 0.98), Vector3(-0.10, -0.15, 0.98)],
	[0.26, Vector3(-0.62, -0.30, -0.50), Vector3(-0.40, -0.45, 0.20), Vector3(-0.15, -0.45, -0.88)],
	[0.50, Vector3(-0.18, -0.02, 0.94), Vector3(0.08, -0.08, 0.98), Vector3(0.05, -0.12, 0.98)],
	[0.72, Vector3(0.28, 0.18, 0.82), Vector3(0.48, 0.35, 0.65), Vector3(0.14, 0.78, 0.60)],
	[1.00, Vector3(-0.30, -0.40, 0.65), Vector3(-0.05, -0.10, 0.98), Vector3(-0.10, -0.15, 0.98)],
]
const SLASH_D := [
	# overhead chop: blade raised behind the head, then cut down in front
	[0.00, Vector3(-0.30, -0.40, 0.65), Vector3(-0.05, -0.10, 0.98), Vector3(-0.10, -0.15, 0.98)],
	[0.28, Vector3(-0.48, 0.62, -0.20), Vector3(-0.28, 0.80, 0.25), Vector3(-0.08, 0.92, -0.38)],
	[0.50, Vector3(-0.14, 0.22, 0.92), Vector3(0.10, -0.12, 0.98), Vector3(0.06, 0.12, 0.98)],
	[0.72, Vector3(0.20, -0.42, 0.78), Vector3(0.38, -0.55, 0.60), Vector3(0.12, -0.84, 0.52)],
	[1.00, Vector3(-0.30, -0.40, 0.65), Vector3(-0.05, -0.10, 0.98), Vector3(-0.10, -0.15, 0.98)],
]
const AIM := [
	[0.00, Vector3(-0.30, -0.40, 0.65), Vector3(-0.05, -0.10, 0.98), Vector3(-0.10, -0.15, 0.98)],
	[0.20, Vector3(-0.14, 0.04, 0.98), Vector3(-0.02, 0.04, 1.0), Vector3(0.0, 0.06, 1.0)],
	[0.50, Vector3(-0.14, 0.14, 0.97), Vector3(-0.02, 0.16, 1.0), Vector3(0.0, 0.22, 1.0)],
	[0.72, Vector3(-0.14, 0.04, 0.98), Vector3(-0.02, 0.04, 1.0), Vector3(0.0, 0.06, 1.0)],
	[1.00, Vector3(-0.30, -0.40, 0.65), Vector3(-0.05, -0.10, 0.98), Vector3(-0.10, -0.15, 0.98)],
]
const JAB := [
	[0.00, Vector3(-0.30, -0.40, 0.65), Vector3(-0.05, -0.10, 0.98), Vector3(0.0, 0.10, 1.0)],
	[0.22, Vector3(-0.55, 0.02, -0.30), Vector3(-0.28, 0.10, 0.20), Vector3(0.0, 0.20, 1.0)],
	[0.42, Vector3(-0.02, 0.02, 1.0), Vector3(0.0, 0.0, 1.0), Vector3(0.0, 0.05, 1.0)],
	[0.66, Vector3(-0.02, 0.02, 1.0), Vector3(0.0, 0.0, 1.0), Vector3(0.0, 0.05, 1.0)],
	[1.00, Vector3(-0.30, -0.40, 0.65), Vector3(-0.05, -0.10, 0.98), Vector3(0.0, 0.10, 1.0)],
]

func setup(ci: int, skel: Skeleton3D) -> void:
	char_idx = ci % 5
	_dbg = "--swingdebug" in OS.get_cmdline_user_args()
	_cache_bones(skel)
	# precompute super flurry sequence
	var seq := ["slash_h", "slash_h_rev", "slash_d", "slash_d_rev", "aim"]
	_super_keys.clear()
	for i in seq.size():
		_super_keys.append([float(i) / float(seq.size()), float(i + 1) / float(seq.size()), seq[i]])

func _cache_bones(skel: Skeleton3D) -> void:
	_idx.clear()
	_rest_dir.clear()
	for side in ["Right", "Left"]:
		var u = skel.find_bone(side + "UpperArm")
		var l = skel.find_bone(side + "LowerArm")
		var h = skel.find_bone(side + "Hand")
		_idx[side + "UpperArm"] = u
		_idx[side + "LowerArm"] = l
		_idx[side + "Hand"] = h
		if u >= 0 and l >= 0 and h >= 0:
			var d1 = skel.get_bone_rest(l).origin
			var d2 = skel.get_bone_rest(h).origin
			_rest_dir[u] = d1.normalized() if d1.length() > 0.001 else Vector3(0, 1, 0)
			_rest_dir[l] = d2.normalized() if d2.length() > 0.001 else Vector3(0, 1, 0)
	_ready_ok = _idx.get("RightUpperArm", -1) >= 0

func start(attack_kind: String, dur: float) -> void:
	if not _ready_ok or get_skeleton() == null:
		var sk := get_skeleton()
		if sk != null:
			_cache_bones(sk)
	if not _ready_ok:
		return
	kind = attack_kind
	duration = maxf(0.08, dur)
	if _dbg:
		print("[SWING] start ", kind, " dur=", dur, " ready=", _ready_ok)
	t = 0.0
	swinging = true

func stop() -> void:
	swinging = false
	t = 0.0

func _process_modification_with_delta(delta: float) -> void:
	if not swinging or not _ready_ok:
		return
	t += delta
	var u = clampf(t / duration, 0.0, 1.0)
	if t >= duration:
		swinging = false
		return
	var w = 1.0
	if kind == "super":
		w = smoothstep(0.0, 0.06, u) * (1.0 - smoothstep(0.93, 1.0, u))
	else:
		w = smoothstep(0.0, 0.09, u) * (1.0 - smoothstep(0.84, 1.0, u))
	if w <= 0.001:
		return
	if kind == "super":
		_apply_super(u, w)
	else:
		_apply_named(kind, u, w)

func _style_for(k: String) -> String:
	match k:
		"punch":
			return "jab" if char_idx == 1 else "slash_h"
		"kick":
			return "jab" if char_idx == 1 else "slash_d"
		"ranged":
			return "aim"
		"super":
			return "slash_h"
	return "slash_h"

func _apply_named(k: String, u: float, w: float) -> void:
	var style = _style_for(k)
	var pose = _sample(style, u)
	_apply_arm("Right", pose[0], pose[1], pose[2], w)
	# dual-wield ninja: left hand mirrors the right-hand slash
	if char_idx == 3 and (k == "punch" or k == "kick"):
		var mirror_pose = _mirror_pose(_sample("slash_h" if k == "punch" else "slash_d", u))
		_apply_arm("Left", mirror_pose[0], mirror_pose[1], mirror_pose[2], w)

func _apply_super(u: float, w: float) -> void:
	var sequence = _super_keys
	if char_idx == 1:
		sequence = [[0.0, 0.22, "jab"], [0.22, 0.44, "jab"], [0.44, 0.68, "jab"], [0.68, 0.86, "jab"], [0.86, 1.0, "aim"]]
	var style = "slash_h"
	var local_u = u
	for seg in sequence:
		if u >= float(seg[0]) and u <= float(seg[1]):
			style = seg[2]
			local_u = (u - float(seg[0])) / maxf(0.001, float(seg[1]) - float(seg[0]))
			break
	var pose = _sample(style, clampf(local_u, 0.0, 1.0))
	_apply_arm("Right", pose[0], pose[1], pose[2], w)
	if char_idx == 3:
		# left hand runs the mirrored flurry half a beat later
		var lp = _mirror_pose(_sample(style, clampf(1.0 - local_u, 0.0, 1.0)))
		_apply_arm("Left", lp[0], lp[1], lp[2], w)

func _mirror_pose(pose: Array) -> Array:
	return [
		Vector3(-pose[0].x, pose[0].y, pose[0].z),
		Vector3(-pose[1].x, pose[1].y, pose[1].z),
		Vector3(-pose[2].x, pose[2].y, pose[2].z),
	]

func _keys(style: String) -> Array:
	match style:
		"slash_h":
			return SLASH_H
		"slash_h_rev":
			return _mirror_keys(SLASH_H)
		"slash_d":
			return SLASH_D
		"slash_d_rev":
			return _mirror_keys(SLASH_D)
		"aim":
			return AIM
		"jab":
			return JAB
	return SLASH_H

func _mirror_keys(keys: Array) -> Array:
	var out := []
	for k in keys:
		out.append([k[0], Vector3(-k[1].x, k[1].y, k[1].z), Vector3(-k[2].x, k[2].y, k[2].z), Vector3(-k[3].x, k[3].y, k[3].z)])
	return out

func _sample(style: String, u: float) -> Array:
	var keys = _keys(style)
	for i in keys.size() - 1:
		var a = keys[i]
		var b = keys[i + 1]
		if u <= float(b[0]) or i == keys.size() - 2:
			var k = clampf((u - float(a[0])) / maxf(0.001, float(b[0]) - float(a[0])), 0.0, 1.0)
			k = k * k * (3.0 - 2.0 * k)
			return [
				(a[1] as Vector3).normalized().slerp((b[1] as Vector3).normalized(), k),
				(a[2] as Vector3).normalized().slerp((b[2] as Vector3).normalized(), k),
				(a[3] as Vector3).normalized().slerp((b[3] as Vector3).normalized(), k),
			]
	return [Vector3(0, 0, 1), Vector3(0, 0, 1), Vector3(0, 0, 1)]

func _from_to(from: Vector3, to: Vector3) -> Quaternion:
	var f = from.normalized()
	var t2 = to.normalized()
	var d = f.dot(t2)
	if d > 0.9999:
		return Quaternion.IDENTITY
	if d < -0.9999:
		var axis = f.cross(Vector3.UP)
		if axis.length() < 0.01:
			axis = f.cross(Vector3.RIGHT)
		return Quaternion(axis.normalized(), PI)
	return Quaternion(f, t2)

func _apply_arm(side: String, dir_upper: Vector3, dir_fore: Vector3, dir_blade: Vector3, w: float) -> void:
	var skel = get_skeleton()
	if skel == null:
		return
	var u: int = _idx.get(side + "UpperArm", -1)
	var l: int = _idx.get(side + "LowerArm", -1)
	var h: int = _idx.get(side + "Hand", -1)
	if u < 0 or l < 0 or h < 0:
		return
	var parent = skel.get_bone_parent(u)
	var parent_g = skel.get_bone_global_pose(parent).basis
	var u_g = skel.get_bone_global_pose(u).basis
	var cur_u_dir = (u_g * (_rest_dir[u] as Vector3)).normalized()
	var delta_u = _from_to(cur_u_dir, dir_upper)
	var target_u_g = Basis(delta_u) * u_g
	var target_u_local = (parent_g.inverse() * target_u_g).get_rotation_quaternion()
	var cur_u_local = skel.get_bone_pose_rotation(u)
	skel.set_bone_pose_rotation(u, cur_u_local.slerp(target_u_local, w))

	var eff_u_g = parent_g * Basis(skel.get_bone_pose_rotation(u))
	var l_g = eff_u_g * Basis(skel.get_bone_pose_rotation(l))
	var cur_l_dir = (l_g * (_rest_dir[l] as Vector3)).normalized()
	var delta_l = _from_to(cur_l_dir, dir_fore)
	var target_l_g = Basis(delta_l) * l_g
	var target_l_local = (eff_u_g.inverse() * target_l_g).get_rotation_quaternion()
	var cur_l_local = skel.get_bone_pose_rotation(l)
	skel.set_bone_pose_rotation(l, cur_l_local.slerp(target_l_local, w))

	var eff_l_g = eff_u_g * Basis(skel.get_bone_pose_rotation(l))
	var desired_hand_g = Basis(_from_to(Vector3(0, 0, 1), dir_blade))
	var target_h_local = (eff_l_g.inverse() * desired_hand_g).get_rotation_quaternion()
	var cur_h_local = skel.get_bone_pose_rotation(h)
	skel.set_bone_pose_rotation(h, cur_h_local.slerp(target_h_local, w))
	if _dbg and side == "Right":
		print("[SWING] blade desired=", dir_blade, " actual=", (skel.get_bone_global_pose(h).basis * Vector3(0, 0, 1)))
