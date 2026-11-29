extends Node2D
## Stage 2 v0.3.0: "The Conveyor Climb" (Ground Floor, part 2 of 3).
## Built on Stage 1's systems (same player sizes: Nugget 66 px sprite,
## 32x50 collision; Boba King +25% at 193.75 px) with a harder barrel
## rhythm (every 2.4 s at speed 110, Stage 1 was 2.8 s / 95), a NEW
## enemy — Sprocket the Squirrel, patrolling two upper platforms and
## dropping telegraphed bolts — and Wajo's pulley lift as a RIDEABLE
## moving platform between the right-low and right-high floors.
## 6 platforms, 5 ladders, 12 cheeseburgers, 2 hammers, 3 hearts.

const W := 1280.0
const PLATFORMS: Array[Rect2] = [
	Rect2(0, 664, 1280, 56),      # ground
	Rect2(520, 576, 720, 20),     # P1 right-low
	Rect2(40, 488, 700, 20),      # P2 left-mid
	Rect2(520, 400, 720, 20),     # P3 right-high
	Rect2(40, 312, 700, 20),      # P4 left-upper
	Rect2(40, 224, 1200, 20),     # TOP
]
const LADDERS: Array[Rect2] = [
	Rect2(1150, 576, 44, 88),     # ground -> P1
	Rect2(690, 488, 44, 88),      # P1 -> P2
	Rect2(540, 400, 44, 88),      # P2 -> P3
	Rect2(690, 312, 44, 88),      # P3 -> P4
	Rect2(100, 224, 44, 88),      # P4 -> TOP
]
const SPEED := 260.0
const JUMP_VEL := -540.0
const GRAV := 1400.0
const BARREL_SPEED := 110.0
const HAMMER_FLY_SPEED := 660.0  # v1.0.2: thrown-hammer flight speed (px/s)
const HAMMER_FLY_RANGE := 320.0  # v1.0.2: the throw flies this far, then returns
const CLEAR_X := 1085.0
# v0.8.0: conveyor belts carry Nugget. Each entry [x0, x1, feet_y,
# speed]: the belt strips drawn in _build_platforms rest on these
# platform tops, and the cargo riding them moves at these speeds
# (ground crates +55, upper bananas +42), so a standing Nugget is
# carried right at the cargo's own speed.
const BELTS: Array = [
	[680.0, 1240.0, 664.0, 55.0],   # ground belt (on the ground top)
	[520.0, 1240.0, 400.0, 42.0],   # upper belt (on P3)
]

var player: CharacterBody2D
var _hero_sprite: Sprite2D
var _walk_frames: Array[Texture2D] = []
var _idle_tex: Texture2D
var _jump_rise_tex: Texture2D  # v0.7.0: real jump-rise pose
var _jump_fall_tex: Texture2D  # v0.7.0: real jump-fall pose
var _walk_phase: float = 0.0
var _climb_phase: float = 0.0  # v0.6.1: advances only while actually moving on a ladder
var _player_shadow: Sprite2D
var _boba_shadow: Sprite2D
var _cage_shadow: Sprite2D
var _lift_shadow: Sprite2D
var _boba: Sprite2D
var _cage: Sprite2D
var _world: Node2D
var _bg: Sprite2D
var _gears: Array[Dictionary] = []
var _clouds: Array[Dictionary] = []
var _workers: Array[Dictionary] = []
var _cargo: Array[Dictionary] = []
var _hearts_box: HBoxContainer
var _score_label: Label
var _banana_label: Label
var _hammer_label: Label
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
var _climb_ladder: Rect2  # v0.5.1: the ladder being climbed (sticky)
var _has_climb_ladder: bool = false
var _finished: bool = false
var _shake: float = 0.0
var _t: float = 0.0
var _barrels: Array[Dictionary] = []
var _pickups: Array[Dictionary] = []
var _hammer_pickups: Array[Dictionary] = []
var _sprockets: Array[Dictionary] = []
var _bolts: Array[Dictionary] = []
var lift: AnimatableBody2D
var barrel_timer: Timer
var _lift_dir: float = 1.0
var _lift_pause: float = 0.0
const LIFT_X := 800.0
const LIFT_TOP_Y := 400.0
const LIFT_BOTTOM_Y := 576.0
const LIFT_SPEED := 60.0
var _conveyor_phase: float = 0.0
var _supply_state: Dictionary = {}  # v1.0.0: Wajo supply-drop triggers
var _supply_drops: Array = []  # v1.0.0: live SupplyDrop nodes

func _ready() -> void:
	_world = Node2D.new()
	_world.name = "World"
	add_child(_world)
	_build_background()
	_build_platforms()
	_build_ladders()
	_build_props()
	_build_player()
	_build_boba()
	_build_pickups()
	_build_sprockets()
	_build_lift()
	_build_hud()
	StageKit.add_intro_card(self, 2, "Conveyor Floor", "SPROCKET THE SQUIRREL")
	# v0.3.0: the run score carries over from Stage 1 (Game.run_score)
	score = Game.run_score
	_score_label.text = "SCORE %06d" % score
	_build_foreground()
	_monee_cameo()
	barrel_timer = Timer.new()
	barrel_timer.name = "BarrelTimer"
	barrel_timer.wait_time = BASE_BARREL_INTERVAL
	barrel_timer.autostart = true
	barrel_timer.timeout.connect(spawn_barrel)
	add_child(barrel_timer)
	Game.play_music(self, "music_main", -10.0)
	# v0.5.0: warm sunset colour grade over the world (HUD and overlays
	# live on CanvasLayers and stay ungraded)
	var _grade := ColorRect.new()
	_grade.color = Color(1.0, 0.60, 0.22, 0.07)
	_grade.size = Vector2(1280, 720)
	_grade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_grade)
	Game.play_sfx(self, "sfx_roar", -2.0)
	_popup(Vector2(880, 170), "ROAR!", Color(1, 0.45, 0.3), 40)

# ---------------- construction ----------------

func _add_gear(path: String, pos: Vector2, size: float, speed: float) -> void:
	var g := Sprite2D.new()
	g.texture = load(path)
	g.scale = Vector2.ONE * (size / g.texture.get_height())
	g.position = pos
	_world.add_child(g)
	_gears.append({"node": g, "speed": speed})

func _particles(pos: Vector2, amount: int, color: Color, vel_min: float, vel_max: float, scale_min: float, scale_max: float, lifetime: float, spread: float = 14.0) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.amount = amount
	p.lifetime = lifetime
	p.position = pos
	p.direction = Vector2(0, -1)
	p.spread = spread
	p.initial_velocity_min = vel_min
	p.initial_velocity_max = vel_max
	p.scale_amount_min = scale_min
	p.scale_amount_max = scale_max
	p.color = color
	_world.add_child(p)
	return p

