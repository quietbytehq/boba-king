extends SceneTree
## v0.8.0: conveyor belts carry the player (playtest note: "when character
## stands on it the character should move with belt"). Method: real
## gameplay — teleport Nugget onto a belt in Stage 2, give NO input,
## and measure his drift: the ground belt must carry him right at the
## cargo's speed (+55 px/s), the upper P3 belt at +42 px/s, plain
## floor must not drift at all, walking must ADD on top of the belt
## (with it and against it), and the belt must not push him in the
## air. Stage 1 and Stage 3 ground belts get spot checks.

var _failed := false
var _stage: Node = null
var _mode := "load2"
var _wait := 0
var _frames := 0
var _x0 := 0.0
var _t0 := 0
var _air_vx_max := 0.0
var _t_begin := 0
var _last_mode := ""
var _mode_t0 := 0
var _pending_pos := Vector2.ZERO
var _pending_mode := ""

func _mode_elapsed() -> float:
	return (Time.get_ticks_msec() - _mode_t0) / 1000.0

func _load_and_place(path: String, hazards: Array, pos: Vector2, next_mode: String) -> void:
	_load(path, hazards)
	_pending_pos = pos
	_pending_mode = next_mode
	_mode = "wait_place"
	_wait = 0

## Ride/walk windows are measured in WALL time and asserted as
## speeds (px/s): in a headless test run the _process frame count is
## not a reliable clock, but the belt's px/s is the actual contract.
func _rate(dx: float) -> float:
	return dx / maxf(0.05, (Time.get_ticks_msec() - _t0) / 1000.0)

func _mark() -> void:
	_x0 = _player().position.x
	_t0 = Time.get_ticks_msec()

func _check(cond: bool, msg: String) -> void:
	if cond:
		print("PASS: ", msg)
	else:
		_failed = true
		print("FAIL: ", msg)

func _player() -> CharacterBody2D:
	return _stage.get("player")

func _finish() -> void:
	for a in ["move_left", "move_right", "jump"]:
		Input.action_release(a)
	print("RESULT: ", "FAIL" if _failed else "PASS")
	quit(1 if _failed else 0)

func _load(path: String, hazards: Array) -> void:
	if _stage != null:
		_stage.queue_free()
		_stage = null
	_stage = (load(path) as PackedScene).instantiate()
	root.add_child(_stage)
	# no hazards may touch Nugget mid-measurement
	for c in _stage.get_children():
		if c is Timer:
			(c as Timer).stop()
	_stage.set("hearts", 999)
	_stage.set("_invuln", 99999.0)
	for arr in hazards:
		_stage.set(arr, [])

func _place(pos: Vector2) -> void:
	_player().position = pos
	_player().velocity = Vector2.ZERO

