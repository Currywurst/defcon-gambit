extends RefCounted
## Complete chess rules: legal move generation, castling, en passant, promotion,
## check/mate/stalemate, 50-move rule, threefold repetition, SAN and UCI notation.
## Squares: index = rank * 8 + file, rank 0 = rank "1", file 0 = file "a".

const N_OFF := [[1, 2], [2, 1], [-1, 2], [-2, 1], [1, -2], [2, -1], [-1, -2], [-2, -1]]
const K_OFF := [[1, 0], [-1, 0], [0, 1], [0, -1], [1, 1], [1, -1], [-1, 1], [-1, -1]]
const B_DIR := [[1, 1], [1, -1], [-1, 1], [-1, -1]]
const R_DIR := [[1, 0], [-1, 0], [0, 1], [0, -1]]
const VALUE := {"P": 100, "N": 320, "B": 330, "R": 500, "Q": 900, "K": 0}

var board: Array = []
var turn := "w"
var castle := {}
var ep := -1
var half := 0
var full := 1
var history: Array = []
var uci_moves: Array = []
var san_moves: Array = []
var rep := {}
var start_fen := ""  ## "" = normal start position
var _legal_cache: Array = []
var _cache_valid := false

func reset() -> void:
	board = []
	board.resize(64)
	board.fill("")
	var back := ["R", "N", "B", "Q", "K", "B", "N", "R"]
	for f in 8:
		board[f] = "w" + back[f]
		board[8 + f] = "wP"
		board[48 + f] = "bP"
		board[56 + f] = "b" + back[f]
	turn = "w"
	castle = {"K": true, "Q": true, "k": true, "q": true}
	ep = -1
	half = 0
	full = 1
	history = []
	uci_moves = []
	san_moves = []
	rep = {}
	_cache_valid = false
	rep[key()] = 1
	start_fen = ""

## Sets up a position from FEN (used for lessons and puzzles).
func load_fen(fen: String) -> void:
	reset()
	var parts := fen.split(" ")
	board.fill("")
	var r := 7
	var f := 0
	for ch in parts[0]:
		if ch == "/":
			r -= 1
			f = 0
		elif ch.is_valid_int():
			f += int(ch)
		else:
			board[r * 8 + f] = ("w" if ch == ch.to_upper() else "b") + ch.to_upper()
			f += 1
	turn = parts[1] if parts.size() > 1 else "w"
	for c in ["K", "Q", "k", "q"]:
		castle[c] = parts.size() > 2 and c in parts[2]
	ep = -1 if parts.size() < 4 or parts[3] == "-" else name_sq(parts[3])
	half = int(parts[4]) if parts.size() > 4 else 0
	full = int(parts[5]) if parts.size() > 5 else 1
	rep = {}
	rep[key()] = 1
	_cache_valid = false
	start_fen = fen
	# captured-piece display counts against the pieces actually on the board
	_init_counts()

var start_counts := {"w": {}, "b": {}}

func _init_counts() -> void:
	for c in ["w", "b"]:
		var d := {"Q": 0, "R": 0, "B": 0, "N": 0, "P": 0}
		for p in board:
			if p != "" and p[0] == c and p[1] != "K":
				d[p[1]] += 1
		start_counts[c] = d

static func other(c: String) -> String:
	return "b" if c == "w" else "w"

static func sq_name(s: int) -> String:
	return "abcdefgh"[s % 8] + str(s / 8 + 1)

static func name_sq(n: String) -> int:
	return "abcdefgh".find(n[0]) + (int(n[1]) - 1) * 8

func key() -> String:
	var k := ""
	for p in board:
		k += p if p != "" else ".."
	k += turn
	for c in ["K", "Q", "k", "q"]:
		k += c if castle[c] else "-"
	return k + str(ep)

# ---------------------------------------------------------------- generation

