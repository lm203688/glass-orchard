extends RefCounted
## Pure, deterministic match-three board and story-progress rules.
## No UI, audio or file access lives here.

const Data = preload("res://scripts/data.gd")
const SAVE_VERSION := 1
const KINDS := 6

var chapter_index := 0
var level_index := 0
var chapter_complete := false
var level_complete := false
var board: Array = []
var selected := -1
var moves_left := 0
var goals := {}
var collected := {}
var choices: Array = []
var ending := ""
var rng_state := 1
var total_swaps := 0
var total_matches := 0
var total_cascades := 0
var last_result := ""


func _init() -> void:
	start_new_game()


func start_new_game() -> void:
	chapter_index = 0
	level_index = 0
	chapter_complete = false
	level_complete = false
	choices = []
	ending = ""
	total_swaps = 0
	total_matches = 0
	total_cascades = 0
	last_result = ""
	start_level(0, 0, 0)


func start_chapter(index: int) -> void:
	chapter_index = clampi(index, 0, Data.chapter_count() - 1)
	level_index = 0
	chapter_complete = false
	level_complete = false
	start_level(chapter_index, 0, 0)


func start_level(ci: int, li: int, seed_offset: int = 0) -> void:
	chapter_index = clampi(ci, 0, Data.chapter_count() - 1)
	level_index = clampi(li, 0, Data.LEVELS_PER_CHAPTER - 1)
	level_complete = false
	selected = -1
	last_result = ""
	var lv: Dictionary = Data.level(chapter_index, level_index)
	moves_left = int(lv["moves"])
	goals = {}
	var raw_goals: Dictionary = lv["goals"]
	for kind in raw_goals.keys():
		goals[kind] = int(raw_goals[kind])
	collected = {}
	for kind in goals.keys():
		collected[kind] = 0
	rng_state = 12345 + chapter_index * 1009 + level_index * 97 + seed_offset * 7919
	_build_fresh_board()


func current_chapter() -> Dictionary:
	return Data.chapter(chapter_index)


func current_level() -> Dictionary:
	return Data.level(chapter_index, level_index)


func current_level_number() -> int:
	return chapter_index * Data.LEVELS_PER_CHAPTER + level_index + 1


func total_levels() -> int:
	return Data.chapter_count() * Data.LEVELS_PER_CHAPTER


func is_last_chapter() -> bool:
	return chapter_index >= Data.chapter_count() - 1


func is_finished() -> bool:
	return ending != ""


func _rng_next() -> int:
	rng_state = (rng_state * 1664525 + 1013904223) & 0x7fffffff
	return rng_state


func _rand_tile() -> int:
	return absi(_rng_next()) % KINDS


func _build_fresh_board() -> void:
	board.clear()
	for i in range(Data.CELL_COUNT):
		board.append(0)
	var guard := 0
	while guard < 200:
		guard += 1
		_fill_initial()
		if has_valid_move():
			return
	# Deterministic fallback that is always playable.
	board.clear()
	for i in range(Data.CELL_COUNT):
		board.append((i / Data.BOARD_W + i % Data.BOARD_W) % KINDS)
	# Swapping two cells in row 0 creates a vertical/horizontal opportunity only
	# if needed; the state is still a valid board with no immediate matches.
	if not has_valid_move():
		board[0] = 1
		board[1] = 2
		board[8] = 2
		board[9] = 1


func _fill_initial() -> void:
	for i in range(Data.CELL_COUNT):
		board[i] = -1
	for i in range(Data.CELL_COUNT):
		var r := i / Data.BOARD_W
		var c := i % Data.BOARD_W
		var options: Array = []
		for t in range(KINDS):
			var bad := false
			if c >= 2 and board[i - 1] == t and board[i - 2] == t:
				bad = true
			if r >= 2 and board[i - Data.BOARD_W] == t and board[i - 2 * Data.BOARD_W] == t:
				bad = true
			if not bad:
				options.append(t)
		if options.is_empty():
			options = range(KINDS)
		board[i] = int(options[absi(_rng_next()) % options.size()])


