extends SceneTree
## v1.0.0: the story is TWO finished comic pages (the ransom
## story), shown contain-fit so every panel/callout is fully visible:
## page 1 -> any key -> page 2 -> any key -> Stage 1 (via _done).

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

func _initialize() -> void:
	var ps := load("res://scenes/story_intro.tscn") as PackedScene
	if ps == null:
		push_error("FAIL: story_intro scene does not load")
		_failed = true
		return
	_stage = ps.instantiate()
	root.add_child(_stage)
	_t_begin = Time.get_ticks_msec()
	_stamp()

func _process(_delta: float) -> bool:
	_frames += 1
	if _stage == null:
		if _frames > 30:
			quit(1)
			return true
		return false
	# TIMING (laptop fix): steps were gated on frame counts (10/16)
	# — the story scene builds in the deferred _ready(), and a
	# headless frame count is not a clock. Each step now POLLS for
	# its state (or a generous real-second timeout expires).
	# Assertions unchanged.
	match _step:
		0:
			var spr0 := root.find_child("StoryPage", true, false) as Sprite2D
			if spr0 == null or spr0.texture == null:
				if _expired(10.0):
					_check(false, "StoryPage sprite exists")
					return _finish()
				return false
			if true:
				var spr := root.find_child("StoryPage", true, false) as Sprite2D
				_check(spr != null, "StoryPage sprite exists")
				_check(spr.texture.resource_path.ends_with("story_page1.png"),
					"page 1 is story_page1.png (got %s)" % spr.texture.resource_path)
				# contain-fit: the whole 1920x1280 page inside 1280x720
				var dw := float(spr.texture.get_width()) * spr.scale.x
				var dh := float(spr.texture.get_height()) * spr.scale.y
				_check(dw <= 1280.5 and dh <= 720.5, "page 1 fits INSIDE the screen (%.0fx%.0f)" % [dw, dh])
				_check(spr.position.x >= -0.5 and spr.position.y >= -0.5
					and spr.position.x + dw <= 1280.5 and spr.position.y + dh <= 720.5,
					"page 1 fully on screen (no panel cropped)")
				_check(int(_stage.get("page_index")) == 0, "starts on page index 0")
				_check(root.find_child("PressAnyKey", true, false) != null, "PRESS ANY KEY prompt present")
				_stage.call("advance_page")
				_step = 1
				_stamp()
		1:
			var spr1 := root.find_child("StoryPage", true, false) as Sprite2D
			if spr1 == null or spr1.texture == null or not spr1.texture.resource_path.ends_with("story_page2.png"):
				if _expired(10.0):
					_check(false, "advance shows story_page2.png (got %s)" % (spr1.texture.resource_path if spr1 != null and spr1.texture != null else "null"))
					return _finish()
				return false
			if true:
				var spr := root.find_child("StoryPage", true, false) as Sprite2D
				_check(spr.texture.resource_path.ends_with("story_page2.png"),
					"advance shows story_page2.png (got %s)" % spr.texture.resource_path)
				_check(int(_stage.get("page_index")) == 1, "page index is 1 on page 2")
				var dw2 := float(spr.texture.get_width()) * spr.scale.x
				var dh2 := float(spr.texture.get_height()) * spr.scale.y
				_check(dw2 <= 1280.5 and dh2 <= 720.5 and spr.position.x >= -0.5 and spr.position.y >= -0.5,
					"page 2 also contain-fitted")
				_stage.call("advance_page")
				_check(bool(_stage.get("_done")), "advancing past page 2 heads to Stage 1 (_done)")
				print("RESULT: ", "FAIL" if _failed else "PASS")
				quit(1 if _failed else 0)
				return true
	if _frames > 100000 or (Time.get_ticks_msec() - _t_begin) / 1000.0 >= 120.0:
		print("RESULT: ", "FAIL" if _failed else "PASS")
		quit(1 if _failed else 0)
		return true
	return false
