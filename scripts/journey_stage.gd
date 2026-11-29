class_name JourneyStage
extends Node2D
## v1.0.0: the shared framework for Stages 4-11 (the journey to
## Boba's mountain fortress). Each stage is a thin subclass that only
## supplies a config Dictionary (layout, backdrop, difficulty, boss);
## everything else — Nugget's movement (ladders, belts, climb freeze,
## jump poses, stand-straight-on-rides), barrels, burgers, Wajo's
## supply drops, the intro card, HUD, pause, and THE BOSS FRAMEWORK —
## lives here so every boss behaves consistently:
## - bosses are damaged ONLY by the hammer (established rule), one
##   hit per touch with a short hit cooldown, red flash + HP popup;
## - boss contact and boss projectiles hurt Nugget as established
##   (heart loss, knockback, i-frames);
## - defeat -> burst, +1000, stage clear (Stage 11: Madhu freed).

const W := 1280.0
const SPEED := 260.0
const JUMP_VEL := -540.0
const GRAV := 1400.0
const HAMMER_FLY_SPEED := 660.0  # v1.0.2: thrown-hammer flight speed (px/s)
const HAMMER_FLY_RANGE := 320.0  # v1.0.2: the throw flies this far, then returns

var _c: Dictionary = {}
var _platforms: Array = []
var _ladders: Array = []
var _belts: Array = []

var player: CharacterBody2D
var _hero_sprite: Sprite2D
var _walk_frames: Array[Texture2D] = []
var _idle_tex: Texture2D
var _jump_rise_tex: Texture2D
var _jump_fall_tex: Texture2D
var _walk_phase: float = 0.0
var _climb_phase: float = 0.0
var _player_shadow: Sprite2D
var _world: Node2D
var _bg: Sprite2D
var _hearts_box: HBoxContainer
var _score_label: Label
var _banana_label: Label
var _hammer_label: Label
var _boss_pips: HBoxContainer
var _overlay: CanvasLayer
var hearts: int = 3
var score: int = 0
var bananas: int = 0
var _hammer_time: float = 0.0
var _facing := 1.0  # v1.0.2: last horizontal facing (the throw direction)
# v1.0.2: Thor-style thrown hammer — one flight at a time; see
# _throw_hammer / _update_hammer_fly. While it is away, contact
# smashing is off (the hammer is not in Nugget's hands).
var _hammer_fly: Sprite2D = null
var _hammer_fly_phase := "out"  # out | back
var _hammer_fly_dir := 1.0
var _hammer_fly_from := Vector2.ZERO
var _hammer_fly_hits: Array = []  # targets already hit on this pass
var _invuln: float = 0.0
var _climbing: bool = false
var _climb_ladder: Rect2
var _has_climb_ladder: bool = false
var _finished: bool = false
var _shake: float = 0.0
var _t: float = 0.0
var _barrels: Array[Dictionary] = []
var barrel_timer: Timer
var _pickups: Array[Dictionary] = []
var _hammer_pickups: Array[Dictionary] = []
var _supply_state: Dictionary = {}
var _supply_drops: Array = []
var _on_grease: bool = false

# ---- boss framework state ----
var _boss: Sprite2D = null
var _boss_kind: String = ""
var _boss_hp: int = 0
var _boss_max_hp: int = 0
var _boss_state: String = ""  # active | defeated
var _boss_hit_cd: float = 0.0
var _boss_clank_cd: float = 0.0
var _boss_data: Dictionary = {}
var _boss_shadow: Sprite2D = null
var _sparks: Array[Dictionary] = []
var _patches: Array[Dictionary] = []
var _cage: Sprite2D = null
var _madhu_free: Sprite2D = null
var _freed: bool = false

func _cfg() -> Dictionary:
	return {}

func _ready() -> void:
	_c = _cfg()
	_platforms = _c.get("platforms", [])
	_ladders = _c.get("ladders", [])
	_belts = _c.get("belts", [])
	_world = Node2D.new()
	_world.name = "World"
	add_child(_world)
	_build_background()
	_build_platforms()
	_build_ladders()
	_build_player()
	_build_pickups()
	_build_boss()
	_build_hud()
	StageKit.add_intro_card(self, int(_c.get("num", 0)), String(_c.get("name", "")), String(_c.get("boss_name", "")))
	score = Game.run_score
	_score_label.text = "SCORE %06d" % score
	if bool(_c.get("barrels", true)):
		barrel_timer = Timer.new()
		barrel_timer.name = "BarrelTimer"
		barrel_timer.wait_time = float(_c.get("barrel_interval", 2.0))
		barrel_timer.autostart = true
		barrel_timer.timeout.connect(spawn_barrel)
		add_child(barrel_timer)
	Game.play_music(self, "music_main", -10.0)
	var grade := ColorRect.new()
	grade.color = _c.get("grade", Color(1.0, 0.60, 0.22, 0.05))
	grade.size = Vector2(1280, 720)
	grade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(grade)

# ---------------- construction ----------------

func _build_background() -> void:
	_bg = Sprite2D.new()
	_bg.texture = load(String(_c.get("bg", "res://assets/backgrounds/factory_bg_soft.png")))
	_bg.centered = false
	_bg.modulate = _c.get("tint", Color(0.95, 0.93, 1.0))
	_world.add_child(_bg)
	var dust := CPUParticles2D.new()
	dust.amount = 26
	dust.lifetime = 5.0
	dust.position = Vector2(640, 200)
	dust.direction = Vector2(0, -1)
	dust.spread = 40.0
	dust.initial_velocity_min = 5.0
	dust.initial_velocity_max = 13.0
	dust.scale_amount_min = 0.3
	dust.scale_amount_max = 0.6
	dust.color = Color(1, 0.9, 0.55, 0.14)
	dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	dust.emission_rect_extents = Vector2(600, 170)
	_world.add_child(dust)

func _build_platforms() -> void:
	for i in _platforms.size():
		var r: Rect2 = _platforms[i]
		var body := StaticBody2D.new()
		body.collision_layer = 2
		body.collision_mask = 0
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = r.size
		shape.shape = rect
		shape.position = r.get_center()
		if i > 0:
			shape.one_way_collision = true
		body.add_child(shape)
		_world.add_child(body)
		var drawer := PlatformDrawer.new()
		drawer.rect = r
		drawer.is_ground = i == 0
		drawer.body_col = _c.get("plat_body", Color(0.30, 0.16, 0.42))
		drawer.ground_col = _c.get("plat_ground", Color(0.23, 0.13, 0.33))
		drawer.top_col = _c.get("plat_top", Color(1.0, 0.72, 0.25))
		_world.add_child(drawer)
	for b in _belts:
		var belt := ConveyorBelt.new()
		belt.rect = b[4]
		_world.add_child(belt)

func _build_ladders() -> void:
	for r in _ladders:
		var d := LadderDrawer.new()
		d.rect = r
		_world.add_child(d)

func _build_player() -> void:
	player = CharacterBody2D.new()
	player.name = "Player"
	player.collision_layer = 1
	player.collision_mask = 2
	player.position = _c.get("spawn", Vector2(110, 620))
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(34.24, 53.5)
	shape.shape = rect
	shape.position = Vector2(0, -26.75)
	player.add_child(shape)
	_hero_sprite = Sprite2D.new()
	_hero_sprite.texture = load("res://assets/sprites/nugget_idle.png")
	_hero_sprite.scale = Vector2.ONE * (70.62 / _hero_sprite.texture.get_height())
	_hero_sprite.position = Vector2(0, -36.38)
	player.add_child(_hero_sprite)
	_idle_tex = _hero_sprite.texture
	for i in 5:
		_walk_frames.append(load("res://assets/sprites/nugget_walk_%d.png" % i) as Texture2D)
	_jump_rise_tex = load("res://assets/sprites/nugget_jump_rise.png") as Texture2D
	_jump_fall_tex = load("res://assets/sprites/nugget_jump_fall.png") as Texture2D
	_player_shadow = _make_shadow(48.0)
	_world.add_child(_player_shadow)
	_world.add_child(player)