func _build_background() -> void:
	_bg = Sprite2D.new()
	# v0.8.0: stages use the softly blurred backdrop copy (playtest note: the
	# graphics were too sharp); story/hint keep the original file
	_bg.texture = load("res://assets/backgrounds/factory_bg_soft.png")
	_bg.centered = false
	_bg.modulate = Color(0.92, 0.9, 1.0)
	_world.add_child(_bg)
	# v0.5.0: far skyline silhouette layer drifting slower than the clouds
	var _sky := ParallaxSkyline.new()
	_world.add_child(_sky)
	# drifting clouds outside the windows
	for i in 3:
		var c := CloudDrawer.new()
		c.scale = Vector2(1.8, 0.8)
		c.position = Vector2(180.0 + i * 420.0, 52.0 + i * 26.0)
		_world.add_child(c)
		_clouds.append({"node": c, "speed": 7.0 + i * 3.5})
	# gears at different speeds + a spinning valve wheel on the ground pipe
	_add_gear("res://assets/icons/gear_teal.png", Vector2(625, 108), 165, 0.30)
	_add_gear("res://assets/icons/golden_gear.png", Vector2(420, 82), 84, -0.55)
	_add_gear("res://assets/icons/gear_teal.png", Vector2(1010, 140), 110, -0.42)
	_add_gear("res://assets/icons/toy_cog.png", Vector2(770, 614), 56, 1.5)  # valve wheel
	# swaying hanging lamps and chains
	for i in 3:
		var lamp := SwingProp.new()
		lamp.kind = 0
		lamp.length = 58.0
		lamp.phase = i * 1.7
		lamp.position = Vector2(210.0 + i * 420.0, 6)
		_world.add_child(lamp)
	for i in 2:
		var chain := SwingProp.new()
		chain.kind = 1
		chain.length = 96.0
		chain.phase = 0.8 + i * 2.3
		chain.position = Vector2(360.0 + i * 560.0, 6)
		_world.add_child(chain)
	# background worker silhouettes strolling behind the platforms
	for cfg in [[90.0, 690.0, 486.0, 26.0], [560.0, 1080.0, 398.0, 19.0]]:
		var wk := WorkerFigure.new()
		wk.position = Vector2(cfg[0], cfg[2])
		_world.add_child(wk)
		_workers.append({"node": wk, "x0": cfg[0], "x1": cfg[1], "speed": cfg[3], "dir": 1.0, "y": cfg[2]})
	# background pulley lift carrying a crate up and down (far right, behind all)
	var lift := LiftProp.new()
	lift.position = Vector2(1216, 0)
	_world.add_child(lift)
	# rotating warning light on the top platform's right post
	var warn := WarningLight.new()
	warn.position = Vector2(1236, 202)
	_world.add_child(warn)
	# steam vents (4), welding sparks, dust motes in the light
	_particles(Vector2(300, 640), 16, Color(1, 1, 1, 0.35), 34, 60, 3, 6, 1.6)
	_particles(Vector2(980, 640), 16, Color(1, 1, 1, 0.35), 34, 60, 3, 6, 1.6)
	_particles(Vector2(96, 452), 10, Color(1, 1, 1, 0.28), 26, 46, 2, 4, 1.3)
	_particles(Vector2(1150, 352), 10, Color(1, 1, 1, 0.28), 26, 46, 2, 4, 1.3)
	var sparks := _particles(Vector2(438, 356), 12, Color(1, 0.72, 0.3, 0.9), 20, 55, 1, 2, 0.45, 70.0)
	sparks.gravity = Vector2(0, 300)
	var dust := _particles(Vector2(640, 200), 30, Color(1, 0.9, 0.55, 0.16), 5, 13, 0.3, 0.6, 5.0, 40.0)
	dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	dust.emission_rect_extents = Vector2(600, 170)

func _build_platforms() -> void:
	for i in PLATFORMS.size():
		var r := PLATFORMS[i]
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
		_world.add_child(drawer)
	# animated conveyor belts: ground (right) and along L3
	var belt := ConveyorBelt.new()
	belt.rect = Rect2(680, 664, 560, 16)
	_world.add_child(belt)
	var belt2 := ConveyorBelt.new()
	belt2.rect = Rect2(520, 388, 720, 12)
	_world.add_child(belt2)
	# cargo riding the belts: crates and banana bunches
	for i in 3:
		var crate := ColorRect.new()
		crate.color = Color(0.62, 0.38, 0.16)
		crate.size = Vector2(30, 24)
		crate.position = Vector2(720.0 + i * 190.0, 640)
		_world.add_child(crate)
		_cargo.append({"node": crate, "x0": 684.0, "x1": 1210.0, "speed": 55.0, "y": 640.0})
	for i in 2:
		var bn := Sprite2D.new()
		bn.texture = load("res://assets/icons/banana.png")
		bn.scale = Vector2.ONE * (26.0 / bn.texture.get_height())
		bn.position = Vector2(600.0 + i * 330.0, 374)
		_world.add_child(bn)
		_cargo.append({"node": bn, "x0": 540.0, "x1": 1216.0, "speed": 42.0, "y": 374.0})

func _build_ladders() -> void:
	for r in LADDERS:
		var d := LadderDrawer.new()
		d.rect = r
		_world.add_child(d)

func _build_props() -> void:
	for pos in [Vector2(240, 632), Vector2(820, 544), Vector2(300, 456)]:
		var crate := ColorRect.new()
		crate.color = Color(0.62, 0.38, 0.16)
		crate.position = pos
		crate.size = Vector2(46, 32)
		_world.add_child(crate)

func _build_foreground() -> void:
	var fg := PipeLayer.new()
	fg.name = "ForegroundPipes"
	add_child(fg)

