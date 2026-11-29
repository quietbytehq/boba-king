extends SceneTree
## QA PROBE (v1.0.2 bug hunt): PERSISTENCE, launch B.
## Fresh process, SAME XDG_DATA_HOME as test_qa_persist_a.gd.
## PASS only if the values written by A survived the restart:
## high_score == 777 and music_enabled == false.
## NOTE: the read happens on the first _process frame, NOT in
## _initialize — autoload _ready() (which loads the save file)
## runs after the main-loop script's _initialize, so reading in
## _initialize would see pre-load defaults (a probe artefact
## caught during the v1.0.2 hunt; the file itself was verified
## on disk with the right values after launch A).

var _failed := false
var _done := false

func _check(cond: bool, what: String) -> void:
	if cond:
		print("PASS: ", what)
	else:
		push_error("FAIL: " + what)
		_failed = true

func _process(_delta: float) -> bool:
	if _done:
		return true
	_done = true
	var game = root.get_node("Game")
	_check(int(game.get("high_score")) == 777, "high score persists across launches (high_score=%d)" % int(game.get("high_score")))
	_check(bool(game.get("music_enabled")) == false, "music setting persists across launches (music_enabled=%s)" % str(game.get("music_enabled")))
	print("RESULT: ", "FAIL" if _failed else "PASS")
	quit(1 if _failed else 0)
	return true
