extends Node
## Talks to Stockfish over UCI through a pipe; a background thread reads its output.

signal bestmove(kind: String, uci: String)
signal info(cp: int, mate: int)
signal analysis(d: Dictionary)   ## depth, seldepth, nodes, nps, time, cp, mate, pv (uci list)
signal searching(moves: Array)

const PATHS := ["/opt/homebrew/bin/stockfish", "/usr/local/bin/stockfish", "/usr/bin/stockfish", "/usr/games/stockfish"]

var available := false
var path_used := ""
var busy := false
var kind := ""
var _pipe: FileAccess
var _pid := -1
var _thread: Thread
var _quit := false

func start() -> bool:
	var path := ""
	# the downloadable builds ship Stockfish next to the game; fall back to an installed one
	var here := OS.get_executable_path().get_base_dir()
	var bundled := [here.path_join("stockfish/stockfish.exe"), here.path_join("stockfish/stockfish"),
		here.path_join("../Resources/stockfish/stockfish")]
	for p in bundled + PATHS:
		if FileAccess.file_exists(p):
			path = p
			break
	if path == "":
		return false
	path_used = path
	var r := OS.execute_with_pipe(path, [])
	if r.is_empty():
		return false
	_pipe = r["stdio"]
	_pid = int(r["pid"])
	_thread = Thread.new()
	_thread.start(_reader)
	send("uci")
	send("setoption name Threads value 2")
	send("setoption name Hash value 128")
	send("isready")
	available = true
	return true

func send(cmd: String) -> void:
	if _pipe:
		_pipe.store_string(cmd + "\n")
		_pipe.flush()

func _reader() -> void:
	while not _quit:
		var line := _pipe.get_line()
		if line == "" and _pipe.get_error() != OK:
			break
		if line != "":
			call_deferred("_on_line", line.strip_edges())

func _on_line(line: String) -> void:
	if line.begins_with("bestmove"):
		var parts := line.split(" ")
		busy = false
		var k := kind
		kind = ""
		bestmove.emit(k, parts[1] if parts.size() > 1 else "")
	elif line.begins_with("info") and " score " in line and " pv " in line:
		var parts := line.split(" ")
		var d := {"pv": []}
		var j := 1
		while j < parts.size():
			var t := parts[j]
			if t in ["depth", "seldepth", "nodes", "nps", "time", "hashfull"] and j + 1 < parts.size():
				d[t] = int(parts[j + 1])
				j += 2
			elif t == "score" and j + 2 < parts.size():
				d["cp" if parts[j + 1] == "cp" else "mate"] = int(parts[j + 2])
				j += 3
			elif t == "pv":
				d.pv = Array(parts.slice(j + 1))
				break
			else:
				j += 1
		analysis.emit(d)
		var i := parts.find("score")
		if i >= 0 and i + 2 < parts.size():
			if parts[i + 1] == "cp":
				info.emit(int(parts[i + 2]), 0)
			elif parts[i + 1] == "mate":
				info.emit(0, int(parts[i + 2]))

func set_elo(elo: int) -> void:
	if elo >= 3190:
		send("setoption name UCI_LimitStrength value false")
	else:
		send("setoption name UCI_LimitStrength value true")
		send("setoption name UCI_Elo value %d" % elo)

func new_game() -> void:
	if busy:
		send("stop")
	send("ucinewgame")
	send("isready")

func go(moves: Array, movetime_ms: int, request_kind: String, fen := "") -> void:
	if busy:
		return
	busy = true
	kind = request_kind
	searching.emit(moves)
	var pos := "position " + ("fen " + fen if fen != "" else "startpos")
	if moves.is_empty():
		send(pos)
	else:
		send(pos + " moves " + " ".join(PackedStringArray(moves)))
	send("go movetime %d" % movetime_ms)

func cancel() -> void:
	if busy:
		kind = "ignore"
		send("stop")

func _exit_tree() -> void:
	_quit = true
	if available:
		send("quit")
		if _thread and _thread.is_started():
			_thread.wait_to_finish()