func _build_pickups() -> void:
	for pos in _c.get("burgers", []):
		var sp := Sprite2D.new()
		sp.texture = load("res://assets/icons/burger.png")
		sp.scale = Vector2.ONE * (30.0 / sp.texture.get_height())
		sp.position = pos
		_world.add_child(sp)
		_pickups.append({"node": sp, "taken": false, "base_y": (pos as Vector2).y})
	for pos in _c.get("hammers", []):
		var h := Sprite2D.new()
		h.texture = load("res://assets/icons/hammer.png")
		h.scale = Vector2.ONE * (44.0 / h.texture.get_height())
		h.position = pos
		_world.add_child(h)
		_hammer_pickups.append({"node": h, "taken": false, "base_y": (pos as Vector2).y})

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_hearts_box = HBoxContainer.new()
	_hearts_box.position = Vector2(18, 12)
	_hearts_box.pivot_offset = Vector2(57, 19)
	layer.add_child(_hearts_box)
	_update_hearts()
	_score_label = Game.chunky_label("SCORE 000000", 30, Color(1, 0.85, 0.3))
	_score_label.position = Vector2(480, 12)
	layer.add_child(_score_label)
	var brow := HBoxContainer.new()
	brow.position = Vector2(176, 10)
	layer.add_child(brow)
	var bicon := TextureRect.new()
	bicon.texture = load("res://assets/icons/burger.png")
	bicon.custom_minimum_size = Vector2(34, 34)
	bicon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bicon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	brow.add_child(bicon)
	_banana_label = Game.chunky_label("x 0", 28, Color(1, 1, 1))
	brow.add_child(_banana_label)
	var stage := Game.chunky_label("STAGE %d" % int(_c.get("num", 0)), 30, Color(0.5, 0.95, 1.0))
	stage.position = Vector2(1120, 12)
	layer.add_child(stage)
	# v1.0.1: music toggle in the HUD itself (left of the STAGE
	# label), so the music can be flipped mid-play without pausing.
	var mb := Game.make_music_button()
	mb.position = Vector2(1050, 4)
	layer.add_child(mb)
	_hammer_label = Game.chunky_label("", 26, Color(1, 0.6, 0.3))
	_hammer_label.position = Vector2(520, 52)
	layer.add_child(_hammer_label)
	# boss name + HP pips, top centre
	var bl := Game.display_label(String(_c.get("boss_name", "")), 22, Color(1, 0.55, 0.45))
	bl.position = Vector2(430, 86)
	bl.size = Vector2(420, 28)
	bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.add_child(bl)
	_boss_pips = HBoxContainer.new()
	_boss_pips.name = "BossHP"
	_boss_pips.position = Vector2(590, 116)
	layer.add_child(_boss_pips)
	_update_boss_pips()

func _update_hearts() -> void:
	for c in _hearts_box.get_children():
		c.queue_free()
	for i in 3:
		var tr := TextureRect.new()
		tr.texture = load("res://assets/icons/heart.png" if i < hearts else "res://assets/icons/heart_empty.png")
		tr.custom_minimum_size = Vector2(38, 38)
		tr.size = Vector2(38, 38)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_hearts_box.add_child(tr)

func _update_boss_pips() -> void:
	if _boss_pips == null:
		return
	for c in _boss_pips.get_children():
		c.queue_free()
	for i in _boss_max_hp:
		var tr := TextureRect.new()
		tr.texture = load("res://assets/icons/heart.png" if i < _boss_hp else "res://assets/icons/heart_empty.png")
		tr.custom_minimum_size = Vector2(24, 24)
		tr.size = Vector2(24, 24)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_boss_pips.add_child(tr)

func _make_shadow(width: float) -> Sprite2D:
	var sh := Sprite2D.new()
	sh.texture = load("res://assets/icons/shadow.png")
	sh.scale = Vector2.ONE * (width / 128.0)
	sh.modulate = Color(0, 0, 0, 0.40)
	return sh

# ---------------- player ----------------

func _belt_speed_at(feet: Vector2) -> float:
	for b in _belts:
		if feet.x >= float(b[0]) and feet.x <= float(b[1]) \
				and absf(feet.y - float(b[2])) < 2.0:
			return float(b[3])
	return 0.0

func _support_y(x: float, feet_y: float) -> float:
	var best := -1.0
	for r in _platforms:
		var rr: Rect2 = r
		if x >= rr.position.x - 2.0 and x <= rr.position.x + rr.size.x + 2.0:
			if rr.position.y >= feet_y - 6.0 and (best < 0.0 or rr.position.y < best):
				best = rr.position.y
	return best

func _update_player_shadow() -> void:
	if _player_shadow == null or player == null:
		return
	var sy := _support_y(player.position.x, player.position.y)
	if sy < 0.0:
		_player_shadow.visible = false
		return
	_player_shadow.visible = true
	_player_shadow.position = Vector2(player.position.x, sy + 3.0)
	var h := clampf(sy - player.position.y, 0.0, 320.0)
	var k := clampf(1.0 - h / 420.0, 0.35, 1.0)
	_player_shadow.scale = Vector2.ONE * (48.0 / 128.0) * k
	_player_shadow.modulate.a = 0.40 * k

func _ride_still() -> bool:
	## On a moving belt with NO directional input, Nugget stands
	## straight while the belt carries him (v0.8.1 carry-over fix).
	if player == null or not player.is_on_floor():
		return false
	if Input.get_axis("move_left", "move_right") != 0.0:
		return false
	return _belt_speed_at(player.position) != 0.0

func _update_hero_anim(delta: float, v: Vector2) -> void:
	if _walk_frames.is_empty() or _idle_tex == null:
		return
	var tex: Texture2D = _idle_tex
	if _climbing:
		if absf(v.y) > 1.0:
			_climb_phase += delta * absf(v.y) / 170.0 / 0.18
		tex = _walk_frames[1 + (int(_climb_phase) % 2) * 2]
	elif not player.is_on_floor():
		if _jump_rise_tex != null and _jump_fall_tex != null:
			tex = _jump_rise_tex if v.y < 0.0 else _jump_fall_tex
	elif absf(v.x) > 20.0 and not _ride_still():
		_walk_phase += absf(v.x) * delta / 40.0
		tex = _walk_frames[int(_walk_phase) % _walk_frames.size()]
	if tex != _hero_sprite.texture:
		_hero_sprite.texture = tex
		var s := 70.62 / float(tex.get_height())
		_hero_sprite.scale = Vector2(s, s)

func _physics_process(delta: float) -> void:
	if _finished or player == null:
		return
	_update_player(delta)
	_update_barrels(delta)
	_update_pickups(delta)
	_update_boss(delta)
	_update_sparks(delta)
	_update_hammer_fly(delta)

func _update_player(delta: float) -> void:
	if _invuln > 0.0:
		_invuln -= delta
		_hero_sprite.modulate.a = 0.35 if int(_invuln * 12.0) % 2 == 0 else 1.0
	else:
		_hero_sprite.modulate.a = 1.0
	if _hammer_time > 0.0:
		_hammer_time -= delta
		_hammer_label.text = "HAMMER! %d" % int(ceil(_hammer_time))
	else:
		_hammer_label.text = ""
	# v1.0.2: X / J throws the hammer, Thor-style (it flies back)
	if Input.is_action_just_pressed("throw_hammer"):
		_throw_hammer()
	# ladders (sticky-climb system, same as Stages 1-3)
	var on_ladder := false
	var ladder: Rect2
	if _climbing and _has_climb_ladder:
		ladder = _climb_ladder
		on_ladder = Rect2(ladder.position + Vector2(-8, -46), ladder.size + Vector2(16, 52)).has_point(player.position + Vector2(0, -24))
	else:
		for r in _ladders:
			var rr: Rect2 = r
			var zone := Rect2(rr.position + Vector2(-8, -46), rr.size + Vector2(16, 52))
			if not zone.has_point(player.position + Vector2(0, -24)):
				continue
			if player.is_on_floor():
				var up_only := Input.is_action_pressed("move_up") and not Input.is_action_pressed("move_down")
				var down_only := Input.is_action_pressed("move_down") and not Input.is_action_pressed("move_up")
				if up_only and absf(player.position.y - rr.position.y) < 1.5:
					continue
				if down_only and absf(player.position.y - (rr.position.y + rr.size.y)) < 1.5:
					continue
			on_ladder = true
			ladder = rr
			break
	var v := player.velocity
	if on_ladder and (player.is_on_floor() or _climbing) and (Input.is_action_pressed("move_up") or Input.is_action_pressed("move_down") or _climbing):
		if not _climbing:
			_climb_ladder = ladder
			_has_climb_ladder = true
		_climbing = true
	if _climbing:
		player.set_collision_mask_value(2, false)
		v = Vector2(Input.get_axis("move_left", "move_right") * 90.0,
			Input.get_axis("move_up", "move_down") * 170.0)
		if v.y < 0.0 and player.position.y <= ladder.position.y - 2.0:
			player.position.y = ladder.position.y - 2.0
			_climbing = false
			_has_climb_ladder = false
			player.set_collision_mask_value(2, true)
			v = Vector2.ZERO
		elif v.y > 0.0 and player.position.y >= ladder.position.y + ladder.size.y:
			player.position.y = ladder.position.y + ladder.size.y
			_climbing = false
			_has_climb_ladder = false
			player.set_collision_mask_value(2, true)
			v = Vector2.ZERO
		elif not on_ladder:
			_climbing = false
			_has_climb_ladder = false
			player.set_collision_mask_value(2, true)
	else:
		player.set_collision_mask_value(2, true)
		var want := Input.get_axis("move_left", "move_right") * SPEED
		# Grease Blob's patches: on grease, momentum rules — Nugget
		# slides toward his input speed instead of snapping to it
		if _on_grease and player.is_on_floor():
			v.x = lerpf(v.x, want, 1.0 - exp(-3.2 * delta))
		else:
			v.x = want
		if player.is_on_floor():
			v.x += _belt_speed_at(player.position)
		if not player.is_on_floor():
			v.y += GRAV * delta
		elif Input.is_action_just_pressed("jump"):
			v.y = JUMP_VEL
			Game.play_sfx(self, "sfx_jump", -6.0)
	player.velocity = v
	if v.x != 0.0:
		_facing = -1.0 if v.x < 0.0 else 1.0
		_hero_sprite.flip_h = v.x < 0.0
	player.move_and_slide()
	player.position.x = clampf(player.position.x, 24.0, W - 24.0)
	_update_hero_anim(delta, v)
	# grease patch membership for the NEXT frame's movement
	_on_grease = false
	if player.is_on_floor():
		for p in _patches:
			if absf(player.position.x - float(p["x"])) < 46.0 and absf(player.position.y - float(p["surface"])) < 5.0:
				_on_grease = true
				break
	if player.position.y > 760.0:
		_hurt_player(1)
		player.position = _c.get("spawn", Vector2(110, 620))
		player.velocity = Vector2.ZERO