func _add_pawn(mv: Array, s: int, t: int, promo: bool, extra := {}) -> void:
	if promo:
		for pr in ["Q", "R", "B", "N"]:
			var m := {"from": s, "to": t, "promo": pr}
			m.merge(extra)
			mv.append(m)
	else:
		var m := {"from": s, "to": t}
		m.merge(extra)
		mv.append(m)

func _step(mv: Array, s: int, f: int, r: int, color: String) -> void:
	if f < 0 or f > 7 or r < 0 or r > 7:
		return
	var t := r * 8 + f
	if board[t] == "" or board[t][0] != color:
		mv.append({"from": s, "to": t})

func _slide(mv: Array, s: int, dirs: Array, color: String) -> void:
	for d in dirs:
		var f: int = s % 8 + d[0]
		var r: int = s / 8 + d[1]
		while f >= 0 and f < 8 and r >= 0 and r < 8:
			var t := r * 8 + f
			if board[t] == "":
				mv.append({"from": s, "to": t})
			else:
				if board[t][0] != color:
					mv.append({"from": s, "to": t})
				break
			f += d[0]
			r += d[1]

func pseudo(color: String) -> Array:
	var mv := []
	var enemy := other(color)
	for s in 64:
		var p: String = board[s]
		if p == "" or p[0] != color:
			continue
		var f := s % 8
		var r := s / 8
		match p[1]:
			"P":
				var dir := 1 if color == "w" else -1
				var start := 1 if color == "w" else 6
				var last := 7 if color == "w" else 0
				var r1 := r + dir
				if r1 >= 0 and r1 < 8 and board[r1 * 8 + f] == "":
					_add_pawn(mv, s, r1 * 8 + f, r1 == last)
					if r == start and board[(r + 2 * dir) * 8 + f] == "":
						mv.append({"from": s, "to": (r + 2 * dir) * 8 + f, "double": true})
				for df in [-1, 1]:
					var f2: int = f + df
					if f2 < 0 or f2 > 7 or r1 < 0 or r1 > 7:
						continue
					var t2 := r1 * 8 + f2
					if board[t2] != "" and board[t2][0] == enemy:
						_add_pawn(mv, s, t2, r1 == last)
					elif t2 == ep:
						mv.append({"from": s, "to": t2, "ep": true})
			"N":
				for o in N_OFF:
					_step(mv, s, f + o[0], r + o[1], color)
			"B":
				_slide(mv, s, B_DIR, color)
			"R":
				_slide(mv, s, R_DIR, color)
			"Q":
				_slide(mv, s, B_DIR, color)
				_slide(mv, s, R_DIR, color)
			"K":
				for o in K_OFF:
					_step(mv, s, f + o[0], r + o[1], color)
				if color == "w" and s == 4:
					if castle.K and board[5] == "" and board[6] == "" and board[7] == "wR" \
							and not attacked(4, "b") and not attacked(5, "b") and not attacked(6, "b"):
						mv.append({"from": 4, "to": 6, "castle": "K"})
					if castle.Q and board[3] == "" and board[2] == "" and board[1] == "" and board[0] == "wR" \
							and not attacked(4, "b") and not attacked(3, "b") and not attacked(2, "b"):
						mv.append({"from": 4, "to": 2, "castle": "Q"})
				elif color == "b" and s == 60:
					if castle.k and board[61] == "" and board[62] == "" and board[63] == "bR" \
							and not attacked(60, "w") and not attacked(61, "w") and not attacked(62, "w"):
						mv.append({"from": 60, "to": 62, "castle": "k"})
					if castle.q and board[59] == "" and board[58] == "" and board[57] == "" and board[56] == "bR" \
							and not attacked(60, "w") and not attacked(59, "w") and not attacked(58, "w"):
						mv.append({"from": 60, "to": 58, "castle": "q"})
	return mv

