extends Node3D
class_name WeaponRig

# Procedural weapons attached to the fighter's hand bones.
# Every fighter holds a visible, glowing weapon; during the super an
# energy blade appears in the hand for a dramatic double-blade look.

var tint := Color(0.10, 0.85, 1.0)
var glow_mats: Array = []
var super_blade: Node3D
var super_outer_mat: StandardMaterial3D

static func build_for(char_idx: int, tint_color: Color, side: String) -> WeaponRig:
	var rig := WeaponRig.new()
	rig.tint = tint_color
	rig.position = Vector3(0.0, -0.07, 0.05)
	rig._build(char_idx % 5, side)
	return rig

# ------------------------------------------------------------------ materials
func _metal(col: Color, metallic := 0.85, rough := 0.28) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.metallic = metallic
	m.roughness = rough
	return m

func _blade_mat(steel_col: Color, glow: Color, base_energy := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = steel_col
	m.metallic = 0.9
	m.roughness = 0.16
	m.emission_enabled = true
	m.emission = glow
	m.emission_energy_multiplier = base_energy
	glow_mats.append([m, base_energy])
	return m

func _glow_metal(col: Color, base_energy := 2.2) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r * 0.35, col.g * 0.35, col.b * 0.35)
	m.metallic = 0.4
	m.roughness = 0.3
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = base_energy
	glow_mats.append([m, base_energy])
	return m

