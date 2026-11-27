extends SceneTree
## Headless test: Stage 3 loads with the hardest Ground Floor barrel
## rhythm (2.2 s / speed 120), 3 Wrench Monkeys that throw on demand,
## 12 cheeseburgers, 2 hammers, the WRENCH MONKEY CAPTAIN boss (HP 3,
## hammer-only, defeat clears the stage) and NO saw beat / has_saw
## (v1.0.0: both removed with the retired plot).

var _frames := 0
var _stage: Node = null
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

func _check(cond: bool, what: String) -> void:
	if cond:
		print("PASS: ", what)
	else:
		push_error("FAIL: " + what)
		_failed = true

func _initialize() -> void:
	var ps := load("res://scenes/stage3.tscn") as PackedScene
	if ps == null:
		push_error("FAIL: stage3 scene does not load")
		_failed = true
		return
	_stage = ps.instantiate()
	root.add_child(_stage)
	_t_begin = Time.get_ticks_msec()
	_stamp()

func _process(_delta: float) -> bool:
	_frames += 1
	if _stage == null and _failed:
		print("RESULT: FAIL")
		quit(1)
		return true
	# TIMING (laptop fix): was exact frames 30/45/90 — the stage is
	# built in the deferred _ready(), while a headless frame count
	# is not a clock. Each block now runs once its state POLLS in
	# (or a generous real-second timeout expires). Assertions
	# unchanged.
	if _step == 0 and _stage != null and ((_stage.get("player") != null and (_stage.get("_monkeys") as Array).size() > 0) or _expired(20.0)):
		_check(_stage.get("player") != null, "player (Nugget) exists in Stage 3")
		# v0.5.1: idle pose + Monee +10% cameo, same fixes as Stage 1
		var idle_tex3: Texture2D = _stage.get("_idle_tex")
		_check(idle_tex3 != null and idle_tex3.resource_path.ends_with("nugget_idle.png"),
			"Stage 3 idle texture is nugget_idle.png")
		var monee3 := root.find_child("Monee", true, false)
		_check(monee3 != null, "Monee cameo node present in Stage 3")
		if monee3 is Sprite2D:
			var mspr3 := monee3 as Sprite2D
			var mh3 := float(mspr3.texture.get_height()) * mspr3.scale.y
			_check(absf(mh3 - 96.8) < 2.0, "Stage 3 Monee cameo height is 96.8 (+10%%) (got %.1f)" % mh3)
		var script: GDScript = load("res://scripts/stage3.gd")
		_check(is_equal_approx(float(script.BARREL_SPEED), 120.0),
			"Stage 3 BARREL_SPEED is 120 (got %s)" % str(script.BARREL_SPEED))
		var timer: Timer = _stage.get("barrel_timer")
		_check(timer != null and is_equal_approx(timer.wait_time, 2.2),
			"barrel timer interval is 2.2 s")
		var monkeys: Array = _stage.get("_monkeys")
		_check(monkeys.size() >= 2, "at least 2 Wrench Monkeys (got %d)" % monkeys.size())
		_check(root.find_child("WrenchMonkey1", true, false) != null, "WrenchMonkey1 present")
		var pickups: Array = _stage.get("_pickups")
		_check(pickups.size() == 12, "12 cheeseburger pickups placed (got %d)" % pickups.size())
		# v0.7.0: the pickup sprite is the cheeseburger, not the banana
		var all_burger3 := pickups.size() > 0
		for p in pickups:
			var pn: Sprite2D = p["node"]
			if pn == null or not pn.texture.resource_path.ends_with("burger.png"):
				all_burger3 = false
		_check(all_burger3, "every Stage 3 pickup sprite is the cheeseburger")
		var hammers: Array = _stage.get("_hammer_pickups")
		_check(hammers.size() == 2, "2 hammer pickups placed (got %d)" % hammers.size())
		_check(_stage.has_method("throw_wrench"), "throw_wrench method exists")
		_check(not _stage.has_method("trigger_saw_beat"), "saw beat is REMOVED (no trigger_saw_beat)")
		_check(_stage.has_method("_hit_captain"), "_hit_captain boss handler exists")
		_check(_stage.has_method("_stage_clear"), "stage clear handler exists")
		var captain := root.find_child("WrenchCaptain", true, false)
		_check(captain != null, "WrenchCaptain boss node present")
		var monkeys_all: Array = _stage.get("_monkeys")
		_check(monkeys_all.size() == 4, "3 minion monkeys + the Captain (got %d)" % monkeys_all.size())
		_check(int(monkeys_all[3].get("hp", 0)) == 3, "Captain has HP 3")
		var game := root.get_node_or_null("Game")
		_check(game != null and game.get("has_saw") == null, "Game.has_saw flag is REMOVED")
		_stage.call("throw_wrench", 0)
		_step = 1
		_stamp()
	if _step == 1 and _stage != null and ((_stage.get("_wrenches") as Array).size() >= 1 or _expired(10.0)):
		var wrenches: Array = _stage.get("_wrenches")
		_check(wrenches.size() >= 1, "a wrench was thrown on demand (got %d)" % wrenches.size())
		# scripted boss fight: three hammer hits beat the Captain
		_stage.call("_hit_captain", 3)
		var mks: Array = _stage.get("_monkeys")
		_check(int(mks[3].get("hp", 0)) == 2, "Captain HP drops to 2 after one hammer hit (got %d)" % int(mks[3].get("hp", 0)))
		_stage.call("_hit_captain", 3)
		_stage.call("_hit_captain", 3)
		_check(bool(mks[3].get("dead", false)), "Captain defeated after 3 hammer hits")
		_check(bool(_stage.get("_finished")), "Captain defeat clears Stage 3")
		_step = 2
		_stamp()
	if _step == 2 and _stage != null and _frames - _frames_at_step >= 15 and (Time.get_ticks_msec() - _t_step) / 1000.0 >= 0.3:
		_check(root.find_child("DroppedSaw", true, false) == null, "no DroppedSaw node exists any more")
		print("RESULT: ", "FAIL" if _failed else "PASS")
		quit(1 if _failed else 0)
		return true
	if _frames > 100000 or (Time.get_ticks_msec() - _t_begin) / 1000.0 >= 120.0:
		print("RESULT: ", "FAIL" if _failed else "PASS")
		quit(1 if _failed else 0)
		return true
	return false
