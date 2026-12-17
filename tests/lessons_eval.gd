extends SceneTree
const Logic = preload("res://scripts/chess_logic.gd")
const Lessons = preload("res://scripts/lessons.gd")
const Eng = preload("res://scripts/engine.gd")
var e
var idx := 0
var last := [0, 0]
var todo := []
func _init():
	e = Eng.new()
	root.add_child(e)
	e.start()
	e.info.connect(func(cp, mate): last = [cp, mate])
	e.bestmove.connect(_done)
	for l in Lessons.LESSONS:
		var L = Logic.new()
		if l.has("fen"): L.load_fen(l.fen)
		else: L.reset()
		for st in l.steps: L.play(L.find_uci(st[0]))
		if L.status() == "":
			todo.append([l.id, L.uci_moves.duplicate(), l.get("fen", ""), L.turn])
	_next()
func _next():
	if idx >= todo.size():
		quit()
		return
	var t = todo[idx]
	e.go(t[1], 700, "eval", t[2])
func _done(_k, best):
	var t = todo[idx]
	var cp: int = last[0] if t[3] == "w" else -last[0]
	var mate: int = last[1] if t[3] == "w" else -last[1]
	print("%-14s eval(white)=%+.2f mate=%d best=%s" % [t[0], cp / 100.0, mate, best])
	idx += 1
	_next()