# ---------------- barrels / pickups / sparks ----------------

func spawn_barrel() -> void:
	if _finished:
		return
	var top: Rect2 = _platforms[_platforms.size() - 1]
	var sp := Sprite2D.new()
	sp.texture = load("res://assets/icons/barrel.png")
	sp.scale = Vector2.ONE * (46.0 / sp.texture.get_height())
	sp.position = Vector2(top.position.x + top.size.x - 130.0, top.position.y - 23)
	_world.add_child(sp)
	_barrels.append({"node": sp, "vy": 0.0, "dir": -1.0})

func _spawn_barrel_at(pos: Vector2, dir: float, speed: float, mini: bool = false) -> void:
	var sp := Sprite2D.new()
	sp.texture = load("res://assets/icons/barrel.png")
	var h := 34.0 if mini else 46.0
	sp.scale = Vector2.ONE * (h / sp.texture.get_height())
	sp.position = pos
	_world.add_child(sp)
	_barrels.append({"node": sp, "vy": 0.0, "dir": dir, "speed": speed, "r": h * 0.5})

func _update_barrels(delta: float) -> void:
	var dead: Array[Dictionary] = []
	var bspeed := float(_c.get("barrel_speed", 130.0))
	for b in _barrels:
		var sp: Sprite2D = b["node"]
		var pos := sp.position
		var rad := float(b.get("r", 23.0))
		var spd := float(b.get("speed", bspeed))
		var support := -1.0
		for r in _platforms:
			var rr: Rect2 = r
			# v1.0.3 QA BUG 1: a platform flush with the world's edge
			# (in practice the ground, 0..1280) keeps supporting a
			# barrel out to the despawn margin (-40 / 1320). With the
			# plain ±4 px window a barrel rolling off the end lost
			# support ~36 px before it could despawn and free-fell
			# diagonally through the corner, sinking below the floor
			# line while still on screen (despawns measured at
			# y=767-776 vs the y=641 ground rest height). Interior
			# ledges keep the tight window, so barrels still drop
			# off them exactly as before.
			var ext_l := 36.0 if rr.position.x <= 0.0 else 0.0
			var ext_r := 36.0 if rr.position.x + rr.size.x >= 1280.0 else 0.0
			if pos.x >= rr.position.x - 4.0 - ext_l and pos.x <= rr.position.x + rr.size.x + 4.0 + ext_r:
				var top := rr.position.y - rad
				if pos.y <= top + 2.0 and (support < 0.0 or top < support):
					support = top
		if support >= 0.0 and pos.y >= support - 1.0 and float(b["vy"]) >= 0.0:
			pos.y = support
			b["vy"] = 0.0
			pos.x += float(b.get("dir", -1.0)) * spd * delta
			sp.rotation += float(b.get("dir", -1.0)) * spd * delta / rad
		else:
			b["vy"] = float(b["vy"]) + GRAV * 0.7 * delta
			pos.y += float(b["vy"]) * delta
			pos.x += float(b.get("dir", -1.0)) * spd * 0.4 * delta
			# v1.0.2 ROOT-CAUSE FIX (Stage 11 playtest: "Kong is not
			# hitting or throwing anything"): swept landing — if this
			# frame's fall carried the barrel onto/past the support
			# surface found above, land on it. The old code could only
			# land when a frame STARTED inside a ~3 px window
			# (support-1 .. top+2 in the checks above); a barrel
			# falling 100+ px out of a boss's hands steps 7-13 px per
			# frame and jumped clean over that window on EVERY floor,
			# tunnelling through the whole stage and out of the world
			# (y > 780) — Boba's aimed/double barrels and Golu's
			# mini-barrels simply vanished before they could threaten
			# anyone. Stage-level barrels spawn already resting,
			# which is why only boss-thrown barrels showed it.
			if support >= 0.0 and pos.y >= support:
				pos.y = support
				b["vy"] = 0.0
		sp.position = pos
		if pos.x < -40.0 or pos.x > 1320.0 or pos.y > 780.0:
			dead.append(b)
			continue
		if player and pos.distance_to(player.position + Vector2(0, -24)) < 46.0:
			if _hammer_held():
				dead.append(b)
				_add_score(100, pos)
				_shake = 0.25
				Game.play_sfx(self, "sfx_smash", -2.0)
				_burst(pos)
			elif _invuln <= 0.0:
				dead.append(b)
				_hurt_player(-1 if pos.x > player.position.x else 1)
	for b in dead:
		(b["node"] as Node).queue_free()
		_barrels.erase(b)

func _update_pickups(delta: float) -> void:
	for p in _pickups:
		if p["taken"]:
			continue
		var sp: Sprite2D = p["node"]
		sp.position.y = float(p["base_y"]) + sin(_t * 3.0 + float(p["base_y"])) * 4.0
		sp.rotation = sin(_t * 3.0 + float(p["base_y"])) * 0.35
		if player and sp.position.distance_to(player.position + Vector2(0, -24)) < 40.0:
			p["taken"] = true
			sp.queue_free()
			bananas += 1
			_banana_label.text = "x %d" % bananas
			_add_score(50, sp.position)
			Game.play_sfx(self, "sfx_banana", -4.0)
	for p in _hammer_pickups:
		if p["taken"]:
			continue
		var h: Sprite2D = p["node"]
		h.position.y = float(p["base_y"]) + sin(_t * 4.0) * 5.0
		h.rotation = sin(_t * 3.0) * 0.25
		var pulse := 1.0 + 0.13 * sin(_t * 6.0)
		h.scale = Vector2.ONE * (44.0 / h.texture.get_height()) * pulse
		if player and h.position.distance_to(player.position + Vector2(0, -24)) < 46.0:
			p["taken"] = true
			h.queue_free()
			_hammer_time = 12.0
			_popup(player.position + Vector2(-40, -110), "HAMMER!", Color(1, 0.65, 0.25), 32)
			Game.play_sfx(self, "sfx_blip")

func _update_sparks(delta: float) -> void:
	var dead: Array[Dictionary] = []
	for s in _sparks:
		var sp: Sprite2D = s["node"]
		sp.position.y += 330.0 * delta
		sp.rotation += 7.0 * delta
		if sp.position.y >= float(s["target"]) - 10.0 or sp.position.y > 760.0:
			dead.append(s)
			continue
		if player and sp.position.distance_to(player.position + Vector2(0, -24)) < 36.0:
			if _hammer_held():
				dead.append(s)
				_add_score(50, sp.position)
				Game.play_sfx(self, "sfx_smash", -4.0)
				_burst(sp.position)
			elif _invuln <= 0.0:
				dead.append(s)
				_hurt_player(-1 if sp.position.x > player.position.x else 1)
	for s in dead:
		(s["node"] as Node).queue_free()
		if s.get("shadow") != null:
			(s["shadow"] as Node).queue_free()
		_sparks.erase(s)

func _drop_spark(from: Vector2) -> void:
	var target := 664.0
	for r in _platforms:
		var rr: Rect2 = r
		if rr.position.y > from.y + 10.0 and from.x >= rr.position.x - 2.0 and from.x <= rr.position.x + rr.size.x + 2.0:
			target = minf(target, rr.position.y)
	var sh := _make_shadow(30.0)
	sh.position = Vector2(from.x, target + 3.0)
	_world.add_child(sh)
	var sp := Sprite2D.new()
	sp.texture = load("res://assets/icons/bolt.png")
	sp.scale = Vector2.ONE * (24.0 / sp.texture.get_height())
	sp.position = from
	sp.modulate = Color(1.4, 1.1, 0.5)
	_world.add_child(sp)
	_sparks.append({"node": sp, "target": target, "shadow": sh})

