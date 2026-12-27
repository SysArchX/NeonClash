extends Node3D

const PORT := 47777
const DISCOVERY_PORT := 47778
const DISCOVERY_TAG := "NEONCLASH"
const GROUND_Y := 1.56
const ARENA_RADIUS := 3.05
const WIN_SCORE := 3
const DEBUG_UNLOCK_ALL := true
const CHAR_NAMES := ["SAMURAI", "ROBÔ", "ANDROIDE", "NINJA", "SOLDADO"]

const CHARACTERS := [
	{"name": "SAMURAI", "gender": "Homem", "weapon": "Katana", "super": "Corte Relâmpago", "damage": 26.0, "knock": 7.0, "range": 4.2, "color": Color(0.85, 0.78, 0.55), "xp_cost": 0, "icon": "res://assets/icons/sword.png"},
	{"name": "ROBÔ", "gender": "Robô", "weapon": "Punhos", "super": "Punho de Ferro", "damage": 22.0, "knock": 9.0, "range": 3.6, "color": Color(0.62, 0.68, 0.78), "xp_cost": 200, "icon": "res://assets/icons/fist.png"},
	{"name": "ANDROIDE", "gender": "Androide", "weapon": "Correntes", "super": "Pulso de Energia", "damage": 24.0, "knock": 6.0, "range": 4.6, "color": Color(0.30, 0.85, 0.95), "xp_cost": 400, "icon": "res://assets/icons/chain.png"},
	{"name": "NINJA", "gender": "Mulher", "weapon": "Kunai", "super": "Vendaval", "damage": 20.0, "knock": 11.0, "range": 4.0, "color": Color(0.95, 0.40, 0.60), "xp_cost": 600, "icon": "res://assets/icons/sword.png"},
	{"name": "SOLDADO", "gender": "Homem", "weapon": "Blaster", "super": "Tiro de Canhão", "damage": 28.0, "knock": 8.0, "range": 5.0, "color": Color(0.78, 0.62, 0.32), "xp_cost": 800, "icon": "res://assets/icons/blaster.png"},
]

var COLORS := {
	1: Color(0.08, 0.82, 1.0),
	2: Color(1.0, 0.18, 0.60),
}

