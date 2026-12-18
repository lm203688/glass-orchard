extends Control
## Title emblem: a glass pear inside a brass ring with one mint leaf.

var anim_time := 0.0
var reduce_motion := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(116, 116)


func _process(delta: float) -> void:
	if reduce_motion:
		return
	anim_time += delta
	queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	var pulse := 1.0 + (sin(anim_time * 1.8) * 0.04 if not reduce_motion else 0.0)
	for r in [52.0, 42.0, 31.0]:
		draw_circle(c, r * pulse, Color(0.72, 0.88, 0.78, 0.02 + (52.0 - r) * 0.0016))
	# Brass ring.
	draw_arc(c, 47.0, 0, TAU, 48, Color(0.82, 0.66, 0.38, 0.86), 2.0, true)
	draw_arc(c, 42.5, 0, TAU, 48, Color(0.95, 0.82, 0.54, 0.32), 1.0, true)
	# Glass pear.
	var pear_c := c + Vector2(1, 8)
	for r in [30.0, 22.0]:
		draw_circle(pear_c, r, Color(0.62, 0.88, 0.80, 0.10))
	draw_circle(pear_c + Vector2(0, 8), 16.5, Color(0.58, 0.84, 0.78, 0.92))
	draw_circle(pear_c + Vector2(0, -6), 11.0, Color(0.64, 0.88, 0.82, 0.92))
	draw_arc(pear_c + Vector2(-3, 4), 12.0, PI * 0.78, PI * 1.12, 10, Color(0.92, 1.0, 0.96, 0.75), 1.6, true)
	draw_arc(pear_c + Vector2(6, 9), 10.0, -0.2, 0.6, 8, Color(0.94, 0.98, 0.88, 0.40), 1.2, true)
	# Stem and leaf.
	draw_line(c + Vector2(1, -18), c + Vector2(5, -29), Color(0.46, 0.32, 0.18), 2.4, true)
	var leaf := PackedVector2Array([
		c + Vector2(4, -27), c + Vector2(16, -34), c + Vector2(26, -28),
		c + Vector2(17, -21), c + Vector2(7, -23),
	])
	draw_colored_polygon(leaf, Color(0.55, 0.78, 0.48))
	draw_line(c + Vector2(6, -26), c + Vector2(22, -29), Color(0.28, 0.46, 0.24, 0.8), 1.0, true)
	# Tiny amber fruit glints.
	for p in [Vector2(-24, 10), Vector2(25, 18), Vector2(19, -8)]:
		draw_circle(c + p, 2.2, Color(0.95, 0.70, 0.38, 0.88))
