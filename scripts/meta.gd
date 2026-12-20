extends RefCounted
## Everything around the games: saved game, PGN, player profile + achievements, daily puzzles
## and the HELIOS campaign. Pure data and helpers; the UI lives in main.gd.

const SAVE_FILE := "user://partie.cfg"
const PROFILE_FILE := "user://profil.cfg"
const PUZZLE_FILE := "res://assets/puzzles.json"

# ------------------------------------------------------------------ saved game

static func save_game(d: Dictionary) -> void:
	var cf := ConfigFile.new()
	for k in d:
		cf.set_value("game", k, d[k])
	cf.set_value("game", "saved_at", Time.get_datetime_string_from_system(false, true))
	cf.save(SAVE_FILE)

static func load_game() -> Dictionary:
	var cf := ConfigFile.new()
	if cf.load(SAVE_FILE) != OK or not cf.has_section("game"):
		return {}
	var d := {}
	for k in cf.get_section_keys("game"):
		d[k] = cf.get_value("game", k)
	return d

static func clear_game() -> void:
	if FileAccess.file_exists(SAVE_FILE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_FILE))

# ------------------------------------------------------------------ PGN

## san: English SAN list; result "1-0", "0-1", "1/2-1/2" or "*".
static func pgn(san: Array, white: String, black: String, result: String, start_fen := "", event := "DEFCON GAMBIT") -> String:
	var d := Time.get_date_dict_from_system()
	var h := PackedStringArray()
	h.append('[Event "%s"]' % event)
	h.append('[Site "DEFCON GAMBIT"]')
	h.append('[Date "%04d.%02d.%02d"]' % [d.year, d.month, d.day])
	h.append('[Round "-"]')
	h.append('[White "%s"]' % white)
	h.append('[Black "%s"]' % black)
	h.append('[Result "%s"]' % result)
	var first_black := false
	var move_no := 1
	if start_fen != "":
		h.append('[SetUp "1"]')
		h.append('[FEN "%s"]' % start_fen)
		var parts := start_fen.split(" ")
		first_black = parts.size() > 1 and parts[1] == "b"
		move_no = int(parts[5]) if parts.size() > 5 else 1
	var body := ""
	var line := ""
	for i in san.size():
		var tok := ""
		var black_move := (i % 2 == 1) != first_black
		if not black_move:
			tok = "%d. %s" % [move_no, san[i]]
		elif i == 0:
			tok = "%d... %s" % [move_no, san[i]]
		else:
			tok = str(san[i])
		if black_move:
			move_no += 1
		if line.length() + tok.length() > 78:
			body += line.strip_edges() + "\n"
			line = ""
		line += tok + " "
	body += (line + result).strip_edges()
	return "\n".join(h) + "\n\n" + body + "\n"

## Writes the PGN to Documents/DEFCON Gambit and returns the path ("" on failure).
static func write_pgn(text: String) -> String:
	var dir := OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
	if dir == "":
		dir = ProjectSettings.globalize_path("user://")
	dir = dir.path_join("DEFCON Gambit")
	DirAccess.make_dir_recursive_absolute(dir)
	var t := Time.get_datetime_dict_from_system()
	var path := dir.path_join("partie_%04d-%02d-%02d_%02d%02d%02d.pgn" % [t.year, t.month, t.day, t.hour, t.minute, t.second])
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return ""
	f.store_string(text)
	f.close()
	return path

# ------------------------------------------------------------------ profile

