extends Node
## Autoload "Game": input setup, high score, shared audio helpers.
## v0.6.1: also owns the music on/off setting (Music audio bus, M key,
## on-screen buttons, persisted), the shared fonts and the music toast.
## v1.0.1: the font pairing is now Cinzel Decorative (display) +
## Manrope (UI/captions), replacing Luckiest Guy + Fredoka.

signal music_toggled(enabled: bool)

var high_score: int = 0
## v0.6.1: music on/off, persisted in the save file (default ON).
var music_enabled: bool = true
var _toast_layer: CanvasLayer = null
var _toast_label: Label = null
var last_score: int = 0
## v0.3.0: running total carried from stage to stage (banked score).
var run_score: int = 0
## v1.0.0: the old hint-panel variant + saw flags are gone with the
## retired Golden Gear plot — progression is a straight line 1 -> 11.
const SAVE_PATH := "user://boba_king.cfg"

func _ready() -> void:
	# v0.6.1: the M key and the toast must work even while a stage is
	# paused, so the autoload always processes input.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_input()
	_load_scores()
	_apply_music_bus()

func _setup_input() -> void:
	_add_key_action("move_left", [KEY_LEFT, KEY_A])
	_add_key_action("move_right", [KEY_RIGHT, KEY_D])
	_add_key_action("move_up", [KEY_UP, KEY_W])
	_add_key_action("move_down", [KEY_DOWN, KEY_S])
	_add_key_action("jump", [KEY_SPACE, KEY_W, KEY_UP])
	_add_key_action("pause_game", [KEY_ESCAPE, KEY_P])
	# v1.0.2: Thor-style hammer throw (X / J / gamepad X). The left
	# mouse button throws too, but it is handled per-stage in
	# _unhandled_input so clicks on HUD buttons (consumed by the
	# GUI first) never throw by accident.
	_add_key_action("throw_hammer", [KEY_X, KEY_J])
	_add_joy("throw_hammer", JOY_BUTTON_X)
	# Joypad: d-pad + left stick + bottom button jump
	_add_joy("move_left", JOY_BUTTON_DPAD_LEFT)
	_add_joy("move_right", JOY_BUTTON_DPAD_RIGHT)
	_add_joy("move_up", JOY_BUTTON_DPAD_UP)
	_add_joy("move_down", JOY_BUTTON_DPAD_DOWN)
	_add_joy("jump", JOY_BUTTON_A)

func _add_key_action(action: StringName, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		if not InputMap.action_has_event(action, ev):
			InputMap.action_add_event(action, ev)

func _add_joy(action: StringName, button: JoyButton) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var ev := InputEventJoypadButton.new()
	ev.button_index = button
	if not InputMap.action_has_event(action, ev):
		InputMap.action_add_event(action, ev)

func _load_scores() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		high_score = int(cfg.get_value("scores", "high_score", 0))
		music_enabled = bool(cfg.get_value("settings", "music_enabled", true))

func _save_all() -> void:
	# v0.6.1: one writer for the whole save file, so the high score and
	# the music setting can never wipe each other.
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH)
	cfg.set_value("scores", "high_score", high_score)
	cfg.set_value("settings", "music_enabled", music_enabled)
	cfg.save(SAVE_PATH)

func submit_score(score: int) -> void:
	last_score = score
	if score > high_score:
		high_score = score
		_save_all()

func play_sfx(parent: Node, name: String, volume_db: float = 0.0) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	var stream: AudioStream = load("res://assets/audio/%s.ogg" % name)
	p.stream = stream
	p.volume_db = volume_db
	p.bus = "Master"
	parent.add_child(p)
	p.play()
	p.finished.connect(p.queue_free)
	return p

func play_music(parent: Node, name: String, volume_db: float = -6.0) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	var stream: AudioStream = load("res://assets/audio/%s.ogg" % name)
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	p.stream = stream
	p.volume_db = volume_db
	# v0.6.1: music runs on its own bus so it can be muted alone
	if AudioServer.get_bus_index("Music") >= 0:
		p.bus = "Music"
	parent.add_child(p)
	p.play()
	return p

