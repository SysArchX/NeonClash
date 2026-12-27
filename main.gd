extends Node3D

const PORT := 47777
const DISCOVERY_PORT := 47778
const DISCOVERY_TAG := "NEONCLASH"
const GROUND_Y := 0.0
const ARENA_RADIUS := 3.05
const WIN_SCORE := 3
const DEBUG_UNLOCK_ALL := true
const CHARACTERS := CharData.LIST
const THEME_NAMES := CharData.THEME_NAMES
const AI_MEM_PATH := "user://ai_memory.json"

var COLORS := {
	1: Color(0.08, 0.82, 1.0),
	2: Color(1.0, 0.18, 0.60),
}

# base data per light attack; real reach comes from each character weapon
const ATTACKS := {
	"punch": {"lock": 0.36, "cooldown": 0.22, "dot": 0.20, "damage": 7.0, "knock": 2.8},
	"kick": {"lock": 0.42, "cooldown": 0.30, "dot": 0.14, "damage": 11.0, "knock": 4.4},
	"ranged": {"lock": 0.42, "cooldown": 0.65, "dot": 0.05, "damage": 9.0, "knock": 3.6},
}

const SFX_FILES := {
	"click": "res://assets/audio/ui/click.ogg",
	"confirm": "res://assets/audio/ui/confirm.ogg",
	"select": "res://assets/audio/ui/select.ogg",
	"error": "res://assets/audio/ui/error.ogg",
	"punch": "res://assets/audio/combat/punch.ogg",
	"punch_combo": "res://assets/audio/combat/punch_combo.ogg",
	"kick": "res://assets/audio/combat/kick.ogg",
	"whoosh": "res://assets/audio/combat/whoosh.ogg",
	"heavy": "res://assets/audio/combat/heavy.ogg",
	"fall": "res://assets/audio/combat/fall.ogg",
	"countdown": "res://assets/audio/moments/countdown.ogg",
	"victory": "res://assets/audio/moments/victory.ogg",
	"gameover": "res://assets/audio/moments/gameover.ogg",
	"cheer": "res://assets/audio/moments/cheer.ogg",
	"dash": "res://assets/audio/movement/dash.ogg",
	"charge": "res://assets/audio/scifi/charge.ogg",
	"blast": "res://assets/audio/explosions/blast.ogg",
	"powerup": "res://assets/audio/pickups/powerup.ogg",
}

var ui_font: Font
var camera: Camera3D
var arena_root: Node3D
var players_root: Node3D
var showcase_root: Node3D
var world_env: WorldEnvironment
var env: Environment

var ui_layer: CanvasLayer
var ui_root: Control
var menu_layer: Control
var status_layer: Control
var hud_layer: Control
var gameover_layer: Control
var touch_controls: TouchControls
var local_bar: HudBar
var opp_bar: HudBar
var local_energy: HudBar
var opp_energy: HudBar
var local_name: Label
var opp_name: Label
var local_score: Label
var opp_score: Label
var combo_label: Label
var announce_label: Label
var super_hint: Label
var status_title: Label
var status_text: Label
var cancel_btn: Button
var gameover_title: Label
var gameover_sub: Label
var flash_rect: ColorRect
var menu_hint: Label

var _float_rings: Array[MeshInstance3D] = []
var char_select_layer: Control
var char_buttons: Array[Button] = []
var char_info_label: Label
var char_wait_label: Label
var char_confirm_btn: Button
var _selected_char_idx := -1
var _char_selections := {}
var _showcase_chars: Array = []
var _showcase_timer := 0.0

var _state := "menu"
var _status_mode := ""
var _online := false
var _offline := false
var _demo := false
var _ai_timer := 0.0
var _ai_strafe := 0.0
var _xp := 0
var _unlocked: Array = []
var _spam := {}
var _next_skill := {}
var _guard_state := {}
var _ai_mem := {}
var _ai_react := 0.0
var _ai_guard_timer := 0.0
var _ai_plan := ""
var _ai_plan_timer := 0.0
var _ai_dodge_cd := 0.0
var _ai_skill_cd := 0.0
var _ai_block_until := 0.0
var _ai_last_player_kind := ""
var _ai_player_atk_time := -10.0
var _ai_player_kind := ""
var _ai_prev_player_attacking := false
var _ai_react_action := ""
var _guard_hits := {}
var _ai_player_dist := 2.5
var _theme_round := 0
var _soft_tex_cache: GradientTexture2D
var _selected_room := ""
var _room_list: Array = []
var _room_select_layer: Control
var _room_buttons: Array[Button] = []
var _host_udp: PacketPeerUDP
var _discovery_udp: PacketPeerUDP
var _broadcast_timer := 0.0
var _search_timer := 0.0
var _client_id := 0
var _local_peer := 1
var _char_map := {}
var _players := {}
var _scores := {}
var _round := 1
var _round_active := false
var _match_over := false
var _round_token := 0
var _combo := {}
var _combo_time := {}
var _next_attack := {}
var _test_auto := false
var _demo_chars := [0, 2]
var _test_timer := 0.0
var _test_rematch_timer := 2.0
var _shot_delay := -1.0
var _shot_kind := "kick"

var _sfx_streams := {}
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_idx := 0
var _music: AudioStreamPlayer
var _ambience: AudioStreamPlayer

var _cam_mode := "menu"
var _cam_shake := 0.0
var _cam_zoom := 0.0
var _cam_focus_x := 0.0
var _menu_t := 0.0

# sunset world, loading, pause and cinematic layers
var sunset: SunsetWorld
var _loading_layer: CanvasLayer
var _loading_root: Control
var _loading_bar: ProgressBar
var _loading_label: Label
var _loading_dots: Label
var _loading_tip: Label
var _loading_art: TextureRect
var _load_t := 0.0
var _paused := false
var pause_layer: Control
var pause_btn: Button
var pause_resume_btn: Button
var pause_restart_btn: Button
var pause_exit_btn: Button
var pause_quit_btn: Button
var pause_info: Label
var _speed_rect: ColorRect
var _speed_mat: ShaderMaterial
var _speed_target := 0.0
var letter_top: ColorRect
var letter_bot: ColorRect
var super_title: Label
var super_sub: Label
var _super_token := 0
var _haptic_ready := false
var _combo_display_timer := 0.0
var _announce_tween: Tween
var _combo_tween: Tween
var _flash_tween: Tween

func _ready():
	randomize()
	_haptic_ready = OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios")
	ui_font = load("res://assets/font/RussoOne-Regular.ttf")
	_build_loading_overlay()
	await get_tree().process_frame
	await get_tree().process_frame
	_setup_audio()
	_set_load_progress(0.22, "CARREGANDO CENÁRIO...")
	await get_tree().process_frame
	_build_world()
	_set_load_progress(0.70, "PREPARANDO ARENA...")
	await get_tree().process_frame
	_build_camera()
	_set_load_progress(0.84, "MONTANDO INTERFACE...")
	await get_tree().process_frame
	_build_ui()
	_connect_network()
	_load_xp()
	_show_menu()
	_set_load_progress(1.0, "PRONTO!")
	await get_tree().create_timer(0.22).timeout
	_finish_loading()
	_handle_cmdline()

# ---------------------------------------------------------------- LOADING
func _build_loading_overlay():
	_loading_layer = CanvasLayer.new()
	_loading_layer.layer = 20
	add_child(_loading_layer)
	var root = Control.new()
	_full_rect(root)
	_loading_root = root
	_loading_layer.add_child(root)
	var bg = ColorRect.new()
	_full_rect(bg)
	bg.color = Color(0.035, 0.02, 0.075, 1.0)
	root.add_child(bg)
	_loading_art = TextureRect.new()
	_loading_art.texture = load("res://assets/ui/splash.png")
	_loading_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_loading_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_full_rect(_loading_art)
	_loading_art.modulate = Color(0.82, 0.78, 0.92)
	root.add_child(_loading_art)
	var shade = ColorRect.new()
	_full_rect(shade)
	shade.color = Color(0.02, 0.01, 0.06, 0.34)
	root.add_child(shade)

	var title = _make_label("NEON CLASH", 112, Color(1.0, 0.93, 0.78))
	title.anchor_left = 0.0
	title.anchor_right = 1.0
	title.offset_top = 70.0
	title.offset_bottom = 210.0
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_constant_override("outline_size", 18)
	title.add_theme_color_override("font_outline_color", Color(0.30, 0.08, 0.16, 0.95))
	title.add_theme_color_override("font_shadow_color", Color(0.05, 0.0, 0.08, 0.7))
	title.add_theme_constant_override("shadow_outline_size", 12)
	title.add_theme_constant_override("shadow_offset_y", 8)
	root.add_child(title)

	var sub = _make_label("SUNSET  •  LUTA 1v1  •  MODO OFFLINE", 24, Color(1.0, 0.82, 0.55))
	sub.anchor_left = 0.0
	sub.anchor_right = 1.0
	sub.offset_top = 206.0
	sub.offset_bottom = 246.0
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_constant_override("outline_size", 8)
	sub.add_theme_color_override("font_outline_color", Color(0.12, 0.03, 0.10, 0.9))
	root.add_child(sub)

	_loading_label = _make_label("CARREGANDO...", 26, Color(1.0, 0.95, 0.86))
	_loading_label.anchor_left = 0.0
	_loading_label.anchor_right = 1.0
	_loading_label.anchor_top = 1.0
	_loading_label.anchor_bottom = 1.0
	_loading_label.offset_top = -150.0
	_loading_label.offset_bottom = -112.0
	_loading_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_loading_label.add_theme_constant_override("outline_size", 8)
	_loading_label.add_theme_color_override("font_outline_color", Color(0.06, 0.01, 0.10, 0.95))
	root.add_child(_loading_label)

	_loading_bar = ProgressBar.new()
	_loading_bar.anchor_left = 0.5
	_loading_bar.anchor_right = 0.5
	_loading_bar.anchor_top = 1.0
	_loading_bar.anchor_bottom = 1.0
	_loading_bar.offset_left = -330.0
	_loading_bar.offset_right = 330.0
	_loading_bar.offset_top = -100.0
	_loading_bar.offset_bottom = -78.0
	_loading_bar.min_value = 0.0
	_loading_bar.max_value = 1.0
	_loading_bar.value = 0.0
	_loading_bar.show_percentage = false
	var bar_bg = StyleBoxFlat.new()
	bar_bg.bg_color = Color(0.05, 0.03, 0.10, 0.85)
	bar_bg.border_color = Color(1.0, 0.72, 0.38, 0.75)
	bar_bg.set_border_width_all(2)
	bar_bg.set_corner_radius_all(12)
	var bar_fill = StyleBoxFlat.new()
	bar_fill.bg_color = Color(1.0, 0.66, 0.30, 1.0)
	bar_fill.set_corner_radius_all(10)
	_loading_bar.add_theme_stylebox_override("background", bar_bg)
	_loading_bar.add_theme_stylebox_override("fill", bar_fill)
	root.add_child(_loading_bar)

	_loading_dots = _make_label("", 22, Color(1.0, 0.86, 0.62, 0.9))
	_loading_dots.anchor_left = 0.0
	_loading_dots.anchor_right = 1.0
	_loading_dots.anchor_top = 1.0
	_loading_dots.anchor_bottom = 1.0
	_loading_dots.offset_top = -74.0
	_loading_dots.offset_bottom = -44.0
	_loading_dots.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_loading_dots)

	_loading_tip = _make_label("DICA: use o joystick para cima para pular e para baixo para esquivar.", 18, Color(0.92, 0.88, 0.96, 0.72))
	_loading_tip.anchor_left = 0.0
	_loading_tip.anchor_right = 1.0
	_loading_tip.anchor_top = 1.0
	_loading_tip.anchor_bottom = 1.0
	_loading_tip.offset_top = -30.0
	_loading_tip.offset_bottom = -8.0
	_loading_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_loading_tip)

func _set_load_progress(v: float, text: String):
	if _loading_bar == null:
		return
	var tw = create_tween()
	tw.tween_property(_loading_bar, "value", v, 0.20).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_loading_label.text = text

func _finish_loading():
	if _loading_layer == null:
		return
	var layer = _loading_layer
	_loading_layer = null
	var root = _loading_root
	_loading_root = null
	var tw = create_tween()
	tw.tween_property(root, "modulate:a", 0.0, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(layer.queue_free)

func _build_world():
	sunset = SunsetWorld.new()
	sunset.name = "SunsetWorld"
	add_child(sunset)
	sunset.build()
	world_env = sunset.world_env
	env = sunset.env
	arena_root = sunset.arena_root
	players_root = Node3D.new()
	players_root.name = "Players"
	add_child(players_root)

func _handle_cmdline():
	var args = OS.get_cmdline_user_args()
	for a in args:
		if a == "--test-host" or a == "--test-join":
			_test_auto = true
		if a == "--test-host":
			_on_host_pressed()
		elif a == "--test-join":
			_on_join_pressed()
		elif a.begins_with("--chars="):
			var cp = a.split("=")[1].split(",")
			if cp.size() == 2:
				_demo_chars = [int(cp[0]), int(cp[1])]
		elif a.begins_with("--delay="):
			_shot_delay = float(a.split("=")[1])
		elif a.begins_with("--kind="):
			_shot_kind = a.split("=")[1]
		elif a.begins_with("--shot="):
			var mode = a.split("=")[1]
			if mode == "menu":
				await get_tree().create_timer(2.0).timeout
			else:
				await get_tree().create_timer(0.5).timeout
				await _start_demo()
				_demo_fx()
				if mode == "attack":
					var pa = _players.get(1)
					if pa:
						pa.try_attack(_shot_kind)
					await get_tree().create_timer(0.10 if _shot_delay < 0.0 else _shot_delay).timeout
				elif mode == "super":
					var ps = _players.get(1)
					if ps:
						ps.energy = 100.0
						ps.try_super()
					await get_tree().create_timer(0.12 if _shot_delay < 0.0 else _shot_delay).timeout
				elif mode == "pause":
					_open_pause()
					await get_tree().create_timer(0.35).timeout
				else:
					await get_tree().create_timer(0.15).timeout
			var img = get_viewport().get_texture().get_image()
			var path = "res://shot_%s.png" % mode
			img.save_png(path)
			print("[SHOT] saved ", path)
			get_tree().quit()

# ---------------------------------------------------------------- AUDIO
func _setup_audio():
	for key in SFX_FILES.keys():
		var stream = load(SFX_FILES[key])
		if stream:
			_sfx_streams[key] = stream
	for i in 14:
		var p = AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_sfx_pool.append(p)
	var music_stream = load("res://assets/audio/music.ogg")
	if music_stream:
		if music_stream is AudioStreamOggVorbis:
			music_stream.loop = true
		_music = AudioStreamPlayer.new()
		_music.stream = music_stream
		_music.volume_db = -13.0
		add_child(_music)
		_music.play()
	var amb = load("res://assets/audio/ambient/city-night.ogg")
	if amb:
		if amb is AudioStreamOggVorbis:
			amb.loop = true
		_ambience = AudioStreamPlayer.new()
		_ambience.stream = amb
		_ambience.volume_db = -25.0
		add_child(_ambience)
		_ambience.play()

func _play_sfx(key: String, vol_db: float = -4.0, pitch: float = 1.0):
	if not _sfx_streams.has(key) or _sfx_pool.is_empty():
		return
	var p = _sfx_pool[_sfx_idx]
	_sfx_idx = (_sfx_idx + 1) % _sfx_pool.size()
	p.stream = _sfx_streams[key]
	p.volume_db = vol_db
	p.pitch_scale = pitch
	p.play()

# ---------------------------------------------------------------- WORLD
func _build_environment():
	world_env = WorldEnvironment.new()
	env = Environment.new()
	var sky = Sky.new()
	var sm = ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.08, 0.10, 0.16)
	sm.sky_horizon_color = Color(0.22, 0.26, 0.34)
	sm.sky_curve = 0.14
	sm.sky_energy_multiplier = 0.9
	sm.ground_bottom_color = Color(0.06, 0.07, 0.10)
	sm.ground_horizon_color = Color(0.22, 0.26, 0.34)
	sm.ground_curve = 0.08
	sky.sky_material = sm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.38, 0.36, 0.58)
	env.ambient_light_energy = 0.75
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.0
	env.glow_enabled = false
	env.fog_enabled = false
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.0
	env.adjustment_contrast = 1.06
	env.adjustment_brightness = 1.0
	world_env.environment = env
	add_child(world_env)

	var sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -35, 0)
	sun.light_color = Color(1.0, 0.98, 0.95)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 24.0
	add_child(sun)

func _add_omni(parent: Node3D, pos: Vector3, color: Color, energy: float, rng: float) -> OmniLight3D:
	var l = OmniLight3D.new()
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = rng
	parent.add_child(l)
	return l

func _add_spot(parent: Node3D, pos: Vector3, target: Vector3, color: Color, energy: float, rng: float, angle: float) -> SpotLight3D:
	var l = SpotLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.spot_range = rng
	l.spot_angle = angle
	l.position = pos
	parent.add_child(l)
	l.look_at(target, Vector3.UP)
	return l

