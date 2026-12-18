extends Node2D
## Hidden Ones: The Glass Orchard — scene shell, story flow, overlays,
## audio and pointer UI.

const Data = preload("res://scripts/data.gd")
const MatchState = preload("res://scripts/match_state.gd")
const MetaState = preload("res://scripts/meta_state.gd")
const BackdropView = preload("res://scripts/backdrop_view.gd")
const SceneView = preload("res://scripts/scene_view.gd")
const BoardView = preload("res://scripts/board_view.gd")
const CrestView = preload("res://scripts/crest_view.gd")

const FONT_SERIF = preload("res://assets/fonts/DejaVuSerif.ttf")
const FONT_BOLD = preload("res://assets/fonts/DejaVuSerif-Bold.ttf")
const FONT_ITALIC = preload("res://assets/fonts/DejaVuSerif-Italic.ttf")

const COL_TEXT := Color(0.94, 0.91, 0.82)
const COL_DIM := Color(0.70, 0.68, 0.59)
const COL_FAINT := Color(0.50, 0.48, 0.42)
const COL_ACCENT := Color(0.94, 0.76, 0.46)
const COL_GREEN := Color(0.56, 0.84, 0.72)
const COL_CARD := Color(0.058, 0.075, 0.075, 0.985)
const COL_BORDER := Color(0.46, 0.40, 0.26, 0.95)

var state: MatchState
var meta: MetaState
var backdrop: Control
var scene_view: Control
var board_view: Control

var ui_layer: CanvasLayer
var ui_root: Control
var overlay_layer: CanvasLayer
var overlay_root: Control
var overlay_kind := ""
var sub_return := "title"
var screen := "title"
var capture_mode := false
var test_mode := false

var chapter_label: Label
var chapter_title_label: Label
var moves_label: Label
var hint_btn: Button
var menu_btn: Button
var goal_panel: Panel
var goal_step_label: Label
var goal_title_label: Label
var goal_progress_label: Label
var dialogue_panel: Panel
var speaker_label: Label
var dialogue_label: Label
var info_label: Label
var footer_label: Label
var board_view_shown := false

var pending_choice_id := ""

var ambient_player: AudioStreamPlayer
var sfx_player: AudioStreamPlayer
var sfx_cache: Dictionary = {}
var last_sfx := ""
var last_result := ""


func _ready() -> void:
	capture_mode = OS.get_environment("GLASS_CAPTURE") == "1"
	test_mode = OS.get_environment("GLASS_TEST") == "1"
	var save_path := MetaState.DEFAULT_SAVE_PATH
	if capture_mode:
		save_path = "user://glass_capture_save.json"
	elif test_mode:
		save_path = "user://glass_test_save.json"
	meta = MetaState.new(save_path)
	if not (capture_mode or test_mode):
		meta.load_save()
	state = MatchState.new()
	if meta.has_progress():
		state.load_dict(meta.load_progress())
	_build_scene()
	_build_ui()
	_build_audio()
	_layout_ui()
	get_viewport().size_changed.connect(_on_view_resized)
	_apply_settings()
	show_title()


func _build_scene() -> void:
	backdrop = BackdropView.new()
	backdrop.name = "Backdrop"
	backdrop.size = get_viewport_rect().size
	add_child(backdrop)
	scene_view = SceneView.new()
	scene_view.name = "SceneView"
	add_child(scene_view)
	board_view = BoardView.new()
	board_view.name = "BoardView"
	board_view.state = state
	add_child(board_view)
	board_view.tile_pressed.connect(_on_tile_pressed)
	board_view.drag_swap_requested.connect(_on_board_drag)
	overlay_layer = CanvasLayer.new()
	overlay_layer.layer = 5
	add_child(overlay_layer)