func _monee_cameo() -> void:
	var m := Sprite2D.new()
	m.name = "Monee"
	m.texture = load("res://assets/sprites/monee.png")
	m.scale = Vector2.ONE * (96.8 / m.texture.get_height())  # v0.5.1: Monee +10% (88 x 1.10)
	m.position = Vector2(272, 613.6)  # feet stay at y 662
	_world.add_child(m)
	_popup(Vector2(238, 520), "EEK!", Color(0.85, 0.9, 1.0), 26)
	var tw := create_tween()
	tw.tween_interval(1.1)
	tw.tween_property(m, "position:x", 120.0, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(m, "modulate:a", 0.0, 0.7)
	tw.tween_callback(m.queue_free)

func _build_player() -> void:
	player = CharacterBody2D.new()
	player.name = "Player"
	player.collision_layer = 1
	player.collision_mask = 2
	player.position = Vector2(110, 620)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	# v0.2.2: v0.2.0 player size restored (collision 32x50, sprite target
	# height 66, same feet point) — the v0.2.1 +15% was reverted.
	rect.size = Vector2(34.24, 53.5)  # v0.5.0: +7% (32x50 x 1.07)
	shape.shape = rect
	shape.position = Vector2(0, -26.75)  # v0.5.0: -25 x 1.07
	player.add_child(shape)
	_hero_sprite = Sprite2D.new()
	_hero_sprite.texture = load("res://assets/sprites/nugget_idle.png")  # v0.5.1: standing idle pose, both feet flat (was nugget.png, a mid-run pose)
	_hero_sprite.scale = Vector2.ONE * (70.62 / _hero_sprite.texture.get_height())  # v0.5.0: +7% (66 x 1.07)
	_hero_sprite.position = Vector2(0, -36.38)  # v0.5.0: -34 x 1.07, feet planted as before
	player.add_child(_hero_sprite)
	# v0.5.0: walk-cycle frames (5) + idle texture for the run animation
	_idle_tex = _hero_sprite.texture
	for i in 5:
		_walk_frames.append(load("res://assets/sprites/nugget_walk_%d.png" % i) as Texture2D)
	# v0.7.0: real jump poses — the airborne picture is no longer the
	# standing pose sliding up (playtest note: "the jump is unconvincing")
	_jump_rise_tex = load("res://assets/sprites/nugget_jump_rise.png") as Texture2D
	_jump_fall_tex = load("res://assets/sprites/nugget_jump_fall.png") as Texture2D
	# v0.5.0: soft drop shadow grounding Nugget on his platform
	_player_shadow = _make_shadow(48.0)
	_world.add_child(_player_shadow)
	# v0.3.0: snap keeps Nugget glued to Wajo's lift as it descends
	player.floor_snap_length = 12.0
	_world.add_child(player)

func _build_boba() -> void:
	_boba = Sprite2D.new()
	_boba.name = "Boba"
	_boba.texture = load("res://assets/sprites/boba_stand.png")
	_boba_top_y = PLATFORMS[5].position.y
	_boba_stand_tex = _boba.texture
	for i in 4:
		_boba_run_tex.append(load("res://assets/sprites/boba_run_%d.png" % i) as Texture2D)
	for i in 4:
		_boba_beat_tex.append(load("res://assets/sprites/boba_beat_%d.png" % i) as Texture2D)
	# v0.6.2: every Boba texture shares one normalised canvas and one
	# foot baseline (tools/make_assets.py:boba_normalize), so ONE scale
	# (stand body = 193.75 px, the v0.2.2 +25% size) and ONE y planting
	# serve every frame he will ever show. Neither is written again.
	_boba_measure()
	_boba.scale = Vector2.ONE * _boba_k
	_boba.position = Vector2(1005, _boba_top_y - (float(_boba_foot_row + 1) - _boba.texture.get_height() * 0.5) * _boba_k)
	# v0.8.0 feet audit: the old Boba shadow was an 87 px-tall ellipse
	# centred below the surface — a diffuse halo with no contact
	# patch under the feet, which helped him read as floating. He now
	# gets a FLAT shadow hugging the platform top (same for the cage).
	_boba_shadow = _make_shadow(175.0)
	_boba_shadow.scale = Vector2(190.0 / 128.0, 30.0 / 64.0)
	_boba_shadow.position = Vector2(1005, PLATFORMS[5].position.y + 3.0)
	_world.add_child(_boba_shadow)
	_world.add_child(_boba)
	_cage = Sprite2D.new()
	_cage.name = "MadhuCage"
	_cage.texture = load("res://assets/sprites/madhu_cage.png")
	_cage.scale = Vector2.ONE * (118.0 / _cage.texture.get_height())
	_cage.position = Vector2(1186, PLATFORMS[5].position.y - 58)
	_cage_shadow = _make_shadow(105.0)
	_cage_shadow.scale = Vector2(115.0 / 128.0, 22.0 / 64.0)
	_cage_shadow.position = Vector2(1186, PLATFORMS[5].position.y + 3.0)
	_world.add_child(_cage_shadow)
	_world.add_child(_cage)
	# v0.8.0: the new stand pose holds Madhu's cage in Boba's fist (in
	# the art), so the scene cage starts hidden — _update_boba keeps
	# exactly one cage visible from here on.
	_cage.visible = false
	_cage_shadow.visible = false

func _build_pickups() -> void:
	var spots: Array[Vector2] = [
		Vector2(200, 630), Vector2(340, 630), Vector2(700, 542), Vector2(900, 542),
		Vector2(200, 454), Vector2(420, 454), Vector2(760, 366), Vector2(1000, 366),
		Vector2(240, 278), Vector2(480, 278), Vector2(320, 190), Vector2(640, 190),
	]
	for pos in spots:
		var sp := Sprite2D.new()
		sp.texture = load("res://assets/icons/burger.png")  # v0.7.0: cheeseburger pickup (was banana)
		sp.scale = Vector2.ONE * (30.0 / sp.texture.get_height())
		sp.position = pos
		_world.add_child(sp)
		_pickups.append({"node": sp, "taken": false, "base_y": pos.y})
	for hpos in [Vector2(620, 454), Vector2(360, 278)]:
		var h := Sprite2D.new()
		h.texture = load("res://assets/icons/hammer.png")
		h.scale = Vector2.ONE * (44.0 / h.texture.get_height())
		h.position = hpos
		_world.add_child(h)
		_hammer_pickups.append({"node": h, "taken": false, "base_y": hpos.y})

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
	bicon.texture = load("res://assets/icons/burger.png")  # v0.7.0: burger counter icon
	bicon.custom_minimum_size = Vector2(34, 34)
	bicon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bicon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	brow.add_child(bicon)
	_banana_label = Game.chunky_label("x 0", 28, Color(1, 1, 1))
	brow.add_child(_banana_label)
	var stage := Game.chunky_label("STAGE 2", 30, Color(0.5, 0.95, 1.0))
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

# ---------------- gameplay ----------------

# ---------------- v0.5.0 polish: drop shadows + hero walk animation ----------------

func _make_shadow(width: float) -> Sprite2D:
	var sh := Sprite2D.new()
	sh.texture = load("res://assets/icons/shadow.png")
	sh.scale = Vector2.ONE * (width / 128.0)
	sh.modulate = Color(0, 0, 0, 0.40)
	return sh

func _belt_speed_at(feet: Vector2) -> float:
	## v0.8.0: the carry speed of the belt under Nugget's feet (his
	## origin is his feet point), 0 when he is not standing on a belt.
	for b in BELTS:
		if feet.x >= float(b[0]) and feet.x <= float(b[1]) \
				and absf(feet.y - float(b[2])) < 2.0:
			return float(b[3])
	return 0.0

func _support_y(x: float, feet_y: float) -> float:
	var best := -1.0
	for r in PLATFORMS:
		if x >= r.position.x - 2.0 and x <= r.position.x + r.size.x + 2.0:
			if r.position.y >= feet_y - 6.0 and (best < 0.0 or r.position.y < best):
				best = r.position.y
	return best

func _update_player_shadow() -> void:
	if _player_shadow == null or player == null:
		return
	var sy := _support_y(player.position.x, player.position.y)
	# v0.5.0: while riding Wajo's lift, the lift top is Nugget's support
	if lift != null and absf(player.position.x - LIFT_X) < 58.0 and absf(player.position.y - lift.position.y) < 8.0:
		sy = lift.position.y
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
	## v1.0.0 (the formerly stopped v0.8.1 item): on Wajo's lift or a
	## moving belt with NO directional input, Nugget stands straight
	## (idle pose) while the ride carries him — the walk cycle is for
	## walking. Any input brings the walk cycle straight back.
	if player == null or not player.is_on_floor():
		return false
	if Input.get_axis("move_left", "move_right") != 0.0:
		return false
	if _belt_speed_at(player.position) != 0.0:
		return true
	return lift != null and absf(player.position.x - LIFT_X) < 58.0 \
		and absf(player.position.y - lift.position.y) < 8.0

func _update_hero_anim(delta: float, v: Vector2) -> void:
	if _walk_frames.is_empty() or _idle_tex == null:
		return
	var tex: Texture2D = _idle_tex
	if _climbing:
		# v0.6.1: the climb cycle advances only while Nugget actually
		# moves vertically — hanging still freezes on the current frame
		if absf(v.y) > 1.0:
			_climb_phase += delta * absf(v.y) / 170.0 / 0.18
		tex = _walk_frames[1 + (int(_climb_phase) % 2) * 2]
	elif not player.is_on_floor():
		# v0.7.0: rising vs falling pose by vertical speed
		if _jump_rise_tex != null and _jump_fall_tex != null:
			tex = _jump_rise_tex if v.y < 0.0 else _jump_fall_tex
	elif absf(v.x) > 20.0 and not _ride_still():
		_walk_phase += absf(v.x) * delta / 40.0
		tex = _walk_frames[int(_walk_phase) % _walk_frames.size()]
	if tex != _hero_sprite.texture:
		_hero_sprite.texture = tex
		var s := 70.62 / float(tex.get_height())
		_hero_sprite.scale = Vector2(s, s)


# ---------------- Boba King behaviour (v0.6.0; v0.6.2 art fix) ----------------
## State machine, identical in all 3 stages (only the constants differ):
## - idle: stand -> chest-beat -> pace ~85 px left on the
##   run cycle and back, repeat. While Nugget is below the upper floors.
## - aggro: Nugget's feet reach the second-from-top platform (feet y <=
##   AGGRO_Y). One roar + hard chest-beat + shake on every trigger, then
##   barrels at BASE_BARREL_INTERVAL x 0.55, THROWN toward Nugget's side.
##   Retreat below the zone for > 3 s and Boba calms back to idle.
## - escape: on stage clear Boba grabs Madhu's cage and RUNS right off
##   screen on the run cycle (replaces the old float-up tween); the
##   clear overlay follows ~1.5 s later via _overlay_delay.
## The chest-beat is REAL POSE ART (BOBA_BEAT_PROCEDURAL = false):
## four single-pose generations (raised / pound R / pound L / roar,
## assets/sprites/boba_beat_0..3.png) sequenced by _boba_beat_pose,
## plus sfx_thump on each pound. The run cycle is sheet art
## (assets/sprites/boba_run_0..3.png, extracted by
## tools/make_assets.py:boba_run_frames). v0.6.2: ALL stage Boba
## textures are normalised onto ONE canvas with ONE foot baseline by
## tools/make_assets.py:boba_normalize, and the code below sets Boba's
## scale ONCE and afterwards only ever swaps textures — no scale, bob
## or lift term remains, so he cannot pulse or float any more.
const BOBA_BEAT_PROCEDURAL := false
const BASE_BARREL_INTERVAL := 2.4
const AGGRO_Y := 314.0
const AGGRO_INTERVAL_FACTOR := 0.55
const BOBA_HOME_X := 1005.0
const BOBA_STAND_H := 193.75
const BOBA_ESCAPE_SPEED := 340.0

var _boba_state: String = "idle"  # idle | aggro | escape | gone
var _boba_sub: String = "stand"  # idle sub-state: stand | beat | pace
var _boba_sub_t: float = 0.0
var _boba_sub_dur: float = 2.2
var _boba_top_y: float = 240.0
var _boba_stand_tex: Texture2D
var _boba_run_tex: Array[Texture2D] = []
var _boba_beat_tex: Array[Texture2D] = []  # v0.6.2: real pose art (raised / pound R / pound L / roar)
var _boba_anim_t: float = 0.0
var _boba_calm_t: float = 0.0
var _boba_beat_t: float = -1.0  # >= 0 while a chest-beat is playing
var _boba_pounds: int = 0
var _boba_k: float = 1.0  # v0.6.2: the ONE scale, measured at build from the stand frame
var _boba_foot_row: int = 0  # v0.6.2: shared foot baseline row of the normalised canvas
var _boba_body_dy: float = 0.0  # v0.6.2: canvas centre -> body centre offset (cage haul height)
var _boba_pace_dir: float = -1.0
var _overlay_delay: float = -1.0
var _dust_t: float = 0.0


# ---------------- v0.6.2: one canvas, one scale, planted feet ----
## Playtest verdict on v0.6.1: Boba STILL was not on the ground and
## his size shrank and expanded in the animation. The v0.6.1 anchor
## re-planted his feet from code math after every change, but the
## changes themselves — the procedural beat's scale swell/squash, the
## stand 193.75 vs run 172 per-frame display heights, the breathing
## and tremble scale terms — kept resizing the drawn gorilla, and the
## frames' own foot lines never agreed. v0.6.2 removes the cause:
## tools/make_assets.py normalises every stage Boba texture onto one
## canvas with one foot baseline, the chest-beat is real pose art, and
## this code sets Boba's scale ONCE (in _build_boba) and afterwards
## only ever swaps textures. His y is written once at build and never
## animated; there is no scale, bob or lift term left in his motion.
func _boba_row_solid(img: Image, w: int, y: int) -> bool:
	var solid := 0
	var x := 0
	while x < w:
		if img.get_pixel(x, y).a > 0.45:
			solid += 1
			if solid >= 8:
				return true
		x += 3
	return false

func _boba_foot_row_scan(img: Image, w: int, h: int) -> int:
	# THE foot baseline: lowest row holding any opaque pixel. Every
	# normalised Boba frame returns the same row here by construction
	# (tools/make_assets.py:boba_normalize) — that is what lets one
	# planting serve every frame he shows.
	var yy := h - 1
	while yy >= 0:
		var x := 0
		while x < w:
			if img.get_pixel(x, yy).a > 0.04:
				return yy
			x += 1
		yy -= 1
	return -1

func _boba_measure() -> void:
	## Measure the stand frame once: the shared foot baseline row
	## (lowest solid row) and the ONE scale that makes the stand body
	## BOBA_STAND_H px tall. Every Boba texture shares the canvas and
	## the foot row, so both numbers hold for every frame.
	var img := _boba_stand_tex.get_image()
	if img == null or img.is_empty():
		return
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var w := img.get_width()
	var h := img.get_height()
	var top := -1
	var y := 0
	while y < h and top < 0:
		if _boba_row_solid(img, w, y):
			top = y
		y += 1
	var bottom := _boba_foot_row_scan(img, w, h)
	if top < 0 or bottom < 0:
		return
	_boba_foot_row = bottom
	_boba_k = BOBA_STAND_H / float(bottom - top + 1)
	_boba_body_dy = (float(top + bottom) * 0.5 - float(h) * 0.5) * _boba_k

func _boba_feet_y() -> float:
	## World y of Boba's feet (the shared foot baseline) right now —
	## the tests compare this against the platform surface.
	if _boba == null or _boba.texture == null:
		return -1.0
	return _boba.position.y + (float(_boba_foot_row + 1) - _boba.texture.get_height() * 0.5) * _boba.scale.y

func _boba_set_frame(tex: Texture2D) -> void:
	## v0.6.2: a frame swap is ALL that ever happens — same canvas,
	## same foot baseline, constant scale, y never touched.
	if _boba.texture != tex:
		_boba.texture = tex

func _boba_start_beat() -> void:
	_boba_beat_t = 0.0
	_boba_pounds = 0
	_boba.offset = Vector2.ZERO

func _boba_beat_pose(phase: float) -> void:
	# v0.6.2: real pose frames, NO scaling — raised (beat 0) -> right
	# pound (beat 1) -> left pound (beat 2) -> roar (beat 3) -> settle
	# back on the stand frame; sfx_thump lands on each pound's entry.
	var pounds := (1 if phase >= 0.16 else 0) + (1 if phase >= 0.40 else 0)
	if phase < 0.16:
		_boba_set_frame(_boba_beat_tex[0])
	elif phase < 0.40:
		_boba_set_frame(_boba_beat_tex[1])
	elif phase < 0.62:
		_boba_set_frame(_boba_beat_tex[2])
	elif phase < 0.88:
		_boba_set_frame(_boba_beat_tex[3])
	else:
		_boba_set_frame(_boba_stand_tex)
	if pounds > _boba_pounds:
		_boba_pounds = pounds
		Game.play_sfx(self, "sfx_thump", -7.0)
		_shake = maxf(_shake, 0.06)

func _boba_aggro_on() -> void:
	_boba_state = "aggro"
	_boba_calm_t = 0.0
	_boba_start_beat()
	Game.play_sfx(self, "sfx_roar", -2.0)
	_popup(_boba.position + Vector2(-70, -160), "ROAR!", Color(1, 0.45, 0.3), 40)
	_shake = maxf(_shake, 0.3)
	barrel_timer.wait_time = BASE_BARREL_INTERVAL * AGGRO_INTERVAL_FACTOR
	barrel_timer.start()

func _boba_aggro_off() -> void:
	_boba_state = "idle"
	_boba_sub = "stand"
	_boba_sub_t = 0.0
	_boba_sub_dur = 1.6
	_boba_calm_t = 0.0
	_boba_beat_t = -1.0
	_boba.rotation = 0.0
	_boba.offset = Vector2.ZERO
	barrel_timer.wait_time = BASE_BARREL_INTERVAL
	barrel_timer.start()

func _boba_start_escape() -> void:
	_boba_state = "escape"
	_boba_anim_t = 0.0
	_boba.offset = Vector2.ZERO
	_boba_rotation_reset()
	if barrel_timer != null:
		barrel_timer.stop()

func _boba_rotation_reset() -> void:
	_boba.rotation = 0.0

func _dust(pos: Vector2) -> void:
	var p := CPUParticles2D.new()
	p.amount = 7
	p.one_shot = true
	p.explosiveness = 0.9
	p.lifetime = 0.45
	p.position = pos
	p.direction = Vector2(-1, -0.4)
	p.spread = 40.0
	p.initial_velocity_min = 25.0
	p.initial_velocity_max = 60.0
	p.scale_amount_min = 2.5
	p.scale_amount_max = 5.0
	p.color = Color(0.75, 0.62, 0.5, 0.5)
	_world.add_child(p)
	p.emitting = true
	var tw := create_tween()
	tw.tween_interval(0.6)
	tw.tween_callback(p.queue_free)

func _update_boba(delta: float) -> void:
	if _boba == null:
		return
	if _overlay_delay > 0.0:
		_overlay_delay -= delta
		if _overlay_delay <= 0.0:
			_show_clear_overlay()
	if _boba_state == "escape":
		_boba_anim_t += delta
		var rframe := _boba_run_tex[int(_boba_anim_t / 0.11) % _boba_run_tex.size()]
		_boba.flip_h = false
		_boba_set_frame(rframe)
		_boba.position.x += BOBA_ESCAPE_SPEED * delta
		# v0.6.2: run frames share the canvas and foot baseline — nothing to plant
		# the grabbed cage is hauled along at his right hand
		_cage.position = _cage.position.lerp(_boba.position + Vector2(112, 34) + Vector2(0, _boba_body_dy), 0.35)
		_cage.rotation = 0.0
		_dust_t -= delta
		if _dust_t <= 0.0:
			_dust_t = 0.13
			_dust(Vector2(_boba.position.x - 40, _boba_top_y - 4))
		if _boba.position.x > 1450.0:
			_boba_state = "gone"
			_boba.visible = false
			_cage.visible = false
			_boba_shadow.visible = false
			_cage_shadow.visible = false
	elif _boba_state != "gone" and not _finished:
		var in_zone := player != null and player.position.y <= AGGRO_Y
		if _boba_state == "idle" and in_zone:
			_boba_aggro_on()
		if _boba_state == "aggro":
			if in_zone:
				_boba_calm_t = 0.0
			else:
				_boba_calm_t += delta
				if _boba_calm_t > 3.0:
					_boba_aggro_off()
		if _boba_state == "aggro":
			# planted, facing Nugget, trembling with rage between beats
			_boba.flip_h = player != null and player.position.x > _boba.position.x
			if _boba_beat_t >= 0.0:
				_boba_beat_t += delta
				if _boba_beat_t >= 1.2:
					_boba_beat_t = -1.0
					_boba.rotation = 0.0
					_boba_set_frame(_boba_stand_tex)
				else:
					_boba_beat_pose(_boba_beat_t / 1.2)
			else:
				_boba_set_frame(_boba_stand_tex)
				# v0.6.2: the rage tremble is a horizontal-only shake of
				# the drawing offset — scale and y are never touched
				_boba.offset.x = 9.0 * sin(_t * 9.0)
		elif _boba_state == "idle":
			_update_boba_idle(delta)
	if _boba_state != "gone":
		_boba_shadow.position.x = _boba.position.x
		if _boba_state == "escape":
			_cage_shadow.position.x = _cage.position.x
	if _boba_state != "escape" and _boba_state != "gone":
		_cage.rotation = sin(_t * 1.3) * 0.04
	# v0.8.0: exactly ONE cage is ever visible. The stand pose holds
	# Madhu's cage in Boba's fist (in the art), so while that frame is
	# on screen the scene cage hides; on any other frame (chest-beat,
	# pace, aggro beat, escape run) he has set it down / grabbed it —
	# the scene cage shows, resting at his side or hauled in escape.
	if _boba_state != "gone" and _cage != null:
		var held := _boba.texture == _boba_stand_tex
		_cage.visible = not held
		_cage_shadow.visible = not held

func _update_boba_idle(delta: float) -> void:
	_boba_sub_t += delta
	match _boba_sub:
		"stand":
			_boba.flip_h = false
			_boba_set_frame(_boba_stand_tex)
			# v0.6.2: no breathing scale any more — he simply stands
			if _boba_sub_t >= _boba_sub_dur:
				_boba_sub = "beat"
				_boba_sub_t = 0.0
				_boba_start_beat()
		"beat":
			_boba_beat_t += delta
			_boba_beat_pose(_boba_beat_t / 1.2)
			if _boba_beat_t >= 1.2:
				_boba_beat_t = -1.0
				_boba.rotation = 0.0
				_boba_sub = "pace"
				_boba_sub_t = 0.0
				_boba_pace_dir = -1.0
		"pace":
			_boba_anim_t += delta
			var pframe := _boba_run_tex[int(_boba_anim_t / 0.17) % _boba_run_tex.size()]
			_boba.flip_h = _boba_pace_dir < 0.0
			_boba_set_frame(pframe)
			_boba.position.x += _boba_pace_dir * 52.0 * delta
			# v0.6.2: same canvas, same baseline — the swap is the whole animation
			if _boba_pace_dir < 0.0 and _boba.position.x <= BOBA_HOME_X - 85.0:
				_boba_pace_dir = 1.0
			elif _boba_pace_dir > 0.0 and _boba.position.x >= BOBA_HOME_X:
				_boba.position.x = BOBA_HOME_X
				_boba.rotation = 0.0
				_boba_sub = "stand"
				_boba_sub_t = 0.0
				_boba_sub_dur = 2.0 + 0.4 * (0.5 + 0.5 * sin(_t * 0.61))

func spawn_barrel() -> void:
	if _finished:
		return
	var sp := Sprite2D.new()
	sp.texture = load("res://assets/icons/barrel.png")
	sp.scale = Vector2.ONE * (46.0 / sp.texture.get_height())
	# v0.2.2: spawn shifted 950 -> 915 so the barrel emerges just left of
	# the bigger Boba's frame (his left edge is now x ~936) instead of
	# from behind his legs.
	var dir := -1.0
	var sx := 915.0
	if _boba_state == "aggro" and player != null:
		# v0.6.0: aggro Boba THROWS the barrel toward Nugget's side
		dir = 1.0 if player.position.x > _boba.position.x else -1.0
		sx = _boba.position.x + 92.0 * dir
	sp.position = Vector2(sx, PLATFORMS[5].position.y - 23)
	_world.add_child(sp)
	_barrels.append({"node": sp, "vy": 0.0, "dir": dir})

func _physics_process(delta: float) -> void:
	if _finished or player == null:
		return
	_update_lift(delta)
	_update_player(delta)
	_update_barrels(delta)
	_update_pickups(delta)
	_update_sprockets(delta)
	_update_bolts(delta)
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

	# v0.5.1 ladder rework (playtest note: "the last ladder climb is not
	# working"): while climbing, the ladder is STICKY — the overlapping
	# grab zones of stacked ladders (Stage 3) can no longer steal the
	# climb or eject Nugget at the wrong platform. A fresh grab needs
	# solid footing, so the 2 px drop after a top exit lands instead of
	# instantly re-grabbing (the old code hovered at the top forever
	# while Up was held). Standing on a ladder's top platform pressing
	# Up (or its bottom floor pressing Down) skips that ladder, so Up
	# from a shared landing reaches the ladder ABOVE.
	var on_ladder := false
	var ladder: Rect2
	if _climbing and _has_climb_ladder:
		ladder = _climb_ladder
		on_ladder = Rect2(ladder.position + Vector2(-8, -46), ladder.size + Vector2(16, 52)).has_point(player.position + Vector2(0, -24))
	else:
		for r in LADDERS:
			var zone := Rect2(r.position + Vector2(-8, -46), r.size + Vector2(16, 52))
			if not zone.has_point(player.position + Vector2(0, -24)):
				continue
			if player.is_on_floor():
				var up_only := Input.is_action_pressed("move_up") and not Input.is_action_pressed("move_down")
				var down_only := Input.is_action_pressed("move_down") and not Input.is_action_pressed("move_up")
				if up_only and absf(player.position.y - r.position.y) < 1.5:
					continue
				if down_only and absf(player.position.y - (r.position.y + r.size.y)) < 1.5:
					continue
			on_ladder = true
			ladder = r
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
			Input.get_axis("move_up", "move_down") * 170.0)  # v0.5.1: sign fixed — was *-170, which inverted climbing (Up pushed down)
		if v.y < 0.0 and player.position.y <= ladder.position.y - 2.0:
			# step off at the top of the ladder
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
		v.x = Input.get_axis("move_left", "move_right") * SPEED
		# v0.8.0: a conveyor belt under his feet carries Nugget at the
		# belt's speed — walking adds on top; the air and ladders are
		# unaffected, and it stops the frame he leaves the belt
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
	if player.position.y > 760.0:
		_hurt_player(1)
		player.position = Vector2(110, 620)
		player.velocity = Vector2.ZERO
	# v1.0.0: Stage 2 clears by BEATING THE BOSS (Sprocket, top floor)
	# — reaching the top platform no longer ends the stage.