func _additive(col: Color, alpha := 0.8, energy := 2.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	return m

# ------------------------------------------------------------------ mesh helpers
func _add_box(parent: Node3D, size: Vector3, pos: Vector3, rot: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

func _add_cyl(parent: Node3D, r_top: float, r_bot: float, h: float, pos: Vector3, rot: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bot
	cm.height = h
	cm.radial_segments = 14
	cm.rings = 2
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

func _add_sphere(parent: Node3D, r: float, pos: Vector3, mat: Material, scl := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 16
	sm.rings = 8
	mi.mesh = sm
	mi.material_override = mat
	mi.position = pos
	mi.scale = scl
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

func _add_torus(parent: Node3D, inner: float, outer: float, pos: Vector3, rot: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = inner
	tm.outer_radius = outer
	tm.rings = 18
	tm.ring_segments = 8
	mi.mesh = tm
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

func _add_cone(parent: Node3D, r: float, h: float, pos: Vector3, rot: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.0
	cm.bottom_radius = r
	cm.height = h
	cm.radial_segments = 10
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

func _blade_mesh(length: float, width: float, curve: float, thickness: float, segs := 10) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array = []
	for i in segs + 1:
		var t := float(i) / float(segs)
		var z := t * length
		var yo := curve * t * t
		var taper := 1.0 - 0.55 * t
		if i == segs:
			taper = 0.02
		var hw := width * 0.5 * taper
		var ht := thickness * 0.5 * (1.0 - 0.35 * t)
		rings.append([
			Vector3(0.0, yo + hw, z),
			Vector3(ht, yo, z),
			Vector3(0.0, yo - hw, z),
			Vector3(-ht, yo, z),
		])
	for i in segs:
		var r0: Array = rings[i]
		var r1: Array = rings[i + 1]
		for k in 4:
			var kn := (k + 1) % 4
			var a: Vector3 = r0[k]
			var b: Vector3 = r1[k]
			var c: Vector3 = r0[kn]
			var d: Vector3 = r1[kn]
			st.add_vertex(a)
			st.add_vertex(b)
			st.add_vertex(c)
			st.add_vertex(c)
			st.add_vertex(b)
			st.add_vertex(d)
	st.generate_normals()
	return st.commit()

# ------------------------------------------------------------------ build
func _build(char_idx: int, side: String) -> void:
	match char_idx:
		0:
			if side == "right":
				_build_katana()
		1:
			_build_gauntlet()
		2:
			if side == "right":
				_build_chain()
			else:
				_build_gauntlet()
		3:
			_build_kunai()
		4:
			if side == "right":
				_build_blaster()
	_build_super_blade()

func _build_katana() -> void:
	rotation = Vector3(-0.34, 0.0, 0.0)
	var dark := _metal(Color(0.06, 0.05, 0.09), 0.35, 0.75)
	var wrap := _glow_metal(tint.darkened(0.35), 0.9)
	var gold := _metal(Color(0.95, 0.72, 0.25), 0.9, 0.22)
	var steel := _blade_mat(Color(0.84, 0.89, 1.0), tint, 1.1)
	# hilt (grip along Z)
	_add_cyl(self, 0.024, 0.028, 0.24, Vector3(0, 0, 0.0), Vector3(PI * 0.5, 0, 0), dark)
	for i in 5:
		_add_cyl(self, 0.030, 0.030, 0.016, Vector3(0, 0, -0.09 + i * 0.045), Vector3(PI * 0.5, 0, 0), wrap)
	_add_sphere(self, 0.032, Vector3(0, 0, -0.14), gold)
	# guard (tsuba)
	_add_cyl(self, 0.075, 0.075, 0.016, Vector3(0, 0, 0.125), Vector3(PI * 0.5, 0, 0), gold)
	_add_cyl(self, 0.045, 0.045, 0.028, Vector3(0, 0, 0.142), Vector3(PI * 0.5, 0, 0), dark)
	# curved blade
	var blade := MeshInstance3D.new()
	blade.mesh = _blade_mesh(1.10, 0.070, 0.085, 0.018, 12)
	blade.material_override = steel
	blade.position = Vector3(0, 0, 0.15)
	blade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(blade)
	# glowing edge overlay
	var edge_mat := _additive(tint.lightened(0.35), 0.55, 1.8)
	glow_mats.append([edge_mat, 1.8])
	var edge := MeshInstance3D.new()
	edge.mesh = _blade_mesh(1.13, 0.086, 0.085, 0.026, 12)
	edge.material_override = edge_mat
	edge.position = Vector3(0, 0, 0.15)
	edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(edge)

func _build_gauntlet() -> void:
	var dark := _metal(Color(0.12, 0.14, 0.20), 0.85, 0.3)
	var plate := _metal(Color(0.35, 0.40, 0.50), 0.9, 0.22)
	var glow := _glow_metal(tint.lightened(0.1), 2.6)
	_add_box(self, Vector3(0.17, 0.17, 0.21), Vector3(0, -0.07, 0.04), Vector3.ZERO, dark)
	_add_box(self, Vector3(0.19, 0.05, 0.20), Vector3(0, 0.02, 0.04), Vector3.ZERO, plate)
	_add_box(self, Vector3(0.185, 0.13, 0.05), Vector3(0, -0.07, 0.15), Vector3.ZERO, plate)
	for i in 3:
		_add_box(self, Vector3(0.045, 0.035, 0.035), Vector3(-0.06 + i * 0.06, 0.055, 0.145), Vector3.ZERO, glow)
	_add_cyl(self, 0.115, 0.115, 0.045, Vector3(0, -0.01, -0.09), Vector3(PI * 0.5, 0, 0), glow)

func _build_chain() -> void:
	var dark := _metal(Color(0.10, 0.11, 0.16), 0.8, 0.35)
	var steel := _metal(Color(0.55, 0.60, 0.70), 0.95, 0.2)
	var glow := _glow_metal(tint.lightened(0.05), 2.8)
	_add_cyl(self, 0.028, 0.032, 0.22, Vector3(0, 0, 0.0), Vector3(PI * 0.5, 0, 0), dark)
	_add_torus(self, 0.032, 0.050, Vector3(0, 0, 0.125), Vector3(PI * 0.5, 0, 0), steel)
	for i in 6:
		var z := 0.20 + i * 0.072
		var rot := Vector3(PI * 0.5, 0, 0) if i % 2 == 0 else Vector3(PI * 0.5, PI * 0.5, 0)
		_add_torus(self, 0.020, 0.036, Vector3(0, 0, z), rot, steel if i % 2 == 0 else dark)
	var orb_pos := Vector3(0, 0, 0.70)
	_add_sphere(self, 0.105, orb_pos, glow)
	for i in 8:
		var ang := TAU * float(i) / 8.0
		var dirv := Vector3(cos(ang), sin(ang), 0.0)
		_add_cone(self, 0.028, 0.13, orb_pos + dirv * 0.13, Vector3(0, 0, ang - PI * 0.5), steel)

func _build_kunai() -> void:
	rotation = Vector3(-0.30, 0.0, 0.0)
	var dark := _metal(Color(0.08, 0.08, 0.12), 0.5, 0.6)
	var steel := _blade_mat(Color(0.86, 0.90, 1.0), tint, 1.3)
	var glow := _glow_metal(tint, 2.2)
	_add_cyl(self, 0.019, 0.019, 0.16, Vector3(0, 0, -0.02), Vector3(PI * 0.5, 0, 0), dark)
	for i in 3:
		_add_cyl(self, 0.025, 0.025, 0.014, Vector3(0, 0, -0.07 + i * 0.05), Vector3(PI * 0.5, 0, 0), glow)
	_add_torus(self, 0.028, 0.046, Vector3(0, 0, -0.14), Vector3(PI * 0.5, 0, 0), steel)
	var tip := _add_cone(self, 0.060, 0.42, Vector3(0, 0, 0.27), Vector3(PI * 0.5, 0, 0), steel)
	tip.scale = Vector3(0.55, 1.0, 1.0)
	var aura_mat := _additive(tint.lightened(0.2), 0.5, 1.8)
	var aura := _add_cone(self, 0.078, 0.47, Vector3(0, 0, 0.27), Vector3(PI * 0.5, 0, 0), aura_mat)
	aura.scale = Vector3(0.5, 1.0, 1.0)

func _build_blaster() -> void:
	var dark := _metal(Color(0.10, 0.11, 0.15), 0.85, 0.32)
	var steel := _metal(Color(0.48, 0.52, 0.62), 0.95, 0.2)
	var glow := _glow_metal(tint.lightened(0.05), 2.8)
	var warm := _glow_metal(Color(1.0, 0.55, 0.15), 2.4)
	_add_box(self, Vector3(0.085, 0.14, 0.42), Vector3(0, 0.0, 0.16), Vector3.ZERO, dark)
	_add_box(self, Vector3(0.095, 0.05, 0.30), Vector3(0, 0.075, 0.14), Vector3.ZERO, steel)
	_add_cyl(self, 0.034, 0.040, 0.40, Vector3(0, 0.01, 0.54), Vector3(PI * 0.5, 0, 0), steel)
	_add_cyl(self, 0.046, 0.046, 0.035, Vector3(0, 0.01, 0.735), Vector3(PI * 0.5, 0, 0), glow)
	_add_cyl(self, 0.024, 0.024, 0.05, Vector3(0, 0.01, 0.755), Vector3(PI * 0.5, 0, 0), dark)
	_add_box(self, Vector3(0.055, 0.16, 0.075), Vector3(0, -0.125, 0.0), Vector3(-0.28, 0, 0), steel)
	_add_box(self, Vector3(0.05, 0.055, 0.20), Vector3(0, 0.135, 0.12), Vector3.ZERO, dark)
	_add_box(self, Vector3(0.036, 0.026, 0.026), Vector3(0, 0.14, 0.225), Vector3.ZERO, warm)
	_add_box(self, Vector3(0.02, 0.075, 0.22), Vector3(0.052, 0.0, 0.22), Vector3.ZERO, glow)
	_add_box(self, Vector3(0.02, 0.075, 0.22), Vector3(-0.052, 0.0, 0.22), Vector3.ZERO, glow)

func _build_super_blade() -> void:
	super_blade = Node3D.new()
	super_blade.visible = false
	add_child(super_blade)
	super_outer_mat = _additive(tint.lightened(0.15), 0.55, 2.4)
	var core_mat := _additive(Color(1, 1, 1), 0.85, 3.0)
	var outer := MeshInstance3D.new()
	outer.mesh = _blade_mesh(1.50, 0.20, 0.10, 0.035, 12)
	outer.material_override = super_outer_mat
	outer.position = Vector3(0, 0, 0.10)
	outer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	super_blade.add_child(outer)
	var core := MeshInstance3D.new()
	core.mesh = _blade_mesh(1.46, 0.065, 0.10, 0.025, 12)
	core.material_override = core_mat
	core.position = Vector3(0, 0, 0.10)
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	super_blade.add_child(core)
	if rotation.x == 0.0:
		super_blade.rotation = Vector3(-0.25, 0, 0)

func update_glow(t: float, super_active: bool, ready: bool) -> void:
	var boost := 0.0
	if super_active:
		boost = 2.6 + 0.6 * sin(t * 18.0)
	elif ready:
		boost = 0.9 + 0.5 * sin(t * 5.0)
	for entry in glow_mats:
		var m: StandardMaterial3D = entry[0]
		var base: float = entry[1]
		m.emission_energy_multiplier = base + boost
	if super_blade:
		super_blade.visible = super_active
		if super_active and super_outer_mat:
			super_outer_mat.albedo_color.a = 0.55 + 0.22 * sin(t * 22.0)