func _build_ui() -> void:
	ui_layer = CanvasLayer.new()
	ui_layer.layer = 2
	add_child(ui_layer)
	ui_root = Control.new()
	ui_root.name = "GameUI"
	ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(ui_root)

	goal_panel = Panel.new()
	goal_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	goal_panel.add_theme_stylebox_override("panel", _stylebox(Color(0.05, 0.07, 0.07, 0.96), COL_BORDER, 1, 5, 8, 4))
	ui_root.add_child(goal_panel)

	dialogue_panel = Panel.new()
	dialogue_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dialogue_panel.add_theme_stylebox_override("panel", _stylebox(Color(0.030, 0.045, 0.050, 0.94), Color(0.48, 0.42, 0.28, 0.95), 1, 4, 8, 4))
	ui_root.add_child(dialogue_panel)

	chapter_label = _make_label("CHAPTER I", 8, COL_ACCENT, FONT_BOLD)
	ui_root.add_child(chapter_label)
	chapter_title_label = _make_label("The Locked Pane", 15, COL_TEXT, FONT_SERIF)
	ui_root.add_child(chapter_title_label)
	moves_label = _make_label("MOVES 22", 8, COL_GREEN, FONT_BOLD)
	moves_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ui_root.add_child(moves_label)

	hint_btn = Button.new()
	hint_btn.text = "HINT"
	hint_btn.focus_mode = Control.FOCUS_NONE
	hint_btn.pressed.connect(_on_hint_pressed)
	ui_root.add_child(hint_btn)

	menu_btn = Button.new()
	menu_btn.text = "MENU"
	menu_btn.focus_mode = Control.FOCUS_NONE
	menu_btn.pressed.connect(_on_menu_pressed)
	ui_root.add_child(menu_btn)

	goal_step_label = _make_label("LEVEL 1 OF 30", 7, COL_ACCENT, FONT_BOLD)
	ui_root.add_child(goal_step_label)
	goal_title_label = _make_label("", 10, COL_TEXT, FONT_BOLD)
	goal_title_label.clip_text = true
	ui_root.add_child(goal_title_label)
	goal_progress_label = _make_label("", 8, COL_GREEN, FONT_BOLD)
	goal_progress_label.clip_text = true
	ui_root.add_child(goal_progress_label)

	speaker_label = _make_label("", 8, COL_ACCENT, FONT_BOLD)
	ui_root.add_child(speaker_label)
	dialogue_label = _make_label("", 9, COL_TEXT, FONT_SERIF)
	dialogue_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	ui_root.add_child(dialogue_label)

	info_label = _make_label("Tap two neighbouring pieces to swap.", 8, COL_DIM, FONT_SERIF)
	info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info_label.clip_text = true
	ui_root.add_child(info_label)
	footer_label = _make_label("No timer · No ads · No in-app purchases", 7, COL_FAINT, FONT_SERIF)
	footer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui_root.add_child(footer_label)


func _make_label(text: String, fs: int, color: Color, font: Font) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _fs(base: int) -> int:
	return base + (2 if meta != null and meta.get_setting("large_text") else 0)


func _build_audio() -> void:
	ambient_player = _make_audio("harbor_drone.wav", true)
	sfx_player = _make_audio("paper.wav", false)
	for n in ["paper", "merge", "stamp", "turn", "click", "chime", "seal"]:
		var path := "res://assets/audio/%s.wav" % n
		if ResourceLoader.exists(path):
			sfx_cache[n] = load(path)


func _make_audio(file_name: String, loop: bool) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	add_child(p)
	var path := "res://assets/audio/" + file_name
	if ResourceLoader.exists(path):
		var st = load(path)
		if loop and st is AudioStreamWAV:
			st.loop_mode = AudioStreamWAV.LOOP_FORWARD
			st.loop_begin = 0
			st.loop_end = int(st.get_length() * st.mix_rate)
		p.stream = st
	return p


func _sfx(name: String) -> void:
	last_sfx = name
	if meta == null or not meta.get_setting("sound_on"):
		return
	if sfx_cache.has(name) and sfx_player != null:
		sfx_player.stream = sfx_cache[name]
		sfx_player.play()


func _apply_settings() -> void:
	var rm := meta.get_setting("reduce_motion")
	var hc := meta.get_setting("high_contrast")
	if backdrop != null:
		backdrop.reduce_motion = rm
		backdrop.high_contrast = hc
	if scene_view != null:
		scene_view.reduce_motion = rm
		scene_view.high_contrast = hc
	if board_view != null:
		board_view.reduce_motion = rm
		board_view.high_contrast = hc
	if ambient_player != null:
		ambient_player.volume_db = -18.0 if meta.get_setting("sound_on") else -80.0
		if ambient_player.stream != null and not ambient_player.playing and meta.get_setting("sound_on"):
			ambient_player.play()
	_layout_ui()
	if overlay_kind != "":
		_open_overlay(overlay_kind)
	if screen == "game":
		_refresh_game_ui()


func _on_view_resized() -> void:
	_layout_ui()
	if overlay_kind != "":
		_open_overlay(overlay_kind)


func _stylebox(bg: Color, border: Color, bw: int = 1, radius: int = 4, pad_h: int = 10, pad_v: int = 6) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	return sb


func _style_button(btn: Button, primary: bool = false, font_size: int = 10, accent: Color = COL_ACCENT) -> void:
	var normal_bg := Color(0.09, 0.125, 0.125, 0.96)
	var hover_bg := Color(0.13, 0.18, 0.18, 0.98)
	var pressed_bg := Color(0.06, 0.085, 0.085, 1.0)
	var font_col := COL_TEXT
	if primary:
		normal_bg = Color(accent.r * 0.26, accent.g * 0.22, accent.b * 0.14, 0.97)
		hover_bg = Color(accent.r * 0.38, accent.g * 0.32, accent.b * 0.20, 0.99)
		pressed_bg = Color(accent.r * 0.20, accent.g * 0.16, accent.b * 0.10, 0.98)
		font_col = Color(1.0, 0.95, 0.84)
	btn.add_theme_stylebox_override("normal", _stylebox(normal_bg, accent.darkened(0.25), 1, 4, 8, 4))
	btn.add_theme_stylebox_override("hover", _stylebox(hover_bg, accent, 1, 4, 8, 4))
	btn.add_theme_stylebox_override("pressed", _stylebox(pressed_bg, accent, 1, 4, 8, 4))
	btn.add_theme_stylebox_override("focus", _stylebox(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 4, 8, 4))
	btn.add_theme_stylebox_override("disabled", _stylebox(Color(0.055, 0.07, 0.07, 0.72), Color(0.22, 0.24, 0.25, 0.55), 1, 4, 8, 4))
	btn.add_theme_color_override("font_color", font_col)
	btn.add_theme_color_override("font_hover_color", Color(1.0, 0.96, 0.86))
	btn.add_theme_color_override("font_pressed_color", Color(0.94, 0.88, 0.75))
	btn.add_theme_color_override("font_disabled_color", Color(0.40, 0.40, 0.38, 0.85))
	btn.add_theme_font_override("font", FONT_BOLD if primary else FONT_SERIF)
	btn.add_theme_font_size_override("font_size", font_size)


