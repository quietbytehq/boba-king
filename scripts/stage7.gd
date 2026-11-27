extends JourneyStage
## Stage 7 v1.0.0: "Power Plant" — storm pylons; Sparky flies a sine across the top, drops spark bolts and swoops.
## A thin config over scripts/journey_stage.gd (shared framework).

func _cfg() -> Dictionary:
	return {
		"num": 7,
		"name": "Power Plant",
		"boss_name": "SPARKY THE WELDER SPARROW",
		"bg": "res://assets/backgrounds/powerplant_bg_soft.png",
		"tint": Color(0.90, 0.93, 1.0),
		"grade": Color(0.55, 0.35, 0.85, 0.05),
		"platforms": [Rect2(0,664,1280,56), Rect2(520,576,720,20), Rect2(40,488,700,20), Rect2(520,400,720,20), Rect2(40,312,700,20), Rect2(40,224,1200,20)],
		"ladders": [Rect2(1150,576,44,88), Rect2(690,488,44,88), Rect2(540,400,44,88), Rect2(690,312,44,88), Rect2(100,224,44,88)],
		"belts": [[680.0, 1240.0, 664.0, 55.0, Rect2(680, 664, 560, 16)]],
		"burgers": [Vector2(200,630), Vector2(320,630), Vector2(760,542), Vector2(900,542), Vector2(200,454), Vector2(420,454), Vector2(760,366), Vector2(980,366), Vector2(300,278), Vector2(620,278), Vector2(240,190), Vector2(700,190)],
		"hammers": [Vector2(600,454), Vector2(420,278)],
		"spawn": Vector2(110, 620),
		"barrels": true,
		"barrel_interval": 1.8,
		"barrel_speed": 140,
		"plat_body": Color(0.22, 0.26, 0.36),
		"plat_ground": Color(0.15, 0.18, 0.26),
		"plat_top": Color(0.55, 0.75, 1.0),
		"supply_mid_y": 402.0,
		"supply_boss_y": 314.0,
		"boss": {"kind": "sparky", "tex": "res://assets/sprites/sparky.png", "height": 76.0, "hp": 3, "x0": 180.0, "x1": 1100.0, "y": 118.0, "speed": 125.0, "hit_range": 70.0},
		"next": "res://scenes/stage8.tscn",
	}
