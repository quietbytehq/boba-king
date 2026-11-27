extends Node2D
## v1.0.0: THE ENDING — Madhu is free. A composed celebration screen
## over the fortress backdrop: Madhu bouncing happily between Nugget
## and Wajo, hearts in the air, the final score, and a press-any-key
## back to the start screen.

var _press: Label
var _t: float = 0.0
var _done: bool = false
var _madhu: Sprite2D

func _ready() -> void:
	var bg := Sprite2D.new()
	bg.texture = load("res://assets/backgrounds/fortress_bg.png")
	bg.centered = false
	bg.modulate = Color(0.9, 0.9, 1.0)
	add_child(bg)
	var shade := ColorRect.new()
	shade.color = Color(0.05, 0.02, 0.12, 0.25)
	shade.size = Vector2(1280, 720)
	add_child(shade)
	var title := Game.display_label("MADHU IS FREE!", 84, Color(1.0, 0.62, 0.66))
	title.name = "EndingTitle"
	title.position = Vector2(190, 90)
	title.size = Vector2(900, 110)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(title)
	var sub := Game.display_label("KING BOBA IS BEATEN — THE FACTORY IS SAFE", 30, Color(1.0, 0.9, 0.5))
	sub.position = Vector2(190, 205)
	sub.size = Vector2(900, 40)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(sub)
	# the cast, celebrating on the rooftop
	_madhu = Sprite2D.new()
	_madhu.name = "MadhuFree"
	_madhu.texture = load("res://assets/sprites/madhu_free.png")
	_madhu.scale = Vector2.ONE * (150.0 / float(_madhu.texture.get_height()))
	_madhu.position = Vector2(640, 430)
	add_child(_madhu)
	var nug := Sprite2D.new()
	nug.name = "Nugget"
	nug.texture = load("res://assets/sprites/nugget_idle.png")
	nug.scale = Vector2.ONE * (170.0 / float(nug.texture.get_height()))
	nug.position = Vector2(430, 445)
	add_child(nug)
	var waj := Sprite2D.new()
	waj.name = "Wajo"
	waj.texture = load("res://assets/sprites/wajo.png")
	waj.scale = Vector2.ONE * (175.0 / float(waj.texture.get_height()))
	waj.position = Vector2(855, 442)
	add_child(waj)
	# floor line for the celebration
	var floor_rect := ColorRect.new()
	floor_rect.color = Color(0.10, 0.06, 0.18, 0.55)
	floor_rect.position = Vector2(240, 520)
	floor_rect.size = Vector2(800, 10)
	add_child(floor_rect)
	var score := Game.chunky_label("FINAL SCORE  %06d" % Game.last_score, 34, Color(1.0, 0.9, 0.5))
	score.name = "FinalScore"
	score.position = Vector2(390, 556)
	score.size = Vector2(500, 42)
	score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(score)
	var thanks := Game.chunky_label("THANKS FOR PLAYING!", 26, Color(0.85, 0.95, 1.0))
	thanks.position = Vector2(390, 606)
	thanks.size = Vector2(500, 34)
	thanks.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(thanks)
	_press = Game.display_label("PRESS ANY KEY", 22, Color(1.0, 0.85, 0.35))
	_press.position = Vector2(490, 664)
	_press.size = Vector2(300, 30)
	_press.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_press)
	# floating hearts over Madhu
	for i in 4:
		var heart := Sprite2D.new()
		heart.texture = load("res://assets/icons/heart.png")
		heart.scale = Vector2.ONE * (30.0 / heart.texture.get_height())
		heart.position = Vector2(575.0 + i * 44.0, 330)
		add_child(heart)
		var ht := create_tween().set_loops()
		ht.tween_property(heart, "position:y", 300.0 - i * 8.0, 1.2 + i * 0.17)
		ht.tween_property(heart, "position:y", 330.0, 1.2 + i * 0.17)
	Game.play_music(self, "music_main", -6.0)
	Game.play_sfx(self, "sfx_clear", -3.0)

func _process(delta: float) -> void:
	_t += delta
	if _press:
		_press.modulate.a = 0.35 + 0.65 * (0.5 + 0.5 * sin(_t * 2.6))
	if _madhu:
		_madhu.position.y = 430.0 - absf(sin(_t * 3.4)) * 26.0

func _unhandled_input(event: InputEvent) -> void:
	if _done:
		return
	var pressed: bool = (event is InputEventKey and event.pressed and not event.echo) \
		or (event is InputEventMouseButton and event.pressed) \
		or (event is InputEventJoypadButton and event.pressed)
	if pressed:
		_done = true
		get_tree().change_scene_to_file("res://scenes/start_screen.tscn")
