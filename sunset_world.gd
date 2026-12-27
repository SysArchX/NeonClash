extends Node3D
class_name SunsetWorld

# Procedural sunset mountain arena inspired by Shadow Fight 3:
# layered ridges, glowing sun, wooden platform, torii gate, lanterns,
# waving banners, light shafts, embers, leaves and birds.

const SUN_DIR := Vector3(0.20, 0.24, -1.0)
const DECK_Y := 0.96

var world_env: WorldEnvironment
var env: Environment
var arena_root: Node3D
var sky_mat: ShaderMaterial
var sun: DirectionalLight3D
var fill_light: DirectionalLight3D
var _t := 0.0
var _shadow_target := 0.0
var _shadow_mix := 0.0
var _lantern_lights: Array[OmniLight3D] = []
var _lantern_mats: Array[StandardMaterial3D] = []
var _lantern_base: Array[float] = []
var _birds: Array[Dictionary] = []
var _shafts: Array[ShaderMaterial] = []
var _cloth_mats: Array[ShaderMaterial] = []

func build() -> void:
	arena_root = Node3D.new()
	arena_root.name = "SunsetArena"
	add_child(arena_root)
	_build_environment()
	_build_mountains()
	_build_ground()
	_build_stage()
	_build_rail_and_gate()
	_build_lanterns()
	_build_trees()
	_build_pagodas()
	_build_shafts()
	_build_particles()
	_build_birds()

# ------------------------------------------------------------------ env
func _build_environment() -> void:
	world_env = WorldEnvironment.new()
	env = Environment.new()
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = load("res://shaders/sunset_sky.gdshader")
	sky_mat.set_shader_parameter("sun_dir", SUN_DIR.normalized())
	var sky = Sky.new()
	sky.sky_material = sky_mat
	sky.process_mode = Sky.PROCESS_MODE_REALTIME
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.46, 0.34, 0.54)
	env.ambient_light_energy = 0.62
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.02
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.30
	env.glow_strength = 0.95
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.15
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = Color(0.95, 0.56, 0.38)
	env.fog_light_energy = 0.55
	env.fog_density = 0.0038
	env.fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	env.adjustment_contrast = 1.07
	env.adjustment_brightness = 1.0
	world_env.environment = env
	add_child(world_env)

	sun = DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.62, 0.36)
	sun.light_energy = 2.0
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 26.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.shadow_blur = 1.6
	sun.light_angular_distance = 1.2
	add_child(sun)
	sun.position = SUN_DIR.normalized() * 40.0
	sun.look_at(Vector3.ZERO, Vector3.UP)

	fill_light = DirectionalLight3D.new()
	fill_light.light_color = Color(0.50, 0.56, 0.95)
	fill_light.light_energy = 0.55
	fill_light.shadow_enabled = false
	add_child(fill_light)
	fill_light.rotation_degrees = Vector3(-32, 28, 0)

	# warm key light from the camera side so fighters stay readable against the sunset
	var key = DirectionalLight3D.new()
	key.light_color = Color(1.0, 0.80, 0.62)
	key.light_energy = 0.85
	key.shadow_enabled = false
	add_child(key)
	key.rotation_degrees = Vector3(-24, -18, 0)

	# warm stage spot from the camera side + cool rim from behind
	var spot = SpotLight3D.new()
	spot.light_color = Color(1.0, 0.74, 0.52)
	spot.light_energy = 2.4
	spot.spot_range = 17.0
	spot.spot_angle = 36.0
	spot.spot_attenuation = 1.2
	spot.shadow_enabled = false
	add_child(spot)
	spot.position = Vector3(3.2, 4.4, 5.6)
	spot.look_at(Vector3(0, 1.7, 0), Vector3.UP)
	var rim = OmniLight3D.new()
	rim.light_color = Color(0.45, 0.55, 1.0)
	rim.light_energy = 1.6
	rim.omni_range = 8.5
	add_child(rim)
	rim.position = Vector3(-2.5, 3.4, -3.6)

func set_super_dark(active: bool) -> void:
	_shadow_target = 1.0 if active else 0.0

# ------------------------------------------------------------------ helpers
func _std(col: Color, rough := 0.8, metal := 0.0, emission := Color(0, 0, 0), energy := 0.0) -> StandardMaterial3D:
	var m = StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if energy > 0.0:
		m.emission_enabled = true
		m.emission = emission
		m.emission_energy_multiplier = energy
	return m

