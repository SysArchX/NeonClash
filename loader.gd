extends Control

# Loading screen shown while the main scene is loaded in a thread.
# Uses the sunset key art so the screen is never black on startup.

const MAX_WAIT := 0.35

var _bar: ProgressBar
var _label: Label
var _dots: Label
var _tip: Label
var _t := 0.0
var _display := 0.0
var _target := 0.15
var _scene: PackedScene
var _done := false
var _swapped := false

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	ResourceLoader.load_threaded_request("res://main.tscn")

func _make_label(text: String, size: int, color: Color, outline: int = 8) -> Label:
	var l = Label.new()
	l.text = text
	l.add_theme_font_override("font", load("res://assets/font/RussoOne-Regular.ttf"))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("outline_size", outline)
	l.add_theme_color_override("font_outline_color", Color(0.10, 0.03, 0.10, 0.95))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _build():
	var bg = ColorRect.new()
	bg.color = Color(0.035, 0.02, 0.075, 1.0)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var art = TextureRect.new()
	art.texture = load("res://assets/ui/splash.png")
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.modulate = Color(0.85, 0.80, 0.94)
	add_child(art)
	var shade = ColorRect.new()
	shade.color = Color(0.02, 0.01, 0.06, 0.30)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)

	var title = _make_label("NEON CLASH", 112, Color(1.0, 0.93, 0.78), 18)
	title.anchor_left = 0.0
	title.anchor_right = 1.0
	title.anchor_top = 0.0
	title.anchor_bottom = 0.0
	title.offset_top = 70.0
	title.offset_bottom = 210.0
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(title)

	var sub = _make_label("SUNSET  •  LUTA 1v1  •  MODO OFFLINE", 24, Color(1.0, 0.82, 0.55))
	sub.anchor_left = 0.0
	sub.anchor_right = 1.0
	sub.anchor_top = 0.0
	sub.anchor_bottom = 0.0
	sub.offset_top = 208.0
	sub.offset_bottom = 250.0
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(sub)

	_label = _make_label("CARREGANDO...", 26, Color(1.0, 0.95, 0.86))
	_label.anchor_left = 0.0
	_label.anchor_right = 1.0
	_label.anchor_top = 1.0
	_label.anchor_bottom = 1.0
	_label.offset_top = -150.0
	_label.offset_bottom = -112.0
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_label)

	_bar = ProgressBar.new()
	_bar.anchor_left = 0.5
	_bar.anchor_right = 0.5
	_bar.anchor_top = 1.0
	_bar.anchor_bottom = 1.0
	_bar.offset_left = -330.0
	_bar.offset_right = 330.0
	_bar.offset_top = -100.0
	_bar.offset_bottom = -78.0
	_bar.min_value = 0.0
	_bar.max_value = 1.0
	_bar.value = 0.0
	_bar.show_percentage = false
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bar_bg = StyleBoxFlat.new()
	bar_bg.bg_color = Color(0.05, 0.03, 0.10, 0.85)
	bar_bg.border_color = Color(1.0, 0.72, 0.38, 0.75)
	bar_bg.set_border_width_all(2)
	bar_bg.set_corner_radius_all(12)
	var bar_fill = StyleBoxFlat.new()
	bar_fill.bg_color = Color(1.0, 0.66, 0.30, 1.0)
	bar_fill.set_corner_radius_all(10)
	_bar.add_theme_stylebox_override("background", bar_bg)
	_bar.add_theme_stylebox_override("fill", bar_fill)
	add_child(_bar)

	_dots = _make_label("CARREGANDO", 22, Color(1.0, 0.86, 0.62, 0.9), 4)
	_dots.anchor_left = 0.0
	_dots.anchor_right = 1.0
	_dots.anchor_top = 1.0
	_dots.anchor_bottom = 1.0
	_dots.offset_top = -74.0
	_dots.offset_bottom = -44.0
	_dots.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_dots)

	var tips := [
		"DICA: use o joystick para cima para pular e para baixo para esquivar.",
		"DICA: empurre o joystick duas vezes para o mesmo lado para dar um dash.",
		"DICA: os golpes saem da arma. Cada personagem tem alcance diferente.",
		"DICA: quando a barra dourada encher, o SUPER muda o cenário para o modo sombra.",
	]
	var tip_text: String = tips[randi() % tips.size()]
	_tip = _make_label(tip_text, 18, Color(0.92, 0.88, 0.96, 0.78), 4)
	_tip.anchor_left = 0.0
	_tip.anchor_right = 1.0
	_tip.anchor_top = 1.0
	_tip.anchor_bottom = 1.0
	_tip.offset_top = -30.0
	_tip.offset_bottom = -8.0
	_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_tip)

func _process(delta):
	_t += delta
	if _dots != null:
		_dots.text = "CARREGANDO" + ".".repeat(int(_t * 3.0) % 4)
	if _done:
		return
	var prog := [0.0]
	var st = ResourceLoader.load_threaded_get_status("res://main.tscn", prog)
	if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		_target = clampf(0.22 + float(prog[0]) * 0.55, 0.22, 0.80)
	elif st == ResourceLoader.THREAD_LOAD_LOADED:
		_target = 1.0
		if _scene == null:
			_scene = ResourceLoader.load_threaded_get("res://main.tscn")
	elif st == ResourceLoader.THREAD_LOAD_FAILED or st == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		_target = 1.0
	_display = move_toward(_display, _target, delta * 1.6)
	if _bar != null:
		_bar.value = _display
	if _display >= 0.999 and _t >= MAX_WAIT:
		_done = true
		if _label != null:
			_label.text = "PRONTO!"
		var tw = create_tween()
		tw.tween_property(self, "modulate:a", 0.0, 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tw.tween_callback(_swap)

func _swap():
	if _swapped:
		return
	_swapped = true
	if _scene == null:
		_scene = load("res://main.tscn")
	if _scene == null:
		return
	var m = _scene.instantiate()
	get_tree().root.add_child(m)
	get_tree().current_scene = m
	queue_free()
