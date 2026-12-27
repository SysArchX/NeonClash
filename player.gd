extends CharacterBody3D
class_name Fighter

# KayKit fighter: every character shares the same rig and clip names, so each
# strike is a real weapon swing / cast / shot from the pack. Grounded on y=0
# with a soft contact shadow; weapons come from the model handslots and the
# trail is measured from the actual weapon mesh.

const GROUND_Y := 0.0
const ARENA_RADIUS := 3.05
const ARENA_HALF := 4.6
const SPEED := 4.8
const ACCEL := 36.0
const FRICTION := 32.0
const GRAVITY := 24.0
const JUMP_V := 8.6
const SKILL_LOCK := 0.44
const MODEL_SCALE := 0.72

const LOOP_ANIMS := [
	"Idle", "Idle_B", "Idle_Combat", "Walking_A", "Walking_B", "Walking_C",
	"Running_A", "Running_B", "Running_Strafe_Left", "Running_Strafe_Right",
	"Blocking", "Jump_Idle", "2H_Melee_Idle", "Unarmed_Idle", "Spellcasting", "Unarmed_Pose",
]

var main: Node
var peer_id := 1
var char_idx := 0
var def: Dictionary = {}
var is_local := false
var color := Color(0.1, 0.85, 1.0)
var max_hp := 200.0
var hp := 200.0
var energy := 0.0
var dead := false
var can_control := false
var attacking := false
var attack_timer := 0.0
var dash_timer := 0.0
var dash_dir := Vector3.ZERO
var knock_vel := Vector3.ZERO
var vel_y := 0.0
var on_ground := true
var super_lock := false
var slam_active := false
var guarding := false
var guard_stun := 0.0
var freeze_timer := 0.0
var skill_cd := 0.0
var hit_invuln := 0.0
var target_pos := Vector3.ZERO
var target_yaw := 0.0
var remote_anim_state := 0

var anim: AnimationPlayer
var skel: Skeleton3D
var trail: WeaponTrail
var model: Node3D
var shape_node: CollisionShape3D
var pivot: Node3D
var flash_mat: StandardMaterial3D
var shadow_mat: StandardMaterial3D
var freeze_mat: StandardMaterial3D
var _meshes: Array = []
var _shadow_form := false
var _frozen_vis := false
var lunge_vel := Vector3.ZERO
var ground_glow: MeshInstance3D
var ground_glow_mat: StandardMaterial3D
var blob_shadow: MeshInstance3D
var aura_light: OmniLight3D
var aura_particles: CPUParticles3D
var weapon_node: Node3D
var _weapon_meshes: Array = []

var _current_anim := ""
var _state_timer := 0.0
var _flash_timer := 0.0
var _land_timer := 0.0
var _hit_anim_timer := 0.0
var _block_anim_timer := 0.0
var _die_timer := 0.0
var _recoil_tween: Tween
var _time := 0.0

func _ready():
	collision_layer = 0
	collision_mask = 0
	def = CharData.get_char(char_idx)
	max_hp = float(def.hp)
	hp = max_hp
	shape_node = CollisionShape3D.new()
	var cap = CapsuleShape3D.new()
	cap.radius = 0.34
	cap.height = 1.40
	shape_node.shape = cap
	shape_node.position.y = 0.70
	add_child(shape_node)

	pivot = Node3D.new()
	add_child(pivot)

	var ps = load(def.model)
	model = ps.instantiate()
	model.scale = Vector3.ONE * MODEL_SCALE
	pivot.add_child(model)
	anim = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if anim:
		_setup_animations()
		anim.play("Idle")
		_current_anim = "Idle"
	var meshes = model.find_children("*", "MeshInstance3D", true, false)
	_meshes = meshes
	flash_mat = StandardMaterial3D.new()
	flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flash_mat.albedo_color = Color(1.0, 0.85, 0.7, 0.55)
	flash_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	flash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shadow_mat = StandardMaterial3D.new()
	shadow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shadow_mat.albedo_color = Color(0.018, 0.012, 0.06, 0.88)
	shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	freeze_mat = StandardMaterial3D.new()
	freeze_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	freeze_mat.albedo_color = Color(0.45, 0.80, 1.0, 0.50)
	freeze_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	freeze_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	_setup_weapons()

	global_position = Vector3(position.x, GROUND_Y, position.z)
	rotation.y = target_yaw
	target_pos = global_position
	target_yaw = rotation.y
	_build_ground_fx()

func _setup_animations() -> void:
	for name in anim.get_animation_list():
		var a = anim.get_animation(name)
		if a == null:
			continue
		if name in LOOP_ANIMS:
			a.loop_mode = Animation.LOOP_LINEAR
		else:
			a.loop_mode = Animation.LOOP_NONE

