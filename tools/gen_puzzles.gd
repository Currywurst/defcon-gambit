extends SceneTree
## Generates tactics puzzles with Stockfish: plays slightly randomised self-play games and keeps
## positions where the side to move has exactly one clearly winning move (or a forced mate).
## Usage: godot --headless --path . --script tools/gen_puzzles.gd  (env SEED, COUNT, OUT, SF)
## Output: one JSON object per line {fen, moves, kind, rating}.

const Logic = preload("res://scripts/chess_logic.gd")

var pipe: FileAccess

func _init() -> void:
	var sf := OS.get_environment("SF")
	if sf == "":
		sf = "/opt/homebrew/bin/stockfish"
	var r := OS.execute_with_pipe(sf, [])
	pipe = r["stdio"]
	send("uci")
	send("setoption name Threads value 1")
	send("setoption name Hash value 32")
	send("setoption name MultiPV value 2")
	send("isready")
	wait_for("readyok")
	seed(int(OS.get_environment("SEED")) if OS.get_environment("SEED") != "" else 1)
	var want := int(OS.get_environment("COUNT")) if OS.get_environment("COUNT") != "" else 50
	var out_path := OS.get_environment("OUT")
	var out := FileAccess.open(out_path, FileAccess.WRITE)
	var seen := {}
	var found := 0
	var games := 0
	while found < want:
		games += 1
		var lg: RefCounted = Logic.new()
		lg.reset()
		var prev_eval := 0     # eval of the previous position, from ITS side to move
		var cooldown := 0
		var lopsided := 0
		for ply in 110:
			if lg.status() != "":
				break
			var fen := fen_of(lg)
			var a := analyse(lg.uci_moves, 11)
			if a.is_empty():
				break
			var best: Dictionary = a[0]
			var second: Dictionary = a[1] if a.size() > 1 else {}
			lopsided = lopsided + 1 if absi(score(best)) > 700 else 0
			if lopsided > 3:
				break       # decided game: start a new one
			cooldown -= 1
			if ply >= 12 and cooldown <= 0 and not seen.has(fen) and absi(material_diff(lg)) <= 300:
				var p := puzzle_from(lg, fen, best, second, prev_eval)
				if not p.is_empty():
					cooldown = 8
				if not p.is_empty():
					seen[fen] = true
					out.store_line(JSON.stringify(p))
					out.flush()
					found += 1
					print("PUZZLE %d/%d %s %s" % [found, want, p.kind, fen])
					if found >= want:
						break
			prev_eval = score(best)
			# choose the move to play: early random, later mostly best with occasional mistakes
			var mv := str(best.pv[0])
			if ply < 6:
				var legal: Array = lg.legal()
				mv = lg.uci(legal.pick_random())
			elif randf() < 0.28 and not second.is_empty():
				mv = str(second.pv[0])
			elif randf() < 0.06:
				mv = lg.uci(lg.legal().pick_random())
			var m = lg.find_uci(mv)
			if m == null:
				break
			lg.play(m)
	print("DONE games=%d puzzles=%d" % [games, found])
	send("quit")
	quit()

func puzzle_from(lg: RefCounted, fen: String, best: Dictionary, second: Dictionary, prev_eval: int) -> Dictionary:
	var pv: Array = best.pv
	# forced mate in 1-3 where the alternative is no equally fast mate
	if best.has("mate") and int(best.mate) > 0 and int(best.mate) <= 3:
		var n := int(best.mate)
		if second.has("mate") and int(second.mate) > 0 and int(second.mate) <= n:
			return {}
		if pv.size() < 2 * n - 1 or absi(prev_eval) > 600:
			return {}
		return {"fen": fen, "moves": pv.slice(0, 2 * n - 1), "kind": "mate%d" % n, "rating": [0, 900, 1300, 1700][n]}
	# the opponent just blundered: balanced before, now one move wins at least ~3 pawns
	if best.has("cp") and int(best.cp) >= 250 and absi(prev_eval) <= 200:
		var alt := score(second) if not second.is_empty() else -9999
		if int(best.cp) - alt >= 220 and alt < 120:
			var mv = lg.find_uci(str(pv[0]))
			if mv == null:
				return {}
			return {"fen": fen, "moves": [pv[0]], "kind": "win", "rating": 1100 + mini(600, (int(best.cp) - 300) / 2)}
	return {}

func score(d: Dictionary) -> int:
	if d.has("mate"):
		return 10000 - absi(int(d.mate)) * 10 if int(d.mate) > 0 else -10000 + absi(int(d.mate)) * 10
	return int(d.get("cp", 0))

func analyse(moves: Array, depth: int) -> Array:
	send("position startpos" + (" moves " + " ".join(PackedStringArray(moves)) if not moves.is_empty() else ""))
	send("go depth %d" % depth)
	var lines := {}
	while true:
		var line := pipe.get_line().strip_edges()
		if line.begins_with("bestmove"):
			break
		if line.begins_with("info") and " multipv " in line and " pv " in line:
			var parts := line.split(" ")
			var d := {}
			var j := 1
			var idx := 1
			while j < parts.size():
				var t := parts[j]
				if t == "multipv":
					idx = int(parts[j + 1]); j += 2
				elif t == "score":
					d["cp" if parts[j + 1] == "cp" else "mate"] = int(parts[j + 2]); j += 3
				elif t == "pv":
					d.pv = Array(parts.slice(j + 1)); break
				else:
					j += 1
			if d.has("pv"):
				lines[idx] = d
	var res := []
	for i in [1, 2]:
		if lines.has(i):
			res.append(lines[i])
	return res

func fen_of(lg: RefCounted) -> String:
	var rows := []
	for r in range(7, -1, -1):
		var row := ""
		var empty := 0
		for f in 8:
			var p: String = lg.board[r * 8 + f]
			if p == "":
				empty += 1
			else:
				if empty > 0:
					row += str(empty); empty = 0
				var ch := p[1]
				row += ch if p[0] == "w" else ch.to_lower()
		if empty > 0:
			row += str(empty)
		rows.append(row)
	var cs := ""
	for k in ["K", "Q", "k", "q"]:
		if lg.castle.get(k, false):
			cs += k
	return "%s %s %s %s %d %d" % ["/".join(PackedStringArray(rows)), lg.turn, cs if cs != "" else "-", Logic.sq_name(lg.ep) if lg.ep >= 0 else "-", lg.half, lg.full]

func send(c: String) -> void:
	pipe.store_string(c + "\n")
	pipe.flush()

func wait_for(tok: String) -> void:
	while true:
		if pipe.get_line().strip_edges().begins_with(tok):
			return

func material_diff(lg: RefCounted) -> int:
	return int(lg.material("w")) - int(lg.material("b"))
