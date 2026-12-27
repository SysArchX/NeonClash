extends CharacterBody3D
class_name Fighter

const GROUND_Y := 1.56
const ARENA_RADIUS := 3.05
const ARENA_HALF := 4.6
const SPEED := 4.7
const ACCEL := 34.0
const FRICTION := 30.0
const MAX_HP := 200.0
const GRAVITY := 22.0
const JUMP_V := 8.4

const CHAR_FILES := [
	"res://assets/chars/samurai.glb",
	"res://assets/chars/robot.glb",
	"res://assets/chars/android.glb",
	"res://assets/chars/girl.glb",
	"res://assets/chars/soldier.glb",
]

const LOOP_ANIMS := [
	"idle-a", "walk", "jog", "cheer-two-arms", "dance-charleston",
	"dance-reach-hip", "dance-arm-pump", "dance-body-roll", "dance-simple",
	"moonwalk", "dab", "guitar-playing", "drumming", "jumping-jacks", "zombie-walk"
]

const ACTION_ANIMS := {
	"punch": {"clip": "punch-cross", "speed": 2.25, "lock": 0.50},
	"kick": {"clip": "kick-roundhouse", "speed": 1.85, "lock": 0.68},
	"super": {"clip": "kick-roundhouse", "speed": 1.55, "lock": 0.88},
	"ranged": {"clip": "punch-cross", "speed": 1.55, "lock": 0.52},
}

var main: Node
var peer_id := 1
var char_idx := 0
var is_local := false
var color := Color(0.1, 0.85, 1.0)
var hp := MAX_HP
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
var target_pos := Vector3.ZERO
var target_yaw := 0.0
var remote_anim_state := 0

var anim: AnimationPlayer
var skel: Skeleton3D
var swing: WeaponSwing
var weapon_rigs: Array[WeaponRig] = []
var model: Node3D
var shape_node: CollisionShape3D
var pivot: Node3D
var model_mesh: MeshInstance3D
var flash_mat: StandardMaterial3D
var shadow_mat: StandardMaterial3D
var _meshes: Array = []
var _shadow_form := false
var lunge_vel := Vector3.ZERO
var aura_ring: MeshInstance3D
var aura_light: OmniLight3D
var aura_particles: CPUParticles3D

var _current_anim := ""
var _state_timer := 0.0
var _flash_timer := 0.0
var _recoil_tween: Tween
var _ko_tween: Tween
var _time := 0.0

func _ready():
	collision_layer = 0
	collision_mask = 0
	shape_node = CollisionShape3D.new()
	var cap = CapsuleShape3D.new()
	cap.radius = 0.36
	cap.height = 1.72
	shape_node.shape = cap
	shape_node.position.y = 0.86
	add_child(shape_node)

	pivot = Node3D.new()
	add_child(pivot)

	var ps = load(CHAR_FILES[char_idx % CHAR_FILES.size()])
	model = ps.instantiate()
	pivot.add_child(model)
	anim = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if anim:
		_setup_animations()
		anim.play("idle-a")
		_current_anim = "idle-a"
	var meshes = model.find_children("*", "MeshInstance3D", true, false)
	_meshes = meshes
	if meshes.size() > 0:
		model_mesh = meshes[0] as MeshInstance3D
		flash_mat = StandardMaterial3D.new()
		flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		flash_mat.albedo_color = Color(1.0, 0.85, 0.7, 0.55)
		flash_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		flash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		shadow_mat = StandardMaterial3D.new()
		shadow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		shadow_mat.albedo_color = Color(0.018, 0.012, 0.06, 0.88)
		shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	_attach_weapons()

	global_position = Vector3(position.x, GROUND_Y, position.z)
	rotation.y = target_yaw
	target_pos = global_position
	target_yaw = rotation.y
	_build_aura()

func _attach_weapons():
	var skels = model.find_children("*", "Skeleton3D", true, false)
	if skels.is_empty():
		return
	skel = skels[0] as Skeleton3D
	# skeleton modifier that swings the weapon arm itself during attacks
	swing = WeaponSwing.new()
	swing.name = "WeaponSwing"
	skel.add_child(swing)
	swing.setup(char_idx, skel)
	for hand in ["RightHand", "LeftHand"]:
		if skel.find_bone(hand) < 0:
			continue
		var att = BoneAttachment3D.new()
		att.name = "WeaponAttach_" + hand
		skel.add_child(att)
		att.bone_name = hand
		var rig = WeaponRig.build_for(char_idx, color, "right" if hand == "RightHand" else "left")
		att.add_child(rig)
		weapon_rigs.append(rig)

