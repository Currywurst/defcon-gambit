extends Node
## Post-game analysis with its own Stockfish process (so HELIOS keeps his): evaluates every
## position of a game, then classifies each move by how much it lost.

const Engine3 = preload("res://scripts/engine.gd")

signal progress(done: int, total: int)

var eng: Node
var _last := {}
var _done := false
var running := false
var cancelled := false

func _ensure() -> bool:
	if eng == null:
		eng = Engine3.new()
		add_child(eng)
		if not eng.start():
			return false
		eng.analysis.connect(func(d): _last = d)
		eng.bestmove.connect(func(_k, u):
			_last["best"] = u
			_done = true)
		eng.send("setoption name UCI_LimitStrength value false")
	return eng.available

## Returns {"evals": [white-relative centipawns per position], "best": [uci per position]}
## or {} if no engine is available. Position i = after i moves.
func run(start_fen: String, moves: Array, ms_per_position := 250) -> Dictionary:
	if not _ensure():
		return {}
	running = true
	cancelled = false
	var evals := []
	var best := []
	var first_turn := start_fen.split(" ")[1] if start_fen != "" else "w"
	for i in moves.size() + 1:
		if cancelled:
			break
		_last = {}
		_done = false
		eng.go(moves.slice(0, i), ms_per_position, "analysis", start_fen)
		while not _done:
			await get_tree().process_frame
		var stm := first_turn if i % 2 == 0 else ("b" if first_turn == "w" else "w")
		var cp := 0
		if _last.has("mate"):
			var m := int(_last.mate)
			cp = 1000 if m > 0 else -1000
		else:
			cp = clampi(int(_last.get("cp", 0)), -1000, 1000)
		if _last.is_empty() or (not _last.has("cp") and not _last.has("mate")):
			# no move left (mate / stalemate): keep the previous verdict
			cp = 0 if evals.is_empty() else (evals[-1] if stm == "w" else -evals[-1])
		evals.append(cp if stm == "w" else -cp)
		best.append(str(_last.get("best", "")))
		progress.emit(i + 1, moves.size() + 1)
	running = false
	return {"evals": evals, "best": best}

## Loss of move i (0-based) from the mover's view, plus a category.
static func classify(evals: Array, i: int, mover: String) -> Dictionary:
	var before: int = evals[i]
	var after: int = evals[i + 1]
	if mover == "b":
		before = -before
		after = -after
	var loss := before - after
	var cat := ""
	# a still completely winning position is no mistake, nor is one that was already lost
	if before >= 600 and after >= 400:
		loss = 0
	if before <= -600:
		loss = 0
	if loss >= 300:
		cat = "Patzer"
	elif loss >= 150:
		cat = "Fehler"
	elif loss >= 70:
		cat = "Ungenauigkeit"
	return {"loss": loss, "cat": cat, "before": before, "after": after}

func _exit_tree() -> void:
	if eng and eng.busy:
		eng.cancel()
