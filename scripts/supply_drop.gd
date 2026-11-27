class_name SupplyDrop
extends Node2D
## v1.0.0: WAJO'S SUPPLY DROPS. At two trigger points in every stage
## (once mid-stage, once just before the boss zone) a parachute crate
## drifts down from Wajo: it lands on the platform under its fall,
## and opens when Nugget touches it. Contents cycle by need:
## - the pre-boss drop is ALWAYS a hammer (bosses are hammer-only);
## - the mid-stage drop is a heart if Nugget is hurt, else a burger
##   bunch worth +150.
## Stages opt in with three lines: a `_supply_state` Dictionary var, a
## `_supply_drops` Array var, and one call per frame —
## SupplyDrop.check_triggers(self, _supply_state, MID_Y, BOSS_Y) —
## plus the shared members every stage already has (player, hearts,
## _hammer_time, bananas, _banana_label, _update_hearts, _add_score,
## _popup, _support_y, _world, _finished).

var _stage: Node = null
var _kind: String = "auto"  # "auto" (mid-stage) | "hammer" (pre-boss)
var _landed: bool = false
var _land_y: float = 664.0
var _sway_t: float = 0.0
var _drawer: DropDrawer = null
var _wajo: Sprite2D = null

static func launch(stage: Node, x: float, kind: String) -> SupplyDrop:
	var d := SupplyDrop.new()
	d.name = "SupplyDrop"
	d._stage = stage
	d._kind = kind
	d.position = Vector2(clampf(x, 70.0, 1210.0), -50.0)
	var py := 664.0
	if stage.get("player") != null:
		py = (stage.get("player") as Node2D).position.y
	var sup: Variant = stage.call("_support_y", d.position.x, py + 4.0)
	d._land_y = float(sup) if sup != null and float(sup) > 0.0 else 664.0
	d._build()
	var world: Node = stage.get("_world")
	(world if world != null else stage).add_child(d)
	var drops: Variant = stage.get("_supply_drops")
	if drops is Array:
		(drops as Array).append(d)
	return d

static func check_triggers(stage: Node, state: Dictionary, mid_y: float, boss_y: float) -> void:
	if stage.get("player") == null or bool(stage.get("_finished")):
		return
	var p := (stage.get("player") as Node2D).position
	if not bool(state.get("mid_done", false)) and p.y < mid_y:
		state["mid_done"] = true
		launch(stage, p.x + 130.0, "auto")
	if not bool(state.get("boss_done", false)) and p.y < boss_y:
		state["boss_done"] = true
		launch(stage, p.x, "hammer")


static func _game() -> Node:
	## The Game autoload, fetched dynamically: this script is also
	## compiled standalone by the headless tests, where the autoload
	## identifier is not always resolvable at compile time.
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return null
	return tree.root.get_node_or_null("Game")

static func open_supply(stage: Node, kind: String, pos: Vector2) -> void:
	## Grant the crate's contents. Called by the drop on touch.
	if kind == "hammer":
		stage.set("_hammer_time", 12.0)
		stage.call("_popup", pos + Vector2(-84, -96), "WAJO'S SUPPLY: HAMMER!", Color(1, 0.65, 0.25), 26)
	elif int(stage.get("hearts")) < 3:
		stage.set("hearts", int(stage.get("hearts")) + 1)
		stage.call("_update_hearts")
		stage.call("_popup", pos + Vector2(-60, -96), "WAJO'S SUPPLY: +1 HEART!", Color(1, 0.45, 0.55), 26)
	else:
		stage.set("bananas", int(stage.get("bananas")) + 3)
		var lbl: Label = stage.get("_banana_label")
		if lbl != null:
			lbl.text = "x %d" % int(stage.get("bananas"))
		stage.call("_add_score", 150, pos)
		stage.call("_popup", pos + Vector2(-70, -96), "WAJO'S SUPPLY: BURGERS!", Color(1, 0.9, 0.4), 26)
	var g := _game()
	if g != null:
		g.call("play_sfx", stage, "sfx_blip", -2.0)

func _build() -> void:
	_drawer = DropDrawer.new()
	_drawer.name = "CrateDrawer"
	add_child(_drawer)
	# Wajo waves the crate off — she rides beside it on the way down
	_wajo = Sprite2D.new()
	_wajo.name = "WajoWave"
	_wajo.texture = load("res://assets/sprites/wajo.png")
	_wajo.scale = Vector2.ONE * (58.0 / float(_wajo.texture.get_height()))
	_wajo.position = Vector2(-52, -6)
	add_child(_wajo)

func _process(delta: float) -> void:
	if _stage == null or not is_instance_valid(_stage):
		return
	_sway_t += delta
	if not _landed:
		position.y += 58.0 * delta
		position.x += sin(_sway_t * 2.1) * 14.0 * delta
		if _wajo != null:
			_wajo.position.y = -6.0 + sin(_sway_t * 3.2) * 3.0
		if position.y >= _land_y - 14.0:
			position.y = _land_y - 14.0
			_landed = true
			_drawer.chute_open = false
			_drawer.queue_redraw()
			if _wajo != null:
				var w := _wajo
				_wajo = null
				var tw := create_tween()
				tw.tween_property(w, "position", w.position + Vector2(-46, -34), 0.55)
				tw.parallel().tween_property(w, "modulate:a", 0.0, 0.55)
				tw.tween_callback(w.queue_free)
	else:
		var player: Node2D = _stage.get("player")
		if player != null and not bool(_stage.get("_finished")):
			if position.distance_to(player.position + Vector2(0, -24)) < 48.0:
				_open()

func _open() -> void:
	var drops: Variant = _stage.get("_supply_drops")
	if drops is Array:
		(drops as Array).erase(self)
	SupplyDrop.open_supply(_stage, _kind, position)
	queue_free()

class DropDrawer:
	extends Node2D
	var chute_open: bool = true
	func _draw() -> void:
		if chute_open:
			# parachute canopy + rigging
			draw_arc(Vector2(0, -46), 30.0, PI, TAU, 20, Color(1.0, 0.45, 0.35), 5.0)
			draw_arc(Vector2(0, -46), 30.0, PI, TAU, 20, Color(1.0, 0.75, 0.3), 2.0)
			for sx in [-26.0, 0.0, 26.0]:
				draw_line(Vector2(sx * 0.9, -44), Vector2(sx * 0.45, -12), Color(0.9, 0.9, 0.95), 2.0)
		# the crate: warm planks, gold band, Wajo's W
		draw_rect(Rect2(-24, -14, 48, 30), Color(0.62, 0.38, 0.16))
		draw_rect(Rect2(-24, -14, 48, 30), Color(0.35, 0.2, 0.08), false, 3.0)
		draw_rect(Rect2(-24, -4, 48, 7), Color(1.0, 0.75, 0.3))
		draw_line(Vector2(-24, 6), Vector2(24, 6), Color(0.35, 0.2, 0.08), 2.0)
		var f: Font = null
		var g2: Node = SupplyDrop._game()
		if g2 != null:
			f = g2.call("display_font") as Font
		if f != null:
			draw_string(f, Vector2(-9, 12), "W", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(1.0, 0.92, 0.6))