func _build_aura():
	if aura_ring != null:
		return
	var m = StandardMaterial3D.new()
	m.albedo_color = Color(0.01, 0.01, 0.01)
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = 4.5
	m.roughness = 0.3
	aura_ring = MeshInstance3D.new()
	var torus = TorusMesh.new()
	torus.inner_radius = 0.50
	torus.outer_radius = 0.57
	torus.rings = 16
	torus.ring_segments = 6
	aura_ring.mesh = torus
	aura_ring.material_override = m
	aura_ring.position.y = 0.05
	aura_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(aura_ring)

	aura_light = OmniLight3D.new()
	aura_light.light_color = color
	aura_light.light_energy = 0.65
	aura_light.omni_range = 3.2
	aura_light.position.y = 1.0
	add_child(aura_light)

	aura_particles = CPUParticles3D.new()
	aura_particles.amount = 12
	aura_particles.lifetime = 1.3
	aura_particles.preprocess = 1.0
	aura_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	aura_particles.emission_sphere_radius = 0.42
	aura_particles.direction = Vector3.UP
	aura_particles.spread = 22.0
	aura_particles.gravity = Vector3(0, 0.9, 0)
	aura_particles.initial_velocity_min = 0.25
	aura_particles.initial_velocity_max = 0.8
	aura_particles.scale_amount_min = 0.035
	aura_particles.scale_amount_max = 0.08
	aura_particles.color = color
	var quad = QuadMesh.new()
	quad.size = Vector2(0.08, 0.08)
	var pmat = StandardMaterial3D.new()
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	pmat.vertex_color_use_as_albedo = true
	pmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	pmat.albedo_color = color
	pmat.disable_receive_shadows = true
	quad.material = pmat
	aura_particles.mesh = quad
	aura_particles.position.y = 0.15
	aura_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(aura_particles)

func _setup_animations():
	for name in anim.get_animation_list():
		var a = anim.get_animation(name)
		if a:
			if name in LOOP_ANIMS:
				a.loop_mode = Animation.LOOP_LINEAR
			else:
				a.loop_mode = Animation.LOOP_NONE

func play_loop(name: String):
	if anim == null or not anim.has_animation(name):
		return
	if _current_anim == name and anim.is_playing():
		return
	_current_anim = name
	anim.play(name, 0.16)

func _attack_duration(kind: String) -> float:
	match kind:
		"punch":
			return 0.30
		"kick":
			return 0.38
		"ranged":
			return 0.42
		"super":
			return 0.88
	return 0.32

func start_lunge(kind: String):
	var fwd = Vector3(signf(sin(rotation.y)), 0.0, 0.0)
	match kind:
		"punch":
			lunge_vel = fwd * 4.2
		"kick":
			lunge_vel = fwd * 3.2
		"super":
			lunge_vel = fwd * 5.0
		"ranged":
			lunge_vel = fwd * 1.2

func set_shadow_form(on: bool):
	_shadow_form = on
	if _flash_timer > 0.0:
		return
	for m in _meshes:
		if is_instance_valid(m):
			m.material_overlay = shadow_mat if on else null

func play_action_anim(kind: String):
	if anim == null:
		return
	var info = ACTION_ANIMS.get(kind)
	if info == null:
		return
	super_lock = kind == "super"
	_current_anim = info.clip
	anim.play(info.clip, 0.07, info.speed)
	attacking = true
	attack_timer = maxf(attack_timer, info.lock)
	if swing != null:
		swing.start(kind, _attack_duration(kind))
	start_lunge(kind)

func try_jump():
	if not is_local or not can_control or dead or not on_ground:
		return
	vel_y = JUMP_V
	on_ground = false
	if anim and anim.has_animation("jump-2"):
		_current_anim = "jump-2"
		anim.play("jump-2", 0.07, 1.15)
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
	if event is InputEventKey and event.pressed and not event.echo:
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
			KEY_W, KEY_UP:
				try_jump()

func try_attack_remote(kind: String):
	if dead or attacking or dash_timer > 0.05:
		return
	if not ACTION_ANIMS.has(kind):
		return
	_face_opponent_now()
	attacking = true
	attack_timer = ACTION_ANIMS[kind].lock
	_current_anim = ""
	play_action_anim(kind)
	if main:
		main.local_attack(peer_id, kind, rotation.y)

func try_super_remote():
	if dead or attacking or dash_timer > 0.05:
		return
	if energy < 100.0:
		return
	_face_opponent_now()
	if main:
		main.local_super(peer_id, rotation.y)

func try_attack(kind: String):
	if not is_local or not can_control or dead:
		return
	if not ACTION_ANIMS.has(kind):
		return
	_face_opponent_now()
	attacking = true
	attack_timer = ACTION_ANIMS[kind].lock
	_current_anim = ""
	play_action_anim(kind)
	_send_state()
	if main:
		main.local_attack(peer_id, kind, rotation.y)

func try_dash():
	if not is_local or not can_control or dead or dash_timer > 0.05:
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
	if not is_local or not can_control or dead or dash_timer > 0.05:
		return
	if absf(x) < 0.05:
		try_dash()
		return
	_start_dash(Vector3(signf(x), 0, 0))