# ---------------- v1.0.2: Thor-style hammer throw ----------------
## While the hammer is up, X / J (or a left click) THROWS it: it
## spins away horizontally in Nugget's facing direction for up to
## HAMMER_FLY_RANGE px, then homes back to Nugget's CURRENT
## position (tracking him as he moves) and is caught — ready to
## throw again. One flight at a time. A thrown hammer damages
## exactly what the held hammer damages on contact (barrels, spark
## bolts, the boss): one hit per pass per target — the outbound
## pass and the return pass each get their own chance, and the
## boss's vulnerability windows / hit cooldown still apply. The
## hammer timer keeps running during the flight; if it expires
## mid-flight the hammer still completes its return and then
## simply vanishes on arrival instead of being caught (no re-throw
## until the next pickup). While it is away, contact smashing is
## off — see _hammer_held.

func _hammer_held() -> bool:
	## Contact smashing needs the hammer IN HAND.
	return _hammer_time > 0.0 and _hammer_fly == null

func _throw_hammer() -> void:
	if _finished or player == null or _hammer_time <= 0.0 or _hammer_fly != null:
		return
	_hammer_fly = Sprite2D.new()
	_hammer_fly.name = "ThrownHammer"
	_hammer_fly.texture = load("res://assets/icons/hammer.png")
	_hammer_fly.scale = Vector2.ONE * (44.0 / _hammer_fly.texture.get_height())
	_hammer_fly.position = player.position + Vector2(0, -24)
	_world.add_child(_hammer_fly)
	_hammer_fly_phase = "out"
	_hammer_fly_dir = _facing
	_hammer_fly_from = _hammer_fly.position
	_hammer_fly_hits.clear()
	Game.play_sfx(self, "sfx_blip", -4.0)

func _update_hammer_fly(delta: float) -> void:
	if _hammer_fly == null:
		return
	_hammer_fly.rotation += _hammer_fly_dir * 13.0 * delta  # spin
	if _hammer_fly_phase == "out":
		_hammer_fly.position.x += _hammer_fly_dir * HAMMER_FLY_SPEED * delta
		if absf(_hammer_fly.position.x - _hammer_fly_from.x) >= HAMMER_FLY_RANGE:
			_hammer_fly_phase = "back"
			_hammer_fly_hits.clear()  # the return pass may hit again
	else:
		var target := _hammer_fly_from
		if player != null:
			target = player.position + Vector2(0, -24)
		_hammer_fly.position = _hammer_fly.position.move_toward(target, HAMMER_FLY_SPEED * delta)
		if _hammer_fly.position.distance_to(target) < 24.0:
			# Caught — or, if the timer expired mid-flight, it just
			# vanishes on arrival; either way the flight is over and
			# _hammer_time alone gates any further throw.
			_hammer_fly.queue_free()
			_hammer_fly = null
			return
	_hammer_fly_check_hits()

func _hammer_fly_check_hits() -> void:
	var fp := _hammer_fly.position
	# barrels — same reward as a contact smash
	var dead: Array[Dictionary] = []
	for b in _barrels:
		var sp: Sprite2D = b["node"]
		if _hammer_fly_hits.has(sp.get_instance_id()):
			continue
		if fp.distance_to(sp.position) < 44.0:
			_hammer_fly_hits.append(sp.get_instance_id())
			dead.append(b)
			_add_score(100, sp.position)
			_shake = 0.25
			Game.play_sfx(self, "sfx_smash", -2.0)
			_burst(sp.position)
	for b in dead:
		(b["node"] as Node).queue_free()
		_barrels.erase(b)
	# Sparky's falling spark bolts — same reward as a contact smash
	var dead_s: Array[Dictionary] = []
	for s in _sparks:
		var sp2: Sprite2D = s["node"]
		if _hammer_fly_hits.has(sp2.get_instance_id()):
			continue
		if fp.distance_to(sp2.position) < 40.0:
			_hammer_fly_hits.append(sp2.get_instance_id())
			dead_s.append(s)
			_add_score(50, sp2.position)
			Game.play_sfx(self, "sfx_smash", -4.0)
			_burst(sp2.position)
	for s in dead_s:
		(s["node"] as Node).queue_free()
		if s.get("shadow") != null:
			(s["shadow"] as Node).queue_free()
		_sparks.erase(s)
	# the boss — same rule as contact: one hit per pass, respecting
	# his vulnerability window and his own hit cooldown
	if _boss != null and _boss_state == "active" and _boss_contact_active() \
			and not _hammer_fly_hits.has("boss"):
		if fp.distance_to(_boss_hit_pos()) < float(_bc().get("hit_range", 62.0)):
			if _boss_vulnerable():
				if _boss_hit_cd <= 0.0:
					_hammer_fly_hits.append("boss")
					damage_boss(1)
			elif _boss_clank_cd <= 0.0:
				_hammer_fly_hits.append("boss")
				_boss_clank()

# ---------------- shared combat / feedback ----------------

func _hurt_player(dir: int) -> void:
	if _finished:
		return
	hearts -= 1
	_update_hearts()
	Game.play_sfx(self, "sfx_hurt", -2.0)
	_invuln = 1.3
	player.velocity = Vector2(230.0 * dir, -300.0)
	_shake = 0.2
	if hearts <= 0:
		_game_over()

func _add_score(points: int, pos: Vector2) -> void:
	score += points
	_score_label.text = "SCORE %06d" % score
	_popup(pos + Vector2(-18, -34), "+%d" % points, Color(1, 0.9, 0.4), 24)

func _popup(pos: Vector2, text: String, color: Color, size: int) -> void:
	var l := Game.chunky_label(text, size, color)
	l.position = pos
	_world.add_child(l)
	var tw := create_tween()
	tw.tween_property(l, "position:y", pos.y - 46.0, 0.8)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.8)
	tw.tween_callback(l.queue_free)

func _burst(pos: Vector2) -> void:
	var p := CPUParticles2D.new()
	p.amount = 16
	p.one_shot = true
	p.explosiveness = 0.9
	p.lifetime = 0.5
	p.position = pos
	p.direction = Vector2(0, -1)
	p.spread = 180.0
	p.initial_velocity_min = 60.0
	p.initial_velocity_max = 150.0
	p.scale_amount_min = 2.0
	p.scale_amount_max = 4.0
	p.color = Color(1, 0.75, 0.3)
	_world.add_child(p)
	p.emitting = true
	var tw := create_tween()
	tw.tween_interval(0.7)
	tw.tween_callback(p.queue_free)

# ---------------- BOSS FRAMEWORK ----------------

func _bc() -> Dictionary:
	return _c.get("boss", {})

func _build_boss() -> void:
	var bc := _bc()
	_boss_kind = String(bc.get("kind", ""))
	_boss_hp = int(bc.get("hp", 3))
	_boss_max_hp = _boss_hp
	_boss_state = "active"
	_boss_data = {"dir": 1.0, "t": 0.0}
	match _boss_kind:
		"golu", "boba":
			_build_boba_like(bc)
		"python":
			_boss = Sprite2D.new()
			_boss.name = "Boss"
			_boss.texture = load(String(bc.get("tex", "")))
			var hh := float(bc.get("height", 110.0))
			_boss.scale = Vector2.ONE * (hh / float(_boss.texture.get_height()))
			_boss.visible = false
			_world.add_child(_boss)
			_boss_data = {"phase": "rumble", "t": 0.6, "idx": 0, "dir": 1.0}
			for px in bc.get("pipes", [300.0, 620.0, 940.0]):
				var stub := PipeStub.new()
				stub.position = Vector2(float(px), float(bc.get("surface", 224.0)))
				_world.add_child(stub)
			_boss.position = Vector2(float(bc.get("pipes", [300.0])[0]), float(bc.get("surface", 224.0)) + 40.0)
		"sparky":
			_boss = Sprite2D.new()
			_boss.name = "Boss"
			_boss.texture = load(String(bc.get("tex", "")))
			var hh2 := float(bc.get("height", 76.0))
			_boss.scale = Vector2.ONE * (hh2 / float(_boss.texture.get_height()))
			_boss.position = Vector2(float(bc.get("x0", 180.0)), float(bc.get("y", 120.0)))
			_world.add_child(_boss)
			_boss_data = {"dir": 1.0, "drop_t": 2.0, "swoop_t": 5.0, "mode": "fly", "target": Vector2.ZERO, "mode_t": 0.0}
		_:
			_boss = Sprite2D.new()
			_boss.name = "Boss"
			_boss.texture = load(String(bc.get("tex", "")))
			var h3 := float(bc.get("height", 90.0))
			_boss.scale = Vector2.ONE * (h3 / float(_boss.texture.get_height()))
			var sink := 6.0 if _boss_kind == "grease" else 0.0
			_boss.position = Vector2(float(bc.get("x0", 300.0)) + 60.0, float(bc.get("surface", 224.0)) - h3 * 0.5 + sink)
			_world.add_child(_boss)
			_boss_shadow = _make_shadow(h3 * 1.4)
			_boss_shadow.position = Vector2(_boss.position.x, float(bc.get("surface", 224.0)) + 3.0)
			_world.add_child(_boss_shadow)
			if _boss_kind == "grease":
				_boss_data = {"dir": 1.0, "vy": 0.0, "vx": 0.0, "grounded": true, "hop_t": 1.2}
			elif _boss_kind == "pincha":
				_boss_data = {"dir": 1.0, "snap_cd": 0.0, "snap_t": 0.0}
			elif _boss_kind == "buggy":
				_boss_data = {"dir": 1.0, "ram_t": 0.0, "ram_cd": 1.0}
	if _boss_kind == "boba":
		_cage = Sprite2D.new()
		_cage.name = "MadhuCage"
		_cage.texture = load("res://assets/sprites/madhu_cage.png")
		_cage.scale = Vector2.ONE * (118.0 / _cage.texture.get_height())
		_cage.position = Vector2(1186, float(bc.get("surface", 224.0)) - 58)
		_world.add_child(_cage)

