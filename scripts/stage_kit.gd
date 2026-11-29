class_name StageKit
extends RefCounted
## v1.0.0 shared stage dressing: the stage intro card shown at the
## start of every stage (stage number, stage name, boss name). The card
## is pure display — it never pauses the game and fades itself away.

static func add_intro_card(parent: Node, stage_num: int, stage_name: String, boss_name: String) -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.name = "StageIntroCard"
	layer.layer = 90
	parent.add_child(layer)
	var card := Panel.new()
	card.name = "Card"
	card.position = Vector2(315, 218)
	card.size = Vector2(650, 264)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.03, 0.14, 0.88)
	sb.border_color = Color(1.0, 0.78, 0.30, 1.0)
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(22)
	sb.shadow_color = Color(0, 0, 0, 0.4)
	sb.shadow_size = 10
	sb.shadow_offset = Vector2(2, 5)
	card.add_theme_stylebox_override("panel", sb)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(card)
	var top := Game.display_label("STAGE %d" % stage_num, 30, Color(1.0, 0.85, 0.35))
	top.position = Vector2(315, 244)
	top.size = Vector2(650, 40)
	top.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.add_child(top)
	var nm := Game.display_label(stage_name.to_upper(), 52, Color(1.0, 0.95, 0.85))
	nm.name = "StageName"
	nm.position = Vector2(315, 292)
	nm.size = Vector2(650, 66)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.add_child(nm)
	var boss := Game.display_label("BOSS: %s" % boss_name, 26, Color(1.0, 0.55, 0.45))
	boss.name = "BossName"
	boss.position = Vector2(315, 382)
	boss.size = Vector2(650, 36)
	boss.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.add_child(boss)
	var hint := Game.chunky_label("Wajo's supply crates fall as you climb!", 20, Color(0.75, 0.9, 1.0))
	hint.position = Vector2(315, 428)
	hint.size = Vector2(650, 28)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.add_child(hint)
	# fade out and free itself; the game runs underneath the whole time
	var tw := layer.create_tween()
	tw.tween_interval(2.6)
	for c in [card, top, nm, boss, hint]:
		tw.parallel().tween_property(c, "modulate:a", 0.0, 0.6)
	tw.tween_callback(layer.queue_free)
	return layer
