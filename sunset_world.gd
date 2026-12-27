extends Node3D
class_name SunsetWorld

# Clean backdrop arena:
# - A single wide floor that runs from the far horizon to the bottom edge of
#   the screen (no stage ring, no deck, no near props).
# - Only the far scenery behind the fighters: layered mountains, sun/moon,
#   distant pagodas, pines, a far torii silhouette, sky lanterns, birds.
# - Four themes that rotate every round: sunset, winter, autumn, night.

const FLOOR_Y := 0.0
const SOFT_TEX_SIZE := 64

var world_env: WorldEnvironment
var env: Environment
var arena_root: Node3D
var sky_mat: ShaderMaterial
var ground_mat: ShaderMaterial
var sun: DirectionalLight3D
var fill_light: DirectionalLight3D
var key_light: DirectionalLight3D
var spot_light: SpotLight3D
var rim_light: OmniLight3D
var floor_mesh: MeshInstance3D
var theme_root: Node3D
var _shaft_root: Node3D
var _shafts: Array = []

var _t := 0.0
var _shadow_target := 0.0
var _shadow_mix := 0.0
var _theme_idx := 0
var _theme: Dictionary = {}
var _themes: Array = []
var _birds: Array[Dictionary] = []
var _sky_lanterns: Array[Dictionary] = []
var _soft_tex: GradientTexture2D
var _leaf_tex: GradientTexture2D

func build() -> void:
	arena_root = Node3D.new()
	arena_root.name = "SunsetArena"
	add_child(arena_root)
	_make_textures()
	_themes = _build_themes()
	_build_environment()
	_build_floor()
	_build_lights()
	_build_shafts()
	theme_root = Node3D.new()
	theme_root.name = "ThemeRoot"
	arena_root.add_child(theme_root)
	apply_theme(0)

# ------------------------------------------------------------------ textures
func _make_textures() -> void:
	var g = Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
	var gt = GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = SOFT_TEX_SIZE
	gt.height = SOFT_TEX_SIZE
	_soft_tex = gt

	var g2 = Gradient.new()
	g2.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	g2.colors = PackedColorArray([Color(1, 1, 1, 0.95), Color(1, 1, 1, 0.6), Color(1, 1, 1, 0)])
	var lt = GradientTexture2D.new()
	lt.gradient = g2
	lt.fill = GradientTexture2D.FILL_RADIAL
	lt.fill_from = Vector2(0.5, 0.5)
	lt.fill_to = Vector2(1.0, 0.5)
	lt.width = 32
	lt.height = 32
	_leaf_tex = lt

func soft_mat(col: Color, energy := 1.0, additive := true) -> StandardMaterial3D:
	var m = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	if additive:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = col
	m.albedo_texture = _soft_tex
	m.disable_receive_shadows = true
	return m