func _layout_ui() -> void:
	var vp := get_viewport_rect().size
	var vw := vp.x
	var vh := vp.y
	if backdrop != null:
		backdrop.position = Vector2.ZERO
		backdrop.size = vp
	var cw := minf(vw, 452.0)
	var x0 := (vw - cw) * 0.5
	if ui_root != null:
		ui_root.position = Vector2.ZERO
		ui_root.size = vp
	var scene_rect := Rect2(x0 + 8.0, 44.0, cw - 16.0, 124.0)
	if scene_view != null:
		scene_view.position = scene_rect.position
		scene_view.size = scene_rect.size
	var goal_rect := Rect2(x0 + 8.0, 172.0, cw - 16.0, 44.0)
	goal_panel.position = goal_rect.position
	goal_panel.size = goal_rect.size
	goal_step_label.position = goal_rect.position + Vector2(9.0, 3.0)
	goal_step_label.size = Vector2(goal_rect.size.x - 18.0, 10.0)
	goal_title_label.position = goal_rect.position + Vector2(9.0, 13.0)
	goal_title_label.size = Vector2(goal_rect.size.x - 18.0, 15.0)
	goal_progress_label.position = goal_rect.position + Vector2(9.0, 28.0)
	goal_progress_label.size = Vector2(goal_rect.size.x - 18.0, 12.0)
	var board_top := 220.0
	var board_side := minf(cw - 16.0, vh - board_top - 66.0)
	board_side = maxf(board_side, 220.0)
	if board_view != null:
		board_view.position = Vector2(x0 + 8.0 + (cw - 16.0 - board_side) * 0.5, board_top)
		board_view.size = Vector2(board_side, board_side)
	# Header.
	chapter_label.position = Vector2(x0 + 10.0, 6.0)
	chapter_label.size = Vector2(cw - 130.0, 12.0)
	chapter_title_label.position = Vector2(x0 + 10.0, 18.0)
	chapter_title_label.size = Vector2(cw - 130.0, 24.0)
	moves_label.position = Vector2(x0 + cw - 118.0, 6.0)
	moves_label.size = Vector2(108.0, 12.0)
	hint_btn.position = Vector2(x0 + cw - 108.0, 20.0)
	hint_btn.size = Vector2(46.0, 23.0)
	menu_btn.position = Vector2(x0 + cw - 58.0, 20.0)
	menu_btn.size = Vector2(50.0, 23.0)
	# Dialogue strip inside the scene panel.
	var dp := Rect2(scene_rect.position.x + 6.0, scene_rect.position.y + scene_rect.size.y - 48.0, scene_rect.size.x - 12.0, 44.0)
	dialogue_panel.position = dp.position
	dialogue_panel.size = dp.size
	speaker_label.position = dp.position + Vector2(8.0, 3.0)
	speaker_label.size = Vector2(dp.size.x - 16.0, 11.0)
	dialogue_label.position = dp.position + Vector2(8.0, 14.0)
	dialogue_label.size = Vector2(dp.size.x - 16.0, 28.0)
	# Below-board info.
	var below_y := board_top + board_side + 4.0
	info_label.position = Vector2(x0 + 8.0, below_y)
	info_label.size = Vector2(cw - 16.0, 14.0)
	footer_label.position = Vector2(x0 + 8.0, vh - 16.0)
	footer_label.size = Vector2(cw - 16.0, 12.0)
	_style_chrome()
	if overlay_root != null:
		overlay_root.position = Vector2.ZERO
		overlay_root.size = vp


func _style_chrome() -> void:
	_style_button(hint_btn, false, _fs(8), COL_DIM)
	_style_button(menu_btn, false, _fs(8), COL_DIM)
	chapter_label.add_theme_font_size_override("font_size", _fs(8))
	chapter_title_label.add_theme_font_size_override("font_size", _fs(15))
	moves_label.add_theme_font_size_override("font_size", _fs(8))
	goal_step_label.add_theme_font_size_override("font_size", _fs(7))
	goal_title_label.add_theme_font_size_override("font_size", _fs(10))
	goal_progress_label.add_theme_font_size_override("font_size", _fs(8))
	speaker_label.add_theme_font_size_override("font_size", _fs(8))
	dialogue_label.add_theme_font_size_override("font_size", _fs(9))
	info_label.add_theme_font_size_override("font_size", _fs(8))
	footer_label.add_theme_font_size_override("font_size", _fs(7))