func _unshaded_vc() -> StandardMaterial3D:
	var m = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

func _box(parent: Node, size: Vector3, pos: Vector3, mat: Material, rot := Vector3.ZERO, shadow := true) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	var bm = BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

func _cyl(parent: Node, r_top: float, r_bot: float, h: float, pos: Vector3, mat: Material, rot := Vector3.ZERO, segs := 12, shadow := true) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	var cm = CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bot
	cm.height = h
	cm.radial_segments = segs
	cm.rings = 2
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

func _sphere(parent: Node, r: float, pos: Vector3, mat: Material, scl := Vector3.ONE, segs := 14) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	var sm = SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = segs
	sm.rings = maxi(6, segs / 2)
	mi.mesh = sm
	mi.material_override = mat
	mi.position = pos
	mi.scale = scl
	parent.add_child(mi)
	return mi

# ------------------------------------------------------------------ mountains
func _build_mountains() -> void:
	# far -> near layers of ridges
	_add_ridge(-135.0, 12.0, 22.0, Color(0.54, 0.29, 0.43), Color(0.98, 0.60, 0.40), 1.1, 0.35)
	_add_ridge(-88.0, 8.0, 19.0, Color(0.38, 0.20, 0.40), Color(0.86, 0.46, 0.38), 1.7, 0.5)
	_add_ridge(-56.0, 5.0, 15.0, Color(0.25, 0.14, 0.34), Color(0.66, 0.33, 0.36), 2.9, 0.75)
	_add_ridge(-36.0, 2.8, 9.0, Color(0.13, 0.08, 0.22), Color(0.42, 0.20, 0.30), 4.1, 1.0)

func _add_ridge(z: float, base_h: float, var_h: float, col_top: Color, col_bot: Color, freq: float, jag: float) -> void:
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var xs: Array[float] = []
	var hs: Array[float] = []
	var step := 2.6
	var x := -190.0
	while x <= 190.0:
		var n1 = sin(x * 0.021 * freq + freq * 2.3)
		var n2 = sin(x * 0.058 * freq + freq * 5.1)
		var n3 = sin(x * 0.13 * freq + freq * 1.7)
		var ridge = 0.50 + 0.34 * n1 + 0.20 * n2 + 0.10 * n3
		ridge = clampf(ridge, 0.05, 1.2)
		ridge += jag * 0.07 * (1.0 - absf(sin(x * 0.37 + z))) * (0.4 + 0.6 * absf(n2))
		xs.append(x)
		hs.append(base_h + var_h * ridge)
		x += step
	var bottom := -6.0
	for i in xs.size() - 1:
		var x0: float = xs[i]
		var x1: float = xs[i + 1]
		var h0: float = hs[i]
		var h1: float = hs[i + 1]
		var c_b0 := col_bot
		var c_t0 := col_top.lerp(col_bot, clampf(1.0 - h0 / (base_h + var_h * 1.1), 0.0, 1.0) * 0.7)
		var c_t1 := col_top.lerp(col_bot, clampf(1.0 - h1 / (base_h + var_h * 1.1), 0.0, 1.0) * 0.7)
		# slight per-face variation for facets
		var shade := 0.94 + 0.06 * sin(i * 2.3 + z)
		c_t0 = Color(c_t0.r * shade, c_t0.g * shade, c_t0.b * shade)
		c_t1 = Color(c_t1.r * shade, c_t1.g * shade, c_t1.b * shade)
		# two triangles
		st.set_color(c_b0); st.add_vertex(Vector3(x0, bottom, z))
		st.set_color(c_b0); st.add_vertex(Vector3(x1, bottom, z))
		st.set_color(c_t1); st.add_vertex(Vector3(x1, h1, z))
		st.set_color(c_b0); st.add_vertex(Vector3(x0, bottom, z))
		st.set_color(c_t1); st.add_vertex(Vector3(x1, h1, z))
		st.set_color(c_t0); st.add_vertex(Vector3(x0, h0, z))
	var mi = MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _unshaded_vc()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arena_root.add_child(mi)
	# mist strip at the base of the ridge
	var mist_mat = StandardMaterial3D.new()
	mist_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mist_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mist_mat.albedo_color = Color(col_bot.r, col_bot.g * 0.95, col_bot.b, 0.30)
	mist_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mist_mat.disable_receive_shadows = true
	_box(arena_root, Vector3(380, 3.0, 0.05), Vector3(0, base_h * 0.30, z + 1.0), mist_mat, Vector3.ZERO, false)