func _build_boba_like(bc: Dictionary) -> void:
	## Golu and the King himself share Boba's normalised texture set
	## (one canvas, one foot baseline — the v0.6.2 discipline): scale
	## is set ONCE from the stand frame, frames only ever swap.
	_boss = Sprite2D.new()
	_boss.name = "Boss"
	var stand := load("res://assets/sprites/boba_stand.png") as Texture2D
	_boss.texture = stand
	var runs: Array[Texture2D] = []
	var beats: Array[Texture2D] = []
	for i in 4:
		runs.append(load("res://assets/sprites/boba_run_%d.png" % i) as Texture2D)
		beats.append(load("res://assets/sprites/boba_beat_%d.png" % i) as Texture2D)
	var target_h := 128.0 if _boss_kind == "golu" else 193.75
	var img := stand.get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var w := img.get_width()
	var h := img.get_height()
	var top := -1
	var bottom := -1
	for y in h:
		var solid := 0
		var x := 0
		while x < w:
			if img.get_pixel(x, y).a > 0.45:
				solid += 1
				if solid >= 8:
					break
			x += 3
		if solid >= 8 and top < 0:
			top = y
		if solid >= 8:
			bottom = y
	var k := target_h / float(maxi(bottom - top + 1, 1))
	_boss.scale = Vector2.ONE * k
	var surface := float(bc.get("surface", 224.0))
	var home_x := float(bc.get("home_x", 800.0))
	_boss.position = Vector2(home_x, surface - (float(bottom + 1) - float(h) * 0.5) * k)
	_world.add_child(_boss)
	_boss_shadow = _make_shadow(target_h * 0.95)
	_boss_shadow.scale = Vector2(190.0 / 128.0, 30.0 / 64.0) * (target_h / 193.75)
	_boss_shadow.position = Vector2(home_x, surface + 3.0)
	_world.add_child(_boss_shadow)
	_boss_data = {"dir": -1.0, "state": "stand", "t": 0.0, "dur": 1.6, "beats": 0,
		"stand": stand, "runs": runs, "beats_tex": beats, "k": k, "foot_row": bottom,
		"throw_t": 2.2, "rain_t": 4.0, "anim_t": 0.0}

func _boss_hit_pos() -> Vector2:
	if _boss == null:
		return Vector2.ZERO
	return _boss.position

func _boss_contact_active() -> bool:
	if _boss_state != "active" or _boss == null:
		return false
	if _boss_kind == "python":
		return String(_boss_data.get("phase", "")) in ["rise", "exposed", "strike", "retreat"]
	return true

func _boss_vulnerable() -> bool:
	match _boss_kind:
		"pincha":
			if player == null:
				return false
			if player.position.y < _boss.position.y - 26.0:
				return true  # from above: over the armoured front
			var facing := float(_boss_data.get("dir", 1.0))
			return (player.position.x - _boss.position.x) * facing < 0.0  # behind him
		"python":
			return String(_boss_data.get("phase", "")) in ["exposed", "strike"]
		"forklift":
			return bool(_boss_data.get("stunned", false))
		_:
			return true

func damage_boss(n: int) -> void:
	if _boss_state != "active":
		return
	_boss_hp -= n
	_boss_hit_cd = 0.65
	_update_boss_pips()
	Game.play_sfx(self, "sfx_smash", -2.0)
	_burst(_boss_hit_pos())
	_popup(_boss_hit_pos() + Vector2(-24, -100), "HIT! %d HP LEFT" % maxi(_boss_hp, 0), Color(1, 0.6, 0.4), 26)
	if _boss != null:
		_boss.modulate = Color(2.2, 0.7, 0.7)
		# v1.0.3 QA BUG 2 (latent twin of the stage2.gd case): arm
		# the flash-restore tween only when the boss SURVIVES the
		# hit. It never fired here in practice — _boss_defeated()
		# keeps the sprite alive through its ~0.9 s fade (and Boba's
		# stage-clear keeps the scene up 2.8 s) — but the killing
		# hit must never arm a tween whose lambda captures the
		# sprite: if the sprite were freed within 0.22 s, Godot
		# would print "Lambda capture at index 0 was freed" before
		# the lambda's own is_instance_valid guard could run.
		if _boss_hp > 0:
			var sp := _boss
			var tw := create_tween()
			tw.tween_interval(0.22)
			tw.tween_callback(func() -> void:
				if is_instance_valid(sp):
					sp.modulate = Color.WHITE)
	if _boss_hp <= 0:
		_boss_defeated()

func _boss_clank() -> void:
	_boss_clank_cd = 0.55
	Game.play_sfx(self, "sfx_blip", -6.0)
	_popup(_boss_hit_pos() + Vector2(-30, -100), "CLANG! ARMOURED!", Color(0.85, 0.9, 1.0), 24)
	_burst(_boss_hit_pos())

