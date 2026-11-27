extends SceneTree
## v1.0.0: DRIVEN BOSS FIGHTS. For Stage 2's Sprocket boss and every
## journey boss (Stages 4-11): the boss cannot be damaged without
## the hammer (hammer-only rule), scripted hammer hits defeat it,
## and defeat clears the stage. Stage 11 also frees Madhu.

var _frames := 0
var _stage: Node = null
var _failed := false
var _order: Array = [2, 4, 5, 6, 7, 8, 9, 10, 11]
var _idx := 0
var _phase := "load"  # load | probe | fight | freed | next
var _wait := 0
var _attempts := 0
var _last_hp := -1
var _t_begin := 0
var _t_step := 0
var _frames_at_step := 0
var _fight_hold := false

func _stamp() -> void:
	_t_step = Time.get_ticks_msec()
	_frames_at_step = _frames

func _expired(sec: float) -> bool:
	return (Time.get_ticks_msec() - _t_step) / 1000.0 >= sec or (_frames - _frames_at_step) >= 30000

func _boss_ready() -> bool:
	# the boss roster is built in each stage's deferred _ready();
	# >=2 frames since the load so the previous stage has flushed
	if _stage == null or _frames - _frames_at_step < 2:
		return false
	if _stage.get("player") == null:
		return false
	if _n() == 2:
		return (_stage.get("_sprockets") as Array).size() >= 3
	return _stage.get("_boss") != null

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
	_load_stage(2)

func _n() -> int:
	return int(_order[_idx])

func _player() -> Node2D:
	return _stage.get("player")

func _boss_hp() -> int:
	if _n() == 2:
		var sk: Array = _stage.get("_sprockets")
		return int(sk[2].get("hp", 0))
	return int(_stage.get("_boss_hp"))

func _boss_pos() -> Vector2:
	if _n() == 2:
		var sk: Array = _stage.get("_sprockets")
		return (sk[2]["node"] as Node2D).position
	return (_stage.get("_boss") as Node2D).position

func _place_player_for_hit() -> void:
	## Put Nugget in a damaging spot for the current boss kind.
	var bp := _boss_pos()
	var target := bp + Vector2(0, 24)
	if _n() == 4:  # Pincha: strike from BEHIND the armoured front
		var d: Dictionary = _stage.get("_boss_data")
		d["dir"] = 1.0
		target = bp + Vector2(-50, 24)
	elif _n() == 2:
		target = bp + Vector2(0, 24)
	_player().position = target
	_player().velocity = Vector2.ZERO

func _prime_boss() -> void:
	## Kind-specific setup so the scripted hit can land, and the
	## framework's hit cooldown is reset for exactly one hit.
	if _n() == 2:
		var sk: Array = _stage.get("_sprockets")
		sk[2]["hit_cd"] = 0.0
		return
	_stage.set("_boss_hit_cd", 0.0)
	if _n() == 5:  # Python: hold him exposed
		var d: Dictionary = _stage.get("_boss_data")
		d["phase"] = "exposed"
		d["t"] = 999.0
		(_stage.get("_boss") as Node2D).visible = true
	elif _n() == 10:  # Forklift: hold the crash stun
		var d2: Dictionary = _stage.get("_boss_data")
		d2["stunned"] = true
		d2["stun_t"] = 999.0

func _defeated() -> bool:
	if _n() == 2:
		var sk: Array = _stage.get("_sprockets")
		return bool(sk[2].get("dead", false))
	return String(_stage.get("_boss_state")) == "defeated"

func _process(_delta: float) -> bool:
	_frames += 1
	if _stage == null:
		return false
	# TIMING (laptop fix): phases were gated on frame counts
	# (8/4/170/10) — but bosses are built in the deferred _ready()
	# and hammer hits land in _physics_process (fixed 60 Hz real
	# time), while a headless _process frame count is not a clock:
	# on a fast laptop those waits expired before the boss existed
	# or before a single physics tick could land a hit. Phases now
	# POLL for readiness / real elapsed time (frame counts remain
	# only as minimums). Assertions unchanged.
	match _phase:
		"load":
			if not _boss_ready():
				if _expired(20.0):
					_check(false, "S%d boss ready within timeout" % _n())
					_phase = "next"
				return false
			_check(_boss_hp() > 0, "S%d boss is up with HP %d" % [_n(), _boss_hp()])
			_last_hp = _boss_hp()
			# hammer-only probe: stand on the boss WITHOUT the hammer
			_stage.set("_hammer_time", 0.0)
			_place_player_for_hit()
			_phase = "probe"
			_stamp()
		"probe":
			# give physics real time to (not) land a contact hit:
			# at least 8 frames AND at least 0.35 real seconds
			if _frames - _frames_at_step < 8 or (Time.get_ticks_msec() - _t_step) / 1000.0 < 0.35:
				return false
			_check(_boss_hp() == _last_hp, "S%d boss takes NO damage without the hammer" % _n())
			_stage.set("hearts", 3)
			_stage.set("_invuln", 9999.0)
			_attempts = 0
			_phase = "fight"
		"fight":
			if _fight_hold:
				# one attempt per >=4 frames AND >=0.1 real seconds,
				# so physics ticks actually process the scripted hit
				if _frames - _frames_at_step >= 4 and (Time.get_ticks_msec() - _t_step) / 1000.0 >= 0.1:
					_fight_hold = false
				else:
					return false
			if _defeated():
				_check(true, "S%d boss defeated by scripted hammer hits" % _n())
				_check(bool(_stage.get("_finished")), "S%d boss defeat clears the stage" % _n())
				if _n() == 11:
					_phase = "freed"
					_stamp()
				else:
					_phase = "next"
				return false
			_attempts += 1
			if _attempts > 200:
				_check(false, "S%d boss could not be defeated (HP stuck at %d)" % [_n(), _boss_hp()])
				_phase = "next"
				return false
			_prime_boss()
			_place_player_for_hit()
			_stage.set("_hammer_time", 5.0)
			_stage.set("_invuln", 9999.0)
			_fight_hold = true
			_stamp()
		"freed":
			# the freedom sequence is a real-time TWEEN: _freed
			# flips immediately, but the cage only lowers/opens
			# and MadhuFree only appears ~1.1 s later. Poll for
			# the finished state (or time out) before checking.
			var cage := root.find_child("MadhuCage", true, false) as Node2D
			var free_done := bool(_stage.get("_freed")) \
				and root.find_child("MadhuFree", true, false) != null \
				and cage != null and not cage.visible
			if not free_done and not _expired(15.0):
				return false
			_check(bool(_stage.get("_freed")), "S11 freedom sequence ran (_freed)")
			_check(root.find_child("MadhuFree", true, false) != null, "S11 Madhu hops out FREE")
			_check(not (root.find_child("MadhuCage", true, false) as Node2D).visible, "S11 cage is open/empty")
			_phase = "next"
		"next":
			_idx += 1
			if _idx >= _order.size():
				print("RESULT: ", "FAIL" if _failed else "PASS")
				quit(1 if _failed else 0)
				return true
			_load_stage(_n())
			_phase = "load"
	if _frames > 2000000 or (Time.get_ticks_msec() - _t_begin) / 1000.0 >= 600.0:
		print("RESULT: ", "FAIL" if _failed else "PASS")
		quit(1 if _failed else 0)
		return true
	return false
