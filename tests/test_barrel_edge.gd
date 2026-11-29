extends SceneTree
## v1.0.3 regression test for QA BUG 1 (v1.0.2 QA sweep): a barrel
## rolling off the end of the ground used to lose floor support
## ~36 px before its despawn margin (the support window was ±4 px,
## the despawn margin -40 / 1320), so it free-fell diagonally
## through the corner and despawned BELOW the floor line
## (measured (-25, 776) in Stage 1 vs the y=641 ground rest
## height). The fix extends the support window of any platform
## flush with the world's edge out to the despawn margin, in
## _update_barrels (journey_stage.gd + stage1/2/3.gd).
## This test runs the REAL Stage 1 scene, adopts the first barrel
## that comes to rest on the ground, follows it to despawn, and
## proves it never sinks below the floor line and leaves the
## world at rest height. Real-time polling (frame counts are not
## a clock). Probe original: tests/qa/test_qa_barrel_edge.gd.

var _stage: Node = null
var _failed := false
var _phase := "load"
var _t_step := 0
var _t_begin := 0
var _track_id := -1
var _max_y := -999.0
var _last_pos := Vector2.ZERO
var _despawned := false

func _stamp() -> void:
	_t_step = Time.get_ticks_msec()

func _elapsed() -> float:
	return (Time.get_ticks_msec() - _t_step) / 1000.0

func _check(cond: bool, what: String) -> void:
	if cond:
		print("PASS: ", what)
	else:
		push_error("FAIL: " + what)
		_failed = true

func _initialize() -> void:
	_t_begin = Time.get_ticks_msec()
	var ps := load("res://scenes/stage1.tscn") as PackedScene
	_stage = ps.instantiate()
	root.add_child(_stage)
	_stamp()

func _watch() -> void:
	var barrels: Array = _stage.get("_barrels")
	if _track_id < 0:
		# adopt the first barrel resting on the ground (centre y 641)
		for b in barrels:
			var sp: Node2D = b["node"]
			if absf(sp.position.y - 641.0) < 4.0 and float(b.get("vy", 1.0)) == 0.0:
				_track_id = sp.get_instance_id()
				_max_y = sp.position.y
				_last_pos = sp.position
		return
	var found := false
	for b in barrels:
		var sp: Node2D = b["node"]
		if sp.get_instance_id() == _track_id:
			found = true
			_max_y = maxf(_max_y, sp.position.y)
			_last_pos = sp.position
	if not found:
		_despawned = true

func _process(_delta: float) -> bool:
	if (Time.get_ticks_msec() - _t_begin) / 1000.0 > 120.0:
		_check(false, "barrel-edge regression test finished within timeout")
		_finish()
		return true
	match _phase:
		"load":
			if _stage.get("player") != null and _elapsed() > 0.5:
				# Keep Nugget unhurtable for the long watch: barrels
				# rolling through him must neither kill him nor be
				# destroyed. (This used the god-mode dev flag until
				# that feature was removed for the public release.)
				_stage.set("_invuln", 1.0e9)
				_phase = "watch"
				_stamp()
		"watch":
			_watch()
			if _despawned:
				_check(_track_id >= 0, "a ground barrel was tracked to the world edge")
				_check(_max_y <= 650.0, "barrel never sank below the floor line while exiting (max y %.0f, floor rest 641)" % _max_y)
				_check(absf(_last_pos.y - 641.0) <= 6.0, "barrel despawned at ground rest height (last pos %s)" % str(_last_pos))
				_check(_last_pos.x < -30.0 or _last_pos.x > 1310.0, "barrel despawned at the world edge margin (last pos %s)" % str(_last_pos))
				_finish()
			elif _elapsed() > 90.0:
				_check(false, "tracked ground barrel despawned within 90 s")
				_finish()
	return false

func _finish() -> void:
	if _phase == "done":
		return
	_phase = "done"
	print("RESULT: ", "FAIL" if _failed else "PASS")
	quit(1 if _failed else 0)