func _add_torus(parent: Node3D, inner: float, outer: float, color: Color, emission: float, pos: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	var tm = TorusMesh.new()
	tm.inner_radius = inner
	tm.outer_radius = outer
	tm.rings = 32
	tm.ring_segments = 8
	mi.mesh = tm
	var m = StandardMaterial3D.new()
	m.albedo_color = Color(0.01, 0.01, 0.01)
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = emission
	m.roughness = 0.25
	mi.material_override = m
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

func _build_arena():
	arena_root = Node3D.new()
	add_child(arena_root)
	players_root = Node3D.new()
	add_child(players_root)

	var arena_scene = load("res://assets/arena.glb")
	if arena_scene:
		var inst = arena_scene.instantiate()
		arena_root.add_child(inst)
		_tune_arena_materials(inst)
		var stage = inst.get_node_or_null("fight-night-stage")
		if stage:
			for nm in ["005-corner-stool", "006-corner-stool"]:
				var part = stage.get_node_or_null(nm)
				if part:
					part.visible = false

	# dark glossy ground far below the stage
	var ground = MeshInstance3D.new()
	var cyl = CylinderMesh.new()
	cyl.top_radius = 75.0
	cyl.bottom_radius = 75.0
	cyl.height = 0.04
	cyl.radial_segments = 32
	cyl.rings = 1
	ground.mesh = cyl
	var gm = StandardMaterial3D.new()
	gm.albedo_color = Color(0.06, 0.06, 0.08)
	gm.metallic = 0.75
	gm.roughness = 0.22
	ground.material_override = gm
	ground.position = Vector3(0, -0.03, 0)
	arena_root.add_child(ground)

	# subtle stage ring
	_add_torus(arena_root, 3.60, 3.68, Color(0.35, 0.40, 0.55), 0.6, Vector3(0, 0.965, 0))

	# arena lights
	_add_omni(arena_root, Vector3(0, 4.0, -1.5), Color(0.95, 0.92, 0.85), 1.1, 12.0)
	_add_spot(arena_root, Vector3(-6.4, 3.6, 6.2), Vector3(0, 1.6, 0), Color(1.0, 0.95, 0.88), 2.2, 22.0, 30.0)
	_add_spot(arena_root, Vector3(6.4, 3.6, 6.2), Vector3(0, 1.6, 0), Color(1.0, 0.95, 0.88), 2.2, 22.0, 30.0)
	_add_spot(arena_root, Vector3(0, 9.0, 4.5), Vector3(0, 1.6, 0), Color(1.0, 0.98, 0.92), 3.2, 20.0, 40.0)

func _tune_arena_materials(inst: Node):
	var cache := {}
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		var mesh = mi.mesh
		if mesh == null:
			continue
		for i in mesh.get_surface_count():
			var mat = mi.get_active_material(i)
			if mat is StandardMaterial3D:
				var key = str(mat.resource_name)
				var m = cache.get(key)
				if m == null:
					m = mat.duplicate()
					if key == "blue":
						m.albedo_color = Color(0.03, 0.16, 0.42)
						m.emission_enabled = true
						m.emission = Color(0.02, 0.35, 0.90)
						m.emission_energy_multiplier = 1.3
					elif key == "red":
						m.albedo_color = Color(0.42, 0.04, 0.11)
						m.emission_enabled = true
						m.emission = Color(0.90, 0.05, 0.25)
						m.emission_energy_multiplier = 1.3
					elif key == "steel":
						m.albedo_color = Color(0.38, 0.41, 0.52)
						m.metallic = 0.9
						m.roughness = 0.24
					elif key == "vinyl":
						m.albedo_color = Color(0.09, 0.09, 0.15)
						m.roughness = 0.38
					elif key == "canvas":
						m.albedo_color = Color(0.16, 0.15, 0.24)
						m.roughness = 0.92
					elif key == "crowd":
						m.albedo_color = Color(0.07, 0.06, 0.12)
					elif key == "ironDark":
						m.albedo_color = Color(0.075, 0.08, 0.13)
						m.metallic = 0.7
						m.roughness = 0.35
					cache[key] = m
				mi.set_surface_override_material(i, m)

func _build_camera():
	camera = Camera3D.new()
	camera.fov = 56.0
	camera.near = 0.08
	camera.far = 90.0
	camera.position = Vector3(3.4, 7.2, 14.5)
	add_child(camera)
	camera.look_at(Vector3(3.0, 1.9, 0), Vector3.UP)
	camera.current = true

# ---------------------------------------------------------------- UI
func _is_touch_device() -> bool:
	return OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios") or DisplayServer.is_touchscreen_available() or ("--touch" in OS.get_cmdline_user_args())

func _full_rect(c: Control):
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _make_label(text: String, font_size: int, color: Color) -> Label:
	var l = Label.new()
	l.text = text
	l.add_theme_font_override("font", ui_font)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _make_panel_style(accent: Color, alpha: float = 0.88, radius: int = 22) -> StyleBoxFlat:
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(0.025, 0.02, 0.07, alpha)
	sb.border_color = Color(accent.r, accent.g, accent.b, 0.75)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(radius)
	sb.shadow_color = Color(0, 0, 0, 0.55)
	sb.shadow_size = 24
	sb.shadow_offset = Vector2(0, 8)
	return sb

func _style_button(btn: Button, accent: Color, font_size: int = 34):
	btn.add_theme_font_override("font", ui_font)
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", Color.WHITE)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", Color.WHITE)
	btn.add_theme_color_override("font_focus_color", Color.WHITE)
	var normal = StyleBoxFlat.new()
	normal.bg_color = Color(accent.r * 0.20, accent.g * 0.20, accent.b * 0.20, 0.95)
	normal.border_color = accent
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(16)
	normal.content_margin_left = 30
	normal.content_margin_right = 30
	normal.content_margin_top = 14
	normal.content_margin_bottom = 14
	normal.shadow_color = Color(accent.r, accent.g, accent.b, 0.35)
	normal.shadow_size = 12
	var hover: StyleBoxFlat = normal.duplicate()
	hover.bg_color = Color(accent.r * 0.34, accent.g * 0.34, accent.b * 0.34, 0.98)
	hover.border_color = accent.lightened(0.25)
	hover.shadow_size = 20
	hover.shadow_color = Color(accent.r, accent.g, accent.b, 0.55)
	var pressed: StyleBoxFlat = normal.duplicate()
	pressed.bg_color = Color(accent.r * 0.55, accent.g * 0.55, accent.b * 0.55, 1.0)
	pressed.shadow_size = 6
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", hover)
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.custom_minimum_size = Vector2(480, 84)
	btn.mouse_entered.connect(func(): _play_sfx("select", -18.0))

func _build_ui():
	ui_layer = CanvasLayer.new()
	add_child(ui_layer)
	ui_root = Control.new()
	_full_rect(ui_root)
	ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(ui_root)

	var vig = ColorRect.new()
	_full_rect(vig)
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vmat = ShaderMaterial.new()
	vmat.shader = load("res://shaders/vignette.gdshader")
	vig.material = vmat
	ui_root.add_child(vig)

	# ---------------- MENU
	menu_layer = Control.new()
	_full_rect(menu_layer)
	menu_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	ui_root.add_child(menu_layer)

	var title = _make_label("CLASH", 104, Color.WHITE)
	title.anchor_left = 0.0
	title.anchor_right = 1.0
	title.anchor_top = 0.0
	title.anchor_bottom = 0.0
	title.offset_top = 38.0
	title.offset_bottom = 164.0
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_constant_override("outline_size", 16)
	title.add_theme_color_override("font_outline_color", Color(0.55, 0.60, 0.75, 0.95))
	title.add_theme_color_override("font_shadow_color", Color(0.15, 0.18, 0.28, 0.65))
	title.add_theme_constant_override("shadow_outline_size", 10)
	title.add_theme_constant_override("shadow_offset_x", 0)
	title.add_theme_constant_override("shadow_offset_y", 8)
	menu_layer.add_child(title)

	var sub = _make_label("LUTA 1v1  •  REDE LOCAL  •  MODO OFFLINE", 22, Color(0.84, 0.90, 0.98))
	sub.anchor_left = 0.0
	sub.anchor_right = 1.0
	sub.anchor_top = 0.0
	sub.anchor_bottom = 0.0
	sub.offset_top = 162.0
	sub.offset_bottom = 206.0
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_constant_override("outline_size", 8)
	sub.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.12, 0.9))
	menu_layer.add_child(sub)

	var center = CenterContainer.new()
	_full_rect(center)
	center.offset_top = 92.0
	center.offset_left = 560.0
	menu_layer.add_child(center)

	var panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.80, 1.0), 0.84))
	center.add_child(panel)

	var margin = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 38)
	margin.add_theme_constant_override("margin_right", 38)
	margin.add_theme_constant_override("margin_top", 34)
	margin.add_theme_constant_override("margin_bottom", 28)
	panel.add_child(margin)

	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 18)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	margin.add_child(vbox)

	var host_btn = Button.new()
	host_btn.text = "CRIAR SALA"
	_style_button(host_btn, Color(0.05, 0.85, 1.0), 36)
	host_btn.pressed.connect(_on_host_pressed)
	vbox.add_child(host_btn)

	var join_btn = Button.new()
	join_btn.text = "ENTRAR NA SALA"
	_style_button(join_btn, Color(0.90, 0.30, 0.45), 36)
	join_btn.pressed.connect(_on_join_pressed)
	vbox.add_child(join_btn)

	var offline_btn = Button.new()
	offline_btn.text = "MODO OFFLINE (vs IA)"
	_style_button(offline_btn, Color(0.55, 0.62, 0.72), 32)
	offline_btn.pressed.connect(_on_offline_pressed)
	vbox.add_child(offline_btn)

	var info = _make_label("Os dois jogadores precisam estar na mesma rede Wi-Fi.\nQuem criar a sala será o host.", 19, Color(0.78, 0.86, 0.98))
	info.custom_minimum_size = Vector2(580, 0)
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(info)

	menu_hint = _make_label("", 20, Color(0.78, 0.84, 0.96, 0.88))
	menu_hint.anchor_left = 0.0
	menu_hint.anchor_right = 1.0
	menu_hint.anchor_top = 1.0
	menu_hint.anchor_bottom = 1.0
	menu_hint.offset_top = -70.0
	menu_hint.offset_bottom = -34.0
	menu_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu_hint.add_theme_constant_override("outline_size", 6)
	menu_hint.add_theme_color_override("font_outline_color", Color(0.02, 0.01, 0.08, 0.9))
	if _is_touch_device():
		menu_hint.text = "Joystick: andar • cima pular • baixo esquiva • 2x p/ lado dash  |  Botões: soco, chute, tiro, super"
	else:
		menu_hint.text = "A/D mover  •  W pular  •  J soco  •  K chute  •  U à distância  •  ESPAÇO dash  •  L super"
	menu_layer.add_child(menu_hint)

	var credits = _make_label("Assets CC0 / OFL  •  veja CREDITS.md", 14, Color(0.8, 0.85, 1.0, 0.48))
	credits.anchor_left = 1.0
	credits.anchor_right = 1.0
	credits.anchor_top = 1.0
	credits.anchor_bottom = 1.0
	credits.offset_left = -330.0
	credits.offset_right = -18.0
	credits.offset_top = -34.0
	credits.offset_bottom = -12.0
	credits.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	menu_layer.add_child(credits)

	# ---------------- STATUS (waiting / searching / connecting / message)
	status_layer = Control.new()
	_full_rect(status_layer)
	status_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	status_layer.visible = false
	ui_root.add_child(status_layer)

	var dim = ColorRect.new()
	_full_rect(dim)
	dim.color = Color(0.0, 0.0, 0.02, 0.72)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	status_layer.add_child(dim)

	var scenter = CenterContainer.new()
	_full_rect(scenter)
	status_layer.add_child(scenter)

	var spanel = PanelContainer.new()
	spanel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.80, 1.0), 0.94))
	scenter.add_child(spanel)

	var smargin = MarginContainer.new()
	smargin.add_theme_constant_override("margin_left", 46)
	smargin.add_theme_constant_override("margin_right", 46)
	smargin.add_theme_constant_override("margin_top", 40)
	smargin.add_theme_constant_override("margin_bottom", 36)
	spanel.add_child(smargin)

	var svbox = VBoxContainer.new()
	svbox.add_theme_constant_override("separation", 20)
	svbox.alignment = BoxContainer.ALIGNMENT_CENTER
	smargin.add_child(svbox)

	status_title = _make_label("SALA CRIADA", 62, Color(0.55, 0.95, 1.0))
	status_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_title.add_theme_constant_override("outline_size", 12)
	status_title.add_theme_color_override("font_outline_color", Color(0.04, 0.01, 0.12, 0.95))
	svbox.add_child(status_title)

	status_text = _make_label("", 24, Color(0.90, 0.93, 1.0))
	status_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_text.custom_minimum_size = Vector2(640, 0)
	status_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	svbox.add_child(status_text)

	cancel_btn = Button.new()
	cancel_btn.text = "CANCELAR"
	_style_button(cancel_btn, Color(1.0, 0.30, 0.55), 32)
	cancel_btn.custom_minimum_size = Vector2(380, 74)
	cancel_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	cancel_btn.pressed.connect(_on_cancel_pressed)
	svbox.add_child(cancel_btn)

	# ---------------- HUD
	hud_layer = Control.new()
	_full_rect(hud_layer)
	hud_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_layer.visible = false
	ui_root.add_child(hud_layer)

	var top = HBoxContainer.new()
	top.anchor_left = 0.0
	top.anchor_right = 1.0
	top.anchor_top = 0.0
	top.anchor_bottom = 0.0
	top.offset_left = 26.0
	top.offset_right = -26.0
	top.offset_top = 22.0
	top.offset_bottom = 152.0
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_layer.add_child(top)

	var left = VBoxContainer.new()
	left.custom_minimum_size = Vector2(390, 0)
	left.add_theme_constant_override("separation", 6)
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(left)

	local_name = _make_label("VOCÊ", 26, Color(0.25, 0.90, 1.0))
	local_name.add_theme_constant_override("outline_size", 6)
	local_name.add_theme_color_override("font_outline_color", Color(0.02, 0.01, 0.08, 0.9))
	left.add_child(local_name)

	local_score = _make_label("0 / 3", 19, Color(0.90, 0.95, 1.0))
	left.add_child(local_score)

	local_bar = HudBar.new()
	local_bar.custom_minimum_size = Vector2(390, 28)
	local_bar.fill_color = COLORS[1]
	local_bar.radius = 9
	left.add_child(local_bar)

	local_energy = HudBar.new()
	local_energy.custom_minimum_size = Vector2(390, 14)
	local_energy.fill_color = Color(1.0, 0.82, 0.18)
	local_energy.radius = 5
	left.add_child(local_energy)

	var spacer = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(spacer)

	var right = VBoxContainer.new()
	right.custom_minimum_size = Vector2(390, 0)
	right.add_theme_constant_override("separation", 6)
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(right)

	opp_name = _make_label("RIVAL", 26, Color(1.0, 0.35, 0.70))
	opp_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	opp_name.add_theme_constant_override("outline_size", 6)
	opp_name.add_theme_color_override("font_outline_color", Color(0.02, 0.01, 0.08, 0.9))
	right.add_child(opp_name)

	opp_score = _make_label("0 / 3", 19, Color(0.90, 0.95, 1.0))
	opp_score.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right.add_child(opp_score)

	opp_bar = HudBar.new()
	opp_bar.custom_minimum_size = Vector2(390, 28)
	opp_bar.fill_color = COLORS[2]
	opp_bar.radius = 9
	right.add_child(opp_bar)

	opp_energy = HudBar.new()
	opp_energy.custom_minimum_size = Vector2(390, 14)
	opp_energy.fill_color = Color(1.0, 0.82, 0.18)
	opp_energy.radius = 5
	right.add_child(opp_energy)

	var round_label = _make_label("MELHOR DE 5  •  CHEGUE A 3", 20, Color(0.95, 0.95, 1.0, 0.85))
	round_label.anchor_left = 0.5
	round_label.anchor_right = 0.5
	round_label.anchor_top = 0.0
	round_label.anchor_bottom = 0.0
	round_label.offset_left = -240.0
	round_label.offset_right = 240.0
	round_label.offset_top = 26.0
	round_label.offset_bottom = 56.0
	round_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud_layer.add_child(round_label)

	combo_label = _make_label("", 58, Color(1.0, 0.90, 0.25))
	combo_label.anchor_left = 0.0
	combo_label.anchor_right = 0.0
	combo_label.anchor_top = 0.5
	combo_label.anchor_bottom = 0.5
	combo_label.offset_left = 42.0
	combo_label.offset_right = 540.0
	combo_label.offset_top = -30.0
	combo_label.offset_bottom = 62.0
	combo_label.add_theme_constant_override("outline_size", 14)
	combo_label.add_theme_color_override("font_outline_color", Color(0.35, 0.05, 0.0, 0.95))
	combo_label.visible = false
	hud_layer.add_child(combo_label)

	announce_label = _make_label("", 94, Color.WHITE)
	announce_label.anchor_left = 0.0
	announce_label.anchor_right = 1.0
	announce_label.anchor_top = 0.0
	announce_label.anchor_bottom = 0.0
	announce_label.offset_top = 136.0
	announce_label.offset_bottom = 250.0
	announce_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	announce_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	announce_label.add_theme_constant_override("outline_size", 20)
	announce_label.add_theme_color_override("font_outline_color", Color(0.06, 0.01, 0.12, 0.95))
	announce_label.visible = false
	hud_layer.add_child(announce_label)

	super_hint = _make_label("SUPER PRONTO! PRESSIONE L", 24, Color(1.0, 0.88, 0.25))
	super_hint.anchor_left = 0.5
	super_hint.anchor_right = 0.5
	super_hint.anchor_top = 1.0
	super_hint.anchor_bottom = 1.0
	super_hint.anchor_top = 0.0
	super_hint.anchor_bottom = 0.0
	super_hint.offset_left = -340.0
	super_hint.offset_right = 340.0
	super_hint.offset_top = 112.0
	super_hint.offset_bottom = 148.0
	super_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	super_hint.add_theme_constant_override("outline_size", 10)
	super_hint.add_theme_color_override("font_outline_color", Color(0.10, 0.02, 0.0, 0.9))
	super_hint.visible = false
	hud_layer.add_child(super_hint)

	touch_controls = TouchControls.new()
	hud_layer.add_child(touch_controls)
	touch_controls.visible = false
	touch_controls.set_active(false)
	touch_controls.action_pressed.connect(_on_touch_action)
	touch_controls.jump_requested.connect(_on_touch_jump)
	touch_controls.dash_requested.connect(_on_touch_dash)
	touch_controls.down_gesture.connect(_on_touch_down)
	touch_controls.guard_changed.connect(_on_touch_guard)

	# ---------------- GAME OVER
	gameover_layer = Control.new()
	_full_rect(gameover_layer)
	gameover_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	gameover_layer.visible = false
	ui_root.add_child(gameover_layer)

	var gdim = ColorRect.new()
	_full_rect(gdim)
	gdim.color = Color(0.0, 0.0, 0.02, 0.66)
	gdim.mouse_filter = Control.MOUSE_FILTER_STOP
	gameover_layer.add_child(gdim)

	var gcenter = CenterContainer.new()
	_full_rect(gcenter)
	gameover_layer.add_child(gcenter)

	var gpanel = PanelContainer.new()
	gpanel.add_theme_stylebox_override("panel", _make_panel_style(Color(1.0, 0.82, 0.2), 0.94))
	gcenter.add_child(gpanel)

	var gmargin = MarginContainer.new()
	gmargin.add_theme_constant_override("margin_left", 48)
	gmargin.add_theme_constant_override("margin_right", 48)
	gmargin.add_theme_constant_override("margin_top", 40)
	gmargin.add_theme_constant_override("margin_bottom", 36)
	gpanel.add_child(gmargin)

	var gv = VBoxContainer.new()
	gv.add_theme_constant_override("separation", 18)
	gv.alignment = BoxContainer.ALIGNMENT_CENTER
	gmargin.add_child(gv)

	gameover_title = _make_label("VITÓRIA!", 92, Color(1.0, 0.90, 0.30))
	gameover_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gameover_title.add_theme_constant_override("outline_size", 16)
	gameover_title.add_theme_color_override("font_outline_color", Color(0.08, 0.02, 0.12, 0.95))
	gv.add_child(gameover_title)

	gameover_sub = _make_label("PLACAR 3 x 0", 28, Color(0.92, 0.94, 1.0))
	gameover_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gv.add_child(gameover_sub)

	var rematch = Button.new()
	rematch.text = "REVANCHE"
	_style_button(rematch, Color(0.08, 0.85, 1.0), 34)
	rematch.custom_minimum_size = Vector2(440, 78)
	rematch.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	rematch.pressed.connect(_on_rematch_pressed)
	gv.add_child(rematch)

	var leave = Button.new()
	leave.text = "SAIR"
	_style_button(leave, Color(1.0, 0.25, 0.55), 30)
	leave.custom_minimum_size = Vector2(440, 70)
	leave.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	leave.pressed.connect(_on_leave_pressed)
	gv.add_child(leave)

	_build_char_select()
	_build_cinematic_ui()
	_build_pause_ui()

	flash_rect = ColorRect.new()
	_full_rect(flash_rect)
	flash_rect.color = Color(1, 1, 1, 0)
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.add_child(flash_rect)