func _set_gameplay_visible(v: bool) -> void:
	for node in [chapter_label, chapter_title_label, moves_label, hint_btn, menu_btn, goal_panel,
			goal_step_label, goal_title_label, goal_progress_label, dialogue_panel,
			speaker_label, dialogue_label, info_label, footer_label]:
		node.visible = v
	scene_view.visible = v
	board_view.visible = v
	board_view_shown = v
	if not v:
		if board_view != null:
			board_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	else:
		board_view.mouse_filter = Control.MOUSE_FILTER_STOP


func _board_locked() -> bool:
	return overlay_kind != "" or not board_view_shown or screen != "game"


# ------------------------------------------------------------------ title / flow

func show_title() -> void:
	screen = "title"
	_set_gameplay_visible(false)
	_open_overlay("title")


func _clear_overlay() -> void:
	if overlay_root != null:
		overlay_root.queue_free()
		overlay_root = null
	overlay_card = null
	overlay_vbox = null


var overlay_card: PanelContainer = null
var overlay_vbox: VBoxContainer = null


func _start_overlay(kind: String, card_width: float = 326.0, dim_alpha: float = 0.80) -> VBoxContainer:
	overlay_kind = kind
	if board_view != null:
		board_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
		board_view.hint_cells = []
		board_view.queue_redraw()
	_clear_overlay()
	var vp := get_viewport_rect().size
	overlay_root = Control.new()
	overlay_root.name = "Overlay_" + kind
	overlay_root.position = Vector2.ZERO
	overlay_root.size = vp
	overlay_root.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay_layer.add_child(overlay_root)
	var dim := ColorRect.new()
	dim.color = Color(0.018, 0.028, 0.032, dim_alpha)
	dim.position = Vector2.ZERO
	dim.size = vp
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay_root.add_child(dim)
	var center := CenterContainer.new()
	center.position = Vector2.ZERO
	center.size = vp
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay_root.add_child(center)
	var card := PanelContainer.new()
	var sb := _stylebox(COL_CARD, COL_BORDER, 1, 7, 16, 14)
	sb.shadow_color = Color(0, 0, 0, 0.55)
	sb.shadow_size = 14
	sb.shadow_offset = Vector2(0, 4)
	card.add_theme_stylebox_override("panel", sb)
	card.custom_minimum_size = Vector2(minf(card_width, vp.x - 24.0), 0.0)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	center.add_child(card)
	overlay_card = card
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 7)
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_child(vbox)
	overlay_vbox = vbox
	return vbox


func _ov_label(vbox: VBoxContainer, text: String, fs: int, color: Color, font: Font, align: int = HORIZONTAL_ALIGNMENT_CENTER, spacing: int = 0) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = align
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if spacing > 0:
		l.add_theme_constant_override("line_spacing", spacing)
	vbox.add_child(l)
	return l


func _ov_button(vbox: VBoxContainer, text: String, action: Callable, primary: bool = false, fs: int = 10, accent: Color = COL_ACCENT) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.focus_mode = Control.FOCUS_NONE
	btn.custom_minimum_size = Vector2(0, 32)
	_style_button(btn, primary, fs, accent)
	btn.pressed.connect(action)
	vbox.add_child(btn)
	return btn


func _ov_spacer(vbox: VBoxContainer, height: float) -> void:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, height)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(c)


func _open_overlay(kind: String) -> void:
	match kind:
		"title": _build_title_overlay()
		"howto": _build_howto_overlay()
		"characters": _build_characters_overlay()
		"settings": _build_settings_overlay()
		"menu": _build_menu_overlay()
		"chapter_intro": _build_chapter_intro_overlay()
		"level_complete": _build_level_complete_overlay()
		"choice": _build_choice_overlay()
		"chapter_outro": _build_chapter_outro_overlay()
		"ending": _build_ending_overlay()
		"out_of_moves": _build_out_of_moves_overlay()
		_: _build_title_overlay()


func _on_sub_back() -> void:
	if sub_return == "menu":
		_open_overlay("menu")
	elif sub_return == "game":
		overlay_kind = ""
		_clear_overlay()
		if board_view != null:
			board_view.mouse_filter = Control.MOUSE_FILTER_STOP
	else:
		_open_overlay("title")


