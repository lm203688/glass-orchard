extends SceneTree
## Pure rules, content, save/load and solvability checks for The Glass Orchard.

const Data = preload("res://scripts/data.gd")
const MatchState = preload("res://scripts/match_state.gd")
const MetaState = preload("res://scripts/meta_state.gd")

var checks := 0
var failures := 0


func check(cond: bool, label: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		print("FAIL ", label)


func _initialize() -> void:
	_test_data()
	_test_initial_board_and_determinism()
	_test_invalid_and_valid_swaps()
	_test_match_rules_and_specials()
	_test_goals_and_retry()
	_test_chapter_choices_and_endings()
	_test_save_load_and_corruption()
	_test_meta_settings_and_endings()
	_test_all_levels_greedy()
	print("RULES ", "PASS" if failures == 0 else "FAIL", " ", checks, " checks, ", failures, " failures")
	quit(0 if failures == 0 else 1)


func _test_data() -> void:
	check(Data.chapter_count() == 6, "six chapters")
	check(Data.TILE_ORDER.size() == 6, "six tile kinds")
	check(Data.CHARACTERS.size() == 4, "four named characters")
	check(Data.CHARACTERS.has("mara") and Data.CHARACTERS.has("nell") and Data.CHARACTERS.has("tomas") and Data.CHARACTERS.has("elias"), "four cast ids")
	check(Data.ENDINGS.has("open") and Data.ENDINGS.has("sealed"), "two endings")
	for ci in range(Data.chapter_count()):
		var ch: Dictionary = Data.CHAPTERS[ci]
		check(ch.has("num") and ch.has("title") and ch.has("room"), "chapter core fields %d" % ci)
		check(ch["intro"].size() >= 3, "intro lines %d" % ci)
		check(ch["levels"].size() == 5, "five levels chapter %d" % ci)
		check(ch["choice"].has("left") and ch["choice"].has("right"), "choice options %d" % ci)
		check(ch["choice"]["left"]["id"] == "open" and ch["choice"]["right"]["id"] == "seal", "choice ids %d" % ci)
		check(ch["outro"].has("open") and ch["outro"].has("seal"), "outro branches %d" % ci)
		for line in ch["intro"]:
			check(Data.CHARACTERS.has(str(line[0])), "intro speaker valid %d" % ci)
		for li in range(5):
			var lv: Dictionary = ch["levels"][li]
			check(lv.has("name") and lv.has("moves") and lv.has("goals") and lv.has("line"), "level fields %d-%d" % [ci, li])
			check(int(lv["moves"]) >= 18 and int(lv["moves"]) <= 30, "level moves range %d-%d" % [ci, li])
			check(lv["goals"].size() >= 2 and lv["goals"].size() <= 3, "goal count %d-%d" % [ci, li])
			for kind in lv["goals"].keys():
				check(Data.TILES.has(str(kind)), "goal kind valid %d-%d" % [ci, li])
				check(int(lv["goals"][kind]) >= 5 and int(lv["goals"][kind]) <= 10, "goal value range %d-%d" % [ci, li])
			var ln: Array = lv["line"]
			check(Data.CHARACTERS.has(str(ln[0])), "level line speaker %d-%d" % [ci, li])
	total_levels_check()


func total_levels_check() -> void:
	check(Data.chapter_count() * Data.LEVELS_PER_CHAPTER == 30, "30 total levels")


func _test_initial_board_and_determinism() -> void:
	var a = MatchState.new()
	var b = MatchState.new()
	a.start_level(0, 0, 0)
	b.start_level(0, 0, 0)
	check(a.board.size() == 64, "board 64 cells")
	check(a.find_matches().is_empty(), "initial board has no matches")
	check(a.has_valid_move(), "initial board has a valid move")
	check(a.moves_left == 22, "first level moves")
	check(a.goals.size() == 2, "first level two goals")
	check(a.board == b.board and a.rng_state == b.rng_state, "deterministic initial board")
	var hint = a.find_hint()
	check(hint.size() == 2, "hint returns a pair")
	if hint.size() == 2:
		check(MatchState.is_adjacent(hint[0], hint[1]), "hint pair adjacent")
	check(a.cell_tile_type(0) >= 0 and a.cell_tile_type(0) < 6, "cell tile valid")
	check(a.tile_kind(0) == Data.TILE_ORDER[a.cell_tile_type(0)], "tile kind lookup")
	check(a.current_level_number() == 1 and a.total_levels() == 30, "level numbering")
	check(not a.is_finished() and not a.is_last_chapter(), "fresh state flags")


func _test_invalid_and_valid_swaps() -> void:
	var st = MatchState.new()
	st.start_level(0, 0, 0)
	var before: Array = st.board.duplicate()
	var res: Dictionary = st.swap_cells(0, 63)
	check(res["result"] == "not_adjacent", "non-adjacent rejected")
	check(st.board == before and st.moves_left == 22, "non-adjacent leaves state")
	# Find a same-kind adjacent pair or force an invalid swap candidate.
	res = st.swap_cells(0, 1)
	if int(before[0]) != int(before[1]):
		check(res["result"] == "invalid", "no-match swap rejected")
		check(st.board == before and st.moves_left == 22, "invalid swap leaves board and moves")
	else:
		check(res["result"] != "not_adjacent", "equal-kind pair handled")
	var hint = st.find_hint()
	check(hint.size() == 2, "valid hint exists")
	if hint.size() == 2:
		var hint_res: Dictionary = st.swap_cells(hint[0], hint[1])
		check(str(hint_res["result"]) in ["ok", "level_complete", "out_of_moves"], "hint swap accepted")
		check(st.moves_left == 21, "valid swap costs one move")
		check(st.total_swaps == 1, "swap counter increments")
	check(st.board.size() == 64, "board stays full after collapse")
	check(not st.board.has(-1), "no holes after refill")
	# tap_cell selection flow.
	st.start_level(0, 0, 0)
	var sel = st.tap_cell(0)
	check(sel["result"] == "selected" and st.selected == 0, "tap selects")
	var des = st.tap_cell(0)
	check(des["result"] == "deselected" and st.selected == -1, "tap again deselects")
	st.tap_cell(0)
	var nonadj = st.tap_cell(10)
	check(nonadj["result"] == "selected" and st.selected == 10, "tap far cell reselects")


func _test_match_rules_and_specials() -> void:
	var st = MatchState.new()
	st.start_level(0, 0, 0)
	# Base 4-colour pattern with no matches.
	st.board.clear()
	for i in range(64):
		var r := i / 8
		var c := i % 8
		st.board.append((r * 2 + c) % 4)
	check(st.find_matches().is_empty(), "pattern board has no matches")
	# Horizontal 4 -> entire row cleared.
	for c in range(4):
		st.board[24 + c] = 5
	var m4 = st.find_matches()
	check(m4.size() == 8, "horizontal four clears full row")
	for c in range(8):
		check(m4.has(24 + c), "row cell included")
	# Vertical 4 -> entire column cleared.
	st.board.clear()
	for i in range(64):
		st.board.append(((i / 8) * 2 + (i % 8)) % 4)
	for r in range(4):
		st.board[r * 8 + 2] = 5
	var v4 = st.find_matches()
	check(v4.size() == 8, "vertical four clears full column")
	for r in range(8):
		check(v4.has(r * 8 + 2), "column cell included")
	# Horizontal 5 -> every tile of that kind clears.
	st.board.clear()
	for i in range(64):
		st.board.append(((i / 8) * 2 + (i % 8)) % 4)
	for c in range(5):
		st.board[16 + c] = 5
	# Also seed another 5 far away to prove kind-clear.
	st.board[59] = 5
	var m5 = st.find_matches()
	check(m5.has(59), "five-match clears same kind elsewhere")
	# Collected counting and collapse.
	st.start_level(0, 0, 0)
	st.collected = {"glass": 0, "leaf": 0}
	var three := [0, 1, 2]
	st.board[0] = 0
	st.board[1] = 0
	st.board[2] = 0
	var applied := st._apply_matches(three)
	check(applied == 3, "apply matches returns count")
	check(int(st.collected["glass"]) == 3, "collected counts cleared kind")
	check(st.board[0] == -1 and st.board[1] == -1 and st.board[2] == -1, "matched cells emptied")
	st._collapse_and_refill()
	check(st.board.size() == 64 and not st.board.has(-1), "collapse refills board")
	# No valid move triggers shuffle.
	st.start_level(0, 0, 0)
	for i in range(64):
		st.board[i] = i % 2
	st._shuffle_board()
	check(st.has_valid_move(), "shuffle restores a playable board")
	check(st.find_matches().is_empty(), "shuffled board starts match-free")


func _test_goals_and_retry() -> void:
	var st = MatchState.new()
	st.start_level(0, 0, 0)
	check(not st.is_goal_met(), "fresh level goal unmet")
	st.collected = {"glass": 6, "leaf": 5}
	check(not st.is_goal_met(), "partial goal unmet")
	check(st.remaining("leaf") == 1, "remaining count")
	st.collected["leaf"] = 6
	check(st.is_goal_met(), "goal met at target")
	st.collected["glass"] = 99
	check(st.goal_progress_text().contains("6/6"), "progress text clamps collected")
	# out_of_moves when last move fails to meet goal.
	st.start_level(0, 0, 3)
	st.moves_left = 1
	var hint = st.find_hint()
	var r: Dictionary = st.swap_cells(hint[0], hint[1])
	check(r["result"] == "out_of_moves", "last move without goal is out_of_moves")
	check(st.moves_left == 0, "moves exhausted")
	st.retry_level()
	check(st.moves_left == 22 and not st.level_complete and st.board.size() == 64, "retry restores level")
	# Level complete via real swap: set goals near completion.
	st.start_level(0, 0, 0)
	st.goals = {"glass": 1, "leaf": 0}
	st.collected = {"glass": 0, "leaf": 0}
	hint = st.find_hint()
	r = st.swap_cells(hint[0], hint[1])
	check(r["result"] == "level_complete", "meeting goal reports level_complete")
	check(st.level_complete, "level_complete flag set")
	var before_level: int = int(st.level_index)
	check(st.advance_level() == false, "advance level before chapter end")
	check(st.level_index == before_level + 1, "level index increments")
	# Chapter-end advance.
	for _i in range(4):
		st.level_complete = true
		st.advance_level()
	check(st.level_index == 4, "at final level index")
	st.level_complete = true
	check(st.advance_level() == true, "fifth level ends chapter")
	check(st.chapter_complete, "chapter_complete set")


func _test_chapter_choices_and_endings() -> void:
	var st = MatchState.new()
	st.start_level(0, 0, 0)
	check(st.choose("open") == "invalid", "cannot choose mid-chapter")
	# Complete first chapter.
	for _i in range(4):
		st.level_complete = true
		st.advance_level()
	st.level_complete = true
	st.advance_level()
	check(st.chapter_complete, "chapter ready for choice")
	check(st.choose("bogus") == "invalid", "invalid choice id rejected")
	check(st.choose("open") == "chosen", "open choice accepted")
	check(st.choice_made() and st.open_count() == 1, "choice recorded")
	check(st.choose("seal") == "invalid", "cannot choose twice")
	check(st.advance_after_choice() == "next_chapter", "moves to next chapter")
	check(st.chapter_index == 1 and not st.chapter_complete and st.level_index == 0, "next chapter fresh")
	# Finish remaining chapters choosing open 3 more times and seal 2 -> total open 4 -> open ending.
	var pattern := ["open", "open", "seal", "seal", "open"]
	for choice_id in pattern:
		for _i in range(4):
			st.level_complete = true
			st.advance_level()
		st.level_complete = true
		st.advance_level()
		var got: String = st.choose(choice_id)
		if st.is_last_chapter():
			check(got == "open", "four opens yield open ending")
		else:
			check(got == "chosen", "choice accepted")
			st.advance_after_choice()
	check(st.ending == "open" and st.is_finished(), "open ending reached")
	check(st.advance_after_choice() == "ending", "ending advance stays ending")
	check(st.open_count() == 4, "open count four")
	# Sealed ending path with 3 opens.
	st.start_new_game()
	for ci in range(6):
		for _i in range(4):
			st.level_complete = true
			st.advance_level()
		st.level_complete = true
		st.advance_level()
		var cid := "open" if ci < 3 else "seal"
		var res: String = st.choose(cid)
		if ci < 5:
			st.advance_after_choice()
		else:
			check(res == "sealed", "three opens yield sealed ending")
	check(st.ending == "sealed" and st.is_finished(), "sealed ending reached")
	st.start_new_game()
	check(st.chapter_index == 0 and st.level_index == 0 and st.choices.is_empty() and st.ending == "", "new game resets")


func _test_save_load_and_corruption() -> void:
	var st = MatchState.new()
	st.start_level(0, 0, 0)
	var hint = st.find_hint()
	st.swap_cells(hint[0], hint[1])
	var blob: Dictionary = st.serialize()
	var copy = MatchState.new()
	check(copy.load_dict(blob), "load valid blob")
	check(copy.board == st.board and copy.moves_left == st.moves_left, "board and moves roundtrip")
	check(copy.collected == st.collected and copy.goals == st.goals, "goals roundtrip")
	check(copy.chapter_index == st.chapter_index and copy.level_index == st.level_index, "indices roundtrip")
	check(copy.rng_state == st.rng_state and copy.total_swaps == st.total_swaps, "history roundtrip")
	# Pending chapter choice roundtrip.
	st.start_level(0, 0, 0)
	for _i in range(4):
		st.level_complete = true
		st.advance_level()
	st.level_complete = true
	st.advance_level()
	var pending: Dictionary = st.serialize()
	var c2 = MatchState.new()
	check(c2.load_dict(pending), "load pending choice")
	check(c2.chapter_complete and not c2.choice_made(), "pending choice preserved")
	check(c2.choose("seal") == "chosen", "choice works after load")
	var pending2: Dictionary = c2.serialize()
	var c3 = MatchState.new()
	c3.load_dict(pending2)
	check(c3.chapter_complete and c3.choice_made() and c3.choices[0] == "seal", "made choice preserved")
	# Corrupt save clamps.
	var c4 = MatchState.new()
	check(c4.load_dict({"chapter_index": 99, "level_index": -5, "moves_left": 9999, "board": [9, 9], "choices": ["bad", "open"], "ending": "nope"}), "corrupt dict loads")
	check(c4.chapter_index == 5 and c4.level_index == 0, "chapter and level clamped")
	check(c4.board.size() == 64 and c4.moves_left <= 30, "corrupt board regenerated and moves clamped")
	check(c4.ending == "" and c4.choices.size() <= 1, "corrupt ending ignored")
	check(not MatchState.new().load_dict("not a dict"), "string save rejected")


func _test_meta_settings_and_endings() -> void:
	var path := "user://glass_rules_meta_test.json"
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var meta = MetaState.new(path)
	check(meta.get_setting("sound_on") == true, "sound default on")
	check(meta.get_setting("reduce_motion") == false, "motion default off")
	meta.set_setting("high_contrast", true)
	meta.set_setting("large_text", true)
	meta.set_setting("sound_on", false)
	meta.mark_character("mara")
	meta.mark_ending("open")
	var st = MatchState.new()
	meta.save_progress(st)
	var meta2 = MetaState.new(path)
	meta2.load_save()
	check(meta2.get_setting("high_contrast") == true, "high contrast persisted")
	check(meta2.get_setting("large_text") == true, "large text persisted")
	check(meta2.get_setting("sound_on") == false, "sound persisted")
	check(meta2.seen_characters.has("mara") and meta2.has_ending("open"), "character and ending persisted")
	check(meta2.has_progress() and meta2.load_progress().has("board"), "progress persisted")
	meta2.reset_all()
	check(meta2.get_setting("high_contrast") == false and not meta2.has_progress(), "reset clears state")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _score_swap(st, a: int, b: int) -> int:
	var ta: int = st.board[a]
	var tb: int = st.board[b]
	st.board[a] = tb
	st.board[b] = ta
	var m: Array = st.find_matches()
	st.board[a] = ta
	st.board[b] = tb
	if m.is_empty():
		return -1
	var score := 0
	for idx in m:
		var kind: String = Data.TILE_ORDER[int(st.board[idx])]
		if st.goals.has(kind) and int(st.collected[kind]) < int(st.goals[kind]):
			score += 10
	score += m.size()
	return score


func _solve_level(ci: int, li: int) -> bool:
	var st = MatchState.new()
	st.start_level(ci, li, 0)
	var guard := 0
	while not st.level_complete and st.moves_left > 0 and guard < 80:
		guard += 1
		var best_a := -1
		var best_b := -1
		var best := -1
		for r in range(8):
			for c in range(8):
				var i := r * 8 + c
				if c + 1 < 8:
					var s1 := _score_swap(st, i, i + 1)
					if s1 > best:
						best = s1; best_a = i; best_b = i + 1
				if r + 1 < 8:
					var s2 := _score_swap(st, i, i + 8)
					if s2 > best:
						best = s2; best_a = i; best_b = i + 8
		if best_a < 0:
			st._shuffle_board()
			continue
		st.swap_cells(best_a, best_b)
	return st.level_complete


func _test_all_levels_greedy() -> void:
	for ci in range(Data.chapter_count()):
		for li in range(Data.LEVELS_PER_CHAPTER):
			var ok := _solve_level(ci, li)
			check(ok, "greedy solver clears level %d-%d" % [ci + 1, li + 1])
