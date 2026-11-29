extends SceneTree
## QA PROBE (v1.0.2 bug hunt): PERSISTENCE, launch A.
## Run with a SHARED isolated XDG_DATA_HOME, immediately before
## test_qa_persist_b.gd in the same environment:
##   Game.submit_score(777)  -> high_score should become 777
##   Game.set_music_enabled(false)
## B (a separate fresh process) must read both values back.

func _initialize() -> void:
	var game = root.get_node("Game")
	game.submit_score(777)
	game.set_music_enabled(false)
	print("PERSIST A wrote: high_score=", game.get("high_score"), " music_enabled=", game.get("music_enabled"))
	quit(0)
