extends Control
class_name TouchControls

# Clean touch layout (Shadow Fight 3 style):
# - Left half: full 2D floating joystick. Drag left/right to move, UP to jump,
#   DOWN to dodge (backstep on ground, fast fall in air), double-push a side to dash.
# - Right side: 4 icon buttons only (punch, kick, ranged, super).
# No extra jump/dash buttons pollute the screen.

signal action_pressed(action: String)
signal jump_requested
signal dash_requested(dir: float)
signal down_gesture

var ui_font: Font
var move_value := Vector2.ZERO
var active := true
var super_ready := false
var _icons := {}
var _touches := {}
var _pressed := {}
var _move_index := -1
var _base := Vector2.ZERO
var _joy_radius := 106.0
var _up_armed := false
var _down_armed := false
var _dir_armed := 0.0
var _last_push_time := -10.0
var _last_push_dir := 0.0
var _knob_pulse := 0.0

const UP_THRESHOLD := 0.62
const DOWN_THRESHOLD := 0.62
const SIDE_THRESHOLD := 0.62
const DOUBLE_PUSH_WINDOW := 0.34

const BUTTONS := {
	"punch": {"icon": "res://assets/icons/punch.svg", "color": Color(0.10, 0.82, 1.0), "rx": 98.0, "ry": 108.0, "r": 68.0, "icon_size": 80.0},
	"kick": {"icon": "res://assets/icons/kick.svg", "color": Color(1.0, 0.22, 0.62), "rx": 236.0, "ry": 86.0, "r": 58.0, "icon_size": 68.0},
	"ranged": {"icon": "res://assets/icons/ranged.svg", "color": Color(0.85, 0.55, 1.0), "rx": 108.0, "ry": 252.0, "r": 52.0, "icon_size": 58.0},
	"super": {"icon": "res://assets/icons/super.svg", "color": Color(1.0, 0.82, 0.15), "rx": 256.0, "ry": 232.0, "r": 62.0, "icon_size": 74.0},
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

func _rest_center() -> Vector2:
	return Vector2(196.0, size.y - 196.0)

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
		_up_armed = false
		_down_armed = false
		_dir_armed = 0.0
		_last_push_dir = 0.0
		_last_push_time = -10.0
	queue_redraw()

func set_super_ready(v: bool):
	if super_ready != v:
		super_ready = v
		queue_redraw()

func get_move() -> Vector2:
	if not visible or not active:
		return Vector2.ZERO
	return Vector2(move_value.x, 0.0)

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
	# action buttons (right side)
	for key in BUTTONS.keys():
		if pos.distance_to(_button_center(key)) <= BUTTONS[key].r + 22.0:
			_touches[index] = key
			_pressed[key] = true
			action_pressed.emit(key)
			queue_redraw()
			return
	# full joystick on the left half (floating: starts where the finger lands)
	if pos.x <= size.x * 0.48 and pos.y >= size.y * 0.16:
		_touches[index] = "move"
		_move_index = index
		_base = Vector2(
			clampf(pos.x, _joy_radius + 16.0, size.x * 0.48 - 16.0),
			clampf(pos.y, size.y * 0.16 + _joy_radius + 16.0, size.y - _joy_radius - 16.0)
		)
		_up_armed = false
		_down_armed = false
		_dir_armed = 0.0
		_knob_pulse = 1.0
		_update_move(pos)

func _release(index: int):
	var zone = _touches.get(index, "")
	_touches.erase(index)
	if zone == "move":
		_move_index = -1
		move_value = Vector2.ZERO
		_up_armed = false
		_down_armed = false
		_dir_armed = 0.0
		queue_redraw()
	elif zone != "":
		_pressed.erase(zone)
		queue_redraw()

func _update_move(pos: Vector2):
	var delta = pos - _base
	if delta.length() > _joy_radius:
		delta = delta.normalized() * _joy_radius
	move_value = delta / _joy_radius
	var nx = move_value.x
	var ny = move_value.y
	# UP = jump
	if ny <= -UP_THRESHOLD and not _up_armed:
		_up_armed = true
		jump_requested.emit()
	elif ny > -UP_THRESHOLD * 0.5:
		_up_armed = false
	# DOWN = dodge (backstep on ground / fast fall in air)
	if ny >= DOWN_THRESHOLD and not _down_armed:
		_down_armed = true
		down_gesture.emit()
	elif ny < DOWN_THRESHOLD * 0.5:
		_down_armed = false
	# double push left/right = dash
	if absf(nx) >= SIDE_THRESHOLD:
		if _dir_armed == 0.0:
			var dir = signf(nx)
			var now = Time.get_ticks_msec() / 1000.0
			if now - _last_push_time <= DOUBLE_PUSH_WINDOW and _last_push_dir == dir:
				_last_push_time = -10.0
				_last_push_dir = 0.0
				_dir_armed = dir
				dash_requested.emit(dir)
			else:
				_last_push_time = now
				_last_push_dir = dir
				_dir_armed = dir
	elif absf(nx) < 0.36:
		_dir_armed = 0.0
	queue_redraw()

func _draw_icon(key: String, c: Vector2, px: float, alpha: float):
	var tex = _icons.get(key)
	if tex != null:
		var half = px * 0.5
		draw_texture_rect(tex, Rect2(c - Vector2(half, half), Vector2(px, px)), false, Color(1, 1, 1, alpha))
	else:
		var b = BUTTONS[key]
		var fs = 24 if b.r >= 62.0 else 19
		var lbl: String = {"punch": "P", "kick": "K", "ranged": "R", "super": "S"}.get(key, "?")
		draw_string(ui_font, Vector2(c.x - 70, c.y + fs * 0.36), lbl, HORIZONTAL_ALIGNMENT_CENTER, 140, fs, Color(1, 1, 1, alpha))

func _draw_arrow(c: Vector2, dir: Vector2, dist: float, col: Color, size := 13.0):
	var p = c + dir * dist
	var perp = Vector2(-dir.y, dir.x)
	draw_colored_polygon(PackedVector2Array([
		p + dir * size,
		p - dir * size * 0.65 + perp * size * 0.85,
		p - dir * size * 0.65 - perp * size * 0.85,
	]), col)

func _draw_joystick():
	var touched = _move_index >= 0
	var c = _base if touched else _rest_center()
	var base_alpha = 1.0 if touched else 0.62
	var r = _joy_radius
	# base disc
	draw_circle(c, r + 6.0, Color(0.02, 0.03, 0.08, 0.42 * base_alpha))
	draw_circle(c, r, Color(0.05, 0.11, 0.20, 0.32 * base_alpha))
	draw_arc(c, r, 0.0, TAU, 56, Color(0.20, 0.88, 1.0, 0.80 * base_alpha), 3.5, true)
	draw_arc(c, r - 14.0, 0.0, TAU, 56, Color(0.65, 0.92, 1.0, 0.16 * base_alpha), 2.0, true)
	# direction arrows (up = jump, down = dodge, left/right = move / double = dash)
	var arrow_col = Color(0.85, 0.95, 1.0, 0.60 * base_alpha)
	var up_col = Color(1.0, 0.90, 0.35, 0.85 * base_alpha)
	_draw_arrow(c, Vector2.UP, r - 22.0, up_col, 15.0)
	_draw_arrow(c, Vector2.DOWN, r - 22.0, arrow_col, 13.0)
	_draw_arrow(c, Vector2.LEFT, r - 22.0, arrow_col, 13.0)
	_draw_arrow(c, Vector2.RIGHT, r - 22.0, arrow_col, 13.0)
	# knob
	var knob = c + move_value * r
	draw_circle(knob, 44.0, Color(0.02, 0.04, 0.10, 0.6))
	draw_circle(knob, 40.0, Color(0.10, 0.85, 1.0, 0.95))
	draw_circle(knob, 27.0, Color(1, 1, 1, 0.55))
	draw_arc(knob, 40.0, 0.0, TAU, 36, Color(1, 1, 1, 0.92), 2.5, true)
	if _up_armed:
		draw_arc(knob, 46.0, 0.0, TAU, 36, Color(1.0, 0.90, 0.35, 0.75), 3.0, true)
	if _down_armed:
		draw_arc(knob, 46.0, 0.0, TAU, 36, Color(0.45, 1.0, 0.65, 0.75), 3.0, true)

func _draw():
	if ui_font == null:
		return
	_draw_joystick()
	# action buttons
	for key in BUTTONS.keys():
		var b = BUTTONS[key]
		var c = _button_center(key)
		var r = b.r
		var col: Color = b.color
		var is_down = _pressed.has(key)
		var alpha = 0.95 if active else 0.35
		if key == "super" and not super_ready:
			alpha *= 0.55
		draw_circle(c, r + 5.0, Color(0.01, 0.02, 0.06, 0.55 * alpha))
		draw_circle(c, r, Color(col.r * 0.20, col.g * 0.20, col.b * 0.20, alpha))
		draw_circle(c, r - 7.0, Color(col.r, col.g, col.b, (0.55 if is_down else 0.22) * alpha))
		if key == "super" and super_ready:
			var pulse = 0.5 + 0.5 * sin(Time.get_ticks_msec() / 120.0)
			draw_arc(c, r + 5.0, 0.0, TAU, 44, Color(1.0, 0.9, 0.35, 0.55 + 0.45 * pulse), 4.5, true)
			draw_arc(c, r + 11.0, 0.0, TAU, 44, Color(1.0, 0.9, 0.35, 0.20 + 0.20 * pulse), 2.0, true)
		else:
			draw_arc(c, r, 0.0, TAU, 44, Color(col.r, col.g, col.b, alpha), 3.0, true)
		if is_down:
			draw_arc(c, r - 6.0, 0.0, TAU, 44, Color(1, 1, 1, 0.65), 3.0, true)
		_draw_icon(key, c, b.icon_size, alpha)

func _process(delta):
	_knob_pulse = maxf(0.0, _knob_pulse - delta * 4.0)
	if super_ready or not _pressed.is_empty() or _move_index >= 0:
		queue_redraw()
