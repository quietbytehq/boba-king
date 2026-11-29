extends SceneTree
## v1.0.2: Stage 11's Boba King MUST actually attack (playtest bug:
## "Kong is not hitting or throwing anything"). Root cause was in
## journey_stage.gd's _update_barrels: a falling barrel could only
## land inside a ~3 px window, so boss-thrown barrels tunnelled
## through every floor and out of the world. This test runs the
## REAL Stage 11 scene and proves, in real time:
## - Boba throws barrels, and a thrown barrel LANDS on his platform
##   (vy == 0 at the platform's rest height) instead of tunnelling;
## - a thrown barrel MOVES toward the player (aimed);
## - Boba's CONTACT damage hurts Nugget (no hammer, no i-frames);
## - at HP <= 2 the BARREL RAIN fires (a volley of barrels at once).
## Real-time polling throughout (frame counts are not a clock —
## the laptop fix from test_bosses.gd applies here too).

var _frames := 0
var _stage: Node = null
var _failed := false
var _phase := "load"  # load | attacks | contact | rain | done
var _t_begin := 0
var _t_step := 0
var _frames_at_step := 0
var _tracked := {}  # barrel instance id -> x when first seen
var _saw_barrel := false
var _saw_landed := false
var _saw_moved := false
var _contact_primed := false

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

func _initialize() -> void:
	_t_begin = Time.get_ticks_msec()
	var ps := load("res://scenes/stage11.tscn") as PackedScene
	if ps == null:
		push_error("FAIL: stage11 does not load")
		_failed = true
		return
	_stage = ps.instantiate()
	root.add_child(_stage)
	_stamp()

func _player() -> Node2D:
	return _stage.get("player")

func _process(_delta: float) -> bool:
	_frames += 1
	if _stage == null:
		return false
	match _phase:
		"load":
			if _frames - _frames_at_step < 2 or _stage.get("player") == null or _stage.get("_boss") == null:
				if _expired(20.0):
					_check(false, "S11 boss ready within timeout")
					_finish()
				return false
			_check(int(_stage.get("_boss_hp")) == 8, "S11 Boba is up with HP 8")
			# keep Nugget alive through the observation phases
			_stage.set("hearts", 99)
			_phase = "attacks"
			_stamp()
		"attacks":
			var barrels: Array = _stage.get("_barrels")
			for b in barrels:
				var sp: Node2D = b["node"]
				_saw_barrel = true
				# LANDED on the boss's own platform: rest height is
				# surface 224 - radius 23 = 201, and vy is exactly 0
				# only while resting/rolling (never mid-fall)
				if float(b.get("vy", 1.0)) == 0.0 and absf(sp.position.y - 201.0) < 6.0:
					_saw_landed = true
				var id := sp.get_instance_id()
				if not _tracked.has(id):
					_tracked[id] = sp.position.x
				elif sp.position.x <= float(_tracked[id]) - 30.0:
					_saw_moved = true  # rolling/falling toward Nugget (he is to the left)
			if (_saw_barrel and _saw_landed and _saw_moved) or _expired(12.0):
				_check(_saw_barrel, "S11 Boba throws barrels (at least one exists)")
				_check(_saw_landed, "S11 thrown barrel LANDS on the top platform (no tunnelling)")
				_check(_saw_moved, "S11 barrel moves toward the player")
				_phase = "contact"
				_stamp()
		"contact":
			# isolate boss contact: clear thrown barrels every frame
			# so only Boba's body can hurt Nugget here
			var barrels2: Array = _stage.get("_barrels")
			for b in barrels2:
				(b["node"] as Node).queue_free()
			barrels2.clear()
			if not _contact_primed:
				_contact_primed = true
				_stage.set("hearts", 3)
				_stage.set("_hammer_time", 0.0)
				_stage.set("_invuln", 0.0)
			var bp := (_stage.get("_boss") as Node2D).position
			_player().position = bp + Vector2(0, 24)
			_player().velocity = Vector2.ZERO
			if int(_stage.get("hearts")) < 3:
				_check(true, "S11 Boba CONTACT damage hurts Nugget")
				_phase = "rain"
				_stamp()
			elif _expired(4.0):
				_check(false, "S11 Boba CONTACT damage hurts Nugget")
				_phase = "rain"
				_stamp()
		"rain":
			_stage.set("hearts", 99)
			_stage.set("_boss_hp", 2)
			var n := (_stage.get("_barrels") as Array).size()
			if n >= 3:
				_check(true, "S11 BARREL RAIN fires at low HP (%d barrels live at once)" % n)
				_finish()
			elif _expired(10.0):
				_check(false, "S11 BARREL RAIN fires at low HP (max concurrent barrels seen < 3)")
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