func tile_kind(cell: int) -> String:
	if cell < 0 or cell >= board.size():
		return ""
	var t := int(board[cell])
	if t < 0 or t >= Data.TILE_ORDER.size():
		return ""
	return Data.TILE_ORDER[t]


func cell_tile_type(cell: int) -> int:
	if cell < 0 or cell >= board.size():
		return -1
	return int(board[cell])


static func is_adjacent(a: int, b: int) -> bool:
	if a < 0 or b < 0 or a >= Data.CELL_COUNT or b >= Data.CELL_COUNT:
		return false
	var ar := a / Data.BOARD_W
	var ac := a % Data.BOARD_W
	var br := b / Data.BOARD_W
	var bc := b % Data.BOARD_W
	return absi(ar - br) + absi(ac - bc) == 1


func _add_unique(out: Array, seen: Dictionary, idx: int) -> void:
	if idx < 0 or idx >= board.size() or int(board[idx]) < 0:
		return
	if not seen.has(idx):
		seen[idx] = true
		out.append(idx)


func find_matches() -> Array:
	var out: Array = []
	var seen := {}
	var kinds_to_clear := {}
	# Horizontal runs.
	for r in range(Data.BOARD_H):
		var c := 0
		while c < Data.BOARD_W:
			var idx := r * Data.BOARD_W + c
			var t := int(board[idx])
			var start := c
			c += 1
			while c < Data.BOARD_W and int(board[r * Data.BOARD_W + c]) == t:
				c += 1
			var length := c - start
			if t >= 0 and length >= 3:
				for k in range(start, c):
					_add_unique(out, seen, r * Data.BOARD_W + k)
				if length >= 4:
					for k in range(Data.BOARD_W):
						_add_unique(out, seen, r * Data.BOARD_W + k)
				if length >= 5:
					kinds_to_clear[t] = true
	# Vertical runs.
	for c in range(Data.BOARD_W):
		var r := 0
		while r < Data.BOARD_H:
			var idx := r * Data.BOARD_W + c
			var t := int(board[idx])
			var start := r
			r += 1
			while r < Data.BOARD_H and int(board[r * Data.BOARD_W + c]) == t:
				r += 1
			var length := r - start
			if t >= 0 and length >= 3:
				for k in range(start, r):
					_add_unique(out, seen, k * Data.BOARD_W + c)
				if length >= 4:
					for k in range(Data.BOARD_H):
						_add_unique(out, seen, k * Data.BOARD_W + c)
				if length >= 5:
					kinds_to_clear[t] = true
	if not kinds_to_clear.is_empty():
		for i in range(board.size()):
			var t := int(board[i])
			if t >= 0 and kinds_to_clear.has(t):
				_add_unique(out, seen, i)
	return out


func has_valid_move() -> bool:
	if board.size() != Data.CELL_COUNT:
		return false
	for r in range(Data.BOARD_H):
		for c in range(Data.BOARD_W):
			var i := r * Data.BOARD_W + c
			if c + 1 < Data.BOARD_W:
				if _swap_creates_match(i, i + 1):
					return true
			if r + 1 < Data.BOARD_H:
				if _swap_creates_match(i, i + Data.BOARD_W):
					return true
	return false


func _swap_creates_match(a: int, b: int) -> bool:
	var ta: int = board[a]
	var tb: int = board[b]
	if ta == tb:
		return false
	board[a] = tb
	board[b] = ta
	var ok := not find_matches().is_empty()
	board[a] = ta
	board[b] = tb
	return ok


func find_hint() -> Array:
	if board.size() != Data.CELL_COUNT:
		return []
	for r in range(Data.BOARD_H):
		for c in range(Data.BOARD_W):
			var i := r * Data.BOARD_W + c
			if c + 1 < Data.BOARD_W and _swap_creates_match(i, i + 1):
				return [i, i + 1]
			if r + 1 < Data.BOARD_H and _swap_creates_match(i, i + Data.BOARD_W):
				return [i, i + Data.BOARD_W]
	return []