# ------------------------------------------------------------------ themes
func _build_themes() -> Array:
	var list: Array = []
	# 0 - ENTARDECER
	list.append({
		"name": "ENTARDECER",
		"sky": {"top": Color(0.09, 0.07, 0.27), "mid": Color(0.58, 0.21, 0.44), "horizon": Color(1.0, 0.56, 0.24), "low": Color(0.42, 0.18, 0.30), "sun": Color(1.0, 0.86, 0.58), "sun_dir": Vector3(0.20, 0.16, -1.0), "sun_size": 0.060, "cloud_dark": Color(0.20, 0.11, 0.30), "cloud_lit_a": Color(0.90, 0.42, 0.36), "cloud_lit_b": Color(1.0, 0.74, 0.48), "cloud_amount": 0.88, "stars": 0.0, "moon": 0.0, "cloud_speed": 0.004},
		"env": {"ambient": Color(0.50, 0.36, 0.54), "ambient_energy": 0.72, "fog": Color(0.95, 0.56, 0.36), "fog_energy": 0.55, "fog_density": 0.0048, "sun_color": Color(1.0, 0.62, 0.36), "sun_energy": 2.0, "fill_color": Color(0.50, 0.56, 0.95), "fill_energy": 0.55, "key_color": Color(1.0, 0.80, 0.62), "key_energy": 0.85, "spot_color": Color(1.0, 0.74, 0.52), "rim_color": Color(0.45, 0.55, 1.0), "exposure": 1.02, "glow": 0.30, "saturation": 1.12, "contrast": 1.07},
		"ground": {"base": Color(0.21, 0.13, 0.18), "mid": Color(0.42, 0.25, 0.24), "far": Color(0.95, 0.56, 0.32), "sun": Color(1.0, 0.74, 0.42), "line": Color(0.07, 0.04, 0.07), "pattern": 1.0, "glow": 1.0, "tile": 2.6, "sun_x": 1.3},
		"ridges": [
			[-140.0, 10.0, 26.0, 1.0, 0.30, Color(0.60, 0.33, 0.46), Color(1.0, 0.62, 0.40), 0.0],
			[-92.0, 7.5, 21.0, 1.6, 0.45, Color(0.42, 0.23, 0.42), Color(0.86, 0.46, 0.38), 0.0],
			[-58.0, 4.6, 15.0, 2.6, 0.70, Color(0.28, 0.15, 0.35), Color(0.64, 0.32, 0.34), 0.0],
			[-37.0, 2.4, 8.0, 3.8, 0.95, Color(0.15, 0.08, 0.22), Color(0.40, 0.19, 0.26), 0.0],
		],
		"mist": Color(0.95, 0.55, 0.38, 0.26),
		"props": {"far": Color(0.17, 0.10, 0.20), "roof": Color(0.10, 0.06, 0.14), "glow": Color(1.0, 0.68, 0.34), "tree": Color(0.075, 0.095, 0.095), "trunk": Color(0.11, 0.07, 0.07), "torii": Color(0.36, 0.09, 0.09), "torii_dark": Color(0.22, 0.06, 0.07), "gold": Color(0.85, 0.62, 0.24)},
		"particles": "embers", "birds": true, "lanterns": true, "snow_caps": 0.0,
		"shaft": Color(1.0, 0.74, 0.44, 0.26),
	})
	# 1 - INVERNO
	list.append({
		"name": "INVERNO",
		"sky": {"top": Color(0.12, 0.20, 0.42), "mid": Color(0.34, 0.48, 0.72), "horizon": Color(0.86, 0.88, 0.90), "low": Color(0.58, 0.68, 0.82), "sun": Color(0.96, 0.97, 1.0), "sun_dir": Vector3(0.42, 0.30, -1.0), "sun_size": 0.046, "cloud_dark": Color(0.42, 0.50, 0.64), "cloud_lit_a": Color(0.86, 0.90, 0.96), "cloud_lit_b": Color(0.98, 0.99, 1.0), "cloud_amount": 0.80, "stars": 0.0, "moon": 0.0, "cloud_speed": 0.003},
		"env": {"ambient": Color(0.52, 0.62, 0.82), "ambient_energy": 0.74, "fog": Color(0.80, 0.86, 0.94), "fog_energy": 0.55, "fog_density": 0.0058, "sun_color": Color(0.86, 0.90, 1.0), "sun_energy": 1.85, "fill_color": Color(0.58, 0.70, 1.0), "fill_energy": 0.55, "key_color": Color(0.92, 0.95, 1.0), "key_energy": 0.95, "spot_color": Color(0.90, 0.94, 1.0), "rim_color": Color(0.55, 0.68, 1.0), "exposure": 1.0, "glow": 0.24, "saturation": 0.95, "contrast": 1.05},
		"ground": {"base": Color(0.40, 0.49, 0.67), "mid": Color(0.54, 0.62, 0.79), "far": Color(0.74, 0.80, 0.90), "sun": Color(1.0, 0.97, 0.92), "line": Color(0.30, 0.38, 0.56), "pattern": 0.42, "glow": 0.32, "tile": 3.0, "sun_x": 2.4},
		"ridges": [
			[-140.0, 11.0, 28.0, 1.0, 0.30, Color(0.74, 0.82, 0.93), Color(0.44, 0.56, 0.78), 1.0],
			[-92.0, 8.0, 22.0, 1.6, 0.45, Color(0.62, 0.72, 0.88), Color(0.30, 0.42, 0.64), 1.0],
			[-58.0, 5.0, 16.0, 2.6, 0.70, Color(0.46, 0.58, 0.78), Color(0.22, 0.31, 0.52), 1.0],
			[-37.0, 2.6, 9.0, 3.8, 0.95, Color(0.28, 0.38, 0.56), Color(0.14, 0.20, 0.36), 0.85],
		],
		"mist": Color(0.86, 0.90, 0.97, 0.26),
		"props": {"far": Color(0.22, 0.27, 0.40), "roof": Color(0.16, 0.20, 0.32), "glow": Color(1.0, 0.78, 0.46), "tree": Color(0.09, 0.16, 0.21), "trunk": Color(0.18, 0.14, 0.14), "torii": Color(0.46, 0.14, 0.16), "torii_dark": Color(0.30, 0.10, 0.13), "gold": Color(0.82, 0.68, 0.38)},
		"particles": "snow", "birds": false, "lanterns": false, "snow_caps": 1.0,
		"shaft": Color(0.85, 0.90, 1.0, 0.14),
	})
	# 2 - OUTONO
	list.append({
		"name": "OUTONO",
		"sky": {"top": Color(0.26, 0.13, 0.20), "mid": Color(0.70, 0.32, 0.22), "horizon": Color(1.0, 0.68, 0.30), "low": Color(0.48, 0.21, 0.14), "sun": Color(1.0, 0.86, 0.52), "sun_dir": Vector3(-0.36, 0.20, -1.0), "sun_size": 0.062, "cloud_dark": Color(0.30, 0.14, 0.17), "cloud_lit_a": Color(0.92, 0.42, 0.20), "cloud_lit_b": Color(1.0, 0.74, 0.38), "cloud_amount": 0.90, "stars": 0.0, "moon": 0.0, "cloud_speed": 0.005},
		"env": {"ambient": Color(0.56, 0.40, 0.34), "ambient_energy": 0.76, "fog": Color(0.98, 0.66, 0.36), "fog_energy": 0.55, "fog_density": 0.0050, "sun_color": Color(1.0, 0.66, 0.32), "sun_energy": 2.05, "fill_color": Color(0.62, 0.52, 0.86), "fill_energy": 0.48, "key_color": Color(1.0, 0.82, 0.60), "key_energy": 0.86, "spot_color": Color(1.0, 0.76, 0.50), "rim_color": Color(0.62, 0.50, 1.0), "exposure": 1.02, "glow": 0.30, "saturation": 1.15, "contrast": 1.06},
		"ground": {"base": Color(0.24, 0.14, 0.10), "mid": Color(0.46, 0.25, 0.14), "far": Color(0.98, 0.64, 0.28), "sun": Color(1.0, 0.78, 0.42), "line": Color(0.10, 0.05, 0.03), "pattern": 0.60, "glow": 0.95, "tile": 2.3, "sun_x": -2.2},
		"ridges": [
			[-140.0, 10.0, 26.0, 1.0, 0.30, Color(0.74, 0.40, 0.28), Color(0.56, 0.28, 0.24), 0.0],
			[-92.0, 7.5, 21.0, 1.6, 0.45, Color(0.56, 0.28, 0.22), Color(0.44, 0.22, 0.20), 0.0],
			[-58.0, 4.6, 15.0, 2.6, 0.70, Color(0.36, 0.17, 0.15), Color(0.30, 0.14, 0.14), 0.0],
			[-37.0, 2.4, 8.0, 3.8, 0.95, Color(0.20, 0.09, 0.10), Color(0.16, 0.08, 0.09), 0.0],
		],
		"mist": Color(0.98, 0.66, 0.36, 0.28),
		"props": {"far": Color(0.22, 0.11, 0.09), "roof": Color(0.14, 0.07, 0.06), "glow": Color(1.0, 0.72, 0.36), "tree": Color(0.42, 0.17, 0.06), "trunk": Color(0.14, 0.08, 0.06), "torii": Color(0.50, 0.10, 0.08), "torii_dark": Color(0.30, 0.07, 0.06), "gold": Color(0.88, 0.66, 0.26)},
		"particles": "leaves", "birds": true, "lanterns": true, "snow_caps": 0.0,
		"shaft": Color(1.0, 0.72, 0.38, 0.26),
	})
	# 3 - NOITE
	list.append({
		"name": "NOITE",
		"sky": {"top": Color(0.015, 0.025, 0.09), "mid": Color(0.05, 0.08, 0.22), "horizon": Color(0.20, 0.24, 0.48), "low": Color(0.07, 0.08, 0.20), "sun": Color(0.80, 0.88, 1.0), "sun_dir": Vector3(0.28, 0.32, -1.0), "sun_size": 0.052, "cloud_dark": Color(0.07, 0.09, 0.20), "cloud_lit_a": Color(0.22, 0.28, 0.50), "cloud_lit_b": Color(0.52, 0.62, 0.90), "cloud_amount": 0.72, "stars": 1.0, "moon": 1.0, "cloud_speed": 0.003},
		"env": {"ambient": Color(0.32, 0.38, 0.70), "ambient_energy": 0.86, "fog": Color(0.24, 0.30, 0.56), "fog_energy": 0.55, "fog_density": 0.0056, "sun_color": Color(0.72, 0.82, 1.0), "sun_energy": 1.5, "fill_color": Color(0.34, 0.40, 0.92), "fill_energy": 0.50, "key_color": Color(0.72, 0.80, 1.0), "key_energy": 0.76, "spot_color": Color(0.78, 0.84, 1.0), "rim_color": Color(0.50, 0.55, 1.0), "exposure": 1.06, "glow": 0.36, "saturation": 1.05, "contrast": 1.07},
		"ground": {"base": Color(0.07, 0.09, 0.18), "mid": Color(0.14, 0.17, 0.30), "far": Color(0.24, 0.28, 0.52), "sun": Color(0.75, 0.84, 1.0), "line": Color(0.03, 0.04, 0.09), "pattern": 1.0, "glow": 1.15, "tile": 2.6, "sun_x": 1.9},
		"ridges": [
			[-140.0, 10.0, 26.0, 1.0, 0.30, Color(0.20, 0.25, 0.46), Color(0.14, 0.18, 0.36), 0.0],
			[-92.0, 7.5, 21.0, 1.6, 0.45, Color(0.14, 0.18, 0.36), Color(0.09, 0.12, 0.26), 0.0],
			[-58.0, 4.6, 15.0, 2.6, 0.70, Color(0.09, 0.11, 0.25), Color(0.06, 0.07, 0.17), 0.0],
			[-37.0, 2.4, 8.0, 3.8, 0.95, Color(0.05, 0.06, 0.14), Color(0.03, 0.04, 0.10), 0.0],
		],
		"mist": Color(0.24, 0.30, 0.58, 0.24),
		"props": {"far": Color(0.06, 0.07, 0.14), "roof": Color(0.04, 0.05, 0.10), "glow": Color(1.0, 0.74, 0.38), "tree": Color(0.03, 0.05, 0.08), "trunk": Color(0.03, 0.03, 0.05), "torii": Color(0.34, 0.08, 0.12), "torii_dark": Color(0.20, 0.05, 0.08), "gold": Color(0.80, 0.62, 0.28)},
		"particles": "fireflies", "birds": false, "lanterns": true, "snow_caps": 0.0,
		"shaft": Color(0.62, 0.70, 1.0, 0.16),
	})
	return list