func _handslot(slot_name: String) -> Node3D:
	var node = model.find_child(slot_name, true, false) as Node3D
	if node != null:
		return node
	if skel == null:
		return null
	var bone_name = "handslot.r" if slot_name == "handslot_r" else "handslot.l"
	var bi = skel.find_bone(bone_name)
	if bi < 0:
		return null
	var att = BoneAttachment3D.new()
	att.name = slot_name
	skel.add_child(att)
	att.bone_idx = bi
	return att

func _setup_weapons() -> void:
	var skels = model.find_children("*", "Skeleton3D", true, false)
	if not skels.is_empty():
		skel = skels[0] as Skeleton3D
	var show: Array = def.get("show", [])
	# hide every hand accessory that this fighter does not use
	for slot_name in ["handslot_r", "handslot_l"]:
		var slot = _handslot(slot_name)
		if slot == null:
			continue
		for ch in slot.get_children():
			if ch is MeshInstance3D:
				var keep = str(ch.name) in show
				(ch as MeshInstance3D).visible = keep
				if keep:
					_weapon_meshes.append(ch)
	# extra weapons for characters whose model has none (skeletons)
	var extra: Array = def.get("extra", [])
	for ex in extra:
		var slot_name = "handslot_r" if ex.slot == "r" else "handslot_l"
		var slot = _handslot(slot_name)
		if slot == null:
			continue
		var wps = load(ex.path)
		if wps == null:
			continue
		var wn = wps.instantiate() as Node3D
		if wn == null:
			continue
		var t: String = ex.get("type", "weapon")
		match t:
			"shield":
				wn.position = Vector3(0, 0.02, 0.16)
				wn.rotation = Vector3.ZERO
			"crossbow":
				wn.position = Vector3(-0.1, -0.01, 0)
				wn.rotation = Vector3(0, PI * 0.5, 0)
			"offhand":
				wn.position = Vector3(0, 0.03, 0)
				wn.rotation = Vector3.ZERO
			_:
				wn.position = Vector3(0, 0.03, 0)
				wn.rotation = Vector3(0, -PI, 0)
		if ex.has("scale"):
			wn.scale = Vector3.ONE * float(ex.scale)
		slot.add_child(wn)
		var wm = wn as MeshInstance3D
		if wm == null:
			var found = wn.find_children("*", "MeshInstance3D", true, false)
			if not found.is_empty():
				wm = found[0]
		if wm != null:
			_weapon_meshes.append(wm)
			if t == "weapon" or t == "crossbow":
				weapon_node = wm
	# preferred trail weapon: right-hand main weapon
	if weapon_node == null:
		for wm in _weapon_meshes:
			if str(wm.name) in ["1H_Sword", "2H_Sword", "2H_Axe", "1H_Axe", "2H_Staff", "1H_Wand", "Knife", "1H_Crossbow", "Skeleton_Blade", "Skeleton_Axe", "Skeleton_Staff"]:
				weapon_node = wm
				break
	if weapon_node == null and not _weapon_meshes.is_empty():
		weapon_node = _weapon_meshes[0]
	# the extra weapon instances keep their gltf node names (Skeleton_Blade etc.)
	if weapon_node != null:
		trail = WeaponTrail.new()
		trail.name = "WeaponTrail"
		add_child(trail)
		trail.tint = color
		trail.setup(weapon_node)

