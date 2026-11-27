extends JourneyStage
## Stage 4 v1.0.0: "Harbor Docks" — sunset harbour; Pincha's armoured front turns hammer hits — strike from behind or above.
## A thin config over scripts/journey_stage.gd (shared framework).

func _cfg() -> Dictionary:
	return {
		"num": 4,
		"name": "Harbor Docks",
		"boss_name": "PINCHA THE COCONUT CRAB",
		"bg": "res://assets/backgrounds/harbor_bg_soft.png",
		"tint": Color(0.97, 0.94, 1.0),
		"grade": Color(0.55, 0.35, 0.85, 0.05),
		"platforms": [Rect2(0,664,1280,56), Rect2(520,576,720,20), Rect2(40,488,700,20), Rect2(520,400,720,20), Rect2(40,312,700,20), Rect2(40,224,1200,20)],
		"ladders": [Rect2(1150,576,44,88), Rect2(690,488,44,88), Rect2(540,400,44,88), Rect2(690,312,44,88), Rect2(100,224,44,88)],
		"belts": [[680.0, 1240.0, 664.0, 55.0, Rect2(680, 664, 560, 16)]],
		"burgers": [Vector2(200,630), Vector2(320,630), Vector2(760,542), Vector2(900,542), Vector2(200,454), Vector2(420,454), Vector2(760,366), Vector2(980,366), Vector2(300,278), Vector2(620,278), Vector2(240,190), Vector2(700,190)],
		"hammers": [Vector2(600,454), Vector2(420,278)],
		"spawn": Vector2(110, 620),
		"barrels": true,
		"barrel_interval": 2.1,
		"barrel_speed": 125,
		"plat_body": Color(0.35, 0.22, 0.12),
		"plat_ground": Color(0.28, 0.17, 0.09),
		"plat_top": Color(0.85, 0.60, 0.30),
		"supply_mid_y": 402.0,
		"supply_boss_y": 314.0,
		"boss": {"kind": "pincha", "tex": "res://assets/sprites/pincha.png", "height": 96.0, "hp": 3, "x0": 200.0, "x1": 760.0, "surface": 224.0, "speed": 85.0, "hit_range": 66.0},
		"next": "res://scenes/stage5.tscn",
	}