func _build_environment() -> void:
	world_env = WorldEnvironment.new()
	env = Environment.new()
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = load("res://shaders/sunset_sky.gdshader")
	var sky = Sky.new()
	sky.sky_material = sky_mat
	sky.process_mode = Sky.PROCESS_MODE_REALTIME
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_strength = 0.95
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.10
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_brightness = 1.0
	world_env.environment = env
	add_child(world_env)

func _build_lights() -> void:
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 26.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.shadow_blur = 1.6
	sun.light_angular_distance = 1.2
	add_child(sun)

	fill_light = DirectionalLight3D.new()
	fill_light.shadow_enabled = false
	add_child(fill_light)
	fill_light.rotation_degrees = Vector3(-32, 28, 0)

	key_light = DirectionalLight3D.new()
	key_light.shadow_enabled = false
	add_child(key_light)
	key_light.rotation_degrees = Vector3(-24, -18, 0)

	spot_light = SpotLight3D.new()
	spot_light.spot_range = 17.0
	spot_light.spot_angle = 38.0
	spot_light.spot_attenuation = 1.2
	spot_light.shadow_enabled = false
	add_child(spot_light)
	spot_light.position = Vector3(3.2, 4.4, 5.6)
	spot_light.look_at(Vector3(0, 1.7, 0), Vector3.UP)

	rim_light = OmniLight3D.new()
	rim_light.light_energy = 1.6
	rim_light.omni_range = 8.5
	add_child(rim_light)
	rim_light.position = Vector3(-2.5, 3.4, -3.6)