func _build_cinematic_ui():
	_speed_rect = ColorRect.new()
	_full_rect(_speed_rect)
	_speed_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_speed_mat = ShaderMaterial.new()
	_speed_mat.shader = load("res://shaders/speed_lines.gdshader")
	_speed_mat.set_shader_parameter("strength", 0.0)
	_speed_rect.material = _speed_mat
	_speed_rect.visible = false
	ui_root.add_child(_speed_rect)

	letter_top = ColorRect.new()
	letter_top.color = Color(0.01, 0.0, 0.03, 1.0)
	letter_top.anchor_left = 0.0
	letter_top.anchor_right = 1.0
	letter_top.anchor_top = 0.0
	letter_top.anchor_bottom = 0.0
	letter_top.offset_bottom = 0.0
	letter_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.add_child(letter_top)
	letter_bot = ColorRect.new()
	letter_bot.color = Color(0.01, 0.0, 0.03, 1.0)
	letter_bot.anchor_left = 0.0
	letter_bot.anchor_right = 1.0
	letter_bot.anchor_top = 1.0
	letter_bot.anchor_bottom = 1.0
	letter_bot.offset_top = 0.0
	letter_bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.add_child(letter_bot)

	super_title = _make_label("", 108, Color(1.0, 0.92, 0.62))
	super_title.anchor_left = 0.0
	super_title.anchor_right = 1.0
	super_title.anchor_top = 0.5
	super_title.anchor_bottom = 0.5
	super_title.offset_top = -150.0
	super_title.offset_bottom = -20.0
	super_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	super_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	super_title.add_theme_constant_override("outline_size", 20)
	super_title.add_theme_color_override("font_outline_color", Color(0.16, 0.04, 0.10, 0.95))
	super_title.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.6))
	super_title.add_theme_constant_override("shadow_outline_size", 14)
	super_title.add_theme_constant_override("shadow_offset_y", 10)
	super_title.visible = false
	super_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.add_child(super_title)

	super_sub = _make_label("SUPER", 34, Color(1.0, 0.66, 0.32))
	super_sub.anchor_left = 0.0
	super_sub.anchor_right = 1.0
	super_sub.anchor_top = 0.5
	super_sub.anchor_bottom = 0.5
	super_sub.offset_top = -52.0
	super_sub.offset_bottom = -10.0
	super_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	super_sub.add_theme_constant_override("outline_size", 10)
	super_sub.add_theme_color_override("font_outline_color", Color(0.10, 0.02, 0.08, 0.95))
	super_sub.visible = false
	super_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.add_child(super_sub)

func _build_pause_ui():
	pause_layer = Control.new()
	_full_rect(pause_layer)
	pause_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	pause_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	pause_layer.visible = false
	ui_root.add_child(pause_layer)

	var dim = ColorRect.new()
	_full_rect(dim)
	dim.color = Color(0.01, 0.0, 0.045, 0.74)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	pause_layer.add_child(dim)

	var center = CenterContainer.new()
	_full_rect(center)
	pause_layer.add_child(center)
	var panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _make_panel_style(Color(1.0, 0.72, 0.30), 0.95))
	center.add_child(panel)
	var margin = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 46)
	margin.add_theme_constant_override("margin_right", 46)
	margin.add_theme_constant_override("margin_top", 34)
	margin.add_theme_constant_override("margin_bottom", 32)
	panel.add_child(margin)
	var vb = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 16)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	margin.add_child(vb)

	var title = _make_label("PAUSA", 76, Color(1.0, 0.90, 0.60))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_constant_override("outline_size", 14)
	title.add_theme_color_override("font_outline_color", Color(0.10, 0.03, 0.10, 0.95))
	vb.add_child(title)

	pause_info = _make_label("", 21, Color(0.90, 0.92, 1.0))
	pause_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pause_info.custom_minimum_size = Vector2(520, 0)
	vb.add_child(pause_info)

	pause_resume_btn = Button.new()
	pause_resume_btn.text = "CONTINUAR"
	_style_button(pause_resume_btn, Color(0.08, 0.85, 1.0), 34)
	pause_resume_btn.custom_minimum_size = Vector2(460, 76)
	pause_resume_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pause_resume_btn.pressed.connect(_pause_resume)
	vb.add_child(pause_resume_btn)

	pause_restart_btn = Button.new()
	pause_restart_btn.text = "REINICIAR PARTIDA"
	_style_button(pause_restart_btn, Color(1.0, 0.72, 0.30), 30)
	pause_restart_btn.custom_minimum_size = Vector2(460, 68)
	pause_restart_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pause_restart_btn.pressed.connect(_pause_restart)
	vb.add_child(pause_restart_btn)

	pause_exit_btn = Button.new()
	pause_exit_btn.text = "SAIR PARA O MENU"
	_style_button(pause_exit_btn, Color(0.95, 0.35, 0.50), 30)
	pause_exit_btn.custom_minimum_size = Vector2(460, 68)
	pause_exit_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pause_exit_btn.pressed.connect(_pause_exit)
	vb.add_child(pause_exit_btn)

	pause_quit_btn = Button.new()
	pause_quit_btn.text = "FECHAR JOGO"
	_style_button(pause_quit_btn, Color(0.55, 0.62, 0.75), 28)
	pause_quit_btn.custom_minimum_size = Vector2(460, 62)
	pause_quit_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pause_quit_btn.pressed.connect(_pause_quit)
	vb.add_child(pause_quit_btn)

	# pause button on the HUD (top center, under the round label)
	pause_btn = Button.new()
	pause_btn.text = "II"
	pause_btn.add_theme_font_override("font", ui_font)
	pause_btn.add_theme_font_size_override("font_size", 24)
	pause_btn.add_theme_color_override("font_color", Color(1.0, 0.94, 0.82))
	pause_btn.add_theme_color_override("font_hover_color", Color.WHITE)
	pause_btn.add_theme_color_override("font_pressed_color", Color.WHITE)
	var pn = StyleBoxFlat.new()
	pn.bg_color = Color(0.06, 0.04, 0.12, 0.72)
	pn.border_color = Color(1.0, 0.80, 0.52, 0.85)
	pn.set_border_width_all(2)
	pn.set_corner_radius_all(28)
	var ph = pn.duplicate()
	ph.bg_color = Color(0.24, 0.16, 0.22, 0.9)
	var pp = pn.duplicate()
	pp.bg_color = Color(0.45, 0.30, 0.24, 0.95)
	pause_btn.add_theme_stylebox_override("normal", pn)
	pause_btn.add_theme_stylebox_override("hover", ph)
	pause_btn.add_theme_stylebox_override("pressed", pp)
	pause_btn.add_theme_stylebox_override("focus", ph)
	pause_btn.focus_mode = Control.FOCUS_NONE
	pause_btn.anchor_left = 0.5
	pause_btn.anchor_right = 0.5
	pause_btn.anchor_top = 0.0
	pause_btn.anchor_bottom = 0.0
	pause_btn.offset_left = -23.0
	pause_btn.offset_right = 23.0
	pause_btn.offset_top = 58.0
	pause_btn.offset_bottom = 104.0
	pause_btn.process_mode = Node.PROCESS_MODE_ALWAYS
	pause_btn.pressed.connect(_on_pause_pressed)
	hud_layer.add_child(pause_btn)

func _on_pause_pressed():
	if _state == "game" and not _match_over:
		_toggle_pause()

func _toggle_pause():
	if _paused:
		_pause_resume()
	else:
		_open_pause()

func _open_pause():
	if _paused or _state != "game":
		return
	_paused = true
	_play_sfx("click")
	var online = _online and not _offline
	pause_restart_btn.visible = not online
	pause_exit_btn.text = "SAIR DA PARTIDA" if online else "SAIR PARA O MENU"
	pause_info.text = "A partida continua para o outro jogador." if online else "O jogo está pausado."
	if not online:
		get_tree().paused = true
	pause_layer.visible = true
	pause_layer.modulate.a = 1.0

func _pause_resume():
	if not _paused:
		return
	_paused = false
	get_tree().paused = false
	pause_layer.visible = false
	_play_sfx("click")

func _pause_restart():
	if _online and not _offline:
		return
	_paused = false
	get_tree().paused = false
	pause_layer.visible = false
	_play_sfx("confirm")
	_round_token += 1
	_scores = {1: 0, 2: 0}
	_match_over = false
	_round = 1
	_hide_gameover()
	_begin_round(1)

func _pause_exit():
	_paused = false
	get_tree().paused = false
	pause_layer.visible = false
	_play_sfx("click")
	_round_token += 1
	_leave_network()
	_show_menu()

func _pause_quit():
	_play_sfx("click")
	get_tree().paused = false
	get_tree().quit()

# ---------------------------------------------------------------- SCREEN STATES
func _build_showcase():
	if showcase_root == null:
		showcase_root = Node3D.new()
		add_child(showcase_root)
	_free_showcase()
	var specs = [
		{"peer": 1, "char": 0, "pos": Vector3(-4.7, GROUND_Y, 0), "yaw": PI / 2.0, "color": COLORS[1]},
		{"peer": 2, "char": 2, "pos": Vector3(-3.1, GROUND_Y, 0), "yaw": -PI / 2.0, "color": COLORS[2]},
	]
	for s in specs:
		var f := Fighter.new()
		f.main = null
		f.peer_id = s.peer
		f.char_idx = s.char
		f.color = s.color
		f.is_local = false
		f.position = s.pos
		f.target_pos = s.pos
		f.target_yaw = s.yaw
		showcase_root.add_child(f)
		_showcase_chars.append(f)

func _free_showcase():
	for c in _showcase_chars:
		if is_instance_valid(c):
			c.queue_free()
	_showcase_chars.clear()
	if showcase_root:
		for ch in showcase_root.get_children():
			if is_instance_valid(ch):
				ch.queue_free()

func _free_players():
	for id in _players.keys():
		var p = _players[id]
		if is_instance_valid(p):
			p.queue_free()
	_players.clear()

func _show_menu():
	_end_super_cinematic(null)
	if sunset != null:
		sunset.apply_theme(0)
	_paused = false
	get_tree().paused = false
	if pause_layer != null:
		pause_layer.visible = false
	_state = "menu"
	_offline = false
	_hide_room_select()
	_status_mode = ""
	_cam_mode = "menu"
	_round_active = false
	_match_over = false
	_round_token += 1
	_local_peer = 1
	_client_id = 0
	_char_map.clear()
	_scores.clear()
	_free_players()
	_build_showcase()
	menu_layer.visible = true
	status_layer.visible = false
	_hide_char_select()
	hud_layer.visible = false
	gameover_layer.visible = false
	touch_controls.visible = false
	touch_controls.set_active(false)
	combo_label.visible = false
	announce_label.visible = false
	super_hint.visible = false

func _show_status(title_text: String, body: String, button_text: String, mode: String):
	_status_mode = mode
	status_title.text = title_text
	status_text.text = body
	cancel_btn.text = button_text
	status_layer.visible = true
	menu_layer.visible = false
	hud_layer.visible = false
	_hide_char_select()
	gameover_layer.visible = false
	touch_controls.visible = false
	touch_controls.set_active(false)

func _show_waiting():
	_state = "waiting"
	_show_status("SALA CRIADA", "Aguardando oponente...\nNo outro aparelho, toque em ENTRAR NA SALA.\nOs dois precisam estar no mesmo Wi-Fi.", "CANCELAR", "waiting")

func _show_searching():
	_state = "searching"
	_show_status("PROCURANDO SALA...", "Procurando um host na mesma rede...\nAbra uma sala no outro aparelho.\nOs dois precisam estar no mesmo Wi-Fi.", "CANCELAR", "searching")

func _show_game_ui():
	_state = "game"
	_cam_mode = "game"
	menu_layer.visible = false
	status_layer.visible = false
	gameover_layer.visible = false
	hud_layer.visible = true
	touch_controls.visible = _is_touch_device()
	touch_controls.set_active(false)

func _show_gameover(local_won: bool, scores: Dictionary):
	gameover_layer.visible = true
	gameover_title.text = "VITÓRIA!" if local_won else "DERROTA"
	gameover_title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.30) if local_won else Color(1.0, 0.35, 0.45))
	gameover_sub.text = "PLACAR  %d x %d" % [scores.get(_local_peer, 0), scores.get(_other(_local_peer), 0)]
	touch_controls.visible = false
	touch_controls.set_active(false)

func _hide_gameover():
	gameover_layer.visible = false
	if _state == "game" and _is_touch_device():
		touch_controls.visible = true

func _on_touch_action(action: String):
	var p = _players.get(_local_peer)
	if p == null:
		return
	_haptic(12)
	match action:
		"punch":
			p.try_attack("punch")
		"kick":
			p.try_attack("kick")
		"dash":
			p.try_dash()
		"super":
			p.try_super()
		"ranged":
			p.try_attack("ranged")
		"skill":
			p.try_skill()

func _on_touch_guard(on: bool):
	var p = _players.get(_local_peer)
	if p != null:
		p.try_guard(on)
		if on:
			_haptic(10)

func _on_touch_jump():
	var p = _players.get(_local_peer)
	if p != null:
		p.try_jump()

func _on_touch_dash(dir: float):
	var p = _players.get(_local_peer)
	if p != null:
		p.try_dash_dir(dir)

func _on_touch_down():
	var p = _players.get(_local_peer)
	if p != null:
		p.try_slam()

# ---------------------------------------------------------------- NETWORK
func _connect_network():
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)

func _on_host_pressed():
	if _state != "menu":
		return
	_play_sfx("click")
	var peer = ENetMultiplayerPeer.new()
	var err = peer.create_server(PORT, 1)
	if err != OK:
		_play_sfx("error")
		_show_status("ERRO AO CRIAR SALA", "Não foi possível abrir a sala na porta %d.\nFeche outros jogos e tente de novo." % PORT, "VOLTAR", "message")
		return
	multiplayer.multiplayer_peer = peer
	_online = true
	_state = "waiting"
	_start_broadcast()
	_show_waiting()

func _on_join_pressed():
	if _state != "menu":
		return
	_play_sfx("click")
	_stop_discovery()
	_room_list.clear()
	_discovery_udp = PacketPeerUDP.new()
	var err = _discovery_udp.bind(DISCOVERY_PORT, "0.0.0.0")
	if err != OK:
		_discovery_udp = null
		_play_sfx("error")
		_show_status("ERRO NA BUSCA", "Não foi possível usar a porta de descoberta %d." % DISCOVERY_PORT, "VOLTAR", "message")
		return
	_discovery_udp.set_broadcast_enabled(true)
	_search_timer = 0.0
	_show_searching()

func _on_offline_pressed():
	if _state != "menu":
		return
	_play_sfx("click")
	_offline = true
	_online = false
	_state = "char_select"
	_char_selections.clear()
	_local_peer = 1
	_client_id = 0
	_char_map = {}
	_show_char_select()

func _on_cancel_pressed():
	_play_sfx("click")
	if _status_mode == "message":
		_show_menu()
	else:
		_leave_network()
		_show_menu()

func _on_rematch_pressed():
	_play_sfx("click")
	if not _match_over:
		return
	gameover_layer.visible = false
	if _offline:
		_host_rematch()
	elif _online:
		if multiplayer.is_server():
			_host_rematch()
		else:
			rpc_id(1, "request_rematch")
	else:
		_host_rematch()

func _on_leave_pressed():
	_play_sfx("click")
	_leave_network()
	_show_menu()

func _start_broadcast():
	_stop_broadcast()
	_host_udp = PacketPeerUDP.new()
	_host_udp.set_broadcast_enabled(true)
	_host_udp.bind(0)
	_broadcast_timer = 0.0

func _stop_broadcast():
	if _host_udp != null:
		_host_udp.close()
		_host_udp = null

func _stop_discovery():
	if _discovery_udp != null:
		_discovery_udp.close()
		_discovery_udp = null

func _show_room_select():
	_state = "room_select"
	var layer = Control.new()
	_full_rect(layer)
	layer.mouse_filter = Control.MOUSE_FILTER_STOP
	ui_root.add_child(layer)
	_room_select_layer = layer
	var dim = ColorRect.new()
	_full_rect(dim)
	dim.color = Color(0.0, 0.0, 0.02, 0.78)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(dim)
	var center = CenterContainer.new()
	_full_rect(center)
	layer.add_child(center)
	var panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.80, 1.0), 0.94))
	center.add_child(panel)
	var margin = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 30)
	margin.add_theme_constant_override("margin_right", 30)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_bottom", 24)
	panel.add_child(margin)
	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	margin.add_child(vbox)
	var title = _make_label("ESCOLHA A SALA", 46, Color(0.55, 0.95, 1.0))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)
	_room_buttons.clear()
	for r in _room_list:
		var b = Button.new()
		b.text = r.name + "  (" + r.ip + ")"
		_style_button(b, Color(0.08, 0.85, 1.0), 26)
		b.custom_minimum_size = Vector2(520, 70)
		b.pressed.connect(_connect_to_room.bind(r.ip, r.port))
		_room_buttons.append(b)
		vbox.add_child(b)
	var back = Button.new()
	back.text = "VOLTAR"
	_style_button(back, Color(1.0, 0.30, 0.55), 26)
	back.custom_minimum_size = Vector2(380, 64)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(func():
		_hide_room_select()
		_show_menu()
	)
	vbox.add_child(back)

func _hide_room_select():
	if _room_select_layer and is_instance_valid(_room_select_layer):
		_room_select_layer.queue_free()
		_room_select_layer = null
	_room_buttons.clear()