# ---------------- v0.6.1: music on/off ----------------

func music_bus_index() -> int:
	return AudioServer.get_bus_index("Music")

func _apply_music_bus() -> void:
	var idx := music_bus_index()
	if idx >= 0:
		AudioServer.set_bus_mute(idx, not music_enabled)

func set_music_enabled(on: bool) -> void:
	music_enabled = on
	_apply_music_bus()
	_save_all()
	music_toggled.emit(on)
	_show_music_toast()

func toggle_music() -> bool:
	set_music_enabled(not music_enabled)
	return music_enabled

func _input(event: InputEvent) -> void:
	# M toggles the music anywhere. Handled here (in _input, before the
	# scenes' _unhandled_input) so M never doubles as "any key" on the
	# start screen / story / clear overlays.
	if event is InputEventKey and event.pressed and not event.echo:
		var k := (event as InputEventKey).physical_keycode
		if k == KEY_M:
			toggle_music()
			get_viewport().set_input_as_handled()

func _ensure_toast_layer() -> void:
	if _toast_layer != null:
		return
	_toast_layer = CanvasLayer.new()
	_toast_layer.layer = 120
	_toast_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_toast_layer)
	_toast_label = chunky_label("", 30, Color(1, 0.9, 0.5))
	_toast_label.process_mode = Node.PROCESS_MODE_ALWAYS
	_toast_label.position = Vector2(440, 16)
	_toast_label.size = Vector2(400, 46)
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_layer.add_child(_toast_label)

func _show_music_toast() -> void:
	_ensure_toast_layer()
	_toast_label.text = "MUSIC ON" if music_enabled else "MUSIC OFF"
	_toast_label.modulate.a = 1.0
	var tw := _toast_label.create_tween()
	tw.tween_interval(0.9)
	tw.tween_property(_toast_label, "modulate:a", 0.0, 0.5)

func make_music_button() -> Button:
	## The ♪ toggle used on the start screen and in the pause overlay.
	## State (grey + slash) follows Game.music_enabled via the signal,
	## so the M key and the button never disagree.
	var b := Button.new()
	b.name = "MusicButton"
	b.text = "♪"
	b.tooltip_text = "Music on/off (M)"
	b.custom_minimum_size = Vector2(54, 46)
	b.process_mode = Node.PROCESS_MODE_ALWAYS
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 27)
	b.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
	b.add_theme_color_override("font_hover_color", Color(1.0, 0.92, 0.5))
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.13, 0.07, 0.22, 0.92)
	normal.border_color = Color(1.0, 0.75, 0.3)
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(10)
	b.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.22, 0.12, 0.34, 0.95)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", hover)
	var slash := Label.new()
	slash.name = "Slash"
	slash.text = "/"
	slash.position = Vector2(15, -4)
	slash.size = Vector2(24, 50)
	slash.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	slash.rotation = -0.5
	slash.pivot_offset = Vector2(12, 25)
	slash.add_theme_font_size_override("font_size", 34)
	slash.add_theme_color_override("font_color", Color(1.0, 0.35, 0.3))
	slash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(slash)
	var refresh := func() -> void:
		if not is_instance_valid(b):
			return
		slash.visible = not music_enabled
		b.modulate = Color(1, 1, 1) if music_enabled else Color(0.6, 0.6, 0.68)
	refresh.call()
	music_toggled.connect(func(_on: bool) -> void: refresh.call())
	b.pressed.connect(func() -> void: toggle_music())
	return b

# ---------------- v1.0.1: shared fonts ----------------
## Display: Cinzel Decorative Bold (Natanael Gama, OFL 1.1) — an
## engraved, all-capitals Roman face for titles and headings.
## UI/captions: Manrope (The Manrope Project Authors, OFL 1.1), a
## geometric sans — static Bold/SemiBold instances cut from the
## upstream variable font (see ui_font for why). Both typefaces
## come from Google Fonts (see NOTICE).