func _start_dash(dir: Vector3):
	dash_dir = Vector3(signf(dir.x), 0, 0) if absf(dir.x) > 0.001 else dir
	dash_timer = 0.22
	attack_timer = 0.0
	attacking = false
	super_lock = false
	_current_anim = "backflip"
	if anim and anim.has_animation("backflip"):
		anim.play("backflip", 0.05, 2.4)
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
	if not is_local or not can_control or dead:
		return
	if energy < 100.0:
		return
	_face_opponent_now()
	_send_state()
	if main:
		main.local_super(peer_id, rotation.y)

func on_hit(dmg: float, dir: Vector3, knock: float, is_super: bool, _kind: String):
	hp = maxf(0.0, hp - dmg)
	if is_local:
		dir.z = 0.0
		knock_vel += dir * knock
		knock_vel.z = 0.0
		attacking = false
		attack_timer = 0.0
		super_lock = false
	_flash_timer = 0.14
	if _meshes.size() > 0 and flash_mat:
		for m in _meshes:
			if is_instance_valid(m):
				m.material_overlay = flash_mat
	if _recoil_tween and _recoil_tween.is_valid():
		_recoil_tween.kill()
	if pivot:
		pivot.rotation.x = 0.0
		_recoil_tween = create_tween()
		_recoil_tween.tween_property(pivot, "rotation:x", -0.78 if is_super else -0.40, 0.06)
		_recoil_tween.tween_property(pivot, "rotation:x", 0.0, 0.24)
	if hp <= 0.0:
		_die()

func _die():
	if dead:
		return
	dead = true
	can_control = false
	attacking = false
	attack_timer = 0.0
	dash_timer = 0.0
	lunge_vel = Vector3.ZERO
	set_shadow_form(false)
	if swing != null:
		swing.stop()
	velocity = Vector3.ZERO
	knock_vel = Vector3.ZERO
	if _recoil_tween and _recoil_tween.is_valid():
		_recoil_tween.kill()
	if anim:
		anim.stop()
	if pivot:
		_ko_tween = create_tween()
		_ko_tween.set_parallel(true)
		_ko_tween.tween_property(pivot, "rotation:x", -PI * 0.5, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_ko_tween.tween_property(pivot, "position:y", 0.24, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func reset(pos: Vector3, yaw: float):
	if _recoil_tween and _recoil_tween.is_valid():
		_recoil_tween.kill()
	if _ko_tween and _ko_tween.is_valid():
		_ko_tween.kill()
	dead = false
	hp = MAX_HP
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
	lunge_vel = Vector3.ZERO
	_shadow_form = false
	if swing != null:
		swing.stop()
	if model_mesh:
		model_mesh.material_overlay = null
	for m in _meshes:
		if is_instance_valid(m):
			m.material_overlay = null
	if pivot:
		pivot.rotation = Vector3.ZERO
		pivot.position = Vector3.ZERO
	global_position = pos
	target_pos = pos
	rotation.y = yaw
	target_yaw = yaw
	remote_anim_state = 0
	_current_anim = ""
	if anim:
		anim.stop()
	play_loop("idle-a")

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
		var tw = create_tween()
		pivot.scale = Vector3(1.05, 0.90, 1.05)
		tw.tween_property(pivot, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _clamp_position():
	global_position.x = clampf(global_position.x, -ARENA_HALF, ARENA_HALF)
	global_position.z = 0.0
	global_position.y = maxf(global_position.y, GROUND_Y)

func _update_weapon_glow():
	for rig in weapon_rigs:
		if rig != null:
			rig.update_glow(_time, super_lock, energy >= 100.0)

func _update_locomotion_anim():
	var sp = Vector2(velocity.x, velocity.z).length()
	if sp > 3.3:
		play_loop("jog")
	elif sp > 0.4:
		play_loop("walk")
	else:
		play_loop("idle-a")

func _process(delta):
	_time += delta
	if aura_ring:
		aura_ring.rotation.y += delta * 1.3
	if aura_light:
		aura_light.light_energy = 0.55 + 0.18 * sin(_time * 3.0 + float(peer_id))
	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _flash_timer <= 0.0:
			for m in _meshes:
				if is_instance_valid(m):
					m.material_overlay = shadow_mat if _shadow_form else null

	_update_weapon_glow()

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
			var names = ["idle-a", "walk", "jog"]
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

	if not can_control:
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
		_update_locomotion_anim()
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
		var lean = clampf(fwd_speed * 0.030, -0.12, 0.17)
		if dash_timer > 0.0:
			lean = 0.30
		pivot.rotation.x = lerp_angle(pivot.rotation.x, lean, 1.0 - exp(-9.0 * delta))

	if attack_timer <= 0.0 and dash_timer <= 0.0 and dir.length() <= 0.08 and velocity.length() < 0.6:
		_face_opponent_slow(delta)

	if attack_timer <= 0.0 and dash_timer <= 0.0 and on_ground:
		_update_locomotion_anim()

	_send_state_throttled(delta)