func _build_floor() -> void:
	ground_mat = ShaderMaterial.new()
	ground_mat.shader = load("res://shaders/ground.gdshader")
	floor_mesh = MeshInstance3D.new()
	var pm = PlaneMesh.new()
	pm.size = Vector2(420, 140)
	floor_mesh.mesh = pm
	floor_mesh.material_override = ground_mat
	floor_mesh.position = Vector3(0, FLOOR_Y, -28.0)
	floor_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arena_root.add_child(floor_mesh)

func _build_shafts() -> void:
	_shaft_root = Node3D.new()
	_shaft_root.name = "Shafts"
	arena_root.add_child(_shaft_root)
	var shaft_shader = load("res://shaders/light_shaft.gdshader")
	var specs := [
		{"pos": Vector3(3.6, 6.6, -13.0), "size": Vector2(9.0, 19.0), "rot": Vector3(0.0, 0.08, -0.62), "int": 0.30},
		{"pos": Vector3(6.4, 7.0, -16.5), "size": Vector2(11.0, 22.0), "rot": Vector3(0.0, -0.06, -0.52), "int": 0.24},
		{"pos": Vector3(0.6, 6.8, -15.0), "size": Vector2(7.0, 17.0), "rot": Vector3(0.0, 0.14, -0.72), "int": 0.20},
		{"pos": Vector3(-4.0, 7.2, -17.0), "size": Vector2(8.0, 18.0), "rot": Vector3(0.0, 0.20, -0.80), "int": 0.14},
	]
	for i in specs.size():
		var sp = specs[i]
		var q = QuadMesh.new()
		q.size = sp.size
		var mat = ShaderMaterial.new()
		mat.shader = shaft_shader
		mat.set_shader_parameter("intensity", sp.int)
		mat.set_shader_parameter("phase", float(i) * 2.1)
		_shafts.append([mat, float(sp.int)])
		var mi = MeshInstance3D.new()
		mi.mesh = q
		mi.material_override = mat
		mi.position = sp.pos
		mi.rotation = sp.rot
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_shaft_root.add_child(mi)

