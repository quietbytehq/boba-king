extends JourneyStage
## Stage 8 v1.0.0: "Greasy Kitchen" — a giant kitchen; the Blob hops about leaving SLIPPERY grease patches that make Nugget slide.
## A thin config over scripts/journey_stage.gd (shared framework).

func _cfg() -> Dictionary:
	return {
		"num": 8,
		"name": "Greasy Kitchen",
		"boss_name": "GREASE BLOB",
		"bg": "res://assets/backgrounds/kitchen_bg_soft.png",
		"tint": Color(1.0, 0.96, 0.92),
		"grade": Color(0.55, 0.35, 0.85, 0.05),
		"platforms": [Rect2(0,664,1280,56), Rect2(560,576,680,20), Rect2(40,488,640,20), Rect2(600,400,640,20), Rect2(40,312,640,20), Rect2(40,224,1200,20)],
		"ladders": [Rect2(1150,576,44,88), Rect2(600,488,44,88), Rect2(620,400,44,88), Rect2(620,312,44,88), Rect2(100,224,44,88)],
		"belts": [[680.0, 1240.0, 664.0, 55.0, Rect2(680, 664, 560, 16)]],
		"burgers": [Vector2(200,630), Vector2(320,630), Vector2(800,542), Vector2(980,542), Vector2(200,454), Vector2(420,454), Vector2(820,366), Vector2(1020,366), Vector2(300,278), Vector2(560,278), Vector2(240,190), Vector2(760,190)],
		"hammers": [Vector2(300,454), Vector2(480,278)],
		"spawn": Vector2(110, 620),
		"barrels": true,
		"barrel_interval": 1.8,
		"barrel_speed": 145,
		"plat_body": Color(0.45, 0.20, 0.16),
		"plat_ground": Color(0.34, 0.14, 0.12),
		"plat_top": Color(1.0, 0.85, 0.55),
		"supply_mid_y": 402.0,
		"supply_boss_y": 314.0,
		"boss": {"kind": "grease", "tex": "res://assets/sprites/grease_blob.png", "height": 92.0, "hp": 3, "x0": 200.0, "x1": 1000.0, "surface": 224.0, "hit_range": 64.0},
		"next": "res://scenes/stage9.tscn",
	}
