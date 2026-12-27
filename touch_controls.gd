extends Control
class_name TouchControls

signal action_pressed(action: String)

var ui_font: Font
var move_value := Vector2.ZERO
var active := true
var super_ready := false
var _touches := {}
var _pressed := {}
var _move_index := -1
var _move_center := Vector2.ZERO
var _joy_radius := 92.0
var _icons := {}

const BUTTONS := {
	"punch": {"icon": "res://assets/icons/punch.svg", "color": Color(0.10, 0.82, 1.0), "rx": 122.0, "ry": 124.0, "r": 64.0, "icon_size": 74.0},
	"kick": {"icon": "res://assets/icons/kick.svg", "color": Color(1.0, 0.22, 0.62), "rx": 272.0, "ry": 98.0, "r": 60.0, "icon_size": 70.0},
	"super": {"icon": "res://assets/icons/super.svg", "color": Color(1.0, 0.82, 0.15), "rx": 300.0, "ry": 246.0, "r": 60.0, "icon_size": 72.0},
	"ranged": {"icon": "res://assets/icons/ranged.svg", "color": Color(0.85, 0.55, 1.0), "rx": 150.0, "ry": 256.0, "r": 52.0, "icon_size": 58.0},
	"dash": {"icon": "res://assets/icons/dash.svg", "color": Color(0.25, 1.0, 0.55), "rx": 404.0, "ry": 150.0, "r": 52.0, "icon_size": 54.0},
	"jump": {"icon": "res://assets/icons/jump.svg", "color": Color(0.95, 0.95, 1.0), "rx": 404.0, "ry": 296.0, "r": 54.0, "icon_size": 56.0},
}

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_font = load("res://assets/font/RussoOne-Regular.ttf")
	for key in BUTTONS.keys():
		var path: String = BUTTONS[key].icon
		if ResourceLoader.exists(path):
			var tex = load(path)
			if tex:
				_icons[key] = tex

func _joy_center() -> Vector2:
	return Vector2(154.0, size.y - 166.0)

func _button_center(key: String) -> Vector2:
	var b = BUTTONS[key]
	return Vector2(size.x - b.rx, size.y - b.ry)

func set_active(v: bool):
	active = v
	if not active:
		_touches.clear()
		_pressed.clear()
		_move_index = -1
		move_value = Vector2.ZERO
	else:
		# keep joystick free when an action button is pressed
		_move_index = -1
	queue_redraw()

func set_super_ready(v: bool):
	if super_ready != v:
		super_ready = v
		queue_redraw()

func get_move() -> Vector2:
	if not visible or not active:
		return Vector2.ZERO
	var mv = move_value
	mv.y = 0.0
	return mv

func _input(event):
	if not visible or not active:
		return
	var mobile = OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios")
	if event is InputEventScreenTouch:
		if event.pressed:
			_press(event.index, event.position)
		else:
			_release(event.index)
	elif event is InputEventScreenDrag:
		if event.index == _move_index:
			_update_move(event.position)
	elif not mobile and event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_press(900, event.position)
			else:
				_release(900)
	elif not mobile and event is InputEventMouseMotion:
		if _move_index == 900:
			_update_move(event.position)

func _press(index: int, pos: Vector2):
	for key in BUTTONS.keys():
		if pos.distance_to(_button_center(key)) <= BUTTONS[key].r + 24.0:
			_touches[index] = key
			_pressed[key] = true
			action_pressed.emit(key)
			queue_redraw()
			return
	if pos.distance_to(_joy_center()) <= _joy_radius + 34.0:
		_touches[index] = "move"
		_move_index = index
		_move_center = _joy_center()
		_update_move(pos)

func _release(index: int):
	var zone = _touches.get(index, "")
	_touches.erase(index)
	if zone == "move":
		_move_index = -1
		move_value = Vector2.ZERO
		queue_redraw()
	elif zone != "":
		_pressed.erase(zone)
		queue_redraw()

func _update_move(pos: Vector2):
	var delta = pos - _move_center
	if delta.length() > _joy_radius:
		delta = delta.normalized() * _joy_radius
	move_value = delta / _joy_radius
	queue_redraw()

func _draw_icon(key: String, c: Vector2, px: float, alpha: float):
	var tex = _icons.get(key)
	if tex != null:
		var half = px * 0.5
		draw_texture_rect(tex, Rect2(c - Vector2(half, half), Vector2(px, px)), false, Color(1, 1, 1, alpha))
	else:
		var b = BUTTONS[key]
		var fs = 24 if b.r >= 62.0 else 19
		var lbl: String = {"punch": "P", "kick": "K", "dash": "D", "super": "S", "jump": "J", "ranged": "R"}.get(key, "?")
		draw_string(ui_font, Vector2(c.x - 70, c.y + fs * 0.36), lbl, HORIZONTAL_ALIGNMENT_CENTER, 140, fs, Color(1, 1, 1, alpha))

func _draw():
	if ui_font == null:
		return
	var jc = _joy_center()
	# joystick base
	draw_circle(jc, _joy_radius + 6.0, Color(0.02, 0.03, 0.08, 0.55))
	draw_arc(jc, _joy_radius, 0.0, TAU, 48, Color(0.15, 0.85, 1.0, 0.85), 3.0, true)
	draw_circle(jc, _joy_radius - 8.0, Color(0.05, 0.12, 0.22, 0.45))
	# joystick left/right arrows
	var ay = jc.y
	var ac = Color(0.8, 0.9, 1.0, 0.55)
	draw_colored_polygon(PackedVector2Array([Vector2(jc.x - _joy_radius + 14, ay), Vector2(jc.x - _joy_radius + 34, ay - 14), Vector2(jc.x - _joy_radius + 34, ay + 14)]), ac)
	draw_colored_polygon(PackedVector2Array([Vector2(jc.x + _joy_radius - 14, ay), Vector2(jc.x + _joy_radius - 34, ay - 14), Vector2(jc.x + _joy_radius - 34, ay + 14)]), ac)
	# joystick knob
	var knob = jc + Vector2(move_value.x, move_value.y) * _joy_radius
	draw_circle(knob, 42.0, Color(0.10, 0.85, 1.0, 0.95))
	draw_circle(knob, 30.0, Color(1, 1, 1, 0.55))
	draw_arc(knob, 42.0, 0.0, TAU, 32, Color(1, 1, 1, 0.9), 2.0, true)
	# action buttons
	for key in BUTTONS.keys():
		var b = BUTTONS[key]
		var c = _button_center(key)
		var r = b.r
		var col: Color = b.color
		var is_down = _pressed.has(key)
		var alpha = 0.92 if active else 0.35
		if key == "super" and not super_ready:
			alpha *= 0.5
		draw_circle(c, r + 5.0, Color(0.01, 0.02, 0.06, 0.55 * alpha))
		draw_circle(c, r, Color(col.r * 0.22, col.g * 0.22, col.b * 0.22, alpha))
		draw_circle(c, r - 7.0, Color(col.r, col.g, col.b, (0.55 if is_down else 0.22) * alpha))
		if key == "super" and super_ready:
			var pulse = 0.5 + 0.5 * sin(Time.get_ticks_msec() / 120.0)
			draw_arc(c, r + 4.0, 0.0, TAU, 40, Color(1.0, 0.9, 0.35, 0.55 + 0.45 * pulse), 4.0, true)
		else:
			draw_arc(c, r, 0.0, TAU, 40, Color(col.r, col.g, col.b, alpha), 3.0, true)
		_draw_icon(key, c, b.icon_size, alpha)

func _process(_delta):
	if super_ready or not _pressed.is_empty() or _move_index >= 0:
		queue_redraw()
