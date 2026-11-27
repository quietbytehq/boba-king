extends SceneTree
## v0.6.0 test: Boba King behaviour state machine in all 3 stages —
## idle/aggro/escape states, sheet-art run frames, the aggro trigger
## and its exact barrel interval (base x 0.55), aimed barrels,
## calm-down, and (v1.0.0) Stage 1's HELICOPTER escape carrying
## Madhu's cage away, plus Stage 3's Captain-era clear.
## v0.6.2: the chest-beat is real pose art (flag cleared, 4 frames),
## every stage Boba texture shares one canvas + one foot baseline, and
## the RENDERED picture is sampled directly — the sprite's texture
## size x global scale (height) and its foot-baseline world y computed
## from the actual texture pixels — through idle, aggro, escape and
## the Stage 2/3 spot checks. (v0.6.1 only checked the stage's own
## anchor math; the sprite could still visibly float and pulse.)
## v0.8.0: the stand pose is new art — Boba HOLDING Madhu's cage in
## one fist, both feet flat. The texture-set checks below therefore
## cover the cage pose too, and new checks assert the exactly-one-
## cage rule: scene cage hidden while the stand frame shows (the
## cage is in his fist), visible on beat/pace/aggro/escape frames.

var _frames := 0
var _stage: Node = null
var _failed := false
var _step := 0
var _wait := 0
var _t_begin := 0
var _t_step := 0
var _frames_at_step := 0
var _need_ready := true
var _gate := ""
var _gate_needs_calm := false

func _stamp() -> void:
	_t_step = Time.get_ticks_msec()
	_frames_at_step = _frames

func _expired(sec: float) -> bool:
	return (Time.get_ticks_msec() - _t_step) / 1000.0 >= sec or (_frames - _frames_at_step) >= 30000

func _stage_ready() -> bool:
	# player + barrel timer are built late in each stage's _ready();
	# >=2 frames since the load so the previous stage's queue_free()
	# has flushed and find_child("Boba") cannot see the old stage
	return _stage != null and _frames - _frames_at_step >= 2 \
		and _stage.get("player") != null and _stage.get("barrel_timer") != null \
		and root.find_child("Boba", true, false) != null
var _boba_x0 := 0.0
var _cage_x0 := 0.0
var _feet_subs: Dictionary = {}

## v0.6.1: drive Boba's behaviour directly for `calls` frames and
## return the worst |feet_y - platform surface| seen, recording which
## idle sub-states were visited. (Manual calls only advance Boba —
## timers/physics don't run inside the loop.)
func _sample_boba_feet(calls: int, delta: float) -> float:
	var worst := 0.0
	var top := float(_stage.get("_boba_top_y"))
	for i in calls:
		_stage.set("_t", float(i) * 0.37)
		_stage.call("_update_boba", delta)
		_feet_subs[String(_stage.get("_boba_sub"))] = true
		_sample_rendered()
		var err := absf(float(_stage.call("_boba_feet_y")) - top)
		worst = maxf(worst, err)
	return worst

## v0.6.2: foot baseline row of a texture from its actual pixels —
## the lowest row holding any opaque pixel (alpha > 0.04), the same
## definition the stage's _boba_foot_row_scan plants by, recomputed
## here independently from the texture data.
var _tex_foot: Dictionary = {}

func _tex_foot_row(tex: Texture2D) -> int:
	if _tex_foot.has(tex):
		return int(_tex_foot[tex])
	var row := -1
	var img := tex.get_image()
	if img != null and not img.is_empty():
		if img.is_compressed():
			img.decompress()
		img.convert(Image.FORMAT_RGBA8)
		var w := img.get_width()
		var y := img.get_height() - 1
		while y >= 0:
			var found := false
			var x := 0
			while x < w:
				if img.get_pixel(x, y).a > 0.04:
					found = true
					break
				x += 1
			if found:
				break
			y -= 1
		row = y
	_tex_foot[tex] = row
	return row

## v0.6.2: rendered-picture trackers — worst rendered-height drift,
## worst rendered-feet error vs the platform surface, and whether
## Boba's scale ever changed, since the last _reset_rendered().
var _worst_h_err := 0.0
var _worst_feet_err := 0.0
var _h_ref := -1.0
var _scale_ref := Vector2.ZERO
var _scale_ok := true

