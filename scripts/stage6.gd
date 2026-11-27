extends JourneyStage
## Stage 6 v1.0.0: "Highway Depot" — fast belts and a faster beetle; Buggy rides the top belt and RAMS — hammer him between rams.
## A thin config over scripts/journey_stage.gd (shared framework).

func _cfg() -> Dictionary:
	return {
		"num": 6,
		"name": "Highway Depot",
		"boss_name": "BUGGY THE CONVEYOR BEETLE",
		"bg": "res://assets/backgrounds/highway_bg_soft.png",
		"tint": Color(0.97, 0.95, 1.0),
		"grade": Color(0.55, 0.35, 0.85, 0.05),
		"platforms": [Rect2(0,664,1280,56), Rect2(40,576,720,20), Rect2(540,488,700,20), Rect2(40,400,720,20), Rect2(540,312,700,20), Rect2(40,224,1200,20)],
		"ladders": [Rect2(100,576,44,88), Rect2(620,488,44,88), Rect2(620,400,44,88), Rect2(620,312,44,88), Rect2(1150,224,44,88)],
		"belts": [[80.0, 1240.0, 664.0, 55.0, Rect2(80, 664, 1160, 16)], [120.0, 900.0, 224.0, 42.0, Rect2(120, 212, 780, 12)]],
		"burgers": [Vector2(200,630), Vector2(320,630), Vector2(240,542), Vector2(420,542), Vector2(760,454), Vector2(980,454), Vector2(240,366), Vector2(460,366), Vector2(760,278), Vector2(1020,278), Vector2(300,190), Vector2(620,190)],
		"hammers": [Vector2(880,454), Vector2(240,366)],
		"spawn": Vector2(110, 620),
		"barrels": true,
		"barrel_interval": 1.9,
		"barrel_speed": 135,
		"plat_body": Color(0.30, 0.30, 0.34),
		"plat_ground": Color(0.22, 0.22, 0.26),
		"plat_top": Color(0.95, 0.80, 0.35),
		"supply_mid_y": 402.0,
		"supply_boss_y": 314.0,
		"boss": {"kind": "buggy", "tex": "res://assets/sprites/buggy.png", "height": 84.0, "hp": 3, "x0": 140.0, "x1": 900.0, "surface": 224.0, "speed": 175.0, "hit_range": 64.0},
		"next": "res://scenes/stage7.tscn",
	}
