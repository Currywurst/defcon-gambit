extends SceneTree
const Logic = preload("res://scripts/chess_logic.gd")
var L

func perft(d: int) -> int:
	if d == 0:
		return 1
	var n := 0
	var snap = L.snapshot()
	for m in L.legal().duplicate():
		L.apply(m)
		n += perft(d - 1)
		L.restore(snap)
	return n

func load_fen(fen: String) -> void:
	var parts := fen.split(" ")
	L.board.fill("")
	var r := 7
	var f := 0
	for ch in parts[0]:
		if ch == "/":
			r -= 1
			f = 0
		elif ch.is_valid_int():
			f += int(ch)
		else:
			L.board[r * 8 + f] = ("w" if ch == ch.to_upper() else "b") + ch.to_upper()
			f += 1
	L.turn = parts[1]
	for c in ["K", "Q", "k", "q"]:
		L.castle[c] = c in parts[2]
	L.ep = -1 if parts[3] == "-" else L.name_sq(parts[3])
	L._cache_valid = false

func _init():
	L = Logic.new()
	L.reset()
	for d in [1, 2, 3, 4]:
		print("start d%d = %d" % [d, perft(d)])
	load_fen("r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1")
	for d in [1, 2, 3]:
		print("kiwipete d%d = %d" % [d, perft(d)])
	load_fen("8/2p5/3p4/KP5r/1R3p1k/8/4P1P1/8 w - - 0 1")
	for d in [1, 2, 3, 4]:
		print("pos3 d%d = %d" % [d, perft(d)])
	L.reset()
	for u in ["e2e4", "e7e5", "g1f3", "b8c6", "f1b5", "a7a6", "b5c6", "d7c6", "e1g1"]:
		L.play(L.find_uci(u))
	print(" ".join(PackedStringArray(L.san_moves)))
	quit()
