extends SceneTree
## v1.0.2: Thor-style hammer throw. Drives the REAL stages:
## - Stage 11 (journey framework): throwing spawns the flying
##   hammer; it flies out to ~HAMMER_FLY_RANGE, flips to the return
##   pass, homes back and is caught (and can be thrown again); the
##   outbound pass takes exactly 1 HP off Boba (one hit per pass).
## - Stage 1: a thrown hammer smashes a rolling barrel mid-flight
##   (+100, the contact reward) without Nugget touching it.
## - Stage 2: a thrown hammer takes 1 HP off the boss Sprocket.
## - Stage 3: a thrown hammer takes 1 HP off the Captain.
## Real-time polling throughout (frame counts are not a clock).

var _frames := 0
var _stage: Node = null
var _failed := false
var _phase := "load"  # load | a_throw | a_out | a_catch | a_rethrow | b_load | b_throw | c_load | c_throw | d_load | d_throw | done
var _t_begin := 0
var _t_step := 0
var _frames_at_step := 0
var _saw_back := false
var _max_dx := 0.0
var _score0 := 0
var _barrel_id := 0  # instance id of OUR stage-1 barrel (a freed
# Node reference compares == null in GDScript, so track the id)

func _stamp() -> void:
	_t_step = Time.get_ticks_msec()
	_frames_at_step = _frames

func _expired(sec: float) -> bool:
	return (Time.get_ticks_msec() - _t_step) / 1000.0 >= sec or (_frames - _frames_at_step) >= 30000

func _check(cond: bool, what: String) -> void:
	if cond:
		print("PASS: ", what)
	else:
		push_error("FAIL: " + what)
		_failed = true

func _load_stage(n: int) -> void:
	if _stage != null:
		_stage.queue_free()
		_stage = null
	var ps := load("res://scenes/stage%d.tscn" % n) as PackedScene
	if ps == null:
		push_error("FAIL: stage%d does not load" % n)
		_failed = true
		return
	_stage = ps.instantiate()
	root.add_child(_stage)
	_stamp()

func _initialize() -> void:
	_t_begin = Time.get_ticks_msec()
	_load_stage(11)

func _player() -> Node2D:
	return _stage.get("player")

func _fly() -> Node:
	return _stage.get("_hammer_fly")