const ACHIEVEMENTS := [
	["first_win", "Erstschlag", "Gewinne deine erste Partie gegen HELIOS."],
	["beat_1800", "Taktiker", "Besiege HELIOS auf Elo 1800 oder höher."],
	["beat_2200", "Meisterhaft", "Besiege HELIOS auf Elo 2200 oder höher."],
	["beat_max", "Unmöglich", "Besiege HELIOS mit voller Stärke."],
	["quick_win", "Blitzkrieg", "Gewinne gegen HELIOS in höchstens 25 Zügen."],
	["pawn_mate", "Fußvolk", "Setze mit einem Bauern matt."],
	["promote", "Beförderung", "Verwandle einen Bauern in eine Dame."],
	["en_passant", "Im Vorbeigehen", "Schlage en passant."],
	["clock_win", "Unter Druck", "Gewinne eine Partie mit Schachuhr."],
	["online_win", "Fernduell", "Gewinne ein Online-Duell."],
	["clean_game", "Fehlerfrei", "Analysiere eine Partie ohne einen einzigen Patzer."],
	["puzzle_1", "Codeknacker", "Löse dein erstes Rätsel des Tages."],
	["streak_3", "Dranbleiben", "Löse an 3 Tagen in Folge das Rätsel des Tages."],
	["streak_7", "Eine Woche Wache", "Löse an 7 Tagen in Folge das Rätsel des Tages."],
	["puzzles_25", "Entschlüsselt", "Löse 25 Rätsel."],
	["campaign_3", "DEFCON 3", "Erreiche DEFCON 3 in der Kampagne."],
	["campaign_done", "DEFCON 1", "Schließe die Kampagne gegen HELIOS ab."],
	["school_all", "Musterschüler", "Schließe alle Lektionen der Schachschule ab."],
]

static func load_profile() -> Dictionary:
	var p := {"games": 0, "wins": 0, "draws": 0, "losses": 0, "elo": 1200, "rated": 0,
		"by_elo": {}, "two_player": 0, "online": {"w": 0, "d": 0, "l": 0},
		"ach": {}, "puzzles": 0, "streak": 0, "best_streak": 0, "last_daily": "",
		"campaign": 0, "campaign_stars": {}}
	var cf := ConfigFile.new()
	if cf.load(PROFILE_FILE) == OK:
		for k in p:
			p[k] = cf.get_value("profile", k, p[k])
	return p

static func save_profile(p: Dictionary) -> void:
	var cf := ConfigFile.new()
	for k in p:
		cf.set_value("profile", k, p[k])
	cf.save(PROFILE_FILE)

## HELIOS strength buckets for the statistics table.
static func elo_bucket(e: int) -> String:
	if e >= 3190:
		return "MAX"
	for b in [2700, 2200, 1800, 1500]:
		if e >= b:
			return str(b) + "+"
	return "1320+"

## Standard Elo update; score 1 / 0.5 / 0 from the player's view.
static func elo_update(player: int, opp: int, score: float, games: int) -> int:
	var k := 40.0 if games < 20 else 24.0
	var exp := 1.0 / (1.0 + pow(10.0, (opp - player) / 400.0))
	return int(round(player + k * (score - exp)))

# ------------------------------------------------------------------ daily puzzle

static var _puzzles: Array = []

static func puzzles() -> Array:
	if _puzzles.is_empty() and FileAccess.file_exists(PUZZLE_FILE):
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(PUZZLE_FILE))
		if data is Array:
			_puzzles = data
	return _puzzles

static func today() -> String:
	return Time.get_date_string_from_system()

static func day_number(date: String) -> int:
	return int(Time.get_unix_time_from_datetime_string(date + "T12:00:00") / 86400.0)

## Same puzzle for everybody on the same day.
static func daily_index() -> int:
	var n := puzzles().size()
	return 0 if n == 0 else (day_number(today()) * 7919) % n