func _collapse_and_refill() -> void:
	for c in range(Data.BOARD_W):
		var write_r := Data.BOARD_H - 1
		for r in range(Data.BOARD_H - 1, -1, -1):
			var v := int(board[r * Data.BOARD_W + c])
			if v >= 0:
				board[write_r * Data.BOARD_W + c] = v
				write_r -= 1
		while write_r >= 0:
			board[write_r * Data.BOARD_W + c] = _rand_tile()
			write_r -= 1


func _shuffle_board() -> void:
	var guard := 0
	while guard < 80:
		guard += 1
		_fill_initial()
		if find_matches().is_empty() and has_valid_move():
			return
	start_level(chapter_index, level_index, guard)


func _apply_matches(match_cells: Array) -> int:
	var count := match_cells.size()
	for idx in match_cells:
		var t := int(board[idx])
		if t >= 0:
			var kind: String = Data.TILE_ORDER[t]
			if collected.has(kind):
				collected[kind] = int(collected[kind]) + 1
			board[idx] = -1
	total_matches += count
	return count


func swap_cells(a: int, b: int) -> Dictionary:
	if level_complete or chapter_complete or is_finished():
		return {"result": "complete", "cascades": 0, "cleared": 0, "gained": {}}
	if not is_adjacent(a, b):
		return {"result": "not_adjacent", "cascades": 0, "cleared": 0, "gained": {}}
	if int(board[a]) == int(board[b]):
		return {"result": "invalid", "cascades": 0, "cleared": 0, "gained": {}}
	var ta: int = board[a]
	var tb: int = board[b]
	board[a] = tb
	board[b] = ta
	if find_matches().is_empty():
		board[a] = ta
		board[b] = tb
		return {"result": "invalid", "cascades": 0, "cleared": 0, "gained": {}}
	moves_left = max(0, moves_left - 1)
	total_swaps += 1
	selected = -1
	var cascades := 0
	var cleared := 0
	var before := collected.duplicate()
	while true:
		var m := find_matches()
		if m.is_empty():
			break
		cleared += _apply_matches(m)
		_collapse_and_refill()
		cascades += 1
		total_cascades += 1
		if cascades > 40:
			break
	var gained := {}
	for kind in collected.keys():
		gained[kind] = int(collected[kind]) - int(before.get(kind, 0))
	if is_goal_met():
		level_complete = true
		last_result = "level_complete"
		return {"result": "level_complete", "cascades": cascades, "cleared": cleared, "gained": gained}
	if moves_left <= 0:
		last_result = "out_of_moves"
		return {"result": "out_of_moves", "cascades": cascades, "cleared": cleared, "gained": gained}
	var shuffled := false
	if not has_valid_move():
		_shuffle_board()
		shuffled = true
	last_result = "ok"
	return {"result": "ok", "cascades": cascades, "cleared": cleared, "gained": gained, "shuffled": shuffled}


func tap_cell(index: int) -> Variant:
	if index < 0 or index >= board.size():
		return {"result": "invalid"}
	if level_complete or chapter_complete or is_finished():
		return {"result": "complete"}
	if selected < 0:
		selected = index
		return {"result": "selected", "index": index}
	if selected == index:
		selected = -1
		return {"result": "deselected"}
	if is_adjacent(selected, index):
		var from := selected
		var res := swap_cells(from, index)
		selected = -1
		return res
	selected = index
	return {"result": "selected", "index": index}


func retry_level() -> void:
	start_level(chapter_index, level_index, 0)


func is_goal_met() -> bool:
	for kind in goals.keys():
		if int(collected.get(kind, 0)) < int(goals[kind]):
			return false
	return true


func remaining(kind: String) -> int:
	return max(0, int(goals.get(kind, 0)) - int(collected.get(kind, 0)))


func goal_progress_text() -> String:
	var parts: Array = []
	for kind in goals.keys():
		parts.append("%s %d/%d" % [Data.TILES[kind]["short"], min(int(collected.get(kind, 0)), int(goals[kind])), int(goals[kind])])
	return "  ·  ".join(parts)