# ------------------------------------------------------------------ theme apply
func apply_theme(idx: int) -> void:
	if _themes.is_empty():
		return
	_theme_idx = posmod(idx, _themes.size())
	_theme = _themes[_theme_idx]
	var sky: Dictionary = _theme.sky
	sky_mat.set_shader_parameter("top_color", sky.top)
	sky_mat.set_shader_parameter("mid_color", sky.mid)
	sky_mat.set_shader_parameter("horizon_color", sky.horizon)
	sky_mat.set_shader_parameter("low_color", sky.low)
	sky_mat.set_shader_parameter("sun_color", sky.sun)
	sky_mat.set_shader_parameter("sun_dir", sky.sun_dir.normalized())
	sky_mat.set_shader_parameter("sun_size", sky.sun_size)
	sky_mat.set_shader_parameter("cloud_dark", sky.cloud_dark)
	sky_mat.set_shader_parameter("cloud_lit_a", sky.cloud_lit_a)
	sky_mat.set_shader_parameter("cloud_lit_b", sky.cloud_lit_b)
	sky_mat.set_shader_parameter("cloud_amount", sky.cloud_amount)
	sky_mat.set_shader_parameter("cloud_speed", sky.cloud_speed)
	sky_mat.set_shader_parameter("star_amount", sky.stars)
	sky_mat.set_shader_parameter("moon_amount", sky.moon)

	var e: Dictionary = _theme.env
	env.ambient_light_color = e.ambient
	env.ambient_light_energy = e.ambient_energy
	env.fog_light_color = e.fog
	env.fog_light_energy = e.fog_energy
	env.fog_density = e.fog_density
	env.tonemap_exposure = e.exposure
	env.glow_intensity = e.glow
	env.adjustment_saturation = e.saturation
	env.adjustment_contrast = e.contrast

	sun.light_color = e.sun_color
	sun.light_energy = e.sun_energy
	sun.position = (sky.sun_dir as Vector3).normalized() * 40.0
	sun.look_at(Vector3.ZERO, Vector3.UP)
	fill_light.light_color = e.fill_color
	fill_light.light_energy = e.fill_energy
	key_light.light_color = e.key_color
	key_light.light_energy = e.key_energy
	spot_light.light_color = e.spot_color
	spot_light.light_energy = 2.4
	rim_light.light_color = e.rim_color
	rim_light.light_energy = 1.6

	var g: Dictionary = _theme.ground
	ground_mat.set_shader_parameter("base_color", g.base)
	ground_mat.set_shader_parameter("mid_color", g.mid)
	ground_mat.set_shader_parameter("far_color", g.far)
	ground_mat.set_shader_parameter("sun_color", g.sun)
	ground_mat.set_shader_parameter("line_color", g.line)
	ground_mat.set_shader_parameter("pattern", g.pattern)
	ground_mat.set_shader_parameter("glow", g.glow)
	ground_mat.set_shader_parameter("tile_size", g.tile)
	ground_mat.set_shader_parameter("sun_x", g.sun_x)
	ground_mat.set_shader_parameter("shadow_mix", 0.0)

	var sh: Color = _theme.shaft
	for entry in _shafts:
		var m: ShaderMaterial = entry[0]
		var base_int: float = entry[1]
		m.set_shader_parameter("shaft_color", Color(sh.r, sh.g, sh.b, 1.0))
		m.set_shader_parameter("intensity", base_int * (sh.a / 0.26))

	# rebuild far scenery for this theme
	_birds.clear()
	_sky_lanterns.clear()
	for ch in theme_root.get_children():
		ch.queue_free()
	_build_ridges()
	_build_far_props()
	_build_particles()
	if bool(_theme.birds):
		_build_birds()
	if bool(_theme.lanterns):
		_build_sky_lanterns()

func current_theme_name() -> String:
	return str(_theme.get("name", "ENTARDECER"))

func set_super_dark(active: bool) -> void:
	if active:
		_shadow_target = 1.0
	else:
		_shadow_target = 0.0

# ------------------------------------------------------------------ helpers
func _std(col: Color, rough := 0.85, metal := 0.0, emission := Color(0, 0, 0), energy := 0.0) -> StandardMaterial3D:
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

func _box(parent: Node, size: Vector3, pos: Vector3, mat: Material, rot := Vector3.ZERO, shadow := false) -> MeshInstance3D:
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

func _cyl(parent: Node, r_top: float, r_bot: float, h: float, pos: Vector3, mat: Material, rot := Vector3.ZERO, segs := 10) -> MeshInstance3D:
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
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

func _cone(parent: Node, r: float, h: float, pos: Vector3, mat: Material, segs := 8) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	var cm = CylinderMesh.new()
	cm.top_radius = 0.0
	cm.bottom_radius = r
	cm.height = h
	cm.radial_segments = segs
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

func _sphere(parent: Node, r: float, pos: Vector3, mat: Material, scl := Vector3.ONE, segs := 12) -> MeshInstance3D:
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
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

# ------------------------------------------------------------------ mountains
func _build_ridges() -> void:
	var ridges: Array = _theme.ridges
	var snow_caps: float = _theme.snow_caps
	var mist_col: Color = _theme.mist
	for r in ridges:
		_add_ridge(float(r[0]), float(r[1]), float(r[2]), float(r[3]), float(r[4]), r[5], r[6], float(r[7]), snow_caps, mist_col)

