extends SceneTree
## Headless test: Stage 1 builds a Player, barrel spawner works,
## platforms/ladders data present, clear threshold defined.
##
## TIMING (laptop fix): the stage builds everything in _ready(),
## which is DEFERRED (it does not run inside add_child() from
## _initialize()), and a headless _process frame count is not a
## clock. The old test checked on exact frames 30/45; on a fast
## laptop those frames can arrive before the stage exists. The
## checks now run once the stage POLLS ready (or a generous
## real-second timeout expires). Assertions unchanged.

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
	var ps := load("res://scenes/stage1.tscn") as PackedScene
	if ps == null:
		push_error("FAIL: stage1 scene does not load")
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
	if _step == 0 and _stage != null and (_stage.get("player") != null or _expired(20.0)):
		_check(_stage.get("player") != null, "player (Nugget) exists")
		# v0.5.0: playtest asked for "just a little bigger" — +7% exactly:
		# collision 34.24x53.5 and hero sprite on-screen height 70.62 px.
		var pl: Node2D = _stage.get("player")
		if pl != null:
			for c in pl.get_children():
				if c is CollisionShape2D:
					var sz := ((c as CollisionShape2D).shape as RectangleShape2D).size
					_check(absf(sz.x - 34.24) < 0.6 and absf(sz.y - 53.5) < 0.6,
						"player collision is 34.24x53.5 (+7%) (got %s)" % str(sz))
				elif c is Sprite2D:
					var spr := c as Sprite2D
					var disp_h := spr.texture.get_height() * spr.scale.y
					_check(absf(disp_h - 70.62) < 1.0,
						"player sprite height is 70.62 (+7%) (got %.1f)" % disp_h)
		# v0.5.0: walk-cycle frames loaded + stereo royalty-free music wired
		var wf: Array = _stage.get("_walk_frames")
		_check(wf.size() >= 4, "player references >=4 walk frames (got %d)" % wf.size())
		_check(FileAccess.file_exists("res://assets/audio/music_main.ogg"), "music_main.ogg exists")
		var music_ok := false
		for c in _stage.get_children():
			if c is AudioStreamPlayer and (c as AudioStreamPlayer).stream != null:
				if (c as AudioStreamPlayer).stream.resource_path.ends_with("music_main.ogg"):
					music_ok = true
		_check(music_ok, "stage music player is wired to music_main.ogg")
		var monee := root.find_child("Monee", true, false)
		_check(monee != null, "Monee cameo node present at stage start")
		# v0.5.1: Monee grew +10% — cameo display height 88 -> 96.8 px
		if monee is Sprite2D:
			var mspr := monee as Sprite2D
			var mh := float(mspr.texture.get_height()) * mspr.scale.y
			_check(absf(mh - 96.8) < 2.0, "Monee cameo height is 96.8 (+10%%) (got %.1f)" % mh)
		# v0.5.1: idle pose is the dedicated standing sprite (both feet
		# grounded) — not the old mid-run nugget.png, not a walk frame
		var idle_tex: Texture2D = _stage.get("_idle_tex")
		_check(idle_tex != null and idle_tex.resource_path.ends_with("nugget_idle.png"),
			"idle texture is nugget_idle.png (got %s)" % (idle_tex.resource_path if idle_tex != null else "null"))
		# v0.7.0: pickups are cheeseburgers now — count unchanged (10),
		# and both the pickup sprites and the HUD counter icon use
		# burger.png (the banana survives only as belt cargo art)
		var pickups1: Array = _stage.get("_pickups")
		_check(pickups1.size() == 10, "10 burger pickups placed (got %d)" % pickups1.size())
		var all_burger := pickups1.size() > 0
		for p in pickups1:
			var pn: Sprite2D = p["node"]
			if pn == null or not pn.texture.resource_path.ends_with("burger.png"):
				all_burger = false
		_check(all_burger, "every Stage 1 pickup sprite is the cheeseburger")
		var hud_burger := false
		var stack: Array[Node] = [_stage]
		while not stack.is_empty():
			var n: Node = stack.pop_back()
			if n is TextureRect and (n as TextureRect).texture != null \
					and (n as TextureRect).texture.resource_path.ends_with("burger.png"):
				hud_burger = true
			for c in n.get_children():
				stack.append(c)
		_check(hud_burger, "HUD counter icon is the cheeseburger")
		_check(_stage.has_method("spawn_barrel"), "spawn_barrel method exists")
		_check(_stage.has_method("_stage_clear"), "stage clear handler exists")
		_stage.call("spawn_barrel")
		_step = 1
		_stamp()
	if _step == 1 and _stage != null and ((_stage.get("_barrels") as Array).size() >= 1 or _expired(10.0)):
		var barrels: Array = _stage.get("_barrels")
		_check(barrels.size() == 1, "one barrel spawned (got %d)" % barrels.size())
		var boba := root.find_child("Boba", true, false)
		_check(boba != null, "Boba node present")
		if boba is Sprite2D:
			# v0.2.2: Boba +25% — on-screen height 155 -> 193.75 px.
			# v0.6.2: the stage texture is a padded shared canvas, so
			# measure the drawn BODY (opaque bbox rows) x scale rather
			# than the raw texture height.
			var bspr := boba as Sprite2D
			var bimg := bspr.texture.get_image()
			var btop := -1
			var bbot := -1
			if bimg != null and not bimg.is_empty():
				if bimg.is_compressed():
					bimg.decompress()
				bimg.convert(Image.FORMAT_RGBA8)
				var bw := bimg.get_width()
				var bh := bimg.get_height()
				var yy := 0
				while yy < bh:
					var cnt := 0
					var xx := 0
					while xx < bw:
						if bimg.get_pixel(xx, yy).a > 0.04:
							cnt += 1
						xx += 3
					if cnt >= 3:
						if btop < 0:
							btop = yy
						bbot = yy
					yy += 1
			var boba_h := float(bbot - btop + 1) * bspr.scale.y if btop >= 0 else 0.0
			_check(absf(boba_h - 193.75) < 8.0,
				"Boba body height is 193.75 (+25%%) (got %.1f)" % boba_h)
		var cage := root.find_child("MadhuCage", true, false)
		_check(cage != null, "Madhu cage node present")
		print("RESULT: ", "FAIL" if _failed else "PASS")
		quit(1 if _failed else 0)
		return true
	if _frames > 100000 or (Time.get_ticks_msec() - _t_begin) / 1000.0 >= 120.0:
		print("RESULT: ", "FAIL" if _failed else "PASS")
		quit(1 if _failed else 0)
		return true
	return false
