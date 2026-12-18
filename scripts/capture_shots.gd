extends SceneTree
## Deterministic screenshot lane for README, store pages and visual QA.
## Run: xvfb-run -a godot --path . --rendering-driver opengl3 -s res://scripts/capture_shots.gd -- --capture

const Data = preload("res://scripts/data.gd")

var main: Node
var out_dir := ""
var anim := 0.0


func _initialize() -> void:
	OS.set_environment("GLASS_CAPTURE", "1")
	out_dir = OS.get_environment("GLASS_SHOT_DIR")
	if out_dir == "":
		out_dir = ProjectSettings.globalize_path("res://shots")
	DirAccess.make_dir_recursive_absolute(out_dir)
	_capture.call_deferred()


func _freeze_views() -> void:
	main.backdrop.set_process(false)
	main.scene_view.set_process(false)
	main.board_view.set_process(false)


func _tick_views() -> void:
	anim += 0.7
	if main.backdrop != null:
		main.backdrop.anim_time = anim * 0.6
		main.backdrop.queue_redraw()
	if main.scene_view != null:
		main.scene_view.anim_time = anim
		main.scene_view.queue_redraw()
	if main.board_view != null:
		main.board_view.anim_time = anim
		main.board_view.queue_redraw()


func _snap(file_name: String) -> void:
	_tick_views()
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	var path := out_dir.path_join(file_name)
	var err := img.save_png(path)
	print("SHOT ", path, " ", img.get_size(), " err=", err)


func _open_chapter_board(ci: int, li: int = 0) -> void:
	main.state.start_chapter(ci)
	main.state.start_level(ci, li, 0)
	main.overlay_kind = ""
	main._clear_overlay()
	main.screen = "game"
	main._set_gameplay_visible(true)
	main._board_enable()
	main._refresh_game_ui()


func _capture() -> void:
	if FileAccess.file_exists("user://glass_capture_save.json"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://glass_capture_save.json"))
	main = load("res://scenes/Main.tscn").instantiate()
	root.add_child(main)
	await create_timer(0.25).timeout
	_freeze_views()
	main.backdrop.anim_time = 2.0
	main.scene_view.anim_time = 2.0
	main.board_view.anim_time = 2.0

	await _snap("01-title.png")

	main._on_open_howto()
	await _snap("02-howto.png")
	main._on_sub_back()

	main._on_open_characters()
	await _snap("03-characters.png")
	main._on_sub_back()

	main._on_open_settings()
	await _snap("04-settings.png")
	main._on_sub_back()

	main._on_title_primary()
	await _snap("05-ch1-intro.png")

	main._on_chapter_begin()
	main.state.selected = 19
	main._set_info("Selected Dew Drop. Tap a neighbour to swap.")
	main._refresh_game_ui()
	await _snap("06-ch1-board.png")

	main.state.selected = -1
	main._on_hint_pressed()
	await _snap("07-ch1-hint.png")

	main.state.level_complete = true
	main.state.total_cascades = 4
	main._refresh_game_ui()
	main._open_overlay("level_complete")
	await _snap("08-ch1-level-complete.png")

	main.state.chapter_complete = true
	main.state.level_index = 4
	main._refresh_game_ui()
	main._open_overlay("choice")
	await _snap("09-ch1-choice.png")

	main._on_choice("open")
	await _snap("10-ch1-outro.png")

	main._on_outro_continue()
	main._on_chapter_begin()
	await _snap("11-ch2-root-cellar.png")

	_open_chapter_board(2, 2)
	main.state.selected = 27
	main._refresh_game_ui()
	await _snap("12-ch3-seed-archive.png")

	_open_chapter_board(3, 1)
	main._on_hint_pressed()
	await _snap("13-ch4-rain-gallery.png")

	_open_chapter_board(4, 3)
	await _snap("14-ch5-bellows.png")

	_open_chapter_board(5, 4)
	await _snap("15-ch6-glass-crown.png")

	main._open_overlay("out_of_moves")
	await _snap("16-out-of-moves.png")

	main.state.chapter_index = 5
	main.state.level_index = 4
	main.state.chapter_complete = true
	main.state.choices = ["open", "open", "open", "seal", "seal", "open"]
	main.state.ending = "open"
	main._refresh_game_ui()
	main._open_overlay("ending")
	await _snap("17-ending-open.png")

	if FileAccess.file_exists("user://glass_capture_save.json"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://glass_capture_save.json"))
	main.queue_free()
	await process_frame
	quit(0)
