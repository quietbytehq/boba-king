extends SceneTree
## v0.5.1 regression test for the "the last ladder climb is not
## working" report. Two layers, for EVERY ladder in EVERY stage:
##  1) GEOMETRIC AUDIT — the ladder's top must coincide with a platform
##     surface it serves and its bottom with the floor surface below,
##     with the ladder's centre over both platforms. (Stage 1's top
##     ladder failed this: it dangled 100 px above L2.)
##  2) FUNCTIONAL CLIMB — Nugget is teleported to the ladder's base,
##     "move_up" is held (the same Input action a player presses), and
##     he must end up standing on the platform above. (Before the fix,
##     the climb velocity sign was inverted: Up pushed him DOWN, so no
##     ladder could be climbed with Up at all.)
## Hazards are neutralised without touching gameplay code: barrel
## timers are stopped and _invuln is pinned high (every enemy
## interaction in the stages is gated on _invuln <= 0).

const STAGE_SCENES := [
	"res://scenes/stage1.tscn",
	"res://scenes/stage2.tscn",
	"res://scenes/stage3.tscn",
]
const STAGE_SCRIPTS := [
	"res://scripts/stage1.gd",
	"res://scripts/stage2.gd",
	"res://scripts/stage3.gd",
]
const CLIMB_TIMEOUT := 600

var _failed := false
var _si := 0
var _li := 0
var _mode := "load"
var _wait := 0
var _frames := 0
var _stage: Node = null
var _ladders: Array = []
var _platforms: Array = []
var _t_begin := 0
var _climb_t0 := 0

func _check(cond: bool, what: String) -> void:
	if cond:
		print("PASS: ", what)
	else:
		push_error("FAIL: " + what)
		_failed = true

func _player() -> CharacterBody2D:
	return _stage.get("player") as CharacterBody2D

func _process(_delta: float) -> bool:
	_frames += 1
	if _t_begin == 0:
		_t_begin = Time.get_ticks_msec()
	# TIMING (laptop fix): climbing runs in _physics_process
	# (fixed 60 Hz real time) while a headless frame count is not
	# a clock — the 600-frame climb timeout could expire before
	# enough physics ticks ran on a fast laptop. The timeout now
	# also requires 15 real seconds to have passed. The success
	# condition (standing on the platform above) is unchanged.
	if (_frames > 30000 and (Time.get_ticks_msec() - _t_begin) / 1000.0 >= 240.0) \
			or (Time.get_ticks_msec() - _t_begin) / 1000.0 >= 900.0:
		push_error("FAIL: ladder test global timeout")
		print("RESULT: FAIL")
		quit(1)
		return true
	if _stage != null:
		_stage.set("_invuln", 999.0)
	match _mode:
		"load":
			var ps := load(STAGE_SCENES[_si]) as PackedScene
			if ps == null:
				_check(false, "stage scene loads: " + STAGE_SCENES[_si])
				_mode = "next_stage"
				return false
			_stage = ps.instantiate()
			root.add_child(_stage)
			for c in _stage.get_children():
				if c is Timer:
					(c as Timer).stop()
			_stage.set("hearts", 999)
			var script: GDScript = load(STAGE_SCRIPTS[_si])
			_ladders = script.get("LADDERS")
			_platforms = script.get("PLATFORMS")
			_wait = 0
			_mode = "settle"
		"settle":
			_wait += 1
			if _wait >= 12 and (_player() != null or _wait > 900):
				_mode = "geo"
		"geo":
			for i in _ladders.size():
				var r: Rect2 = _ladders[i]
				var cx := r.get_center().x
				var top_ok := false
				var bot_ok := false
				for p in _platforms:
					var pr: Rect2 = p
					if cx >= pr.position.x and cx <= pr.position.x + pr.size.x:
						if is_equal_approx(pr.position.y, r.position.y):
							top_ok = true
						if is_equal_approx(pr.position.y, r.position.y + r.size.y):
							bot_ok = true
				_check(top_ok and bot_ok,
					"Stage %d ladder %d spans floor-to-floor (top %s, bottom %s)"
					% [_si + 1, i + 1, str(top_ok), str(bot_ok)])
			_li = 0
			_mode = "setup"
		"setup":
			if _li >= _ladders.size():
				_mode = "unload"
				return false
			var r: Rect2 = _ladders[_li]
			var pl := _player()
			Input.action_release("move_up")
			_stage.set("_climbing", false)
			_stage.set("_has_climb_ladder", false)
			pl.set_collision_mask_value(2, true)
			pl.velocity = Vector2.ZERO
			pl.position = Vector2(r.get_center().x, r.position.y + r.size.y)
			_wait = 0
			_mode = "press"
		"press":
			_wait += 1
			if _wait >= 4:
				Input.action_press("move_up")
				_wait = 0
				_climb_t0 = Time.get_ticks_msec()
				_mode = "climb"
		"climb":
			_wait += 1
			var r: Rect2 = _ladders[_li]
			var pl := _player()
			var done := not bool(_stage.get("_climbing")) and pl.is_on_floor() \
				and absf(pl.position.y - r.position.y) < 3.0
			if done:
				_check(true, "Stage %d ladder %d climbs to the platform above (feet y %.1f -> %.1f)"
					% [_si + 1, _li + 1, r.position.y + r.size.y, pl.position.y])
				Input.action_release("move_up")
				_li += 1
				_mode = "setup"
			elif _wait > CLIMB_TIMEOUT and (Time.get_ticks_msec() - _climb_t0) / 1000.0 >= 15.0:
				_check(false, "Stage %d ladder %d climbs (timed out; player y %.1f, target %.1f, climbing %s)"
					% [_si + 1, _li + 1, pl.position.y, r.position.y, str(_stage.get("_climbing"))])
				Input.action_release("move_up")
				_li += 1
				_mode = "setup"
		"unload":
			Input.action_release("move_up")
			root.remove_child(_stage)
			_stage.queue_free()
			_stage = null
			_mode = "next_stage"
		"next_stage":
			_si += 1
			if _si >= STAGE_SCENES.size():
				print("RESULT: ", "FAIL" if _failed else "PASS")
				quit(1 if _failed else 0)
				return true
			_mode = "load"
	return false