static var _display_font: Font = null
static var _caption_font: Font = null
static var _ui_font: Font = null

static func display_font() -> Font:
	## Cinzel Decorative Bold with a touch of letterspacing, for the
	## game title, stage/boss names and major overlay headings.
	if _display_font == null:
		var base := load("res://assets/fonts/CinzelDecorative-Bold.ttf") as FontFile
		if base != null:
			var fv := FontVariation.new()
			fv.base_font = base
			fv.spacing_glyph = 2
			_display_font = fv
		else:
			_display_font = base
	return _display_font

static func ui_font() -> Font:
	## Manrope Bold with +1 px glyph spacing — the HUD, labels,
	## buttons and overlay body text face. A STATIC instance is
	## bundled (Manrope-Bold.ttf): the upstream variable font's
	## default instance is ExtraLight (wght 200) and Godot 4.3 does
	## not apply FontVariation weight overrides to it, which
	## rendered all UI text hairline-thin. The static instances
	## (Bold 700 / SemiBold 600) were cut from that variable font
	## with fontTools and render exactly as named.
	if _ui_font == null:
		var base := load("res://assets/fonts/Manrope-Bold.ttf") as FontFile
		if base != null:
			var fv := FontVariation.new()
			fv.base_font = base
			fv.spacing_glyph = 1
			_ui_font = fv
		else:
			_ui_font = base
	return _ui_font

static func caption_font() -> Font:
	## Manrope SemiBold (static instance, see ui_font) — captions,
	## prompts and fine print (the start screen's PRESS ANY KEY,
	## story-screen hints, toasts).
	if _caption_font == null:
		var base := load("res://assets/fonts/Manrope-SemiBold.ttf") as FontFile
		if base != null:
			var fv := FontVariation.new()
			fv.base_font = base
			fv.spacing_glyph = 1
			_caption_font = fv
		else:
			_caption_font = base
	return _caption_font

static func display_label(text: String, size: int, color: Color) -> Label:
	## Headline label in the display font: warm fill, dark outline,
	## soft shadow — the story/hint panel headline style.
	var l := Label.new()
	l.text = text
	var s := LabelSettings.new()
	s.font = display_font()
	s.font_size = size
	s.font_color = color
	s.outline_size = maxi(4, size / 6)
	s.outline_color = Color(0.16, 0.05, 0.25, 1.0)
	s.shadow_color = Color(0, 0, 0, 0.45)
	s.shadow_offset = Vector2(3, 4)
	l.label_settings = s
	return l

static func caption_settings(size: int) -> LabelSettings:
	## Caption text style: Manrope, dark ink on the cream comic box.
	## Line spacing scales with the font size — roughly 30% of the
	## size — so multi-line captions breathe.
	var s := LabelSettings.new()
	s.font = caption_font()
	s.font_size = size
	s.font_color = Color(0.13, 0.07, 0.16, 1.0)
	s.line_spacing = maxi(5, int(round(size * 0.3)))
	return s

static func comic_box_style() -> StyleBoxFlat:
	## Cream/paper caption box with a dark border and rounded corners.
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1.0, 0.97, 0.87, 1.0)
	sb.border_color = Color(0.16, 0.08, 0.20, 1.0)
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(18)
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(2, 4)
	return sb

static func chunky_label(text: String, size: int, color: Color) -> Label:
	## The UI label style (name kept from the pre-v1.0.1 codebase):
	## Manrope bold, letterspaced, with a dark outline and soft
	## shadow so HUD text stays readable on bright scenery.
	var l := Label.new()
	l.text = text
	var s := LabelSettings.new()
	s.font = ui_font()
	s.font_size = size
	s.font_color = color
	s.outline_size = maxi(4, size / 8)
	s.outline_color = Color(0.16, 0.05, 0.25, 1.0)
	s.shadow_color = Color(0, 0, 0, 0.45)
	s.shadow_offset = Vector2(3, 4)
	l.label_settings = s
	return l
