extends SceneTree
## Plays random games and compares, in every position, our legal moves with Stockfish's
## ("go perft 1"). Also checks that mate/stalemate is reported exactly when no move exists.
const Logic = preload("res://scripts/chess_logic.gd")
var pipe: FileAccess

func sf_moves(moves: Array) -> Array:
	pipe.store_string("position startpos" + (" moves " + " ".join(PackedStringArray(moves)) if not moves.is_empty() else "") + "\ngo perft 1\n")
	pipe.flush()
	var out := []
	while true:
		var l := pipe.get_line().strip_edges()
		if l.begins_with("Nodes searched"):
			break
		if ":" in l and l.length() <= 12:
			out.append(l.get_slice(":", 0))
	out.sort()
	return out

func _initialize() -> void:
	var r := OS.execute_with_pipe("/opt/homebrew/bin/stockfish", [])
	pipe = r["stdio"]
	var games := int(OS.get_environment("GAMES")) if OS.get_environment("GAMES") != "" else 200
	var L = Logic.new()
	var positions := 0
	var bad := 0
	var stats := {"mate": 0, "stalemate": 0, "castle": 0, "ep": 0, "promo": 0}
	seed(12345)
	for g in games:
		L.reset()
		for ply in 250:
			var ours := []
			for m in L.legal():
				ours.append(L.uci(m))
			ours.sort()
			var theirs := sf_moves(L.uci_moves)
			positions += 1
			if ours != theirs:
				bad += 1
				if bad <= 10:
					print("MISMATCH after ", " ".join(PackedStringArray(L.uci_moves)))
					print("  only ours:   ", ours.filter(func(x): return not x in theirs))
					print("  only stockfish: ", theirs.filter(func(x): return not x in ours))
			var st: String = L.status()
			if ours.is_empty():
				if st != "mate" and st != "stalemate":
					bad += 1
					print("NO MOVES but status=", st)
				stats[st] += 1
				break
			elif st == "mate" or st == "stalemate":
				bad += 1
				print("STATUS ", st, " but moves exist: ", ours.size())
			if st != "":
				break  # draw by rule
			var lm: Array = L.legal()
			# prefer special moves sometimes so they get exercised
			var pick = lm[randi() % lm.size()]
			for m in lm:
				if (m.has("castle") or m.get("ep", false) or m.has("promo")) and randf() < 0.7:
					pick = m
					break
			if pick.has("castle"): stats.castle += 1
			if pick.get("ep", false): stats.ep += 1
			if pick.has("promo"): stats.promo += 1
			L.play(pick)
	print("RESULT positions=%d mismatches=%d %s" % [positions, bad, stats])
	pipe.store_string("quit\n")
	pipe.flush()
	quit(0 if bad == 0 else 1)
