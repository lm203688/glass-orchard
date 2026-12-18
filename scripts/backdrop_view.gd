extends Control
## Full-screen atmospheric backdrop: rain over a cliff-side glasshouse,
## warm lantern light and climbing vines.

var anim_time := 0.0
var reduce_motion := false
var high_contrast := false
var tint := Color(0.52, 0.74, 0.70)
var glow := Color(0.86, 0.72, 0.42)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if reduce_motion:
		return
	anim_time += delta
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w < 2.0 or h < 2.0:
		return
	# Deep dusk sky gradient.
	for i in range(24):
		var t := float(i) / 23.0
		var c := Color(0.032, 0.050, 0.058).lerp(Color(0.075, 0.115, 0.125), t)
		draw_rect(Rect2(0, h * 0.62 * t, w, h * 0.62 / 24.0 + 1.0), c)
	# Cloud bars.
	for i in range(5):
		var drift := sin(anim_time * 0.12 + i * 1.3) * 12.0 if not reduce_motion else 0.0
		var cx := fmod(w * (0.05 + i * 0.22) + drift, w + 120.0) - 60.0
		var cy := h * (0.06 + 0.035 * (i % 3))
		draw_rect(Rect2(cx, cy, w * (0.24 + 0.06 * (i % 2)), 12.0), Color(0.12, 0.18, 0.20, 0.32))
	# Distant cliff.
	draw_colored_polygon(PackedVector2Array([
		Vector2(0, h * 0.50), Vector2(w * 0.18, h * 0.44), Vector2(w * 0.36, h * 0.48),
		Vector2(w * 0.55, h * 0.52), Vector2(w * 0.64, h * 0.66), Vector2(0, h * 0.66),
	]), Color(0.04, 0.065, 0.072))
	# Glasshouse skeleton rising on the right cliff.
	_glasshouse(Vector2(w * 0.76, h * 0.51), h * 0.20, w)
	# Misty valley below.
	draw_rect(Rect2(0, h * 0.63, w, h * 0.37), Color(0.028, 0.060, 0.068))
	for i in range(12):
		var yy := h * 0.64 + i * h * 0.018
		var ph := anim_time * 0.35 + i * 0.9 if not reduce_motion else i * 0.9
		var x := -20.0
		while x < w + 20.0:
			var seg := 46.0 + (i % 3) * 16.0
			var y1 := yy + sin(x * 0.03 + ph) * 2.2
			var y2 := yy + sin((x + seg) * 0.03 + ph + 0.7) * 2.2
			draw_line(Vector2(x, y1), Vector2(x + seg, y2), Color(tint.r, tint.g, tint.b, 0.07), 1.1, true)
			x += seg + 24.0
	# Rain streaks.
	if not reduce_motion:
		for i in range(44):
			var rx := fmod(i * 73.0 + anim_time * 70.0, w + 36.0) - 18.0
			var ry := fmod(i * 127.0 + anim_time * 260.0, h * 0.78)
			draw_line(Vector2(rx, ry), Vector2(rx - 4.0, ry + 14.0), Color(0.70, 0.84, 0.86, 0.075), 1.0, true)
	# Vines framing the glass.
	for side in [0, 1]:
		var bx := 0.0 if side == 0 else w
		var dir := 1.0 if side == 0 else -1.0
		draw_line(Vector2(bx, h * 0.25), Vector2(bx + dir * w * 0.16, h * 0.92), Color(0.12, 0.22, 0.16, 0.85), 2.0, true)
		for k in range(7):
			var t := float(k) / 6.0
			var p := Vector2(bx + dir * w * 0.16 * t, h * (0.27 + 0.64 * t))
			var wob := sin(anim_time * 0.6 + k + side) * 2.0 if not reduce_motion else 0.0
			draw_circle(p + Vector2(dir * 5.0 + wob, -3.0), 4.2, Color(0.19, 0.34, 0.22, 0.8))
			draw_circle(p + Vector2(-dir * 4.0 + wob, 4.0), 3.4, Color(0.15, 0.28, 0.19, 0.72))
	# Warm lantern pool near the bottom.
	var pool := Vector2(w * 0.18, h * 0.90)
	for r in [150.0, 92.0, 42.0]:
		draw_circle(pool, r, Color(glow.r, glow.g, glow.b, 0.018))
	# Foreground soil strip.
	draw_rect(Rect2(0, h * 0.90, w, h * 0.10), Color(0.042, 0.036, 0.028, 0.92))
	draw_rect(Rect2(0, h * 0.90, w, 2.0), Color(0.24, 0.20, 0.14, 0.85))
	if high_contrast:
		draw_rect(Rect2(0, 0, w, h), Color(0.02, 0.04, 0.05, 0.18))


func _glasshouse(base: Vector2, th: float, w: float) -> void:
	# A peaked conservatory silhouette with warm panes.
	var half := th * 1.55
	var top := base.y - th
	var ridge := Vector2(base.x, top - th * 0.72)
	var body := PackedVector2Array([
		Vector2(base.x - half, base.y), Vector2(base.x - half, top),
		ridge, Vector2(base.x + half, top), Vector2(base.x + half, base.y),
	])
	draw_colored_polygon(body, Color(0.055, 0.078, 0.082))
	# Lit panes.
	for i in range(4):
		var px := base.x - half + th * 0.28 + i * th * 0.68
		var py := top - th * 0.02 + (i % 2) * th * 0.10
		draw_rect(Rect2(px, py, th * 0.40, th * 0.44), Color(glow.r, glow.g, glow.b, 0.16))
		draw_line(Vector2(px + th * 0.20, py), Vector2(px + th * 0.20, py + th * 0.44), Color(0.04, 0.06, 0.065, 0.9), 1.6)
	# Glass ribs.
	for i in range(5):
		var t := float(i) / 4.0
		var bx := base.x - half + t * half * 2.0
		draw_line(Vector2(bx, base.y), Vector2(lerpf(ridge.x - half, ridge.x + half, t), ridge.y), Color(0.17, 0.24, 0.23, 0.9), 1.4, true)
	draw_line(Vector2(base.x - half, top), Vector2(base.x + half, top), Color(0.20, 0.27, 0.25, 0.9), 2.0)
	# Dome finial.
	draw_circle(ridge, 3.2, Color(glow.r, glow.g, glow.b, 0.85))
	for r in [th * 0.36, th * 0.68]:
		draw_circle(ridge, r, Color(glow.r, glow.g, glow.b, 0.035))