func advance_level() -> bool:
	## Call after the completion overlay. Returns true when the chapter just ended.
	if not level_complete:
		return false
	if level_index >= Data.LEVELS_PER_CHAPTER - 1:
		chapter_complete = true
		level_complete = false
		return true
	level_index += 1
	start_level(chapter_index, level_index, 0)
	return false


func choice_made() -> bool:
	return choices.size() > chapter_index


func choose(choice_id: String) -> String:
	if not chapter_complete or choice_made():
		return "invalid"
	if choice_id != "open" and choice_id != "seal":
		return "invalid"
	choices.append(choice_id)
	if is_last_chapter():
		ending = "open" if open_count() >= 4 else "sealed"
		return ending
	return "chosen"


func open_count() -> int:
	var n := 0
	for c in choices:
		if str(c) == "open":
			n += 1
	return n


func advance_after_choice() -> String:
	if ending != "":
		return "ending"
	if not chapter_complete or not choice_made():
		return "invalid"
	chapter_index += 1
	chapter_complete = false
	level_complete = false
	level_index = 0
	start_level(chapter_index, 0, 0)
	return "next_chapter"


func serialize() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"chapter_index": chapter_index,
		"level_index": level_index,
		"chapter_complete": chapter_complete,
		"level_complete": level_complete,
		"board": board.duplicate(),
		"moves_left": moves_left,
		"goals": goals.duplicate(),
		"collected": collected.duplicate(),
		"choices": choices.duplicate(),
		"ending": ending,
		"rng_state": rng_state,
		"total_swaps": total_swaps,
		"total_matches": total_matches,
		"total_cascades": total_cascades,
	}


func load_dict(raw: Variant) -> bool:
	if not (raw is Dictionary):
		return false
	var d: Dictionary = raw
	chapter_index = clampi(int(d.get("chapter_index", 0)), 0, Data.chapter_count() - 1)
	level_index = clampi(int(d.get("level_index", 0)), 0, Data.LEVELS_PER_CHAPTER - 1)
	chapter_complete = bool(d.get("chapter_complete", false))
	level_complete = bool(d.get("level_complete", false))
	ending = str(d.get("ending", ""))
	if ending != "" and not Data.ENDINGS.has(ending):
		ending = ""
	choices = []
	var raw_choices: Variant = d.get("choices", [])
	if raw_choices is Array:
		for c in raw_choices:
			if str(c) == "open" or str(c) == "seal":
				choices.append(str(c))
	if choices.size() > chapter_index + 1:
		choices.resize(chapter_index + 1)
	total_swaps = max(0, int(d.get("total_swaps", 0)))
	total_matches = max(0, int(d.get("total_matches", 0)))
	total_cascades = max(0, int(d.get("total_cascades", 0)))
	var lv: Dictionary = Data.level(chapter_index, level_index)
	goals = {}
	var raw_goals: Dictionary = lv["goals"]
	for kind in raw_goals.keys():
		goals[kind] = int(raw_goals[kind])
	collected = {}
	var raw_collected: Variant = d.get("collected", {})
	if raw_collected is Dictionary:
		for kind in goals.keys():
			collected[kind] = clampi(int(raw_collected.get(kind, 0)), 0, int(goals[kind]))
	else:
		for kind in goals.keys():
			collected[kind] = 0
	moves_left = clampi(int(d.get("moves_left", lv["moves"])), 0, int(lv["moves"]))
	rng_state = max(1, int(d.get("rng_state", 1)))
	var raw_board: Variant = d.get("board", [])
	var valid: bool = raw_board is Array and raw_board.size() == Data.CELL_COUNT
	if valid:
		for v in raw_board:
			if not (v is int or v is float) or int(v) < 0 or int(v) >= KINDS:
				valid = false
				break
	if valid:
		board = []
		for v in raw_board:
			board.append(int(v))
	else:
		start_level(chapter_index, level_index, 0)
	if level_complete or chapter_complete:
		# A completed level or a pending chapter choice is a transient UI state;
		# rebuild the board for that same level while preserving the flags.
		var keep_chapter_complete := chapter_complete
		start_level(chapter_index, level_index, 0)
		chapter_complete = keep_chapter_complete
		level_complete = false
	selected = -1
	return true