func _build_ground() -> void:
	var gm = _std(Color(0.09, 0.055, 0.14), 0.95)
	var mi = MeshInstance3D.new()
	var pm = PlaneMesh.new()
	pm.size = Vector2(500, 500)
	mi.mesh = pm
	mi.material_override = gm
	mi.position = Vector3(0, -7.5, 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arena_root.add_child(mi)
	# rocky cliff mass under the deck
	var rock = _std(Color(0.15, 0.10, 0.19), 1.0)
	var rock2 = _std(Color(0.20, 0.13, 0.21), 1.0)
	_sphere(arena_root, 1.0, Vector3(0.0, -2.6, -0.6), rock, Vector3(9.5, 3.6, 5.2), 12)
	_sphere(arena_root, 1.0, Vector3(-6.2, -1.8, 0.6), rock2, Vector3(3.2, 2.6, 3.4), 10)
	_sphere(arena_root, 1.0, Vector3(6.4, -2.0, -0.8), rock, Vector3(3.6, 2.8, 3.8), 10)
	_sphere(arena_root, 1.0, Vector3(-10.5, -3.0, -4.0), rock2, Vector3(6.0, 4.6, 5.0), 10)
	_sphere(arena_root, 1.0, Vector3(11.0, -3.0, -6.0), rock, Vector3(6.5, 5.0, 5.5), 10)

# ------------------------------------------------------------------ stage
func _build_stage() -> void:
	var deck_root = Node3D.new()
	deck_root.name = "Deck"
	arena_root.add_child(deck_root)
	# planks run along X; 11 rows across z
	var rows := 11
	var row_depth := 0.68
	var z_start := -3.72
	var wood_cols := [Color(0.46, 0.28, 0.16), Color(0.40, 0.24, 0.13), Color(0.50, 0.31, 0.18), Color(0.36, 0.21, 0.12), Color(0.43, 0.26, 0.15)]
	for r in rows:
		var z = z_start + row_depth * (float(r) + 0.5)
		var c: Color = wood_cols[r % wood_cols.size()]
		c = c.darkened(randf_range(0.0, 0.12))
		var mat = _std(c, 0.72)
		mat.metallic = 0.05
		var mi = _box(deck_root, Vector3(13.8, 0.22, row_depth - 0.035), Vector3(randf_range(-0.03, 0.03), DECK_Y - 0.11 + randf_range(-0.006, 0.006), z), mat)
		mi.name = "Plank%d" % r
	# dark gaps under the planks
	_box(deck_root, Vector3(13.9, 0.16, 7.6), Vector3(0, DECK_Y - 0.20, 0), _std(Color(0.07, 0.045, 0.06), 0.95))
	# front and back apron beams
	var beam_mat = _std(Color(0.24, 0.14, 0.09), 0.7)
	_box(deck_root, Vector3(14.2, 0.42, 0.22), Vector3(0, DECK_Y - 0.30, 3.82), beam_mat)
	_box(deck_root, Vector3(14.2, 0.42, 0.22), Vector3(0, DECK_Y - 0.30, -3.82), beam_mat)
	# side beams
	_box(deck_root, Vector3(0.24, 0.42, 7.8), Vector3(-7.02, DECK_Y - 0.30, 0), beam_mat)
	_box(deck_root, Vector3(0.24, 0.42, 7.8), Vector3(7.02, DECK_Y - 0.30, 0), beam_mat)
	# support posts going down into the cliff
	var post_mat = _std(Color(0.17, 0.10, 0.07), 0.78)
	for px in [-6.6, -3.9, -1.3, 1.3, 3.9, 6.6]:
		_box(deck_root, Vector3(0.26, 2.6, 0.26), Vector3(px, DECK_Y - 1.55, 3.70), post_mat)
		_box(deck_root, Vector3(0.24, 2.2, 0.24), Vector3(px, DECK_Y - 1.35, -3.70), post_mat)
	# cross braces at the front
	for px in [-5.25, 0.0, 5.25]:
		_box(deck_root, Vector3(3.5, 0.18, 0.16), Vector3(px, DECK_Y - 1.15, 3.74), post_mat, Vector3(0, 0, 0.42))
		_box(deck_root, Vector3(3.5, 0.18, 0.16), Vector3(px, DECK_Y - 1.15, 3.74), post_mat, Vector3(0, 0, -0.42))

func _build_rail_and_gate() -> void:
	var rail_mat = _std(Color(0.30, 0.17, 0.10), 0.72)
	var rail_hi = _std(Color(0.40, 0.24, 0.14), 0.68)
	var z_rail := -3.62
	# back railing posts + rails
	var x := -6.3
	var i := 0
	while x <= 6.31:
		var ph := 1.12 if i % 2 == 0 else 0.96
		_box(arena_root, Vector3(0.15, ph, 0.15), Vector3(x, DECK_Y + ph * 0.5, z_rail), rail_mat)
		_cyl(arena_root, 0.0, 0.12, 0.16, Vector3(x, DECK_Y + ph + 0.08, z_rail), rail_hi, Vector3.ZERO, 4)
		x += 1.26
		i += 1
	_box(arena_root, Vector3(12.9, 0.10, 0.13), Vector3(0, DECK_Y + 0.92, z_rail), rail_hi)
	_box(arena_root, Vector3(12.9, 0.09, 0.11), Vector3(0, DECK_Y + 0.52, z_rail), rail_mat)
	# hanging red banners on the back rail
	var banner_x := [-5.0, -2.5, 2.5, 5.0]
	for bi in banner_x.size():
		var bx: float = banner_x[bi]
		var q = QuadMesh.new()
		q.size = Vector2(0.62, 1.05)
		q.subdivide_width = 6
		q.subdivide_depth = 12
		var cm = ShaderMaterial.new()
		cm.shader = load("res://shaders/cloth.gdshader")
		cm.set_shader_parameter("phase", float(bi) * 1.7)
		cm.set_shader_parameter("wave_amp", 0.09)
		_cloth_mats.append(cm)
		var mi = MeshInstance3D.new()
		mi.mesh = q
		mi.material_override = cm
		mi.position = Vector3(bx, DECK_Y + 0.90 - 0.5, z_rail + 0.10)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		arena_root.add_child(mi)
		# small golden emblem
		var em = _sphere(arena_root, 0.11, Vector3(bx, DECK_Y + 0.56, z_rail + 0.12), _std(Color(0.9, 0.7, 0.3), 0.4, 0.6, Color(1.0, 0.75, 0.30), 0.9), Vector3(1.0, 1.0, 0.12), 10)
		em.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# torii-style gate at the right back
	var gate = Node3D.new()
	gate.position = Vector3(4.9, 0.0, -4.6)
	arena_root.add_child(gate)
	var red_wood = _std(Color(0.48, 0.11, 0.09), 0.62)
	var red_dark = _std(Color(0.30, 0.07, 0.07), 0.66)
	var gold = _std(Color(0.85, 0.63, 0.22), 0.35, 0.7, Color(1.0, 0.70, 0.25), 0.5)
	for sx in [-1.05, 1.05]:
		_cyl(gate, 0.13, 0.17, 3.45, Vector3(sx, 2.35, 0), red_wood, Vector3.ZERO, 10)
		_cyl(gate, 0.24, 0.28, 0.22, Vector3(sx, 0.96, 0), red_dark, Vector3.ZERO, 10)
	_box(gate, Vector3(3.15, 0.20, 0.30), Vector3(0, 4.08, 0), red_dark)
	_box(gate, Vector3(2.85, 0.14, 0.22), Vector3(0, 3.86, 0), red_wood)
	_box(gate, Vector3(2.55, 0.16, 0.22), Vector3(0, 3.16, 0), red_wood)
	_box(gate, Vector3(0.34, 0.42, 0.10), Vector3(0, 3.52, 0.12), gold)
	# a banner on the left pole
	_cyl(arena_root, 0.06, 0.08, 3.9, Vector3(-6.2, 2.85, -4.3), red_dark, Vector3.ZERO, 8)
	_cyl(arena_root, 0.04, 0.04, 1.7, Vector3(-5.55, 4.55, -4.3), red_dark, Vector3(0, 0, PI * 0.5), 8)
	var fq = QuadMesh.new()
	fq.size = Vector2(0.9, 1.55)
	fq.subdivide_width = 8
	fq.subdivide_depth = 14
	var fm = ShaderMaterial.new()
	fm.shader = load("res://shaders/cloth.gdshader")
	fm.set_shader_parameter("phase", 0.9)
	fm.set_shader_parameter("wave_amp", 0.16)
	fm.set_shader_parameter("base_color", Color(0.52, 0.08, 0.14))
	_cloth_mats.append(fm)
	var fmi = MeshInstance3D.new()
	fmi.mesh = fq
	fmi.material_override = fm
	fmi.position = Vector3(-5.95, 3.70, -4.28)
	fmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arena_root.add_child(fmi)

func _build_lanterns() -> void:
	var post_mat = _std(Color(0.20, 0.12, 0.08), 0.8)
	var glow_mat = _std(Color(1.0, 0.72, 0.38), 0.4, 0.0, Color(1.0, 0.62, 0.28), 3.2)
	var spots := [
		Vector3(-6.1, 0.0, -3.25), Vector3(6.1, 0.0, -3.25),
		Vector3(-7.5, 0.0, 1.4), Vector3(7.5, 0.0, 1.4),
	]
	for i in spots.size():
		var p: Vector3 = spots[i]
		var root = Node3D.new()
		root.position = Vector3(p.x, 0, p.z)
		arena_root.add_child(root)
		_cyl(root, 0.11, 0.17, 1.55, Vector3(0, DECK_Y + 0.75, 0), post_mat, Vector3.ZERO, 8)
		# lantern body
		_box(root, Vector3(0.36, 0.44, 0.36), Vector3(0, DECK_Y + 1.74, 0), glow_mat, Vector3.ZERO, false)
		_box(root, Vector3(0.46, 0.07, 0.46), Vector3(0, DECK_Y + 1.99, 0), post_mat)
		_box(root, Vector3(0.44, 0.06, 0.44), Vector3(0, DECK_Y + 1.50, 0), post_mat)
		_cyl(root, 0.0, 0.36, 0.24, Vector3(0, DECK_Y + 2.14, 0), post_mat, Vector3.ZERO, 4)
		var l = OmniLight3D.new()
		l.position = Vector3(0, DECK_Y + 1.74, 0.15)
		l.light_color = Color(1.0, 0.60, 0.28)
		l.light_energy = 1.25
		l.omni_range = 5.2
		l.omni_attenuation = 1.6
		root.add_child(l)
		_lantern_lights.append(l)
		_lantern_mats.append(glow_mat)
		_lantern_base.append(1.25)

func _build_trees() -> void:
	_add_tree(Vector3(-9.8, -0.6, -4.6), 1.15, 11)
	_add_tree(Vector3(9.6, -0.4, -6.2), 1.25, 23)
	_add_tree(Vector3(-13.5, -1.4, -10.0), 1.4, 37)
	_add_tree(Vector3(13.6, -1.2, -11.5), 1.35, 51)
	_add_tree(Vector3(-6.4, -1.8, -9.5), 0.9, 67)
	_add_tree(Vector3(6.9, -2.0, -10.5), 0.95, 79)
	# low bushes near the deck edges
	var bush = _std(Color(0.10, 0.20, 0.13), 0.95)
	for bp in [Vector3(-7.9, 0.3, -2.0), Vector3(8.1, 0.2, -2.8), Vector3(-8.4, 0.1, 0.6), Vector3(8.6, 0.0, 0.2)]:
		_sphere(arena_root, 0.6, bp, bush, Vector3(1.4, 0.8, 1.1), 8)

func _add_tree(pos: Vector3, s: float, seed_v: int) -> void:
	var rng = RandomNumberGenerator.new()
	rng.seed = seed_v
	var root = Node3D.new()
	root.position = pos
	root.scale = Vector3.ONE * s
	arena_root.add_child(root)
	var trunk_mat = _std(Color(0.15, 0.09, 0.08), 0.95)
	var leaf_a = _std(Color(0.10, 0.22, 0.14), 0.95)
	var leaf_b = _std(Color(0.13, 0.27, 0.17), 0.95)
	var leaf_c = _std(Color(0.18, 0.30, 0.16), 0.95)
	_cyl(root, 0.22, 0.42, 3.0, Vector3(0, 1.5, 0), trunk_mat, Vector3.ZERO, 8)
	var tilt = rng.randf_range(-0.12, 0.12)
	_cyl(root, 0.10, 0.16, 1.6, Vector3(tilt * 2.0, 2.9, 0), trunk_mat, Vector3(0, 0, -tilt), 7)
	var mats = [leaf_a, leaf_b, leaf_c]
	var clusters := 6
	for i in clusters:
		var ang = TAU * float(i) / float(clusters) + rng.randf_range(-0.3, 0.3)
		var rad = rng.randf_range(0.5, 1.5)
		var cy = 3.3 + rng.randf_range(-0.3, 0.9)
		var p = Vector3(cos(ang) * rad + tilt * 2.0, cy, sin(ang) * rad * 0.8)
		var sc = rng.randf_range(0.75, 1.25)
		_sphere(root, 0.72 * sc, p, mats[i % 3], Vector3(1.15, 0.62, 1.05), 9)

func _build_pagodas() -> void:
	_add_pagoda(Vector3(11.2, 1.2, -19.0), 1.35)
	_add_pagoda(Vector3(-15.5, 0.0, -30.0), 1.0)

func _add_pagoda(pos: Vector3, s: float) -> void:
	var root = Node3D.new()
	root.position = pos
	root.scale = Vector3.ONE * s
	arena_root.add_child(root)
	var body = _std(Color(0.16, 0.11, 0.21), 0.9)
	var roof = _std(Color(0.10, 0.07, 0.15), 0.85)
	var glow = _std(Color(1.0, 0.72, 0.35), 0.4, 0.0, Color(1.0, 0.62, 0.26), 2.6)
	# rock hill under the pagoda
	_sphere(root, 1.0, Vector3(0, -1.2, 0), _std(Color(0.14, 0.09, 0.18), 1.0), Vector3(3.0, 3.2, 2.6), 10)
	var y := 0.6
	var w := 2.1
	for tier in 3:
		_box(root, Vector3(w, 1.05, w), Vector3(0, y + 0.52, 0), body)
		# warm windows
		for wx in [-w * 0.28, w * 0.28]:
			_box(root, Vector3(0.26, 0.36, 0.06), Vector3(wx, y + 0.58, w * 0.5 + 0.02), glow, Vector3.ZERO, false)
		_cyl(root, 0.10, w * 0.92, 0.62, Vector3(0, y + 1.36, 0), roof, Vector3(0, PI * 0.25, 0), 4)
		y += 1.32
		w *= 0.80
	_cyl(root, 0.03, 0.08, 1.5, Vector3(0, y + 0.55, 0), roof, Vector3.ZERO, 6)

func _build_shafts() -> void:
	var shaft_shader = load("res://shaders/light_shaft.gdshader")
	var specs := [
		{"pos": Vector3(3.6, 7.2, -11.0), "size": Vector2(9.0, 21.0), "rot": Vector3(0.0, 0.08, -0.62), "int": 0.30},
		{"pos": Vector3(5.6, 7.8, -13.5), "size": Vector2(11.0, 24.0), "rot": Vector3(0.0, -0.06, -0.52), "int": 0.24},
		{"pos": Vector3(1.2, 7.4, -9.0), "size": Vector2(7.0, 18.0), "rot": Vector3(0.0, 0.14, -0.72), "int": 0.20},
		{"pos": Vector3(-3.0, 8.0, -12.0), "size": Vector2(8.0, 20.0), "rot": Vector3(0.0, 0.20, -0.80), "int": 0.14},
	]
	for i in specs.size():
		var sp = specs[i]
		var q = QuadMesh.new()
		q.size = sp.size
		var mat = ShaderMaterial.new()
		mat.shader = shaft_shader
		mat.set_shader_parameter("intensity", sp.int)
		mat.set_shader_parameter("phase", float(i) * 2.1)
		_shafts.append(mat)
		var mi = MeshInstance3D.new()
		mi.mesh = q
		mi.material_override = mat
		mi.position = sp.pos
		mi.rotation = sp.rot
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		arena_root.add_child(mi)

func _build_particles() -> void:
	var ember_mat = StandardMaterial3D.new()
	ember_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ember_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	ember_mat.vertex_color_use_as_albedo = true
	ember_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ember_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	ember_mat.albedo_color = Color(1.0, 0.72, 0.35)
	ember_mat.disable_receive_shadows = true
	var q = QuadMesh.new()
	q.size = Vector2(0.085, 0.085)
	q.material = ember_mat
	var p = CPUParticles3D.new()
	p.amount = 80
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(9.0, 3.2, 5.0)
	p.position = Vector3(0, 3.2, -1.2)
	p.direction = Vector3(0.35, 1.0, 0.1)
	p.spread = 55.0
	p.gravity = Vector3(0.10, 0.22, 0.0)
	p.initial_velocity_min = 0.12
	p.initial_velocity_max = 0.55
	p.scale_amount_min = 0.35
	p.scale_amount_max = 1.6
	p.color = Color(1.0, 0.62, 0.28, 0.95)
	p.mesh = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arena_root.add_child(p)

	var leaf_mat = StandardMaterial3D.new()
	leaf_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	leaf_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	leaf_mat.vertex_color_use_as_albedo = true
	leaf_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	leaf_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	leaf_mat.albedo_color = Color(0.95, 0.45, 0.16)
	leaf_mat.disable_receive_shadows = true
	var lq = QuadMesh.new()
	lq.size = Vector2(0.11, 0.07)
	lq.material = leaf_mat
	var lp = CPUParticles3D.new()
	lp.amount = 26
	lp.lifetime = 10.0
	lp.preprocess = 10.0
	lp.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	lp.emission_box_extents = Vector3(11.0, 1.6, 5.0)
	lp.position = Vector3(1.0, 5.8, -2.0)
	lp.direction = Vector3(1.0, -0.4, 0.2)
	lp.spread = 60.0
	lp.gravity = Vector3(0.35, -0.32, 0.0)
	lp.initial_velocity_min = 0.25
	lp.initial_velocity_max = 0.75
	lp.tangential_accel_min = -0.5
	lp.tangential_accel_max = 0.9
	lp.angle_min = 0.0
	lp.angle_max = 360.0
	lp.angular_velocity_min = -120.0
	lp.angular_velocity_max = 120.0
	lp.scale_amount_min = 0.7
	lp.scale_amount_max = 1.7
	lp.color = Color(0.95, 0.48, 0.18, 0.9)
	lp.mesh = lq
	lp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arena_root.add_child(lp)

func _build_birds() -> void:
	var bird_mat = _std(Color(0.12, 0.08, 0.16), 1.0)
	bird_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var wing_a = QuadMesh.new()
	wing_a.size = Vector2(0.85, 0.16)
	var wa = MeshInstance3D.new()
	wa.mesh = wing_a
	wa.material_override = bird_mat
	wa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wa.position = Vector3(-0.42, 0.0, 0.0)
	var wb = MeshInstance3D.new()
	wb.mesh = wing_a
	wb.material_override = bird_mat
	wb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wb.position = Vector3(0.42, 0.0, 0.0)
	var bird = Node3D.new()
	bird.add_child(wa)
	bird.add_child(wb)
	bird.position = Vector3(randf_range(-26, 26), randf_range(13, 21), randf_range(-75, -42))
	bird.scale = Vector3.ONE * randf_range(1.4, 2.4)
	arena_root.add_child(bird)
	_birds.append({"node": bird, "left": wa, "right": wb, "speed": randf_range(0.6, 1.4), "phase": randf() * TAU, "toward": 1.0 if randf() < 0.5 else -1.0})

# ------------------------------------------------------------------ process
func _process(delta: float) -> void:
	var real_delta = delta / maxf(Engine.time_scale, 0.05)
	_t += real_delta
	_shadow_mix = move_toward(_shadow_mix, _shadow_target, real_delta * 3.0)
	if sky_mat:
		sky_mat.set_shader_parameter("shadow_mix", _shadow_mix)
	if sun:
		sun.light_energy = lerpf(2.0, 0.50, _shadow_mix)
	if env:
		env.ambient_light_energy = lerpf(0.62, 0.42, _shadow_mix)
		env.fog_density = lerpf(0.0038, 0.011, _shadow_mix)
		env.fog_light_color = Color(0.90, 0.52, 0.38).lerp(Color(0.24, 0.26, 0.55), _shadow_mix)
	for i in _lantern_lights.size():
		var l = _lantern_lights[i]
		if is_instance_valid(l):
			var f = 0.86 + 0.14 * sin(_t * 7.3 + float(i) * 2.1) * sin(_t * 3.1 + float(i))
			l.light_energy = _lantern_base[i] * f
	for b in _birds:
		var node: Node3D = b.node
		if not is_instance_valid(node):
			continue
		var dir: float = b.toward
		node.position.x += dir * float(b.speed) * delta
		if node.position.x > 34.0:
			node.position.x = -34.0
		elif node.position.x < -34.0:
			node.position.x = 34.0
		node.position.y += sin(_t * 0.5 + float(b.phase)) * 0.06 * delta
		var flap = sin(_t * 4.2 + float(b.phase)) * 0.38
		b.left.rotation.z = -flap
		b.right.rotation.z = flap
