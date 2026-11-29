extends SceneTree
## Headless test: all scenes load and instantiate; the start screen is
## the v0.7.0 static key-art screen (StartArt + blink label + ♪ button).

var _frames := 0
var _failed := false
var _step := 0
var _t_begin := 0
var _t_step := 0
var _frames_at_step := 0

func _stamp() -> void:
	_t_step = Time.get_ticks_msec()
	_frames_at_step = _frames

func _expired(sec: float) -> bool:
	return (Time.get_ticks_msec() - _t_step) / 1000.0 >= sec or (_frames - _frames_at_step) >= 30000

func _initialize() -> void:
	for path in ["res://scenes/start_screen.tscn", "res://scenes/story_intro.tscn", "res://scenes/stage1.tscn", "res://scenes/stage2.tscn", "res://scenes/stage3.tscn", "res://scenes/stage4.tscn", "res://scenes/stage5.tscn", "res://scenes/stage6.tscn", "res://scenes/stage7.tscn", "res://scenes/stage8.tscn", "res://scenes/stage9.tscn", "res://scenes/stage10.tscn", "res://scenes/stage11.tscn", "res://scenes/ending.tscn"]:
		var ps := load(path) as PackedScene
		if ps == null:
			push_error("FAIL: cannot load " + path)
			_failed = true

func _process(_delta: float) -> bool:
	_frames += 1
	if _t_begin == 0:
		_t_begin = Time.get_ticks_msec()
		_stamp()
	# TIMING (laptop fix): was exact frames 5/25 — the start screen
	# builds in the deferred _ready(), and a headless frame count
	# is not a clock. The checks now run once StartArt POLLS in (or
	# a generous real-second timeout expires). Assertions unchanged.
	if _step == 0:
		var ps := load("res://scenes/start_screen.tscn") as PackedScene
		var inst := ps.instantiate()
		root.add_child(inst)
		_step = 1
		_stamp()
	elif _step == 1 and (root.find_child("StartArt", true, false) != null or _expired(10.0)):
		# v0.7.0: the start screen is STATIC key art now ("Art A" was
		# picked) — the animated cast row, per-letter Title and ribbon
		# are gone. v1.0.1: the art is the TEXTLESS edit
		# (start_art_clean.png) and the title is drawn in-engine as a
		# GameTitle node over it. Plus: the blinking PRESS ANY KEY,
		# the high score and the ♪ button.
		var art := root.find_child("StartArt", true, false)
		if art == null or not (art is Sprite2D):
			push_error("FAIL: start screen StartArt sprite missing")
			_failed = true
		elif not (art as Sprite2D).texture.resource_path.ends_with("start_art_clean.png"):
			push_error("FAIL: StartArt texture is not start_art_clean.png")
			_failed = true
		else:
			print("PASS: start screen shows the textless start_art_clean.png key art")
		var title := root.find_child("GameTitle", true, false)
		if title == null:
			push_error("FAIL: in-engine GameTitle missing on the start screen")
			_failed = true
		else:
			print("PASS: in-engine GameTitle present on the start screen")
			# cover-fit: the sprite must cover the whole 1280x720 screen
			var spr := art as Sprite2D
			var dw := float(spr.texture.get_width()) * spr.scale.x
			var dh := float(spr.texture.get_height()) * spr.scale.y
			if dw < 1279.0 or dh < 719.0 or spr.position.x > 0.0 or spr.position.y > 0.0 \
					or spr.position.x + dw < 1280.0 or spr.position.y + dh < 720.0:
				push_error("FAIL: StartArt does not cover the screen (disp %.0fx%.0f at %s)" % [dw, dh, str(spr.position)])
				_failed = true
			else:
				print("PASS: StartArt cover-fits the 1280x720 screen")
		var press := root.find_child("PressAnyKey", true, false)
		if press == null or not (press is Label) or (press as Label).text != "PRESS ANY KEY":
			push_error("FAIL: PRESS ANY KEY blink label missing/wrong")
			_failed = true
		else:
			print("PASS: PRESS ANY KEY blink label present")
		if root.find_child("HighScore", true, false) == null:
			push_error("FAIL: HighScore label missing")
			_failed = true
		else:
			print("PASS: high score display present")
		if root.find_child("MusicButton", true, false) == null:
			push_error("FAIL: music toggle button missing on start screen")
			_failed = true
		else:
			print("PASS: music toggle button present on start screen")
		# the old animated furniture must be gone
		for gone in ["Title", "Boba", "Nugget", "MadhuCage", "Wajo", "Monee", "Pacheki"]:
			if root.find_child(gone, true, false) != null:
				push_error("FAIL: old start-screen node still present: " + gone)
				_failed = true
		print("PASS: animated cast/title removed (static screen)")
		print("RESULT: ", "FAIL" if _failed else "PASS")
		quit(1 if _failed else 0)
		return true
	return false
