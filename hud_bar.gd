extends Control
class_name HudBar

var value := 100.0
var max_value := 100.0
var fill_color := Color(0.1, 0.85, 1.0)
var back_color := Color(0.03, 0.03, 0.08, 0.92)
var border_color := Color(1, 1, 1, 0.18)
var radius := 8
var flash := 0.0

func _ready():
	custom_minimum_size = Vector2(300, 24)

func set_values(v: float, m: float = 100.0):
	value = v
	max_value = m
	queue_redraw()

func _draw():
	var r = Rect2(Vector2.ZERO, size)
	var bg = StyleBoxFlat.new()
	bg.bg_color = back_color
	bg.border_color = border_color
	bg.set_border_width_all(2)
	bg.set_corner_radius_all(radius)
	draw_style_box(bg, r)
	var ratio = clampf(value / max_value, 0.0, 1.0)
	if ratio > 0.001:
		var inner = Rect2(4, 4, maxf((size.x - 8) * ratio, 4), size.y - 8)
		var fg = StyleBoxFlat.new()
		fg.bg_color = fill_color
		fg.set_corner_radius_all(max(radius - 3, 2))
		draw_style_box(fg, inner)
		var hl = StyleBoxFlat.new()
		hl.bg_color = Color(1, 1, 1, 0.28)
		hl.set_corner_radius_all(2)
		draw_style_box(hl, Rect2(inner.position.x + 2, inner.position.y + 2, maxf(inner.size.x - 4, 2), inner.size.y * 0.28))
	if flash > 0.0:
		var fl = StyleBoxFlat.new()
		fl.bg_color = Color(1, 1, 1, 0.30 * flash)
		fl.set_corner_radius_all(radius)
		draw_style_box(fl, r)

func _process(delta):
	if flash > 0.0:
		flash = maxf(0.0, flash - delta * 5.0)
		queue_redraw()