func _boss_defeated() -> void:
	_boss_state = "defeated"
	_add_score(1000, _boss_hit_pos())
	_popup(_boss_hit_pos() + Vector2(-60, -140), "BOSS BEATEN! +1000", Color(1, 0.9, 0.4), 32)
	Game.play_sfx(self, "sfx_clear", -3.0)
	_burst(_boss_hit_pos())
	_burst(_boss_hit_pos() + Vector2(30, 10))
	if _boss_kind == "boba":
		_stage_clear()
		_freedom_sequence()
	else:
		_stage_clear()
		if _boss != null:
			var sp := _boss
			var tw := create_tween()
			tw.tween_property(sp, "rotation", 1.35, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.parallel().tween_property(sp, "position:y", sp.position.y + 26.0, 0.7)
			tw.parallel().tween_property(sp, "modulate:a", 0.0, 0.9)
			tw.tween_callback(sp.queue_free)
		if _boss_shadow != null:
			_boss_shadow.visible = false

func _freedom_sequence() -> void:
	## Stage 11: the cage lowers, opens, and Madhu hops out FREE.
	_freed = true
	if _cage == null:
		return
	var surface := float(_bc().get("surface", 224.0))
	var tw := create_tween()
	tw.tween_property(_cage, "position:y", surface - 59.0, 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func() -> void:
		if _cage != null:
			_cage.visible = false
		_madhu_free = Sprite2D.new()
		_madhu_free.name = "MadhuFree"
		_madhu_free.texture = load("res://assets/sprites/madhu_free.png")
		_madhu_free.scale = Vector2.ONE * (74.0 / float(_madhu_free.texture.get_height()))
		_madhu_free.position = Vector2(1186, surface - 37.0)
		_world.add_child(_madhu_free)
		_popup(Vector2(1050, surface - 170), "MADHU IS FREE!", Color(1, 0.5, 0.6), 40)
		Game.play_sfx(self, "sfx_banana", -2.0)
		var hop := create_tween().set_loops(3)
		hop.tween_property(_madhu_free, "position:y", surface - 62.0, 0.22)
		hop.tween_property(_madhu_free, "position:y", surface - 37.0, 0.22)
		for i in 3:
			var heart := Sprite2D.new()
			heart.texture = load("res://assets/icons/heart.png")
			heart.scale = Vector2.ONE * (26.0 / heart.texture.get_height())
			heart.position = Vector2(1150.0 + i * 36.0, surface - 90.0)
			_world.add_child(heart)
			var ht := create_tween()
			ht.tween_property(heart, "position:y", surface - 150.0 - i * 14.0, 1.1)
			ht.parallel().tween_property(heart, "modulate:a", 0.0, 1.1)
			ht.tween_callback(heart.queue_free))

func _update_boss(delta: float) -> void:
	if _boss_hit_cd > 0.0:
		_boss_hit_cd -= delta
	if _boss_clank_cd > 0.0:
		_boss_clank_cd -= delta
	if _boss == null or _boss_state != "active":
		return
	match _boss_kind:
		"pincha": _boss_pincha(delta)
		"python": _boss_python(delta)
		"buggy": _boss_buggy(delta)
		"sparky": _boss_sparky(delta)
		"grease": _boss_grease(delta)
		"golu", "boba": _boss_boba_like(delta)
		"forklift": _boss_forklift(delta)
	if _boss_shadow != null and _boss != null and is_instance_valid(_boss):
		_boss_shadow.position.x = _boss.position.x
	# grease patches age out
	var dead_p: Array[Dictionary] = []
	for p in _patches:
		p["t"] = float(p["t"]) - delta
		if float(p["t"]) <= 0.0:
			dead_p.append(p)
		elif float(p["t"]) < 1.5:
			(p["node"] as Node2D).modulate.a = float(p["t"]) / 1.5
	for p in dead_p:
		(p["node"] as Node).queue_free()
		_patches.erase(p)
	# ---- common hammer / contact resolution ----
	if player == null or _finished or not _boss_contact_active():
		return
	var hp_pos := _boss_hit_pos()
	var rng := float(_bc().get("hit_range", 62.0))
	if hp_pos.distance_to(player.position + Vector2(0, -24)) < rng:
		if _hammer_held():
			if _boss_vulnerable():
				if _boss_hit_cd <= 0.0:
					damage_boss(1)
			elif _boss_clank_cd <= 0.0:
				_boss_clank()
		elif _invuln <= 0.0:
			_hurt_player(-1 if hp_pos.x > player.position.x else 1)

func _boss_pincha(delta: float) -> void:
	var bc := _bc()
	var dir := float(_boss_data.get("dir", 1.0))
	_boss_data["snap_cd"] = float(_boss_data.get("snap_cd", 0.0)) - delta
	var speed := float(bc.get("speed", 85.0))
	if float(_boss_data.get("snap_t", 0.0)) > 0.0:
		_boss_data["snap_t"] = float(_boss_data["snap_t"]) - delta
		speed = 300.0  # claw-snap lunge
	elif player != null and float(_boss_data.get("snap_cd", 0.0)) <= 0.0:
		var dx := player.position.x - _boss.position.x
		if signf(dx) == dir and absf(dx) < 115.0 and absf(player.position.y - float(bc.get("surface", 224.0))) < 40.0:
			_boss_data["snap_t"] = 0.32
			_boss_data["snap_cd"] = 1.6
			Game.play_sfx(self, "sfx_blip", -8.0)
	_boss.position.x += dir * speed * delta
	if _boss.position.x > float(bc.get("x1", 760.0)):
		_boss.position.x = float(bc.get("x1", 760.0))
		_boss_data["dir"] = -1.0
	elif _boss.position.x < float(bc.get("x0", 200.0)):
		_boss.position.x = float(bc.get("x0", 200.0))
		_boss_data["dir"] = 1.0
	_boss.flip_h = float(_boss_data["dir"]) > 0.0

func _boss_python(delta: float) -> void:
	var bc := _bc()
	var pipes: Array = bc.get("pipes", [300.0, 620.0, 940.0])
	var surface := float(bc.get("surface", 224.0))
	var hh := float(bc.get("height", 110.0))
	_boss_data["t"] = float(_boss_data.get("t", 0.0)) - delta
	var phase := String(_boss_data.get("phase", "rumble"))
	var idx := int(_boss_data.get("idx", 0))
	var pipe_x := float(pipes[idx % pipes.size()])
	match phase:
		"rumble":
			_boss.visible = false
			_boss.position = Vector2(pipe_x, surface + 40.0)
			if float(_boss_data["t"]) <= 0.0:
				_boss_data["phase"] = "rise"
				_boss_data["t"] = 0.3
				_popup(Vector2(pipe_x - 8, surface - 120), "!", Color(1, 0.4, 0.3), 40)
		"rise":
			_boss.visible = true
			var k := 1.0 - clampf(float(_boss_data["t"]) / 0.3, 0.0, 1.0)
			_boss.position = Vector2(pipe_x, lerpf(surface + 40.0, surface - hh * 0.32, k))
			if float(_boss_data["t"]) <= 0.0:
				_boss_data["phase"] = "exposed"
				_boss_data["t"] = 1.4
		"exposed":
			_boss.position = Vector2(pipe_x, surface - hh * 0.32)
			if float(_boss_data["t"]) <= 0.0:
				_boss_data["phase"] = "strike"
				_boss_data["t"] = 0.4
				_boss_data["lunge"] = clampf((player.position.x if player else pipe_x) - pipe_x, -95.0, 95.0)
		"strike":
			var lx := float(_boss_data.get("lunge", 0.0))
			_boss.position = Vector2(pipe_x + lx, surface - hh * 0.32)
			_boss.flip_h = lx < 0.0
			if float(_boss_data["t"]) <= 0.0:
				_boss_data["phase"] = "retreat"
				_boss_data["t"] = 0.3
		"retreat":
			var k2 := clampf(float(_boss_data["t"]) / 0.3, 0.0, 1.0)
			_boss.position = Vector2(pipe_x, lerpf(surface + 40.0, surface - hh * 0.32, k2))
			if float(_boss_data["t"]) <= 0.0:
				_boss_data["idx"] = idx + 1
				_boss_data["phase"] = "rumble"
				_boss_data["t"] = 0.9

func _boss_buggy(delta: float) -> void:
	var bc := _bc()
	var dir := float(_boss_data.get("dir", 1.0))
	_boss_data["ram_cd"] = float(_boss_data.get("ram_cd", 0.0)) - delta
	var speed := float(bc.get("speed", 175.0))
	if float(_boss_data.get("ram_t", 0.0)) > 0.0:
		_boss_data["ram_t"] = float(_boss_data["ram_t"]) - delta
		speed = 315.0  # RAM!
	elif player != null and float(_boss_data.get("ram_cd", 0.0)) <= 0.0:
		var dx := player.position.x - _boss.position.x
		if absf(player.position.y - float(bc.get("surface", 224.0))) < 30.0 and absf(dx) < 285.0 and absf(dx) > 50.0:
			_boss_data["dir"] = signf(dx)
			dir = float(_boss_data["dir"])
			_boss_data["ram_t"] = 0.75
			_boss_data["ram_cd"] = 2.4
			_popup(_boss.position + Vector2(-8, -90), "!", Color(1, 0.4, 0.3), 36)
	_boss.position.x += dir * speed * delta
	if _boss.position.x > float(bc.get("x1", 900.0)):
		_boss.position.x = float(bc.get("x1", 900.0))
		_boss_data["dir"] = -1.0
	elif _boss.position.x < float(bc.get("x0", 140.0)):
		_boss.position.x = float(bc.get("x0", 140.0))
		_boss_data["dir"] = 1.0
	_boss.flip_h = float(_boss_data["dir"]) > 0.0

func _boss_sparky(delta: float) -> void:
	var bc := _bc()
	var base_y := float(bc.get("y", 120.0))
	var mode := String(_boss_data.get("mode", "fly"))
	_boss_data["mode_t"] = float(_boss_data.get("mode_t", 0.0)) + delta
	match mode:
		"fly":
			var dir := float(_boss_data.get("dir", 1.0))
			_boss.position.x += dir * float(bc.get("speed", 120.0)) * delta
			if _boss.position.x > float(bc.get("x1", 1100.0)):
				_boss.position.x = float(bc.get("x1", 1100.0))
				_boss_data["dir"] = -1.0
			elif _boss.position.x < float(bc.get("x0", 180.0)):
				_boss.position.x = float(bc.get("x0", 180.0))
				_boss_data["dir"] = 1.0
			_boss.position.y = base_y + sin(_t * 2.4) * 24.0
			_boss.flip_h = float(_boss_data["dir"]) > 0.0
			_boss_data["drop_t"] = float(_boss_data.get("drop_t", 2.0)) - delta
			if float(_boss_data["drop_t"]) <= 0.0:
				_boss_data["drop_t"] = 2.2
				_drop_spark(_boss.position + Vector2(0, 26))
			_boss_data["swoop_t"] = float(_boss_data.get("swoop_t", 5.0)) - delta
			if float(_boss_data["swoop_t"]) <= 0.0 and player != null:
				_boss_data["mode"] = "swoop"
				_boss_data["mode_t"] = 0.0
				_boss_data["target"] = player.position + Vector2(0, -20)
		"swoop":
			var target: Vector2 = _boss_data.get("target", Vector2.ZERO)
			_boss.position = _boss.position.move_toward(target, 345.0 * delta)
			if _boss.position.distance_to(target) < 14.0 or float(_boss_data["mode_t"]) > 1.1:
				_boss_data["mode"] = "return"
				_boss_data["mode_t"] = 0.0
		"return":
			var home := Vector2(_boss.position.x, base_y)
			_boss.position = _boss.position.move_toward(home, 265.0 * delta)
			if _boss.position.distance_to(home) < 10.0:
				_boss_data["mode"] = "fly"
				_boss_data["swoop_t"] = 6.0

func _boss_grease(delta: float) -> void:
	var bc := _bc()
	var surface := float(bc.get("surface", 224.0))
	var hh := float(bc.get("height", 92.0))
	var rest_y := surface - hh * 0.5 + 6.0
	if not bool(_boss_data.get("grounded", true)):
		_boss_data["vy"] = float(_boss_data.get("vy", 0.0)) + GRAV * delta
		_boss.position.y += float(_boss_data["vy"]) * delta
		_boss.position.x += float(_boss_data.get("vx", 0.0)) * delta
		_boss.position.x = clampf(_boss.position.x, float(bc.get("x0", 200.0)), float(bc.get("x1", 1000.0)))
		if _boss.position.y >= rest_y:
			_boss.position.y = rest_y
			_boss_data["grounded"] = true
			_boss_data["hop_t"] = 1.35
			Game.play_sfx(self, "sfx_thump", -9.0)
			_spawn_patch(_boss.position.x, surface)
	else:
		_boss_data["hop_t"] = float(_boss_data.get("hop_t", 1.0)) - delta
		_boss.scale.y = (hh / float(_boss.texture.get_height())) * (1.0 - 0.10 * sin(_t * 6.0))
		if float(_boss_data["hop_t"]) <= 0.0 and player != null:
			var dx := clampf(player.position.x - _boss.position.x, -135.0, 135.0)
			if absf(dx) < 55.0:
				dx = 55.0 * (1.0 if player.position.x >= _boss.position.x else -1.0)
			_boss_data["vx"] = dx
			_boss_data["vy"] = -560.0
			_boss_data["grounded"] = false
			_boss.scale.y = hh / float(_boss.texture.get_height())
	if player != null:
		_boss.flip_h = player.position.x < _boss.position.x

func _spawn_patch(x: float, surface: float) -> void:
	if _patches.size() >= 6:
		var old: Dictionary = _patches[0]
		(old["node"] as Node).queue_free()
		_patches.erase(old)
	var d := GreasePatch.new()
	d.position = Vector2(x, surface + 3.0)
	_world.add_child(d)
	_patches.append({"node": d, "x": x, "surface": surface, "t": 12.0})

func _boss_boba_like(delta: float) -> void:
	var bc := _bc()
	var stand: Texture2D = _boss_data.get("stand")
	var runs: Array = _boss_data.get("runs", [])
	var beats: Array = _boss_data.get("beats_tex", [])
	var state := String(_boss_data.get("state", "stand"))
	_boss_data["t"] = float(_boss_data.get("t", 0.0)) + delta
	_boss_data["anim_t"] = float(_boss_data.get("anim_t", 0.0)) + delta
	var t := float(_boss_data["t"])
	match state:
		"stand":
			_boss.flip_h = player != null and player.position.x > _boss.position.x
			if _boss.texture != stand:
				_boss.texture = stand
			if t >= float(_boss_data.get("dur", 1.6)):
				_boss_data["state"] = "beat"
				_boss_data["t"] = 0.0
				_boss_data["pounds"] = 0
		"beat":
			var phase := clampf(t / 1.2, 0.0, 1.0)
			var tex: Texture2D = stand
			if phase < 0.16:
				tex = beats[0]
			elif phase < 0.40:
				tex = beats[1]
			elif phase < 0.62:
				tex = beats[2]
			elif phase < 0.88:
				tex = beats[3]
			if _boss.texture != tex:
				_boss.texture = tex
			var pounds := (1 if phase >= 0.16 else 0) + (1 if phase >= 0.40 else 0)
			if pounds > int(_boss_data.get("pounds", 0)):
				_boss_data["pounds"] = pounds
				Game.play_sfx(self, "sfx_thump", -7.0)
				_shake = maxf(_shake, 0.06)
			if t >= 1.2:
				_boss_data["beats"] = int(_boss_data.get("beats", 0)) + 1
				if _boss_kind == "golu" and int(_boss_data["beats"]) % 2 == 0:
					_boss_data["state"] = "telegraph"
				else:
					_boss_data["state"] = "pace"
					_boss_data["dir"] = -1.0
				_boss_data["t"] = 0.0
		"pace":
			var dir := float(_boss_data.get("dir", -1.0))
			if runs.size() > 0:
				_boss.texture = runs[int(float(_boss_data["anim_t"]) / 0.17) % runs.size()]
			_boss.flip_h = dir < 0.0
			_boss.position.x += dir * 52.0 * delta
			var home := float(bc.get("home_x", 800.0))
			if dir < 0.0 and _boss.position.x <= home - 85.0:
				_boss_data["dir"] = 1.0
			elif dir > 0.0 and _boss.position.x >= home:
				_boss.position.x = home
				_boss_data["state"] = "stand"
				_boss_data["t"] = 0.0
				_boss_data["dur"] = 1.5
		"telegraph":  # Golu only: paw the ground, then CHARGE
			_boss.texture = stand
			_boss.offset.x = 7.0 * sin(_t * 26.0)
			if t >= 0.5:
				_boss.offset.x = 0.0
				_boss_data["state"] = "charge"
				_boss_data["t"] = 0.0
				_boss_data["dir"] = 1.0 if (player != null and player.position.x > _boss.position.x) else -1.0
		"charge":  # Golu only
			var cdir := float(_boss_data.get("dir", -1.0))
			if runs.size() > 0:
				_boss.texture = runs[int(float(_boss_data["anim_t"]) / 0.09) % runs.size()]
			_boss.flip_h = cdir < 0.0
			_boss.position.x += cdir * 320.0 * delta
			if _boss.position.x < 80.0 or _boss.position.x > 1200.0 or t > 2.6:
				_boss.position.x = clampf(_boss.position.x, 80.0, 1200.0)
				_boss_data["state"] = "stand"
				_boss_data["t"] = 0.0
				_boss_data["dur"] = 1.3
	# ---- attacks ----
	if _boss_kind == "golu":
		_boss_data["throw_t"] = float(_boss_data.get("throw_t", 2.2)) - delta
		if float(_boss_data["throw_t"]) <= 0.0 and player != null:
			_boss_data["throw_t"] = 2.6
			var dir2 := 1.0 if player.position.x > _boss.position.x else -1.0
			_spawn_barrel_at(_boss.position + Vector2(60.0 * dir2, -6), dir2, 125.0, true)
	elif _boss_kind == "boba":
		var interval := float(bc.get("barrel_interval", 1.5))
		if player != null and player.position.y <= 314.0:
			interval *= 0.7  # aggro: Nugget is on the top floors
		_boss_data["throw_t"] = float(_boss_data.get("throw_t", 1.2)) - delta
		if float(_boss_data["throw_t"]) <= 0.0 and player != null:
			_boss_data["throw_t"] = interval
			var dir3 := 1.0 if player.position.x > _boss.position.x else -1.0
			_spawn_barrel_at(_boss.position + Vector2(92.0 * dir3, -6), dir3, 150.0)
			if _boss_hp <= 4:
				_spawn_barrel_at(_boss.position + Vector2(92.0 * dir3, -64), dir3, 150.0)  # double barrels
		if _boss_hp <= 2:
			_boss_data["rain_t"] = float(_boss_data.get("rain_t", 4.0)) - delta
			if float(_boss_data["rain_t"]) <= 0.0:
				_boss_data["rain_t"] = 4.0
				_popup(_boss.position + Vector2(-60, -190), "BARREL RAIN!", Color(1, 0.45, 0.3), 30)
				for i in 5:
					_spawn_barrel_at(Vector2(200.0 + i * 220.0, float(bc.get("surface", 224.0)) - 23.0), -1.0 if i % 2 == 0 else 1.0, 130.0)

func _boss_forklift(delta: float) -> void:
	## Forklift Mole: charges across the arena; only the wall crash
	## (stunned, stars out) opens him up to the hammer.
	var bc := _bc()
	var surface := float(bc.get("surface", 224.0))
	if bool(_boss_data.get("stunned", false)):
		_boss_data["stun_t"] = float(_boss_data.get("stun_t", 0.0)) - delta
		_boss.offset.y = sin(_t * 30.0) * 1.5
		if float(_boss_data["stun_t"]) <= 0.0:
			_boss_data["stunned"] = false
			_boss.offset.y = 0.0
			_boss_data["state"] = "rev"
			_boss_data["t"] = 0.0
		return
	var state := String(_boss_data.get("state", "rev"))
	_boss_data["t"] = float(_boss_data.get("t", 0.0)) + delta
	match state:
		"rev":  # telegraph: engine revs, dust, then he charges
			_boss.offset.x = 5.0 * sin(_t * 30.0)
			if float(_boss_data["t"]) >= 0.7:
				_boss.offset.x = 0.0
				_boss_data["state"] = "charge"
				_boss_data["t"] = 0.0
				_boss_data["dir"] = 1.0 if (player != null and player.position.x > _boss.position.x) else -1.0
				Game.play_sfx(self, "sfx_blip", -6.0)
		"charge":
			var dir := float(_boss_data.get("dir", -1.0))
			_boss.flip_h = dir > 0.0
			_boss.position.x += dir * 335.0 * delta
			if _boss.position.x <= float(bc.get("x0", 120.0)) or _boss.position.x >= float(bc.get("x1", 1160.0)):
				_boss.position.x = clampf(_boss.position.x, float(bc.get("x0", 120.0)), float(bc.get("x1", 1160.0)))
				_boss_data["stunned"] = true
				_boss_data["stun_t"] = 2.4
				_shake = maxf(_shake, 0.3)
				Game.play_sfx(self, "sfx_thump", -3.0)
				_popup(_boss.position + Vector2(-40, -110), "STUNNED! HIT HIM!", Color(1, 0.9, 0.4), 26)
				_burst(_boss.position)

# ---------------- flow ----------------

var _clear_delay: float = -1.0

func _process(delta: float) -> void:
	_t += delta
	SupplyDrop.check_triggers(self, _supply_state, float(_c.get("supply_mid_y", 402.0)), float(_c.get("supply_boss_y", 314.0)))
	_update_player_shadow()
	if _cage != null and not _freed:
		_cage.rotation = sin(_t * 1.3) * 0.04
	if hearts == 1 and _hearts_box:
		var hp := 1.0 + 0.13 * sin(_t * 6.5)
		_hearts_box.scale = Vector2(hp, hp)
	elif _hearts_box:
		_hearts_box.scale = Vector2.ONE
	if _shake > 0.0:
		_shake -= delta
		_world.position = Vector2(randf_range(-6, 6), randf_range(-5, 5)) * (_shake / 0.25)
	else:
		_world.position = Vector2.ZERO
	if _clear_delay > 0.0:
		_clear_delay -= delta
		if _clear_delay <= 0.0:
			_show_clear_overlay()
	if Input.is_action_just_pressed("pause_game") and not _finished:
		_toggle_pause()

func _toggle_pause() -> void:
	get_tree().paused = not get_tree().paused
	if get_tree().paused:
		_show_overlay("PAUSED", "Press Esc to resume", false)
	elif _overlay:
		_overlay.queue_free()
		_overlay = null

func _show_overlay(title: String, body: String, any_key: bool) -> void:
	if _overlay:
		_overlay.queue_free()
	_overlay = CanvasLayer.new()
	add_child(_overlay)
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.02, 0.12, 0.72)
	dim.size = Vector2(1280, 720)
	_overlay.add_child(dim)
	var t := Game.display_label(title, 72, Color(1, 0.8, 0.2))
	t.position = Vector2(330, 250)
	t.size = Vector2(620, 90)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overlay.add_child(t)
	var b := Game.chunky_label(body, 28, Color(1, 1, 1))
	b.position = Vector2(190, 370)
	b.size = Vector2(900, 120)
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_overlay.add_child(b)
	if title == "PAUSED":
		var mb := Game.make_music_button()
		mb.position = Vector2(613, 486)
		_overlay.add_child(mb)
	_overlay.set_meta("any_key", any_key)