func _connect_to_room(ip: String, port: int):
	_hide_room_select()
	_connect_to_host(ip, port)

func _connect_to_host(ip: String, port: int):
	if _state == "leaving":
		return
	var peer = ENetMultiplayerPeer.new()
	var err = peer.create_client(ip, port)
	if err != OK:
		_play_sfx("error")
		_state = "menu"
		_show_status("ERRO AO CONECTAR", "Não foi possível iniciar a conexão com %s." % ip, "VOLTAR", "message")
		return
	multiplayer.multiplayer_peer = peer
	_online = true
	_state = "connecting"
	_status_mode = "connecting"
	status_layer.visible = true
	menu_layer.visible = false
	hud_layer.visible = false
	_hide_char_select()
	gameover_layer.visible = false
	touch_controls.visible = false
	status_title.text = "CONECTANDO..."
	status_text.text = "Sala encontrada em %s\nConectando..." % ip
	cancel_btn.text = "CANCELAR"
	_play_sfx("select", -8.0)

func _on_peer_connected(id: int):
	print("[NET] peer_connected id=", id)
	if _state == "leaving" or _state == "menu":
		return
	if not multiplayer.is_server():
		return
	if _state == "waiting":
		_state = "char_select"
		_stop_broadcast()
		_client_id = id
		_char_selections.clear()
		print("[NET] peer connected, opening character select")
		rpc("show_char_select")

func _on_peer_disconnected(id: int):
	print("[NET] peer_disconnected id=", id)
	if _state == "leaving" or _state == "menu":
		return
	if multiplayer.is_server():
		_return_to_menu_with_message("OPONENTE SAIU", "O outro jogador encerrou a partida.")

func _on_connected_to_server():
	print("[NET] connected_to_server")
	if _state != "connecting":
		return
	status_title.text = "CONECTADO!"
	status_text.text = "Preparando a luta..."
	_play_sfx("confirm", -6.0)

func _on_connection_failed():
	print("[NET] connection_failed")
	if _state == "leaving" or _state == "menu":
		return
	_online = false
	var peer = multiplayer.multiplayer_peer
	if peer is ENetMultiplayerPeer:
		peer.close()
	multiplayer.multiplayer_peer = null
	_state = "menu"
	_show_status("FALHA AO CONECTAR", "A sala não respondeu.\nVerifique se o host ainda está com o jogo aberto e tente de novo.", "VOLTAR", "message")
	_play_sfx("error")

func _on_server_disconnected():
	print("[NET] server_disconnected")
	if _state == "leaving" or _state == "menu":
		return
	_return_to_menu_with_message("HOST SAIU", "O host encerrou a sala.")

func _return_to_menu_with_message(title_text: String, body: String):
	_leave_network()
	_show_menu()
	_show_status(title_text, body, "VOLTAR", "message")

func _leave_network():
	_stop_broadcast()
	_hide_room_select()
	_stop_discovery()
	_state = "leaving"
	_online = false
	_round_active = false
	var peer = multiplayer.multiplayer_peer
	if peer is ENetMultiplayerPeer:
		peer.close()
	multiplayer.multiplayer_peer = null

# ---------------------------------------------------------------- XP / UNLOCK
func _load_xp():
	_unlocked.clear()
	for i in CHARACTERS.size():
		_unlocked.append(false)
	var f = FileAccess.open("user://xp.save", FileAccess.READ)
	if f:
		var txt = f.get_as_text()
		f.close()
		var data = JSON.parse_string(txt)
		if data is Dictionary:
			_xp = int(data.get("xp", 0))
			var ul = data.get("unlocked", [])
			if ul is Array and ul.size() == CHARACTERS.size():
				for i in ul.size():
					_unlocked[i] = bool(ul[i])
	if DEBUG_UNLOCK_ALL:
		for i in _unlocked.size():
			_unlocked[i] = true
	_load_ai_memory()

func _load_ai_memory():
	_ai_mem = {"punch": 0.0, "kick": 0.0, "ranged": 0.0, "super": 0.0, "skill": 0.0, "guard": 0.0, "attacks": 0.0, "close": 0.0, "samples": 0.0, "rounds": 0.0, "skill_hit": 0.0}
	var f = FileAccess.open(AI_MEM_PATH, FileAccess.READ)
	if f:
		var data = JSON.parse_string(f.get_as_text())
		f.close()
		if data is Dictionary:
			for k in _ai_mem.keys():
				_ai_mem[k] = float(data.get(k, _ai_mem[k]))

func _save_ai_memory():
	if not _offline:
		return
	var f = FileAccess.open(AI_MEM_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(_ai_mem))
		f.close()

# records what the player does so the IA can adapt (and learn between matches)
func _ai_observe(kind: String, dist: float):
	_ai_mem[kind] = float(_ai_mem.get(kind, 0.0)) + 1.0
	if kind != "guard":
		_ai_mem["attacks"] = float(_ai_mem.get("attacks", 0.0)) + 1.0
	if dist <= 2.9:
		_ai_mem["close"] = float(_ai_mem.get("close", 0.0)) + 1.0
	_ai_mem["samples"] = float(_ai_mem.get("samples", 0.0)) + 1.0
	_ai_player_kind = kind
	_ai_player_dist = dist
	_ai_player_atk_time = Time.get_ticks_msec() / 1000.0

func _save_xp():
	var f = FileAccess.open("user://xp.save", FileAccess.WRITE)
	if f:
		var ul = []
		for u in _unlocked:
			ul.append(u)
		f.store_string(JSON.stringify({"xp": _xp, "unlocked": ul}))
		f.close()

func _add_xp(amount: int):
	_xp += amount
	for i in CHARACTERS.size():
		if i >= _unlocked.size():
			_unlocked.append(false)
		if not _unlocked[i]:
			if _xp >= int(CHARACTERS[i].xp_cost):
				_unlocked[i] = true
	_save_xp()

func _is_unlocked(idx: int) -> bool:
	if idx < 0 or idx >= _unlocked.size():
		return false
	if DEBUG_UNLOCK_ALL:
		return true
	return _unlocked[idx]

# ---------------------------------------------------------------- MAIN LOOP
func _unhandled_input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE or event.keycode == KEY_P:
			if _state == "game" and not _match_over:
				_toggle_pause()
				get_viewport().set_input_as_handled()

func _process(delta):
	if _loading_dots != null and is_instance_valid(_loading_dots):
		_load_t += delta
		var nd = int(_load_t * 3.0) % 4
		_loading_dots.text = "CARREGANDO" + ".".repeat(nd)
	if touch_controls != null and _state == "game":
		var lp_hud = _players.get(_local_peer)
		if lp_hud != null:
			var sk_cd := float(CharData.get_char(lp_hud.char_idx).skill.cd)
			touch_controls.set_skill_cd(lp_hud.skill_cd / maxf(0.01, sk_cd))
	if _speed_mat != null:
		_speed_target = move_toward(_speed_target, 0.0, delta * 1.6)
		_speed_mat.set_shader_parameter("strength", _speed_target)
		if _speed_rect != null and _speed_target <= 0.001:
			_speed_rect.visible = false
	if _host_udp != null:
		_broadcast_timer -= delta
		if _broadcast_timer <= 0.0:
			_broadcast_timer = 0.4
			var dev = OS.get_model_name() if OS.get_model_name() != "" else OS.get_name()
			var pkt = (DISCOVERY_TAG + ":" + str(PORT) + ":" + dev).to_utf8_buffer()
			_host_udp.set_dest_address("255.255.255.255", DISCOVERY_PORT)
			_host_udp.put_packet(pkt)
			_host_udp.set_dest_address("127.0.0.1", DISCOVERY_PORT)
			_host_udp.put_packet(pkt)

	if _discovery_udp != null:
		var got = false
		while _discovery_udp.get_available_packet_count() > 0:
			var pkt2 = _discovery_udp.get_packet()
			var ip = _discovery_udp.get_packet_ip()
			var txt = pkt2.get_string_from_utf8()
			if txt.begins_with(DISCOVERY_TAG + ":"):
				var parts = txt.split(":")
				var port = int(parts[1])
				var dev = parts[2] if parts.size() >= 3 else ip
				# dedup
				var exists = false
				for r in _room_list:
					if r.ip == ip and r.port == port:
						exists = true
						break
				if not exists:
					_room_list.append({"ip": ip, "port": port, "name": dev})
				got = true
		if not got and _state == "searching":
			_search_timer += delta
		if _state == "searching" and _search_timer >= 2.5:
			if _room_list.size() > 0:
				_stop_discovery()
				_show_room_select()
			elif _search_timer >= 10.0:
				_stop_discovery()
				_play_sfx("error")
				_state = "menu"
				_show_status("NENHUMA SALA ENCONTRADA", "Certifique-se de que o outro aparelho tocou em CRIAR SALA e que os dois estão no mesmo Wi-Fi.", "VOLTAR", "message")

	if _test_auto and _state == "game" and _round_active:
		var lp = _players.get(_local_peer)
		if lp and lp.can_control and not lp.dead:
			var opp = opponent(lp)
			if opp:
				var d = opp.global_position - lp.global_position
				d.y = 0.0
				var dist = d.length()
				if dist > 2.0:
					lp.knock_vel = d.normalized() * 4.5
				else:
					lp.knock_vel = Vector3.ZERO
			_test_timer -= delta
			if _test_timer <= 0.0:
				_test_timer = 0.75
				lp.try_attack("kick")

	if _test_auto and _state == "game" and _match_over:
		_test_rematch_timer -= delta
		if _test_rematch_timer <= 0.0:
			_test_rematch_timer = 9999.0
			print("[TEST] auto rematch")
			_on_rematch_pressed()

	if _state == "menu" and showcase_root != null:
		_showcase_timer -= delta
		if _showcase_timer <= 0.0:
			_showcase_timer = 2.4
			for i in _showcase_chars.size():
				var c = _showcase_chars[i]
				if is_instance_valid(c):
					c.play_action_anim("punch" if (randi() % 2 == 0) else "kick")

	if combo_label != null and combo_label.visible:
		_combo_display_timer -= delta
		if _combo_display_timer <= 0.0:
			combo_label.visible = false

	for i in _float_rings.size():
		var r = _float_rings[i]
		r.rotation.y += delta * (0.15 + 0.08 * i)
		r.rotation.x += delta * 0.05 * (1.0 if i % 2 == 0 else -1.0)

	if _offline and _state == "game" and _round_active:
		_update_ai(delta)

	_update_camera(delta)

func _update_camera(delta):
	if camera == null:
		return
	_cam_zoom = move_toward(_cam_zoom, 0.0, 3.4 * delta)
	if _cam_mode != "game" or _state != "game" or _players.is_empty():
		_menu_t += delta
		var sway = sin(_menu_t * 0.22) * 0.45
		var target = Vector3(-1.6 + sway, 2.0 + sin(_menu_t * 0.37) * 0.06, 8.6)
		camera.position = camera.position.lerp(target, 1.0 - exp(-2.0 * delta))
		camera.look_at(Vector3(-1.6, 1.05, 0), Vector3.UP)
		camera.fov = lerp(camera.fov, 40.0, 1.0 - exp(-3.0 * delta))
		camera.h_offset = 0.0
		camera.v_offset = 0.0
		_cam_shake = 0.0
		_cam_focus_x = 0.0
		return
	var p1 = _players.get(1)
	var p2 = _players.get(_client_id) if _online else _players.get(2)
	if p1 == null or p2 == null:
		return
	var mid = (p1.global_position + p2.global_position) * 0.5
	var sep = absf(p1.global_position.x - p2.global_position.x)
	var cam_dist = clampf(6.4 + sep * 0.32, 6.8, 8.0) + _cam_zoom * 0.30
	var fx = mid.x
	if p1.attacking and not p2.attacking:
		fx = lerp(mid.x, p1.global_position.x, 0.20)
	elif p2.attacking and not p1.attacking:
		fx = lerp(mid.x, p2.global_position.x, 0.20)
	_cam_focus_x = lerp(_cam_focus_x, fx, 1.0 - exp(-4.5 * delta))
	var target_pos = Vector3(_cam_focus_x, 1.6, cam_dist)
	camera.position = camera.position.lerp(target_pos, 1.0 - exp(-5.5 * delta))
	camera.look_at(Vector3(_cam_focus_x, 0.95, 0), Vector3.UP)
	camera.fov = lerp(camera.fov, 40.0 + _cam_zoom * 0.55, 1.0 - exp(-5.5 * delta))
	if _cam_shake > 0.01:
		camera.h_offset = randf_range(-1.0, 1.0) * _cam_shake * 0.10
		camera.v_offset = randf_range(-1.0, 1.0) * _cam_shake * 0.10
		_cam_shake = move_toward(_cam_shake, 0.0, 2.2 * delta)
	else:
		_cam_shake = 0.0
		camera.h_offset = 0.0
		camera.v_offset = 0.0

# ---------------------------------------------------------------- MATCH
func _make_fighter(pid: int, char_idx: int, pos: Vector3, yaw: float, local: bool) -> Fighter:
	var f := Fighter.new()
	f.main = self
	f.peer_id = pid
	f.char_idx = char_idx
	f.color = _player_color(pid)
	f.is_local = local
	f.position = pos
	f.target_pos = pos
	f.target_yaw = yaw
	f.can_control = false
	players_root.add_child(f)
	return f

func _spawn_pos(id: int) -> Vector3:
	if id == 1:
		return Vector3(-2.65, GROUND_Y, 0)
	return Vector3(2.65, GROUND_Y, 0)

func _spawn_yaw(id: int) -> float:
	return PI / 2.0 if id == 1 else -PI / 2.0

func _player_color(id: int) -> Color:
	return COLORS[1] if id == 1 else COLORS[2]

func _other(id: int) -> int:
	if id == 1:
		return _client_id
	return 1

func opponent(fighter):
	if fighter == null:
		return null
	return _players.get(_other(fighter.peer_id))

func get_other_peer(pid: int) -> int:
	if not _online:
		return 0
	return _other(pid)

func is_online() -> bool:
	return _online

func get_touch_move() -> Vector2:
	if touch_controls != null and touch_controls.visible:
		return touch_controls.get_move()
	return Vector2.ZERO

func _spawn_players():
	_free_players()
	var hc = _char_map.get(1, 0)
	var cc = _char_map.get(_client_id, 2)
	var f1 = _make_fighter(1, hc, _spawn_pos(1), _spawn_yaw(1), _local_peer == 1)
	_players[1] = f1
	var f2 = _make_fighter(_client_id, cc, _spawn_pos(_client_id), _spawn_yaw(_client_id), _local_peer == _client_id)
	_players[_client_id] = f2
	_update_hud()

func _spawn_players_offline():
	_free_players()
	var f1 = _make_fighter(1, _char_map.get(1, 0), _spawn_pos(1), _spawn_yaw(1), true)
	_players[1] = f1
	var f2 = _make_fighter(2, _char_map.get(2, 0), _spawn_pos(2), _spawn_yaw(2), false)
	_players[2] = f2
	f2.is_local = false
	f2.can_control = false
	_update_hud()