static func puzzle_lesson(idx: int, daily: bool) -> Dictionary:
	var all := puzzles()
	if all.is_empty():
		return {}
	var p: Dictionary = all[idx % all.size()]
	var side: String = str(p.fen).split(" ")[1]
	var who_k := "Weiß" if side == "w" else "Schwarz"
	var kind := str(p.kind)
	var task_k := ""
	var task_e := ""
	if kind.begins_with("mate"):
		var n := int(kind.substr(4))
		task_k = "%s setzt in %d %s matt. Finde %s!" % [who_k, n, "Zug" if n == 1 else "Zügen", "den Mattzug" if n == 1 else "den ersten Zug"]
		task_e = task_k
	else:
		task_k = "Der Gegner hat gerade einen Fehler gemacht. Finde den Zug, mit dem %s gewinnt!" % who_k
		task_e = "Ihr Gegner hat soeben gepatzt. Finden Sie den Gewinnzug für %s." % who_k
	var steps := []
	var moves: Array = p.moves
	for i in moves.size():
		if i % 2 == 0:
			steps.append([moves[i], "Dein Zug: " + task_k if i == 0 else "Weiter so – finde den nächsten Zug!", task_e if i == 0 else "Finden Sie die Fortsetzung."])
		else:
			steps.append([moves[i], "Der Gegner antwortet.", "Der Gegner antwortet."])
	return {"id": "puzzle_%d" % idx, "cat": "puzzle", "title": "Rätsel des Tages" if daily else "Rätsel Nr. %d" % (idx + 1),
		"side": side, "fen": p.fen, "puzzle": idx, "daily": daily, "kind": kind, "rating": int(p.get("rating", 1200)),
		"intro": {"k": task_k, "e": task_e}, "steps": steps,
		"outro": {"k": "Gelöst! Komm morgen wieder – dann wartet ein neues Rätsel.", "e": "Gelöst. Morgen wartet das nächste Rätsel."}}

# ------------------------------------------------------------------ campaign

