extends SceneTree
## v1.0.0: Wajo's supply drops. Trigger points fire as Nugget climbs;
## a launched crate parachutes down, lands, and opens on touch:
## pre-boss kind always grants the hammer; the mid-stage kind grants
## a heart when hurt, else the burger bunch. Checked in Stage 1 (old
## framework) and Stage 4 (journey framework).

var _frames := 0
var _stage: Node = null
var _failed := false
var _step := 0
var _drop: Node2D = null
var _bananas_before := 0
var _t_begin := 0
var _t_step := 0
var _frames_at_step := 0

func _stamp() -> void:
	_t_step = Time.get_ticks_msec()
	_frames_at_step = _frames

func _expired(sec: float) -> bool:
	return (Time.get_ticks_msec() - _t_step) / 1000.0 >= sec or (_frames - _frames_at_step) >= 30000

func _finish() -> bool:
	print("RESULT: ", "FAIL" if _failed else "PASS")
	quit(1 if _failed else 0)
	return true

func _check(cond: bool, what: String) -> void:
	if cond:
		print("PASS: ", what)
	else:
		push_error("FAIL: " + what)
		_failed = true

func _load_stage(path: String) -> void:
	if _stage != null:
		_stage.queue_free()
		_stage = null
	var ps := load(path) as PackedScene
	_stage = ps.instantiate()
	root.add_child(_stage)

func _initialize() -> void:
	_load_stage("res://scenes/stage1.tscn")
	_t_begin = Time.get_ticks_msec()
	_stamp()

func _player() -> Node2D:
	return _stage.get("player")

func _process(_delta: float) -> bool:
	_frames += 1
	if _frames > 200000 or (Time.get_ticks_msec() - _t_begin) / 1000.0 >= 180.0:
		_check(false, "supply test timeout at step %d" % _step)
		return _finish()
	if _stage == null:
		return false
	# TIMING (laptop fix): steps were gated on frame counts (10/8)
	# — stages build in the deferred _ready() and crate grants are
	# applied by the stage's physics/process in real time, while a
	# headless frame count is not a clock. Steps now POLL for the
	# state they need (or a generous real-second timeout expires).
	# Assertions unchanged.
	match _step:
		0:
			if _player() == null and not _expired(20.0):
				return false
			if _player() == null:
				_check(false, "S1 player exists within timeout")
				return _finish()
			if true:
				# triggers: teleport Nugget into the boss zone band
				_player().position = Vector2(300, 300)
				SupplyDrop.check_triggers(_stage, _stage.get("_supply_state"), 470.0, 370.0)
				var st: Dictionary = _stage.get("_supply_state")
				_check(bool(st.get("boss_done", false)), "S1 pre-boss supply trigger fires in the boss zone")
				var drops: Array = _stage.get("_supply_drops")
				_check(drops.size() >= 1, "S1 a supply crate was launched (got %d)" % drops.size())
				_drop = null
				for d in drops:
					if String(d.get("_kind")) == "hammer":
						_drop = d
				if _drop == null and drops.size() > 0:
					_drop = drops[0]
				_check(_drop.get_script() != null and String(_drop.get_script().resource_path).ends_with("supply_drop.gd"), "crate node is a SupplyDrop")
				_check(root.find_child("WajoWave", true, false) != null, "Wajo waves the crate off")
				# land it quickly and open it with a touch
				_drop.position.y = float(_drop.get("_land_y")) - 15.0
				_step = 1
		1:
			if _drop.get("_landed"):
				_player().position = _drop.position + Vector2(0, 24)
				_step = 2
				_frames = 0
				_stamp()
		2:
			if float(_stage.get("_hammer_time")) > 0.0 or _expired(5.0):
				_check(float(_stage.get("_hammer_time")) > 0.0, "S1 pre-boss crate grants the HAMMER (got %.1f)" % float(_stage.get("_hammer_time")))
				# mid-stage crate: hurt Nugget first -> heart grant
				_stage.set("hearts", 2)
				_drop = SupplyDrop.launch(_stage, 700.0, "auto")
				_drop.position.y = float(_drop.get("_land_y")) - 15.0
				_step = 3
		3:
			if _drop.get("_landed"):
				_player().position = _drop.position + Vector2(0, 24)
				_step = 4
				_frames = 0
				_stamp()
		4:
			if int(_stage.get("hearts")) == 3 or _expired(5.0):
				_check(int(_stage.get("hearts")) == 3, "S1 mid crate grants +1 HEART when hurt (hearts=%d)" % int(_stage.get("hearts")))
				# full hearts -> burger bunch instead
				_bananas_before = int(_stage.get("bananas"))
				_drop = SupplyDrop.launch(_stage, 700.0, "auto")
				_drop.position.y = float(_drop.get("_land_y")) - 15.0
				_step = 5
		5:
			if _drop.get("_landed"):
				_player().position = _drop.position + Vector2(0, 24)
				_step = 6
				_frames = 0
				_stamp()
		6:
			if int(_stage.get("bananas")) == _bananas_before + 3 or _expired(5.0):
				_check(int(_stage.get("bananas")) == _bananas_before + 3,
					"S1 mid crate grants the burger bunch at full hearts (bananas=%d)" % int(_stage.get("bananas")))
				_load_stage("res://scenes/stage4.tscn")
				_step = 7
				_frames = 0
				_stamp()
		7:
			if _player() == null and not _expired(20.0):
				return false
			if _player() == null:
				_check(false, "S4 player exists within timeout")
				return _finish()
			if true:
				_drop = SupplyDrop.launch(_stage, 600.0, "hammer")
				_drop.position.y = float(_drop.get("_land_y")) - 15.0
				_step = 8
		8:
			if _drop.get("_landed"):
				_player().position = _drop.position + Vector2(0, 24)
				_step = 9
				_frames = 0
				_stamp()
		9:
			if float(_stage.get("_hammer_time")) > 0.0 or _expired(5.0):
				_check(float(_stage.get("_hammer_time")) > 0.0, "S4 (journey) supply crate grants the HAMMER")
				print("RESULT: ", "FAIL" if _failed else "PASS")
				quit(1 if _failed else 0)
				return true
	return false