func _update_ai(delta: float):
	var ai = _players.get(2)
	var me = _players.get(1)
	if ai == null or me == null or ai.dead or me.dead:
		return
	_ai_dodge_cd = maxf(0.0, _ai_dodge_cd - delta)
	_ai_skill_cd = maxf(0.0, _ai_skill_cd - delta)
	_ai_timer -= delta
	_ai_plan_timer -= delta
	_ai_guard_timer -= delta
	_ai_react -= delta
	var to = me.global_position - ai.global_position
	to.y = 0.0
	to.z = 0.0
	var dist = absf(to.x)
	var dir = signf(to.x) if dist > 0.05 else 0.0
	if dist > 0.05:
		ai.rotation.y = lerp_angle(ai.rotation.y, atan2(to.x, 0.0), 1.0 - exp(-11.0 * delta))

	# ---------------- learned profile from the player's habits ----------------
	var attacks = maxf(1.0, float(_ai_mem.get("attacks", 0.0)))
	var close_ratio = clampf(float(_ai_mem.get("close", 0.0)) / attacks, 0.0, 1.0)
	var ranged_ratio = clampf(float(_ai_mem.get("ranged", 0.0)) / attacks, 0.0, 1.0)
	var guard_ratio = clampf(float(_ai_mem.get("guard", 0.0)) / maxf(1.0, attacks + float(_ai_mem.get("guard", 0.0))), 0.0, 1.0)
	var learn = clampf(float(_ai_mem.get("samples", 0.0)) / 140.0, 0.0, 1.0)
	var ai_def: Dictionary = CharData.get_char(ai.char_idx)
	var ai_skill: Dictionary = ai_def.skill
	var ai_reach_punch = _weapon_reach(ai.char_idx, "punch")
	var ai_reach_kick = _weapon_reach(ai.char_idx, "kick")

	# ---------------- guard handling ----------------
	if ai.guarding:
		ai.target_pos = Vector3(ai.global_position.x, GROUND_Y, 0.0)
		if _ai_guard_timer <= 0.0:
			ai.try_guard_remote(false)
		return

	# ---------------- react to the player's attack startup ----------------
	var start_edge = me.attacking and not _ai_prev_player_attacking
	_ai_prev_player_attacking = me.attacking
	if start_edge and _ai_react <= 0.0 and dist <= 3.6 and not ai.attacking and ai.dash_timer <= 0.06:
		var block_chance = 0.16 + 0.34 * close_ratio * learn + 0.10 * learn
		var dodge_chance = 0.10 + 0.32 * close_ratio * learn
		var r = randf()
		_ai_react = randf_range(0.16, 0.26) - 0.06 * learn
		if r < block_chance and randf() < 0.75:
			_ai_react_action = "guard"
		elif r < block_chance + dodge_chance and _ai_dodge_cd <= 0.0:
			_ai_react_action = "dodge"
		elif r < block_chance + dodge_chance + 0.18 + 0.22 * learn and dist <= ai_reach_kick * 0.95:
			_ai_react_action = "counter"
		else:
			_ai_react_action = ""
	if _ai_react <= 0.0 and _ai_react_action != "":
		var act = _ai_react_action
		_ai_react_action = ""
		if dist <= 4.2:
			match act:
				"guard":
					if not ai.attacking and not ai.frozen():
						ai.try_guard_remote(true)
						_ai_guard_timer = randf_range(0.34, 0.58)
				"dodge":
					if not ai.attacking and _ai_dodge_cd <= 0.0:
						_ai_dodge_cd = randf_range(0.75, 1.25)
						ai.try_dash_dir(-dir if absf(dir) > 0.05 else 1.0)
				"counter":
					if not ai.attacking and dist <= ai_reach_kick and ai.attack_timer <= 0.05:
						ai.try_attack_remote("kick" if not me.guarding else "punch")
						_ai_timer = randf_range(0.55, 0.85)
	if ai.attacking or ai.dash_timer > 0.05 or ai.frozen():
		return

	# ---------------- hurt / frozen player = punish window ----------------
	var punish = me.freeze_timer > 0.0 or me.guard_stun > 0.0 or (me.attacking and me.attack_timer > 0.18 and dist <= ai_reach_kick + 0.35)

	# ---------------- distance management ----------------
	var desired_x = ai.global_position.x
	var move_speed = 4.2 + 0.3 * learn
	if _ai_plan_timer > 0.0 and _ai_plan == "retreat":
		desired_x = ai.global_position.x - dir * 3.4 * delta
	elif _ai_plan_timer > 0.0 and _ai_plan == "advance":
		desired_x = ai.global_position.x + dir * (move_speed + 0.7) * delta
	else:
		var want_dist = 2.35
		if me.guarding:
			want_dist = 2.15
		if ranged_ratio > 0.30 + 0.1 * learn and dist > want_dist:
			move_speed += 0.8
		if dist > want_dist + 0.35:
			desired_x = ai.global_position.x + dir * move_speed * delta
		elif dist < 1.20:
			desired_x = ai.global_position.x - dir * 3.1 * delta
		elif randf() < 0.015:
			_ai_strafe = -_ai_strafe if _ai_strafe != 0.0 else dir
		if _ai_strafe != 0.0 and dist < 2.8 and dist > 1.25:
			desired_x = ai.global_position.x + _ai_strafe * 2.0 * delta
		# dash in when the player keeps running away / plays ranged
		if dist > 4.6 and _ai_dodge_cd <= 0.0 and randf() < 0.02 + 0.03 * ranged_ratio:
			_ai_dodge_cd = randf_range(1.4, 2.2)
			ai.try_dash_dir(dir)
			return
	desired_x = clampf(desired_x, -4.4, 4.4)
	ai.target_pos = Vector3(desired_x, GROUND_Y, 0.0)

	# ---------------- abilities & attacks ----------------
	if _ai_timer <= 0.0:
		# super when it is ready and the target is in range
		if ai.energy >= 100.0 and dist <= float(_weapon_reach(ai.char_idx, "kick")) + 0.9:
			ai.try_super_remote()
			_ai_timer = randf_range(1.1, 1.6)
			return
		# character skill (cooldown based)
		var st: String = ai_skill.type
		var srange: float = float(ai_skill.range)
		var skill_ok = ai.skill_cd <= 0.0 and _ai_skill_cd <= 0.0
		match st:
			"charge", "quake", "roar":
				skill_ok = skill_ok and dist <= srange * 0.9
			"teleport":
				skill_ok = skill_ok and dist >= 2.4 and dist <= srange
			_:
				skill_ok = skill_ok and dist >= 2.2 and dist <= srange
		if skill_ok and randf() < (0.30 + 0.20 * learn + (0.35 if punish or me.guarding else 0.0)):
			ai.try_skill_remote()
			_ai_skill_cd = 1.0
			_ai_timer = randf_range(0.55, 0.95)
			return
		if punish and dist <= ai_reach_kick + 0.25:
			ai.try_attack_remote("kick" if randf() < 0.55 else "punch")
			_ai_timer = randf_range(0.50, 0.85)
			return
		if dist <= ai_reach_kick * 0.92:
			if ai.attack_timer > 0.08:
				_ai_timer = 0.05
				return
			var r = randf()
			# vs a turtling player: kicks and guard breaking moves are better
			var kick_bias = 0.42 + 0.25 * guard_ratio
			if r < 0.58:
				ai.try_attack_remote("kick" if randf() < kick_bias else "punch")
				_ai_timer = randf_range(0.55, 0.95) - 0.12 * learn
				# learned spacing: spammy players get baited after the swing
				if close_ratio > 0.55 and learn > 0.15 and randf() < 0.45:
					_ai_plan = "retreat"
					_ai_plan_timer = 0.34
				elif ranged_ratio > 0.35 and randf() < 0.4:
					_ai_plan = "advance"
					_ai_plan_timer = 0.35
			elif r < 0.66:
				_ai_plan = "retreat"
				_ai_plan_timer = 0.30
				_ai_timer = 0.25
			else:
				_ai_timer = randf_range(0.22, 0.40)
		elif dist > 3.4 and dist <= 9.0 and randf() < 0.05 + 0.05 * learn:
			ai.try_attack_remote("ranged")
			_ai_timer = randf_range(0.85, 1.35)
		else:
			_ai_timer = 0.12

@rpc("authority", "call_local", "reliable")
func begin_match(host_char: int, client_char: int, client_peer_id: int):
	_stop_broadcast()
	_stop_discovery()
	_online = true
	_client_id = client_peer_id
	_local_peer = multiplayer.get_unique_id()
	_char_map = {1: host_char, _client_id: client_char}
	_scores = {1: 0, _client_id: 0}
	_round = 1
	_match_over = false
	_round_active = false
	_combo.clear()
	_combo_time.clear()
	_next_attack.clear()
	print("[NET] begin_match local=", _local_peer, " client=", _client_id, " chars=", _char_map)
	_free_showcase()
	_hide_char_select()
	_show_game_ui()
	_spawn_players()
	_begin_round(1)

func _begin_round(n: int):
	_end_super_cinematic(null)
	_round = n
	_round_token += 1
	var token = _round_token
	_round_active = false
	_match_over = false
	_combo.clear()
	_combo_time.clear()
	_next_attack.clear()
	_next_skill.clear()
	_spam.clear()
	_ai_timer = 0.0
	_ai_strafe = 0.0
	_ai_react = 0.0
	_ai_guard_timer = 0.0
	_ai_plan = ""
	_ai_plan_timer = 0.0
	_ai_dodge_cd = 0.0
	_ai_skill_cd = 0.0
	_ai_block_until = 0.0
	_ai_prev_player_attacking = false
	_ai_react_action = ""
	_guard_hits.clear()
	_hide_gameover()
	# a different backdrop every round (same for both players: based on round number)
	_theme_round = posmod(n - 1, THEME_NAMES.size())
	if sunset != null:
		sunset.apply_theme(_theme_round)
	for id in _players.keys():
		var p = _players[id]
		p.reset(_spawn_pos(id), _spawn_yaw(id))
		p.can_control = false
	_touch_controls_active(false)
	combo_label.visible = false
	_update_hud()
	print("[ROUND] ", n, " theme=", THEME_NAMES[_theme_round], " local=", _local_peer)
	_announce("ROUND %d  •  %s" % [n, THEME_NAMES[_theme_round]], Color(1.0, 0.92, 0.70), 0.9)
	_play_sfx("countdown", -6.0)
	await get_tree().create_timer(1.0).timeout
	if token != _round_token or _state != "game":
		return
	_announce("LUTE!", Color(1.0, 0.88, 0.25), 0.6)
	_play_sfx("confirm", -5.0)
	for id in _players.keys():
		var p = _players[id]
		if p.is_local:
			p.can_control = true
	_touch_controls_active(true)
	_round_active = true
	_update_hud()

func _touch_controls_active(v: bool):
	if touch_controls:
		touch_controls.set_active(v)
	if not v:
		var p = _players.get(_local_peer)
		if p != null and p.guarding:
			p.try_guard(false)

func _update_hud():
	var me = _players.get(_local_peer)
	var other_id = _other(_local_peer)
	var opp = _players.get(other_id)
	if me:
		var c = _player_color(_local_peer)
		local_bar.fill_color = c
		local_bar.set_values(me.hp, me.max_hp)
		local_energy.set_values(me.energy, 100.0)
		var me_def = CharData.get_char(_char_map.get(_local_peer, 0))
		local_name.text = "VOCÊ  •  " + str(me_def.name)
		local_name.add_theme_color_override("font_color", c)
		local_score.text = "%d / %d" % [_scores.get(_local_peer, 0), WIN_SCORE]
		var ready = me.energy >= 100.0 and _round_active and not me.dead
		super_hint.visible = ready
		super_hint.text = "SUPER PRONTO! TOQUE NO ÍCONE DOURADO" if _is_touch_device() else "SUPER PRONTO! PRESSIONE L"
		touch_controls.set_super_ready(me.energy >= 100.0)
	if opp:
		var oc = _player_color(other_id)
		opp_bar.fill_color = oc
		opp_bar.set_values(opp.hp, opp.max_hp)
		opp_energy.set_values(opp.energy, 100.0)
		opp_name.text = "RIVAL  •  " + str(CharData.get_char(_char_map.get(other_id, 0)).name)
		opp_name.add_theme_color_override("font_color", oc)
		opp_score.text = "%d / %d" % [_scores.get(other_id, 0), WIN_SCORE]

