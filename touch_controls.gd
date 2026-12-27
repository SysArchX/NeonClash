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

const BUTTONS := {
	"punch": {"label": "SOCO", "color": Color(0.10, 0.82, 1.0), "rx": 122.0, "ry": 152.0, "r": 66.0},
	"kick": {"label": "CHUTE", "color": Color(1.0, 0.22, 0.62), "rx": 282.0, "ry": 130.0, "r": 66.0},
	"dash": {"label": "DASH", "color": Color(0.25, 1.0, 0.55), "rx": 138.0, "ry": 316.0, "r": 56.0},
	"super": {"label": "SUPER", "color": Color(1.0, 0.82, 0.15), "rx": 316.0, "ry": 304.0, "r": 62.0},
}

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_font = load("res://assets/font/RussoOne-Regular.ttf")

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
	queue_redraw()

func set_super_ready(v: bool):
	if super_ready != v:
		super_ready = v
		queue_redraw()

func get_move() -> Vector2:
	if not visible or not active:
		return Vector2.ZERO
	return move_value

func _input(event):
	if not visible or not active:
		return
	# No Android, o toque chega como InputEventScreenTouch. O mouse emulado
	# pelo sistema seria um segundo evento e dispararia o golpe duas vezes.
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

func _draw():
	if ui_font == null:
		return
	var jc = _joy_center()
	# joystick base
	draw_circle(jc, _joy_radius + 6.0, Color(0.02, 0.03, 0.08, 0.55))
	draw_arc(jc, _joy_radius, 0.0, TAU, 48, Color(0.15, 0.85, 1.0, 0.85), 3.0, true)
	draw_circle(jc, _joy_radius - 8.0, Color(0.05, 0.12, 0.22, 0.45))
	draw_string(ui_font, Vector2(jc.x - 100, jc.y + _joy_radius + 30), "MOVER", HORIZONTAL_ALIGNMENT_CENTER, 200, 18, Color(0.8, 0.9, 1.0, 0.75))
	# joystick knob
	var knob = jc + move_value * _joy_radius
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
			alpha *= 0.55
		draw_circle(c, r + 5.0, Color(0.01, 0.02, 0.06, 0.55 * alpha))
		draw_circle(c, r, Color(col.r * 0.22, col.g * 0.22, col.b * 0.22, alpha))
		draw_circle(c, r - 7.0, Color(col.r, col.g, col.b, (0.55 if is_down else 0.22) * alpha))
		if key == "super" and super_ready:
			var pulse = 0.5 + 0.5 * sin(Time.get_ticks_msec() / 120.0)
			draw_arc(c, r + 4.0, 0.0, TAU, 40, Color(1.0, 0.9, 0.35, 0.55 + 0.45 * pulse), 4.0, true)
		else:
			draw_arc(c, r, 0.0, TAU, 40, Color(col.r, col.g, col.b, alpha), 3.0, true)
		var fs = 24 if r >= 62.0 else 19
		var w = 140.0
		draw_string(ui_font, Vector2(c.x - w / 2.0, c.y + fs * 0.36), b.label, HORIZONTAL_ALIGNMENT_CENTER, w, fs, Color(1, 1, 1, alpha))
		if key == "super" and super_ready:
			draw_string(ui_font, Vector2(c.x - 80, c.y - r - 14), "PRONTO!", HORIZONTAL_ALIGNMENT_CENTER, 160, 17, Color(1.0, 0.92, 0.4, 1.0))

func _process(_delta):
	if super_ready or not _pressed.is_empty() or _move_index >= 0:
		queue_redraw()