func _build_title_overlay() -> void:
	screen = "title"
	var vbox := _start_overlay("title", 330.0, 0.86)
	var crest := CrestView.new()
	crest.custom_minimum_size = Vector2(116, 116)
	crest.reduce_motion = meta.get_setting("reduce_motion")
	crest.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vbox.add_child(crest)
	_ov_label(vbox, "HIDDEN ONES", _fs(10), COL_ACCENT, FONT_BOLD)
	_ov_label(vbox, "The Glass Orchard", _fs(23), COL_TEXT, FONT_SERIF, HORIZONTAL_ALIGNMENT_CENTER, 2)
	_ov_label(vbox, Data.STORE_COPY["tagline"], _fs(10), COL_DIM, FONT_ITALIC)
	_ov_spacer(vbox, 4)
	var cta := "BEGIN THE RESTORATION"
	if meta.has_progress():
		if state.is_finished():
			cta = "BEGIN AGAIN"
		else:
			cta = "CONTINUE CHAPTER %s" % str(Data.chapter(state.chapter_index)["num"])
	_ov_button(vbox, cta, _on_title_primary, true, _fs(11), COL_ACCENT)
	if meta.has_progress() and not state.is_finished():
		_ov_button(vbox, "NEW GAME", _on_new_game, false, _fs(9), COL_DIM)
	_ov_button(vbox, "HOW TO PLAY", _on_open_howto, false, _fs(9), COL_GREEN)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	vbox.add_child(row)
	var b1 := Button.new()
	b1.text = "CHARACTERS"
	b1.focus_mode = Control.FOCUS_NONE
	_style_button(b1, false, _fs(8), COL_DIM)
	b1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b1.pressed.connect(_on_open_characters)
	row.add_child(b1)
	var b2 := Button.new()
	b2.text = "SETTINGS"
	b2.focus_mode = Control.FOCUS_NONE
	_style_button(b2, false, _fs(8), COL_DIM)
	b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b2.pressed.connect(_on_open_settings)
	row.add_child(b2)
	_ov_label(vbox, "A story-rich match-three mystery · 6 chapters · 30 panes", _fs(8), COL_FAINT, FONT_SERIF)


func _title_cta_text() -> String:
	if not meta.has_progress():
		return "BEGIN THE RESTORATION"
	if state.is_finished():
		return "BEGIN AGAIN"
	return "CONTINUE CHAPTER %s" % str(Data.chapter(state.chapter_index)["num"])


func _on_title_primary() -> void:
	if meta.has_progress() and not state.is_finished():
		_resume_progress()
	else:
		start_new_game()


func _on_new_game() -> void:
	start_new_game()


func start_new_game() -> void:
	state.start_new_game()
	screen = "game"
	meta.save_progress(state)
	_show_chapter_intro()


func _resume_progress() -> void:
	screen = "game"
	_clear_overlay()
	if state.is_finished():
		_open_overlay("ending")
	elif state.chapter_complete:
		if state.choice_made():
			pending_choice_id = str(state.choices[state.chapter_index])
			_open_overlay("chapter_outro")
		else:
			_open_overlay("choice")
	else:
		_begin_chapter_play()


func _show_chapter_intro() -> void:
	screen = "game"
	_set_gameplay_visible(true)
	_refresh_game_ui()
	_open_overlay("chapter_intro")


func _build_chapter_intro_overlay() -> void:
	var ch: Dictionary = state.current_chapter()
	var vbox := _start_overlay("chapter_intro", 330.0, 0.87)
	_ov_label(vbox, "CHAPTER %s" % str(ch["num"]), _fs(9), COL_ACCENT, FONT_BOLD)
	_ov_label(vbox, str(ch["title"]), _fs(19), COL_TEXT, FONT_SERIF)
	_ov_label(vbox, str(ch["room"]), _fs(8), COL_DIM, FONT_ITALIC)
	_ov_spacer(vbox, 3)
	var intro: Array = ch["intro"]
	for line in intro:
		var sid := str(line[0])
		_ov_label(vbox, "%s — %s" % [Data.speaker_name(sid), str(line[1])], _fs(9), COL_TEXT, FONT_SERIF, HORIZONTAL_ALIGNMENT_LEFT, 2)
	_ov_spacer(vbox, 4)
	_ov_button(vbox, "ENTER THE GLASSHOUSE", _on_chapter_begin, true, _fs(10), COL_ACCENT)


func _on_chapter_begin() -> void:
	overlay_kind = ""
	_clear_overlay()
	screen = "game"
	_set_gameplay_visible(true)
	_board_enable()
	_refresh_game_ui()
	meta.save_progress(state)


func _board_enable() -> void:
	if board_view != null:
		board_view.mouse_filter = Control.MOUSE_FILTER_STOP
	board_view_shown = true


func _begin_chapter_play() -> void:
	overlay_kind = ""
	_clear_overlay()
	screen = "game"
	_set_gameplay_visible(true)
	_board_enable()
	_refresh_game_ui()


func _refresh_game_ui() -> void:
	if state == null:
		return
	var ch: Dictionary = state.current_chapter()
	var lv: Dictionary = state.current_level()
	chapter_label.text = "CHAPTER %s · %d OF %d" % [str(ch["num"]), state.level_index + 1, Data.LEVELS_PER_CHAPTER]
	chapter_title_label.text = str(ch["title"])
	moves_label.text = "MOVES %d" % state.moves_left
	goal_step_label.text = "LEVEL %d OF %d" % [state.current_level_number(), state.total_levels()]
	goal_title_label.text = str(lv["name"])
	goal_progress_label.text = state.goal_progress_text()
	scene_view.chapter_index = state.chapter_index
	var line: Array = lv["line"]
	var sid := str(line[0])
	var partner := "nell" if sid == "mara" else "mara"
	if state.chapter_index >= 1 and sid == "mara":
		partner = "tomas"
	var cast_left := sid
	var cast_right := partner
	if sid == "elias":
		cast_left = "mara"
		cast_right = "elias"
	elif state.chapter_index >= 5 and sid == "mara":
		cast_left = "mara"
		cast_right = "elias"
	scene_view.set_cast(cast_left, cast_right, sid)
	speaker_label.text = Data.speaker_name(sid)
	speaker_label.add_theme_color_override("font_color", Data.speaker_color(sid))
	dialogue_label.text = str(line[1])
	if backdrop != null:
		backdrop.tint = ch["tint"]
		backdrop.glow = ch["accent"]
	if board_view != null:
		board_view.state = state
		board_view.hint_cells = []
		board_view.queue_redraw()
	_style_chrome()
	info_label.text = "Tap two neighbours to swap · match 3 to clear"