func attacked(sq: int, by: String) -> bool:
	var f := sq % 8
	var r := sq / 8
	var pr := r - (1 if by == "w" else -1)
	if pr >= 0 and pr < 8:
		for df in [-1, 1]:
			var pf: int = f + df
			if pf >= 0 and pf < 8 and board[pr * 8 + pf] == by + "P":
				return true
	for o in N_OFF:
		var nf: int = f + o[0]
		var nr: int = r + o[1]
		if nf >= 0 and nf < 8 and nr >= 0 and nr < 8 and board[nr * 8 + nf] == by + "N":
			return true
	for o in K_OFF:
		var nf: int = f + o[0]
		var nr: int = r + o[1]
		if nf >= 0 and nf < 8 and nr >= 0 and nr < 8 and board[nr * 8 + nf] == by + "K":
			return true
	for pair in [[B_DIR, "B"], [R_DIR, "R"]]:
		for d in pair[0]:
			var nf: int = f + d[0]
			var nr: int = r + d[1]
			while nf >= 0 and nf < 8 and nr >= 0 and nr < 8:
				var p: String = board[nr * 8 + nf]
				if p != "":
					if p == by + pair[1] or p == by + "Q":
						return true
					break
				nf += d[0]
				nr += d[1]
	return false

func king_sq(color: String) -> int:
	return board.find(color + "K")

func in_check(color: String) -> bool:
	var k := king_sq(color)
	return k >= 0 and attacked(k, other(color))

func snapshot() -> Dictionary:
	return {"board": board.duplicate(), "turn": turn, "castle": castle.duplicate(), "ep": ep, "half": half, "full": full}

func restore(s: Dictionary) -> void:
	board = s.board.duplicate()
	turn = s.turn
	castle = s.castle.duplicate()
	ep = s.ep
	half = s.half
	full = s.full
	_cache_valid = false

func apply(m: Dictionary) -> void:
	var p: String = board[m.from]
	var cap: String = board[m.to]
	board[m.to] = p
	board[m.from] = ""
	if m.get("ep", false):
		board[m.to + (-8 if turn == "w" else 8)] = ""
		cap = "xP"
	if m.has("castle"):
		match m.castle:
			"K":
				board[5] = board[7]
				board[7] = ""
			"Q":
				board[3] = board[0]
				board[0] = ""
			"k":
				board[61] = board[63]
				board[63] = ""
			"q":
				board[59] = board[56]
				board[56] = ""
	if m.has("promo"):
		board[m.to] = turn + m.promo
	if p[1] == "K":
		if turn == "w":
			castle.K = false
			castle.Q = false
		else:
			castle.k = false
			castle.q = false
	for corner in [[0, "Q"], [7, "K"], [56, "q"], [63, "k"]]:
		if m.from == corner[0] or m.to == corner[0]:
			castle[corner[1]] = false
	ep = (m.from + m.to) / 2 if m.get("double", false) else -1
	half = 0 if p[1] == "P" or cap != "" else half + 1
	if turn == "b":
		full += 1
	turn = other(turn)
	_cache_valid = false

func legal() -> Array:
	if _cache_valid:
		return _legal_cache
	var out := []
	var me := turn
	var snap := snapshot()
	for m in pseudo(me):
		apply(m)
		if not in_check(me):
			out.append(m)
		restore(snap)
	_legal_cache = out
	_cache_valid = true
	return out

func moves_from(sq: int) -> Array:
	return legal().filter(func(m): return m.from == sq)

# ---------------------------------------------------------------- notation

func uci(m: Dictionary) -> String:
	return sq_name(m.from) + sq_name(m.to) + (str(m.promo).to_lower() if m.has("promo") else "")

func find_uci(u: String):
	if u.length() < 4:
		return null
	var f := name_sq(u.substr(0, 2))
	var t := name_sq(u.substr(2, 2))
	var pr := u.substr(4, 1).to_upper() if u.length() > 4 else ""
	for m in legal():
		if m.from == f and m.to == t and (pr == "" or m.get("promo", "") == pr):
			return m
	return null

