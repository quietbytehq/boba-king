extends JourneyStage
## Stage 5 v1.0.0: "Pipeworks" — dark pipe maze; the Python pops out of 3 pipes in sequence — hammer him while he is exposed.
## A thin config over scripts/journey_stage.gd (shared framework).

func _cfg() -> Dictionary:
	return {
		"num": 5,
		"name": "Pipeworks",
		"boss_name": "PIPE PYTHON",
		"bg": "res://assets/backgrounds/pipeworks_bg_soft.png",
		"tint": Color(0.88, 0.95, 1.0),
		"grade": Color(0.55, 0.35, 0.85, 0.05),
		"platforms": [Rect2(0,664,1280,56), Rect2(560,576,680,20), Rect2(40,488,640,20), Rect2(600,400,640,20), Rect2(40,312,640,20), Rect2(40,224,1200,20)],
		"ladders": [Rect2(1150,576,44,88), Rect2(600,488,44,88), Rect2(620,400,44,88), Rect2(620,312,44,88), Rect2(100,224,44,88)],
		"belts": [[600.0, 1240.0, 400.0, 42.0, Rect2(600, 388, 640, 12)]],
		"burgers": [Vector2(200,630), Vector2(320,630), Vector2(800,542), Vector2(980,542), Vector2(200,454), Vector2(420,454), Vector2(820,366), Vector2(1020,366), Vector2(300,278), Vector2(560,278), Vector2(240,190), Vector2(760,190)],
		"hammers": [Vector2(300,454), Vector2(480,278)],
		"spawn": Vector2(110, 620),
		"barrels": true,
		"barrel_interval": 2.0,
		"barrel_speed": 130,
		"plat_body": Color(0.16, 0.28, 0.30),
		"plat_ground": Color(0.11, 0.20, 0.22),
		"plat_top": Color(0.45, 0.75, 0.72),
		"supply_mid_y": 402.0,
		"supply_boss_y": 314.0,
		"boss": {"kind": "python", "tex": "res://assets/sprites/python.png", "height": 110.0, "hp": 3, "pipes": [300.0, 620.0, 940.0], "surface": 224.0, "hit_range": 58.0},
		"next": "res://scenes/stage6.tscn",
	}