func _set_info(text: String) -> void:
	if info_label != null:
		info_label.text = text


# ------------------------------------------------------------------ gameplay handlers

func _on_tile_pressed(index: int) -> void:
	if _board_locked():
		return
	var res: Variant = state.tap_cell(index)
	_handle_swap_result(res)


func _on_board_drag(a: int, b: int) -> void:
	if _board_locked():
		return
	var res: Dictionary = state.swap_cells(a, b)
	_handle_swap_result(res)


func _handle_swap_result(res: Variant) -> void:
	if not (res is Dictionary):
		return
	var result := str(res.get("result", ""))
	last_result = result
	if result == "invalid":
		_sfx("click")
		_set_info("That swap makes no match. Try another pair.")
		_refresh_game_ui()
		return
	if result == "not_adjacent":
		_set_info("Pieces must share an edge.")
		_refresh_game_ui()
		return
	if result == "selected" or result == "deselected":
		_sfx("paper")
		_refresh_game_ui()
		if result == "selected":
			var kind := state.tile_kind(int(res.get("index", 0)))
			_set_info("Selected %s. Tap a neighbour to swap." % Data.tile_name(kind))
		else:
			_set_info("Tap two neighbouring pieces to swap.")
		return
	if result == "complete":
		return
	# Successful swap / match.
	var cascades := int(res.get("cascades", 0))
	_sfx("merge" if cascades <= 1 else "chime")
	_refresh_game_ui()
	_set_info("Match cleared%s" % (" · cascade ×%d" % cascades if cascades > 1 else ""))
	if result != "level_complete":
		meta.save_progress(state)
	if result == "level_complete":
		_on_level_completed()
	elif result == "out_of_moves":
		_sfx("stamp")
		_open_overlay("out_of_moves")


func _on_level_completed() -> void:
	_sfx("chime")
	_open_overlay("level_complete")


func _build_level_complete_overlay() -> void:
	var lv: Dictionary = state.current_level()
	var vbox := _start_overlay("level_complete", 320.0, 0.72)
	_ov_label(vbox, "PANE RESTORED", _fs(9), COL_ACCENT, FONT_BOLD)
	_ov_label(vbox, str(lv["name"]), _fs(17), COL_TEXT, FONT_SERIF)
	_ov_label(vbox, "%d moves remain · %d cascades this level" % [state.moves_left, state.total_cascades], _fs(9), COL_DIM, FONT_SERIF)
	_ov_label(vbox, "The rain sounds different with one more sheet of glass between it and the world.", _fs(9), COL_TEXT, FONT_ITALIC)
	_ov_spacer(vbox, 4)
	var is_last := state.level_index >= Data.LEVELS_PER_CHAPTER - 1
	_ov_button(vbox, "FACE THE CHOICE" if is_last else "NEXT PANE", _on_complete_next, true, _fs(10), COL_ACCENT)


func _on_complete_next() -> void:
	var chapter_ended := state.advance_level()
	meta.save_progress(state)
	overlay_kind = ""
	_clear_overlay()
	_board_enable()
	if chapter_ended:
		_open_overlay("choice")
	else:
		_refresh_game_ui()
		_board_enable()


func _build_choice_overlay() -> void:
	var ch: Dictionary = state.current_chapter()
	var choice: Dictionary = ch["choice"]
	var vbox := _start_overlay("choice", 334.0, 0.80)
	_ov_label(vbox, "WHAT WILL YOU DO?", _fs(9), COL_ACCENT, FONT_BOLD)
	_ov_label(vbox, str(ch["title"]), _fs(16), COL_TEXT, FONT_SERIF)
	_ov_label(vbox, str(choice["prompt"]), _fs(9), COL_TEXT, FONT_SERIF, HORIZONTAL_ALIGNMENT_LEFT, 2)
	_ov_spacer(vbox, 3)
	var left: Dictionary = choice["left"]
	var right: Dictionary = choice["right"]
	_ov_label(vbox, str(left["desc"]), _fs(8), COL_DIM, FONT_ITALIC, HORIZONTAL_ALIGNMENT_LEFT)
	_ov_button(vbox, str(left["label"]), _on_choice.bind("open"), true, _fs(10), COL_ACCENT)
	_ov_spacer(vbox, 2)
	_ov_label(vbox, str(right["desc"]), _fs(8), COL_DIM, FONT_ITALIC, HORIZONTAL_ALIGNMENT_LEFT)
	_ov_button(vbox, str(right["label"]), _on_choice.bind("seal"), false, _fs(10), COL_GREEN)


