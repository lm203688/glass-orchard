extends Control
## Procedural 8x8 match-three board. Handles tap-select and drag-swap.

signal tile_pressed(index: int)
signal drag_swap_requested(a: int, b: int)

const Data = preload("res://scripts/data.gd")

var state = null
var hint_cells: Array = []
var anim_time := 0.0
var reduce_motion := false
var high_contrast := false
var press_index := -1
var press_pos := Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true


func _process(delta: float) -> void:
	if reduce_motion:
		return
	anim_time += delta
	queue_redraw()


func _grid_rect() -> Rect2:
	var pad := 4.0
	var side := minf(size.x, size.y) - pad * 2.0
	side = maxf(side, 80.0)
	var origin := Vector2((size.x - side) * 0.5, (size.y - side) * 0.5)
	return Rect2(origin, Vector2(side, side))


func _cell_rect(index: int) -> Rect2:
	var gr := _grid_rect()
	var cell := gr.size.x / float(Data.BOARD_W)
	var r := index / Data.BOARD_W
	var c := index % Data.BOARD_W
	return Rect2(gr.position + Vector2(c * cell, r * cell), Vector2(cell, cell))


func _cell_at(pos: Vector2) -> int:
	var gr := _grid_rect()
	if not gr.has_point(pos):
		return -1
	var cell := gr.size.x / float(Data.BOARD_W)
	var c := int((pos.x - gr.position.x) / cell)
	var r := int((pos.y - gr.position.y) / cell)
	if c < 0 or c >= Data.BOARD_W or r < 0 or r >= Data.BOARD_H:
		return -1
	return r * Data.BOARD_W + c


func _gui_input(event: InputEvent) -> void:
	if state == null:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				press_index = _cell_at(mb.position)
				press_pos = mb.position
				if press_index >= 0:
					accept_event()
			else:
				if press_index < 0:
					return
				var release_index: int = _cell_at(mb.position)
				var moved: bool = mb.position.distance_to(press_pos) > maxf(10.0, _grid_rect().size.x / float(Data.BOARD_W) * 0.30)
				var start := press_index
				press_index = -1
				if moved and release_index >= 0 and release_index != start and _is_adj(start, release_index):
					drag_swap_requested.emit(start, release_index)
				elif release_index == start:
					tile_pressed.emit(start)
				accept_event()


func _is_adj(a: int, b: int) -> bool:
	var ar := a / Data.BOARD_W
	var ac := a % Data.BOARD_W
	var br := b / Data.BOARD_W
	var bc := b % Data.BOARD_W
	return absi(ar - br) + absi(ac - bc) == 1


func _draw() -> void:
	if size.x < 2.0 or size.y < 2.0:
		return
	var gr := _grid_rect()
	# Board frame and backing.
	draw_rect(Rect2(gr.position - Vector2(3, 3), gr.size + Vector2(6, 6)), Color(0.035, 0.055, 0.055, 0.97))
	draw_rect(Rect2(gr.position - Vector2(3, 3), gr.size + Vector2(6, 6)), Color(0.44, 0.38, 0.25, 0.9), false, 1.4)
	var cell := gr.size.x / float(Data.BOARD_W)
	for i in range(Data.CELL_COUNT):
		var r := i / Data.BOARD_W
		var c := i % Data.BOARD_W
		var cr := _cell_rect(i)
		var base := Color(0.075, 0.10, 0.10, 0.92) if (r + c) % 2 == 0 else Color(0.095, 0.125, 0.122, 0.92)
		draw_rect(cr.grow(-1.5), base)
		if state == null:
			continue
		var t: int = int(state.cell_tile_type(i))
		if t < 0:
			continue
		var kind: String = Data.TILE_ORDER[t]
		var col: Color = Data.TILES[kind]["color"]
		# Hover/selection/hint emphasis.
		if state.selected == i:
			draw_rect(cr.grow(-1.0), Color(1.0, 0.86, 0.52, 0.22))
			draw_rect(cr.grow(-1.0), Color(1.0, 0.88, 0.58, 0.92), false, 2.0)
		elif hint_cells.has(i):
			var pulse := 0.45 + (sin(anim_time * 4.0) * 0.18 if not reduce_motion else 0.0)
			draw_rect(cr.grow(-1.0), Color(0.96, 0.80, 0.42, 0.14))
			draw_rect(cr.grow(-1.0), Color(1.0, 0.84, 0.48, pulse), false, 1.8)
		_draw_tile(cr, kind, col, t)


