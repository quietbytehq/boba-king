extends SceneTree
## v0.6.1: music toggle. Asserts the Music bus exists and is the only
## thing muted, the SFX path (Master bus) is untouched, the setting
## persists to the save file, the Game autoload's M-key handler flips
## it, and the start screen carries a ♪ button whose slash state
## follows the setting. Leaves music ON at the end.

var _failed := false
var _step := 0
var _wait := 0
var _frames := 0
var _stage: Node = null
var _master_vol := 0.0
var _t_step := 0
var _frames_at_step := 0
var _t_begin := 0

func _stamp() -> void:
	_t_step = Time.get_ticks_msec()
	_frames_at_step = _frames

func _expired(sec: float) -> bool:
	return (Time.get_ticks_msec() - _t_step) / 1000.0 >= sec or (_frames - _frames_at_step) >= 30000

func _check(cond: bool, msg: String) -> void:
	if cond:
		print("PASS: ", msg)
	else:
		_failed = true
		print("FAIL: ", msg)

func _game() -> Node:
	return root.get_node("Game")

func _find_button(n: Node) -> Button:
	if n is Button and n.name == "MusicButton":
		return n as Button
	for c in n.get_children():
		var b := _find_button(c)
		if b != null:
			return b
	return null

func _finish() -> void:
	print("RESULT: ", "FAIL" if _failed else "PASS")
	quit(1 if _failed else 0)

func _process(_delta: float) -> bool:
	_frames += 1
	if _t_begin == 0:
		_t_begin = Time.get_ticks_msec()
	if _frames > 300000 or (Time.get_ticks_msec() - _t_begin) / 1000.0 >= 120.0:
		_check(false, "timeout at step %d" % _step)
		_finish()
		return true
	var g = _game()
	match _step:
		0:
			_master_vol = AudioServer.get_bus_volume_db(0)
			var idx: int = g.music_bus_index()
			_check(idx >= 0, "Music bus exists (index %d)" % idx)
			_check(bool(g.music_enabled), "music defaults to ON")
			_check(not AudioServer.is_bus_mute(idx), "Music bus starts unmuted")
			var host := Node.new()
			root.add_child(host)
			var mp = g.play_music(host, "music_main", -10.0)
			_check(mp != null and String(mp.bus) == "Music",
				"music player routes to the Music bus (got %s)" % (mp.bus if mp else "null"))
			var sp = g.play_sfx(host, "sfx_blip", -6.0)
			_check(sp != null and String(sp.bus) == "Master",
				"SFX player stays on the Master bus (got %s)" % (sp.bus if sp else "null"))
			host.queue_free()
			_step = 1
		1:
			g.set_music_enabled(false)
			_check(not bool(g.music_enabled), "toggle off: setting flips to false")
			_check(AudioServer.is_bus_mute(g.music_bus_index()), "toggle off: Music bus muted")
			_check(not AudioServer.is_bus_mute(0), "toggle off: Master (SFX) bus NOT muted")
			_check(is_equal_approx(AudioServer.get_bus_volume_db(0), _master_vol),
				"toggle off: Master (SFX) volume unchanged")
			var cfg := ConfigFile.new()
			var ok := cfg.load(g.SAVE_PATH) == OK
			_check(ok and not bool(cfg.get_value("settings", "music_enabled", true)),
				"toggle off: choice persisted to the save file")
			# the M-key handler on the autoload
			var ev := InputEventKey.new()
			ev.physical_keycode = KEY_M
			ev.pressed = true
			g._input(ev)
			_check(bool(g.music_enabled), "M key toggles the music back on")
			_check(not AudioServer.is_bus_mute(g.music_bus_index()), "M key: Music bus unmuted again")
			var ps := load("res://scenes/start_screen.tscn") as PackedScene
			_stage = ps.instantiate()
			root.add_child(_stage)
			_step = 2
			_wait = 0
			_stamp()
		2:
			# TIMING (laptop fix): was a fixed 6-frame wait — the
			# start screen builds its button in the deferred
			# _ready(), and a headless frame count is not a clock.
			# Poll for the button (or a real-second timeout).
			if _find_button(_stage) != null or _expired(10.0):
				var btn := _find_button(_stage)
				_check(btn != null, "start screen carries a music button")
				if btn != null:
					var slash := btn.get_node_or_null("Slash")
					_check(slash != null and not (slash as Label).visible,
						"button shows the ON state (no slash) while music is on")
					btn.pressed.emit()
					_check(not bool(g.music_enabled), "button click toggles the music off")
					_check(slash != null and (slash as Label).visible,
						"button shows the OFF state (slash) after the click")
					btn.pressed.emit()
					_check(bool(g.music_enabled), "button click toggles the music back on")
				# v1.0.1: on to the in-stage HUD button (Stage 1).
				_stage.queue_free()
				_step = 3
				_stamp()
		3:
			# wait for the start screen to actually free, then load
			# Stage 1 (its HUD builds in the deferred _ready()).
			if not is_instance_valid(_stage) or _expired(10.0):
				var ps1 := load("res://scenes/stage1.tscn") as PackedScene
				_stage = ps1.instantiate()
				root.add_child(_stage)
				_step = 4
				_stamp()
		4:
			# v1.0.1: every stage HUD carries its own ♪ button so the
			# music can be flipped mid-play, no pause needed.
			if _find_button(_stage) != null or _expired(15.0):
				var btn := _find_button(_stage)
				_check(btn != null, "stage 1 HUD carries a music button")
				if btn != null:
					_check(not paused, "stage is not paused while its HUD button is used")
					var slash := btn.get_node_or_null("Slash")
					_check(slash != null and not (slash as Label).visible,
						"stage button shows the ON state (no slash) while music is on")
					btn.pressed.emit()
					_check(not bool(g.music_enabled), "stage button click toggles the music off")
					_check(AudioServer.is_bus_mute(g.music_bus_index()),
						"stage button click mutes the Music bus")
					_check(slash != null and (slash as Label).visible,
						"stage button shows the OFF state (slash) after the click")
					btn.pressed.emit()
					_check(bool(g.music_enabled), "stage button click toggles the music back on")
				_finish()
	return false