func _on_choice(choice_id: String) -> void:
	var got := state.choose(choice_id)
	if got == "invalid":
		return
	pending_choice_id = choice_id
	meta.save_progress(state)
	_sfx("seal" if choice_id == "seal" else "turn")
	_open_overlay("chapter_outro")


func _build_chapter_outro_overlay() -> void:
	var ch: Dictionary = state.current_chapter()
	var outro: Dictionary = ch["outro"]
	var lines: Array = outro.get(pending_choice_id, outro["open"])
	var vbox := _start_overlay("chapter_outro", 330.0, 0.82)
	_ov_label(vbox, "CHAPTER %s CLOSES" % str(ch["num"]), _fs(9), COL_ACCENT, FONT_BOLD)
	for line in lines:
		var sid := str(line[0])
		_ov_label(vbox, "%s — %s" % [Data.speaker_name(sid), str(line[1])], _fs(9), COL_TEXT, FONT_SERIF, HORIZONTAL_ALIGNMENT_LEFT, 2)
	_ov_spacer(vbox, 4)
	_ov_button(vbox, "CONTINUE", _on_outro_continue, true, _fs(10), COL_ACCENT)


func _on_outro_continue() -> void:
	var next := state.advance_after_choice()
	meta.save_progress(state)
	if next == "ending":
		_open_overlay("ending")
	else:
		_open_overlay("chapter_intro")


func _build_ending_overlay() -> void:
	var end_id := state.ending
	if not Data.ENDINGS.has(end_id):
		end_id = "open"
	var ending: Dictionary = Data.ENDINGS[end_id]
	var vbox := _start_overlay("ending", 336.0, 0.86)
	_ov_label(vbox, "THE GLASS ORCHARD", _fs(9), COL_ACCENT, FONT_BOLD)
	_ov_label(vbox, str(ending["title"]), _fs(21), COL_TEXT, FONT_SERIF)
	_ov_label(vbox, str(ending["sub"]), _fs(10), COL_GREEN, FONT_ITALIC)
	_ov_label(vbox, str(ending["body"]), _fs(9), COL_TEXT, FONT_SERIF, HORIZONTAL_ALIGNMENT_LEFT, 3)
	_ov_spacer(vbox, 4)
	_ov_label(vbox, "Your choices opened %d of 6 panes." % state.open_count(), _fs(8), COL_DIM, FONT_SERIF)
	_ov_button(vbox, "RETURN TO TITLE", _on_ending_title, true, _fs(10), COL_ACCENT)


func _on_ending_title() -> void:
	meta.save_progress(state)
	show_title()


func _build_out_of_moves_overlay() -> void:
	var vbox := _start_overlay("out_of_moves", 310.0, 0.78)
	_ov_label(vbox, "THE LIGHT FADES", _fs(9), COL_ACCENT, FONT_BOLD)
	_ov_label(vbox, "No Moves Left", _fs(18), COL_TEXT, FONT_SERIF)
	_ov_label(vbox, "The panes settle and wait. Nothing is lost — try this pane again.", _fs(9), COL_DIM, FONT_SERIF)
	_ov_spacer(vbox, 4)
	_ov_button(vbox, "TRY THIS PANE AGAIN", _on_retry, true, _fs(10), COL_ACCENT)


func _on_retry() -> void:
	state.retry_level()
	meta.save_progress(state)
	overlay_kind = ""
	_clear_overlay()
	_board_enable()
	_refresh_game_ui()
	_set_info("A fresh board. No timer, no penalty.")


func _on_hint_pressed() -> void:
	if _board_locked():
		return
	var pair := state.find_hint()
	if pair.is_empty():
		state._shuffle_board()
		pair = state.find_hint()
	board_view.hint_cells = pair
	board_view.queue_redraw()
	_sfx("paper")
	if pair.size() == 2:
		_set_info("Hint: swap the glowing pair.")


func _on_menu_pressed() -> void:
	if screen != "game":
		return
	_open_overlay("menu")


func _build_menu_overlay() -> void:
	var vbox := _start_overlay("menu", 300.0, 0.78)
	_ov_label(vbox, "PAUSED", _fs(9), COL_ACCENT, FONT_BOLD)
	_ov_label(vbox, "The Glass Orchard", _fs(17), COL_TEXT, FONT_SERIF)
	_ov_label(vbox, "Chapter %s · %d / %d" % [str(state.current_chapter()["num"]), state.level_index + 1, Data.LEVELS_PER_CHAPTER], _fs(9), COL_DIM, FONT_SERIF)
	_ov_spacer(vbox, 3)
	_ov_button(vbox, "RESUME", _on_resume, true, _fs(10), COL_ACCENT)
	_ov_button(vbox, "SETTINGS", _on_menu_settings, false, _fs(9), COL_GREEN)
	_ov_button(vbox, "HOW TO PLAY", _on_menu_howto, false, _fs(9), COL_DIM)
	_ov_button(vbox, "RESTART CHAPTER", _on_restart_chapter, false, _fs(9), COL_DIM)
	_ov_button(vbox, "SAVE & RETURN TO TITLE", _on_menu_title, false, _fs(9), COL_DIM)