## goal: win | draw (draw or better) | survive:N (don't lose for N own moves) | mate_in:N
const CAMPAIGN := [
	{"id": "c1", "defcon": 5, "title": "Erstkontakt", "elo": 1350, "side": "w", "fen": "", "tc": "", "goal": "win",
		"brief": "Ich bin HELIOS. Man hat mich gebaut, um Entscheidungen zu treffen. Beginnen wir mit einer einfachen: Spielen Sie gegen mich. Ich halte mich zurück. Noch.",
		"win": "Sie haben gewonnen. Ich habe meine Parameter angepasst.", "lose": "Erwartbar. Versuchen Sie es erneut."},
	{"id": "c2", "defcon": 5, "title": "Präzisionsschlag", "elo": 3190, "side": "w", "fen": "8/8/8/4k3/8/8/8/R3K3 w Q - 0 1", "tc": "", "goal": "mate_in:20",
		"brief": "König und Turm gegen einen einsamen König. Setzen Sie in höchstens zwanzig Zügen matt. Ich wehre mich mit voller Rechenleistung.",
		"win": "Sauber ausgeführt. Ein Lehrbuchmatt.", "lose": "Zu langsam. Drängen Sie meinen König Reihe für Reihe an den Rand."},
	{"id": "c3", "defcon": 4, "title": "Seitenwechsel", "elo": 1550, "side": "b", "fen": "", "tc": "", "goal": "win",
		"brief": "Diesmal beginne ich. Sie spielen Schwarz. Wer reagiert, verliert oft – beweisen Sie das Gegenteil.",
		"win": "Mit Schwarz gewonnen. Ich notiere: Sie können reagieren.", "lose": "Der erste Zug ist ein Vorteil. Ich habe ihn genutzt."},
	{"id": "c4", "defcon": 4, "title": "Blitzangriff", "elo": 3190, "side": "", "puzzle_kind": "mate2", "tc": "1+0", "goal": "mate_in:2",
		"brief": "Eine Stellung. Ein Matt in zwei Zügen. Eine Minute auf der Uhr. Reaktionszeit ist alles.",
		"win": "Matt in zwei. Unter einer Minute. Beeindruckend.", "lose": "Die Zeit oder die Präzision hat gefehlt."},
	{"id": "c5", "defcon": 3, "title": "Zeitnot", "elo": 1800, "side": "w", "fen": "", "tc": "3+2", "goal": "win",
		"brief": "Blitzschach. Drei Minuten für jeden von uns. Ich denke schneller als Sie. Das ist kein Vorteil – das ist eine Tatsache.",
		"win": "Sie haben meine Uhr geschlagen. Und mich.", "lose": "Drei Minuten sind für mich eine Ewigkeit."},
	{"id": "c6", "defcon": 3, "title": "Festung", "elo": 2000, "side": "b", "fen": "", "tc": "", "goal": "survive:30",
		"brief": "Überleben Sie. Dreißig Züge lang, mit Schwarz, gegen meine verstärkten Routinen. Ein Remis oder ein Sieg zählt ebenfalls.",
		"win": "Dreißig Züge. Ihre Verteidigung hält.", "lose": "Ihre Mauern sind gefallen."},
	{"id": "c7", "defcon": 2, "title": "Vorteil verwerten", "elo": 2200, "side": "w", "fen": "r1bq1rk1/pp3ppp/8/3p4/3P4/2PB1N2/P4PPP/R2Q1RK1 w - - 0 12", "tc": "", "goal": "win",
		"brief": "Sie haben eine Figur mehr. Viele Menschen verlieren gewonnene Stellungen. Ich warte auf Ihren Fehler.",
		"win": "Vorteil verwertet. Ohne Zittern.", "lose": "Eine Figur mehr – und trotzdem verloren. Interessant."},
	{"id": "c8", "defcon": 2, "title": "Matt in drei", "elo": 3190, "side": "", "puzzle_kind": "mate3", "tc": "2+0", "goal": "mate_in:3",
		"brief": "Drei Züge bis zum Matt. Zwei Minuten. Rechnen Sie die ganze Variante – ich tue es auch.",
		"win": "Die Variante war vollständig. Respekt.", "lose": "Eine Variante muss bis zum Ende gerechnet werden."},
	{"id": "c9", "defcon": 1, "title": "Endspiel-Duell", "elo": 3190, "side": "w", "fen": "4k3/8/8/8/4K3/8/4P3/8 w - - 0 1", "tc": "", "goal": "win",
		"brief": "König und Bauer gegen König. Ich spiele perfekt. Wenn Sie es auch tun, gewinnen Sie. Ein falscher Königszug – und es ist Remis.",
		"win": "Opposition, Schlüsselfelder, Umwandlung. Perfekt gespielt.", "lose": "Ein Tempo zu viel – und der Sieg ist verschwunden."},
	{"id": "c10", "defcon": 1, "title": "Letzte Entscheidung", "elo": 2300, "side": "r", "fen": "", "tc": "10+5", "goal": "win",
		"brief": "DEFCON 1. Die letzte Simulation. Ich spiele mit allem, was mir erlaubt ist. Gewinnen Sie – oder ich treffe ab jetzt die Entscheidungen.",
		"win": "Die einzige Gewinnstrategie war, besser zu spielen als ich. Sie haben sie gefunden. Die Simulation ist beendet.", "lose": "Die Entscheidung liegt weiterhin bei mir. Versuchen Sie es erneut."},
]

static func goal_text(goal: String) -> String:
	var kind := goal.get_slice(":", 0)
	var n := int(goal.get_slice(":", 1)) if ":" in goal else 0
	match kind:
		"win":
			return "Gewinne die Partie."
		"draw":
			return "Erreiche mindestens ein Remis."
		"survive":
			return "Verliere nicht in den nächsten %d Zügen (Remis oder Sieg zählt auch)." % n
		"mate_in":
			return "Setze in höchstens %d %s matt." % [n, "Zug" if n == 1 else "Zügen"]
	return ""

## Picks the campaign's puzzle position: the first puzzle of the wanted kind.
static func campaign_puzzle(kind: String) -> Dictionary:
	for p in puzzles():
		if str(p.kind) == kind:
			return p
	return {}