func _reset_rendered() -> void:
	_worst_h_err = 0.0
	_worst_feet_err = 0.0
	_h_ref = -1.0
	_scale_ref = Vector2.ZERO
	_scale_ok = true

func _sample_rendered() -> void:
	var b := _boba() as Sprite2D
	if b == null or b.texture == null:
		return
	var tex := b.texture
	var h := tex.get_height() * b.scale.y
	if _h_ref < 0.0:
		_h_ref = h
		_scale_ref = b.scale
	_worst_h_err = maxf(_worst_h_err, absf(h - _h_ref))
	if b.scale != _scale_ref:
		_scale_ok = false
	var feet := b.global_position.y + (float(_tex_foot_row(tex) + 1) - tex.get_height() * 0.5) * b.scale.y
	_worst_feet_err = maxf(_worst_feet_err, absf(feet - float(_stage.get("_boba_top_y"))))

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
	if ps == null:
		push_error("FAIL: scene does not load: " + path)
		_failed = true
		return
	_stage = ps.instantiate()
	root.add_child(_stage)

func _initialize() -> void:
	_t_begin = Time.get_ticks_msec()
	_stamp()
	_load_stage("res://scenes/stage1.tscn")

func _player() -> Node2D:
	return _stage.get("player")

func _boba() -> Node2D:
	return root.find_child("Boba", true, false)