func _build_ground_fx() -> void:
	# soft dark contact shadow (keeps the fighter glued to the floor)
	var gt = Gradient.new()
	gt.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	gt.colors = PackedColorArray([Color(0, 0, 0, 0.72), Color(0, 0, 0, 0.42), Color(0, 0, 0, 0)])
	var tex = GradientTexture2D.new()
	tex.gradient = gt
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 64
	tex.height = 64
	blob_shadow = MeshInstance3D.new()
	var q = QuadMesh.new()
	q.size = Vector2(1.0, 1.0)
	blob_shadow.mesh = q
	var sm = StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.albedo_color = Color(1, 1, 1, 0.85)
	sm.albedo_texture = tex
	sm.disable_receive_shadows = true
	sm.no_depth_test = false
	blob_shadow.material_override = sm
	blob_shadow.rotation_degrees = Vector3(-90, 0, 0)
	blob_shadow.position = Vector3(0, 0.012, 0)
	blob_shadow.scale = Vector3(0.95, 0.60, 1.0)
	blob_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(blob_shadow)

	# soft colored glow around the feet (replaces the old hard ring)
	var gg = Gradient.new()
	gg.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	gg.colors = PackedColorArray([Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.20), Color(1, 1, 1, 0)])
	var gtex = GradientTexture2D.new()
	gtex.gradient = gg
	gtex.fill = GradientTexture2D.FILL_RADIAL
	gtex.fill_from = Vector2(0.5, 0.5)
	gtex.fill_to = Vector2(1.0, 0.5)
	gtex.width = 64
	gtex.height = 64
	ground_glow = MeshInstance3D.new()
	var gq = QuadMesh.new()
	gq.size = Vector2(1.0, 1.0)
	ground_glow.mesh = gq
	ground_glow_mat = StandardMaterial3D.new()
	ground_glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ground_glow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ground_glow_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	ground_glow_mat.albedo_texture = gtex
	ground_glow_mat.albedo_color = Color(color.r, color.g, color.b, 0.55)
	ground_glow_mat.disable_receive_shadows = true
	ground_glow.material_override = ground_glow_mat
	ground_glow.rotation_degrees = Vector3(-90, 0, 0)
	ground_glow.position = Vector3(0, 0.02, 0)
	ground_glow.scale = Vector3(1.65, 1.05, 1.0)
	ground_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground_glow)

	aura_light = OmniLight3D.new()
	aura_light.light_color = color
	aura_light.light_energy = 0.55
	aura_light.omni_range = 3.2
	aura_light.position.y = 1.0
	add_child(aura_light)

	var pmat = StandardMaterial3D.new()
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	pmat.billboard_keep_scale = true
	pmat.vertex_color_use_as_albedo = true
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	pmat.albedo_color = color
	pmat.albedo_texture = tex
	pmat.disable_receive_shadows = true
	aura_particles = CPUParticles3D.new()
	aura_particles.amount = 10
	aura_particles.lifetime = 1.4
	aura_particles.preprocess = 1.0
	aura_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	aura_particles.emission_sphere_radius = 0.32
	aura_particles.direction = Vector3.UP
	aura_particles.spread = 22.0
	aura_particles.gravity = Vector3(0, 0.9, 0)
	aura_particles.initial_velocity_min = 0.25
	aura_particles.initial_velocity_max = 0.8
	aura_particles.scale_amount_min = 0.06
	aura_particles.scale_amount_max = 0.16
	aura_particles.color = color
	var quad = QuadMesh.new()
	quad.size = Vector2(0.10, 0.10)
	quad.material = pmat
	aura_particles.mesh = quad
	aura_particles.position.y = 0.15
	aura_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(aura_particles)

func _anim_name(key: String, fallback := "") -> String:
	match key:
		"idle":
			return "Idle"
		"walk":
			return "Walking_A"
		"run":
			return "Running_A"
		"jump":
			return "Jump_Start"
		"air":
			return "Jump_Idle"
		"land":
			return "Jump_Land"
		"dodge":
			return "Dodge_Backward"
		"block":
			return "Blocking"
		"block_hit":
			return "Block_Hit"
		"hit":
			return "Hit_A"
		"death":
			return "Death_A"
	return fallback

func play_loop(name: String, blend := 0.14):
	if anim == null or not anim.has_animation(name):
		return
	if _current_anim == name and anim.is_playing():
		return
	_current_anim = name
	anim.play(name, blend)

func _action_def(kind: String) -> Dictionary:
	if kind == "skill":
		var sk: Dictionary = def.get("skill", {})
		return {"clip": sk.get("clip", "Block_Attack"), "speed": float(sk.get("speed", 2.4)), "lock": SKILL_LOCK}
	return CharData.clips_for(char_idx).get(kind, {})

func _attack_duration(kind: String) -> float:
	match kind:
		"punch":
			return 0.34
		"kick":
			return 0.38
		"ranged":
			return 0.40
		"skill":
			return SKILL_LOCK
		"super":
			return 0.88
	return 0.34

func start_lunge(kind: String):
	var fwd = Vector3(signf(sin(rotation.y)), 0.0, 0.0)
	match kind:
		"punch":
			lunge_vel = fwd * 4.0
		"kick":
			lunge_vel = fwd * 3.0
		"super":
			lunge_vel = fwd * 4.6
		"ranged":
			lunge_vel = fwd * 0.8
		"skill":
			lunge_vel = fwd * 1.0

func set_shadow_form(on: bool):
	_shadow_form = on
	if _flash_timer > 0.0:
		return
	_apply_overlay()

func _apply_overlay() -> void:
	var overlay: Material = null
	if _frozen_vis and freeze_timer > 0.0:
		overlay = freeze_mat
	elif _shadow_form:
		overlay = shadow_mat
	for m in _meshes:
		if is_instance_valid(m):
			m.material_overlay = overlay