func _update_barrels(delta: float) -> void:
	var dead: Array[Dictionary] = []
	for b in _barrels:
		var sp: Sprite2D = b["node"]
		var pos := sp.position
		# find support platform under the barrel
		var support := -1.0
		for r in PLATFORMS:
			# v1.0.3 QA BUG 1: same fix as journey_stage.gd — a
			# platform flush with the world's edge (the ground,
			# 0..1280) supports a barrel out to the despawn margin
			# (-40 / 1320), so a barrel rolling off the end leaves
			# at floor level instead of sinking through the corner.
			var ext_l := 36.0 if r.position.x <= 0.0 else 0.0
			var ext_r := 36.0 if r.position.x + r.size.x >= 1280.0 else 0.0
			if pos.x >= r.position.x - 4.0 - ext_l and pos.x <= r.position.x + r.size.x + 4.0 + ext_r:
				var top := r.position.y - 23.0
				if pos.y <= top + 2.0 and (support < 0.0 or top < support):
					support = top
		if support >= 0.0 and pos.y >= support - 1.0 and b["vy"] >= 0.0:
			pos.y = support
			b["vy"] = 0.0
			pos.x += float(b.get("dir", -1.0)) * BARREL_SPEED * delta
			sp.rotation += float(b.get("dir", -1.0)) * BARREL_SPEED * delta / 23.0
		else:
			b["vy"] = float(b["vy"]) + GRAV * 0.7 * delta
			pos.y += float(b["vy"]) * delta
			pos.x += float(b.get("dir", -1.0)) * BARREL_SPEED * 0.4 * delta
			# v1.0.2: swept landing — same root-cause fix as
			# journey_stage.gd (a falling barrel steps over the old
			# ~3 px landing window and tunnels through the floor;
			# if this frame's fall crossed the support surface,
			# land on it instead).
			if support >= 0.0 and pos.y >= support:
				pos.y = support
				b["vy"] = 0.0
		sp.position = pos
		if pos.x < -40.0 or pos.x > 1320.0 or pos.y > 780.0:
			dead.append(b)
			continue
		# player interaction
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
	for hp in _hammer_pickups:
		if hp["taken"]:
			continue
		var h: Sprite2D = hp["node"]
		h.position.y = float(hp["base_y"]) + sin(_t * 4.0 + float(hp["base_y"])) * 5.0
		h.rotation = sin(_t * 3.0 + float(hp["base_y"])) * 0.25
		var pulse := 1.0 + 0.13 * sin(_t * 6.0)
		h.scale = Vector2.ONE * (44.0 / h.texture.get_height()) * pulse
		if player and h.position.distance_to(player.position + Vector2(0, -24)) < 46.0:
			hp["taken"] = true
			h.queue_free()
			_hammer_time = 12.0
			_popup(player.position + Vector2(-40, -110), "HAMMER!", Color(1, 0.65, 0.25), 32)
			Game.play_sfx(self, "sfx_blip")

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


