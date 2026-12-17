extends SceneTree
const Logic = preload("res://scripts/chess_logic.gd")
const Lessons = preload("res://scripts/lessons.gd")
func _init():
	var bad := 0
	for l in Lessons.LESSONS:
		var L = Logic.new()
		if l.has("fen"):
			L.load_fen(l.fen)
		else:
			L.reset()
		if L.turn != (l.side if not l.has("fen") or true else ""):
			pass
		var ok := true
		var note := ""
		for i in l.steps.size():
			var st: Array = l.steps[i]
			var m = L.find_uci(st[0])
			if m == null:
				note = "ILLEGAL step %d %s" % [i, st[0]]
				ok = false
				break
			L.play(m)
			var says_mate: bool = "MATT" in st[1]
			var is_mate: bool = L.status() == "mate"
			if says_mate != is_mate:
				note += " mate-mismatch@%d(%s says=%s is=%s)" % [i, st[0], says_mate, is_mate]
				ok = false
			if L.status() != "" and i < l.steps.size() - 1:
				note += " game-over-early@%d" % i
				ok = false
			if st[1].contains("SCHACH") or st[2].ends_with("+."):
				if not L.in_check(L.turn):
					note += " no-check@%d" % i
		# learner moves the right side?
		var first_learner := -1
		var L2 = Logic.new()
		if l.has("fen"): L2.load_fen(l.fen)
		else: L2.reset()
		print("%-14s %-4s steps=%2d final=%-6s %s %s" % [l.id, l.side, l.steps.size(), L.status(), "OK" if ok else "FAIL", note])
		print("    SAN: ", " ".join(PackedStringArray(L.san_moves)))
		if not ok: bad += 1
	print("FAILED: ", bad)
	quit()
