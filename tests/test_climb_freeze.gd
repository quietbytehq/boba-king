extends SceneTree
## v0.6.1 regression test for the playtest note: the ladder
## climb animation kept alternating while Nugget hung STILL on a
## ladder. Method: real gameplay in Stage 1 — teleport Nugget to a
## ladder base, hold the real "move_up" action until he is climbing
## mid-ladder, release all input and compare the hero sprite's
## texture (and _climb_phase) across 40 frames: both must be frozen.
## Then hold "move_up" again: the texture must alternate between the
## two climb frames and _climb_phase must advance.

var _failed := false
var _stage: Node = null
var _mode := "load"
var _wait := 0
var _frames := 0
var _tex_a: Texture2D = null
var _phase_a := 0.0
var _seen: Dictionary = {}
var _t_begin := 0
var _last_mode := ""
var _mode_t0 := 0

func _mode_elapsed() -> float:
	return (Time.get_ticks_msec() - _mode_t0) / 1000.0

func _check(cond: bool, msg: String) -> void:
	if cond:
		print("PASS: ", msg)
	else:
		_failed = true
		print("FAIL: ", msg)

func _player() -> CharacterBody2D:
	return _stage.get("player")

func _hero() -> Sprite2D:
	return _stage.get("_hero_sprite")

func _finish() -> void:
	Input.action_release("move_up")
	print("RESULT: ", "FAIL" if _failed else "PASS")
	quit(1 if _failed else 0)

func _process(_delta: float) -> bool:
	_frames += 1
	if _t_begin == 0:
		_t_begin = Time.get_ticks_msec()
	if _mode != _last_mode:
		_last_mode = _mode
		_mode_t0 = Time.get_ticks_msec()
	# TIMING (laptop fix): the hang/move sampling windows were
	# pure frame counts (40/150) over animation state that advances
	# in _physics_process (fixed 60 Hz real time) — on a fast
	# laptop the windows could close before the climb phase had
	# real time to advance. Windows now also require minimum wall
	# time. Assertions unchanged.
	if (_frames > 30000 and (Time.get_ticks_msec() - _t_begin) / 1000.0 >= 120.0) \
			or (Time.get_ticks_msec() - _t_begin) / 1000.0 >= 600.0:
		_check(false, "timeout in mode %s" % _mode)
		_finish()
		return true
	match _mode:
		"load":
			var ps := load("res://scenes/stage1.tscn") as PackedScene
			_stage = ps.instantiate()
			root.add_child(_stage)
			for c in _stage.get_children():
				if c is Timer:
					(c as Timer).stop()
			_stage.set("hearts", 999)
			_mode = "settle"
			_wait = 0
		"settle":
			_stage.set("_invuln", 999.0)
			_wait += 1
			if _wait >= 12 and (_player() != null or _wait > 900):
				# Stage 1 ladder 1: Rect2(1150, 566, 44, 98), base floor y 664
				_player().position = Vector2(1172, 664)
				_player().velocity = Vector2.ZERO
				_mode = "grab"
				_wait = 0
		"grab":
			_wait += 1
			if _wait >= 4:
				Input.action_press("move_up")
				_mode = "climb_up"
				_wait = 0
		"climb_up":
			_wait += 1
			if bool(_stage.get("_climbing")) and _player().position.y < 632.0:
				Input.action_release("move_up")
				_mode = "hang_settle"
				_wait = 0
			elif _wait > 900 and _mode_elapsed() >= 10.0:
				_check(false, "Nugget never started climbing / never got mid-ladder")
				_finish()
		"hang_settle":
			_wait += 1
			if _wait >= 10:
				_tex_a = _hero().texture
				_phase_a = float(_stage.get("_climb_phase"))
				_seen.clear()
				_mode = "hang_check"
				_wait = 0
		"hang_check":
			_wait += 1
			_seen[_hero().texture] = true
			if _wait >= 40 and _mode_elapsed() >= 0.5:
				_check(bool(_stage.get("_climbing")), "still hanging on the ladder after input release")
				_check(_seen.size() == 1 and _seen.has(_tex_a),
					"climb frame FROZEN while hanging still (textures seen: %d)" % _seen.size())
				_check(is_equal_approx(float(_stage.get("_climb_phase")), _phase_a),
					"_climb_phase frozen while hanging (%.3f -> %.3f)" % [_phase_a, float(_stage.get("_climb_phase"))])
				var path := _tex_a.resource_path if _tex_a else ""
				_check(path.ends_with("nugget_walk_1.png") or path.ends_with("nugget_walk_3.png"),
					"frozen frame is a climb frame, not a ground/run frame (got %s)" % path)
				Input.action_press("move_up")
				_seen.clear()
				_mode = "move_check"
				_wait = 0
		"move_check":
			_wait += 1
			_seen[_hero().texture] = true
			if (_wait >= 150 and _mode_elapsed() >= 1.0) \
					or (not bool(_stage.get("_climbing")) and _mode_elapsed() >= 1.0) \
					or _mode_elapsed() >= 15.0:
				Input.action_release("move_up")
				_check(_seen.size() >= 2,
					"climb frames ALTERNATE while climbing (textures seen: %d)" % _seen.size())
				_check(float(_stage.get("_climb_phase")) > _phase_a + 0.5,
					"_climb_phase advances while climbing (%.3f -> %.3f)" % [_phase_a, float(_stage.get("_climb_phase"))])
				_finish()
	return false