# ---------------- Sprocket + bolts + rideable lift (v0.3.0) ----------------

func _build_sprockets() -> void:
	# Sprocket A patrols P4 (left-upper, top 312); his bolts land on P3/P2.
	# Sprocket B patrols P3 (right-high, top 400); his bolts land on P1.
	# Patrol ranges keep clear of the ladder exits on both platforms.
	var cfgs: Array[Dictionary] = [
		{"name": "Sprocket1", "x0": 480.0, "x1": 640.0, "surface": 312.0, "timer": 1.6},
		{"name": "Sprocket2", "x0": 760.0, "x1": 920.0, "surface": 400.0, "timer": 3.1},
		# v1.0.0: THE BOSS — Sprocket himself, promoted: half again as
		# big, patrolling the TOP floor, HP 3, faster bolt volleys.
		{"name": "SprocketBoss", "x0": 300.0, "x1": 660.0, "surface": 224.0, "timer": 2.0, "height": 92.0, "speed": 108.0, "boss": true, "hp": 3},
	]
	for cfg in cfgs:
		var sp := Sprite2D.new()
		sp.name = cfg["name"]
		sp.texture = load("res://assets/sprites/sprocket.png")
		sp.scale = Vector2.ONE * (float(cfg.get("height", 56.0)) / sp.texture.get_height())
		sp.position = Vector2(cfg["x0"], cfg["surface"] - float(cfg.get("height", 56.0)) * 0.5)
		_world.add_child(sp)
		var gsh := _make_shadow(54.0)
		gsh.position = Vector2(cfg["x0"], cfg["surface"] + 3.0)
		_world.add_child(gsh)
		_sprockets.append({"node": sp, "x0": cfg["x0"], "x1": cfg["x1"],
			"surface": cfg["surface"], "dir": 1.0, "timer": cfg["timer"],
			"telegraph": false, "shadow": null, "gshadow": gsh,
			"h_half": float(cfg.get("height", 56.0)) * 0.5,
			"speed": float(cfg.get("speed", 72.0)),
			"boss": bool(cfg.get("boss", false)), "hp": int(cfg.get("hp", 0)),
			"hit_cd": 0.0, "dead": false})

