extends SceneTree
## v1.0.0 (the formerly stopped v0.8.1 item): STAND STRAIGHT ON
## RIDES. On Wajo's Stage 2 lift and on moving belts, with NO
## directional input, Nugget shows the IDLE texture — even while the
## belt carries him (his x still drifts). Directional input brings
## the walk cycle back. Checked in Stage 2 (lift + belt) and in a
## journey stage (Stage 4's ground belt).
##
## TIMING (laptop fix): the old steps waited fixed FRAME counts
## (10/25/40/45) — but the stage builds its player/lift in the
## deferred _ready(), and belt carrying / floor contact are computed
## in _physics_process (fixed 60 Hz real-time ticks), while a
## headless _process frame count is not a clock: on a fast laptop
## hundreds of frames can pass inside a single physics tick, so the
## test teleported and checked before the player (or the physics)
## existed. Every step now POLLS for the state it needs — stage
## ready, on the floor, actually being carried — with generous
## real-second timeouts (frame ceilings are only hang-guards), and
## the assertions themselves are unchanged.

const READY_TIMEOUT_SEC := 20.0
const WAIT_TIMEOUT_SEC := 10.0
const FRAME_CEILING := 30000
const GLOBAL_TIMEOUT_SEC := 300.0
const GLOBAL_FRAME_CEILING := 400000

var _frames := 0
var _stage: Node = null
var _failed := false
var _step := 0
var _x0 := 0.0
var _t_begin := 0
var _t_step := 0
var _frames_at_step := 0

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

func _load_stage(path: String) -> void:
	if _stage != null:
		_stage.queue_free()
		_stage = null
	var ps := load(path) as PackedScene
	_stage = ps.instantiate()
	root.add_child(_stage)

func _goto(step: int) -> void:
	_step = step
	_t_step = Time.get_ticks_msec()
	_frames_at_step = _frames

func _step_expired(timeout_sec: float) -> bool:
	var elapsed := (Time.get_ticks_msec() - _t_step) / 1000.0
	return elapsed >= timeout_sec or (_frames - _frames_at_step) >= FRAME_CEILING

func _initialize() -> void:
	_t_begin = Time.get_ticks_msec()
	_load_stage("res://scenes/stage2.tscn")
	_goto(0)

func _player() -> Node2D:
	return _stage.get("player")

func _hero_tex() -> Texture2D:
	return (_stage.get("_hero_sprite") as Sprite2D).texture

func _s2_ready() -> bool:
	return _stage != null and _stage.get("player") != null \
		and _stage.get("_hero_sprite") != null and _stage.get("_idle_tex") != null \
		and _stage.get("lift") != null

func _s4_ready() -> bool:
	return _stage != null and _stage.get("player") != null \
		and _stage.get("_hero_sprite") != null \
		and String(_stage.get("_boss_kind")) != ""

func _carried() -> bool:
	var p := _player()
	return p != null and (p as CharacterBody2D).is_on_floor() and p.position.x > 905.0

func _process(_delta: float) -> bool:
	_frames += 1
	var total_elapsed := (Time.get_ticks_msec() - _t_begin) / 1000.0
	if total_elapsed >= GLOBAL_TIMEOUT_SEC or _frames >= GLOBAL_FRAME_CEILING:
		_check(false, "rides test global timeout at step %d" % _step)
		return _finish()
	if _stage == null:
		return false
	match _step:
		0:  # wait for Stage 2 to build player / hero / lift
			if _s2_ready():
				# onto the Stage 2 ground belt, no input
				_player().position = Vector2(900, 664)
				_player().velocity = Vector2.ZERO
				_goto(1)
			elif _step_expired(READY_TIMEOUT_SEC):
				_check(false, "S2 stage ready within timeout (player/lift built)")
				return _finish()
		1:  # wait until the belt is actually carrying him
			if _carried() or _step_expired(WAIT_TIMEOUT_SEC):
				_x0 = _player().position.x
				_check(_hero_tex() == _stage.get("_idle_tex"),
					"S2 belt, no input: Nugget stands STRAIGHT (idle texture)")
				_check(_x0 > 905.0, "S2 belt still CARRIES him while he stands straight (x=%.0f)" % _x0)
				Input.action_press("move_right")
				_goto(2)
		2:  # input brings the walk cycle back
			if _hero_tex() != _stage.get("_idle_tex") or _step_expired(WAIT_TIMEOUT_SEC):
				Input.action_release("move_right")
				_check(_hero_tex() != _stage.get("_idle_tex"),
					"S2 belt + input: walk cycle plays again")
				_goto(3)
		3:  # ride Wajo's lift with no input
			var lift: Node2D = _stage.get("lift")
			var p := _player()
			if not (p as CharacterBody2D).is_on_floor():
				# pin him to the lift top until physics takes hold
				p.position = Vector2(lift.position.x, lift.position.y)
				p.velocity = Vector2.ZERO
			var riding := (p as CharacterBody2D).is_on_floor() \
				and (Time.get_ticks_msec() - _t_step) / 1000.0 >= 0.6
			if riding or _step_expired(WAIT_TIMEOUT_SEC):
				_check(_hero_tex() == _stage.get("_idle_tex"),
					"S2 lift, no input: Nugget stands STRAIGHT on the lift")
				_load_stage("res://scenes/stage4.tscn")
				_goto(4)
		4:  # wait for the journey stage to build, then onto its belt
			if _s4_ready():
				_player().position = Vector2(900, 664)
				_player().velocity = Vector2.ZERO
				_goto(5)
			elif _step_expired(READY_TIMEOUT_SEC):
				_check(false, "S4 stage ready within timeout (player/boss built)")
				return _finish()
		5:
			if _carried() or _step_expired(WAIT_TIMEOUT_SEC):
				_check(_hero_tex() == _stage.get("_idle_tex"),
					"S4 (journey) belt, no input: Nugget stands STRAIGHT")
				_check(_player().position.x > 905.0, "S4 belt carries him too (x=%.0f)" % _player().position.x)
				return _finish()
	return false