func _add_ridge(z: float, base_h: float, var_h: float, freq: float, jag: float, col_top: Color, col_bot: Color, snow: float, snow_caps: float, mist_col: Color) -> void:
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var xs: Array[float] = []
	var hs: Array[float] = []
	var step := 2.6
	var x := -200.0
	while x <= 200.0:
		var n1 = sin(x * 0.021 * freq + freq * 2.3)
		var n2 = sin(x * 0.058 * freq + freq * 5.1)
		var n3 = sin(x * 0.13 * freq + freq * 1.7)
		var ridge = 0.50 + 0.34 * n1 + 0.20 * n2 + 0.10 * n3
		ridge = clampf(ridge, 0.05, 1.2)
		ridge += jag * 0.07 * (1.0 - absf(sin(x * 0.37 + z))) * (0.4 + 0.6 * absf(n2))
		xs.append(x)
		hs.append(base_h + var_h * ridge)
		x += step
	var bottom := -8.0
	var snow_mix = clampf(maxf(snow, snow_caps * 0.9), 0.0, 1.0)
	var snow_col := Color(0.95, 0.97, 1.0).lerp(col_top.lightened(0.35), 0.25)
	for i in xs.size() - 1:
		var x0: float = xs[i]
		var x1: float = xs[i + 1]
		var h0: float = hs[i]
		var h1: float = hs[i + 1]
		var t0 = clampf(1.0 - h0 / (base_h + var_h * 1.1), 0.0, 1.0) * 0.7
		var t1 = clampf(1.0 - h1 / (base_h + var_h * 1.1), 0.0, 1.0) * 0.7
		var c_t0 := col_top.lerp(col_bot, t0)
		var c_t1 := col_top.lerp(col_bot, t1)
		# snow line near the ridge top
		if snow_mix > 0.01:
			var sl0 = smoothstep(base_h + var_h * 0.62, base_h + var_h * 0.92, h0)
			var sl1 = smoothstep(base_h + var_h * 0.62, base_h + var_h * 0.92, h1)
			c_t0 = c_t0.lerp(snow_col, sl0 * snow_mix)
			c_t1 = c_t1.lerp(snow_col, sl1 * snow_mix)
		var c_b0 := col_bot.lerp(snow_col, snow_mix * 0.35)
		var shade := 0.94 + 0.06 * sin(i * 2.3 + z)
		c_t0 = Color(c_t0.r * shade, c_t0.g * shade, c_t0.b * shade)
		c_t1 = Color(c_t1.r * shade, c_t1.g * shade, c_t1.b * shade)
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
	theme_root.add_child(mi)
	# mist strip at the base of the ridge
	var mist_mat = StandardMaterial3D.new()
	mist_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mist_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if _soft_tex != null:
		mist_mat.albedo_texture = _soft_tex
	mist_mat.albedo_color = mist_col
	mist_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mist_mat.disable_receive_shadows = true
	var mist = MeshInstance3D.new()
	var q = QuadMesh.new()
	q.size = Vector2(420, 6.0)
	mist.mesh = q
	mist.material_override = mist_mat
	mist.position = Vector3(0, base_h * 0.42 + 0.6, z + 1.0)
	mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	theme_root.add_child(mist)

# ------------------------------------------------------------------ far props
func _build_far_props() -> void:
	var p: Dictionary = _theme.props
	# distant pagodas on the hills
	_add_pagoda(Vector3(15.5, 1.6, -36.0), 1.5, p.far, p.roof, p.glow)
	_add_pagoda(Vector3(-19.0, 0.4, -48.0), 1.15, p.far, p.roof, p.glow)
	_add_pagoda(Vector3(-7.0, 2.6, -66.0), 1.7, p.far, p.roof, p.glow)
	# far torii silhouette on the right
	_add_torii(Vector3(9.5, 0.0, -27.0), 1.55, p.torii, p.torii_dark, p.gold)
	# far pine forest line
	var spec := [
		[-11.0, -25.0, 0.95, 11], [-15.5, -30.0, 1.10, 23], [-21.0, -35.0, 1.35, 37],
		[8.8, -26.0, 1.0, 51], [13.5, -31.0, 1.15, 67], [19.5, -36.0, 1.35, 79],
		[-27.0, -42.0, 1.55, 91], [26.0, -44.0, 1.6, 103], [-4.5, -32.0, 0.9, 113],
		[3.0, -38.0, 1.1, 127], [-3.0, -48.0, 1.5, 139], [6.0, -52.0, 1.55, 151],
	]
	for s in spec:
		_add_pine(Vector3(s[0], 0.0, s[1]), float(s[2]), int(s[3]), p.tree, p.trunk, float(_theme.snow_caps))