func _bolt_target_y(x: float, surface: float) -> float:
	var best := 664.0
	for r in PLATFORMS:
		if r.position.y > surface + 10.0 and x >= r.position.x - 2.0 and x <= r.position.x + r.size.x + 2.0:
			best = minf(best, r.position.y)
	return best

func drop_bolt(idx: int) -> void:
	if idx < 0 or idx >= _sprockets.size():
		return
	var sk: Dictionary = _sprockets[idx]
	var sp: Sprite2D = sk["node"]
	var target := _bolt_target_y(sp.position.x, float(sk["surface"]))
	var shadow := BoltShadow.new()
	shadow.position = Vector2(sp.position.x, target + 3.0)
	_world.add_child(shadow)
	var b := Sprite2D.new()
	b.texture = load("res://assets/icons/bolt.png")
	b.scale = Vector2.ONE * (24.0 / b.texture.get_height())
	b.position = Vector2(sp.position.x, sp.position.y + 16.0)
	_world.add_child(b)
	_bolts.append({"node": b, "vy": 0.0, "vx": 0.0, "state": "fall",
		"target": target, "bounced": false, "age": 0.0, "shadow": shadow})

func _update_sprockets(delta: float) -> void:
	for i in _sprockets.size():
		var sk: Dictionary = _sprockets[i]
		var sp: Sprite2D = sk["node"]
		if bool(sk.get("dead", false)):
			continue
		if float(sk.get("hit_cd", 0.0)) > 0.0:
			sk["hit_cd"] = float(sk["hit_cd"]) - delta
		sk["timer"] = float(sk["timer"]) - delta
		if float(sk["timer"]) <= 0.0:
			drop_bolt(i)
			if bool(sk.get("boss", false)):
				# v1.0.0: boss volleys come FAST while Nugget is up in
				# the boss zone (the top two floors), slower otherwise
				sk["timer"] = 1.1 if (player != null and player.position.y <= 330.0) else 2.4
			else:
				sk["timer"] = 3.0
			sk["telegraph"] = false
			if sk["shadow"] != null:
				(sk["shadow"] as Node).queue_free()
				sk["shadow"] = null
		elif float(sk["timer"]) <= 0.45 and not bool(sk["telegraph"]):
			# telegraph: a shadow blooms on the platform below before the drop
			sk["telegraph"] = true
			var sh := BoltShadow.new()
			sh.modulate.a = 0.55
			sh.position = Vector2(sp.position.x, _bolt_target_y(sp.position.x, float(sk["surface"])) + 3.0)
			_world.add_child(sh)
			sk["shadow"] = sh
		# patrol back and forth, with a little scamper bob
		var x := sp.position.x + float(sk["dir"]) * float(sk.get("speed", 72.0)) * delta
		if x > float(sk["x1"]):
			x = float(sk["x1"])
			sk["dir"] = -1.0
		elif x < float(sk["x0"]):
			x = float(sk["x0"])
			sk["dir"] = 1.0
		sp.position.x = x
		sp.position.y = float(sk["surface"]) - float(sk.get("h_half", 28.0)) + absf(sin(_t * 10.0 + float(sk["x0"]))) * 2.5
		sp.flip_h = float(sk["dir"]) > 0.0
		if sk.get("gshadow") != null:
			(sk["gshadow"] as Node2D).position.x = x
		if sk["shadow"] != null:
			(sk["shadow"] as Node2D).position.x = x
		# contact: the minion Sprockets hurt on touch (dodge them,
		# smash their bolts) — but the BOSS Sprocket can be fought:
		# with the hammer up, contact DAMAGES HIM (hammer-only rule)
		if player and not _finished:
			if sp.position.distance_to(player.position + Vector2(0, -24)) < 44.0:
				if bool(sk.get("boss", false)) and _hammer_held() and float(sk.get("hit_cd", 0.0)) <= 0.0:
					_hit_sprocket_boss(i)
				elif _invuln <= 0.0:
					_hurt_player(-1 if sp.position.x > player.position.x else 1)

func _hit_sprocket_boss(idx: int) -> void:
	## v1.0.0 boss framework (shared pattern): hammer-only damage, a
	## short hit cooldown so one touch = one hit, red flash, and
	## defeat at 0 HP -> stage clear.
	if idx < 0 or idx >= _sprockets.size():
		return
	var sk: Dictionary = _sprockets[idx]
	if bool(sk.get("dead", false)):
		return
	sk["hp"] = int(sk.get("hp", 3)) - 1
	sk["hit_cd"] = 0.7
	var sp: Sprite2D = sk["node"]
	Game.play_sfx(self, "sfx_smash", -2.0)
	_burst(sp.position)
	_popup(sp.position + Vector2(-24, -110), "HIT! %d HP LEFT" % int(sk["hp"]), Color(1, 0.6, 0.4), 26)
	sp.modulate = Color(2.2, 0.7, 0.7)
	# v1.0.3 QA BUG 2: arm the flash-restore tween only when the
	# boss SURVIVES the hit. On the killing hit the sprite is
	# queue_free()d below, and the lambda firing 0.22 s later with
	# a freed capture printed "ERROR: Lambda capture at index 0
	# was freed" (the is_instance_valid check inside the lambda
	# cannot help — Godot validates captures before the body
	# runs). A dead sprite needs no restore anyway.
	if int(sk["hp"]) > 0:
		var tw := create_tween()
		tw.tween_interval(0.22)
		tw.tween_callback(func() -> void:
			if is_instance_valid(sp):
				sp.modulate = Color.WHITE)
	if int(sk["hp"]) <= 0:
		sk["dead"] = true
		_add_score(500, sp.position)
		_popup(sp.position + Vector2(-70, -130), "SPROCKET BEATEN!", Color(1, 0.9, 0.4), 30)
		Game.play_sfx(self, "sfx_clear", -4.0)
		if sk.get("gshadow") != null:
			(sk["gshadow"] as Node).queue_free()
		if sk["shadow"] != null:
			(sk["shadow"] as Node).queue_free()
		sp.queue_free()
		_stage_clear()