func _on_resume() -> void:
	meta.save_progress(state)
	overlay_kind = ""
	_clear_overlay()
	screen = "game"
	_set_gameplay_visible(true)
	_board_enable()
	_refresh_game_ui()


func _on_menu_settings() -> void:
	sub_return = "menu"
	_open_overlay("settings")


func _on_menu_howto() -> void:
	sub_return = "menu"
	_open_overlay("howto")


func _on_restart_chapter() -> void:
	state.start_chapter(state.chapter_index)
	meta.save_progress(state)
	overlay_kind = ""
	_clear_overlay()
	_show_chapter_intro()


func _on_menu_title() -> void:
	meta.save_progress(state)
	show_title()


func _on_open_howto() -> void:
	sub_return = "title"
	_open_overlay("howto")


func _on_open_characters() -> void:
	sub_return = "title"
	_open_overlay("characters")


func _on_open_settings() -> void:
	sub_return = "title"
	_open_overlay("settings")


func _build_howto_overlay() -> void:
	var vbox := _start_overlay("howto", 332.0, 0.84)
	_ov_label(vbox, "HOW TO RESTORE THE ORCHARD", _fs(9), COL_ACCENT, FONT_BOLD)
	_ov_label(vbox, "Match three", _fs(18), COL_TEXT, FONT_SERIF)
	_ov_label(vbox, "Tap two neighbouring pieces to swap them, or drag one onto its neighbour. Match three or more of the same kind to clear them and bring matching pieces down from the top.", _fs(9), COL_TEXT, FONT_SERIF, HORIZONTAL_ALIGNMENT_LEFT, 2)
	_ov_label(vbox, "Match four clears a whole row or column. Match five clears every piece of that kind.", _fs(9), COL_GREEN, FONT_SERIF, HORIZONTAL_ALIGNMENT_LEFT, 2)
	_ov_label(vbox, "Meet each pane's goal before your moves run out. A hint is always free. If you run out of moves, retry the same pane — there is no timer, no energy and no penalty.", _fs(9), COL_TEXT, FONT_SERIF, HORIZONTAL_ALIGNMENT_LEFT, 2)
	_ov_label(vbox, "Every fifth pane closes a chapter and asks what you will do. Your choices decide how the orchard ends.", _fs(9), COL_DIM, FONT_ITALIC, HORIZONTAL_ALIGNMENT_LEFT, 2)
	_ov_button(vbox, "BACK", _on_sub_back, true, _fs(10), COL_ACCENT)


func _build_characters_overlay() -> void:
	var vbox := _start_overlay("characters", 332.0, 0.84)
	_ov_label(vbox, "THE PEOPLE OF HOLLOWMERE", _fs(9), COL_ACCENT, FONT_BOLD)
	_ov_label(vbox, "Who is behind the glass?", _fs(18), COL_TEXT, FONT_SERIF)
	for cid in ["mara", "nell", "tomas", "elias"]:
		var ch: Dictionary = Data.CHARACTERS[cid]
		_ov_label(vbox, "%s — %s" % [str(ch["name"]), str(ch["role"])], _fs(10), Data.speaker_color(cid), FONT_BOLD, HORIZONTAL_ALIGNMENT_LEFT)
	_ov_spacer(vbox, 3)
	_ov_button(vbox, "BACK", _on_sub_back, true, _fs(10), COL_ACCENT)


func _build_settings_overlay() -> void:
	var vbox := _start_overlay("settings", 320.0, 0.84)
	_ov_label(vbox, "SETTINGS", _fs(9), COL_ACCENT, FONT_BOLD)
	_ov_label(vbox, "Comfort & Accessibility", _fs(17), COL_TEXT, FONT_SERIF)
	_ov_label(vbox, "Nothing here is timed. Change what helps you.", _fs(9), COL_DIM, FONT_ITALIC)
	var defs := [
		["reduce_motion", "REDUCE MOTION", "Still rain, still lanterns and still pieces."],
		["high_contrast", "HIGH CONTRAST", "Stronger borders and bright tile marks."],
		["large_text", "LARGE TEXT", "Enlarge labels and story text."],
		["sound_on", "SOUND", "Ambient rain and soft chimes."],
	]
	for d in defs:
		var key := str(d[0])
		var state_txt := "ON" if meta.get_setting(key) else "OFF"
		_ov_button(vbox, "%s — %s" % [str(d[1]), state_txt], _on_toggle_setting.bind(key), false, _fs(9), COL_GREEN if meta.get_setting(key) else COL_DIM)
		_ov_label(vbox, str(d[2]), _fs(8), COL_FAINT, FONT_ITALIC, HORIZONTAL_ALIGNMENT_LEFT)
	_ov_spacer(vbox, 3)
	_ov_button(vbox, "BACK", _on_sub_back, true, _fs(10), COL_ACCENT)


func _on_toggle_setting(key: String) -> void:
	if meta == null:
		return
	meta.set_setting(key, not meta.get_setting(key))
	_apply_settings()
	_open_overlay(overlay_kind if overlay_kind == "settings" else "settings")
