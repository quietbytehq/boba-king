extends Node2D
## Story intro v1.0.0: TWO finished comic pages (the ransom story,
## lettered by hand in the concepts pass — used AS-IS, never re-lettered):
## page 1 — King Boba demands a ransom Madhu cannot pay and kidnaps her
## by helicopter; page 2 — Wajo tells Nugget, the chase through the
## gang's stages begins. Any key advances page 1 -> page 2 -> Stage 1;
## Esc skips straight to Stage 1. M stays music-only (the Game autoload
## handles M in _input and marks it handled before it reaches here).
## Pages are 1920x1280 (3:2) on a 1280x720 (16:9) screen: CONTAIN-fit
## (whole page visible, dark bands at the sides) so every panel and
## callout is fully on screen — never cover-cropped.
## The old 5-panel slideshow (Golden Gear / saw plot) is RETIRED.

const PAGES: Array[String] = [
	"res://assets/sprites/story_page1.png",
	"res://assets/sprites/story_page2.png",
]

var page_index: int = 0
var _page_sprite: Sprite2D
var _prompt: Label
var _counter: Label
var _blink_t: float = 0.0
var _done: bool = false

func _ready() -> void:
	var back := ColorRect.new()
	back.color = Color(0.05, 0.03, 0.10, 1.0)
	back.size = Vector2(1280, 720)
	add_child(back)
	_page_sprite = Sprite2D.new()
	_page_sprite.name = "StoryPage"
	_page_sprite.centered = false
	add_child(_page_sprite)
	_counter = Game.display_label("", 20, Color(1.0, 0.85, 0.35))
	_counter.name = "StoryCounter"
	_counter.position = Vector2(24, 14)
	add_child(_counter)
	_prompt = Game.display_label("PRESS ANY KEY ▸", 20, Color(1.0, 0.85, 0.35))
	_prompt.name = "PressAnyKey"
	_prompt.position = Vector2(1010, 678)
	_prompt.size = Vector2(246, 28)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_prompt)
	var skip := Game.display_label("ESC / SKIP ▸", 18, Color(1.0, 0.85, 0.35))
	skip.position = Vector2(24, 678)
	add_child(skip)
	_show_page(0)
	Game.play_sfx(self, "sfx_stinger", -4.0)

func _show_page(idx: int) -> void:
	page_index = idx
	var tex := load(PAGES[idx]) as Texture2D
	_page_sprite.texture = tex
	# contain-fit: scale so the WHOLE page fits inside 1280x720
	var k := minf(1280.0 / float(tex.get_width()), 720.0 / float(tex.get_height()))
	_page_sprite.scale = Vector2.ONE * k
	_page_sprite.position = Vector2(
		(1280.0 - float(tex.get_width()) * k) * 0.5,
		(720.0 - float(tex.get_height()) * k) * 0.5)
	_counter.text = "STORY  %d / %d" % [idx + 1, PAGES.size()]

func advance_page() -> void:
	if _done:
		return
	if page_index + 1 < PAGES.size():
		_show_page(page_index + 1)
		Game.play_sfx(self, "sfx_stinger", -4.0)
	else:
		_to_stage()

func _process(delta: float) -> void:
	_blink_t += delta
	if _prompt:
		_prompt.modulate.a = 0.35 + 0.65 * (0.5 + 0.5 * sin(_blink_t * 2.6))

func _unhandled_input(event: InputEvent) -> void:
	if _done:
		return
	var pressed: bool = (event is InputEventKey and event.pressed and not event.echo) \
		or (event is InputEventMouseButton and event.pressed) \
		or (event is InputEventJoypadButton and event.pressed)
	if not pressed:
		return
	if event.is_action_pressed("pause_game"):
		_to_stage()
		return
	advance_page()

func _to_stage() -> void:
	_done = true
	get_tree().change_scene_to_file("res://scenes/stage1.tscn")