func _stage_clear() -> void:
	if _finished:
		return
	_finished = true
	Game.submit_score(score + bananas * 10)
	Game.run_score = score + bananas * 10
	Game.play_sfx(self, "sfx_clear")
	if barrel_timer != null:
		barrel_timer.stop()
	_clear_delay = 2.8 if _boss_kind == "boba" else 1.4

func _show_clear_overlay() -> void:
	if _boss_kind == "boba":
		_show_overlay("MADHU IS FREE!", "King Boba is beaten at last!\nFinal score %06d\n\nPress any key" % (score + bananas * 10), true)
	else:
		_show_overlay("STAGE CLEAR!", "\"%s is beaten!\" The chase goes on...\nNext: Stage %d\n\nPress any key" % [String(_c.get("boss_name", "BOSS")), int(_c.get("num", 0)) + 1], true)

func _game_over() -> void:
	if _finished:
		return
	_finished = true
	Game.submit_score(score)
	Game.run_score = 0
	_show_overlay("GAME OVER", "Score %06d\nPress any key to try Stage %d again" % [score, int(_c.get("num", 0))], true)

func _unhandled_input(event: InputEvent) -> void:
	if not _finished:
		# v1.0.2: a left click throws the hammer too. Clicks on HUD
		# buttons are consumed by the GUI before they can reach this
		# handler, so the ♪ button never throws by accident.
		if event is InputEventMouseButton and event.pressed \
				and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			_throw_hammer()
		return
	var pressed: bool = (event is InputEventKey and event.pressed and not event.echo) \
		or (event is InputEventMouseButton and event.pressed) \
		or (event is InputEventJoypadButton and event.pressed)
	if pressed and _overlay and bool(_overlay.get_meta("any_key", false)):
		if hearts <= 0:
			get_tree().reload_current_scene()
		else:
			get_tree().change_scene_to_file(String(_c.get("next", "res://scenes/start_screen.tscn")))

