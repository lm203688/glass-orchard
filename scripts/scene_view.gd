extends Control
## Procedural story stage: a glasshouse room vignette and paper-cut portraits.

const Data = preload("res://scripts/data.gd")

var left_id := "mara"
var right_id := "nell"
var active_speaker := ""
var chapter_index := 0
var anim_time := 0.0
var reduce_motion := false
var high_contrast := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true


func _process(delta: float) -> void:
	if reduce_motion:
		return
	anim_time += delta
	queue_redraw()


func set_cast(left: String, right: String, speaker: String = "") -> void:
	left_id = left
	right_id = right
	active_speaker = speaker
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w < 2.0 or h < 2.0:
		return
	var ch: Dictionary = Data.chapter(chapter_index)
	var tint: Color = ch["tint"]
	var accent: Color = ch["accent"]
	draw_rect(Rect2(0, 0, w, h), Color(0.04, 0.06, 0.07, 0.97))
	_room(w, h, tint, accent)
	# Vignette bands.
	draw_rect(Rect2(0, 0, w, h * 0.14), Color(0.015, 0.025, 0.035, 0.50))
	draw_rect(Rect2(0, h * 0.66, w, h * 0.34), Color(0.015, 0.025, 0.035, 0.42))
	# Portraits.
	var s := clampf(h / 138.0, 0.82, 1.12)
	if left_id == right_id:
		_draw_portrait(Vector2(w * 0.24, h * 0.38), s, left_id, active_speaker == left_id, accent)
	else:
		var lc := Vector2(w * 0.20, h * 0.38)
		var rc := Vector2(w * 0.80, h * 0.38)
		if active_speaker == left_id:
			_spot(lc, s, Color(accent.r, accent.g, accent.b, 0.12))
		elif active_speaker == right_id:
			_spot(rc, s, Color(accent.r, accent.g, accent.b, 0.12))
		_draw_portrait(lc, s, left_id, active_speaker == left_id, accent)
		_draw_portrait(rc, s, right_id, active_speaker == right_id, accent)
		if active_speaker == left_id:
			draw_rect(Rect2(w * 0.60, 0, w * 0.40, h * 0.76), Color(0.02, 0.03, 0.04, 0.38))
		elif active_speaker == right_id:
			draw_rect(Rect2(0, 0, w * 0.40, h * 0.76), Color(0.02, 0.03, 0.04, 0.38))
	# Frame lines.
	draw_line(Vector2(0, h - 1.0), Vector2(w, h - 1.0), Color(accent.r, accent.g, accent.b, 0.55), 1.0)
	draw_line(Vector2(0, 0), Vector2(w, 0), Color(accent.r, accent.g, accent.b, 0.40), 1.0)
	if high_contrast:
		draw_rect(Rect2(0, 0, w, h), Color(0.92, 0.85, 0.65, 0.75), false, 1.5)


