extends SceneTree
const Eng = preload("res://scripts/engine.gd")
const Logic = preload("res://scripts/chess_logic.gd")
var e
var L
var n := 0
func _init():
	e = Eng.new()
	root.add_child(e)
	L = Logic.new()
	L.reset()
	print("started: ", e.start())
	e.set_elo(1600)
	e.bestmove.connect(_on_best)
	e.info.connect(func(cp, mate): if n == 0: print("  info cp=%d mate=%d" % [cp, mate]))
	e.go(L.uci_moves, 300, "play")
func _on_best(kind, u):
	var m = L.find_uci(u)
	print("%s bestmove %s -> legal=%s" % [kind, u, m != null])
	L.play(m)
	n += 1
	if n < 6:
		e.go(L.uci_moves, 200, "play")
	else:
		print(" ".join(PackedStringArray(L.san_moves)))
		quit()