# ---------------- draw helpers ----------------

class PlatformDrawer:
	extends Node2D
	var rect: Rect2
	var is_ground: bool = false
	var body_col: Color = Color(0.30, 0.16, 0.42)
	var ground_col: Color = Color(0.23, 0.13, 0.33)
	var top_col: Color = Color(1.0, 0.72, 0.25)
	func _draw() -> void:
		var body := body_col if not is_ground else ground_col
		draw_rect(rect, body)
		draw_rect(Rect2(rect.position, Vector2(rect.size.x, 7)), top_col)
		var x := rect.position.x + 6.0
		while x < rect.position.x + rect.size.x - 14.0:
			draw_line(Vector2(x, rect.position.y + 7), Vector2(x + 9, rect.position.y), Color(0.15, 0.08, 0.2), 3.0)
			x += 22.0
		draw_line(Vector2(rect.position.x + 2, rect.position.y + 10), Vector2(rect.position.x + rect.size.x - 2, rect.position.y + 10), Color(1.0, 0.85, 0.5, 0.45), 2.0)
		var rx := rect.position.x + 16.0
		while rx < rect.position.x + rect.size.x - 10.0:
			draw_circle(Vector2(rx, rect.position.y + rect.size.y - 6.0), 2.4, Color(0.55, 0.38, 0.62))
			draw_circle(Vector2(rx - 0.8, rect.position.y + rect.size.y - 6.8), 0.9, Color(0.85, 0.7, 0.9))
			rx += 46.0
		if not is_ground:
			for sx in [rect.position.x + 26.0, rect.position.x + rect.size.x - 26.0]:
				draw_line(Vector2(sx, rect.position.y + rect.size.y), Vector2(sx - 18, rect.position.y + rect.size.y + 42), Color(0.2, 0.11, 0.3), 7.0)

class LadderDrawer:
	extends Node2D
	var rect: Rect2
	func _draw() -> void:
		var rail := Color(0.85, 0.6, 0.25)
		draw_line(Vector2(rect.position.x + 5, rect.position.y - 4), Vector2(rect.position.x + 5, rect.position.y + rect.size.y + 30), rail, 5.0)
		draw_line(Vector2(rect.position.x + rect.size.x - 5, rect.position.y - 4), Vector2(rect.position.x + rect.size.x - 5, rect.position.y + rect.size.y + 30), rail, 5.0)
		var y := rect.position.y + 8.0
		while y < rect.position.y + rect.size.y + 24.0:
			draw_line(Vector2(rect.position.x + 5, y), Vector2(rect.position.x + rect.size.x - 5, y), Color(0.95, 0.75, 0.4), 4.0)
			y += 18.0

class ConveyorBelt:
	extends Node2D
	var rect: Rect2
	func _process(_delta: float) -> void:
		queue_redraw()
	func _draw() -> void:
		draw_rect(rect, Color(0.12, 0.09, 0.18))
		var off := fmod(Time.get_ticks_msec() / 12.0, 36.0)
		var x := rect.position.x - 36.0 + off
		while x < rect.position.x + rect.size.x:
			draw_line(Vector2(x, rect.position.y + rect.size.y - 3), Vector2(x + 18, rect.position.y + 3), Color(1.0, 0.75, 0.3), 4.0)
			x += 36.0

class GreasePatch:
	extends Node2D
	func _draw() -> void:
		var c := Color(0.16, 0.05, 0.22, 0.75)
		draw_circle(Vector2(-26, 0), 15, c)
		draw_circle(Vector2(0, 1), 20, c)
		draw_circle(Vector2(27, 0), 14, c)
		draw_circle(Vector2(-12, -3), 4, Color(0.5, 0.3, 0.7, 0.8))
		draw_circle(Vector2(10, -2), 3, Color(0.5, 0.3, 0.7, 0.8))

class PipeStub:
	extends Node2D
	## A fat pipe mouth on the top platform — the Python lives in these.
	func _draw() -> void:
		draw_rect(Rect2(-30, -6, 60, 16), Color(0.25, 0.35, 0.38))
		draw_rect(Rect2(-34, -14, 68, 10), Color(0.35, 0.48, 0.5))
		draw_rect(Rect2(-34, -14, 68, 10), Color(0.15, 0.2, 0.22), false, 2.0)
		paint_ellipse(Vector2(0, -13), 30, 6, Color(0.05, 0.08, 0.1))
	func paint_ellipse(center: Vector2, rx: float, ry: float, col: Color) -> void:
		var pts := PackedVector2Array()
		for i in 21:
			var a := TAU * float(i) / 20.0
			pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
		draw_colored_polygon(pts, col)
