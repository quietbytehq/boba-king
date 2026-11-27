extends JourneyStage
## Stage 11 v1.0.0: "Kong's Fortress" — night fortress rooftop, the cage hanging in the storm; the FINAL fight — HP 8, double barrels, barrel rain. Free Madhu!
## A thin config over scripts/journey_stage.gd (shared framework).

func _cfg() -> Dictionary:
	return {
		"num": 11,
		"name": "Kong's Fortress",
		"boss_name": "BOBA KING",
		"bg": "res://assets/backgrounds/fortress_bg_soft.png",
		"tint": Color(0.85, 0.87, 1.0),
		"grade": Color(0.55, 0.35, 0.85, 0.05),
		"platforms": [Rect2(0,664,1280,56), Rect2(560,576,680,20), Rect2(40,488,640,20), Rect2(600,400,640,20), Rect2(40,312,640,20), Rect2(40,224,1200,20)],
		"ladders": [Rect2(1150,576,44,88), Rect2(600,488,44,88), Rect2(620,400,44,88), Rect2(620,312,44,88), Rect2(100,224,44,88)],
		"belts": [],
		"burgers": [Vector2(200,630), Vector2(320,630), Vector2(800,542), Vector2(980,542), Vector2(200,454), Vector2(420,454), Vector2(820,366), Vector2(1020,366), Vector2(300,278), Vector2(560,278), Vector2(240,190), Vector2(760,190)],
		"hammers": [Vector2(300,454), Vector2(480,278)],
		"spawn": Vector2(110, 620),
		"barrels": false,
		"barrel_interval": 0,
		"barrel_speed": 0,
		"plat_body": Color(0.24, 0.18, 0.34),
		"plat_ground": Color(0.17, 0.12, 0.25),
		"plat_top": Color(0.85, 0.70, 0.35),
		"supply_mid_y": 402.0,
		"supply_boss_y": 314.0,
		"boss": {"kind": "boba", "hp": 8, "surface": 224.0, "home_x": 1005.0, "barrel_interval": 1.5, "hit_range": 78.0},
		"next": "res://scenes/ending.tscn",
	}