func _announce(text: String, color: Color, hold: float):
	announce_label.text = text
	announce_label.modulate = Color(color.r, color.g, color.b, 1.0)
	announce_label.visible = true
	announce_label.pivot_offset = announce_label.size * 0.5
	announce_label.scale = Vector2(0.55, 0.55)
	if _announce_tween and _announce_tween.is_valid():
		_announce_tween.kill()
	_announce_tween = create_tween()
	_announce_tween.tween_property(announce_label, "scale", Vector2(1.08, 1.08), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_announce_tween.tween_property(announce_label, "scale", Vector2(1.0, 1.0), 0.10)
	_announce_tween.tween_interval(hold)
	_announce_tween.tween_property(announce_label, "modulate:a", 0.0, 0.24)
	_announce_tween.tween_callback(func(): announce_label.visible = false)

func _show_combo(combo: int):
	if combo < 2:
		return
	combo_label.text = "COMBO x%d!" % combo
	combo_label.visible = true
	combo_label.pivot_offset = combo_label.size * 0.5
	combo_label.scale = Vector2(1.35, 1.35)
	if _combo_tween and _combo_tween.is_valid():
		_combo_tween.kill()
	_combo_tween = create_tween()
	_combo_tween.tween_property(combo_label, "scale", Vector2(1.0, 1.0), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_combo_display_timer = 2.4

# ---------------------------------------------------------------- COMBAT
const SKILL_KINDS := ["charge", "roar", "freeze", "teleport", "pierce", "blast", "quake"]

func _dist_to_opp(p: Fighter) -> float:
	var o = opponent(p)
	if o == null:
		return 0.0
	var to = o.global_position - p.global_position
	to.y = 0.0
	to.z = 0.0
	return absf(to.x)

func local_attack(peer_id: int, kind: String, yaw: float):
	if _offline:
		var p = _players.get(peer_id)
		if p != null:
			_ai_observe(kind, _dist_to_opp(p))
		_host_handle_attack(peer_id, kind, yaw)
		return
	if not _online:
		return
	if multiplayer.is_server():
		_host_handle_attack(peer_id, kind, yaw)
	else:
		rpc_id(1, "request_attack", kind, yaw)

func local_super(peer_id: int, yaw: float):
	if _offline:
		var p = _players.get(peer_id)
		if p != null:
			_ai_observe("super", _dist_to_opp(p))
		_host_handle_super(peer_id, yaw)
		return
	if not _online:
		return
	if multiplayer.is_server():
		_host_handle_super(peer_id, yaw)
	else:
		rpc_id(1, "request_super", yaw)

func local_skill(peer_id: int, yaw: float):
	if _offline:
		var p = _players.get(peer_id)
		if p != null:
			_ai_observe("skill", _dist_to_opp(p))
		_host_handle_skill(peer_id, yaw)
		return
	if not _online:
		return
	if multiplayer.is_server():
		_host_handle_skill(peer_id, yaw)
	else:
		rpc_id(1, "request_skill", yaw)

func local_guard(peer_id: int, on: bool):
	if _offline:
		if on:
			var p = _players.get(peer_id)
			if p != null:
				_ai_observe("guard", _dist_to_opp(p))
		rpc("set_guard", peer_id, on)
		return
	if not _online:
		return
	if multiplayer.is_server():
		rpc("set_guard", peer_id, on)
	else:
		rpc_id(1, "request_guard", on)

@rpc("any_peer", "call_remote", "reliable")
func request_attack(kind: String, yaw: float):
	if not multiplayer.is_server():
		return
	_host_handle_attack(multiplayer.get_remote_sender_id(), kind, yaw)

@rpc("any_peer", "call_remote", "reliable")
func request_super(yaw: float):
	if not multiplayer.is_server():
		return
	_host_handle_super(multiplayer.get_remote_sender_id(), yaw)

@rpc("any_peer", "call_remote", "reliable")
func request_skill(yaw: float):
	if not multiplayer.is_server():
		return
	_host_handle_skill(multiplayer.get_remote_sender_id(), yaw)

@rpc("any_peer", "call_remote", "reliable")
func request_guard(on: bool):
	if not multiplayer.is_server():
		return
	rpc("set_guard", multiplayer.get_remote_sender_id(), on)

@rpc("authority", "call_local", "reliable")
func set_guard(peer_id: int, on: bool):
	_guard_state[peer_id] = on
	var p = _players.get(peer_id)
	if p == null or p.dead:
		return
	if on:
		p.guarding = true
		p.attacking = false
		p.attack_timer = 0.0
		p.lunge_vel = Vector3.ZERO
		if p.anim and p.anim.has_animation("Blocking"):
			p._current_anim = "Blocking"
			p.anim.play("Blocking", 0.08, 1.4)
	else:
		p.guarding = false
		if p._current_anim == "Blocking":
			p._current_anim = ""
			p.play_loop("Idle")

func _host_handle_attack(peer_id: int, kind: String, yaw: float):
	if not _round_active or _match_over or _state != "game":
		return
	var info = ATTACKS.get(kind)
	if info == null:
		return
	var attacker = _players.get(peer_id)
	var victim_id = _other(peer_id)
	var victim = _players.get(victim_id)
	if attacker == null or victim == null or attacker.dead or victim.dead:
		return
	if attacker.freeze_timer > 0.0 or attacker.guard_stun > 0.0:
		return
	var now = Time.get_ticks_msec() / 1000.0
	if now < _next_attack.get(peer_id, 0.0):
		return
	# anti-spam: repeating the same light attack gets slower and weaker
	var st: Dictionary = _spam.get(peer_id, {"kind": "", "time": -10.0, "n": 0})
	if str(st.kind) == kind and now - float(st.time) < 1.4:
		st.n = int(st.n) + 1
	else:
		st.n = 0
	st.kind = kind
	st.time = now
	_spam[peer_id] = st
	var spam_n = int(st.n)
	var extra_cd = minf(0.075 * float(spam_n), 0.40)
	var dmg_mult = clampf(1.0 - 0.12 * float(spam_n), 0.55, 1.0)
	_next_attack[peer_id] = now + float(info.cooldown) + extra_cd
	attacker.rotation.y = yaw
	if kind == "ranged":
		rpc("play_ranged", peer_id, victim_id, yaw)
		var to0 = victim.global_position - attacker.global_position
		to0.y = 0.0
		to0.z = 0.0
		if to0.length() <= _weapon_reach(attacker.char_idx, "ranged"):
			_host_apply_hit(peer_id, victim_id, float(info.damage), float(info.knock), kind, yaw, dmg_mult)
		return
	rpc("play_action", peer_id, kind, yaw)
	# the hit lands on the contact frame of the weapon swing, after the lunge
	var contact_delay = 0.12 if kind == "punch" else 0.16
	await get_tree().create_timer(contact_delay).timeout
	if not _round_active or _match_over or _state != "game":
		return
	if not is_instance_valid(attacker) or not is_instance_valid(victim) or attacker.dead or victim.dead:
		return
	var to = victim.global_position - attacker.global_position
	to.y = 0.0
	to.z = 0.0
	var dist = absf(to.x)
	var fwd = Vector3(signf(sin(yaw)), 0.0, 0.0)
	var dot = (to.x * fwd.x) / maxf(dist, 0.001) if dist > 0.001 else 1.0
	var reach = _weapon_reach(attacker.char_idx, kind)
	if dist <= reach and dot >= -0.20:
		_host_apply_hit(peer_id, victim_id, float(info.damage), float(info.knock), kind, yaw, dmg_mult)
	else:
		_play_sfx("whoosh", -16.0, 0.9)

func _host_handle_super(peer_id: int, yaw: float):
	if not _round_active or _match_over or _state != "game":
		return
	var attacker = _players.get(peer_id)
	var victim_id = _other(peer_id)
	var victim = _players.get(victim_id)
	if attacker == null or victim == null or attacker.dead or victim.dead:
		return
	if attacker.freeze_timer > 0.0:
		return
	if attacker.energy < 100.0:
		return
	var now = Time.get_ticks_msec() / 1000.0
	if now < _next_attack.get(peer_id, 0.0):
		return
	var char_info = CharData.get_char(attacker.char_idx)
	_next_attack[peer_id] = now + 0.55
	attacker.rotation.y = yaw
	attacker.energy = 0.0
	rpc("play_super", peer_id, yaw)
	var to = victim.global_position - attacker.global_position
	var dist = Vector2(to.x, to.z).length()
	if dist <= float(char_info.range) * 1.12 + 0.4:
		_host_apply_hit(peer_id, victim_id, float(char_info.damage), float(char_info.knock), "super", yaw, 1.0, true)

func _host_handle_skill(peer_id: int, yaw: float):
	if not _round_active or _match_over or _state != "game":
		return
	var attacker = _players.get(peer_id)
	var victim_id = _other(peer_id)
	var victim = _players.get(victim_id)
	if attacker == null or victim == null or attacker.dead or victim.dead:
		return
	if attacker.freeze_timer > 0.0:
		return
	var sk: Dictionary = CharData.get_char(attacker.char_idx).skill
	var now = Time.get_ticks_msec() / 1000.0
	if now < _next_skill.get(peer_id, 0.0):
		return
	_next_skill[peer_id] = now + float(sk.cd) * 0.92
	attacker.skill_cd = float(sk.cd)
	attacker.rotation.y = yaw
	var to = victim.global_position - attacker.global_position
	to.y = 0.0
	to.z = 0.0
	var dist = absf(to.x)
	var dir_x = signf(to.x) if dist > 0.01 else signf(sin(yaw))
	var fwd = Vector3(signf(sin(yaw)), 0.0, 0.0)
	var ahead = (to.x * fwd.x) >= -0.25
	var kind: String = str(sk.type)
	var srange: float = float(sk.range)
	var hit := false
	var force_break := false
	match kind:
		"charge":
			rpc("play_skill", peer_id, yaw, attacker.global_position)
			# lunge forward until close to the opponent (or max distance)
			var step = clampf(dist - 1.5, 0.0, 3.6)
			var nx = clampf(attacker.global_position.x + fwd.x * step, -4.55, 4.55)
			attacker.global_position.x = nx
			attacker.lunge_vel = Vector3.ZERO
			rpc("net_snap", peer_id, attacker.global_position, yaw)
			await get_tree().create_timer(0.14).timeout
			if not _round_active or _match_over:
				return
			if not is_instance_valid(attacker) or not is_instance_valid(victim) or attacker.dead or victim.dead:
				return
			var dx = victim.global_position.x - attacker.global_position.x
			if absf(dx) <= srange and dx * fwd.x >= -0.25:
				hit = true
		"teleport":
			if dist <= srange and dist > 0.05:
				# appear behind the opponent and stab
				var behind_x = clampf(victim.global_position.x + dir_x * 1.25, -4.35, 4.35)
				var old_pos = attacker.global_position
				var new_yaw = atan2(victim.global_position.x - behind_x, 0.0)
				rpc("play_skill", peer_id, new_yaw, old_pos)
				attacker.global_position.x = behind_x
				attacker.rotation.y = new_yaw
				attacker.lunge_vel = Vector3.ZERO
				rpc("net_snap", peer_id, attacker.global_position, new_yaw)
				hit = true
			else:
				rpc("play_skill", peer_id, yaw, attacker.global_position)
		"quake", "roar":
			rpc("play_skill", peer_id, yaw, attacker.global_position)
			if dist <= srange:
				hit = true
				force_break = true
		"freeze", "pierce", "blast":
			rpc("play_skill", peer_id, yaw, attacker.global_position)
			if dist <= srange and ahead:
				hit = true
				force_break = kind == "blast"
		_:
			rpc("play_skill", peer_id, yaw, attacker.global_position)
			if dist <= srange and ahead:
				hit = true
	if hit:
		var cur_yaw = attacker.rotation.y
		_host_apply_hit(peer_id, victim_id, float(sk.damage), float(sk.knock), kind, cur_yaw, 1.0, force_break)
	else:
		_play_sfx("whoosh", -14.0, 0.8)

func _host_apply_hit(attacker_id: int, victim_id: int, base_dmg: float, knock: float, kind: String, yaw: float, dmg_mult := 1.0, force_break := false):
	var attacker = _players.get(attacker_id)
	var victim = _players.get(victim_id)
	if attacker == null or victim == null or victim.dead:
		return
	var now = Time.get_ticks_msec() / 1000.0
	var is_super = kind == "super"
	var blocked = victim.guarding and not victim.frozen() and not victim.dead
	var guard_break = false
	if blocked:
		if force_break or is_super:
			guard_break = true
		else:
			var gh: Array = _guard_hits.get(victim_id, [0, -10.0])
			if now - float(gh[1]) > 1.6:
				gh[0] = 0
			gh[0] = int(gh[0]) + 1
			gh[1] = now
			_guard_hits[victim_id] = gh
			if int(gh[0]) >= 3:
				guard_break = true
				gh[0] = 0
	if not blocked or guard_break:
		if now - _combo_time.get(attacker_id, -99.0) < 2.5:
			_combo[attacker_id] = int(_combo.get(attacker_id, 0)) + 1
		else:
			_combo[attacker_id] = 1
		_combo_time[attacker_id] = now
	else:
		_combo[attacker_id] = 0
	var combo = int(_combo.get(attacker_id, 0))
	var dmg = base_dmg * dmg_mult
	if blocked and not guard_break:
		dmg *= 0.15
		knock *= 0.30
	elif combo > 1:
		dmg *= 1.0 + 0.04 * float(mini(combo - 1, 3))
	var dir = victim.global_position - attacker.global_position
	dir.y = 0.0
	if dir.length() < 0.01:
		dir = Vector3(sin(yaw), 0.0, cos(yaw))
	dir = dir.normalized()
	rpc("apply_hit", attacker_id, victim_id, dmg, dir, knock, kind, combo, is_super, yaw, blocked and not guard_break, guard_break)
	print("[HIT] atk=", attacker_id, " vic=", victim_id, " kind=", kind, " dmg=", snappedf(dmg, 0.1), " combo=", combo, " mult=", snappedf(dmg_mult, 0.01), " blocked=", blocked, " break=", guard_break, " victim_hp=", victim.hp)
	if (not blocked or guard_break) and victim.hp <= 0.0:
		_host_round_over(attacker_id)

@rpc("authority", "call_local", "reliable")
func apply_hit(attacker_id: int, victim_id: int, dmg: float, dir: Vector3, knock: float, kind: String, combo: int, is_super: bool, yaw: float, blocked: bool, guard_break: bool):
	var attacker = _players.get(attacker_id)
	var victim = _players.get(victim_id)
	if attacker == null or victim == null or victim.dead:
		return
	var is_skill = kind in SKILL_KINDS
	var wkind := "steel"
	if attacker != null:
		wkind = str(CharData.get_char(attacker.char_idx).weapon_kind)
	if blocked:
		attacker.energy = minf(100.0, attacker.energy + 6.0)
		victim.energy = minf(100.0, victim.energy + 12.0)
		victim.on_block(dmg, dir, knock)
		var bp = victim.global_position + Vector3(-dir.x * 0.35, 0.95, 0.25)
		_spawn_burst(bp, Color(0.60, 0.84, 1.0), 12, 4.2, 0.085)
		_spawn_guard_ring(bp)
		_spawn_shockwave(victim.global_position + Vector3(0, 0.10, 0), Color(0.55, 0.80, 1.0), 1.2, 0.18)
		_flash_light(bp, Color(0.55, 0.80, 1.0), 1.8, 0.12)
		_play_sfx("click", -3.0, 0.72)
		_play_sfx("whoosh", -8.0, 0.62)
		if attacker_id == _local_peer:
			_haptic(12)
			_shake(0.12)
		if victim_id == _local_peer:
			_haptic(30)
			_flash_screen(Color(0.50, 0.72, 1.0, 0.16))
			_shake(0.32)
		print("[BLOCK] vic=", victim_id, " chip=", snappedf(dmg, 0.1))
		_update_hud()
		return
	attacker.energy = minf(100.0, attacker.energy + 14.0)
	victim.energy = minf(100.0, victim.energy + 8.0)
	if guard_break:
		victim.apply_stun(0.60)
		victim.guarding = false
	victim.on_hit(dmg, dir, knock, is_super, kind)
	if kind == "freeze":
		victim.apply_freeze(0.95)
		 
	if attacker_id == _local_peer:
		_haptic(60 if is_super else 26)
	if victim_id == _local_peer:
		_haptic(120 if is_super else 62)
	var big = is_super or kind in ["quake", "roar", "blast", "charge"]
	var hit_pos = victim.global_position + Vector3(0, 0.95, 0)
	var spark_col := Color(1.0, 0.86, 0.42)
	match kind:
		"freeze":
			spark_col = Color(0.55, 0.86, 1.0)
		"pierce", "teleport":
			spark_col = Color(0.95, 0.55, 1.0)
		"blast", "quake", "roar":
			spark_col = Color(1.0, 0.58, 0.28)
	_spawn_burst(hit_pos, spark_col, 34 if big else 16, 10.0 if big else 5.2, 0.15 if big else 0.09)
	_spawn_burst(hit_pos, Color(1.0, 0.97, 0.86), 14 if big else 7, 7.5 if big else 3.6, 0.07 if big else 0.05)
	_spawn_spark_lines(hit_pos, spark_col, 14 if big else 8, dir)
	_spawn_guard_ring(hit_pos)
	_spawn_shockwave(victim.global_position + Vector3(0, 0.12, 0), spark_col, 4.6 if is_super else 2.0, 0.46 if is_super else 0.24)
	_flash_light(hit_pos, spark_col.lerp(Color(1, 0.8, 0.4), 0.5), 5.5 if big else 2.6, 0.30 if big else 0.16)
	_spawn_damage_number(victim.global_position + Vector3(0, 1.70, 0), int(round(dmg)), is_super or big)
	if guard_break:
		_spawn_ring_text(victim.global_position + Vector3(0, 2.10, 0), "GUARDA QUEBRADA!", Color(1.0, 0.55, 0.35))
	if is_super:
		_play_sfx("heavy", 0.0, 0.85)
		_play_sfx("blast", -3.0, 0.78)
	elif kind == "kick":
		_play_sfx("kick", -1.0, randf_range(0.92, 1.08))
		_play_sfx("punch", -4.0, randf_range(0.90, 1.10))
	elif kind == "punch" or kind == "ranged":
		match wkind:
			"steel":
				_play_sfx("whoosh", -3.0, randf_range(1.4, 1.7))
				_play_sfx("punch", -7.0, randf_range(1.15, 1.30))
			"heavy":
				_play_sfx("heavy", -6.0, randf_range(1.0, 1.15))
				_play_sfx("punch", -3.0, randf_range(0.85, 1.0))
			"magic":
				_play_sfx("charge", -6.0, randf_range(1.3, 1.6))
				_play_sfx("blast", -9.0, randf_range(1.3, 1.5))
			_:
				_play_sfx("punch", -2.0, randf_range(0.92, 1.10))
		if kind == "punch" and combo >= 2:
			_play_sfx("punch_combo", -7.0, randf_range(0.95, 1.10))
	elif is_skill:
		match kind:
			"freeze":
				_play_sfx("charge", -4.0, 1.5)
				_play_sfx("click", -3.0, 0.6)
			"teleport":
				_play_sfx("whoosh", -2.0, 1.5)
				_play_sfx("punch", -2.0, 1.2)
			"pierce":
				_play_sfx("blast", -4.0, 1.5)
				_play_sfx("heavy", -5.0, 1.2)
			_:
				_play_sfx("blast", -3.0, 0.95)
				_play_sfx("heavy", -3.0, 0.9)
	if attacker_id == _local_peer:
		_show_combo(combo)
		_shake(0.30 if not big else 0.70)
	if victim_id == _local_peer:
		combo_label.visible = false
		_flash_screen(Color(1.0, 0.20, 0.22, 0.34 if not big else 0.58))
		_shake(0.52 if not big else 1.0)
	if is_super:
		_cam_zoom = -6.5
		_flash_screen(Color(1.0, 0.90, 0.55, 0.45))
		_shake(1.0)
	_update_hud()

@rpc("authority", "call_remote", "reliable")
func net_snap(peer_id: int, pos: Vector3, yaw: float):
	var p = _players.get(peer_id)
	if p == null or p.is_local:
		return
	p.global_position = Vector3(pos.x, GROUND_Y, 0.0)
	p.target_pos = p.global_position
	p.rotation.y = yaw
	p.target_yaw = yaw

@rpc("authority", "call_local", "reliable")
func play_action(peer_id: int, kind: String, yaw: float):
	var p = _players.get(peer_id)
	if p == null:
		return
	p.rotation.y = yaw
	p.play_action_anim(kind)
	_spawn_weapon_slash(p, yaw, kind)
	_play_sfx("whoosh", -15.0, randf_range(0.9, 1.1))

@rpc("authority", "call_local", "reliable")
func play_ranged(peer_id: int, victim_id: int, yaw: float):
	var p = _players.get(peer_id)
	if p == null:
		return
	p.rotation.y = yaw
	p.play_action_anim("ranged")
	var v = _players.get(victim_id)
	var wkind = str(CharData.get_char(p.char_idx).weapon_kind)
	var start = p.global_position + Vector3(signf(sin(yaw)) * 0.65, 0.95, 0.12)
	var target = v.global_position + Vector3(0, 0.92, 0) if v else p.global_position + Vector3(sin(yaw) * 6.0, 0.92, 0)
	var style := "bolt"
	match p.char_idx:
		3:
			style = "kunai"
		4:
			style = "blaster"
		_:
			if wkind == "magic":
				style = "magic"
			elif wkind == "heavy":
				style = "heavy"
	_spawn_projectile(start, target, p.color, style)
	_spawn_weapon_slash(p, yaw, "ranged")
	_play_sfx("blast", -8.0, randf_range(1.15, 1.35))

@rpc("authority", "call_local", "reliable")
func play_skill(peer_id: int, yaw: float, from_pos: Vector3):
	var p = _players.get(peer_id)
	if p == null:
		return
	var def: Dictionary = CharData.get_char(p.char_idx)
	var sk: Dictionary = def.skill
	p.skill_cd = float(sk.cd)
	if from_pos.distance_to(p.global_position) > 0.4:
		# teleport happened: show the trail of both ends
		_spawn_burst(from_pos + Vector3(0, 1.0, 0), Color(0.55, 0.35, 0.95), 20, 4.5, 0.10)
		_spawn_shockwave(from_pos + Vector3(0, 0.12, 0), Color(0.55, 0.35, 0.95), 2.2, 0.30)
	p.rotation.y = yaw
	p.play_action_anim("skill")
	var kind := str(sk.type)
	var fwd = Vector3(signf(sin(yaw)), 0.0, 0.0)
	var base = p.global_position
	var opp = opponent(p)
	var target = opp.global_position + Vector3(0, 0.92, 0) if opp else base + fwd * 4.0 + Vector3(0, 0.92, 0)
	match kind:
		"charge":
			_spawn_burst(base + Vector3(0, 0.4, 0), p.color, 14, 4.0, 0.09)
			_spawn_shockwave(base + Vector3(0, 0.12, 0), p.color, 2.0, 0.3)
			_play_sfx("dash", -3.0, 0.85)
			_play_sfx("heavy", -8.0, 1.1)
		"teleport":
			_spawn_burst(base + Vector3(0, 1.0, 0), Color(0.50, 0.30, 0.95), 22, 5.0, 0.11)
			_play_sfx("dash", -3.0, 1.4)
		"freeze":
			_spawn_projectile(base + Vector3(fwd.x * 0.65, 0.95, 0.12), target, Color(0.55, 0.86, 1.0), "ice")
			_play_sfx("charge", -5.0, 1.4)
		"pierce":
			_spawn_projectile(base + Vector3(fwd.x * 0.65, 0.95, 0.12), target, Color(0.95, 0.55, 1.0), "arrow")
			_play_sfx("blast", -5.0, 1.55)
		"blast":
			_spawn_projectile(base + Vector3(fwd.x * 0.65, 0.95, 0.12), target, Color(1.0, 0.58, 0.28), "fire")
			_play_sfx("blast", -3.0, 0.9)
			_play_sfx("charge", -5.0, 0.9)
		"quake":
			_spawn_shockwave(base + Vector3(0, 0.08, 0), p.color, float(sk.range) * 1.05, 0.42)
			_spawn_shockwave(base + Vector3(0, 0.10, 0), Color(1.0, 0.85, 0.55), float(sk.range) * 0.7, 0.30)
			_spawn_burst(base + Vector3(0, 0.2, 0), Color(1.0, 0.78, 0.44), 26, 6.0, 0.10)
			_play_sfx("heavy", -2.0, 0.8)
			_shake(0.55)
		"roar":
			_spawn_shockwave(base + Vector3(0, 0.10, 0), p.color, float(sk.range) * 1.05, 0.40)
			_spawn_burst(base + Vector3(0, 1.1, 0), Color(1.0, 0.72, 0.4), 26, 7.0, 0.11)
			_play_sfx("charge", -3.0, 0.75)
			_play_sfx("heavy", -5.0, 1.0)
			_shake(0.45)
		_:
			_spawn_burst(base + Vector3(fwd.x * 0.8, 1.2, 0), p.color, 12, 4.0, 0.08)
	_spawn_weapon_slash(p, yaw, "skill")
	_play_sfx("whoosh", -9.0, 0.85)

@rpc("authority", "call_local", "reliable")
func play_super(peer_id: int, yaw: float):
	var p = _players.get(peer_id)
	if p == null:
		return
	p.energy = 0.0
	p.rotation.y = yaw
	p.attacking = true
	p.attack_timer = 0.88
	p.play_action_anim("super")
	_super_cinematic(p)
	_update_hud()

func _host_round_over(winner_id: int):
	if _match_over or not multiplayer.is_server():
		return
	_round_active = false
	_scores[winner_id] = int(_scores.get(winner_id, 0)) + 1
	var over = int(_scores[winner_id]) >= WIN_SCORE
	_match_over = over
	var scores_copy = _scores.duplicate()
	print("[KO] winner=", winner_id, " scores=", scores_copy, " match_over=", over)
	if _offline:
		round_over(winner_id, scores_copy, over)
	else:
		rpc("round_over", winner_id, scores_copy, over)

@rpc("authority", "call_local", "reliable")
func round_over(winner_id: int, scores: Dictionary, match_over: bool):
	_end_super_cinematic(null)
	_round_active = false
	_match_over = match_over
	_haptic(150 if match_over else 110)
	_scores = scores.duplicate()
	if _offline:
		_ai_mem["rounds"] = int(_ai_mem.get("rounds", 0)) + 1
		if winner_id == _local_peer:
			_ai_mem["player_wins"] = int(_ai_mem.get("player_wins", 0)) + 1
		_save_ai_memory()
	for id in _players.keys():
		var p = _players[id]
		if p:
			p.can_control = false
	_touch_controls_active(false)
	var local_won = winner_id == _local_peer
	_update_hud()
	if match_over:
		if local_won:
			_add_xp(120)
		else:
			_add_xp(40)
		_announce("VITÓRIA!" if local_won else "DERROTA", Color(1.0, 0.88, 0.30) if local_won else Color(1.0, 0.35, 0.45), 1.2)
		_play_sfx("victory" if local_won else "gameover", -2.0)
		_play_sfx("cheer", -8.0)
		_shake(0.9)
		_cam_zoom = -7.5
		_show_gameover(local_won, _scores)
		print("[ROUND_OVER] match_over local=", _local_peer, " won=", local_won)
	else:
		_announce("K.O.!", Color(1.0, 0.85, 0.20), 1.1)
		_play_sfx("heavy", -1.0, 0.90)
		_play_sfx("fall", -4.0, 1.0)
		_play_sfx("cheer", -10.0)
		_shake(0.9)
		_cam_zoom = -6.5
		print("[ROUND_OVER] ko local=", _local_peer, " winner=", winner_id)
		var token = _round_token
		if _offline or multiplayer.is_server():
			await get_tree().create_timer(2.4).timeout
			if token != _round_token or _state != "game" or _match_over:
				return
			if _offline:
				reset_round(_round + 1)
			else:
				rpc("reset_round", _round + 1)

@rpc("authority", "call_local", "reliable")
func reset_round(round_num: int):
	if _state != "game":
		return
	_begin_round(round_num)

@rpc("any_peer", "call_remote", "reliable")
func request_rematch():
	if not multiplayer.is_server():
		return
	if _match_over:
		_host_rematch()

func _host_rematch():
	_match_over = false
	_scores = {1: 0, _client_id: 0}
	_round = 1
	_round_token += 1
	_char_selections.clear()
	if _offline:
		_state = "char_select"
		_show_char_select()
	elif _online:
		_state = "char_select"
		rpc("show_char_select")
	else:
		_begin_round(1)

@rpc("authority", "call_local", "reliable")
func reset_match():
	if _state != "game":
		return
	_match_over = false
	_scores = {1: 0, _client_id: 0}
	_round = 1
	_begin_round(1)

@rpc("any_peer", "call_remote", "unreliable_ordered")
func net_state(peer_id: int, pos: Vector3, yaw: float, anim_state: int):
	if peer_id != multiplayer.get_remote_sender_id():
		return
	var p = _players.get(peer_id)
	if p and not p.is_local:
		p.set_remote_state(pos, yaw, anim_state)

# ---------------------------------------------------------------- CHARACTER SELECT
func _build_char_select():
	char_select_layer = Control.new()
	_full_rect(char_select_layer)
	char_select_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	char_select_layer.visible = false
	ui_root.add_child(char_select_layer)

	var dim = ColorRect.new()
	_full_rect(dim)
	dim.color = Color(0.0, 0.0, 0.02, 0.78)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	char_select_layer.add_child(dim)

	var center = CenterContainer.new()
	_full_rect(center)
	char_select_layer.add_child(center)

	var panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.80, 1.0), 0.94))
	center.add_child(panel)

	var margin = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 22)
	panel.add_child(margin)

	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	margin.add_child(vbox)

	var title = _make_label("ESCOLHA SEU LUTADOR", 46, Color(0.55, 0.95, 1.0))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_constant_override("outline_size", 10)
	vbox.add_child(title)

	var hbox = GridContainer.new()
	hbox.columns = 3
	hbox.add_theme_constant_override("h_separation", 12)
	hbox.add_theme_constant_override("v_separation", 10)
	hbox.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vbox.add_child(hbox)

	char_buttons.clear()
	for i in CHARACTERS.size():
		var c = CHARACTERS[i]
		var b = Button.new()
		b.text = "%s\n%s  •  %s" % [c.name, c.weapon, c.skill.name]
		_style_button(b, c.color, 15)
		b.custom_minimum_size = Vector2(300, 78)
		if ResourceLoader.exists(c.icon):
			var tex = load(c.icon)
			if tex:
				b.icon = tex
				b.expand_icon = true
				b.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(_on_char_button_pressed.bind(i))
		char_buttons.append(b)
		hbox.add_child(b)

	char_info_label = _make_label("Toque em um lutador e confirme.", 22, Color(0.90, 0.93, 1.0))
	char_info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	char_info_label.custom_minimum_size = Vector2(1080, 0)
	vbox.add_child(char_info_label)

	char_wait_label = _make_label("", 20, Color(0.78, 0.86, 0.98))
	char_wait_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(char_wait_label)

	char_confirm_btn = Button.new()
	char_confirm_btn.text = "CONFIRMAR"
	_style_button(char_confirm_btn, Color(0.05, 0.85, 1.0), 30)
	char_confirm_btn.custom_minimum_size = Vector2(420, 74)
	char_confirm_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	char_confirm_btn.disabled = true
	char_confirm_btn.pressed.connect(_confirm_char_selection)
	vbox.add_child(char_confirm_btn)

