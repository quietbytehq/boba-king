extends JourneyStage
## Stage 9 v1.0.0: "Jungle Gate" — ruins and torches; Golu is a mini-Boba — chest-beats, mini-barrels and a ground-paw charge. HP 5.
## A thin config over scripts/journey_stage.gd (shared framework).

func _cfg() -> Dictionary:
	return {
		"num": 9,
		"name": "Jungle Gate",
		"boss_name": "GOLU THE GUARD GORILLA",
		"bg": "res://assets/backgrounds/jungle_bg_soft.png",
		"tint": Color(0.93, 0.99, 0.93),
		"grade": Color(0.55, 0.35, 0.85, 0.05),
		"platforms": [Rect2(0,664,1280,56), Rect2(40,576,720,20), Rect2(540,488,700,20), Rect2(40,400,720,20), Rect2(540,312,700,20), Rect2(40,224,1200,20)],
		"ladders": [Rect2(100,576,44,88), Rect2(620,488,44,88), Rect2(620,400,44,88), Rect2(620,312,44,88), Rect2(1150,224,44,88)],
		"belts": [[680.0, 1240.0, 664.0, 55.0, Rect2(680, 664, 560, 16)]],
		"burgers": [Vector2(200,630), Vector2(320,630), Vector2(240,542), Vector2(420,542), Vector2(760,454), Vector2(980,454), Vector2(240,366), Vector2(460,366), Vector2(760,278), Vector2(1020,278), Vector2(300,190), Vector2(620,190)],
		"hammers": [Vector2(880,454), Vector2(240,366)],
		"spawn": Vector2(110, 620),
		"barrels": true,
		"barrel_interval": 1.7,
		"barrel_speed": 150,
		"plat_body": Color(0.25, 0.32, 0.16),
		"plat_ground": Color(0.18, 0.24, 0.11),
		"plat_top": Color(0.75, 0.85, 0.40),
		"supply_mid_y": 402.0,
		"supply_boss_y": 314.0,
		"boss": {"kind": "golu", "hp": 5, "surface": 224.0, "home_x": 800.0, "hit_range": 74.0},
		"next": "res://scenes/stage10.tscn",
	}