func _process(_delta: float) -> bool:
	_frames += 1
	if _stage == null:
		return false
	match _phase:
		"load":  # Stage 11 ready
			if _frames - _frames_at_step < 2 or _stage.get("player") == null or _stage.get("_boss") == null:
				if _expired(20.0):
					_check(false, "S11 ready within timeout")
					_finish()
				return false
			_stage.set("hearts", 99)
			_stage.set("_invuln", 9999.0)
			_phase = "a_throw"
		"a_throw":
			# stand (well, hover) 160 px left of Boba, face right, throw
			var bp := (_stage.get("_boss") as Node2D).position
			_player().position = bp + Vector2(-160, 0)
			_player().velocity = Vector2.ZERO
			_stage.set("_facing", 1.0)
			_stage.set("_hammer_time", 12.0)
			_stage.call("_throw_hammer")
			_check(_fly() != null, "S11 throw spawns the flying hammer")
			_saw_back = false
			_max_dx = 0.0
			_phase = "a_out"
			_stamp()
		"a_out":
			var f := _fly()
			if f != null:
				_max_dx = maxf(_max_dx, absf((f as Node2D).position.x - float(_stage.get("_hammer_fly_from").x)))
				if String(_stage.get("_hammer_fly_phase")) == "back":
					_saw_back = true
					# the outbound pass is complete the moment the
					# return begins: exactly one hit may have landed
					_check(int(_stage.get("_boss_hp")) == 7,
						"S11 thrown hammer takes exactly 1 HP off Boba on the outbound pass (HP=%d)" % int(_stage.get("_boss_hp")))
					_phase = "a_catch"
					_stamp()
					return false
			if _expired(3.0):
				_check(false, "S11 hammer reaches its range and turns back")
				_phase = "a_catch"
				_stamp()
		"a_catch":
			if _fly() == null:
				_check(_saw_back, "S11 hammer flips to the return pass")
				_check(_max_dx >= 300.0, "S11 hammer flies out to ~320 px range (max %.0f)" % _max_dx)
				_check(true, "S11 hammer returns and is caught")
				_phase = "a_rethrow"
				_stamp()
			elif _expired(4.0):
				_check(false, "S11 hammer returns and is caught")
				_phase = "a_rethrow"
				_stamp()
		"a_rethrow":
			_stage.set("_hammer_time", 12.0)
			_stage.call("_throw_hammer")
			_check(_fly() != null, "S11 hammer can be thrown again after the catch")
			_load_stage(1)
			_phase = "b_load"
		"b_load":  # Stage 1 ready
			if _frames - _frames_at_step < 2 or _stage.get("player") == null:
				if _expired(20.0):
					_check(false, "S1 ready within timeout")
					_finish()
				return false
			_stage.set("hearts", 99)
			_stage.set("_invuln", 9999.0)
			# only OUR barrel may exist: stop the timer, clear the field
			(_stage.get("barrel_timer") as Timer).stop()
			var bs: Array = _stage.get("_barrels")
			for b in bs:
				(b["node"] as Node).queue_free()
			bs.clear()
			_phase = "b_throw"
		"b_throw":
			_player().position = Vector2(700, 240)  # top platform
			_player().velocity = Vector2.ZERO
			_stage.set("_facing", 1.0)
			_stage.set("_hammer_time", 12.0)
			_stage.call("spawn_barrel")  # rolls in from x=915, dir -1
			var bs2: Array = _stage.get("_barrels")
			_check(bs2.size() == 1, "S1 barrel spawned for the throw test")
			if bs2.size() == 1:
				_barrel_id = (bs2[0]["node"] as Node).get_instance_id()
			_score0 = int(_stage.get("score"))
			_stage.call("_throw_hammer")
			_check(_fly() != null, "S1 throw spawns the flying hammer")
			_phase = "b_wait"
			_stamp()
		"b_wait":
			var ours_alive := false
			for b in (_stage.get("_barrels") as Array):
				if (b["node"] as Node).get_instance_id() == _barrel_id:
					ours_alive = true
			if not ours_alive:
				_check(int(_stage.get("score")) == _score0 + 100,
					"S1 thrown hammer smashes the barrel mid-flight (+100)")
				_phase = "b_catch"
				_stamp()
			elif _expired(3.0):
				_check(false, "S1 thrown hammer smashes the barrel mid-flight")
				_phase = "b_catch"
				_stamp()
		"b_catch":
			if _fly() == null:
				_check(true, "S1 hammer returns and is caught")
				_load_stage(2)
				_phase = "c_load"
			elif _expired(4.0):
				_check(false, "S1 hammer returns and is caught")
				_load_stage(2)
				_phase = "c_load"
		"c_load":  # Stage 2 ready
			if _frames - _frames_at_step < 2 or _stage.get("player") == null \
					or (_stage.get("_sprockets") as Array).size() < 3:
				if _expired(20.0):
					_check(false, "S2 ready within timeout")
					_finish()
				return false
			_stage.set("hearts", 99)
			_stage.set("_invuln", 9999.0)
			_phase = "c_throw"
		"c_throw":
			var sk: Array = _stage.get("_sprockets")
			var bp2 := (sk[2]["node"] as Node2D).position
			_player().position = bp2 + Vector2(-160, 0)
			_player().velocity = Vector2.ZERO
			_stage.set("_facing", 1.0)
			_stage.set("_hammer_time", 12.0)
			_stage.call("_throw_hammer")
			_check(_fly() != null, "S2 throw spawns the flying hammer")
			_phase = "c_wait"
			_stamp()
		"c_wait":
			var sk2: Array = _stage.get("_sprockets")
			if int(sk2[2].get("hp", 3)) == 2:
				_check(true, "S2 thrown hammer takes 1 HP off the boss Sprocket")
				_load_stage(3)
				_phase = "d_load"
			elif _expired(3.0):
				_check(false, "S2 thrown hammer takes 1 HP off the boss Sprocket (HP=%d)" % int(sk2[2].get("hp", 3)))
				_load_stage(3)
				_phase = "d_load"
		"d_load":  # Stage 3 ready
			if _frames - _frames_at_step < 2 or _stage.get("player") == null \
					or (_stage.get("_monkeys") as Array).size() < 4:
				if _expired(20.0):
					_check(false, "S3 ready within timeout")
					_finish()
				return false
			_stage.set("hearts", 99)
			_stage.set("_invuln", 9999.0)
			_phase = "d_throw"
		"d_throw":
			var mk: Array = _stage.get("_monkeys")
			var cp := (mk[3]["node"] as Node2D).position
			_player().position = cp + Vector2(-160, 0)
			_player().velocity = Vector2.ZERO
			_stage.set("_facing", 1.0)
			_stage.set("_hammer_time", 12.0)
			_stage.call("_throw_hammer")
			_check(_fly() != null, "S3 throw spawns the flying hammer")
			_phase = "d_wait"
			_stamp()
		"d_wait":
			var mk2: Array = _stage.get("_monkeys")
			if int(mk2[3].get("hp", 3)) == 2:
				_check(true, "S3 thrown hammer takes 1 HP off the Captain")
				_finish()
			elif _expired(3.0):
				_check(false, "S3 thrown hammer takes 1 HP off the Captain (HP=%d)" % int(mk2[3].get("hp", 3)))
				_finish()
	if _frames > 2000000 or (Time.get_ticks_msec() - _t_begin) / 1000.0 >= 300.0:
		_finish()
		return true
	return false

func _finish() -> void:
	if _phase == "done":
		return
	_phase = "done"
	print("RESULT: ", "FAIL" if _failed else "PASS")
	quit(1 if _failed else 0)