func _update_bolts(delta: float) -> void:
	var dead: Array[Dictionary] = []
	for b in _bolts:
		var sp: Sprite2D = b["node"]
		b["age"] = float(b["age"]) + delta
		var pos := sp.position
		if b["state"] == "fall":
			b["vy"] = float(b["vy"]) + GRAV * delta
			pos.y += float(b["vy"]) * delta
			sp.rotation += 9.0 * delta
			var sh: Node2D = b["shadow"]
			if sh:
				sh.position.x = pos.x
				var near := clampf(1.0 - (float(b["target"]) - pos.y) / 260.0, 0.3, 1.0)
				sh.scale = Vector2(near, near)
			if pos.y >= float(b["target"]) - 11.0:
				pos.y = float(b["target"]) - 11.0
				if not bool(b["bounced"]):
					b["bounced"] = true
					b["vy"] = -140.0
				else:
					b["state"] = "roll"
					b["vx"] = 48.0 if randf() > 0.5 else -48.0
					b["age"] = 3.6  # roll phase runs the age clock out
					if sh:
						sh.queue_free()
						b["shadow"] = null
		elif b["state"] == "roll":
			pos.x += float(b["vx"]) * delta
			sp.rotation += float(b["vx"]) * delta / 11.0
			if float(b["age"]) > 4.4:
				sp.modulate.a = clampf((5.2 - float(b["age"])) / 0.8, 0.0, 1.0)
		sp.position = pos
		if float(b["age"]) > 5.2 or pos.y > 780.0:
			dead.append(b)
			continue
		if player and pos.distance_to(player.position + Vector2(0, -24)) < 38.0:
			if _hammer_held():
				dead.append(b)
				_add_score(50, pos)
				Game.play_sfx(self, "sfx_smash", -4.0)
				_burst(pos)
			elif _invuln <= 0.0:
				dead.append(b)
				_hurt_player(-1 if pos.x > player.position.x else 1)
	for b in dead:
		(b["node"] as Node).queue_free()
		if b["shadow"] != null:
			(b["shadow"] as Node).queue_free()
		_bolts.erase(b)

# ---------------- v1.0.2: Thor-style hammer throw ----------------
## Same rules as the journey framework (scripts/journey_stage.gd):
## X / J (or a left click) throws the hammer while it is up; it
## spins out up to HAMMER_FLY_RANGE px in Nugget's facing
## direction, then homes back to his CURRENT position and is
## caught. One hit per pass per target; the timer keeps running —
## if it expires mid-flight the hammer completes its return and
## vanishes on arrival instead of being caught. While it is away,
## contact smashing is off (see _hammer_held). A thrown hammer
## smashes barrels and bolts and damages the boss Sprocket,
## exactly what contact hammer damage damages in this stage.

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
	# bolts — same reward as a contact smash
	var dead_b: Array[Dictionary] = []
	for b in _bolts:
		var spb: Sprite2D = b["node"]
		if _hammer_fly_hits.has(spb.get_instance_id()):
			continue
		if fp.distance_to(spb.position) < 40.0:
			_hammer_fly_hits.append(spb.get_instance_id())
			dead_b.append(b)
			_add_score(50, spb.position)
			Game.play_sfx(self, "sfx_smash", -4.0)
			_burst(spb.position)
	for b in dead_b:
		(b["node"] as Node).queue_free()
		if b["shadow"] != null:
			(b["shadow"] as Node).queue_free()
		_bolts.erase(b)
	# the boss Sprocket — same rule as contact (hammer-only, hit cd)
	for i in _sprockets.size():
		var sk: Dictionary = _sprockets[i]
		if not bool(sk.get("boss", false)) or bool(sk.get("dead", false)):
			continue
		var sp2: Sprite2D = sk["node"]
		if _hammer_fly_hits.has(sp2.get_instance_id()):
			continue
		if fp.distance_to(sp2.position) < 48.0 and float(sk.get("hit_cd", 0.0)) <= 0.0:
			_hammer_fly_hits.append(sp2.get_instance_id())
			_hit_sprocket_boss(i)

func _build_lift() -> void:
	# Wajo's pulley lift: a real physics platform (AnimatableBody2D on the
	# platform layer) travelling between P1 (top 576) and P3 (top 400) at
	# x 800 — it clears P2 (which ends at x 740) on the way up.
	_lift_shadow = _make_shadow(100.0)
	_lift_shadow.position = Vector2(LIFT_X, LIFT_BOTTOM_Y + 3.0)
	_world.add_child(_lift_shadow)
	lift = AnimatableBody2D.new()
	lift.name = "PulleyLift"
	lift.collision_layer = 2
	lift.collision_mask = 0
	lift.position = Vector2(LIFT_X, LIFT_BOTTOM_Y)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(92, 12)
	shape.shape = rect
	shape.position = Vector2(0, 6)
	lift.add_child(shape)
	var drawer := RideLiftDrawer.new()
	lift.add_child(drawer)
	_world.add_child(lift)

func _update_lift(delta: float) -> void:
	if lift == null:
		return
	if _lift_pause > 0.0:
		_lift_pause -= delta
		return
	var y := lift.position.y - _lift_dir * LIFT_SPEED * delta
	if _lift_dir > 0.0 and y <= LIFT_TOP_Y:
		y = LIFT_TOP_Y
		_lift_dir = -1.0
		_lift_pause = 0.9
	elif _lift_dir < 0.0 and y >= LIFT_BOTTOM_Y:
		y = LIFT_BOTTOM_Y
		_lift_dir = 1.0
		_lift_pause = 0.9
	lift.position.y = y
	if _lift_shadow != null:
		var lk := clampf(1.0 - (LIFT_BOTTOM_Y - lift.position.y) / 300.0, 0.35, 1.0)
		_lift_shadow.scale = Vector2.ONE * (100.0 / 128.0) * lk
		_lift_shadow.modulate.a = 0.40 * lk


# ---------------- flow ----------------

func _process(delta: float) -> void:
	_t += delta
	SupplyDrop.check_triggers(self, _supply_state, 402.0, 314.0)
	_update_player_shadow()
	_conveyor_phase += delta
	for g in _gears:
		(g["node"] as Sprite2D).rotation += delta * float(g["speed"])
	for c in _clouds:
		var n: Node2D = c["node"]
		n.position.x += float(c["speed"]) * delta
		if n.position.x > 1420.0:
			n.position.x = -160.0
	# subtle sunset shift on the backdrop
	_bg.modulate = Color(0.92 + 0.04 * sin(_t * 0.07), 0.9 + 0.03 * sin(_t * 0.07 + 1.0), 1.0)
	for wk in _workers:
		var n: Node2D = wk["node"]
		var dir := float(wk["dir"])
		n.position.x += dir * float(wk["speed"]) * delta
		n.position.y = float(wk["y"]) + absf(sin(_t * 6.0 + float(wk["x0"]))) * 2.0
		if n.position.x > float(wk["x1"]):
			wk["dir"] = -1.0
		elif n.position.x < float(wk["x0"]):
			wk["dir"] = 1.0
	for cg in _cargo:
		var n: Node = cg["node"]
		var pos: Vector2 = (n as Node2D).position if n is Node2D else (n as Control).position
		pos.x += float(cg["speed"]) * delta
		if pos.x > float(cg["x1"]):
			pos.x = float(cg["x0"])
		if n is Node2D:
			(n as Node2D).position = pos
		else:
			(n as Control).position = pos
	# v0.6.0: Boba behaviour state machine (idle beat/pace, aggro,
	# escape run) — also sways Madhu's cage while he is around
	_update_boba(delta)
	# last heart pulses to warn the player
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
		# v0.6.1: music toggle in the pause overlay (M works too)
		var mb := Game.make_music_button()
		mb.position = Vector2(613, 486)
		_overlay.add_child(mb)
	_overlay.set_meta("any_key", any_key)

func _stage_clear() -> void:
	if _finished:
		return
	_finished = true
	Game.submit_score(score + bananas * 10)
	# v1.0.0: bank the run total into Stage 3
	Game.run_score = score + bananas * 10
	Game.play_sfx(self, "sfx_clear")
	# v0.6.0: Boba grabs Madhu's cage and RUNS off with her (was:
	# float upward). The overlay follows once he is gone (~1.5 s).
	_boba_start_escape()
	_overlay_delay = 1.5

