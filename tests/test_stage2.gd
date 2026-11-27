extends SceneTree
## Headless test: Stage 2 loads with Sprocket (x2), the rideable lift,
## the harder barrel rhythm (2.4 s / speed 110), 12 cheeseburgers, 2 hammers,
## a working bolt drop and a stage-clear handler.

var _frames := 0
var _stage: Node = null
var _failed := false
var _lift_y0 := -1.0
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
	var ps := load("res://scenes/stage2.tscn") as PackedScene
	if ps == null:
		push_error("FAIL: stage2 scene does not load")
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
	# TIMING (laptop fix): was exact frames 30/45/110 — the stage is
	# built in the deferred _ready() and the lift travels in
	# _physics_process (real time), while a headless frame count is
	# not a clock. Each block now runs once its state POLLS in (or a
	# generous real-second timeout expires). Assertions unchanged.
	if _step == 0 and _stage != null and (_stage.get("player") != null or _expired(20.0)):
		_check(_stage.get("player") != null, "player (Nugget) exists in Stage 2")
		# v0.5.1: idle pose + Monee +10% cameo, same fixes as Stage 1
		var idle_tex2: Texture2D = _stage.get("_idle_tex")
		_check(idle_tex2 != null and idle_tex2.resource_path.ends_with("nugget_idle.png"),
			"Stage 2 idle texture is nugget_idle.png")
		var monee2 := root.find_child("Monee", true, false)
		_check(monee2 != null, "Monee cameo node present in Stage 2")
		if monee2 is Sprite2D:
			var mspr2 := monee2 as Sprite2D
			var mh2 := float(mspr2.texture.get_height()) * mspr2.scale.y
			_check(absf(mh2 - 96.8) < 2.0, "Stage 2 Monee cameo height is 96.8 (+10%%) (got %.1f)" % mh2)
		var script: GDScript = load("res://scripts/stage2.gd")
		_check(is_equal_approx(float(script.BARREL_SPEED), 110.0),
			"Stage 2 BARREL_SPEED is 110 (got %s)" % str(script.BARREL_SPEED))
		var timer: Timer = _stage.get("barrel_timer")
		_check(timer != null and is_equal_approx(timer.wait_time, 2.4),
			"barrel timer interval is 2.4 s")
		_check(root.find_child("Sprocket1", true, false) != null, "Sprocket1 present")
		_check(root.find_child("Sprocket2", true, false) != null, "Sprocket2 present")
		var lift := root.find_child("PulleyLift", true, false)
		_check(lift != null and lift is AnimatableBody2D, "PulleyLift is an AnimatableBody2D")
		if lift:
			_lift_y0 = (lift as Node2D).position.y
		var pickups: Array = _stage.get("_pickups")
		_check(pickups.size() == 12, "12 cheeseburger pickups placed (got %d)" % pickups.size())
		# v0.7.0: the pickup sprite is the cheeseburger, not the banana
		var all_burger2 := pickups.size() > 0
		for p in pickups:
			var pn: Sprite2D = p["node"]
			if pn == null or not pn.texture.resource_path.ends_with("burger.png"):
				all_burger2 = false
		_check(all_burger2, "every Stage 2 pickup sprite is the cheeseburger")
		var hammers: Array = _stage.get("_hammer_pickups")
		_check(hammers.size() == 2, "2 hammer pickups placed (got %d)" % hammers.size())
		_check(_stage.has_method("drop_bolt"), "drop_bolt method exists")
		_check(_stage.has_method("_stage_clear"), "stage clear handler exists")
		_stage.call("drop_bolt", 0)
		_step = 1
		_stamp()
	if _step == 1 and _stage != null and ((_stage.get("_bolts") as Array).size() >= 1 or _expired(10.0)):
		var bolts: Array = _stage.get("_bolts")
		_check(bolts.size() >= 1, "a bolt was dropped on demand (got %d)" % bolts.size())
		_step = 2
		_stamp()
	if _step == 2 and _stage != null:
		var lift := root.find_child("PulleyLift", true, false)
		if lift:
			var dy: float = absf((lift as Node2D).position.y - _lift_y0)
			if dy > 20.0 or _expired(15.0):
				_check(dy > 20.0, "PulleyLift travels (moved %.1f px)" % dy)
				print("RESULT: ", "FAIL" if _failed else "PASS")
				quit(1 if _failed else 0)
				return true
		elif _expired(15.0):
			print("RESULT: ", "FAIL" if _failed else "PASS")
			quit(1 if _failed else 0)
			return true
	if _frames > 100000 or (Time.get_ticks_msec() - _t_begin) / 1000.0 >= 120.0:
		print("RESULT: ", "FAIL" if _failed else "PASS")
		quit(1 if _failed else 0)
		return true
	return false