func _room(w: float, h: float, tint: Color, accent: Color) -> void:
	# Rear glass wall.
	var wall_top := h * 0.08
	var wall_bot := h * 0.66
	for i in range(10):
		var t := float(i) / 9.0
		var c := Color(tint.r * 0.20, tint.g * 0.24, tint.b * 0.26).lerp(Color(tint.r * 0.42, tint.g * 0.46, tint.b * 0.48), t)
		draw_rect(Rect2(0, lerpf(wall_top, wall_bot, t), w, (wall_bot - wall_top) / 9.0 + 1.0), c)
	# Rain on the glass.
	if not reduce_motion:
		for i in range(18):
			var rx := fmod(i * 47.0 + anim_time * 22.0, w + 30.0) - 15.0
			var ry := wall_top + fmod(i * 59.0 + anim_time * 68.0, wall_bot - wall_top)
			draw_line(Vector2(rx, ry), Vector2(rx - 2.0, ry + 7.0), Color(0.84, 0.94, 0.96, 0.16), 1.0, true)
	# Glass mullions.
	var cols := 6
	for c in range(cols + 1):
		var x := w * c / cols
		draw_line(Vector2(x, wall_top), Vector2(x, wall_bot), Color(0.08, 0.12, 0.13, 0.85), 2.0)
	for r in range(4):
		var y := lerpf(wall_top, wall_bot, float(r) / 3.0)
		draw_line(Vector2(0, y), Vector2(w, y), Color(0.08, 0.12, 0.13, 0.75), 1.6)
	# Shelves with seed jars at edges.
	draw_rect(Rect2(0, wall_bot - 18.0, w * 0.26, 4.0), Color(0.22, 0.18, 0.12, 0.9))
	draw_rect(Rect2(w * 0.74, wall_bot - 18.0, w * 0.26, 4.0), Color(0.22, 0.18, 0.12, 0.9))
	for i in range(4):
		var jx := 6.0 + i * w * 0.055
		draw_rect(Rect2(jx, wall_bot - 32.0 + (i % 2) * 3.0, 9.0, 14.0), Color(0.44, 0.62, 0.56, 0.55))
		var jx2 := w * 0.78 + i * w * 0.05
		draw_rect(Rect2(jx2, wall_bot - 30.0 + ((i + 1) % 2) * 3.0, 8.0, 12.0), Color(accent.r, accent.g, accent.b, 0.45))
	# Low planting beds / foliage silhouettes.
	draw_rect(Rect2(0, wall_bot, w, h * 0.34), Color(0.05, 0.075, 0.06, 0.98))
	for i in range(9):
		var bx := w * (0.06 + i * 0.11)
		var bh := 12.0 + (i % 3) * 6.0
		draw_line(Vector2(bx, wall_bot + 8.0), Vector2(bx + sin(i * 1.4) * 5.0, wall_bot - bh), Color(0.17, 0.30, 0.20, 0.85), 1.6, true)
		draw_circle(Vector2(bx + sin(i * 1.4) * 5.0, wall_bot - bh), 4.2, Color(0.20, 0.36, 0.24, 0.78))
	# Hanging lantern.
	draw_line(Vector2(w * 0.50, wall_top), Vector2(w * 0.50, h * 0.19), Color(0.24, 0.20, 0.14), 1.8)
	for r in [22.0, 12.0]:
		draw_circle(Vector2(w * 0.50, h * 0.23), r, Color(accent.r, accent.g, accent.b, 0.05))
	draw_circle(Vector2(w * 0.50, h * 0.23), 4.2, Color(1.0, 0.86, 0.58, 0.95))
	# A thin branch of glass pears on the right pane.
	draw_line(Vector2(w * 0.64, wall_top + 4.0), Vector2(w * 0.72, wall_bot - 10.0), Color(0.16, 0.24, 0.20, 0.85), 2.0, true)
	for k in range(3):
		var p := Vector2(w * (0.66 + k * 0.022), wall_top + 18.0 + k * 18.0)
		draw_circle(p, 5.8, Color(0.58, 0.84, 0.78, 0.55))
		draw_circle(p + Vector2(1, -5), 4.0, Color(0.64, 0.88, 0.82, 0.55))


func _spot(center: Vector2, s: float, col: Color) -> void:
	draw_circle(center + Vector2(0, 10 * s), 44.0 * s, col)


func _ellipse(center: Vector2, rx: float, ry: float, col: Color, n: int = 22) -> void:
	var pts := PackedVector2Array()
	for i in range(n):
		var a := TAU * float(i) / float(n)
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, col)