func play_action_anim(kind: String):
	if anim == null:
		return
	var info = _action_def(kind)
	if info.is_empty():
		return
	var clip_n = str(info.clip)
	if not anim.has_animation(clip_n):
		return
	guarding = false
	_block_anim_timer = 0.0
	super_lock = kind == "super"
	_current_anim = clip_n
	anim.play(clip_n, 0.06, float(info.speed))
	attacking = true
	attack_timer = maxf(attack_timer, float(info.lock))
	start_lunge(kind)

func play_hit_anim() -> void:
	if anim == null or dead:
		return
	guarding = false
	_hit_anim_timer = 0.26
	if anim.has_animation("Hit_A"):
		_current_anim = "Hit_A"
		anim.play("Hit_A", 0.04, 2.4)

func frozen() -> bool:
	return freeze_timer > 0.0

func on_block(dmg: float, dir: Vector3, knock: float):
	hp = maxf(0.0, hp - dmg)
	hit_invuln = 0.08
	if is_local:
		dir.z = 0.0
		knock_vel += dir * knock
		knock_vel.z = 0.0
	_flash_timer = 0.10
	for m in _meshes:
		if is_instance_valid(m):
			m.material_overlay = flash_mat
	if hp > 0.0:
		play_block_hit_anim()
	if _block_anim_timer > 0.0 and pivot and not dead:
		if _recoil_tween and _recoil_tween.is_valid():
			_recoil_tween.kill()
		_recoil_tween = create_tween()
		_recoil_tween.tween_property(pivot, "rotation:x", -0.14, 0.04)
		_recoil_tween.tween_property(pivot, "rotation:x", 0.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if hp <= 0.0:
		_die()

func apply_freeze(t: float) -> void:
	freeze_timer = maxf(freeze_timer, t)
	guarding = false
	attacking = false
	attack_timer = 0.0
	lunge_vel = Vector3.ZERO
	_frozen_vis = true
	if _flash_timer <= 0.0:
		_apply_overlay()

func apply_stun(t: float) -> void:
	guard_stun = maxf(guard_stun, t)
	guarding = false
	attacking = false
	attack_timer = 0.0
	lunge_vel = Vector3.ZERO

func play_block_hit_anim() -> void:
	if anim == null:
		return
	_block_anim_timer = 0.22
	if anim.has_animation("Block_Hit"):
		_current_anim = "Block_Hit"
		anim.play("Block_Hit", 0.04, 2.8)

func try_jump():
	if not is_local or not can_control or dead or not on_ground:
		return
	if guard_stun > 0.0 or freeze_timer > 0.0:
		return
	guarding = false
	vel_y = JUMP_V
	on_ground = false
	if anim and anim.has_animation("Jump_Start"):
		_current_anim = "Jump_Start"
		anim.play("Jump_Start", 0.06, 1.5)
	if main:
		main._play_sfx("dash", -10.0, 1.25)
	_send_state()

func set_remote_state(pos: Vector3, yaw: float, anim_state: int):
	if target_pos.distance_to(pos) > 4.0:
		global_position = Vector3(pos.x, maxf(pos.y, GROUND_Y), 0.0)
	target_pos = Vector3(pos.x, maxf(pos.y, GROUND_Y), 0.0)
	target_yaw = yaw
	remote_anim_state = anim_state

func _face_opponent_now():
	if main == null:
		return
	var opp = main.opponent(self)
	if opp == null:
		return
	var to = opp.global_position - global_position
	if absf(to.x) > 0.05:
		rotation.y = atan2(to.x, 0.0)

func _face_opponent_slow(delta: float):
	if main == null:
		return
	var opp = main.opponent(self)
	if opp == null:
		return
	var to = opp.global_position - global_position
	if absf(to.x) > 0.05:
		var tr = atan2(to.x, 0.0)
		rotation.y = lerp_angle(rotation.y, tr, 1.0 - exp(-8.0 * delta))

func _get_move_input() -> Vector2:
	var v = Vector2.ZERO
	if main and main.get_touch_move().length() > 0.08:
		v = main.get_touch_move()
		v.y = 0.0
	else:
		if Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
			v.x -= 1.0
		if Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
			v.x += 1.0
	if v.length() > 1.0:
		v = v.normalized()
	return v

func _unhandled_input(event):
	if not is_local or not can_control or dead:
		return
	if event is InputEventKey and not event.echo:
		if event.keycode == KEY_B:
			try_guard(event.pressed)
			return
		if not event.pressed:
			return
		match event.keycode:
			KEY_J:
				try_attack("punch")
			KEY_K, KEY_I:
				try_attack("kick")
			KEY_U, KEY_E:
				try_attack("ranged")
			KEY_SPACE, KEY_SHIFT:
				try_dash()
			KEY_L, KEY_O:
				try_super()
			KEY_Q, KEY_H:
				try_skill()
			KEY_W, KEY_UP:
				try_jump()

func _can_start_action(need_control := true) -> bool:
	if dead or (need_control and not can_control) or guard_stun > 0.0 or freeze_timer > 0.0:
		return false
	if attacking and attack_timer > 0.14:
		return false
	if dash_timer > 0.05:
		return false
	return true

func try_attack_remote(kind: String):
	if not _can_start_action(false):
		return
	if not CharData.clips_for(char_idx).has(kind):
		return
	_face_opponent_now()
	attacking = true
	attack_timer = _action_def(kind).lock
	_current_anim = ""
	play_action_anim(kind)
	if main:
		main.local_attack(peer_id, kind, rotation.y)

func try_super_remote():
	if not _can_start_action(false):
		return
	if energy < 100.0:
		return
	_face_opponent_now()
	if main:
		main.local_super(peer_id, rotation.y)

func try_skill_remote():
	if not _can_start_action(false):
		return
	if skill_cd > 0.0:
		return
	_face_opponent_now()
	attacking = true
	skill_cd = float(def.skill.cd)
	attack_timer = SKILL_LOCK
	_current_anim = ""
	play_action_anim("skill")
	if main:
		main.local_skill(peer_id, rotation.y)

func try_guard_remote(on: bool):
	if dead:
		return
	if on:
		if not _can_start_action(false):
			return
		guarding = true
		attacking = false
		attack_timer = 0.0
		lunge_vel = Vector3.ZERO
		if anim and anim.has_animation("Blocking"):
			_current_anim = "Blocking"
			anim.play("Blocking", 0.08, 1.4)
	else:
		guarding = false
		if _current_anim == "Blocking":
			_current_anim = ""
			play_loop("Idle")
	if main:
		main.local_guard(peer_id, on)

func try_attack(kind: String):
	if not is_local or not _can_start_action():
		return
	if not CharData.clips_for(char_idx).has(kind):
		return
	_face_opponent_now()
	guarding = false
	attacking = true
	attack_timer = _action_def(kind).lock
	_current_anim = ""
	play_action_anim(kind)
	if main:
		main.local_attack(peer_id, kind, rotation.y)
	_send_state()

func try_skill():
	if not is_local or not _can_start_action():
		return
	if skill_cd > 0.0:
		return
	_face_opponent_now()
	guarding = false
	attacking = true
	attack_timer = SKILL_LOCK
	_current_anim = ""
	play_action_anim("skill")
	if main:
		main.local_skill(peer_id, rotation.y)
	_send_state()

func try_guard(on: bool):
	if not is_local or dead or not can_control:
		return
	if on:
		if not _can_start_action():
			return
		_face_opponent_now()
		guarding = true
		attacking = false
		attack_timer = 0.0
		lunge_vel = Vector3.ZERO
		if anim and anim.has_animation("Blocking"):
			_current_anim = "Blocking"
			anim.play("Blocking", 0.08, 1.4)
		if main:
			main.local_guard(peer_id, true)
		_send_state()
	else:
		if guarding:
			guarding = false
			if _current_anim == "Blocking":
				_current_anim = ""
				play_loop("Idle")
			if main:
				main.local_guard(peer_id, false)
			_send_state()

func try_dash():
	if not is_local or dead or not can_control or guard_stun > 0.0 or freeze_timer > 0.0 or dash_timer > 0.05:
		return
	var v = _get_move_input()
	var dir = Vector3.ZERO
	if absf(v.x) > 0.15:
		dir = Vector3(signf(v.x), 0, 0)
	elif main and main.opponent(self):
		var opp = main.opponent(self)
		var away = global_position - opp.global_position
		away.y = 0
		away.z = 0
		dir = (Vector3(signf(away.x), 0, 0) if absf(away.x) > 0.05 else Vector3(-sin(rotation.y), 0, 0))
	else:
		dir = -Vector3(sin(rotation.y), 0, cos(rotation.y))
	_start_dash(dir)

func try_dash_dir(x: float):
	if not is_local or dead or not can_control or guard_stun > 0.0 or freeze_timer > 0.0 or dash_timer > 0.05:
		return
	if absf(x) < 0.05:
		try_dash()
		return
	_start_dash(Vector3(signf(x), 0, 0))

func _start_dash(dir: Vector3):
	guarding = false
	dash_dir = Vector3(signf(dir.x), 0, 0) if absf(dir.x) > 0.001 else dir
	dash_timer = 0.22
	attack_timer = 0.0
	attacking = false
	super_lock = false
	var clip_n := "Dodge_Backward"
	if main and main.opponent(self):
		var to = main.opponent(self).global_position - global_position
		var fwd = signf(sin(rotation.y)) * signf(to.x) if absf(sin(rotation.y)) > 0.1 else 1.0
		if absf(dir.x) > 0.2 and absf(to.x) > 0.5:
			# moving toward the opponent = forward roll, away = backstep
			if signf(dir.x) == signf(to.x):
				clip_n = "Dodge_Forward"
			else:
				clip_n = "Dodge_Backward"
	if anim and anim.has_animation(clip_n):
		_current_anim = clip_n
		anim.play(clip_n, 0.05, 2.2)
	if main:
		main._play_sfx("dash", -5.0, randf_range(0.95, 1.08))
		main.spawn_dash_vfx(global_position, color)
	_send_state()

func try_slam():
	if not is_local or not can_control or dead:
		return
	if not on_ground:
		vel_y = minf(vel_y, -22.0)
		slam_active = true
		if main:
			main._play_sfx("dash", -8.0, 0.75)
	else:
		try_dash()

func try_super():
	if not is_local or not _can_start_action():
		return
	if energy < 100.0:
		return
	_face_opponent_now()
	guarding = false
	if main:
		main.local_super(peer_id, rotation.y)
	_send_state()

func on_hit(dmg: float, dir: Vector3, knock: float, is_super: bool, _kind: String):
	hp = maxf(0.0, hp - dmg)
	hit_invuln = 0.10
	if is_local:
		dir.z = 0.0
		knock_vel += dir * knock
		knock_vel.z = 0.0
		# heavy hits pop the victim slightly off the floor
		if (is_super or knock >= 7.0) and on_ground and hp > 0.0:
			vel_y = maxf(vel_y, 2.4 if not is_super else 3.4)
			on_ground = false
		attacking = false
		attack_timer = 0.0
		super_lock = false
		guarding = false
		lunge_vel = Vector3.ZERO
	_flash_timer = 0.14
	if _meshes.size() > 0 and flash_mat:
		for m in _meshes:
			if is_instance_valid(m):
				m.material_overlay = flash_mat
	if hp > 0.0:
		play_hit_anim()
	if pivot:
		if _recoil_tween and _recoil_tween.is_valid():
			_recoil_tween.kill()
		pivot.rotation = Vector3.ZERO
		_recoil_tween = create_tween()
		_recoil_tween.tween_property(pivot, "rotation:x", -0.55 if is_super else -0.30, 0.05)
		_recoil_tween.tween_property(pivot, "rotation:x", 0.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if hp <= 0.0:
		_die()

func _die():
	if dead:
		return
	dead = true
	can_control = false
	attacking = false
	guarding = false
	attack_timer = 0.0
	dash_timer = 0.0
	lunge_vel = Vector3.ZERO
	set_shadow_form(false)
	velocity = Vector3.ZERO
	knock_vel = Vector3.ZERO
	if _recoil_tween and _recoil_tween.is_valid():
		_recoil_tween.kill()
	if pivot:
		pivot.rotation = Vector3.ZERO
	if anim and anim.has_animation("Death_A"):
		_current_anim = "Death_A"
		anim.play("Death_A", 0.08, 1.35)
		_die_timer = 0.75
	elif anim:
		anim.stop()

func reset(pos: Vector3, yaw: float):
	if _recoil_tween and _recoil_tween.is_valid():
		_recoil_tween.kill()
	dead = false
	max_hp = float(def.hp)
	hp = max_hp
	energy = 0.0
	attacking = false
	attack_timer = 0.0
	dash_timer = 0.0
	velocity = Vector3.ZERO
	knock_vel = Vector3.ZERO
	_flash_timer = 0.0
	can_control = false
	vel_y = 0.0
	on_ground = true
	super_lock = false
	slam_active = false
	guarding = false
	guard_stun = 0.0
	freeze_timer = 0.0
	_frozen_vis = false
	skill_cd = 0.0
	hit_invuln = 0.0
	_land_timer = 0.0
	_hit_anim_timer = 0.0
	_block_anim_timer = 0.0
	_die_timer = 0.0
	lunge_vel = Vector3.ZERO
	_shadow_form = false
	for m in _meshes:
		if is_instance_valid(m):
			m.material_overlay = null
	if pivot:
		pivot.rotation = Vector3.ZERO
		pivot.position = Vector3.ZERO
		pivot.scale = Vector3.ONE
	global_position = pos
	target_pos = pos
	rotation.y = yaw
	target_yaw = yaw
	remote_anim_state = 0
	_current_anim = ""
	if anim:
		anim.stop()
		anim.play("Idle", 0.1)
		_current_anim = "Idle"

func _send_state():
	if main == null:
		return
	if not main.is_online():
		return
	var other = main.get_other_peer(peer_id)
	if other <= 0:
		return
	var sp = Vector2(velocity.x, velocity.z).length()
	var st = 0
	if attacking or dash_timer > 0.0:
		st = 0
	elif sp > 3.3:
		st = 2
	elif sp > 0.4:
		st = 1
	main.rpc_id(other, "net_state", peer_id, global_position, rotation.y, st)

func _send_state_throttled(delta: float):
	_state_timer -= delta
	if _state_timer <= 0.0:
		_state_timer = 1.0 / 30.0
		_send_state()

func _apply_gravity(delta: float):
	if global_position.y > GROUND_Y + 0.001 or vel_y > 0.0:
		vel_y -= GRAVITY * delta
		global_position.y += vel_y * delta
		if global_position.y <= GROUND_Y:
			global_position.y = GROUND_Y
			vel_y = 0.0
			on_ground = true
			_land()
	else:
		global_position.y = GROUND_Y
		vel_y = 0.0
		on_ground = true

func _land():
	if slam_active:
		slam_active = false
		if main:
			main.spawn_slam_vfx(global_position, color)
	if pivot and not dead:
		pivot.scale = Vector3(1.05, 0.90, 1.05)
		var tw = create_tween()
		tw.tween_property(pivot, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if anim and anim.has_animation("Jump_Land") and _hit_anim_timer <= 0.0:
		_land_timer = 0.18
		_current_anim = "Jump_Land"
		anim.play("Jump_Land", 0.05, 2.4)

func _clamp_position():
	global_position.x = clampf(global_position.x, -ARENA_HALF, ARENA_HALF)
	global_position.z = 0.0
	global_position.y = maxf(global_position.y, GROUND_Y)

func _update_weapon_glow():
	if trail != null:
		trail.set_boost(_time, super_lock, energy >= 100.0)

func _update_locomotion_anim():
	var sp = Vector2(velocity.x, velocity.z).length()
	if guard_stun > 0.0 or freeze_timer > 0.0 or guarding or _hit_anim_timer > 0.0:
		return
	# keep the walk/jump animation while airborne
	if not on_ground and anim and anim.has_animation("Jump_Idle"):
		play_loop("Jump_Idle", 0.12)
		return
	if sp > 3.3:
		play_loop("Running_A", 0.12)
	elif sp > 0.4:
		play_loop("Walking_A", 0.12)
	else:
		play_loop("Idle", 0.16)

func _process(delta):
	_time += delta
	if aura_light:
		aura_light.light_energy = 0.50 + 0.16 * sin(_time * 3.0 + float(peer_id))
	if ground_glow:
		ground_glow_mat.albedo_color = Color(color.r, color.g, color.b, 0.42 + 0.14 * sin(_time * 2.6 + float(peer_id)) + (0.25 if super_lock else 0.0))
	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _flash_timer <= 0.0:
			_apply_overlay()
	# contact shadow reacts to jump height
	if blob_shadow:
		var h = maxf(0.0, global_position.y - GROUND_Y)
		var k = clampf(1.0 - h * 0.30, 0.45, 1.0)
		blob_shadow.scale = Vector3(0.95 * k, 0.60 * k, 1.0)
		var bm = blob_shadow.material_override as StandardMaterial3D
		if bm:
			bm.albedo_color = Color(1, 1, 1, 0.85 * k)
	if ground_glow:
		ground_glow.scale = Vector3(1.65, 1.05, 1.0) * clampf(1.0 - maxf(0.0, global_position.y - GROUND_Y) * 0.25, 0.55, 1.0)

	_update_weapon_glow()

	# timers (all fighters)
	hit_invuln = maxf(0.0, hit_invuln - delta)
	skill_cd = maxf(0.0, skill_cd - delta)
	_land_timer = maxf(0.0, _land_timer - delta)
	_hit_anim_timer = maxf(0.0, _hit_anim_timer - delta)
	_block_anim_timer = maxf(0.0, _block_anim_timer - delta)
	if _die_timer > 0.0:
		_die_timer -= delta
		if _die_timer <= 0.0 and anim:
			anim.pause()
	if guard_stun > 0.0:
		guard_stun = maxf(0.0, guard_stun - delta)
		if guard_stun <= 0.0 and _current_anim == "Blocking":
			_current_anim = ""
	if freeze_timer > 0.0:
		freeze_timer = maxf(0.0, freeze_timer - delta)
		if freeze_timer <= 0.0 and _frozen_vis:
			_frozen_vis = false
			_apply_overlay()

	if not is_local:
		attack_timer = maxf(0.0, attack_timer - delta)
		if attack_timer <= 0.0:
			attacking = false
			super_lock = false
		if not dead:
			if lunge_vel.length() > 0.05:
				global_position.x += lunge_vel.x * delta
				lunge_vel = lunge_vel.move_toward(Vector3.ZERO, 5.5 * delta)
			global_position = global_position.lerp(target_pos, 1.0 - exp(-16.0 * delta))
			global_position.z = 0.0
			rotation.y = lerp_angle(rotation.y, target_yaw, 1.0 - exp(-16.0 * delta))
		if not dead and not attacking:
			if guarding:
				play_loop("Blocking", 0.12)
			elif hit_invuln <= 0.0 and _hit_anim_timer <= 0.0:
				var names = ["Idle", "Walking_A", "Running_A"]
				play_loop(names[clampi(remote_anim_state, 0, 2)])
		return

	attack_timer = maxf(0.0, attack_timer - delta)
	if attack_timer <= 0.0:
		attacking = false
		super_lock = false
	dash_timer = maxf(0.0, dash_timer - delta)
	knock_vel.z = 0.0

	if dead:
		velocity = Vector3.ZERO
		knock_vel = Vector3.ZERO
		_send_state_throttled(delta)
		return

	if not can_control or freeze_timer > 0.0 or guard_stun > 0.0:
		velocity = velocity.move_toward(Vector3.ZERO, FRICTION * delta)
		if knock_vel.length() > 0.05:
			global_position += knock_vel * delta
			knock_vel = knock_vel.move_toward(Vector3.ZERO, 30.0 * delta)
		if lunge_vel.length() > 0.05:
			global_position.x += lunge_vel.x * delta
			lunge_vel = lunge_vel.move_toward(Vector3.ZERO, 5.5 * delta)
		global_position += velocity * delta
		_apply_gravity(delta)
		_clamp_position()
		if freeze_timer <= 0.0 and guard_stun <= 0.0 and _hit_anim_timer <= 0.0:
			_update_locomotion_anim()
		_send_state_throttled(delta)
		return

	if guarding:
		velocity = velocity.move_toward(Vector3.ZERO, FRICTION * delta)
		global_position += velocity * delta
		if knock_vel.length() > 0.05:
			global_position += knock_vel * delta
			knock_vel = knock_vel.move_toward(Vector3.ZERO, 30.0 * delta)
		_apply_gravity(delta)
		_clamp_position()
		if _block_anim_timer <= 0.0:
			play_loop("Blocking", 0.10)
		_send_state_throttled(delta)
		return

	var move = _get_move_input()
	var dir = Vector3(move.x, 0, 0)
	if dash_timer > 0.0:
		velocity = velocity.move_toward(dash_dir * 13.5, 140.0 * delta)
	elif dir.length() > 0.08:
		dir = dir.normalized()
		velocity = velocity.move_toward(dir * SPEED, ACCEL * delta)
		var tr = atan2(dir.x, dir.z)
		rotation.y = lerp_angle(rotation.y, tr, 1.0 - exp(-16.0 * delta))
	else:
		velocity = velocity.move_toward(Vector3.ZERO, FRICTION * delta)

	if knock_vel.length() > 0.05:
		global_position += knock_vel * delta
		knock_vel = knock_vel.move_toward(Vector3.ZERO, 30.0 * delta)
	if lunge_vel.length() > 0.05:
		global_position.x += lunge_vel.x * delta
		lunge_vel = lunge_vel.move_toward(Vector3.ZERO, 5.5 * delta)

	global_position += velocity * delta
	_apply_gravity(delta)
	_clamp_position()

	# body lean while running
	if pivot and not dead and attack_timer <= 0.0 and on_ground:
		var fwd_speed = velocity.x * signf(sin(rotation.y))
		var lean = clampf(fwd_speed * 0.028, -0.11, 0.16)
		if dash_timer > 0.0:
			lean = 0.26
		pivot.rotation.x = lerp_angle(pivot.rotation.x, lean, 1.0 - exp(-9.0 * delta))

	if attack_timer <= 0.0 and dash_timer <= 0.0 and dir.length() <= 0.08 and velocity.length() < 0.6:
		_face_opponent_slow(delta)

	if attack_timer <= 0.0 and dash_timer <= 0.0 and on_ground and _land_timer <= 0.0 and _hit_anim_timer <= 0.0:
		_update_locomotion_anim()

	_send_state_throttled(delta)