func _show_clear_overlay() -> void:
	_show_overlay("STAGE CLEAR!", "\"Sprocket is beaten!\" Boba flees with Madhu...\nNext: Stage 3 — the Foreman's Floor\n\nPress any key", true)

func _game_over() -> void:
	if _finished:
		return
	_finished = true
	Game.submit_score(score)
	_show_overlay("GAME OVER", "Score %06d\nPress any key to try Stage 2 again" % score, true)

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
			# v1.0.0 progression: straight line Stage 2 -> Stage 3
			get_tree().change_scene_to_file("res://scenes/stage3.tscn")

# ---------------- draw helpers ----------------

class PlatformDrawer:
	extends Node2D
	var rect: Rect2
	var is_ground: bool = false
	func _draw() -> void:
		var body := Color(0.30, 0.16, 0.42) if not is_ground else Color(0.23, 0.13, 0.33)
		draw_rect(rect, body)
		draw_rect(Rect2(rect.position, Vector2(rect.size.x, 7)), Color(1.0, 0.72, 0.25))
		# hazard stripes on the top edge
		var x := rect.position.x + 6.0
		while x < rect.position.x + rect.size.x - 14.0:
			draw_line(Vector2(x, rect.position.y + 7), Vector2(x + 9, rect.position.y), Color(0.15, 0.08, 0.2), 3.0)
			x += 22.0
		# v0.5.0: riveted-metal finish — warm highlight under the top band
		# and a row of rivet heads along the face
		draw_line(Vector2(rect.position.x + 2, rect.position.y + 10), Vector2(rect.position.x + rect.size.x - 2, rect.position.y + 10), Color(1.0, 0.85, 0.5, 0.45), 2.0)
		var rx := rect.position.x + 16.0
		while rx < rect.position.x + rect.size.x - 10.0:
			draw_circle(Vector2(rx, rect.position.y + rect.size.y - 6.0), 2.4, Color(0.55, 0.38, 0.62))
			draw_circle(Vector2(rx - 0.8, rect.position.y + rect.size.y - 6.8), 0.9, Color(0.85, 0.7, 0.9))
			rx += 46.0
		# support struts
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

class CloudDrawer:
	extends Node2D
	func _draw() -> void:
		var c := Color(1, 1, 1, 0.22)
		draw_circle(Vector2(0, 0), 20, c)
		draw_circle(Vector2(26, -6), 26, c)
		draw_circle(Vector2(56, 0), 19, c)
		draw_circle(Vector2(28, 8), 22, c)

class SwingProp:
	extends Node2D
	var kind: int = 0  # 0 = lamp, 1 = chain
	var length: float = 60.0
	var phase: float = 0.0
	func _process(_delta: float) -> void:
		rotation = sin(Time.get_ticks_msec() / 1000.0 * 1.4 + phase) * 0.09
	func _draw() -> void:
		if kind == 0:
			draw_line(Vector2.ZERO, Vector2(0, length), Color(0.25, 0.2, 0.35), 3.0)
			draw_circle(Vector2(0, length + 8), 30, Color(1.0, 0.78, 0.35, 0.10))
			draw_circle(Vector2(0, length + 8), 20, Color(1.0, 0.8, 0.4, 0.16))
			draw_circle(Vector2(0, length + 8), 13, Color(1.0, 0.8, 0.35, 0.35))
			draw_circle(Vector2(0, length + 8), 7, Color(1.0, 0.85, 0.45))
		else:
			var y := 8.0
			while y < length:
				draw_circle(Vector2(0, y), 3.5, Color(0.5, 0.5, 0.6))
				y += 11.0

class WorkerFigure:
	extends Node2D
	func _draw() -> void:
		var c := Color(0.10, 0.06, 0.18, 0.55)
		draw_circle(Vector2(0, -34), 7, c)                       # head
		draw_rect(Rect2(-6, -27, 12, 20), c)                    # body
		draw_rect(Rect2(-6, -7, 5, 9), c)                       # legs
		draw_rect(Rect2(2, -7, 5, 9), c)

class LiftProp:
	extends Node2D
	func _process(_delta: float) -> void:
		queue_redraw()
	func _draw() -> void:
		var t := Time.get_ticks_msec() / 1000.0
		var y := 330.0 + (0.5 + 0.5 * sin(t * 0.45)) * 250.0  # 330..580
		draw_line(Vector2(0, 0), Vector2(0, y), Color(0.4, 0.4, 0.5), 3.0)
		draw_rect(Rect2(-26, y, 52, 10), Color(0.35, 0.22, 0.45))
		draw_rect(Rect2(-17, y - 24, 34, 24), Color(0.5, 0.31, 0.13, 0.9))  # crate

class WarningLight:
	extends Node2D
	func _process(_delta: float) -> void:
		queue_redraw()
	func _draw() -> void:
		draw_rect(Rect2(-3, 0, 6, 22), Color(0.3, 0.3, 0.38))
		var on := fmod(Time.get_ticks_msec() / 1000.0, 1.2) < 0.6
		var c := Color(1, 0.25, 0.2) if on else Color(0.45, 0.15, 0.15)
		if on:
			draw_circle(Vector2(0, -4), 13, Color(1, 0.3, 0.2, 0.3))
		draw_circle(Vector2(0, -4), 7, c)

class PipeLayer:
	extends Node2D
	func _draw() -> void:
		var pipe := Color(0.13, 0.28, 0.33, 0.9)
		var band := Color(0.08, 0.17, 0.21, 0.9)
		draw_rect(Rect2(0, 0, 24, 720), pipe)
		draw_rect(Rect2(1256, 0, 24, 720), pipe)
		draw_rect(Rect2(0, 702, 1280, 18), pipe)
		var y := 40.0
		while y < 700.0:
			draw_rect(Rect2(0, y, 24, 8), band)
			draw_rect(Rect2(1256, y, 24, 8), band)
			y += 110.0

class BoltShadow:
	extends Node2D
	func _draw() -> void:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.32))
		draw_circle(Vector2.ZERO, 17, Color(0, 0, 0, 0.38))

class RideLiftDrawer:
	extends Node2D
	func _draw() -> void:
		# cables run up from the plank toward the pulley house
		draw_line(Vector2(-32, 0), Vector2(-32, -560), Color(0.4, 0.4, 0.5), 3.0)
		draw_line(Vector2(32, 0), Vector2(32, -560), Color(0.4, 0.4, 0.5), 3.0)
		# wooden plank with a gold top edge (matches the girder platforms)
		draw_rect(Rect2(-46, 0, 92, 12), Color(0.55, 0.33, 0.14))
		draw_rect(Rect2(-46, 0, 92, 4), Color(1.0, 0.72, 0.25))
		draw_rect(Rect2(-46, 10, 92, 2), Color(0.3, 0.18, 0.08))


class ParallaxSkyline:
	extends Node2D
	## v0.5.0: far factory skyline silhouettes drifting slowly behind the
	## backdrop windows — a second depth layer moving at its own rate
	## (3 px/s vs the clouds' 7-17 px/s). One 640 px strip drawn 3x, wraps.
	var speed := 3.0
	func _process(_delta: float) -> void:
		position.x = -fmod(Time.get_ticks_msec() / 1000.0 * speed, 640.0)
	func _draw() -> void:
		for off in [0.0, 640.0, 1280.0]:
			_strip(off)
	func _strip(off: float) -> void:
		var c := Color(0.12, 0.05, 0.22, 0.30)
		# x, width, height, feature (0 none, 1 chimney, 2 tank dome)
		var bs: Array = [
			[0.0, 96.0, 84.0, 1], [112.0, 70.0, 56.0, 0], [198.0, 118.0, 104.0, 2],
			[332.0, 64.0, 62.0, 0], [412.0, 104.0, 92.0, 1], [532.0, 84.0, 70.0, 0],
		]
		for b in bs:
			var x: float = off + float(b[0])
			var top := 238.0 - float(b[2])
			draw_rect(Rect2(x, top, float(b[1]), float(b[2])), c)
			if int(b[3]) == 1:
				draw_rect(Rect2(x + float(b[1]) * 0.62, top - 32.0, 13.0, 32.0), c)
			elif int(b[3]) == 2:
				draw_circle(Vector2(x + float(b[1]) * 0.5, top - 6.0), 16.0, c)