func _add_pagoda(pos: Vector3, s: float, body_col: Color, roof_col: Color, glow_col: Color) -> void:
	var root = Node3D.new()
	root.position = pos
	root.scale = Vector3.ONE * s
	theme_root.add_child(root)
	var body = _std(body_col, 0.9)
	var roof = _std(roof_col, 0.85)
	var glow = _std(glow_col, 0.4, 0.0, glow_col, 2.6)
	_sphere(root, 1.0, Vector3(0, -1.6, 0), _std(body_col.darkened(0.25), 1.0), Vector3(3.2, 3.4, 2.6), 10)
	var y := 0.6
	var w := 2.1
	for tier in 3:
		_box(root, Vector3(w, 1.05, w), Vector3(0, y + 0.52, 0), body)
		for wx in [-w * 0.28, w * 0.28]:
			_box(root, Vector3(0.26, 0.36, 0.06), Vector3(wx, y + 0.58, w * 0.5 + 0.02), glow)
		_cyl(root, 0.10, w * 0.92, 0.62, Vector3(0, y + 1.36, 0), roof, Vector3(0, PI * 0.25, 0), 4)
		y += 1.32
		w *= 0.80
	_cyl(root, 0.03, 0.08, 1.5, Vector3(0, y + 0.55, 0), roof, Vector3.ZERO, 6)

func _add_torii(pos: Vector3, s: float, col: Color, dark: Color, gold: Color) -> void:
	var gate = Node3D.new()
	gate.position = pos
	gate.scale = Vector3.ONE * s
	theme_root.add_child(gate)
	var red_wood = _std(col, 0.7)
	var red_dark = _std(dark, 0.72)
	var gold_m = _std(gold, 0.35, 0.7, gold, 0.8)
	for sx in [-1.05, 1.05]:
		_cyl(gate, 0.13, 0.17, 3.45, Vector3(sx, 2.35, 0), red_wood, Vector3.ZERO, 10)
		_cyl(gate, 0.24, 0.28, 0.22, Vector3(sx, 0.96, 0), red_dark, Vector3.ZERO, 10)
	_box(gate, Vector3(3.15, 0.20, 0.30), Vector3(0, 4.08, 0), red_dark)
	_box(gate, Vector3(2.85, 0.14, 0.22), Vector3(0, 3.86, 0), red_wood)
	_box(gate, Vector3(2.55, 0.16, 0.22), Vector3(0, 3.16, 0), red_wood)
	_box(gate, Vector3(0.34, 0.42, 0.10), Vector3(0, 3.52, 0.12), gold_m)

func _add_pine(pos: Vector3, s: float, seed_v: int, leaf_col: Color, trunk_col: Color, snow: float) -> void:
	var rng = RandomNumberGenerator.new()
	rng.seed = seed_v
	var root = Node3D.new()
	root.position = pos
	root.scale = Vector3.ONE * s
	root.rotation.y = rng.randf_range(-0.6, 0.6)
	theme_root.add_child(root)
	var trunk_mat = _std(trunk_col, 0.95)
	var leaf_mat = _std(leaf_col, 0.95)
	var leaf_dark = _std(leaf_col.darkened(0.22), 0.95)
	var snow_mat = _std(Color(0.93, 0.96, 1.0), 0.9)
	_cyl(root, 0.16, 0.26, 1.5, Vector3(0, 0.75, 0), trunk_mat, Vector3.ZERO, 7)
	var y := 1.5
	var r := 1.35
	for i in 4:
		_cone(root, r, 1.9, Vector3(0, y + 0.65, 0), leaf_mat if i % 2 == 0 else leaf_dark, 8)
		if snow > 0.05:
			_cone(root, r * 0.72, 0.85, Vector3(0, y + 1.12, 0), snow_mat, 8)
		y += 1.02
		r *= 0.78
	# a couple of side branches / lower foliage
	if rng.randf() < 0.6:
		_cone(root, 0.8, 1.3, Vector3(0.75, 1.55, 0.2), leaf_dark, 7)

# ------------------------------------------------------------------ particles
func _build_particles() -> void:
	var kind: String = _theme.particles
	match kind:
		"embers":
			_add_particle_system(70, 7.0, Vector2(0.085, 0.085), Color(1.0, 0.66, 0.30, 0.95), 1.0, Vector3(14.0, 3.0, 8.0), Vector3(0, 3.2, -8.0), Vector3(0.35, 1.0, 0.05), 55.0, Vector3(0.06, 0.18, 0.0), 0.10, 0.45, 0.45, 1.7)
		"snow":
			_add_particle_system(160, 9.0, Vector2(0.10, 0.10), Color(0.96, 0.98, 1.0, 0.92), 1.0, Vector3(18.0, 5.5, 10.0), Vector3(0, 5.5, -6.0), Vector3(0.25, -1.0, 0.05), 30.0, Vector3(0.55, -1.25, 0.0), 0.35, 0.95, 0.7, 1.9)
		"leaves":
			_add_particle_system(46, 9.0, Vector2(0.13, 0.09), Color(0.95, 0.48, 0.16, 0.95), 1.0, Vector3(15.0, 4.0, 8.0), Vector3(1.2, 5.6, -5.0), Vector3(1.0, -0.35, 0.15), 55.0, Vector3(0.45, -0.42, 0.0), 0.30, 0.85, 0.8, 1.7)
		"fireflies":
			_add_particle_system(46, 6.0, Vector2(0.11, 0.11), Color(0.80, 1.0, 0.55, 0.95), 1.0, Vector3(14.0, 2.6, 8.0), Vector3(0, 2.6, -6.0), Vector3(0.3, 1.0, 0.1), 80.0, Vector3(0.05, 0.10, 0.0), 0.08, 0.30, 0.5, 1.6)