func _process(_delta: float) -> bool:
	_frames += 1
	if _t_begin == 0:
		_t_begin = Time.get_ticks_msec()
	if _mode != _last_mode:
		_last_mode = _mode
		_mode_t0 = Time.get_ticks_msec()
	# TIMING (laptop fix): ride/walk windows were frame counts
	# (90/60) while the belt carry happens in _physics_process
	# (fixed 60 Hz real time) — on a fast laptop the window could
	# close before a single physics tick moved Nugget. Windows now
	# require BOTH the frame count AND a minimum wall time; loads
	# poll for the player (built in the deferred _ready()) before
	# placing him. Assertions (the measured px/s rates) unchanged.
	if (_frames > 30000 and (Time.get_ticks_msec() - _t_begin) / 1000.0 >= 120.0) \
			or (Time.get_ticks_msec() - _t_begin) / 1000.0 >= 600.0:
		_check(false, "timeout in mode %s" % _mode)
		_finish()
		return true
	match _mode:
		"load2":
			_load_and_place("res://scenes/stage2.tscn", ["_sprockets", "_bolts", "_barrels"],
				Vector2(800, 664), "settle_ground")
		"wait_place":
			if _player() != null:
				_place(_pending_pos)
				_mode = _pending_mode
				_wait = 0
			elif _wait > 900 and _mode_elapsed() >= 10.0:
				_check(false, "stage never became ready to place Nugget")
				_finish()
			else:
				_wait += 1
		"settle_ground":
			_wait += 1
			if _player().is_on_floor() and _wait >= 15:
				_mark()
				_mode = "ride_ground"
				_wait = 0
			elif _wait > 900 and _mode_elapsed() >= 10.0:
				_check(false, "never settled on the Stage 2 ground belt")
				_finish()
		"ride_ground":
			_wait += 1
			if _wait >= 90 and (Time.get_ticks_msec() - _t0) / 1000.0 >= 1.2:
				var dx := _player().position.x - _x0
				var rate := _rate(dx)
				_check(rate > 38.0 and rate < 72.0,
					"S2 ground belt carries a standing Nugget right at ~55 px/s (measured %.1f px/s)" % rate)
				# belt must not push him in the air: jump straight up
				Input.action_press("jump")
				_mode = "jump_press"
				_wait = 0
		"jump_press":
			_wait += 1
			# hold the press until a physics tick actually launches
			# him (a fixed 3-frame tap can fall entirely between
			# physics ticks, making the airborne check vacuous)
			if not _player().is_on_floor() or _wait > 900:
				Input.action_release("jump")
				_air_vx_max = 0.0
				_mode = "air"
				_wait = 0
		"air":
			_wait += 1
			var p := _player()
			if not p.is_on_floor():
				# skip the first 3 airborne samples: on the launch
				# frame itself he is still in belt contact (grounded
				# when the jump began) — what must NOT happen is the
				# belt pushing him through the whole arc
				if _wait > 3:
					_air_vx_max = maxf(_air_vx_max, absf(p.velocity.x))
			elif _wait > 10:
				_check(_air_vx_max < 1.0,
					"S2 belt does not push Nugget while airborne (max |vx| %.2f)" % _air_vx_max)
				# a full jump from the belt lands on P1 (y 576), not
				# back on the ground belt — put him back on the belt
				# so the walk checks measure belt vs walk on the
				# ground belt they are about (assertions unchanged)
				_place(Vector2(800, 664))
				Input.action_press("move_right")
				_mode = "walk_with_press"
				_wait = 0
			elif _wait > 900 and _mode_elapsed() >= 10.0:
				_check(false, "jump from the belt never landed")
				_finish()
		"walk_with_press":
			_wait += 1
			if _player().is_on_floor() and _wait >= 5:
				_mark()
				_mode = "walk_with"
				_wait = 0
		"walk_with":
			_wait += 1
			if _wait >= 60 and (Time.get_ticks_msec() - _t0) / 1000.0 >= 0.8:
				Input.action_release("move_right")
				var dx := _player().position.x - _x0
				var rate := _rate(dx)
				_check(rate > 230.0,
					"S2 walking right adds on top of the belt (measured %.1f px/s; walk 260 + belt 55 = 315)" % rate)
				Input.action_press("move_left")
				_mode = "walk_against_press"
				_wait = 0
		"walk_against_press":
			_wait += 1
			if _wait >= 5:
				_mark()
				_mode = "walk_against"
				_wait = 0
		"walk_against":
			_wait += 1
			if _wait >= 60 and (Time.get_ticks_msec() - _t0) / 1000.0 >= 0.8:
				Input.action_release("move_left")
				var dx := _player().position.x - _x0
				var rate := _rate(dx)
				_check(rate < -135.0 and rate > -248.0,
					"S2 walking left beats the belt but is slowed by it (measured %.1f px/s; walk -260 + belt 55 = -205)" % rate)
				_place(Vector2(300, 664))
				_mode = "settle_floor"
				_wait = 0
		"settle_floor":
			_wait += 1
			if _player().is_on_floor() and _wait >= 15:
				_mark()
				_mode = "ride_floor"
				_wait = 0
			elif _wait > 900 and _mode_elapsed() >= 10.0:
				_check(false, "never settled on plain floor")
				_finish()
		"ride_floor":
			_wait += 1
			if _wait >= 90 and (Time.get_ticks_msec() - _t0) / 1000.0 >= 1.2:
				var dx := _player().position.x - _x0
				_check(absf(dx) <= 3.0,
					"S2 plain floor does not drift (dx %.2f over the ride window)" % dx)
				_place(Vector2(700, 400))
				_mode = "settle_upper"
				_wait = 0
		"settle_upper":
			_wait += 1
			if _player().is_on_floor() and _wait >= 15:
				_mark()
				_mode = "ride_upper"
				_wait = 0
			elif _wait > 900 and _mode_elapsed() >= 10.0:
				_check(false, "never settled on the Stage 2 P3 belt")
				_finish()
		"ride_upper":
			_wait += 1
			if _wait >= 90 and (Time.get_ticks_msec() - _t0) / 1000.0 >= 1.2:
				var dx := _player().position.x - _x0
				var rate := _rate(dx)
				_check(rate > 28.0 and rate < 56.0,
					"S2 upper belt carries a standing Nugget right at ~42 px/s (measured %.1f px/s)" % rate)
				_load_and_place("res://scenes/stage1.tscn", ["_barrels"],
					Vector2(800, 664), "settle_s1")
		"settle_s1":
			_wait += 1
			if _player().is_on_floor() and _wait >= 15:
				_mark()
				_mode = "ride_s1"
				_wait = 0
			elif _wait > 900 and _mode_elapsed() >= 10.0:
				_check(false, "never settled on the Stage 1 ground belt")
				_finish()
		"ride_s1":
			_wait += 1
			if _wait >= 90 and (Time.get_ticks_msec() - _t0) / 1000.0 >= 1.2:
				var dx := _player().position.x - _x0
				var rate := _rate(dx)
				_check(rate > 38.0 and rate < 72.0,
					"S1 ground belt carries a standing Nugget right at ~55 px/s (measured %.1f px/s)" % rate)
				_load_and_place("res://scenes/stage3.tscn", ["_monkeys", "_wrenches", "_barrels"],
					Vector2(800, 664), "settle_s3")
		"settle_s3":
			_wait += 1
			if _player().is_on_floor() and _wait >= 15:
				_mark()
				_mode = "ride_s3"
				_wait = 0
			elif _wait > 900 and _mode_elapsed() >= 10.0:
				_check(false, "never settled on the Stage 3 ground belt")
				_finish()
		"ride_s3":
			_wait += 1
			if _wait >= 90 and (Time.get_ticks_msec() - _t0) / 1000.0 >= 1.2:
				var dx := _player().position.x - _x0
				var rate := _rate(dx)
				_check(rate > 38.0 and rate < 72.0,
					"S3 ground belt carries a standing Nugget right at ~55 px/s (measured %.1f px/s)" % rate)
				_finish()
	return false