func _show_char_select():
	_selected_char_idx = -1
	char_wait_label.text = ""
	if char_confirm_btn:
		char_confirm_btn.disabled = true
	for i in char_buttons.size():
		var b = char_buttons[i]
		var unlocked = _is_unlocked(i)
		b.disabled = not unlocked
		var ci = CHARACTERS[i]
		b.text = "%s\n%s  •  %s" % [ci.name, ci.weapon, ci.skill.name]
		if unlocked:
			b.modulate = Color(0.72, 0.72, 0.72, 1.0)
		else:
			b.modulate = Color(0.35, 0.35, 0.35, 0.6)
			b.text = ci.name + "\nBLOQUEADO\n" + str(ci.xp_cost) + " XP"
	if char_info_label:
		char_info_label.text = "Toque em um lutador e confirme. XP: %d" % _xp
	if char_select_layer:
		char_select_layer.visible = true
	menu_layer.visible = false
	status_layer.visible = false
	hud_layer.visible = false
	gameover_layer.visible = false

func _hide_char_select():
	if char_select_layer:
		char_select_layer.visible = false

func _on_char_button_pressed(idx: int):
	if _state != "char_select":
		return
	if not _is_unlocked(idx):
		_play_sfx("error")
		return
	_selected_char_idx = idx
	var c = CHARACTERS[idx % CHARACTERS.size()]
	if char_info_label:
		char_info_label.text = "%s  •  Arma: %s  •  Habilidade: %s  •  Super: %s" % [c.name, c.weapon, c.skill.name, c.super_name]
	if char_confirm_btn:
		char_confirm_btn.disabled = false
	for i in char_buttons.size():
		char_buttons[i].modulate = Color.WHITE if i == idx else Color(0.55, 0.55, 0.55, 1.0)
	_play_sfx("select", -16.0)

func _confirm_char_selection():
	if _state != "char_select" or _selected_char_idx < 0:
		return
	_play_sfx("confirm", -6.0)
	if char_confirm_btn:
		char_confirm_btn.disabled = true
	for b in char_buttons:
		b.disabled = true
	if char_wait_label:
		char_wait_label.text = "Aguardando oponente..."
	if _offline:
		_char_map = {1: _selected_char_idx, 2: randi() % CHARACTERS.size()}
		# ensure opponent unlocked
		var opp_idx = _char_map[2]
		if not _is_unlocked(opp_idx):
			opp_idx = 0
			_char_map[2] = opp_idx
		_scores = {1: 0, 2: 0}
		_round = 1
		_match_over = false
		_round_active = false
		_combo.clear()
		_combo_time.clear()
		_next_attack.clear()
		_local_peer = 1
		_client_id = 2
		_free_showcase()
		_hide_char_select()
		_show_game_ui()
		_spawn_players_offline()
		_begin_round(1)
		return
	if multiplayer.is_server():
		_char_selections[1] = _selected_char_idx
		_check_char_selections()
	else:
		rpc_id(1, "submit_char", _selected_char_idx)

func _check_char_selections():
	if not multiplayer.is_server():
		return
	if not _char_selections.has(1):
		return
	if not _char_selections.has(_client_id):
		return
	var hc = int(_char_selections[1])
	var cc = int(_char_selections[_client_id])
	_char_selections.clear()
	rpc("begin_match", hc, cc, _client_id)

@rpc("authority", "call_local", "reliable")
func show_char_select():
	_state = "char_select"
	_char_selections.clear()
	_show_char_select()

@rpc("any_peer", "call_remote", "reliable")
func submit_char(idx: int):
	if not multiplayer.is_server():
		return
	var sender = multiplayer.get_remote_sender_id()
	if sender == 0:
		sender = 1
	_char_selections[sender] = idx
	_check_char_selections()

# ---------------------------------------------------------------- VFX
func _soft_tex() -> GradientTexture2D:
	if _soft_tex_cache != null:
		return _soft_tex_cache
	var g = Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.28, 0.62, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.82), Color(1, 1, 1, 0.26), Color(1, 1, 1, 0)])
	var gt = GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 64
	gt.height = 64
	_soft_tex_cache = gt
	return gt

func _streak_tex() -> GradientTexture2D:
	var g = Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.25, 0.6, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.85), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
	var gt = GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_LINEAR
	gt.fill_from = Vector2(0.5, 0.0)
	gt.fill_to = Vector2(0.5, 1.0)
	gt.width = 16
	gt.height = 64
	return gt

func _spark_mesh(size: Vector2) -> QuadMesh:
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = Color(1, 1, 1, 1)
	mat.albedo_texture = _soft_tex()
	mat.disable_receive_shadows = true
	var q = QuadMesh.new()
	q.size = size
	q.material = mat
	return q

func _make_fade_ramp(a0 := 1.0) -> Gradient:
	var g = Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, a0), Color(1, 1, 1, a0 * 0.85), Color(1, 1, 1, 0)])
	return g

func _spawn_burst(pos: Vector3, color: Color, amount: int, speed: float, size: float):
	var p = CPUParticles3D.new()
	p.amount = amount
	p.lifetime = 0.55
	p.one_shot = true
	p.explosiveness = 0.93
	p.randomness = 0.4
	p.emitting = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.12
	p.direction = Vector3.UP
	p.spread = 180.0
	p.gravity = Vector3(0, -4.5, 0)
	p.initial_velocity_min = speed * 0.40
	p.initial_velocity_max = speed
	p.damping_min = speed * 0.6
	p.damping_max = speed * 1.1
	p.scale_amount_min = size * 0.45
	p.scale_amount_max = size
	p.scale_amount_curve = null
	p.color = color
	p.color_ramp = _make_fade_ramp(1.0)
	p.mesh = _spark_mesh(Vector2(0.10, 0.10))
	p.position = pos
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	p.emitting = true
	get_tree().create_timer(1.1).timeout.connect(p.queue_free)

func _spawn_spark_lines(pos: Vector3, color: Color, amount: int, dir: Vector3):
	# fast elongated embers shooting out of the impact (velocity aligned streaks)
	var p = CPUParticles3D.new()
	p.amount = amount
	p.lifetime = 0.32
	p.one_shot = true
	p.explosiveness = 0.96
	p.randomness = 0.25
	p.emitting = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.10
	p.direction = Vector3(dir.x * 0.7, 0.55, 0.35).normalized()
	p.spread = 70.0
	p.gravity = Vector3(0, -7.0, 0)
	p.initial_velocity_min = 5.0
	p.initial_velocity_max = 11.0
	p.damping_min = 6.0
	p.damping_max = 12.0
	p.scale_amount_min = 0.55
	p.scale_amount_max = 1.35
	p.color = color.lerp(Color(1, 0.96, 0.85), 0.35)
	p.color_ramp = _make_fade_ramp(1.0)
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = Color(1, 1, 1, 1)
	mat.albedo_texture = _streak_tex()
	mat.disable_receive_shadows = true
	var q = QuadMesh.new()
	q.size = Vector2(0.05, 0.42)
	q.material = mat
	p.mesh = q
	p.particle_flag_align_y = true
	p.position = pos
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	p.emitting = true
	get_tree().create_timer(0.9).timeout.connect(p.queue_free)

func _spawn_flash_sprite(pos: Vector3, color: Color, start_size: float, grow_to: float, dur: float):
	var mi = MeshInstance3D.new()
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_texture = _soft_tex()
	mat.albedo_color = Color(color.r, color.g, color.b, 0.95)
	mat.disable_receive_shadows = true
	var q = QuadMesh.new()
	q.size = Vector2(1, 1)
	mi.mesh = q
	mi.material_override = mat
	mi.position = pos
	mi.scale = Vector3.ONE * start_size
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var tw = create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3.ONE * grow_to, dur).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, dur).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(mi.queue_free)

func _spawn_guard_ring(pos: Vector3):
	_spawn_flash_sprite(pos, Color(0.62, 0.84, 1.0), 0.5, 1.9, 0.20)
	_spawn_shockwave(pos, Color(0.62, 0.84, 1.0), 1.1, 0.20)

func _spawn_ring_text(pos: Vector3, text: String, color: Color):
	var lbl = Label3D.new()
	lbl.text = text
	lbl.font = ui_font
	lbl.font_size = 54
	lbl.pixel_size = 0.0052
	lbl.modulate = color
	lbl.outline_size = 16
	lbl.outline_modulate = Color(0.08, 0.0, 0.03, 1.0)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.position = pos
	add_child(lbl)
	lbl.scale = Vector3.ONE * 1.3
	var t1 = create_tween()
	t1.tween_property(lbl, "scale", Vector3.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var t2 = create_tween()
	t2.set_parallel(true)
	t2.tween_property(lbl, "position:y", lbl.position.y + 0.7, 0.6).set_ease(Tween.EASE_OUT)
	t2.tween_property(lbl, "modulate:a", 0.0, 0.6).set_delay(0.25).set_ease(Tween.EASE_IN)
	t2.chain().tween_callback(lbl.queue_free)

func _spawn_shockwave(pos: Vector3, color: Color, max_radius: float, duration: float):
	var mi = MeshInstance3D.new()
	var tm = TorusMesh.new()
	tm.inner_radius = 0.78
	tm.outer_radius = 1.0
	tm.rings = 32
	tm.ring_segments = 8
	mi.mesh = tm
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = Color(color.r, color.g, color.b, 0.95)
	mi.material_override = mat
	mi.position = pos
	mi.scale = Vector3(0.2, 1.0, 0.2)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var tw = create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(max_radius, 1.0, max_radius), duration).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, duration).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(mi.queue_free)

func _spawn_super_vfx(pos: Vector3, color: Color):
	_spawn_shockwave(pos + Vector3(0, 0.12, 0), color, 5.6, 0.55)
	_spawn_shockwave(pos + Vector3(0, 0.14, 0), Color(1.0, 0.92, 0.45), 4.2, 0.38)
	_spawn_flash_sprite(pos + Vector3(0, 0.8, 0.2), color, 1.3, 5.2, 0.35)
	_spawn_burst(pos + Vector3(0, 0.9, 0), color, 48, 12.0, 0.16)
	_spawn_burst(pos + Vector3(0, 0.9, 0), Color(1.0, 0.95, 0.60), 26, 8.0, 0.12)
	_spawn_spark_lines(pos + Vector3(0, 0.9, 0), color, 18, Vector3(1, 0.6, 0.2))
	_flash_light(pos + Vector3(0, 1.6, 0), Color(1.0, 0.85, 0.40), 8.0, 0.5)

func spawn_dash_vfx(pos: Vector3, color: Color):
	_spawn_burst(pos + Vector3(0, 0.35, 0), color, 10, 2.8, 0.07)
	_spawn_flash_sprite(pos + Vector3(0, 0.7, 0.3), color, 0.6, 1.7, 0.22)

func spawn_slam_vfx(pos: Vector3, color: Color):
	_spawn_shockwave(pos + Vector3(0, 0.10, 0), color, 2.8, 0.34)
	_spawn_shockwave(pos + Vector3(0, 0.12, 0), Color(1.0, 0.9, 0.6), 1.8, 0.24)
	_spawn_burst(pos + Vector3(0, 0.12, 0), color, 18, 3.6, 0.08)
	_spawn_spark_lines(pos + Vector3(0, 0.15, 0), color, 10, Vector3(0.4, 1.0, 0.3))
	_play_sfx("heavy", -10.0, 1.35)
	_shake(0.28)
	_haptic(22)

func spawn_slash_vfx(pos: Vector3, yaw: float, color: Color, big: bool = false):
	var fwd = Vector3(signf(sin(yaw)), 0.0, 0.0)
	var center = pos + fwd * (0.9 if big else 0.72) + Vector3(0, 0.9, 0)
	var dir = -1.0 if sin(yaw) >= 0.0 else 1.0
	_spawn_slash_arc(center, color, 1.30 if big else 0.95, dir * (1.25 if big else 0.95), 0.30 if big else 0.22)
	_spawn_burst(center, color.lightened(0.5), 8 if big else 5, 3.4 if big else 2.2, 0.06)

func _spawn_weapon_slash(p: Fighter, yaw: float, kind: String):
	var is_big = kind == "kick" or kind == "super" or kind == "skill"
	var fwd = Vector3(signf(sin(yaw)), 0.0, 0.0)
	var center = p.global_position + fwd * (0.9 if is_big else 0.75) + Vector3(0, 0.9, 0)
	var dirr = -1.0 if sin(yaw) >= 0.0 else 1.0
	var col: Color = p.color
	var wk = str(CharData.get_char(p.char_idx).weapon_kind)
	var arc_scale = 1.45 if is_big else 1.05
	var rot = dirr * (1.30 if is_big else 0.95)
	if kind == "ranged":
		arc_scale = 0.7
	_spawn_slash_arc(center, col, arc_scale, rot, 0.28 if is_big else 0.22)
	if wk == "magic" and kind != "punch":
		_spawn_flash_sprite(p.global_position + fwd * 0.75 + Vector3(0, 0.95, 0.2), col.lightened(0.4), 0.5, 1.8, 0.25)
	_spawn_burst(center, col.lightened(0.5), 6, 2.6, 0.06)

func _build_arc_mesh(radius: float, width: float, span: float, segs: int = 20) -> ArrayMesh:
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in segs:
		var f0 = float(i) / float(segs)
		var f1 = float(i + 1) / float(segs)
		var a0 = -span * 0.5 + span * f0
		var a1 = -span * 0.5 + span * f1
		var w0 = width * sin(PI * f0)
		var w1 = width * sin(PI * f1)
		var d0 = Vector3(cos(a0), sin(a0), 0.0)
		var d1 = Vector3(cos(a1), sin(a1), 0.0)
		var in0 = d0 * (radius - w0)
		var out0 = d0 * (radius + w0)
		var in1 = d1 * (radius - w1)
		var out1 = d1 * (radius + w1)
		st.set_normal(Vector3(0, 0, 1))
		st.add_vertex(in0)
		st.add_vertex(out0)
		st.add_vertex(out1)
		st.add_vertex(in0)
		st.add_vertex(out1)
		st.add_vertex(in1)
	return st.commit()

func _spawn_slash_arc(center: Vector3, color: Color, size: float, rot_z: float, life: float):
	var mi = MeshInstance3D.new()
	mi.mesh = _build_arc_mesh(size * 1.15, size * 0.145, 1.9, 20)
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.disable_receive_shadows = true
	mat.albedo_color = Color(color.r, color.g, color.b, 0.95)
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 2.6
	mi.material_override = mat
	mi.position = center + Vector3(0, 0, 0.35)
	mi.rotation = Vector3(0, 0, rot_z)
	mi.scale = Vector3.ONE * 0.55
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var tw = create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3.ONE * 1.15, life).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tw.tween_property(mi, "rotation:z", rot_z + (0.75 if rot_z >= 0.0 else -0.75), life).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, life).set_ease(Tween.EASE_IN)
	tw.tween_property(mat, "emission_energy_multiplier", 0.0, life).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(mi.queue_free)