func _process(_delta: float) -> bool:
	_frames += 1
	if _stage == null:
		return false
	# TIMING (laptop fix): the old _wait counts (25/20/10 frames)
	# gated state produced by the stages' _physics_process (aggro
	# flip, calm-down) and by the deferred _ready() — but a headless
	# _process frame count is not a clock, so on a fast laptop the
	# waits expired before any physics tick ran. Steps now POLL for
	# the state they need (or a generous real-second timeout
	# expires). Assertions unchanged.
	if _need_ready:
		if _stage_ready() or _expired(20.0):
			_need_ready = false
			_stamp()
		else:
			return false
	if _gate != "":
		# step 1 also waits for the aggro roar's screen shake to
		# decay: while _shake > 0 the stage offsets the whole world
		# node by up to +-5 px, which would pollute the rendered-
		# feet sampling that follows (the old 25-frame wait covered
		# the decay on the slow VM; the state flip alone does not)
		var calm := not _gate_needs_calm or float(_stage.get("_shake")) <= 0.0
		if (String(_stage.get("_boba_state")) == _gate and calm) or _expired(10.0):
			_gate = ""
			_gate_needs_calm = false
			_stamp()
		else:
			return false
	if _wait > 0:
		_wait -= 1
		return false
	match _step:
		0:  # Stage 1: initial idle state + art wiring
			_check(_stage.get("_boba_state") == "idle", "S1 Boba starts in idle state")
			_check(_stage.has_method("_boba_aggro_on"), "S1 _boba_aggro_on exists")
			_check(_stage.has_method("_boba_aggro_off"), "S1 _boba_aggro_off exists")
			_check(_stage.has_method("_heli_start_escape"), "S1 _heli_start_escape exists (v1.0.0 helicopter escape)")
			_check(_stage.has_method("_update_boba"), "S1 _update_boba exists")
			var run_tex: Array = _stage.get("_boba_run_tex")
			_check(run_tex.size() >= 3, "S1 run cycle has >=3 sheet frames (got %d)" % run_tex.size())
			_check(not bool(_stage.get("BOBA_BEAT_PROCEDURAL")), "S1 chest-beat is real pose art (procedural flag cleared)")
			var beat_tex: Array = _stage.get("_boba_beat_tex")
			_check(beat_tex.size() == 4, "S1 beat cycle has 4 pose frames (got %d)" % beat_tex.size())
			# v0.6.2: every stage Boba texture shares ONE canvas size
			# and ONE foot baseline row, measured from the pixels
			var all_tex: Array = [_stage.get("_boba_stand_tex")]
			for tx in run_tex:
				all_tex.append(tx)
			for tx in beat_tex:
				all_tex.append(tx)
			var dims_ok := true
			var rows_ok := true
			var ref_size := (all_tex[0] as Texture2D).get_size()
			var ref_row := _tex_foot_row(all_tex[0])
			for tx in all_tex:
				if (tx as Texture2D).get_size() != ref_size:
					dims_ok = false
				if _tex_foot_row(tx) != ref_row:
					rows_ok = false
			_check(dims_ok, "S1 all %d Boba textures share one canvas size (%s)" % [all_tex.size(), str(ref_size)])
			_check(rows_ok, "S1 all %d Boba textures share one foot baseline row (%d)" % [all_tex.size(), ref_row])
			var timer: Timer = _stage.get("barrel_timer")
			_check(timer != null and is_equal_approx(timer.wait_time, 2.8),
				"S1 barrel interval is base 2.8 in idle (got %s)" % (timer.wait_time if timer else -1))
			# v0.6.1: feet stay on the platform through the whole idle
			# cycle (stand breathing, chest-beat, pacing)
			# v0.6.2: and the RENDERED picture — height and feet sampled
			# from the sprite itself — never drifts either
			_feet_subs.clear()
			_reset_rendered()
			var idle_err := _sample_boba_feet(400, 0.05)
			_check(_feet_subs.has("stand") and _feet_subs.has("beat") and _feet_subs.has("pace"),
				"S1 idle sampling visited stand/beat/pace (got %s)" % str(_feet_subs.keys()))
			_check(idle_err <= 1.5,
				"S1 Boba feet stay on the platform in idle (worst error %.2f px)" % idle_err)
			_check(_worst_h_err <= 1.0,
				"S1 rendered Boba height constant through idle stand/beat/pace (worst drift %.3f px)" % _worst_h_err)
			_check(_worst_feet_err <= 1.0,
				"S1 rendered Boba feet stay on the platform in idle (worst error %.3f px)" % _worst_feet_err)
			_check(_scale_ok, "S1 Boba scale never changes during idle")
			# v0.8.0: exactly one cage — the stand pose holds it in the
			# art (scene cage hidden); beat and pace set it down
			var cage1 := root.find_child("MadhuCage", true, false) as Node2D
			_stage.set("_boba_state", "idle")
			_stage.set("_boba_sub", "stand")
			_stage.set("_boba_sub_t", 0.0)
			_stage.call("_update_boba", 0.016)
			_check(_boba().texture == _stage.get("_boba_stand_tex") and not cage1.visible,
				"S1 idle stand: scene cage hidden (the cage is in Boba's fist in the stand art)")
			_stage.set("_boba_sub", "beat")
			_stage.call("_boba_start_beat")
			_stage.call("_update_boba", 0.05)
			_check(cage1.visible, "S1 chest-beat: scene cage visible (set down at his side)")
			var pace_guard := 0
			while String(_stage.get("_boba_sub")) != "pace" and pace_guard < 40:
				_stage.call("_update_boba", 0.1)
				pace_guard += 1
			_stage.call("_update_boba", 0.05)
			_check(String(_stage.get("_boba_sub")) == "pace" and cage1.visible,
				"S1 pace: scene cage visible while Boba walks (sub=%s)" % _stage.get("_boba_sub"))
			# teleport Nugget onto L3 (second-from-top, y 368 <= AGGRO_Y 370)
			_player().position = Vector2(700, 368)
			_player().velocity = Vector2.ZERO
			_step = 1
			_gate = "aggro"
			_gate_needs_calm = true
			_stamp()
		1:  # aggro flipped + interval x0.55 + aimed barrels
			_check(_stage.get("_boba_state") == "aggro", "S1 aggro triggers in the zone (got %s)" % _stage.get("_boba_state"))
			# v0.8.0: during the aggro chest-beat the scene cage is down
			_stage.call("_boba_start_beat")
			_stage.call("_update_boba", 0.05)
			_check((root.find_child("MadhuCage", true, false) as Node2D).visible,
				"S1 aggro beat: scene cage visible (set down while he beats his chest)")
			# v0.6.1: feet stay planted through the aggro beat/tremble too
			# v0.6.2: rendered height/feet sampled through the pose beat
			# and the horizontal-only tremble
			_reset_rendered()
			var aggro_err := _sample_boba_feet(40, 0.05)
			_check(aggro_err <= 2.0,
				"S1 Boba feet stay on the platform in aggro (worst error %.2f px)" % aggro_err)
			_check(_worst_h_err <= 1.0,
				"S1 rendered Boba height constant in aggro (worst drift %.3f px)" % _worst_h_err)
			_check(_worst_feet_err <= 1.0,
				"S1 rendered Boba feet stay on the platform in aggro (worst error %.3f px)" % _worst_feet_err)
			_check(_scale_ok, "S1 Boba scale never changes during aggro")
			var timer: Timer = _stage.get("barrel_timer")
			_check(is_equal_approx(timer.wait_time, 2.8 * 0.55),
				"S1 aggro interval is 2.8 x 0.55 = 1.54 (got %.3f)" % timer.wait_time)
			_player().position = Vector2(700, 368)
			_player().velocity = Vector2.ZERO
			_stage.call("spawn_barrel")
			var barrels: Array = _stage.get("_barrels")
			var b1: Dictionary = barrels[barrels.size() - 1]
			_check(is_equal_approx(float(b1.get("dir", 0.0)), -1.0), "S1 aggro barrel aims left at Nugget (dir -1)")
			_player().position = Vector2(1150, 240)
			_player().velocity = Vector2.ZERO
			_stage.call("spawn_barrel")
			barrels = _stage.get("_barrels")
			var b2: Dictionary = barrels[barrels.size() - 1]
			_check(is_equal_approx(float(b2.get("dir", 0.0)), 1.0), "S1 aggro barrel aims right at Nugget (dir +1)")
			_check((b2["node"] as Node2D).position.x > _boba().position.x, "S1 right-aimed barrel spawns on Nugget's side of Boba")
			# retreat: back to spawn, calm timer pre-cooked past 3 s
			_player().position = Vector2(110, 620)
			_player().velocity = Vector2.ZERO
			_stage.set("_boba_calm_t", 3.05)
			_step = 2
			_gate = "idle"
			_stamp()
		2:  # calm-down restores idle + base interval
			_check(_stage.get("_boba_state") == "idle", "S1 Boba calms back to idle after retreat (got %s)" % _stage.get("_boba_state"))
			var timer: Timer = _stage.get("barrel_timer")
			_check(is_equal_approx(timer.wait_time, 2.8), "S1 interval restored to 2.8 after calm (got %.3f)" % timer.wait_time)
			_boba_x0 = _boba().position.x
			_cage_x0 = (root.find_child("MadhuCage", true, false) as Node2D).position.x
			_stage.call("_stage_clear")
			# v1.0.0: the clear now starts the HELICOPTER escape
			_check(_stage.get("_boba_state") == "heli", "S1 clear starts the helicopter escape (got %s)" % _stage.get("_boba_state"))
			_check(root.find_child("Helicopter", true, false) != null, "S1 Helicopter node swoops in")
			# drive the whole heli sequence by hand: arrive -> hook ->
			# lift (Boba + cage rise to the chopper) -> away
			var saw_lift := false
			for i in 40:
				_stage.call("_update_heli", 0.25)
				if String(_stage.get("_heli_state")) == "lift":
					saw_lift = true
			_check(saw_lift, "S1 heli sequence passed through the lift state")
			_step = 3
		3:  # helicopter carried Boba + cage off; overlay followed
			_check(_stage.get("_heli_state") == "gone", "S1 helicopter flew off screen (state gone, got %s)" % _stage.get("_heli_state"))
			_check(not _boba().visible, "S1 Boba hidden once flown away")
			_check(not (root.find_child("Helicopter", true, false) as Node2D).visible, "S1 Helicopter hidden once gone")
			_check(_stage.get("_overlay") != null, "S1 clear overlay shown after the helicopter escape")
			_load_stage("res://scenes/stage2.tscn")
			_step = 4
			_need_ready = true
			_stamp()
		4:  # Stage 2: feet spot-check, then aggro interval 2.4 x 0.55 = 1.32
			_reset_rendered()
			var s2_err := _sample_boba_feet(30, 0.05)
			_check(s2_err <= 1.5,
				"S2 Boba feet stay on the platform in idle (worst error %.2f px)" % s2_err)
			# v0.8.0: idle stand holds the cage in the art here too
			_stage.set("_boba_sub", "stand")
			_stage.set("_boba_sub_t", 0.0)
			_stage.call("_update_boba", 0.016)
			_check(not (root.find_child("MadhuCage", true, false) as Node2D).visible,
				"S2 idle stand: scene cage hidden (held in the stand art)")
			_player().position = Vector2(400, 312)
			_player().velocity = Vector2.ZERO
			_step = 5
			_gate = "aggro"
			_stamp()
		5:
			_check(_worst_h_err <= 1.0,
				"S2 rendered Boba height constant in idle (worst drift %.3f px)" % _worst_h_err)
			_check(_worst_feet_err <= 1.0,
				"S2 rendered Boba feet stay on the platform in idle (worst error %.3f px)" % _worst_feet_err)
			_check(_scale_ok, "S2 Boba scale never changes during idle")
			_check(_stage.get("_boba_state") == "aggro", "S2 aggro triggers on P4 (got %s)" % _stage.get("_boba_state"))
			var timer: Timer = _stage.get("barrel_timer")
			_check(is_equal_approx(timer.wait_time, 2.4 * 0.55),
				"S2 aggro interval is 2.4 x 0.55 = 1.32 (got %.3f)" % timer.wait_time)
			_load_stage("res://scenes/stage3.tscn")
			_step = 6
			_need_ready = true
			_stamp()
		6:  # Stage 3: feet spot-check, aggro interval, Captain + clear
			_reset_rendered()
			var s3_err := _sample_boba_feet(30, 0.05)
			_check(s3_err <= 1.5,
				"S3 Boba feet stay on the platform in idle (worst error %.2f px)" % s3_err)
			# v0.8.0: idle stand holds the cage in the art here too
			_stage.set("_boba_sub", "stand")
			_stage.set("_boba_sub_t", 0.0)
			_stage.call("_update_boba", 0.016)
			_check(not (root.find_child("MadhuCage", true, false) as Node2D).visible,
				"S3 idle stand: scene cage hidden (held in the stand art)")
			_player().position = Vector2(400, 312)
			_player().velocity = Vector2.ZERO
			_step = 7
			_gate = "aggro"
			_stamp()
		7:
			_check(_worst_h_err <= 1.0,
				"S3 rendered Boba height constant in idle (worst drift %.3f px)" % _worst_h_err)
			_check(_worst_feet_err <= 1.0,
				"S3 rendered Boba feet stay on the platform in idle (worst error %.3f px)" % _worst_feet_err)
			_check(_scale_ok, "S3 Boba scale never changes during idle")
			_check(_stage.get("_boba_state") == "aggro", "S3 aggro triggers on P4 (got %s)" % _stage.get("_boba_state"))
			var timer: Timer = _stage.get("barrel_timer")
			_check(is_equal_approx(timer.wait_time, 2.2 * 0.55),
				"S3 aggro interval is 2.2 x 0.55 = 1.21 (got %.3f)" % timer.wait_time)
			# v1.0.0: no saw beat any more — the Captain is Stage 3's boss
			_check(root.find_child("WrenchCaptain", true, false) != null, "S3 WrenchCaptain boss present")
			_check(not _stage.has_method("trigger_saw_beat"), "S3 saw beat is REMOVED")
			_stage.call("_stage_clear")
			_check(_stage.get("_boba_state") == "escape", "S3 clear starts Boba's escape run")
			for i in 8:
				_stage.call("_update_boba", 0.25)
			_check(_stage.get("_boba_state") == "gone", "S3 Boba escaped with the cage (got %s)" % _stage.get("_boba_state"))
			_check(_stage.get("_overlay") != null, "S3 clear overlay shown (no soft-lock)")
			print("RESULT: ", "FAIL" if _failed else "PASS")
			quit(1 if _failed else 0)
			return true
	if _frames > 200000 or (Time.get_ticks_msec() - _t_begin) / 1000.0 >= 180.0:
		print("RESULT: ", "FAIL" if _failed else "PASS")
		quit(1 if _failed else 0)
		return true
	return false
