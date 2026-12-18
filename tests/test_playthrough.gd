extends SceneTree
## Drives the real Main scene through title, menus, thirty panes, both endings
## and all major overlays using the same handlers as touch input.

const Data = preload("res://scripts/data.gd")
const MatchState = preload("res://scripts/match_state.gd")

var checks := 0
var failures := 0
var main: Node


func check(cond: bool, label: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		print("FAIL ", label)


func _initialize() -> void:
	OS.set_environment("GLASS_TEST", "1")
	_run.call_deferred()


func _run() -> void:
	var path := "user://glass_test_save.json"
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	main = load("res://scenes/Main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	_test_title_and_overlays()
	_test_new_game_and_board_controls()
	_test_out_of_moves_and_retry()
	_test_full_campaign_open_ending()
	_test_continue_and_menu_settings()
	_test_restart_chapter_and_title()
	print("PLAYTHROUGH ", "PASS" if failures == 0 else "FAIL", " ", checks, " checks, ", failures, " failures")
	main.queue_free()
	await process_frame
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	quit(0 if failures == 0 else 1)


func _test_title_and_overlays() -> void:
	check(main.screen == "title", "starts on title")
	check(main.overlay_kind == "title", "title overlay open")
	check(main.scene_view.visible == false and main.board_view.visible == false, "gameplay hidden on title")
	check(main._title_cta_text() == "BEGIN THE RESTORATION", "fresh CTA")
	main._on_open_howto()
	check(main.overlay_kind == "howto", "howto opens")
	main._on_sub_back()
	check(main.overlay_kind == "title", "howto returns to title")
	main._on_open_characters()
	check(main.overlay_kind == "characters", "characters opens")
	check(main.overlay_vbox.get_child_count() >= 6, "characters has cards")
	main._on_sub_back()
	check(main.overlay_kind == "title", "characters returns to title")
	main._on_open_settings()
	check(main.overlay_kind == "settings", "settings opens")
	check(main.meta.get_setting("reduce_motion") == false, "motion default off")
	main._on_toggle_setting("reduce_motion")
	check(main.meta.get_setting("reduce_motion") == true, "reduce motion toggled")
	check(main.overlay_kind == "settings", "settings stays open")
	check(main.backdrop.reduce_motion == true and main.board_view.reduce_motion == true, "motion applied to views")
	main._on_toggle_setting("high_contrast")
	check(main.meta.get_setting("high_contrast") == true and main.backdrop.high_contrast == true, "high contrast applied")
	main._on_toggle_setting("large_text")
	check(main.meta.get_setting("large_text") == true, "large text toggled")
	main._on_toggle_setting("sound_on")
	check(main.meta.get_setting("sound_on") == false, "sound toggled off")
	main._on_toggle_setting("reduce_motion")
	main._on_toggle_setting("high_contrast")
	main._on_toggle_setting("large_text")
	main._on_toggle_setting("sound_on")
	check(main.meta.get_setting("sound_on") == true, "sound restored")
	main._on_sub_back()
	check(main.overlay_kind == "title", "settings returns to title")


func _test_new_game_and_board_controls() -> void:
	main._on_title_primary()
	check(main.screen == "game", "game screen after begin")
	check(main.state.chapter_index == 0 and main.state.level_index == 0, "state fresh")
	check(main.overlay_kind == "chapter_intro", "chapter intro opens")
	check(main.board_view.mouse_filter == Control.MOUSE_FILTER_IGNORE, "board locked during chapter intro")
	check(main.scene_view.visible == true and main.board_view.visible == true, "scene and board visible under intro")
	main._on_tile_pressed(0)
	check(main.state.selected == -1, "tap ignored while intro open")
	main._on_chapter_begin()
	check(main.overlay_kind == "", "intro closes")
	check(main.board_view.mouse_filter == Control.MOUSE_FILTER_STOP, "board unlocked")
	check(main.chapter_label.text.contains("CHAPTER I"), "header chapter label")
	check(main.goal_title_label.text == "A Latch Under Rain", "first level name shown")
	check(main.moves_label.text == "MOVES 22", "moves label shown")
	check(main.scene_view.left_id == "mara", "scene cast starts with mara")
	check(main.speaker_label.text == "MARA FINCH", "speaker label")
	# Selection, deselect, hint.
	main._on_tile_pressed(0)
	check(main.state.selected == 0, "tap selects tile")
	check(main.info_label.text.contains("Selected"), "selection info shown")
	main._on_tile_pressed(0)
	check(main.state.selected == -1, "second tap deselects")
	main._on_hint_pressed()
	check(main.board_view.hint_cells.size() == 2, "hint highlights pair")
	check(MatchState.is_adjacent(main.board_view.hint_cells[0], main.board_view.hint_cells[1]), "hint pair adjacent")
	# Invalid non-adjacent drag.
	var before_board: Array = main.state.board.duplicate()
	main._on_board_drag(0, 63)
	check(main.state.board == before_board, "non-adjacent drag ignored")
	check(main.last_result == "not_adjacent", "non-adjacent result recorded")
	_expect_overlay_closed()
	# Complete level 1 through real tile taps.
	_make_last_move_easy()
	var pair: Array = main.state.find_hint()
	main._on_tile_pressed(pair[0])
	check(main.state.selected == pair[0], "first tile selected")
	main._on_tile_pressed(pair[1])
	check(main.state.level_complete == true, "level complete via taps")
	check(main.overlay_kind == "level_complete", "level complete overlay")
	check(main.board_view.mouse_filter == Control.MOUSE_FILTER_IGNORE, "board locked under complete card")
	main._on_complete_next()
	check(main.overlay_kind == "", "complete card closes")
	check(main.state.level_index == 1, "advances to level 2")
	check(main.state.moves_left == 22, "new level full moves")
	check(main.goal_title_label.text == "The West Bed", "level 2 title shown")
	check(main.board_view.mouse_filter == Control.MOUSE_FILTER_STOP, "board unlocked for next level")


func _expect_overlay_closed() -> void:
	check(main.overlay_kind == "", "no overlay blocks board")


func _make_last_move_easy() -> void:
	# Inspect the hint swap, find the kind it clears, set that as the only
	# remaining goal so a genuine UI swap finishes the level in one move.
	var st = main.state
	var h: Array = st.find_hint()
	var a: int = int(h[0])
	var b: int = int(h[1])
	var ta: int = st.board[a]
	var tb: int = st.board[b]
	st.board[a] = tb
	st.board[b] = ta
	var matches: Array = st.find_matches()
	var kind: String = Data.TILE_ORDER[int(st.board[int(matches[0])])]
	st.board[a] = ta
	st.board[b] = tb
	st.goals = {kind: 1}
	st.collected = {kind: 0}
	main._refresh_game_ui()


func _test_out_of_moves_and_retry() -> void:
	var st = main.state
	st.moves_left = 1
	st.goals = {"bark": 99}
	st.collected = {"bark": 0}
	main._refresh_game_ui()
	var pair: Array = st.find_hint()
	main._on_tile_pressed(pair[0])
	main._on_tile_pressed(pair[1])
	check(main.overlay_kind == "out_of_moves", "out-of-moves overlay opens")
	check(st.moves_left == 0, "no moves left")
	main._on_retry()
	check(main.overlay_kind == "", "retry closes overlay")
	check(st.level_index == 1 and st.moves_left == 22 and not st.level_complete, "retry restores same level")
	check(main.board_view.mouse_filter == Control.MOUSE_FILTER_STOP, "board unlocked after retry")


func _finish_level_easy() -> void:
	_make_last_move_easy()
	var pair: Array = main.state.find_hint()
	main._on_tile_pressed(pair[0])
	main._on_tile_pressed(pair[1])
	if main.overlay_kind != "level_complete":
		# Fallback through drag signal if the board shifted.
		main._on_board_drag(pair[0], pair[1])
	check(main.overlay_kind == "level_complete", "level complete overlay")
	main._on_complete_next()


func _test_full_campaign_open_ending() -> void:
	# Finish chapter 1 (currently level 2).
	for _i in range(4):
		_finish_level_easy()
	check(main.overlay_kind == "choice", "chapter 1 choice opens after fifth level")
	check(main.state.chapter_complete, "state chapter complete")
	check(main.board_view.mouse_filter == Control.MOUSE_FILTER_IGNORE, "board locked under choice")
	main._on_choice("open")
	check(main.state.choice_made() and main.state.choices == ["open"], "open recorded")
	check(main.overlay_kind == "chapter_outro", "chapter outro opens")
	main._on_outro_continue()
	check(main.overlay_kind == "chapter_intro", "chapter 2 intro opens")
	check(main.state.chapter_index == 1 and main.state.level_index == 0, "chapter 2 loaded")
	main._on_chapter_begin()
	check(main.overlay_kind == "", "chapter 2 begins")
	check(main.scene_view.chapter_index == 1, "scene chapter updated")
	check(main.scene_view.left_id == "tomas" and main.scene_view.right_id == "mara" and main.scene_view.active_speaker == "tomas", "chapter 2 cast staged")
	# Chapters 2-6 with pattern open, open, open, seal, open -> 5 opens? Let's
	# choose open 4 total for the open ending: chapter 1 open + ch2 open + ch3 open + ch6 open.
	var choices := ["open", "open", "seal", "seal", "open"]
	for ci in range(1, 6):
		for _i in range(5):
			_finish_level_easy()
		check(main.overlay_kind == "choice", "chapter %d choice opens" % (ci + 1))
		var cid: String = choices[ci - 1]
		main._on_choice(cid)
		check(main.overlay_kind == "chapter_outro", "chapter %d outro opens" % (ci + 1))
		if ci < 5:
			main._on_outro_continue()
			check(main.overlay_kind == "chapter_intro", "next chapter intro")
			main._on_chapter_begin()
	check(main.state.ending == "open", "open ending computed")
	main._on_outro_continue()
	check(main.overlay_kind == "ending", "ending overlay opens")
	check(main.state.is_finished() == true, "state finished")
	var text_found := false
	for child in main.overlay_vbox.get_children():
		if child is Label and child.text.contains("THE ORCHARD OPENS"):
			text_found = true
	check(text_found, "open ending title shown")
	check(main.meta.has_ending("open"), "ending recorded in meta")
	main._on_ending_title()
	check(main.screen == "title" and main.overlay_kind == "title", "ending returns to title")
	check(main._title_cta_text() == "BEGIN AGAIN", "finished CTA changes")


func _test_continue_and_menu_settings() -> void:
	main._on_title_primary()
	check(main.screen == "game" and main.state.chapter_index == 0 and main.state.ending == "", "begin again resets state")
	check(main.overlay_kind == "chapter_intro", "new game shows chapter intro")
	main._on_chapter_begin()
	_finish_level_easy()
	check(main.state.level_index == 1, "progressed to level 2")
	main._on_menu_pressed()
	check(main.overlay_kind == "menu", "menu opens")
	check(main.board_view.mouse_filter == Control.MOUSE_FILTER_IGNORE, "board locked under menu")
	main._on_menu_settings()
	check(main.overlay_kind == "settings", "settings opens from menu")
	main._on_toggle_setting("reduce_motion")
	check(main.meta.get_setting("reduce_motion") == true, "motion toggled in game settings")
	main._on_toggle_setting("reduce_motion")
	main._on_sub_back()
	check(main.overlay_kind == "menu", "settings back to menu")
	main._on_resume()
	check(main.overlay_kind == "", "resume closes overlay")
	check(main.board_view.mouse_filter == Control.MOUSE_FILTER_STOP, "resume unlocks board")
	check(main.state.level_index == 1, "resume keeps level progress")
	# Menu howto path too.
	main._on_menu_pressed()
	main._on_menu_howto()
	check(main.overlay_kind == "howto", "howto opens from menu")
	main._on_sub_back()
	check(main.overlay_kind == "menu", "howto back to menu")
	main._on_resume()
	# Save & return title then continue should resume chapter 1 level 2.
	main._on_menu_pressed()
	main._on_menu_title()
	check(main.screen == "title" and main.overlay_kind == "title", "menu title returns")
	check(main._title_cta_text() == "CONTINUE CHAPTER I", "continue CTA shown")
	main._on_title_primary()
	check(main.screen == "game" and main.state.level_index == 1, "continue resumes progress")
	check(main.overlay_kind == "", "continue re-enters board without replaying intro")
	check(main.board_view.mouse_filter == Control.MOUSE_FILTER_STOP, "continue unlocks board")


func _test_restart_chapter_and_title() -> void:
	main._on_menu_pressed()
	main._on_restart_chapter()
	check(main.state.level_index == 0 and main.state.moves_left == 22, "restart chapter resets level")
	check(main.overlay_kind == "chapter_intro", "restart shows intro")
	main._on_chapter_begin()
	check(main.overlay_kind == "", "restart begins")
	main._on_menu_pressed()
	main._on_menu_title()
	check(main.screen == "title", "final title")
	# Fresh-install title path via new game.
	main._on_new_game()
	check(main.state.chapter_index == 0 and main.state.level_index == 0, "new game from title resets")