func _spawn_weapon_projectile(from: Vector3, to: Vector3, color: Color, style: String):
	# flying weapon projectile: a real 3D mesh (kunai / blaster bolt) that spins
	# while travelling, instead of a flat glowing square
	var root = Node3D.new()
	root.position = from
	add_child(root)
	# orient so the mesh's tip (pointing -Z) aims at the target
	if from.distance_to(to) > 0.01:
		root.look_at(to, Vector3.UP)
	var base_quat = root.quaternion

	# build the mesh
	var metal_col := color.lightened(0.2)
	if style == "kunai":
		var dark := StandardMaterial3D.new()
		dark.albedo_color = Color(0.08, 0.08, 0.12)
		dark.metallic = 0.5
		dark.roughness = 0.6
		var steel := StandardMaterial3D.new()
		steel.albedo_color = Color(0.86, 0.90, 1.0)
		steel.metallic = 0.9
		steel.roughness = 0.16
		steel.emission_enabled = true
		steel.emission = color
		steel.emission_energy_multiplier = 1.6
		# handle (along -Z, behind the tip)
		var handle = MeshInstance3D.new()
		var hc = CylinderMesh.new()
		hc.top_radius = 0.019
		hc.bottom_radius = 0.019
		hc.height = 0.16
		hc.radial_segments = 12
		handle.mesh = hc
		handle.material_override = dark
		handle.position = Vector3(0, 0, 0.10)
		handle.rotation_degrees = Vector3(90, 0, 0)
		handle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(handle)
		# tip cone pointing -Z
		var tip = MeshInstance3D.new()
		var tc = CylinderMesh.new()
		tc.top_radius = 0.0
		tc.bottom_radius = 0.06
		tc.height = 0.42
		tc.radial_segments = 10
		tip.mesh = tc
		tip.material_override = steel
		tip.position = Vector3(0, 0, -0.18)
		tip.rotation_degrees = Vector3(-90, 0, 0)
		tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(tip)
		# glow aura
		var aura = MeshInstance3D.new()
		var ac = CylinderMesh.new()
		ac.top_radius = 0.0
		ac.bottom_radius = 0.078
		ac.height = 0.47
		ac.radial_segments = 10
		aura.mesh = ac
		var am = StandardMaterial3D.new()
		am.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		am.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		am.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		am.cull_mode = BaseMaterial3D.CULL_DISABLED
		am.albedo_color = Color(color.r, color.g, color.b, 0.5)
		am.emission_enabled = true
		am.emission = color
		am.emission_energy_multiplier = 1.8
		aura.material_override = am
		aura.position = Vector3(0, 0, -0.18)
		aura.rotation_degrees = Vector3(-90, 0, 0)
		aura.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(aura)
	else: # blaster
		var dark := StandardMaterial3D.new()
		dark.albedo_color = Color(0.10, 0.11, 0.15)
		dark.metallic = 0.85
		dark.roughness = 0.32
		var glowm := StandardMaterial3D.new()
		glowm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glowm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glowm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		glowm.albedo_color = Color(color.r, color.g, color.b, 0.95)
		glowm.emission_enabled = true
		glowm.emission = color
		glowm.emission_energy_multiplier = 3.0
		var bolt = MeshInstance3D.new()
		var bc = CylinderMesh.new()
		bc.top_radius = 0.04
		bc.bottom_radius = 0.04
		bc.height = 0.7
		bc.radial_segments = 12
		bolt.mesh = bc
		bolt.material_override = glowm
		bolt.position = Vector3(0, 0, -0.35)
		bolt.rotation_degrees = Vector3(90, 0, 0)
		bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(bolt)
		var core = MeshInstance3D.new()
		var cc = CylinderMesh.new()
		cc.top_radius = 0.018
		cc.bottom_radius = 0.018
		cc.height = 0.72
		cc.radial_segments = 8
		core.mesh = cc
		var cmat = StandardMaterial3D.new()
		cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		cmat.albedo_color = Color(1, 1, 1, 1)
		cmat.emission_enabled = true
		cmat.emission = Color(1, 0.9, 0.7)
		cmat.emission_energy_multiplier = 4.0
		core.material_override = cmat
		core.position = Vector3(0, 0, -0.35)
		core.rotation_degrees = Vector3(90, 0, 0)
		core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(core)

	var glow = _add_omni(root, Vector3.ZERO, color, 2.2, 3.6)
	# trailing embers
	var trail_p = CPUParticles3D.new()
	trail_p.amount = 20
	trail_p.lifetime = 0.30
	trail_p.local_coords = false
	trail_p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	trail_p.emission_sphere_radius = 0.05
	trail_p.direction = Vector3(0, 0, 0)
	trail_p.spread = 180.0
	trail_p.gravity = Vector3(0, 0.6, 0)
	trail_p.initial_velocity_min = 0.1
	trail_p.initial_velocity_max = 0.6
	trail_p.scale_amount_min = 0.10
	trail_p.scale_amount_max = 0.26
	trail_p.color = color.lerp(Color(1, 0.9, 0.7), 0.3)
	trail_p.color_ramp = _make_fade_ramp(1.0)
	trail_p.mesh = _spark_mesh(Vector2(0.10, 0.10))
	trail_p.position = from
	trail_p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(trail_p)

	var dist = from.distance_to(to)
	var dur = clampf(dist / 22.0, 0.12, 0.30)
	var mid = (from + to) * 0.5 + Vector3(0, 0.25, 0)
	var spin_turns := 3.0 if style == "kunai" else 0.0
	var tw = create_tween()
	tw.tween_method(func(t: float):
		if not is_instance_valid(root):
			return
		var a = from.lerp(mid, t)
		var b = mid.lerp(to, t)
		var pos = a.lerp(b, t)
		root.position = pos
		trail_p.position = pos
		var ang = t * spin_turns * TAU
		root.quaternion = base_quat * Quaternion(Vector3(0, 0, 1), ang)
	, 0.0, 1.0, dur).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func():
		trail_p.emitting = false
		_spawn_burst(to, color, 14, 5.0, 0.10)
		_spawn_burst(to, Color(1, 0.95, 0.82), 8, 7.5, 0.08)
		_spawn_spark_lines(to, color, 10, Vector3(0.5, 0.6, 0.2))
		_spawn_flash_sprite(to, color, 0.4, 2.2, 0.22)
		_spawn_shockwave(to, color, 1.2, 0.26)
		_flash_light(to, color, 3.0, 0.20)
		if is_instance_valid(root):
			root.queue_free()
		if glow and is_instance_valid(glow):
			glow.queue_free()
	)
	get_tree().create_timer(dur + 0.8).timeout.connect(func():
		if is_instance_valid(root):
			root.queue_free()
		if is_instance_valid(trail_p):
			trail_p.queue_free()
	)

func _spawn_projectile(from: Vector3, to: Vector3, color: Color, style := "bolt"):
	if style == "kunai" or style == "blaster":
		_spawn_weapon_projectile(from, to, color, style)
		return
	var size := 0.42
	var core_col := color.lerp(Color(1, 1, 1), 0.55)
	match style:
		"fire":
			size = 0.62
			core_col = Color(1.0, 0.72, 0.36)
		"ice":
			size = 0.48
			core_col = Color(0.72, 0.92, 1.0)
		"arrow":
			size = 0.40
			core_col = color.lerp(Color(1, 1, 1), 0.6)
		"heavy":
			size = 0.56
			core_col = Color(1.0, 0.86, 0.55)
	# soft glowing orb (billboard sprite, never a square)
	var mi = MeshInstance3D.new()
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_texture = _soft_tex()
	mat.albedo_color = Color(core_col.r, core_col.g, core_col.b, 1.0)
	mat.disable_receive_shadows = true
	var q = QuadMesh.new()
	q.size = Vector2(1, 1)
	mi.mesh = q
	mi.material_override = mat
	mi.position = from
	mi.scale = Vector3.ONE * size
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var glow = _add_omni(mi, Vector3.ZERO, color, 1.8, 3.2)
	# trailing embers while flying
	var trail_p = CPUParticles3D.new()
	trail_p.amount = 18
	trail_p.lifetime = 0.30
	trail_p.local_coords = false
	trail_p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	trail_p.emission_sphere_radius = 0.05
	trail_p.direction = Vector3(0, 0, 0)
	trail_p.spread = 180.0
	trail_p.gravity = Vector3(0, 0.6, 0)
	trail_p.initial_velocity_min = 0.1
	trail_p.initial_velocity_max = 0.6
	trail_p.scale_amount_min = 0.10
	trail_p.scale_amount_max = 0.26
	trail_p.color = color.lerp(Color(1, 0.9, 0.7), 0.3)
	trail_p.color_ramp = _make_fade_ramp(1.0)
	trail_p.mesh = _spark_mesh(Vector2(0.10, 0.10))
	trail_p.position = from
	trail_p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(trail_p)
	var dist = from.distance_to(to)
	var dur = clampf(dist / 24.0, 0.10, 0.34)
	var mid = (from + to) * 0.5 + Vector3(0, 0.35 if style in ["fire", "ice", "bolt"] else 0.0, 0)
	var tw = create_tween()
	# simple ballistic-looking arc with 2 segments
	tw.tween_method(func(t: float):
		if not is_instance_valid(mi):
			return
		var a = from.lerp(mid, t)
		var b = mid.lerp(to, t)
		mi.position = a.lerp(b, t)
		trail_p.position = mi.position
	, 0.0, 1.0, dur).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func():
		trail_p.emitting = false
		_spawn_burst(to, color, 14, 5.0, 0.10)
		_spawn_burst(to, Color(1, 0.95, 0.82), 8, 7.5, 0.08)
		_spawn_spark_lines(to, color, 10, Vector3(0.5, 0.6, 0.2))
		_spawn_flash_sprite(to, color, 0.4, 2.2, 0.22)
		_spawn_shockwave(to, color, 1.5 if style in ["fire", "heavy"] else 1.0, 0.26)
		_flash_light(to, color, 3.0, 0.20)
		if is_instance_valid(mi):
			mi.queue_free()
		if glow and is_instance_valid(glow):
			glow.queue_free()
	)
	get_tree().create_timer(dur + 0.8).timeout.connect(func():
		if is_instance_valid(mi):
			mi.queue_free()
		if is_instance_valid(trail_p):
			trail_p.queue_free()
	)

func _spawn_damage_number(pos: Vector3, amount: int, is_super: bool):
	var lbl = Label3D.new()
	lbl.text = str(amount)
	lbl.font = ui_font
	lbl.font_size = 96 if is_super else 72
	lbl.pixel_size = 0.0055
	lbl.modulate = Color(1.0, 0.55, 0.15) if is_super else Color(1.0, 0.93, 0.35)
	lbl.outline_size = 18
	lbl.outline_modulate = Color(0.08, 0.0, 0.03, 1.0)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.position = pos + Vector3(randf_range(-0.25, 0.25), 0.0, randf_range(-0.2, 0.2))
	add_child(lbl)
	lbl.scale = Vector3.ONE * 1.3
	var t1 = create_tween()
	t1.tween_property(lbl, "scale", Vector3.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var t2 = create_tween()
	t2.set_parallel(true)
	t2.tween_property(lbl, "position:y", lbl.position.y + 1.2, 0.7).set_ease(Tween.EASE_OUT)
	t2.tween_property(lbl, "modulate:a", 0.0, 0.7).set_ease(Tween.EASE_IN)
	t2.chain().tween_callback(lbl.queue_free)

func _flash_light(pos: Vector3, color: Color, energy: float, duration: float):
	var l = OmniLight3D.new()
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = 7.5
	add_child(l)
	var tw = create_tween()
	tw.tween_property(l, "light_energy", 0.0, duration)
	tw.tween_callback(l.queue_free)

func _flash_screen(color: Color):
	if _flash_tween and _flash_tween.is_valid():
		_flash_tween.kill()
	flash_rect.color = color
	_flash_tween = create_tween()
	_flash_tween.tween_property(flash_rect, "color:a", 0.0, 0.22)

func _shake(amount: float):
	_cam_shake = maxf(_cam_shake, amount)

# ---------------------------------------------------------------- DEMO SHOT
func _start_demo():
	_online = false
	_offline = true
	_local_peer = 1
	_client_id = 2
	_char_map = {1: int(_demo_chars[0]), 2: int(_demo_chars[1])}
	print("[DEMO] chars=", _char_map)
	_scores = {1: 1, 2: 0}
	_round = 2
	_match_over = false
	_free_showcase()
	_show_game_ui()
	_spawn_players()
	_begin_round(2)
	await get_tree().create_timer(1.35).timeout
	var p1 = _players.get(1)
	var p2 = _players.get(2)
	if p1:
		p1.hp = 74.0
		p1.energy = 100.0
		p1.can_control = true
	if p2:
		p2.hp = 38.0
		p2.energy = 45.0
	_update_hud()

func _demo_fx():
	var p2 = _players.get(2)
	if p2:
		_spawn_burst(p2.global_position + Vector3(0, 1.15, 0), Color(1.0, 0.88, 0.38), 18, 5.0, 0.10)
		_spawn_shockwave(p2.global_position + Vector3(0, 0.12, 0), Color(1.0, 0.82, 0.40), 2.0, 0.3)
		_spawn_damage_number(p2.global_position + Vector3(0, 2.0, 0), 27, true)
		_flash_screen(Color(1.0, 0.85, 0.5, 0.18))
		_shake(0.25)
	_show_combo(3)

# ---------------------------------------------------------------- SUPER CINEMATIC / HAPTICS
func _haptic(ms: int):
	if not _haptic_ready:
		return
	Input.vibrate_handheld(ms)

func _weapon_reach(char_idx: int, kind: String) -> float:
	# reach comes from the fighter stats; longer weapons hit further
	var c = CharData.get_char(char_idx)
	var r := float(c.range)
	match kind:
		"punch":
			return r
		"kick":
			return r * 1.08
		"ranged":
			return r + 5.0
		"super":
			return r * 1.12 + 0.4
		"skill":
			return float(c.skill.range)
	return r

func _letterbox(on: bool):
	if letter_top == null:
		return
	var h = 60.0 if on else 0.0
	var tw = create_tween()
	tw.set_parallel(true)
	tw.tween_property(letter_top, "offset_bottom", h, 0.20).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(letter_bot, "offset_top", -h, 0.20).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func _show_super_title(text: String, color: Color):
	if super_title == null:
		return
	super_title.text = text.to_upper()
	super_sub.text = "SUPER  •  " + text.to_upper()
	super_title.add_theme_color_override("font_color", Color(1.0, 0.94, 0.68).lerp(Color(color.r, color.g, color.b), 0.20).lightened(0.12))
	super_title.visible = true
	super_sub.visible = true
	super_title.modulate.a = 1.0
	super_sub.modulate.a = 1.0
	super_title.pivot_offset = Vector2(super_title.size.x * 0.5, super_title.size.y * 0.5)
	super_title.scale = Vector2(1.5, 1.5)
	super_title.rotation = -0.05
	var tw = create_tween()
	tw.set_parallel(true)
	tw.tween_property(super_title, "scale", Vector2(1.0, 1.0), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(super_title, "rotation", 0.0, 0.22).set_ease(Tween.EASE_OUT)
	tw.chain().tween_interval(0.95)
	tw.chain().tween_property(super_title, "modulate:a", 0.0, 0.25)
	tw.parallel().tween_property(super_sub, "modulate:a", 0.0, 0.25)

func _end_super_cinematic(p):
	_super_token += 1
	Engine.time_scale = 1.0
	_speed_target = 0.0
	_letterbox(false)
	if super_title != null:
		super_title.visible = false
		super_sub.visible = false
	if sunset != null:
		sunset.set_super_dark(false)
	if p != null and is_instance_valid(p):
		p.set_shadow_form(false)
	for id in _players.keys():
		var f = _players[id]
		if is_instance_valid(f):
			f.set_shadow_form(false)

func _super_cinematic(p: Fighter):
	_super_token += 1
	var token = _super_token
	var char_info = CHARACTERS[p.char_idx % CHARACTERS.size()]
	var col: Color = p.color
	if p.peer_id == _local_peer:
		_haptic(45)
	if _speed_rect != null:
		_speed_rect.visible = true
		_speed_mat.set_shader_parameter("line_color", Color(1.0, 0.88, 0.58).lerp(Color(col.r, col.g, col.b), 0.35))
	_speed_target = 1.0
	_letterbox(true)
	_show_super_title(str(char_info.super_name), col)
	if sunset != null:
		sunset.set_super_dark(true)
	p.set_shadow_form(true)
	p.super_lock = true
	_spawn_super_vfx(p.global_position, col)
	_spawn_super_vfx(p.global_position + Vector3(0, 0.04, 0), Color(1.0, 0.92, 0.60))
	_play_sfx("charge", -2.0, 0.88)
	_play_sfx("whoosh", -6.0, 0.7)
	# dramatic slow motion
	Engine.time_scale = 0.28
	await get_tree().create_timer(0.50, true, false, true).timeout
	Engine.time_scale = 1.0
	if token != _super_token or not is_instance_valid(p):
		return
	var fwd = Vector3(signf(sin(p.rotation.y)), 0.0, 0.0)
	var center = p.global_position + fwd * 1.20 + Vector3(0, 1.15, 0)
	_cam_zoom = -7.0
	var angles := [-0.95, 0.80, -0.40, 1.10, 0.05, -0.65]
	for i in angles.size():
		if token != _super_token or not is_instance_valid(p):
			return
		_spawn_slash_arc(center + Vector3(randf_range(-0.3, 0.3), randf_range(-0.55, 0.5), 0.0), Color(1.0, 0.95, 0.72).lerp(col, 0.35), 1.75 + 0.25 * float(i % 2), float(angles[i]), 0.30)
		_spawn_burst(center + Vector3(randf_range(-0.4, 0.4), randf_range(-0.4, 0.4), 0.0), Color(1.0, 0.9, 0.62), 9, 7.5, 0.09)
		_flash_light(center, Color(1.0, 0.82, 0.48), 5.5, 0.16)
		_shake(0.32)
		_play_sfx("whoosh", -3.0, randf_range(1.15, 1.75))
		await get_tree().create_timer(0.072, true, false, true).timeout
	if token != _super_token:
		return
	_spawn_shockwave(p.global_position + Vector3(0, 0.14, 0), Color(1.0, 0.92, 0.58), 7.0, 0.45)
	_spawn_shockwave(p.global_position + Vector3(0, 0.16, 0), col, 5.2, 0.34)
	_spawn_burst(center, Color(1.0, 0.96, 0.72), 48, 13.0, 0.17)
	_flash_screen(Color(1.0, 0.93, 0.62, 0.58))
	_flash_light(center, Color(1.0, 0.9, 0.6), 9.0, 0.45)
	_shake(1.0)
	_cam_zoom = -8.0
	_haptic(95)
	_play_sfx("blast", -1.0, 0.95)
	_play_sfx("heavy", -2.0, 0.8)
	await get_tree().create_timer(0.55, true, false, true).timeout
	if token == _super_token:
		_end_super_cinematic(p)