func to_san(m: Dictionary) -> String:
	var s := ""
	if m.has("castle"):
		s = "O-O" if m.castle in ["K", "k"] else "O-O-O"
	else:
		var p: String = board[m.from]
		var t := p[1]
		var cap: bool = board[m.to] != "" or m.get("ep", false)
		if t == "P":
			if cap:
				s = "abcdefgh"[m.from % 8] + "x"
			s += sq_name(m.to)
			if m.has("promo"):
				s += "=" + m.promo
		else:
			s = t
			var same_file := false
			var same_rank := false
			var any := false
			for o in legal():
				if o.to == m.to and o.from != m.from and board[o.from] == p:
					any = true
					if o.from % 8 == m.from % 8:
						same_file = true
					if o.from / 8 == m.from / 8:
						same_rank = true
			if any:
				if not same_file:
					s += "abcdefgh"[m.from % 8]
				elif not same_rank:
					s += str(m.from / 8 + 1)
				else:
					s += sq_name(m.from)
			if cap:
				s += "x"
			s += sq_name(m.to)
	var snap := snapshot()
	apply(m)
	if in_check(turn):
		s += "#" if legal().is_empty() else "+"
	restore(snap)
	return s

# ---------------------------------------------------------------- game flow

func play(m: Dictionary) -> String:
	var san := to_san(m)
	history.append(snapshot())
	apply(m)
	uci_moves.append(uci(m))
	san_moves.append(san)
	var k := key()
	rep[k] = int(rep.get(k, 0)) + 1
	return san

func undo() -> bool:
	if history.is_empty():
		return false
	var k := key()
	rep[k] = int(rep.get(k, 1)) - 1
	restore(history.pop_back())
	uci_moves.pop_back()
	san_moves.pop_back()
	return true

func status() -> String:
	if legal().is_empty():
		return "mate" if in_check(turn) else "stalemate"
	if half >= 100:
		return "fifty"
	if int(rep.get(key(), 0)) >= 3:
		return "repetition"
	var minors := 0
	for p in board:
		if p == "" or p[1] == "K":
			continue
		if p[1] in ["N", "B"]:
			minors += 1
		else:
			return ""
	if minors <= 1:
		return "material"
	return ""

func material(color: String) -> int:
	var v := 0
	for p in board:
		if p != "" and p[0] == color:
			v += VALUE[p[1]]
	return v

func captured_by(color: String) -> Array:
	## Pieces of the opponent that `color` has taken, most valuable first.
	var enemy := other(color)
	var start: Dictionary = start_counts[enemy] if start_fen != "" else {"Q": 1, "R": 2, "B": 2, "N": 2, "P": 8}
	var have := {"Q": 0, "R": 0, "B": 0, "N": 0, "P": 0}
	for p in board:
		if p != "" and p[0] == enemy and p[1] != "K":
			have[p[1]] += 1
	var out := []
	for t in ["Q", "R", "B", "N", "P"]:
		for i in max(0, start[t] - have[t]):
			out.append(t)
	return out

# ---------------------------------------------------------------- fallback AI (no Stockfish)

func _eval() -> int:
	var v := material(turn) - material(other(turn))
	for s in [27, 28, 35, 36]:
		if board[s] != "":
			v += 15 if board[s][0] == turn else -15
	return v

func _negamax(depth: int, alpha: int, beta: int) -> int:
	var moves := legal()
	if moves.is_empty():
		return -100000 if in_check(turn) else 0
	if depth == 0:
		return _eval()
	var snap := snapshot()
	for m in moves:
		apply(m)
		var sc := -_negamax(depth - 1, -beta, -alpha)
		restore(snap)
		if sc >= beta:
			return beta
		alpha = maxi(alpha, sc)
	return alpha

func fallback_move():
	var moves := legal().duplicate()
	moves.shuffle()
	var best = null
	var best_sc := -1000000
	var snap := snapshot()
	for m in moves:
		apply(m)
		var sc := -_negamax(1, -1000000, 1000000)
		restore(snap)
		if sc > best_sc:
			best_sc = sc
			best = m
	return best
