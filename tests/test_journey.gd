extends SceneTree
## v1.0.0: every journey stage (4-11) loads on the shared framework
## with its boss, 12 burgers, 2 hammers, intro card, boss HP pips and
## the right next-scene wiring.
##
## TIMING (laptop fix): the stage builds its player/boss/pickups in
## _ready(), which is DEFERRED — it does not run inside add_child()
## from _initialize() — and a headless run's _process frame count is
## not a clock (frame 1 alone can arrive ~1 s after launch on a slow
## VM, or hundreds of frames can pass in that second on a fast
## laptop). The old test ran each stage's checks on a fixed frame
## count (every 12 frames), so on the laptop the checks fired again
## and again before the stage existed. Now each stage is POLLED
## until it reports ready (player built, boss configured, pickups
## placed), the checks run ONCE, and the stage only fails if a
## generous timeout — 20 real seconds, with a high frame ceiling as
## a hang-guard — expires first. Every assertion is unchanged.

const EXPECTED := {
	4: ["pincha", 3, "res://scenes/stage5.tscn"],
	5: ["python", 3, "res://scenes/stage6.tscn"],
	6: ["buggy", 3, "res://scenes/stage7.tscn"],
	7: ["sparky", 3, "res://scenes/stage8.tscn"],
	8: ["grease", 3, "res://scenes/stage9.tscn"],
	9: ["golu", 5, "res://scenes/stage10.tscn"],
	10: ["forklift", 3, "res://scenes/stage11.tscn"],
	11: ["boba", 8, "res://scenes/ending.tscn"],
}

const READY_TIMEOUT_SEC := 20.0
const READY_FRAME_CEILING := 30000
const GLOBAL_TIMEOUT_SEC := 300.0
const GLOBAL_FRAME_CEILING := 400000

var _frames := 0
var _stage: Node = null
var _failed := false
var _n := 4
var _t_begin := 0
var _t_load := 0
var _frames_at_load := 0
var _checked := true
var _load_failed := false

func _check(cond: bool, what: String) -> void:
	if cond:
		print("PASS: ", what)
	else:
		push_error("FAIL: " + what)
		_failed = true

func _finish() -> bool:
	print("RESULT: ", "FAIL" if _failed else "PASS")
	quit(1 if _failed else 0)
	return true

func _load_stage(n: int) -> void:
	if _stage != null:
		_stage.queue_free()
		_stage = null
	_t_load = Time.get_ticks_msec()
	_frames_at_load = _frames
	_checked = false
	var ps := load("res://scenes/stage%d.tscn" % n) as PackedScene
	if ps == null:
		push_error("FAIL: stage%d scene does not load" % n)
		_failed = true
		_load_failed = true
		return
	_stage = ps.instantiate()
	root.add_child(_stage)

func _stage_ready() -> bool:
	if _stage == null:
		return false
	# at least 2 frames since the load, so the previous stage's
	# queue_free() has flushed and the find_child() checks below
	# cannot see the old stage's Boss / intro card / HP pips
	if _frames - _frames_at_load < 2:
		return false
	if _stage.get("player") == null:
		return false
	if String(_stage.get("_boss_kind")) == "":
		return false
	if _stage.get("_boss") == null:
		return false
	if (_stage.get("_pickups") as Array).is_empty():
		return false
	return true

func _wait_expired() -> bool:
	var elapsed := (Time.get_ticks_msec() - _t_load) / 1000.0
	return elapsed >= READY_TIMEOUT_SEC or (_frames - _frames_at_load) >= READY_FRAME_CEILING

func _run_checks() -> void:
	var exp: Array = EXPECTED[_n]
	_check(_stage.get("player") != null, "S%d player exists" % _n)
	_check(String(_stage.get("_boss_kind")) == String(exp[0]),
		"S%d boss kind is %s (got %s)" % [_n, exp[0], _stage.get("_boss_kind")])
	_check(int(_stage.get("_boss_hp")) == int(exp[1]), "S%d boss HP is %d" % [_n, int(exp[1])])
	_check(root.find_child("Boss", true, false) != null, "S%d Boss node present" % _n)
	var pickups: Array = _stage.get("_pickups")
	_check(pickups.size() == 12, "S%d has 12 burger pickups (got %d)" % [_n, pickups.size()])
	var hammers: Array = _stage.get("_hammer_pickups")
	_check(hammers.size() == 2, "S%d has 2 hammer pickups (got %d)" % [_n, hammers.size()])
	_check(root.find_child("StageIntroCard", true, false) != null, "S%d intro card shown" % _n)
	var pips := root.find_child("BossHP", true, false) as HBoxContainer
	_check(pips != null and pips.get_child_count() == int(exp[1]), "S%d boss HP pips = %d" % [_n, int(exp[1])])
	var cfg: Dictionary = _stage.get("_c")
	_check(String(cfg.get("next", "")) == String(exp[2]), "S%d next scene is %s" % [_n, exp[2]])

func _initialize() -> void:
	_t_begin = Time.get_ticks_msec()
	_load_stage(4)

func _process(_delta: float) -> bool:
	_frames += 1
	var total_elapsed := (Time.get_ticks_msec() - _t_begin) / 1000.0
	if total_elapsed >= GLOBAL_TIMEOUT_SEC or _frames >= GLOBAL_FRAME_CEILING:
		if not _checked and _stage != null:
			_run_checks()
		return _finish()
	if _load_failed:
		return _finish()
	if _stage == null:
		return false
	if not _checked:
		if _stage_ready() or _wait_expired():
			# ready — or the timeout expired, in which case the same
			# checks run once and fail on whatever is missing
			_run_checks()
			_checked = true
			_n += 1
			if _n > 11:
				return _finish()
			_load_stage(_n)
	return false