const ATTACKS := {
	"punch": {"lock": 0.30, "cooldown": 0.08, "range": 2.05, "dot": 0.28, "damage": 6.0, "knock": 2.6},
	"kick": {"lock": 0.42, "cooldown": 0.14, "range": 2.45, "dot": 0.16, "damage": 10.0, "knock": 4.2},
	"ranged": {"lock": 0.40, "cooldown": 0.30, "range": 9.5, "dot": 0.10, "damage": 8.0, "knock": 3.4},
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
var _unlocked := [true, false, false, false, false]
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

var _sfx_streams := {}
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_idx := 0
var _music: AudioStreamPlayer
var _ambience: AudioStreamPlayer

var _cam_mode := "menu"
var _cam_shake := 0.0
var _cam_zoom := 0.0
var _menu_t := 0.0
var _combo_display_timer := 0.0
var _announce_tween: Tween
var _combo_tween: Tween
var _flash_tween: Tween

func _ready():
	randomize()
	ui_font = load("res://assets/font/RussoOne-Regular.ttf")
	_setup_audio()
	_build_environment()
	_build_arena()
	_build_camera()
	_build_ui()
	_connect_network()
	_load_xp()
	_show_menu()
	_handle_cmdline()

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
						pa.try_attack("kick")
					await get_tree().create_timer(0.10).timeout
				elif mode == "super":
					var ps = _players.get(1)
					if ps:
						ps.energy = 100.0
						ps.try_super()
					await get_tree().create_timer(0.12).timeout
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

	super_hint = _make_label("SUPER PRONTO! PRESSIONE L", 28, Color(1.0, 0.88, 0.25))
	super_hint.anchor_left = 0.5
	super_hint.anchor_right = 0.5
	super_hint.anchor_top = 1.0
	super_hint.anchor_bottom = 1.0
	super_hint.offset_left = -340.0
	super_hint.offset_right = 340.0
	super_hint.offset_top = -122.0
	super_hint.offset_bottom = -76.0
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

	flash_rect = ColorRect.new()
	_full_rect(flash_rect)
	flash_rect.color = Color(1, 1, 1, 0)
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.add_child(flash_rect)

# ---------------------------------------------------------------- SCREEN STATES
func _build_showcase():
	if showcase_root == null:
		showcase_root = Node3D.new()
		add_child(showcase_root)
	_free_showcase()
	var specs = [
		{"peer": 1, "char": 0, "pos": Vector3(-1.25, GROUND_Y, 0), "yaw": PI / 2.0, "color": COLORS[1]},
		{"peer": 2, "char": 2, "pos": Vector3(1.25, GROUND_Y, 0), "yaw": -PI / 2.0, "color": COLORS[2]},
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
func _process(delta):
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

	if combo_label.visible:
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
	if _cam_mode != "game" or _state != "game" or _players.is_empty():
		_menu_t += delta
		var sway = sin(_menu_t * 0.22) * 0.6
		var target = Vector3(sway, 2.8 + sin(_menu_t * 0.37) * 0.15, 9.2)
		camera.position = camera.position.lerp(target, 1.0 - exp(-2.0 * delta))
		camera.look_at(Vector3(0, 1.5, 0), Vector3.UP)
		camera.fov = lerp(camera.fov, 44.0, 1.0 - exp(-3.0 * delta))
		camera.h_offset = 0.0
		camera.v_offset = 0.0
		_cam_shake = 0.0
		return
	var p1 = _players.get(1)
	var p2 = _players.get(_client_id) if _online else _players.get(2)
	if p1 == null or p2 == null:
		return
	var mid = (p1.global_position + p2.global_position) * 0.5
	var target_pos = Vector3(mid.x, 2.5, 8.6)
	camera.position = camera.position.lerp(target_pos, 1.0 - exp(-5.0 * delta))
	camera.look_at(Vector3(mid.x, 1.5, 0), Vector3.UP)
	camera.fov = lerp(camera.fov, 42.0, 1.0 - exp(-5.0 * delta))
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
		return Vector3(-3.0, GROUND_Y, 0)
	return Vector3(3.0, GROUND_Y, 0)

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
	_ai_timer -= delta
	var to = me.global_position - ai.global_position
	to.y = 0.0
	to.z = 0.0
	var dist = absf(to.x)
	var dir = signf(to.x) if dist > 0.05 else 0.0
	# face opponent
	if dist > 0.05:
		ai.rotation.y = lerp_angle(ai.rotation.y, atan2(to.x, 0.0), 1.0 - exp(-9.0 * delta))
	# movement: keep a fighting distance, sometimes close in or step back
	var desired_x = ai.global_position.x
	if not ai.attacking and ai.dash_timer <= 0.05:
		if dist > 2.6:
			desired_x = ai.global_position.x + dir * 4.2 * delta
		elif dist < 1.25:
			desired_x = ai.global_position.x - dir * 3.0 * delta
		elif randf() < 0.02:
			_ai_strafe = -_ai_strafe if _ai_strafe != 0.0 else dir
		if _ai_strafe != 0.0 and dist < 2.6 and dist > 1.25:
			desired_x = ai.global_position.x + _ai_strafe * 2.0 * delta
	desired_x = clampf(desired_x, -4.4, 4.4)
	ai.target_pos = Vector3(desired_x, GROUND_Y, 0.0)
	# attack logic: good pressure, but with real cooldown (no spam)
	if _ai_timer <= 0.0 and not ai.attacking and ai.dash_timer <= 0.05:
		if dist <= 2.4:
			var r = randf()
			if r < 0.55:
				ai.try_attack_remote("kick" if randf() < 0.45 else "punch")
				_ai_timer = randf_range(0.75, 1.25)
			elif ai.energy >= 100.0 and r < 0.75:
				ai.try_super_remote()
				_ai_timer = randf_range(1.4, 2.0)
			else:
				_ai_timer = randf_range(0.35, 0.65)
		elif dist > 4.2 and dist <= 8.5 and randf() < 0.035:
			ai.try_attack_remote("ranged")
			_ai_timer = randf_range(1.0, 1.6)
		elif ai.energy >= 100.0 and dist <= 3.2 and randf() < 0.02:
			ai.try_super_remote()
			_ai_timer = randf_range(1.4, 2.0)
		else:
			_ai_timer = 0.15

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
	_round = n
	_round_token += 1
	var token = _round_token
	_round_active = false
	_match_over = false
	_combo.clear()
	_combo_time.clear()
	_next_attack.clear()
	_ai_timer = 0.0
	_ai_strafe = 0.0
	_hide_gameover()
	for id in _players.keys():
		var p = _players[id]
		p.reset(_spawn_pos(id), _spawn_yaw(id))
		p.can_control = false
	_touch_controls_active(false)
	combo_label.visible = false
	_update_hud()
	print("[ROUND] ", n, " local=", _local_peer)
	_announce("ROUND %d" % n, Color(1.0, 1.0, 1.0), 0.9)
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

func _update_hud():
	var me = _players.get(_local_peer)
	var other_id = _other(_local_peer)
	var opp = _players.get(other_id)
	if me:
		var c = _player_color(_local_peer)
		local_bar.fill_color = c
		local_bar.set_values(me.hp, 200.0)
		local_energy.set_values(me.energy, 100.0)
		local_name.text = "VOCÊ  •  " + CHARACTERS[_char_map.get(_local_peer, 0) % CHARACTERS.size()].name
		local_name.add_theme_color_override("font_color", c)
		local_score.text = "%d / %d" % [_scores.get(_local_peer, 0), WIN_SCORE]
		var ready = me.energy >= 100.0 and _round_active and not me.dead
		super_hint.visible = ready
		super_hint.text = "SUPER PRONTO! TOQUE NO ÍCONE DOURADO" if _is_touch_device() else "SUPER PRONTO! PRESSIONE L"
		touch_controls.set_super_ready(me.energy >= 100.0)
	if opp:
		var oc = _player_color(other_id)
		opp_bar.fill_color = oc
		opp_bar.set_values(opp.hp, 200.0)
		opp_energy.set_values(opp.energy, 100.0)
		opp_name.text = "RIVAL  •  " + CHARACTERS[_char_map.get(other_id, 0) % CHARACTERS.size()].name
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
func local_attack(peer_id: int, kind: String, yaw: float):
	if _offline:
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
		_host_handle_super(peer_id, yaw)
		return
	if not _online:
		return
	if multiplayer.is_server():
		_host_handle_super(peer_id, yaw)
	else:
		rpc_id(1, "request_super", yaw)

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
	var now = Time.get_ticks_msec() / 1000.0
	if now < _next_attack.get(peer_id, 0.0):
		return
	_next_attack[peer_id] = now + info.cooldown
	attacker.rotation.y = yaw
	if kind == "ranged":
		rpc("play_ranged", peer_id, victim_id, yaw)
	else:
		rpc("play_action", peer_id, kind, yaw)
	var to = victim.global_position - attacker.global_position
	to.y = 0.0
	to.z = 0.0
	var dist = absf(to.x)
	var fwd = Vector3(sin(yaw), 0.0, 0.0)
	var dot = to.normalized().dot(fwd) if dist > 0.001 else 1.0
	if dist <= info.range and dot >= info.dot:
		_host_apply_hit(peer_id, victim_id, info.damage, info.knock, kind, yaw)

func _host_handle_super(peer_id: int, yaw: float):
	if not _round_active or _match_over or _state != "game":
		return
	var attacker = _players.get(peer_id)
	var victim_id = _other(peer_id)
	var victim = _players.get(victim_id)
	if attacker == null or victim == null or attacker.dead or victim.dead:
		return
	if attacker.energy < 100.0:
		return
	var now = Time.get_ticks_msec() / 1000.0
	if now < _next_attack.get(peer_id, 0.0):
		return
	var char_info = CHARACTERS[attacker.char_idx % CHARACTERS.size()]
	_next_attack[peer_id] = now + 0.40
	attacker.rotation.y = yaw
	attacker.energy = 0.0
	rpc("play_super", peer_id, yaw)
	var to = victim.global_position - attacker.global_position
	var dist = Vector2(to.x, to.z).length()
	if dist <= float(char_info.range):
		_host_apply_hit(peer_id, victim_id, float(char_info.damage), float(char_info.knock), "super", yaw)

func _host_apply_hit(attacker_id: int, victim_id: int, base_dmg: float, knock: float, kind: String, yaw: float):
	var attacker = _players.get(attacker_id)
	var victim = _players.get(victim_id)
	if attacker == null or victim == null or victim.dead:
		return
	var now = Time.get_ticks_msec() / 1000.0
	if now - _combo_time.get(attacker_id, -99.0) < 2.5:
		_combo[attacker_id] = int(_combo.get(attacker_id, 0)) + 1
	else:
		_combo[attacker_id] = 1
	_combo_time[attacker_id] = now
	var combo = int(_combo[attacker_id])
	var dmg = base_dmg * (1.0 + 0.05 * float(mini(combo - 1, 3)))
	var dir = victim.global_position - attacker.global_position
	dir.y = 0.0
	if dir.length() < 0.01:
		dir = Vector3(sin(yaw), 0.0, cos(yaw))
	dir = dir.normalized()
	var is_super = kind == "super"
	rpc("apply_hit", attacker_id, victim_id, dmg, dir, knock, kind, combo, is_super, yaw)
	print("[HIT] atk=", attacker_id, " vic=", victim_id, " kind=", kind, " dmg=", snappedf(dmg, 0.1), " combo=", combo, " victim_hp=", victim.hp)
	if victim.hp <= 0.0:
		_host_round_over(attacker_id)

@rpc("authority", "call_local", "reliable")
func apply_hit(attacker_id: int, victim_id: int, dmg: float, dir: Vector3, knock: float, kind: String, combo: int, is_super: bool, _yaw: float):
	var attacker = _players.get(attacker_id)
	var victim = _players.get(victim_id)
	if attacker == null or victim == null or victim.dead:
		return
	attacker.energy = minf(100.0, attacker.energy + 14.0)
	victim.energy = minf(100.0, victim.energy + 8.0)
	victim.on_hit(dmg, dir, knock, is_super, kind)
	var hit_pos = victim.global_position + Vector3(0, 1.15, 0)
	_spawn_burst(hit_pos, Color(1.0, 0.88, 0.38), 30 if is_super else 12, 9.0 if is_super else 4.5, 0.14 if is_super else 0.085)
	_spawn_shockwave(victim.global_position + Vector3(0, 0.12, 0), Color(1.0, 0.82, 0.40), 4.2 if is_super else 1.7, 0.45 if is_super else 0.22)
	_flash_light(hit_pos, Color(1.0, 0.75, 0.30), 5.0 if is_super else 2.4, 0.28 if is_super else 0.16)
	_spawn_damage_number(victim.global_position + Vector3(0, 2.0, 0), int(round(dmg)), is_super)
	if kind == "super":
		_play_sfx("heavy", 0.0, 0.85)
		_play_sfx("punch", -2.0, 0.70)
	elif kind == "kick":
		_play_sfx("kick", -1.0, randf_range(0.92, 1.08))
		_play_sfx("punch", -4.0, randf_range(0.90, 1.10))
	else:
		var w = ""
		if attacker:
			w = CHARACTERS[attacker.char_idx % CHARACTERS.size()].weapon
		if w == "Katana" or w == "Kunai":
			_play_sfx("whoosh", -2.0, randf_range(1.4, 1.7))
		elif w == "Correntes":
			_play_sfx("whoosh", -3.0, randf_range(0.6, 0.8))
		elif w == "Blaster":
			_play_sfx("blast", -6.0, randf_range(1.1, 1.3))
		else:
			_play_sfx("punch", -2.0, randf_range(0.92, 1.10))
		if combo >= 2:
			_play_sfx("punch_combo", -6.0, randf_range(0.95, 1.10))
	if attacker_id == _local_peer:
		_show_combo(combo)
		_shake(0.28 if not is_super else 0.65)
	if victim_id == _local_peer:
		combo_label.visible = false
		_flash_screen(Color(1.0, 0.20, 0.22, 0.32 if not is_super else 0.55))
		_shake(0.50 if not is_super else 1.0)
	if is_super:
		_cam_zoom = -6.5
		_flash_screen(Color(1.0, 0.90, 0.55, 0.45))
		_shake(1.0)
	_update_hud()

@rpc("authority", "call_local", "reliable")
func play_action(peer_id: int, kind: String, yaw: float):
	var p = _players.get(peer_id)
	if p == null:
		return
	p.rotation.y = yaw
	p.play_action_anim(kind)
	spawn_slash_vfx(p.global_position, yaw, p.color, kind == "kick")
	if kind == "ranged":
		_play_sfx("whoosh", -8.0, randf_range(1.3, 1.6))
	else:
		_play_sfx("whoosh", -15.0, randf_range(0.9, 1.1))

@rpc("authority", "call_local", "reliable")
func play_ranged(peer_id: int, victim_id: int, yaw: float):
	var p = _players.get(peer_id)
	if p == null:
		return
	p.rotation.y = yaw
	p.play_action_anim("ranged")
	var v = _players.get(victim_id)
	var target = v.global_position + Vector3(0, 1.15, 0) if v else p.global_position + Vector3(sin(yaw) * 6.0, 1.15, 0)
	spawn_slash_vfx(p.global_position, yaw, p.color, false)
	_spawn_projectile(p.global_position + Vector3(0, 1.15, 0), target, p.color)
	_play_sfx("blast", -8.0, randf_range(1.15, 1.35))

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
	_spawn_super_vfx(p.global_position, p.color)
	spawn_slash_vfx(p.global_position, yaw, p.color, true)
	spawn_slash_vfx(p.global_position + Vector3(0, 0.22, 0), yaw, Color(1.0, 0.95, 0.65), true)
	_play_sfx("charge", -4.0, 1.0)
	_play_sfx("blast", -1.0, 1.0)
	_flash_screen(Color(1.0, 0.90, 0.60, 0.50))
	_shake(1.0)
	_cam_zoom = -7.0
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
	_round_active = false
	_match_over = match_over
	_scores = scores.duplicate()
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

	var hbox = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 12)
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(hbox)

	char_buttons.clear()
	for i in CHARACTERS.size():
		var c = CHARACTERS[i]
		var b = Button.new()
		b.text = c.name + "\n" + c.weapon + "\n" + c.super
		_style_button(b, c.color, 16)
		b.custom_minimum_size = Vector2(210, 150)
		if ResourceLoader.exists(c.icon):
			var tex = load(c.icon)
			if tex:
				b.icon = tex
				b.expand_icon = true
				b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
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
		if unlocked:
			b.modulate = Color(0.72, 0.72, 0.72, 1.0)
		else:
			b.modulate = Color(0.35, 0.35, 0.35, 0.6)
			b.text = CHARACTERS[i].name + "\nBLOQUEADO\n" + str(CHARACTERS[i].xp_cost) + " XP"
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
		char_info_label.text = "%s  •  %s  •  Arma: %s  •  Super: %s" % [c.name, c.gender, c.weapon, c.super]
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
func _spawn_burst(pos: Vector3, color: Color, amount: int, speed: float, size: float):
	var p = CPUParticles3D.new()
	p.amount = amount
	p.lifetime = 0.6
	p.one_shot = true
	p.explosiveness = 0.95
	p.emitting = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.16
	p.direction = Vector3.UP
	p.spread = 180.0
	p.gravity = Vector3(0, -5.0, 0)
	p.initial_velocity_min = speed * 0.45
	p.initial_velocity_max = speed
	p.scale_amount_min = size * 0.55
	p.scale_amount_max = size
	p.color = color
	var quad = QuadMesh.new()
	quad.size = Vector2(0.1, 0.1)
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.vertex_color_use_as_albedo = true
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = color
	mat.disable_receive_shadows = true
	quad.material = mat
	p.mesh = quad
	p.position = pos
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	p.emitting = true
	get_tree().create_timer(1.2).timeout.connect(p.queue_free)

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
	_spawn_burst(pos + Vector3(0, 1.1, 0), color, 42, 11.0, 0.16)
	_spawn_burst(pos + Vector3(0, 1.1, 0), Color(1.0, 0.95, 0.60), 24, 7.0, 0.12)
	_flash_light(pos + Vector3(0, 1.6, 0), Color(1.0, 0.85, 0.40), 8.0, 0.5)

func spawn_dash_vfx(pos: Vector3, color: Color):
	_spawn_burst(pos + Vector3(0, 0.35, 0), color, 8, 2.5, 0.06)

func spawn_slam_vfx(pos: Vector3, color: Color):
	_spawn_shockwave(pos + Vector3(0, 0.12, 0), color, 2.8, 0.32)
	_spawn_burst(pos + Vector3(0, 0.12, 0), color, 12, 3.2, 0.07)
	_play_sfx("heavy", -10.0, 1.35)
	_shake(0.28)

func spawn_slash_vfx(pos: Vector3, yaw: float, color: Color, big: bool = false):
	var mi = MeshInstance3D.new()
	var bm = BoxMesh.new()
	bm.size = Vector3(2.5 if big else 1.55, 0.16 if big else 0.07, 0.02)
	mi.mesh = bm
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = Color(color.r, color.g, color.b, 0.85)
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 2.4
	mi.material_override = mat
	var fwd = Vector3(sin(yaw), 0.0, cos(yaw))
	mi.position = pos + fwd * (1.25 if big else 0.95) + Vector3(0, 1.15, 0)
	mi.rotation = Vector3(0, 0, -0.95 if not big else -1.25)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var dur = 0.30 if big else 0.20
	var tw = create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "rotation:z", 0.55, dur).set_ease(Tween.EASE_OUT)
	tw.tween_property(mi, "scale", Vector3(1.25, 1.9, 1.0), dur).from(Vector3(0.35, 0.6, 1.0)).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, dur).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(mi.queue_free)

func _spawn_projectile(from: Vector3, to: Vector3, color: Color):
	var mi = MeshInstance3D.new()
	var sm = SphereMesh.new()
	sm.radius = 0.16
	sm.height = 0.32
	sm.radial_segments = 12
	sm.rings = 6
	mi.mesh = sm
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 4.0
	mi.material_override = mat
	mi.position = from
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var glow = _add_omni(mi, Vector3.ZERO, color, 1.6, 3.0)
	var dist = from.distance_to(to)
	var dur = clampf(dist / 26.0, 0.08, 0.30)
	var tw = create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "position", to, dur).set_ease(Tween.EASE_IN)
	tw.tween_property(mi, "scale", Vector3(1.6, 1.6, 1.6), dur).from(Vector3(1, 1, 1))
	tw.chain().tween_callback(func():
		_spawn_burst(to, color, 10, 4.0, 0.08)
		mi.queue_free()
		if glow and is_instance_valid(glow):
			glow.queue_free()
	)
	get_tree().create_timer(dur + 0.4).timeout.connect(func():
		if is_instance_valid(mi):
			mi.queue_free()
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