func _draw_tile(cr: Rect2, kind: String, col: Color, t: int) -> void:
	var c := cr.get_center()
	var s := cr.size.x
	var bob := sin(anim_time * 1.5 + t * 1.1 + c.x * 0.02) * 0.7 if not reduce_motion else 0.0
	c.y += bob
	var r := s * 0.27
	var dark: Color = Data.TILES[kind]["dark"]
	# Soft backing glow.
	draw_circle(c, s * 0.40, Color(col.r, col.g, col.b, 0.055))
	match kind:
		"glass":
			draw_line(c + Vector2(1, -r * 1.05), c + Vector2(5, -r * 1.55), Color(0.45, 0.32, 0.18), 2.0, true)
			draw_circle(c + Vector2(0, r * 0.36), r * 0.78, col)
			draw_circle(c + Vector2(0, -r * 0.42), r * 0.52, col.lightened(0.10))
			draw_arc(c + Vector2(-r * 0.18, r * 0.12), r * 0.58, PI * 0.82, PI * 1.15, 8, Color(1, 1, 0.94, 0.75), 1.4, true)
			draw_circle(c + Vector2(r * 0.34, -r * 0.52), r * 0.12, Color(1, 1, 0.94, 0.55))
		"leaf":
			var pts := PackedVector2Array([
				c + Vector2(-r * 0.95, r * 0.55), c + Vector2(-r * 0.78, -r * 0.30),
				c + Vector2(-r * 0.10, -r * 0.82), c + Vector2(r * 0.72, -r * 0.46),
				c + Vector2(r * 0.92, r * 0.16), c + Vector2(r * 0.22, r * 0.72),
			])
			draw_colored_polygon(pts, col)
			draw_line(c + Vector2(-r * 0.72, r * 0.42), c + Vector2(r * 0.56, -r * 0.32), Color(0.90, 0.96, 0.78, 0.62), 1.6, true)
			draw_line(c + Vector2(-r * 0.18, r * 0.08), c + Vector2(-r * 0.08, -r * 0.42), Color(0.24, 0.42, 0.22, 0.55), 1.1, true)
			draw_line(c + Vector2(r * 0.18, -r * 0.08), c + Vector2(r * 0.44, -r * 0.36), Color(0.24, 0.42, 0.22, 0.55), 1.1, true)
		"berry":
			draw_line(c + Vector2(0, -r * 0.62), c + Vector2(r * 0.25, -r * 1.20), Color(0.38, 0.28, 0.16), 2.0, true)
			draw_circle(c + Vector2(-r * 0.40, r * 0.20), r * 0.54, col)
			draw_circle(c + Vector2(r * 0.42, r * 0.16), r * 0.52, col.darkened(0.08))
			draw_circle(c + Vector2(0, -r * 0.34), r * 0.56, col.lightened(0.06))
			draw_circle(c + Vector2(-r * 0.16, -r * 0.48), r * 0.14, Color(1, 0.92, 0.78, 0.60))
		"dew":
			var pts2 := PackedVector2Array([
				c + Vector2(0, -r * 1.05), c + Vector2(r * 0.52, -r * 0.10),
				c + Vector2(r * 0.64, r * 0.46), c + Vector2(r * 0.20, r * 0.92),
				c + Vector2(-r * 0.20, r * 0.92), c + Vector2(-r * 0.64, r * 0.46),
				c + Vector2(-r * 0.52, -r * 0.10),
			])
			draw_colored_polygon(pts2, col)
			draw_arc(c + Vector2(-r * 0.16, r * 0.24), r * 0.40, PI * 0.85, PI * 1.22, 8, Color(1, 1, 1, 0.65), 1.3, true)
			draw_circle(c + Vector2(r * 0.22, r * 0.30), r * 0.15, Color(0.90, 0.98, 1.0, 0.45))
		"bloom":
			for k in range(5):
				var a := TAU * float(k) / 5.0 - PI * 0.5
				draw_circle(c + Vector2(cos(a), sin(a)) * r * 0.55, r * 0.42, col)
			draw_circle(c, r * 0.30, Color(0.94, 0.78, 0.42))
			draw_circle(c, r * 0.13, Color(0.72, 0.48, 0.22))
		"bark":
			draw_circle(c, r * 0.86, dark)
			draw_circle(c, r * 0.68, col)
			draw_arc(c, r * 0.46, 0, TAU, 20, dark, 1.4, true)
			draw_arc(c + Vector2(0, r * 0.10), r * 0.22, 0, TAU, 14, dark, 1.2, true)
			draw_line(c + Vector2(-r * 0.82, -r * 0.25), c + Vector2(-r * 0.45, -r * 0.58), Color(0.90, 0.76, 0.58, 0.40), 1.2, true)
		_:
			draw_circle(c, r, col)
	if high_contrast:
		draw_rect(cr.grow(-2.0), Color(0.96, 0.90, 0.68, 0.34), false, 1.0)
