extends Node2D
## Start screen: STATIC key art + live elements. The v0.7.0 poster
## carried the title painted in; v1.0.1 uses a TEXTLESS edit of that
## poster (start_art_clean.png — the painted "BOBA KING / THE GOLDEN
## GEAR" lettering was removed and the area repainted as sky, glass
## dome, gears and girders) and draws the title IN-ENGINE over it:
## "BOBA KING" in Cinzel Decorative, two-tone gold with a dark
## outline and soft shadow. No subtitle ribbon — the Golden Gear
## plot is retired. Live elements: the title, the slim-gold PRESS
## ANY KEY with the smooth sine fade blink (bottom band, on a subtle
## dark pill so it stays readable over the art), the high score, the
## ♪ music toggle (top-right, v0.6.1 behaviour) and the version
## footer.
## Cover-fit: the art is 1920x1280 (3:2), the screen 1280x720 (16:9).
## The cover scale (2/3) matches the width exactly and overflows
## ~133 px vertically; the crop is biased to the top (offset -10 px =
## 15 art px) so Boba stays fully in frame — the rest of the crop
## comes off the bottom, underneath the prompt band.

var _press: Label
var _t: float = 0.0
var _started: bool = false

func _ready() -> void:
	var art := Sprite2D.new()
	art.name = "StartArt"
	art.texture = load("res://assets/sprites/start_art_clean.png")
	art.centered = false
	var k := maxf(1280.0 / float(art.texture.get_width()),
		720.0 / float(art.texture.get_height()))
	art.scale = Vector2.ONE * k
	art.position = Vector2(0, -10)
	add_child(art)

	# v1.0.1: the game title, drawn in-engine over the textless art.
	add_child(_make_title())

	# high score, centred over a subtle dark pill for legibility
	var hs_pill := Panel.new()
	hs_pill.position = Vector2(468, 590)
	hs_pill.size = Vector2(344, 42)
	var hsb := StyleBoxFlat.new()
	hsb.bg_color = Color(0.05, 0.02, 0.10, 0.45)
	hsb.set_corner_radius_all(14)
	hs_pill.add_theme_stylebox_override("panel", hsb)
	add_child(hs_pill)
	var hs := Game.chunky_label("HIGH SCORE  %06d" % Game.high_score, 24, Color(1.0, 0.9, 0.5))
	hs.name = "HighScore"
	hs.position = Vector2(480, 598)
	hs.size = Vector2(320, 30)
	hs.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hs.z_index = 5
	add_child(hs)

	# FINER press-any-key: slim elegant gold Manrope, smooth fade blink,
	# in the bottom band where it covers no faces (barrels live there).
	var pill := Panel.new()
	pill.position = Vector2(428, 640)
	pill.size = Vector2(424, 54)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.02, 0.10, 0.50)
	sb.set_corner_radius_all(20)
	pill.add_theme_stylebox_override("panel", sb)
	add_child(pill)
	_press = Label.new()
	_press.name = "PressAnyKey"
	_press.text = "PRESS ANY KEY"
	var ps := LabelSettings.new()
	ps.font = Game.caption_font()
	ps.font_size = 30
	ps.font_color = Color(1.0, 0.86, 0.45)
	ps.outline_size = 3
	ps.outline_color = Color(0.35, 0.2, 0.02, 0.9)
	ps.shadow_color = Color(1.0, 0.75, 0.25, 0.55)
	ps.shadow_offset = Vector2(0, 0)
	ps.shadow_size = 8
	_press.label_settings = ps
	_press.position = Vector2(428, 647)
	_press.size = Vector2(424, 42)
	_press.z_index = 5
	_press.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_press)

	var footer := Game.chunky_label("© 2026 QUIET BYTE", 22, Color(0.9, 0.85, 1.0))
	footer.position = Vector2(24, 682)
	footer.z_index = 5
	add_child(footer)
	var ver := Game.chunky_label("v1.0.3", 22, Color(0.9, 0.85, 1.0))
	ver.name = "VersionFooter"
	ver.position = Vector2(1190, 682)
	ver.z_index = 5
	add_child(ver)

	# v0.6.1: music toggle button, top-right (the M key works too)
	var mb := Game.make_music_button()
	mb.position = Vector2(1210, 14)
	mb.z_index = 95
	add_child(mb)
	Game.play_music(self, "music_main", -5.0)

func _make_title() -> Control:
	## "BOBA KING" in Cinzel Decorative with a classic two-tone gold
	## treatment: a deep-gold base label, and an identical bright-gold
	## label clipped to the top ~52% laid over it, so every letter
	## reads bright at the top and rich at the bottom. Dark outline +
	## soft shadow come from Game.display_label's shared style.
	var root := Control.new()
	root.name = "GameTitle"
	root.position = Vector2(40, 12)
	root.size = Vector2(1200, 186)
	root.z_index = 5
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var base := Game.display_label("BOBA KING", 148, Color(0.78, 0.50, 0.05))
	base.size = Vector2(1200, 186)
	base.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(base)
	var clip := Control.new()
	clip.name = "TitleSheen"
	clip.clip_contents = true
	clip.size = Vector2(1200, 97)
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(clip)
	var top := Game.display_label("BOBA KING", 148, Color(1.0, 0.90, 0.48))
	top.size = Vector2(1200, 186)
	top.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.add_child(top)
	return root

func _process(delta: float) -> void:
	_t += delta
	# smooth sine fade blink (NOT hard on/off) — the finer-text request
	_press.modulate.a = 0.30 + 0.70 * (0.5 + 0.5 * sin(_t * 2.3))

func _unhandled_input(event: InputEvent) -> void:
	if _started:
		return
	if (event is InputEventKey and event.pressed and not event.echo) \
		or (event is InputEventMouseButton and event.pressed) \
		or (event is InputEventJoypadButton and event.pressed):
		_started = true
		Game.play_sfx(self, "sfx_blip")
		get_tree().change_scene_to_file("res://scenes/story_intro.tscn")
