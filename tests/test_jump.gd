extends SceneTree
## v0.7.0: real jump poses. The old jump was called "unconvincing"
## (the standing picture slid up). Method: real gameplay in Stage 1 —
## let Nugget settle on the ground, press the real "jump" action, and
## sample the hero sprite's texture against his vertical velocity for
## the whole arc: every airborne frame with velocity.y < 0 must show
## nugget_jump_rise.png, every airborne frame with velocity.y >= 0
## must show nugget_jump_fall.png, and after landing the ground
## (idle/walk) animation must be back. Jump physics are untouched.

var _failed := false
var _stage: Node = null
var _mode := "load"
var _wait := 0
var _frames := 0
var _t_begin := 0
var _loaded := false
var _rise_seen := 0
var _fall_seen := 0
var _rise_bad := 0
var _fall_bad := 0

func _check(cond: bool, msg: String) -> void:
	if cond:
		print("PASS: ", msg)
	else:
		_failed = true
		print("FAIL: ", msg)

func _player() -> CharacterBody2D:
	return _stage.get("player")

func _hero() -> Sprite2D:
	return _stage.get("_hero_sprite")

func _tex_name() -> String:
	var t := _hero().texture
	return t.resource_path.get_file() if t != null else "<null>"

func _finish() -> void:
	Input.action_release("jump")
	print("RESULT: ", "FAIL" if _failed else "PASS")
	quit(1 if _failed else 0)

func _process(_delta: float) -> bool:
	_frames += 1
	if _t_begin == 0:
		_t_begin = Time.get_ticks_msec()
	# TIMING (laptop fix): the jump press was released after a
	# fixed 3 frames and the landing texture checked after a fixed
	# 8 — but jump physics runs on fixed 60 Hz real-time ticks, so
	# on a fast laptop the press could fall entirely between ticks
	# (no jump at all) and the landing check could run before the
	# landing tick. The press now holds until he is airborne, the
	# landing check polls for the ground pose, and the stage build
	# (deferred _ready) is polled before its textures are read.
	# Assertions unchanged.
	if (_frames > 30000 and (Time.get_ticks_msec() - _t_begin) / 1000.0 >= 120.0) \
			or (Time.get_ticks_msec() - _t_begin) / 1000.0 >= 600.0:
		_check(false, "timeout in mode %s" % _mode)
		_finish()
		return true
	match _mode:
		"load":
			if not _loaded:
				var ps := load("res://scenes/stage1.tscn") as PackedScene
				_stage = ps.instantiate()
				root.add_child(_stage)
				_loaded = true
				return false
			if _player() == null or _stage.get("_jump_rise_tex") == null:
				if _frames < 30000:
					return false
			for c in _stage.get_children():
				if c is Timer:
					(c as Timer).stop()
			_stage.set("hearts", 999)
			_stage.set("_invuln", 999.0)
			var rise: Texture2D = _stage.get("_jump_rise_tex")
			var fall: Texture2D = _stage.get("_jump_fall_tex")
			_check(rise != null and rise.resource_path.ends_with("nugget_jump_rise.png"),
				"jump rise texture loaded (got %s)" % (rise.resource_path if rise != null else "null"))
			_check(fall != null and fall.resource_path.ends_with("nugget_jump_fall.png"),
				"jump fall texture loaded (got %s)" % (fall.resource_path if fall != null else "null"))
			_mode = "settle"
			_wait = 0
		"settle":
			_wait += 1
			if _player().is_on_floor() and _wait >= 10:
				_check(_tex_name() == "nugget_idle.png",
					"standing on the ground shows the idle pose (got %s)" % _tex_name())
				Input.action_press("jump")
				_mode = "release"
				_wait = 0
			elif _wait > 900:
				_check(false, "Nugget never settled on the ground")
				_finish()
		"release":
			_wait += 1
			if not _player().is_on_floor() or _wait > 300:
				Input.action_release("jump")
				_mode = "arc"
				_wait = 0
		"arc":
			_wait += 1
			var p := _player()
			if not p.is_on_floor():
				if p.velocity.y < 0.0:
					_rise_seen += 1
					if _tex_name() != "nugget_jump_rise.png":
						_rise_bad += 1
				else:
					_fall_seen += 1
					if _tex_name() != "nugget_jump_fall.png":
						_fall_bad += 1
			elif _rise_seen > 0 and _fall_seen > 0:
				_mode = "landed"
				_wait = 0
			elif _wait > 3000:
				_check(false, "jump arc never completed (rise %d, fall %d samples)" % [_rise_seen, _fall_seen])
				_finish()
		"landed":
			_wait += 1
			var tn0 := _tex_name()
			if (_wait >= 8 and (tn0 == "nugget_idle.png" or tn0.begins_with("nugget_walk_"))) or _wait > 900:
				_check(_rise_seen >= 3, "rise phase sampled over multiple frames (%d)" % _rise_seen)
				_check(_rise_bad == 0, "every rising frame shows nugget_jump_rise.png (%d wrong)" % _rise_bad)
				_check(_fall_seen >= 3, "fall phase sampled over multiple frames (%d)" % _fall_seen)
				_check(_fall_bad == 0, "every falling frame shows nugget_jump_fall.png (%d wrong)" % _fall_bad)
				var tn := _tex_name()
				_check(tn == "nugget_idle.png" or tn.begins_with("nugget_walk_"),
					"landing restores the ground animation (got %s)" % tn)
				_finish()
	return false