func _draw_portrait(center: Vector2, s: float, character_id: String, active: bool, accent: Color) -> void:
	if not Data.CHARACTERS.has(character_id):
		return
	var ch: Dictionary = Data.CHARACTERS[character_id]
	var coat: Color = ch["coat"]
	var skin: Color = ch["skin"]
	var hair: Color = ch["hair"]
	var rim := accent if active else Color(0.40, 0.46, 0.44, 0.45)
	var cy := center.y + 6.0 * s
	# Shoulders / coat.
	var body_pts := PackedVector2Array([
		center + Vector2(-30, 48) * s, center + Vector2(-24, 26) * s,
		center + Vector2(-11, 17) * s, center + Vector2(11, 17) * s,
		center + Vector2(24, 26) * s, center + Vector2(30, 48) * s,
	])
	draw_colored_polygon(body_pts, coat)
	# Collar.
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(-11, 18) * s, center + Vector2(0, 30) * s,
		center + Vector2(11, 18) * s, center + Vector2(5, 16) * s,
		center + Vector2(-5, 16) * s,
	]), coat.lightened(0.16))
	# Neck.
	draw_rect(Rect2(center.x - 6.0 * s, center.y + 9.0 * s, 12.0 * s, 12.0 * s), skin.darkened(0.12))
	# Head.
	_ellipse(center + Vector2(0, -4.0 * s), 15.5 * s, 19.0 * s, skin)
	# Hair cap / character-specific silhouette.
	if character_id == "nell":
		_ellipse(center + Vector2(0, -14.0 * s), 18.0 * s, 13.0 * s, hair)
		draw_circle(center + Vector2(-14, -2) * s, 8.5 * s, hair)
		draw_circle(center + Vector2(14, -2) * s, 8.5 * s, hair)
		draw_circle(center + Vector2(0, -24) * s, 10.0 * s, hair)
	elif character_id == "mara":
		_ellipse(center + Vector2(0, -14.0 * s), 17.0 * s, 12.5 * s, hair)
		draw_line(center + Vector2(-14, -6) * s, center + Vector2(-12, 11) * s, hair, 5.0 * s, true)
		draw_line(center + Vector2(14, -6) * s, center + Vector2(12, 11) * s, hair, 5.0 * s, true)
	elif character_id == "tomas":
		_ellipse(center + Vector2(0, -17.0 * s), 17.0 * s, 9.0 * s, Color(0.20, 0.17, 0.12))
		draw_rect(Rect2(center.x - 21.0 * s, center.y - 14.0 * s, 42.0 * s, 5.0 * s), Color(0.16, 0.14, 0.10))
		draw_rect(Rect2(center.x - 12.0 * s, center.y - 10.0 * s, 24.0 * s, 3.5 * s), Color(0.16, 0.14, 0.10))
	else:
		_ellipse(center + Vector2(0, -13.0 * s), 16.5 * s, 12.0 * s, hair)
		draw_line(center + Vector2(-11, -10) * s, center + Vector2(-16, 4) * s, hair, 6.0 * s, true)
	# Face marks: eyes, brows, nose line, mouth.
	draw_circle(center + Vector2(-5.5, -3.0) * s, 1.5 * s, Color(0.14, 0.11, 0.10))
	draw_circle(center + Vector2(5.5, -3.0) * s, 1.5 * s, Color(0.14, 0.11, 0.10))
	draw_line(center + Vector2(-8.0, -7.0) * s, center + Vector2(-3.5, -7.6) * s, hair.darkened(0.15), 1.2 * s, true)
	draw_line(center + Vector2(8.0, -7.0) * s, center + Vector2(3.5, -7.6) * s, hair.darkened(0.15), 1.2 * s, true)
	draw_line(center + Vector2(0, -1.5) * s, center + Vector2(-1.2, 4.5) * s, skin.darkened(0.28), 1.1 * s, true)
	draw_line(center + Vector2(-4.0, 9.0) * s, center + Vector2(4.0, 9.0) * s, Color(0.36, 0.19, 0.17), 1.4 * s, true)
	# Active accent rim.
	draw_arc(center + Vector2(0, 2.0 * s), 38.0 * s, PI * 1.08, PI * 1.92, 18, Color(rim.r, rim.g, rim.b, 0.85 if active else 0.35), 2.0 if active else 1.2, true)
	if high_contrast:
		draw_arc(center + Vector2(0, 2.0 * s), 39.0 * s, 0, TAU, 28, Color(0.96, 0.90, 0.70, 0.8), 1.2, true)