func _add_particle_system(amount: int, lifetime: float, size: Vector2, col: Color, alpha: float, extents: Vector3, center: Vector3, dir: Vector3, spread: float, gravity: Vector3, vmin: float, vmax: float, smin: float, smax: float, swirl := 0.0, soft := true) -> void:
	var mat = soft_mat(Color(col.r, col.g, col.b, alpha), 1.6, true)
	var q = QuadMesh.new()
	q.size = size
	q.material = mat
	var p = CPUParticles3D.new()
	p.amount = amount
	p.lifetime = lifetime
	p.preprocess = lifetime
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = extents
	p.position = center
	p.direction = dir
	p.spread = spread
	p.gravity = gravity
	p.initial_velocity_min = vmin
	p.initial_velocity_max = vmax
	p.scale_amount_min = smin
	p.scale_amount_max = smax
	p.color = Color(col.r, col.g, col.b, alpha)
	p.mesh = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if swirl > 0.0:
		p.tangential_accel_min = -swirl
		p.tangential_accel_max = swirl
		p.angular_velocity_min = -90.0
		p.angular_velocity_max = 90.0
	theme_root.add_child(p)

func _build_birds() -> void:
	var bird_mat = _std(Color(0.10, 0.07, 0.14), 1.0)
	bird_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var wing_a = QuadMesh.new()
	wing_a.size = Vector2(0.85, 0.16)
	for i in 5:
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
		bird.position = Vector3(randf_range(-28, 28), randf_range(9, 16), randf_range(-70, -40))
		bird.scale = Vector3.ONE * randf_range(1.3, 2.2)
		theme_root.add_child(bird)
		_birds.append({"node": bird, "left": wa, "right": wb, "speed": randf_range(0.6, 1.4), "phase": randf() * TAU, "toward": 1.0 if randf() < 0.5 else -1.0})

func _build_sky_lanterns() -> void:
	var glow_col: Color = _theme.props.glow
	var mat = soft_mat(Color(glow_col.r, glow_col.g, glow_col.b, 0.85), 2.2, true)
	var q = QuadMesh.new()
	q.size = Vector2(0.55, 0.72)
	q.material = mat
	for i in 10:
		var mi = MeshInstance3D.new()
		mi.mesh = q
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var base = Vector3(randf_range(-26, 26), randf_range(3.0, 12.0), randf_range(-48, -17))
		mi.position = base
		mi.scale = Vector3.ONE * randf_range(0.7, 1.5)
		theme_root.add_child(mi)
		_sky_lanterns.append({"node": mi, "base": base, "phase": randf() * TAU, "speed": randf_range(0.25, 0.55)})

# ------------------------------------------------------------------ process
func _process(delta: float) -> void:
	var real_delta = delta / maxf(Engine.time_scale, 0.05)
	_t += real_delta
	_shadow_mix = move_toward(_shadow_mix, _shadow_target, real_delta * 3.0)
	var e: Dictionary = _theme.get("env", {})
	var sky: Dictionary = _theme.get("sky", {})
	if sky_mat:
		sky_mat.set_shader_parameter("shadow_mix", _shadow_mix)
	if ground_mat:
		ground_mat.set_shader_parameter("shadow_mix", _shadow_mix)
	if sun and not e.is_empty():
		sun.light_energy = lerpf(float(e.sun_energy), 0.50, _shadow_mix)
	if env and not e.is_empty():
		env.ambient_light_energy = lerpf(float(e.ambient_energy), 0.42, _shadow_mix)
		env.fog_density = lerpf(float(e.fog_density), 0.011, _shadow_mix)
		env.fog_light_color = (e.fog as Color).lerp(Color(0.24, 0.26, 0.55), _shadow_mix)
	for b in _birds:
		var node: Node3D = b.node
		if not is_instance_valid(node):
			continue
		var dir: float = b.toward
		node.position.x += dir * float(b.speed) * real_delta
		if node.position.x > 36.0:
			node.position.x = -36.0
		elif node.position.x < -36.0:
			node.position.x = 36.0
		node.position.y += sin(_t * 0.5 + float(b.phase)) * 0.06 * real_delta
		var flap = sin(_t * 4.2 + float(b.phase)) * 0.38
		b.left.rotation.z = -flap
		b.right.rotation.z = flap
	for l in _sky_lanterns:
		var ln: MeshInstance3D = l.node
		if not is_instance_valid(ln):
			continue
		var base: Vector3 = l.base
		var ph: float = l.phase
		ln.position = Vector3(base.x + sin(_t * 0.22 * float(l.speed) + ph) * 1.6, base.y + sin(_t * 0.30 * float(l.speed) + ph * 1.7) * 0.7, base.z)
