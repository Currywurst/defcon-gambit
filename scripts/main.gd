extends Node3D
## DEFCON GAMBIT – a war-room chess game against HELIOS (Stockfish) with animated battles.

const UI = preload("res://scripts/ui_kit.gd")
const Logic = preload("res://scripts/chess_logic.gd")
const Engine3 = preload("res://scripts/engine.gd")
const Piece = preload("res://scripts/piece.gd")
const Fx = preload("res://scripts/fx.gd")
const Lessons = preload("res://scripts/lessons.gd")
const Net = preload("res://scripts/net.gd")

signal promo_chosen(t: String)

const L_START := ["Ein Spiel mit endlichen Regeln. Ich mag endliche Dinge.", "Zweiunddreißig Figuren. Eine Entscheidung nach der anderen. Beginnen Sie.",
	"Ich habe diese Partie eine Milliarde Mal simuliert. Heute zum ersten Mal mit Ihnen."]
const L_H_CAPT := ["Verluste sind eingeplant.", "Eine Figur weniger. Eine Sorge weniger.", "Statistisch unvermeidlich.", "Das war kein Opfer. Das war Effizienz."]
const L_P_CAPT := ["Interessant.", "Das hatte ich einkalkuliert. Größtenteils.", "Sie lernen. Langsam.", "Ein Treffer. Notiert."]
const L_H_CHECK := ["Schach, Operator.", "Ihr König steht im Freien.", "Schach. Atmen Sie ruhig weiter."]
const L_P_CHECK := ["Schach. Ich sehe es.", "Ein direkter Angriff. Mutig.", "Mein König bleibt ruhig. Ich auch."]
const L_OBS := ["Ich beobachte.", "Bemerkenswert.", "Ein menschlicher Zug. Unvorhersehbar.", "Die Lage verschiebt sich."]
const PIECE_DE := {"N": "S", "B": "L", "R": "T", "Q": "D"}
const GLYPH := {"Q": "♛", "R": "♜", "B": "♝", "N": "♞", "P": "♟"}

var logic: RefCounted
var engine: Node
var pieces := {}
var pieces_root: Node3D
var fx_root: Node3D
var marks: Node3D
var cam: Camera3D
var yaw := 0.0
var pitch := deg_to_rad(52.0)
var dist := 12.0
var cam_pos := Vector3(0, 8, 7)
var cam_look := Vector3.ZERO
var cinematic := false
var shake_amt := 0.0
var dragging := false

var player_color := "w"
var side_pref := "w"
var mode := "ai"
var elo := 1600
var battle_mode := "full"
var busy := false
var thinking := false
var game_active := false
var selected := -1
var targets: Array = []
var last_move: Array = []
var search_turn := "w"
var eval_cp := 0
var eval_mate := 0
var game_id := 0

# move suggestion arrow
var suggest_on := true
var suggest_pending := false
var suggest_ply := -1
var suggest_text := ""
var arrow_root: Node3D
var _arrow_shader: Shader

# performance probe (--perf)
var perf_on := false
var perf_frames: Array = []
var perf_tag := ""
var perf_screens_us := 0
var perf_last_pipe := 0

# settings (user://settings.cfg)
const SETTINGS_FILE := "user://settings.cfg"
var settings := {"rotate": true, "view2d": false, "relay": "public", "url": "", "user": "", "pass": "", "clock": "", "gfx": "auto", "auto_lvl": "hoch", "auto_cap": 0}
var board2d: Control
var arrow_sq := [-1, -1]
var _font2d: Font
var _glyphs_ok := true

# online duel
var net: Node
var net_pending := {}      ## latest state the opponent published
var online_round := 0      ## rematches count up; both sides must agree
var my_rematch := false
var opp_rematch := false
var my_flag := false       ## I lost on time (online)
var end_info := {}         ## last end-of-game modal, rebuilt when the rematch status changes

# chess clock
const TIME_CONTROLS := [["OHNE UHR", ""], ["BLITZ 3+2", "3+2"], ["5+3", "5+3"], ["SCHNELL 10+5", "10+5"], ["15+10", "15+10"]]
var clock := {"w": 0.0, "b": 0.0}   ## remaining milliseconds
var clock_on := false
var clock_inc := 0.0
var clock_box: HBoxContainer
var clock_lbls := {}
# the 3D chess clock on the command table (assets/models/clock.glb, modelled by GPT in Blender)
var clock3d: Node3D
var clock_pivot: Node3D
var clock_disp := {}     ## "w"/"b" -> Label3D on the display windows
var clock_btn := {}      ## "w"/"b" -> [button, cap] meshes
var clock_led := {}      ## "w"/"b" -> StandardMaterial3D of the side lamp
var clock_side := 0.0
var net_status := ""
var online_box: VBoxContainer
var online_status_lbl: Label

# chess school
const PROGRESS_FILE := "user://schachschule.cfg"
var lessons_done := {}
var shot_mode := false

# ---- update check: asks GitHub for the newest release once per start
const RELEASES_API := "https://api.github.com/repos/Currywurst/defcon-gambit/releases/latest"
const RELEASES_PAGE := "https://github.com/Currywurst/defcon-gambit/releases/latest"
var update_ver := ""             ## newer version found on GitHub ("" = none / not checked)
var update_url := RELEASES_PAGE
var update_slot: VBoxContainer   ## place for the notice in the main menu
var lesson := {}
var lesson_step := 0
var lesson_aud := "k"
var lesson_fails := 0
var lesson_prefix := ""
var lesson_card: PanelContainer
var lesson_head: Label
var lesson_text: RichTextLabel

var screen_labels: Array = []
var screen_heads: Array = []
# live Stockfish data for the wall screens
var ana := {}             ## latest info line of the running search
var ana_snap := {}        ## position the search started from
var ana_kind := ""
var ana_pv_san: Array = []
var ana_pv_key := ""
var eval_hist := {}       ## ply -> white-relative eval in pawns
var defcon_label: Label3D
var _screen_t := 0.0
var world_env: Environment
const GFX_LEVELS := ["hoch", "mittel", "niedrig"]
var gfx_level := "hoch"          ## level in use (AUTO may step down)
var _gfx_acc := 0.0
var _gfx_frames := 0
var _gfx_slow := 0
var fps_cap := 0                 ## 0 = display refresh rate, 30 = locked to an even 30 fps

# HUD
var hud: Control
var side_panel: Control
var menu_root: Control
var menu_box: VBoxContainer
var modal_root: Control
var modal_box: VBoxContainer
var promo_root: Control
var status_lbl: Label
var opp_lbl: Label
var think_lbl: Label
var defcon_cells: Array = []
var eval_bar: ProgressBar
var eval_lbl: Label
var helios_lbl: RichTextLabel
var moves_lbl: RichTextLabel
var cap_lbl: RichTextLabel

func _ready() -> void:
	logic = Logic.new()
	logic.reset()
	engine = Engine3.new()
	add_child(engine)
	engine.bestmove.connect(_on_bestmove)
	net = Net.new()
	add_child(net)
	net.status_changed.connect(func(t):
		net_status = t
		if online_status_lbl and is_instance_valid(online_status_lbl):
			online_status_lbl.text = t)
	net.opponent_joined.connect(_on_net_joined)
	_load_settings()
	net.opponent_state.connect(func(st):
		net_pending = st
		_net_try_apply())
	net.opponent_presence.connect(func(_on): _update_hud())
	engine.info.connect(_on_info)
	engine.analysis.connect(_on_analysis)
	engine.searching.connect(func(_m):
		ana = {}
		ana_snap = logic.snapshot()
		ana_snap["ply"] = logic.uci_moves.size()
		ana_kind = engine.kind)
	engine.start()
	_build_world()
	_build_hud()
	_apply_settings()
	_spawn_all()
	_prewarm_fx.call_deferred()
	Sfx.ambient(false)  # no background noise or music
	_show_menu()
	_load_progress()
	var uargs := OS.get_cmdline_user_args()
	if "--engine-check" in uargs:
		await get_tree().create_timer(1.0).timeout
		print("ENGINECHECK available=%s path=%s" % [engine.available, engine.path_used])
		get_tree().quit(0)
		return
	if "--fxcheck" in uargs:
		_fx_check.call_deferred()
		return
	if "--perf" in uargs:
		_perf_run.call_deferred()
		return
	if "--net-host" in uargs or "--net-join" in uargs:
		shot_mode = true
		_net_selftest("--net-host" in uargs)
	elif "--shot" in uargs:
		shot_mode = true
		_autoshot()
	else:
		_check_update()

# ================================================================= world

func _build_world() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.008, 0.012, 0.02)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.25, 0.32, 0.45)
	env.ambient_light_energy = 0.35
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.1
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.ssr_enabled = true
	env.ssr_max_steps = 48
	env.ssao_enabled = true
	env.ssao_intensity = 1.6
	env.fog_enabled = true
	env.fog_light_color = Color(0.04, 0.06, 0.1)
	env.fog_density = 0.012
	we.environment = env
	add_child(we)
	world_env = env

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-58, -35, 0)
	sun.light_energy = 0.75
	sun.light_color = Color(1.0, 0.95, 0.9)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 30.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	add_child(sun)
	var spot := SpotLight3D.new()
	spot.position = Vector3(0, 9, 0)
	spot.rotation_degrees = Vector3(-90, 0, 0)
	spot.spot_angle = 36.0
	spot.spot_range = 16.0
	spot.light_energy = 8.0
	spot.light_color = Color(0.85, 0.92, 1.0)
	spot.shadow_enabled = true
	add_child(spot)
	for side in [[Vector3(0, 2.4, 7.5), Color(0.25, 0.85, 1.0)], [Vector3(0, 2.4, -7.5), Color(1.0, 0.35, 0.12)]]:
		var o := OmniLight3D.new()
		o.position = side[0]
		o.light_color = side[1]
		o.light_energy = 2.2
		o.omni_range = 11.0
		add_child(o)

	cam = Camera3D.new()
	cam.fov = 42.0
	add_child(cam)
	cam.make_current()

	# floor, table, board
	# the war room itself: modelled in Blender (assets/models/warroom.glb), deck at y = -1
	var room: Node3D = load("res://assets/models/warroom.glb").instantiate()
	add_child(room)
	# the room is huge (≈270k triangles); letting it cast shadows doubled the triangles per frame
	for rm_i in room.find_children("*", "MeshInstance3D", true, false):
		(rm_i as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fb := StaticBody3D.new()
	var fcs := CollisionShape3D.new()
	fcs.shape = WorldBoundaryShape3D.new()
	fb.add_child(fcs)
	fb.position.y = -1.0
	add_child(fb)

	# board, frame and command table: modelled in Blender (assets/models/board.glb)
	var board: Node3D = load("res://assets/models/board.glb").instantiate()
	add_child(board)
	for mi in board.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		var bm: Mesh = (mi as MeshInstance3D).mesh
		for si in bm.get_surface_count():
			var sm := bm.surface_get_material(si) as BaseMaterial3D
			if sm and sm.resource_name == "LightSquare":
				var lm := sm.duplicate() as BaseMaterial3D
				lm.albedo_color = lm.albedo_color * Color(0.72, 0.74, 0.78)
				lm.roughness = maxf(lm.roughness, 0.32)
				(mi as MeshInstance3D).set_surface_override_material(si, lm)
	_build_clock3d()
	var floor_ring := MeshInstance3D.new()
	var rm := TorusMesh.new()
	rm.inner_radius = 8.55
	rm.outer_radius = 8.67
	rm.rings = 128
	floor_ring.mesh = rm
	floor_ring.material_override = Fx.glow_mat(Color(0.25, 0.85, 1.0), 2.5)
	floor_ring.position.y = -0.99
	add_child(floor_ring)
	# invisible slab so shattered debris lands on the board
	var bb := StaticBody3D.new()
	var bcs := CollisionShape3D.new()
	var bshape := BoxShape3D.new()
	bshape.size = Vector3(9.1, 0.3, 9.1)
	bcs.shape = bshape
	bb.add_child(bcs)
	bb.position.y = -0.15
	add_child(bb)

	_build_screens()

	pieces_root = Node3D.new()
	add_child(pieces_root)
	fx_root = Node3D.new()
	add_child(fx_root)
	marks = Node3D.new()
	add_child(marks)
	arrow_root = Node3D.new()
	add_child(arrow_root)

func _map_texture(seed_n: int, tint: Color) -> ImageTexture:
	var w := 512
	var h := 256
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.01, 0.025, 0.04))
	for x in range(0, w, 32):
		for y in h:
			img.set_pixel(x, y, Color(tint, 0.18))
	for y in range(0, h, 32):
		for x in w:
			img.set_pixel(x, y, Color(tint, 0.18))
	for seg in UI.LAND:
		var lat: float = 80.0 - 5.0 * seg[0]
		for c in range(seg[1], seg[2] + 1):
			var lon: float = -180.0 + 5.0 * c + 2.5
			for dy in [-1.6, 0.0, 1.6]:
				for dx in [-1.6, 0.0, 1.6]:
					var px := int((lon + dx + 180.0) / 360.0 * w)
					var py := int((85.0 - lat - dy) / 145.0 * h)
					if px >= 0 and px < w - 1 and py >= 0 and py < h - 1:
						img.fill_rect(Rect2i(px, py, 2, 2), Color(tint, 0.75))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_n
	for i in 9:
		var a := Vector2(rng.randf_range(40, 200), rng.randf_range(50, 120))
		var b := Vector2(rng.randf_range(300, 480), rng.randf_range(50, 140))
		if rng.randf() < 0.5:
			var tmp := a
			a = b
			b = tmp
		var col := Color(1.0, 0.3, 0.15) if i % 3 != 0 else Color(0.4, 0.95, 1.0)
		for k in 120:
			var tk := k / 119.0
			var p := a.lerp(b, tk) + Vector2(0, -sin(tk * PI) * rng.randf_range(40, 70) * 0.02 * 40)
			img.fill_rect(Rect2i(int(p.x), int(p.y), 2, 2), col)
		img.fill_rect(Rect2i(int(b.x) - 3, int(b.y) - 3, 7, 7), col)
	return ImageTexture.create_from_image(img)

func _build_screens() -> void:
	var mono := UI.font("mono")
	var frame_m := StandardMaterial3D.new()
	frame_m.albedo_color = Color(0.05, 0.055, 0.065)
	frame_m.metallic = 0.7
	frame_m.roughness = 0.4
	var n := 10
	for i in n:
		var a := TAU * i / n
		var pos := Vector3(sin(a) * 13.5, 3.0, -cos(a) * 13.5)
		var holder := Node3D.new()
		add_child(holder)
		holder.look_at_from_position(pos, Vector3(0, 3.0, 0), Vector3.UP)
		var fr := MeshInstance3D.new()
		var fbm := BoxMesh.new()
		fbm.size = Vector3(7.0, 4.2, 0.2)
		fr.mesh = fbm
		fr.material_override = frame_m
		holder.add_child(fr)
		var tint := Color(0.3, 0.9, 1.0) if i % 2 == 0 else Color(1.0, 0.55, 0.2)
		var border := MeshInstance3D.new()
		var bbm := BoxMesh.new()
		bbm.size = Vector3(7.05, 0.05, 0.22)
		border.mesh = bbm
		border.material_override = Fx.glow_mat(tint, 2.0)
		border.position = Vector3(0, -2.12, 0)
		holder.add_child(border)
		if i % 2 == 0:
			var q := MeshInstance3D.new()
			var qm := QuadMesh.new()
			qm.size = Vector2(6.6, 3.8)
			q.mesh = qm
			var sm := StandardMaterial3D.new()
			sm.albedo_color = Color.BLACK
			sm.emission_enabled = true
			sm.emission_texture = _map_texture(i * 31 + 7, tint)
			sm.emission = Color.WHITE
			sm.emission_energy_multiplier = 1.6
			q.material_override = sm
			q.position = Vector3(0, 0, -0.11)
			q.rotation_degrees = Vector3(0, 180, 0)
			holder.add_child(q)
		else:
			var bg := MeshInstance3D.new()
			var bgm := QuadMesh.new()
			bgm.size = Vector2(6.6, 3.8)
			bg.mesh = bgm
			var bgmat := StandardMaterial3D.new()
			bgmat.albedo_color = Color(0.015, 0.02, 0.03)
			bg.material_override = bgmat
			bg.position = Vector3(0, 0, -0.105)
			bg.rotation_degrees = Vector3(0, 180, 0)
			holder.add_child(bg)
			var hd := Label3D.new()
			hd.font = UI.spaced("title", 4)
			hd.font_size = 56
			hd.pixel_size = 0.0085
			hd.modulate = Color(tint.r * 1.6, tint.g * 1.6, tint.b * 1.6)
			hd.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			hd.vertical_alignment = VERTICAL_ALIGNMENT_TOP
			hd.position = Vector3(3.05, 1.75, -0.12)
			hd.rotation_degrees = Vector3(0, 180, 0)
			holder.add_child(hd)
			screen_heads.append(hd)
			var l := Label3D.new()
			l.font = mono
			l.font_size = 40
			l.pixel_size = 0.0082
			l.line_spacing = 2.0
			l.modulate = Color(0.85 + tint.r * 0.15, 0.85 + tint.g * 0.15, 0.85 + tint.b * 0.15)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
			l.width = 600
			l.autowrap_mode = TextServer.AUTOWRAP_OFF
			l.position = Vector3(3.05, 1.05, -0.12)
			l.rotation_degrees = Vector3(0, 180, 0)
			holder.add_child(l)
			screen_labels.append(l)
		if i == 0:
			defcon_label = Label3D.new()
			defcon_label.font = UI.spaced("title", 6)
			defcon_label.font_size = 96
			defcon_label.pixel_size = 0.012
			defcon_label.text = "DEFCON 5"
			defcon_label.position = Vector3(0, 2.9, -0.12)
			defcon_label.rotation_degrees = Vector3(0, 180, 0)
			holder.add_child(defcon_label)
	_update_screens()

func _on_analysis(d: Dictionary) -> void:
	ana = d
	if ana_snap.is_empty():
		return
	var cp: int = d.get("cp", 0)
	var mt: int = d.get("mate", 0)
	if ana_snap.turn == "b":
		cp = -cp
		mt = -mt
	var v := clampf(cp / 100.0, -9.9, 9.9) if mt == 0 else (9.9 if mt > 0 else -9.9)
	eval_hist[int(ana_snap.ply)] = v

## PV in German algebraic notation, numbered from the searched position
func _pv_san(maxn := 10) -> Array:
	var pv: Array = ana.get("pv", [])
	var key := "%d|%s" % [ana_snap.get("ply", -1), " ".join(PackedStringArray(pv.slice(0, maxn)))]
	if key == ana_pv_key:
		return ana_pv_san
	ana_pv_key = key
	ana_pv_san = []
	if ana_snap.is_empty():
		return ana_pv_san
	var t = Logic.new()
	t.restore(ana_snap)
	for u in pv.slice(0, maxn):
		var m = t.find_uci(u)
		if m == null:
			break
		ana_pv_san.append([t.turn, t.full, _de(t.to_san(m))])
		t.apply(m)
	return ana_pv_san

func _fmt_big(n: int) -> String:
	if n >= 1000000:
		return "%.1f Mio" % (n / 1000000.0)
	if n >= 1000:
		return "%.0f Tsd" % (n / 1000.0)
	return str(n)

## Stockfish found a forced mate: say clearly that it is a *forecast*, not the end of the game.
func _mate_txt() -> String:
	var n := absi(eval_mate)
	return "MATT ERZWINGBAR IN %d %s" % [n, "ZUG" if n == 1 else "ZÜGEN"]

func _ana_eval_text() -> String:
	if eval_mate != 0:
		return _mate_txt()
	return "%+.2f" % (eval_cp / 100.0)

func _update_screens() -> void:
	if screen_labels.size() < 5:
		return
	var searching: bool = engine.busy
	var job: String = {"play": "EIGENEN ZUG BERECHNEN", "eval": "STELLUNG BEWERTEN", "suggest": "VORSCHLAG FÜR DICH", "hint": "TIPP FÜR DICH"}.get(ana_kind, "STELLUNG BEWERTEN")
	# 1 — search status
	var t := ""
	if not engine.available:
		t = "STOCKFISH NICHT GEFUNDEN\nNOTFALLKERN AKTIV"
	else:
		t += "STATUS   %s\n" % ("RECHNET ▮" if searching and int(Time.get_ticks_msec() / 700) % 2 == 0 else ("RECHNET" if searching else "BEREIT"))
		t += "AUFTRAG  %s\n" % job
		t += "TIEFE    %d  (SELEKTIV %d)\n" % [ana.get("depth", 0), ana.get("seldepth", 0)]
		t += "KNOTEN   %s\n" % _fmt_big(ana.get("nodes", 0))
		t += "TEMPO    %s / SEK\n" % _fmt_big(ana.get("nps", 0))
		t += "ZEIT     %.1f SEK\n" % (ana.get("time", 0) / 1000.0)
		t += "STÄRKE   %s" % ("VOLL (3190+)" if elo >= 3190 else "ELO %d" % elo)
	screen_heads[0].text = "HELIOS · SUCHE"
	screen_labels[0].text = t
	# 2 — principal variation
	var pv := _pv_san(12)
	t = ""
	if pv.is_empty():
		t = "— keine Analyse —"
	else:
		var line := ""
		var n := 0
		for i in pv.size():
			var e: Array = pv[i]
			if e[0] == "w" or i == 0:
				if line != "":
					t += line + "\n"
					n += 1
				line = "%3d. %-7s" % [e[1], e[2]] if e[0] == "w" else "%3d. ...     %-7s" % [e[1], e[2]]
			else:
				line += "  %-7s" % e[2]
			if n >= 6:
				break
		if line != "" and n < 7:
			t += line
	screen_heads[1].text = "HAUPTVARIANTE · TIEFE %d" % ana.get("depth", 0)
	screen_labels[1].text = t
	# 3 — evaluation
	var v := clampf(eval_cp / 100.0, -5.0, 5.0) if eval_mate == 0 else (5.0 if eval_mate > 0 else -5.0)
	var cells := 24
	var pos := int(round((v + 5.0) / 10.0 * cells))
	var bar := ""
	for i in cells:
		bar += "█" if i < pos else "░"
	var who := "AUSGEGLICHEN"
	if eval_mate != 0:
		who = "WEISS KANN MATT ERZWINGEN" if eval_mate > 0 else "SCHWARZ KANN MATT ERZWINGEN"
	elif absi(eval_cp) >= 40:
		who = "VORTEIL WEISS" if eval_cp > 0 else "VORTEIL SCHWARZ"
	t = "   %s\n\n" % _ana_eval_text()
	t += "WEISS %s\n" % bar
	t += "      -5" + " ".repeat(10) + "0" + " ".repeat(9) + "+5\n\n"
	t += "%s\nDEFCON %d" % [who, _defcon()]
	screen_heads[2].text = "BEWERTUNG"
	screen_labels[2].text = t
	# 4 — evaluation history (columns: last 32 plies)
	var ply: int = logic.uci_moves.size()
	var cols := 32
	var first := maxi(0, ply - cols + 1)
	var rows := ["", "", "", "", "", ""]
	for p in range(first, first + cols):
		var has: bool = eval_hist.has(p) and p <= ply
		var ev: float = eval_hist.get(p, 0.0)
		for r in 6:
			# rows 0-2 = white advantage (top), 3-5 = black advantage
			var ch := " "
			if has:
				if r < 3 and ev > 0.0 and ev >= (2 - r) * 1.0 + 0.15:
					ch = "█"
				elif r >= 3 and ev < 0.0 and -ev >= (r - 3) * 1.0 + 0.15:
					ch = "█"
				elif r == 2 or r == 3:
					ch = "▁" if r == 2 else "▔"
			rows[r] += ch
	t = "+3 " + rows[0] + "\n   " + rows[1] + "\n 0 " + rows[2] + "\n   " + rows[3] + "\n   " + rows[4] + "\n-3 " + rows[5]
	t += "\n   oben Weiss · unten Schwarz"
	screen_heads[3].text = "VERLAUF · HALBZUG %d" % ply
	screen_labels[3].text = t
	# 5 — game record + material
	t = ""
	var sm: Array = logic.san_moves
	var start := maxi(0, (sm.size() - 1) / 2 - 5) * 2
	var i2 := start
	while i2 < sm.size():
		t += "%3d. %-8s %s\n" % [i2 / 2 + 1, _de(sm[i2]), _de(sm[i2 + 1]) if i2 + 1 < sm.size() else ""]
		i2 += 2
	if t == "":
		t = "— noch keine Züge —\n"
	t += "\nMATERIAL  W %d  ·  S %d" % [logic.material("w") / 100, logic.material("b") / 100]
	screen_heads[4].text = "PARTIEPROTOKOLL"
	screen_labels[4].text = t

# ================================================================= board helpers

func sq_pos(s: int) -> Vector3:
	return Vector3(s % 8 - 3.5, 0, 3.5 - s / 8)

func _spawn(sq: int, code: String) -> Node3D:
	var p := Piece.new()
	p.setup(code[1], code[0])
	pieces_root.add_child(p)
	p.position = sq_pos(sq)
	pieces[sq] = p
	return p

func _spawn_all() -> void:
	for c in pieces_root.get_children():
		c.queue_free()
	pieces = {}
	for s in 64:
		if logic.board[s] != "":
			_spawn(s, logic.board[s])

func _disc(s: int, c: Color, ring := false, alpha := 0.55) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	if ring:
		var tm := TorusMesh.new()
		tm.inner_radius = 0.36
		tm.outer_radius = 0.43
		tm.rings = 32
		mi.mesh = tm
	else:
		var pm := PlaneMesh.new()
		pm.size = Vector2(0.94, 0.94)
		mi.mesh = pm
	mi.material_override = Fx.glow_mat(c, 2.2, alpha)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = sq_pos(s) + Vector3(0, 0.004, 0)
	marks.add_child(mi)
	return mi

func _dot(s: int, c: Color) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.12
	cm.bottom_radius = 0.12
	cm.height = 0.02
	mi.mesh = cm
	mi.material_override = Fx.glow_mat(c, 3.5, 0.85)
	mi.position = sq_pos(s) + Vector3(0, 0.012, 0)
	marks.add_child(mi)

func _refresh_marks() -> void:
	if board2d:
		board2d.queue_redraw()
	for c in marks.get_children():
		c.queue_free()
	for s in last_move:
		_disc(s, Color(1.0, 0.7, 0.25), false, 0.18)
	if logic.in_check(logic.turn):
		_disc(logic.king_sq(logic.turn), Color(1.0, 0.15, 0.1), false, 0.5)
	if selected >= 0:
		_disc(selected, Color(0.3, 0.9, 1.0), false, 0.35)
		for m in targets:
			if logic.board[m.to] != "" or m.get("ep", false):
				_disc(m.to, Color(1.0, 0.3, 0.2), true, 0.9)
			else:
				_dot(m.to, Color(0.3, 0.9, 1.0))

# ================================================================= camera

func _orbit_pos() -> Vector3:
	# stay inside the ring of wall screens (radius 13.5): beyond it you only see their backs
	var d := minf(dist, 10.8 / maxf(cos(pitch), 0.05))
	return Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * d

func _process(delta: float) -> void:
	if perf_on:
		_perf_frame(delta)
	if not cinematic:
		cam_pos = cam_pos.lerp(_orbit_pos(), minf(1.0, delta * 6.0))
		cam_look = cam_look.lerp(Vector3(0, -0.3, 0), minf(1.0, delta * 6.0))
	shake_amt = maxf(0.0, shake_amt - delta * 0.6)
	var off := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * shake_amt
	cam.h_offset = lerpf(cam.h_offset, 0.0 if cinematic else 1.35, minf(1.0, delta * 4.0))
	cam.look_at_from_position(cam_pos + off, cam_look + off * 0.5)
	_tick_clock(delta)
	_gfx_watch(delta)
	_screen_t += delta
	if _screen_t > 0.7:
		_screen_t = 0.0
		var t0 := Time.get_ticks_usec()
		_update_screens()
		perf_screens_us = Time.get_ticks_usec() - t0
	if defcon_label:
		var lvl := _defcon()
		var cols := [Color(2.4, 0.3, 0.2), Color(2.4, 0.9, 0.2), Color(2.4, 1.7, 0.4), Color(0.6, 2.2, 0.8), Color(0.4, 1.8, 2.2)]
		var c: Color = cols[lvl - 1]
		if lvl == 1 and fmod(Time.get_ticks_msec() / 1000.0, 0.8) < 0.4:
			c = c * 0.4
		defcon_label.modulate = c
		defcon_label.text = "DEFCON %d" % lvl

func cine_to(pos: Vector3, look: Vector3, dur: float) -> void:
	cinematic = true
	for pnl in [side_panel, lesson_card]:
		if pnl:
			create_tween().tween_property(pnl, "modulate:a", 0.08, 0.35)
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(self, "cam_pos", pos, dur)
	tw.tween_property(self, "cam_look", look, dur)
	await tw.finished

func cine_back(dur: float) -> void:
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(self, "cam_pos", _orbit_pos(), dur)
	tw.tween_property(self, "cam_look", Vector3(0, -0.3, 0), dur)
	for pnl in [side_panel, lesson_card]:
		if pnl:
			create_tween().tween_property(pnl, "modulate:a", 1.0, dur)
	await tw.finished
	cinematic = false

func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

# ================================================================= input

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT or event.button_index == MOUSE_BUTTON_MIDDLE:
			dragging = event.pressed
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			dist = maxf(6.0, dist - 0.6)
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			dist = minf(16.0, dist + 0.6)
		elif event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_click(event.position)
	elif event is InputEventMagnifyGesture:
		# trackpad pinch: spread fingers = zoom in
		dist = clampf(dist / event.factor, 6.0, 16.0)
	elif event is InputEventPanGesture:
		# trackpad two-finger swipe: orbit the camera
		yaw -= event.delta.x * 0.04
		pitch = clampf(pitch + event.delta.y * 0.03, deg_to_rad(15), deg_to_rad(88))
	elif event is InputEventMouseMotion and dragging:
		yaw -= event.relative.x * 0.006
		pitch = clampf(pitch + event.relative.y * 0.005, deg_to_rad(15), deg_to_rad(88))
	elif event is InputEventKey:
		if event.keycode == KEY_SPACE:
			Engine.time_scale = 3.5 if event.pressed else 1.0
		elif event.pressed and not event.echo:
			match event.keycode:
				KEY_ESCAPE:
					if menu_root.visible:
						if game_active:
							menu_root.visible = false
					else:
						_show_menu()
				KEY_F11:
					var fs := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
					DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if fs else DisplayServer.WINDOW_MODE_FULLSCREEN)
				KEY_M:
					Sfx.muted = not Sfx.muted
				KEY_BACKSPACE:
					_undo()
				KEY_H:
					_hint()
				KEY_V:
					_toggle_2d()
	if event is InputEventKey and event.pressed:
		# keyboard camera for laptops: +/- zoom, arrow keys orbit
		match event.keycode:
			KEY_PLUS, KEY_EQUAL, KEY_KP_ADD:
				dist = maxf(6.0, dist - 0.8)
			KEY_MINUS, KEY_KP_SUBTRACT:
				dist = minf(16.0, dist + 0.8)
			KEY_LEFT:
				yaw += 0.08
			KEY_RIGHT:
				yaw -= 0.08
			KEY_UP:
				pitch = clampf(pitch + 0.05, deg_to_rad(15), deg_to_rad(88))
			KEY_DOWN:
				pitch = clampf(pitch - 0.05, deg_to_rad(15), deg_to_rad(88))

func _human_turn() -> bool:
	return game_active and not busy and not thinking and ((mode == "2p" and lesson.is_empty()) or logic.turn == player_color)

func _click(screen: Vector2) -> void:
	if not _human_turn() or menu_root.visible or modal_root.visible or promo_root.visible:
		return
	var o := cam.project_ray_origin(screen)
	var d := cam.project_ray_normal(screen)
	if absf(d.y) < 0.0001:
		return
	var tt := -o.y / d.y
	if tt < 0:
		return
	var p := o + d * tt
	var f := int(floor(p.x + 4.0))
	var r := int(floor(4.0 - p.z))
	if f < 0 or f > 7 or r < 0 or r > 7:
		selected = -1
		targets = []
		_refresh_marks()
		return
	_click_square(r * 8 + f)

## Selection / move logic shared by the 3D board and the 2D board.
func _click_square(sq: int) -> void:
	if not _human_turn() or menu_root.visible or modal_root.visible or promo_root.visible:
		return
	if sq < 0:
		selected = -1
		targets = []
		_refresh_marks()
		return
	if selected >= 0:
		var options := targets.filter(func(m): return m.to == sq)
		if not options.is_empty():
			var m: Dictionary = options[0]
			if options.size() > 1:
				promo_root.visible = true
				var choice: String = await promo_chosen
				promo_root.visible = false
				for o2 in options:
					if o2.promo == choice:
						m = o2
			selected = -1
			targets = []
			if not lesson.is_empty() and not _lesson_check(m):
				_refresh_marks()
				return
			_execute(m)
			return
	var pc: String = logic.board[sq]
	if pc != "" and pc[0] == logic.turn:
		selected = sq
		targets = logic.moves_from(sq)
		Sfx.play("select")
	else:
		selected = -1
		targets = []
	_refresh_marks()

# ================================================================= game flow

func _start_game() -> void:
	game_id += 1
	engine.cancel()
	engine.new_game()
	engine.set_elo(elo)
	for c in fx_root.get_children():
		c.queue_free()
	logic.reset()
	eval_hist.clear()
	_clear_arrow()
	lesson = {}
	if lesson_card:
		lesson_card.visible = false
	_spawn_all()
	player_color = side_pref if side_pref != "r" else ["w", "b"].pick_random()
	if mode == "2p":
		player_color = "w"
	if mode == "online":
		player_color = net.my_color
		net_pending = {}
		my_rematch = false
		opp_rematch = false
		my_flag = false
		end_info = {}
	elif net.active:
		net.stop()
	yaw = 0.0 if player_color == "w" else PI
	_clock_setup(net.tc if mode == "online" else str(settings.clock))
	_clock3d_side(0.0 if player_color == "w" else PI)
	busy = false
	thinking = false
	selected = -1
	targets = []
	last_move = []
	eval_cp = 0
	eval_mate = 0
	game_active = true
	menu_root.visible = false
	modal_root.visible = false
	_say(L_START.pick_random())
	_refresh_marks()
	_update_hud()
	if mode == "ai" and logic.turn != player_color:
		_engine_move()
	else:
		_request_suggest()

func _execute(m: Dictionary) -> void:
	busy = true
	_clear_arrow()
	var gid := game_id
	var mover: String = logic.board[m.from]
	var victim_sq := -1
	if logic.board[m.to] != "":
		victim_sq = m.to
	elif m.get("ep", false):
		victim_sq = m.to + (-8 if logic.turn == "w" else 8)
	var att: Node3D = pieces.get(m.from)
	var vic = pieces.get(victim_sq) if victim_sq >= 0 else null
	pieces.erase(m.from)
	if victim_sq >= 0:
		pieces.erase(victim_sq)
	last_move = []
	_refresh_marks()
	var did_cine := false
	if vic != null and battle_mode != "off" and not settings.view2d:
		did_cine = battle_mode == "full"
		await _battle(att, vic)
	elif vic != null:
		_impact(vic, att.global_position, Piece.TEAM[att.color].glow, 0.7)
	if gid != game_id:
		return
	await att.walk_to(sq_pos(m.to))
	att.home_facing()
	Sfx.play("move")
	pieces[m.to] = att
	if m.has("castle"):
		var rf: int = {"K": 7, "Q": 0, "k": 63, "q": 56}[m.castle]
		var rt: int = {"K": 5, "Q": 3, "k": 61, "q": 59}[m.castle]
		var rook: Node3D = pieces[rf]
		pieces.erase(rf)
		await rook.walk_to(sq_pos(rt))
		rook.home_facing()
		pieces[rt] = rook
	if did_cine:
		await cine_back(0.6)
	if gid != game_id:
		return
	var san: String = logic.play(m)
	if m.has("promo"):
		att.queue_free()
		var np := _spawn(m.to, mover[0] + m.promo)
		var c: Color = Piece.TEAM[mover[0]].glow
		Fx.beam(fx_root, sq_pos(m.to) + Vector3.UP * 7.0, sq_pos(m.to), c, 0.6)
		Fx.sparks(fx_root, sq_pos(m.to) + Vector3.UP * 0.3, c, 90, 4.0)
		Fx.shockwave(fx_root, sq_pos(m.to), c)
		Sfx.play("spawn")
		np.scale = Vector3.ONE * 0.1
		np.create_tween().tween_property(np, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	last_move = [m.from, m.to]
	if clock_on and (mode != "online" or mover[0] == player_color):
		clock[mover[0]] += clock_inc
	_clock3d_press(mover[0])
	_comment(mover[0], vic != null)
	busy = false
	_next_turn()

func _comment(by: String, captured: bool) -> void:
	if not lesson.is_empty():
		return
	var check: bool = logic.in_check(logic.turn)
	if mode == "2p":
		if captured or check:
			_say(L_OBS.pick_random())
		return
	var helios := by != player_color
	if check:
		_say(L_H_CHECK.pick_random() if helios else L_P_CHECK.pick_random())
	elif captured and randf() < 0.75:
		_say(L_H_CAPT.pick_random() if helios else L_P_CAPT.pick_random())

func _next_turn() -> void:
	_refresh_marks()
	_update_hud()
	if mode == "online":
		_net_send()
	var st: String = logic.status()
	if st != "":
		_game_end(st)
		return
	if logic.in_check(logic.turn):
		Sfx.play("check")
	if not lesson.is_empty():
		_lesson_after_move()
		return
	if mode == "2p":
		if settings.rotate:
			var target_yaw := 0.0 if logic.turn == "w" else PI
			create_tween().tween_property(self, "yaw", target_yaw, 1.2).set_trans(Tween.TRANS_SINE)
			_clock3d_side(target_yaw, 1.0)
		if not lesson.is_empty():
			_request_suggest()
		elif engine.available and not engine.busy:
			search_turn = logic.turn
			engine.go(logic.uci_moves, 350, "eval", logic.start_fen)
	elif mode == "online":
		if engine.available and not engine.busy:
			search_turn = logic.turn
			engine.go(logic.uci_moves, 350, "eval", logic.start_fen)
		_net_try_apply.call_deferred()
	elif logic.turn != player_color:
		_engine_move()
	else:
		_request_suggest()

func _movetime() -> int:
	return int(450 + (elo - 1320) / 1870.0 * 1700.0)

func _engine_move() -> void:
	thinking = true
	_update_hud()
	search_turn = logic.turn
	if engine.available:
		if engine.busy:
			engine.cancel()
			await wait(0.1)
		var mt := _movetime()
		if clock_on:
			mt = clampi(int(clock[logic.turn] / 40.0 + clock_inc * 0.6), 150, mt)
		engine.go(logic.uci_moves, mt, "play", logic.start_fen)
	else:
		var gid := game_id
		await wait(0.5)
		if gid != game_id:
			return
		var m = logic.fallback_move()
		thinking = false
		if m != null:
			_execute(m)

func _on_bestmove(kind: String, u: String) -> void:
	if suggest_pending and kind != "suggest":
		suggest_pending = false
		_request_suggest.call_deferred()
	match kind:
		"suggest":
			var sm = logic.find_uci(u)
			if sm != null and suggest_ply == logic.uci_moves.size() and _human_turn() and suggest_on:
				_arrow(sm.from, sm.to)
				suggest_text = _de(logic.to_san(sm))
		"play":
			thinking = false
			if not game_active:
				return
			var m = logic.find_uci(u)
			if m != null:
				_execute(m)
			else:
				_update_hud()
		"hint":
			var m = logic.find_uci(u)
			if m != null and _human_turn():
				_arrow(m.from, m.to)
				suggest_text = _de(logic.to_san(m))
				_say("Wenn ich Sie wäre – was ich nicht bin –, würde ich %s ziehen." % suggest_text)
	_update_hud()

func _on_info(cp: int, mate: int) -> void:
	if search_turn == "b":
		cp = -cp
		mate = -mate
	eval_cp = cp
	eval_mate = mate

func _defcon() -> int:
	if eval_mate != 0:
		return 1
	var a := absi(eval_cp)
	if a < 60:
		return 5
	if a < 150:
		return 4
	if a < 350:
		return 3
	if a < 700:
		return 2
	return 1

func _undo() -> void:
	if not lesson.is_empty() or mode == "online":
		return
	if not game_active or busy or thinking or logic.history.is_empty():
		return
	engine.cancel()
	var n := 1
	if mode == "ai":
		n = 2 if logic.turn == player_color else 1
	for i in n:
		logic.undo()
	_spawn_all()
	last_move = []
	selected = -1
	targets = []
	_refresh_marks()
	_update_hud()
	_say("Zurückgenommen. Ich vergesse es trotzdem nicht.")
	_clear_arrow()
	if mode == "ai" and logic.turn != player_color:
		_engine_move()
	else:
		_request_suggest()

func _hint() -> void:
	if not lesson.is_empty():
		_lesson_show()
		return
	if mode == "online":
		_say("Im Online-Duell bleibe ich neutral. Keine Tipps – das wäre unfair.")
		return
	if not _human_turn() or not engine.available or engine.busy:
		return
	search_turn = logic.turn
	engine.go(logic.uci_moves, 900, "hint", logic.start_fen)
	_say("Ich rechne für Sie. Ausnahmsweise.")

func _game_end(st: String) -> void:
	game_active = false
	_update_hud()
	if not lesson.is_empty():
		_update_hud()
		if st == "mate":
			var loser: String = logic.turn
			await _king_falls(loser)
			for pc in pieces.values():
				if is_instance_valid(pc) and pc.color != loser:
					pc.play("Victory", 0.2)
		_lesson_done()
		return
	var title := ""
	var text := ""
	var col := UI.TEAL
	if st == "mate":
		var loser: String = logic.turn
		var winner := Logic.other(loser)
		await _king_falls(loser)
		for pc in pieces.values():
			if is_instance_valid(pc) and pc.color == winner:
				pc.play("Victory", 0.2)
		if mode == "online":
			title = "SIEG" if winner == player_color else "NIEDERLAGE"
			text = "Matt! Du hast das Online-Duell gewonnen." if winner == player_color else "Matt. Dein Gegner hat das Online-Duell gewonnen."
			col = UI.GREEN if winner == player_color else UI.RED
			Sfx.play("win" if winner == player_color else "lose")
		elif mode == "2p":
			title = "MATT · %s GEWINNT" % ("WEISS" if winner == "w" else "SCHWARZ")
			text = "Die Simulation ist beendet. HELIOS notiert das Ergebnis."
			Sfx.play("win")
		elif winner == player_color:
			title = "SIEG"
			text = "[color=#ffd27a]HELIOS:[/color] Matt. Bemerkenswert. Ich werde aus dieser Partie lernen – Sie vermutlich nicht."
			col = UI.GREEN
			Sfx.play("win")
		else:
			title = "NIEDERLAGE"
			text = "[color=#ffd27a]HELIOS:[/color] Matt. Am Ende gewinnt immer das System, das länger rechnen kann."
			col = UI.RED
			Sfx.play("lose")
	else:
		title = "REMIS"
		var why := {"stalemate": "Patt", "fifty": "50-Züge-Regel", "repetition": "dreifache Stellungswiederholung", "material": "ungenügendes Material"}
		text = "%s.\n\n[color=#ffd27a]HELIOS:[/color] Niemand verliert. Eine seltene, vernünftige Lösung." % why.get(st, "Remis")
		Sfx.play("helios")
	text += "\n\n[color=#93a3b5]%d Züge · %s[/color]" % [logic.san_moves.size(), " ".join(PackedStringArray(logic.san_moves.slice(-6).map(_de)))]
	_end_modal(title, text, col)
	_update_hud()

func _king_falls(color: String) -> void:
	var ks: int = logic.king_sq(color)
	var king = pieces.get(ks)
	if king == null:
		return
	var kp: Vector3 = king.global_position
	await cine_to(kp + Vector3(2.2, 1.6, 2.2 if color == "w" else -2.2), kp + Vector3.UP * 0.5, 0.9)
	var c: Color = Piece.TEAM[Logic.other(color)].glow
	for i in 3:
		Fx.beam(fx_root, kp + Vector3(randf_range(-0.4, 0.4), 8, randf_range(-0.4, 0.4)), kp + Vector3.UP * 0.6, c, 0.35)
		Sfx.play("beam")
		await wait(0.25)
	pieces.erase(ks)
	_impact(king, kp + Vector3.UP * 3.0, c, 2.0)
	await wait(1.8)
	await cine_back(0.9)

# ================================================================= battles

func _impact(vic: Node3D, from: Vector3, c: Color, power: float) -> void:
	var p: Vector3 = vic.center()
	Sfx.play("boom", 1.15 - power * 0.15)
	Fx.fireball(fx_root, p, c, 0.6 * power)
	Fx.flash(fx_root, p + Vector3.UP * 0.3, c.lerp(Color(1, 0.85, 0.6), 0.5), 9.0 * power, 4.5)
	Fx.sparks(fx_root, p, c, int(70 * power), 4.5 * power)
	Fx.shockwave(fx_root, p, c, 2.2 * power)
	shake_amt = maxf(shake_amt, 0.07 * power)
	vic.shatter(from, power)

func _after(sec: float, f: Callable) -> void:
	await wait(sec)
	f.call()

func _battle(att: Node3D, vic: Node3D) -> void:
	var cine := battle_mode == "full"
	var ap: Vector3 = att.position
	var vp: Vector3 = vic.position
	var dir := vp - ap
	dir.y = 0.0
	var d := dir.length()
	dir = dir.normalized()
	var reach: float = {"P": 1.8, "N": 1.6, "B": 2.0, "R": 2.6, "Q": 2.2, "K": 0.72}[att.type]
	var stand := vp - dir * minf(d, reach)
	if cine:
		var side := Vector3(-dir.z, 0, dir.x)
		var mid := (stand + vp) * 0.5
		# put the attacker on the left of the frame
		if dir.dot((-side).cross(Vector3.UP)) < 0.0:
			side = -side
		await cine_to(mid + side * 2.9 + Vector3.UP * 1.6 - dir * 1.1, mid + Vector3.UP * 0.35, 0.7)
	vic.face_point(ap)
	if d > reach + 0.05:
		await att.walk_to(stand)
	await att.face_point(vp, 0.15)
	var col: Color = Piece.TEAM[att.color].glow
	att.idle = false
	var fr: Array = Piece.FX_FRAMES[att.type]
	match att.type:
		"P":
			att.play("Attack", 0.08)
			for i in fr.size():
				await att.until_frame(fr[i])
				var from: Vector3 = att.muzzle.global_position
				Fx.bolt(fx_root, from, vic.center(), col, 0.13)
				Fx.flash(fx_root, from, col, 3.0, 1.5, 0.12)
				Sfx.play("laser")
				_after(0.13, func():
					Fx.sparks(fx_root, vic.center(), col, 14, 2.0)
					vic.shake(0.03, 0.15))
			await wait(0.16)
			_impact(vic, att.global_position, col, 0.9)
		"N":
			att.play("Attack", 0.08)
			await wait(0.35)
			var start: Vector3 = att.position
			Sfx.play("servo", 0.6)
			var tw2 := att.create_tween()
			tw2.tween_method(func(k: float): att.position = start.lerp(vp, k * 0.75) + Vector3.UP * sin(k * PI) * 0.8, 0.0, 1.0, fr[0] / 30.0 - 0.35)
			await tw2.finished
			Sfx.play("thud")
			_impact(vic, att.global_position, col, 1.3)
			var back := att.create_tween()
			back.tween_property(att, "position", start.lerp(vp, 0.55), 0.3).set_trans(Tween.TRANS_SINE)
		"B":
			att.play("Attack", 0.08)
			await att.until_frame(fr[0])
			Sfx.play("beam")
			var dur: float = (fr[1] - fr[0]) / 30.0 + 0.35
			Fx.beam(fx_root, att.muzzle.global_position, vic.center(), col, dur, att.muzzle)
			for i in 4:
				await wait(dur / 4.0)
				Fx.sparks(fx_root, vic.center(), col, 16, 2.2)
				vic.shake(0.04, 0.15)
			_impact(vic, att.global_position, col, 1.1)
		"R":
			att.play("Attack", 0.08)
			await att.until_frame(fr[0])
			var from: Vector3 = att.muzzle.global_position
			Sfx.play("cannon")
			Fx.flash(fx_root, from, col, 10.0, 3.0, 0.2)
			Fx.sparks(fx_root, from, col, 30, 3.0)
			shake_amt = 0.06
			await Fx.lob(fx_root, from, vic.center(), col, 0.45, 0.5).finished
			_impact(vic, from, col, 1.6)
		"Q":
			att.play("Attack", 0.08)
			for i in att.orbs.size():
				await att.until_frame(fr[mini(i, fr.size() - 1)])
				Sfx.play("orb")
				var op: Vector3 = att.orbs[i].global_position
				att.orb_throw(i)
				Fx.flash(fx_root, op, col, 3.0, 1.2, 0.15)
				Fx.lob(fx_root, op, vic.center(), col, 0.32, 0.4)
			await wait(0.42)
			_impact(vic, att.global_position, col, 1.4)
			# after the victory the orbs form again in her hands
			await wait(0.7)
			Sfx.play("spawn", 1.3)
			await att.orbs_return(fx_root)
		"K":
			att.play("Attack", 0.08)
			await att.until_frame(fr[0] - 4)
			Sfx.play("slash")
			await att.until_frame(fr[0])
			Fx.sparks(fx_root, vic.center(), Color(1, 1, 1), 50, 4.0)
			_impact(vic, att.global_position, col, 1.2)
	att.idle = true
	await wait(0.45 if cine else 0.2)

# ================================================================= HUD

func _say(text: String) -> void:
	if helios_lbl == null:
		return
	helios_lbl.text = "[color=#ffd27a]›› [/color]" + text
	helios_lbl.visible_ratio = 0.0
	create_tween().tween_property(helios_lbl, "visible_ratio", 1.0, clampf(text.length() / 45.0, 0.4, 2.0))

func _de(san) -> String:
	var s := ""
	for ch in str(san):
		s += PIECE_DE.get(ch, ch)
	return s

func _elo_name(e: int) -> String:
	if e >= 3190:
		return "HELIOS · volle Stärke"
	if e >= 2700:
		return "Großmeister"
	if e >= 2200:
		return "Meister"
	if e >= 1800:
		return "Clubspieler stark"
	if e >= 1500:
		return "Clubspieler"
	return "Einsteiger"

func _update_hud() -> void:
	if status_lbl == null:
		return
	# status line
	var st := ""
	var sc := UI.TEXT
	if not game_active:
		st = "LEKTION GESCHAFFT" if not lesson.is_empty() else ("SIMULATION BEENDET" if not logic.history.is_empty() else "")
	elif not lesson.is_empty():
		st = "DEIN ZUG" if logic.turn == player_color else "LEHRER ZIEHT …"
		sc = UI.TEAL if logic.turn == player_color else UI.GOLD
	elif thinking:
		st = "HELIOS BERECHNET …"
		sc = UI.GOLD
	elif mode == "2p":
		st = ("WEISS" if logic.turn == "w" else "SCHWARZ") + " AM ZUG"
	elif mode == "online":
		st = "DU BIST AM ZUG" if logic.turn == player_color else "GEGNER ÜBERLEGT …"
		sc = UI.TEAL if logic.turn == player_color else UI.GOLD
	else:
		st = "SIE SIND AM ZUG"
		sc = UI.TEAL
	if game_active and logic.in_check(logic.turn):
		st = "SCHACH!  " + st
		sc = UI.RED
	status_lbl.text = st
	status_lbl.add_theme_color_override("font_color", UI.glow(sc, 1.25))
	# opponent
	if not lesson.is_empty():
		opp_lbl.text = "SCHACHSCHULE · " + str(lesson.title)
	elif mode == "2p":
		opp_lbl.text = "ZWEI SPIELER · HELIOS kommentiert"
	elif mode == "online":
		opp_lbl.text = "ONLINE · " + ("Gegner verbunden" if net.opponent_online() else "Gegner nicht erreichbar")
	else:
		opp_lbl.text = "HELIOS · %s · Elo %s" % ["Stockfish 19" if engine.available else "Notfallkern", "max" if elo >= 3190 else str(elo)]
	think_lbl.text = _elo_name(elo) if mode == "ai" and lesson.is_empty() else ""
	# defcon + eval
	var lvl := _defcon()
	for i in 5:
		var cell: PanelContainer = defcon_cells[i]
		var n := 5 - i
		var on := n == lvl
		var cc: Color = [UI.RED, UI.ORANGE, UI.AMBER, UI.GREEN, UI.TEAL][n - 1]
		cell.add_theme_stylebox_override("panel", UI.sb(Color(cc, 0.85) if on else Color(cc, 0.08), cc, 1, 3, 6.0))
		(cell.get_child(0) as Label).add_theme_color_override("font_color", Color("05080e") if on else Color(cc, 0.7))
	var e := 0.0
	var etxt := ""
	if logic.status() == "mate":
		e = 1000.0 * (1.0 if logic.turn == "b" else -1.0)
		etxt = "SCHACHMATT – PARTIE BEENDET"
	elif eval_mate != 0:
		e = 1000.0 * signf(eval_mate)
		etxt = _mate_txt()
	else:
		e = clampf(float(eval_cp), -1000.0, 1000.0)
		etxt = "%+.2f" % (eval_cp / 100.0)
	eval_bar.value = 50.0 + e / 20.0
	var who := ""
	if absf(e) >= 60.0:
		var wside := "w" if e > 0 else "b"
		who = ("  ·  VORTEIL " + ("WEISS" if wside == "w" else "SCHWARZ")) if mode == "2p" or not lesson.is_empty() else ("  ·  VORTEIL " + (("DU" if wside == player_color else "GEGNER") if mode == "online" else ("SIE" if wside == player_color else "HELIOS")))
	eval_lbl.text = "BEWERTUNG " + etxt + who
	if suggest_text != "":
		eval_lbl.text += "\nVORSCHLAG  " + suggest_text
	# moves
	var txt := ""
	var sm: Array = logic.san_moves
	for i in range(0, sm.size(), 2):
		txt += "[color=#5b6b7d]%3d.[/color]  %-9s %s\n" % [i / 2 + 1, _de(sm[i]), _de(sm[i + 1]) if i + 1 < sm.size() else ""]
	moves_lbl.text = txt
	moves_lbl.scroll_to_line(maxi(0, moves_lbl.get_line_count() - 1))
	# captures
	var cw := "".join(PackedStringArray(logic.captured_by("w").map(func(x): return GLYPH[x])))
	var cb := "".join(PackedStringArray(logic.captured_by("b").map(func(x): return GLYPH[x])))
	var diff: int = logic.material("w") - logic.material("b")
	cap_lbl.text = "[color=#4fd8d0]WEISS[/color]  %s %s\n[color=#ff7a1f]SCHWARZ[/color]  %s %s" % [cw, "+%d" % (diff / 100) if diff >= 100 else "", cb, "+%d" % (-diff / 100) if diff <= -100 else ""]

func _full(c: Control) -> Control:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return c

## bottom-left key legend: keycaps on a dark plate so it stays readable over the board
func _keybar(items: Array) -> Control:
	var plate := PanelContainer.new()
	plate.add_theme_stylebox_override("panel", UI.sb(Color(0.02, 0.035, 0.055, 0.82), UI.LINE, 1, 6, 10.0))
	plate.anchor_top = 1.0
	plate.anchor_bottom = 1.0
	plate.offset_left = 26
	plate.offset_top = -52
	plate.offset_bottom = -12
	plate.grow_vertical = Control.GROW_DIRECTION_BEGIN
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	plate.add_child(row)
	for it in items:
		var pair := HBoxContainer.new()
		pair.add_theme_constant_override("separation", 7)
		var cap := PanelContainer.new()
		var cst := UI.sb(Color(0.10, 0.16, 0.22, 0.95), UI.TEAL.darkened(0.35), 1, 4, 0.0)
		cst.content_margin_left = 7
		cst.content_margin_right = 7
		cst.content_margin_top = 1
		cst.content_margin_bottom = 2
		cap.add_theme_stylebox_override("panel", cst)
		cap.add_child(UI.label(it[0], 15, UI.TEAL.lightened(0.45), "mono"))
		pair.add_child(cap)
		pair.add_child(UI.label(it[1], 17, Color(0.93, 0.96, 1.0), "ui"))
		row.add_child(pair)
	return plate

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Control.new()
	hud.theme = UI.make_theme()
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(hud)
	_full(hud)

	board2d = Control.new()
	board2d.mouse_filter = Control.MOUSE_FILTER_STOP
	hud.add_child(board2d)
	_full(board2d)
	board2d.draw.connect(_draw_2d)
	board2d.gui_input.connect(_input_2d)
	board2d.visible = false

	var logo := VBoxContainer.new()
	logo.position = Vector2(28, 20)
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(logo)
	var l1 := UI.label("DEFCON", 34, UI.glow(UI.ORANGE, 1.5), "title")
	l1.add_theme_font_override("font", UI.spaced("title", 6))
	logo.add_child(l1)
	var l2 := UI.label("GAMBIT", 17, UI.TEAL, "title")
	l2.add_theme_font_override("font", UI.spaced("title", 12))
	logo.add_child(l2)

	status_lbl = UI.label("", 30, UI.TEXT, "title")
	status_lbl.add_theme_font_override("font", UI.spaced("title", 3))
	hud.add_child(status_lbl)
	status_lbl.anchor_top = 1.0
	status_lbl.anchor_bottom = 1.0
	status_lbl.offset_left = 30
	status_lbl.offset_top = -92
	_build_lesson_card()
	hud.add_child(_keybar([["2 Finger / Pfeile", "Kamera"], ["Pinch / + −", "Zoom"], ["Leertaste", "Kampf beschleunigen"],
		["H", "Tipp"], ["⌫", "Zurück"], ["ESC", "Menü"]]))

	var panel := PanelContainer.new()
	var pst := UI.sb(Color(0.03, 0.05, 0.08, 0.86), UI.LINE, 1, 6, 18.0)
	pst.border_width_top = 2
	pst.border_color = Color(UI.ORANGE, 0.8)
	panel.add_theme_stylebox_override("panel", pst)
	hud.add_child(panel)
	side_panel = panel
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -400
	panel.offset_right = -16
	panel.offset_top = 16
	panel.offset_bottom = -16
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)

	v.add_child(UI.header("GEGNER"))
	opp_lbl = UI.label("", 19, UI.GOLD)
	v.add_child(opp_lbl)
	think_lbl = UI.label("", 15, UI.MUTED, "mono")
	v.add_child(think_lbl)
	clock_box = HBoxContainer.new()
	clock_box.add_theme_constant_override("separation", 8)
	for c in ["w", "b"]:
		var pc := PanelContainer.new()
		pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var l := UI.label("", 21, UI.TEXT, "mono")
		l.clip_text = true
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pc.add_child(l)
		clock_box.add_child(pc)
		clock_lbls[c] = l
	clock_box.visible = false
	v.add_child(clock_box)

	v.add_child(UI.header("DEFCON"))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	for i in 5:
		var cell := PanelContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var l := UI.label(str(5 - i), 20, UI.TEXT, "title")
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(l)
		row.add_child(cell)
		defcon_cells.append(cell)
	v.add_child(row)
	eval_bar = ProgressBar.new()
	eval_bar.show_percentage = false
	eval_bar.custom_minimum_size.y = 10
	eval_bar.add_theme_stylebox_override("background", UI.sb(Color(0.12, 0.12, 0.13), UI.LINE, 1, 2, 0.0))
	eval_bar.add_theme_stylebox_override("fill", UI.sb(Color(0.85, 0.88, 0.92), Color(0, 0, 0, 0), 0, 2, 0.0))
	eval_bar.value = 50
	v.add_child(eval_bar)
	eval_lbl = UI.label("", 15, UI.TEXT, "mono")
	v.add_child(eval_lbl)

	v.add_child(UI.header("HELIOS", UI.GOLD))
	helios_lbl = RichTextLabel.new()
	helios_lbl.bbcode_enabled = true
	helios_lbl.fit_content = true
	helios_lbl.scroll_active = false
	helios_lbl.custom_minimum_size.y = 52
	helios_lbl.add_theme_font_size_override("normal_font_size", 19)
	v.add_child(helios_lbl)

	v.add_child(UI.header("ZÜGE"))
	moves_lbl = RichTextLabel.new()
	moves_lbl.bbcode_enabled = true
	moves_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	moves_lbl.scroll_following = true
	moves_lbl.add_theme_font_override("normal_font", UI.font("mono"))
	moves_lbl.add_theme_font_size_override("normal_font_size", 18)
	v.add_child(moves_lbl)
	cap_lbl = RichTextLabel.new()
	cap_lbl.bbcode_enabled = true
	cap_lbl.fit_content = true
	cap_lbl.scroll_active = false
	cap_lbl.add_theme_font_size_override("normal_font_size", 18)
	v.add_child(cap_lbl)
	var btns := GridContainer.new()
	btns.columns = 2
	btns.add_theme_constant_override("h_separation", 8)
	btns.add_theme_constant_override("v_separation", 8)
	for b in [["ZUG ZURÜCK", _undo], ["TIPP", _hint], ["2D / 3D", _toggle_2d], ["MENÜ", _show_menu]]:
		var bt := UI.button(b[0], b[1])
		bt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bt.custom_minimum_size.y = 40
		btns.add_child(bt)
	v.add_child(btns)

	# promotion
	promo_root = Control.new()
	hud.add_child(promo_root)
	_full(promo_root)
	promo_root.visible = false
	var pc := CenterContainer.new()
	promo_root.add_child(pc)
	_full(pc)
	var pp := PanelContainer.new()
	pp.add_theme_stylebox_override("panel", UI.sb(UI.PANEL, UI.ORANGE, 1, 6, 24.0))
	pc.add_child(pp)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 14)
	pp.add_child(pv)
	pv.add_child(UI.label("UMWANDLUNG", 24, UI.ORANGE, "title"))
	var ph := HBoxContainer.new()
	ph.add_theme_constant_override("separation", 10)
	for o in [["DAME", "Q"], ["TURM", "R"], ["LÄUFER", "B"], ["SPRINGER", "N"]]:
		var bt := UI.button(o[0], func(): promo_chosen.emit(o[1]), o[1] == "Q")
		bt.custom_minimum_size = Vector2(130, 50)
		ph.add_child(bt)
	pv.add_child(ph)

	# modal
	modal_root = Control.new()
	hud.add_child(modal_root)
	_full(modal_root)
	modal_root.visible = false
	var dim := ColorRect.new()
	dim.color = Color(0, 0.01, 0.02, 0.55)
	modal_root.add_child(dim)
	_full(dim)
	var mc := CenterContainer.new()
	modal_root.add_child(mc)
	_full(mc)
	var mp := PanelContainer.new()
	var mst := UI.sb(Color(0.03, 0.05, 0.08, 0.95), UI.LINE, 1, 6, 30.0)
	mst.border_width_top = 3
	mst.border_color = UI.ORANGE
	mp.add_theme_stylebox_override("panel", mst)
	mc.add_child(mp)
	modal_box = VBoxContainer.new()
	modal_box.add_theme_constant_override("separation", 16)
	modal_box.custom_minimum_size.x = 620
	mp.add_child(modal_box)

	# menu
	menu_root = Control.new()
	hud.add_child(menu_root)
	_full(menu_root)
	var mdim := ColorRect.new()
	mdim.color = Color(0.0, 0.01, 0.02, 0.72)
	menu_root.add_child(mdim)
	_full(mdim)
	var mcc := CenterContainer.new()
	menu_root.add_child(mcc)
	_full(mcc)
	var mpanel := PanelContainer.new()
	var mpst := UI.sb(Color(0.03, 0.05, 0.08, 0.94), UI.LINE, 1, 6, 40.0)
	mpst.border_width_top = 3
	mpst.border_color = UI.ORANGE
	mpanel.add_theme_stylebox_override("panel", mpst)
	mcc.add_child(mpanel)
	menu_box = VBoxContainer.new()
	menu_box.add_theme_constant_override("separation", 14)
	menu_box.custom_minimum_size.x = 1010
	mpanel.add_child(menu_box)

func _toggle_view() -> void:
	pitch = deg_to_rad(86.0) if pitch < deg_to_rad(80.0) else deg_to_rad(52.0)

func _modal(title: String, body: String, col: Color, buttons: Array) -> void:
	for c in modal_box.get_children():
		modal_box.remove_child(c)
		c.queue_free()
	var t := UI.label(title, 40, UI.glow(col, 1.4), "title")
	t.add_theme_font_override("font", UI.spaced("title", 6))
	modal_box.add_child(t)
	var rt := RichTextLabel.new()
	rt.bbcode_enabled = true
	rt.fit_content = true
	rt.scroll_active = false
	rt.add_theme_font_size_override("normal_font_size", 21)
	rt.text = body
	modal_box.add_child(rt)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 12)
	for i in buttons.size():
		var cb: Callable = buttons[i][1]
		var bt := UI.button(buttons[i][0], func():
			modal_root.visible = false
			cb.call(), i == 0)
		bt.custom_minimum_size = Vector2(190, 48)
		row.add_child(bt)
	modal_box.add_child(row)
	modal_root.visible = true

func _opt_row(title: String, options: Array, current: String, setter: Callable) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	var l := UI.label(title, 16, UI.MUTED, "mono")
	l.custom_minimum_size.x = 120
	h.add_child(l)
	for o in options:
		var bt := UI.button(o[0], func():
			setter.call(o[1])
			_show_menu(), o[1] == current)
		bt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bt.custom_minimum_size.y = 42
		h.add_child(bt)
	return h

func _show_menu() -> void:
	modal_root.visible = false
	if mode == "online" and game_active:
		_show_online_ingame()
		return
	if mode == "online":
		mode = "ai"
	menu_box.custom_minimum_size.x = 680
	for c in menu_box.get_children():
		menu_box.remove_child(c)
		c.queue_free()
	var t1 := UI.label("DEFCON", 76, UI.glow(UI.ORANGE, 1.5), "title")
	t1.add_theme_font_override("font", UI.spaced("title", 12))
	menu_box.add_child(t1)
	var t2 := UI.label("GAMBIT", 30, UI.glow(UI.TEAL, 1.2), "title")
	t2.add_theme_font_override("font", UI.spaced("title", 26))
	menu_box.add_child(t2)
	var sub := UI.label("Strategische Simulation · Gegner: HELIOS (%s)" % ("Stockfish 19" if engine.available else "Stockfish nicht gefunden – Notfallkern"), 17, UI.MUTED)
	menu_box.add_child(sub)
	update_slot = VBoxContainer.new()
	menu_box.add_child(update_slot)
	_fill_update_slot()
	var gap := Control.new()
	gap.custom_minimum_size.y = 10
	menu_box.add_child(gap)
	menu_box.add_child(_opt_row("GEGNER", [["HELIOS", "ai"], ["ZWEI SPIELER", "2p"]], mode, func(x): mode = x))
	if mode == "ai":
		menu_box.add_child(_opt_row("SEITE", [["WEISS", "w"], ["SCHWARZ", "b"], ["ZUFALL", "r"]], side_pref, func(x): side_pref = x))
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		var l := UI.label("STÄRKE", 14, UI.MUTED, "mono")
		l.custom_minimum_size.x = 120
		h.add_child(l)
		var sl := HSlider.new()
		sl.min_value = 1320
		sl.max_value = 3190
		sl.step = 10
		sl.value = elo
		sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var vl := UI.label("", 15, UI.GOLD, "mono")
		vl.custom_minimum_size.x = 230
		vl.text = "Elo %d · %s" % [elo, _elo_name(elo)] if elo < 3190 else "MAX · " + _elo_name(elo)
		sl.value_changed.connect(func(val):
			elo = int(val)
			vl.text = "Elo %d · %s" % [elo, _elo_name(elo)] if elo < 3190 else "MAX · " + _elo_name(elo))
		h.add_child(sl)
		h.add_child(vl)
		menu_box.add_child(h)
	menu_box.add_child(_opt_row("KÄMPFE", [["KINOREIF", "full"], ["SCHNELL", "short"], ["AUS", "off"]], battle_mode, func(x): battle_mode = x))
	var gap2 := Control.new()
	gap2.custom_minimum_size.y = 10
	menu_box.add_child(gap2)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var start := UI.button("NEUE PARTIE", _start_game, true)
	start.custom_minimum_size = Vector2(0, 54)
	start.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	start.add_theme_font_size_override("font_size", 18)
	row.add_child(start)
	if game_active:
		var cont := UI.button("WEITERSPIELEN", func():
			menu_root.visible = false
			engine.set_elo(elo))
		cont.custom_minimum_size = Vector2(0, 54)
		cont.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(cont)
	var school := UI.button("SCHACHSCHULE", _show_school)
	school.custom_minimum_size = Vector2(190, 54)
	row.add_child(school)
	var online := UI.button("ONLINE", _show_online)
	online.custom_minimum_size = Vector2(130, 54)
	row.add_child(online)
	var sett := UI.button("EINSTELLUNGEN", _show_settings)
	sett.custom_minimum_size = Vector2(180, 54)
	row.add_child(sett)
	var quit := UI.button("BEENDEN", func(): get_tree().quit())
	quit.custom_minimum_size = Vector2(150, 54)
	row.add_child(quit)
	menu_box.add_child(row)
	menu_box.add_child(UI.label("ESC Menü · V 2D/3D · F11 Vollbild · M Effekte an/aus", 15, UI.MUTED, "mono"))
	menu_root.visible = true
	_update_hud()

# ================================================================= settings

func _load_settings() -> void:
	var cf := ConfigFile.new()
	if cf.load(SETTINGS_FILE) == OK:
		for k in settings:
			settings[k] = cf.get_value("settings", k, settings[k])
	_apply_settings()

func _save_settings() -> void:
	var cf := ConfigFile.new()
	for k in settings:
		cf.set_value("settings", k, settings[k])
	cf.save(SETTINGS_FILE)
	_apply_settings()

func _apply_settings() -> void:
	if settings.gfx == "auto":
		gfx_level = str(settings.auto_lvl)
		if fps_cap != int(settings.auto_cap):
			_set_fps_cap(int(settings.auto_cap))
	_apply_graphics(gfx_level if settings.gfx == "auto" else str(settings.gfx))
	net.use_custom = settings.relay == "custom" and str(settings.url).strip_edges() != ""
	net.custom_url = str(settings.url).strip_edges()
	net.custom_user = str(settings.user)
	net.custom_pass = str(settings.pass)
	if board2d:
		board2d.visible = settings.view2d
		board2d.queue_redraw()

## The 3D scene is always rendered at the full screen resolution – upscaling a lower resolution
## looked pixelated on Retina screens. Smoothness comes from the effects and the frame cap instead.
## Measured on a MacBook Pro M1 in Retina fullscreen (2880 × 1800): HOCH 26 fps, MITTEL 35,
## NIEDRIG 40 – so such machines run an even 30 fps (better than uneven 35 on a 60 Hz screen).
## HOCH: reflections, ambient occlusion, SMAA · MITTEL: no reflections, FXAA
## NIEDRIG: no reflections / AO, FXAA
func _apply_graphics(level: String) -> void:
	gfx_level = level
	if world_env == null:
		return
	var vpt := get_viewport()
	vpt.msaa_3d = Viewport.MSAA_DISABLED
	world_env.ssr_enabled = level == "hoch"
	world_env.ssao_enabled = level != "niedrig"
	vpt.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA if level == "hoch" else Viewport.SCREEN_SPACE_AA_FXAA
	vpt.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	vpt.scaling_3d_scale = 1.0
	if not perf_on:
		var win := get_window().size
		print("GRAFIK %s: Fenster %dx%d, volle Auflösung, %s" % [level, win.x, win.y, "30 Bilder/s fest" if fps_cap == 30 else "Bildrate des Bildschirms"])

func _set_fps_cap(cap: int) -> void:
	fps_cap = cap
	Engine.max_fps = cap
	if settings.gfx == "auto":
		settings.auto_cap = cap

## Watches the frame time for a few seconds at a time.
## 1. The display rate (60 Hz) cannot be held -> lock to an even 30 fps (any setting).
## 2. Even 30 fps cannot be held -> AUTO switches to the next lower level; only below NIEDRIG
##    does it start to lower the 3D resolution, as the very last resort for slow machines.
## What AUTO found is remembered, so the next start begins there.
func _gfx_watch(delta: float) -> void:
	# a window in the background is barely drawn by the OS and would fake fast frames
	if cinematic or perf_on or shot_mode or not (get_window().has_focus() or OS.get_environment("GFX_SLOW_MS") != ""):
		_gfx_acc = 0.0
		_gfx_frames = 0
		return
	var slow_test := OS.get_environment("GFX_SLOW_MS")    # test hook: simulate a slower machine
	if slow_test != "":
		OS.delay_usec(int(float(slow_test) * 1000.0 * (1.6 if gfx_level == "hoch" else (1.25 if gfx_level == "mittel" else 1.0))))
	_gfx_acc += delta
	_gfx_frames += 1
	if _gfx_acc < 2.0:
		return
	var avg := _gfx_acc / _gfx_frames
	_gfx_acc = 0.0
	_gfx_frames = 0
	var refresh := clampf(DisplayServer.screen_get_refresh_rate(), 30.0, 120.0)
	if fps_cap == 0:
		_gfx_slow = _gfx_slow + 1 if avg > 1.1 / refresh else 0
		if _gfx_slow >= 2:
			_gfx_slow = 0
			print("GRAFIK: %.1f ms pro Bild -> gleichmäßig 30 Bilder/s" % (avg * 1000.0))
			_set_fps_cap(30)
			_save_settings_quiet()
		return
	_gfx_slow = _gfx_slow + 1 if avg > 1.06 / 30.0 else 0
	if _gfx_slow < 2 or settings.gfx != "auto":
		return
	_gfx_slow = 0
	if gfx_level != "niedrig":
		var next: String = GFX_LEVELS[GFX_LEVELS.find(gfx_level) + 1]
		print("GRAFIK AUTO: %.1f ms pro Bild -> %s" % [avg * 1000.0, next])
		settings.auto_lvl = next
		_apply_graphics(next)
		_save_settings_quiet()
	elif get_viewport().scaling_3d_scale > 0.71:
		var vpt := get_viewport()
		vpt.scaling_3d_scale = maxf(0.7, vpt.scaling_3d_scale - 0.1)
		vpt.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
		print("GRAFIK AUTO: %.1f ms pro Bild -> 3D-Auflösung %d %%" % [avg * 1000.0, int(vpt.scaling_3d_scale * 100)])

func _save_settings_quiet() -> void:
	var cf := ConfigFile.new()
	for k in settings:
		cf.set_value("settings", k, settings[k])
	cf.save(SETTINGS_FILE)

func _toggle_2d() -> void:
	settings.view2d = not settings.view2d
	_save_settings()
	selected = -1
	targets = []
	_refresh_marks()

func _show_settings() -> void:
	_clear_menu(900)
	_menu_title("EINSTELLUNGEN", UI.GOLD)
	menu_box.add_child(_opt_row("ANSICHT", [["3D", "3d"], ["2D VON OBEN", "2d"]], "2d" if settings.view2d else "3d", func(x):
		settings.view2d = x == "2d"
		_save_settings()))
	menu_box.add_child(_opt_row("GRAFIK", [["AUTO", "auto"], ["HOCH", "hoch"], ["MITTEL", "mittel"], ["NIEDRIG", "niedrig"]], str(settings.gfx), func(x):
		settings.gfx = x
		# a new choice gets a fresh try at the full display rate
		settings.auto_lvl = "hoch"
		settings.auto_cap = 0
		_set_fps_cap(0)
		_gfx_slow = 0
		_save_settings()))
	menu_box.add_child(_opt_row("BRETT DREHEN", [["AN", "on"], ["AUS", "off"]], "on" if settings.rotate else "off", func(x):
		settings.rotate = x == "on"
		_save_settings()))
	var hint := UI.label("Brett drehen: Bei ZWEI SPIELER dreht sich das Brett zu der Seite, die am Zug ist.", 15, UI.MUTED)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	menu_box.add_child(hint)
	menu_box.add_child(_opt_row("KÄMPFE", [["KINOREIF", "full"], ["SCHNELL", "short"], ["AUS", "off"]], battle_mode, func(x): battle_mode = x))
	menu_box.add_child(_opt_row("SCHACHUHR", TIME_CONTROLS, str(settings.clock), func(x):
		settings.clock = x
		_save_settings()))
	var ch := UI.label("Schachuhr: Minuten pro Spieler + Sekunden Zuschlag pro Zug. Gilt gegen HELIOS, zu zweit und online (dort bestimmt sie, wer das Spiel erstellt).", 15, UI.MUTED)
	ch.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	menu_box.add_child(ch)
	menu_box.add_child(UI.header("ONLINE-SERVER", UI.GOLD))
	menu_box.add_child(_opt_row("SERVER", [["ÖFFENTLICHES RELAIS", "public"], ["EIGENER MQTT-SERVER", "custom"]], settings.relay, func(x):
		settings.relay = x
		_save_settings()
		_show_settings()))
	if settings.relay == "custom":
		var fields := {}
		for f in [["url", "ADRESSE", "z. B. mqtt://192.168.1.20:1883 oder wss://mqtt.example.org:8884/mqtt", false],
				["user", "BENUTZER", "optional", false], ["pass", "PASSWORT", "optional", true]]:
			var h := HBoxContainer.new()
			h.add_theme_constant_override("separation", 8)
			var l := UI.label(f[1], 16, UI.MUTED, "mono")
			l.custom_minimum_size.x = 140
			h.add_child(l)
			var le := LineEdit.new()
			le.text = str(settings[f[0]])
			le.placeholder_text = f[2]
			le.secret = f[3]
			le.custom_minimum_size = Vector2(0, 42)
			le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			le.add_theme_font_override("font", UI.font("mono"))
			le.add_theme_font_size_override("font_size", 17)
			h.add_child(le)
			fields[f[0]] = le
			menu_box.add_child(h)
		var info := UI.label("Beide Spieler tragen denselben Server ein. Codes für einen eigenen Server beginnen mit X. Unterstützt: ws://, wss:// (WebSocket) sowie mqtt://, mqtts:// (Standard-MQTT, Port 1883/8883).", 15, UI.MUTED)
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		menu_box.add_child(info)
		var res := UI.label("", 16, UI.TEAL, "mono")
		res.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var store := func() -> String:
			for k in fields:
				settings[k] = (fields[k] as LineEdit).text.strip_edges()
			var e: String = Net.check_url(settings.url)
			_save_settings()
			return e
		var brow := HBoxContainer.new()
		brow.add_theme_constant_override("separation", 8)
		var save := UI.button("SPEICHERN", func():
			var e: String = store.call()
			res.text = e if e != "" else "Gespeichert."
			res.add_theme_color_override("font_color", UI.RED if e != "" else UI.TEAL))
		save.custom_minimum_size = Vector2(170, 44)
		brow.add_child(save)
		var test := UI.button("VERBINDUNG TESTEN", func():
			var e: String = store.call()
			if e != "":
				res.text = e
				res.add_theme_color_override("font_color", UI.RED)
				return
			res.add_theme_color_override("font_color", UI.TEAL)
			res.text = "Teste …"
			res.text = await _test_server()
			res.add_theme_color_override("font_color", UI.GREEN if res.text.begins_with("✓") else UI.RED), true)
		test.custom_minimum_size = Vector2(240, 44)
		brow.add_child(test)
		menu_box.add_child(brow)
		menu_box.add_child(res)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	var back := UI.button("ZURÜCK", _show_menu)
	back.custom_minimum_size = Vector2(170, 46)
	row.add_child(back)
	menu_box.add_child(row)
	menu_root.visible = true

## Connects to the configured private server once and reports the result.
func _test_server() -> String:
	var t = Net.new()
	add_child(t)
	t.use_custom = true
	t.custom_url = net.custom_url
	t.custom_user = net.custom_user
	t.custom_pass = net.custom_pass
	var last := [""]
	t.status_changed.connect(func(x): last[0] = x)
	t.host("w")
	var t0 := Time.get_ticks_msec()
	while not t.connected and Time.get_ticks_msec() - t0 < 10000:
		await get_tree().create_timer(0.2).timeout
		if str(last[0]).begins_with("Keine Verbindung"):
			break
	var ok: bool = t.connected
	t.stop()
	t.queue_free()
	return "✓ Verbindung zum Server steht." if ok else "✗ " + (str(last[0]) if last[0] != "" else "Keine Antwort vom Server.")

# ================================================================= 2D board (top view)

const GLYPH2D := {"K": "♚", "Q": "♛", "R": "♜", "B": "♝", "N": "♞", "P": "♟"}
const LETTER := {"K": "K", "Q": "D", "R": "T", "B": "L", "N": "S", "P": "B"}

## Board geometry inside the 2D overlay: [origin, square size, flipped]
func _geo2d() -> Array:
	var w := board2d.size.x - 430.0   # keep the side panel free
	var top := 240.0 if lesson_card and lesson_card.visible else 96.0
	var h := board2d.size.y - top - 150.0
	var sz := floorf(minf(w - 120.0, h) / 8.0)
	var origin := Vector2(floorf((w - sz * 8.0) / 2.0) + 20.0, top + floorf((h - sz * 8.0) / 2.0))
	return [origin, sz, _bottom_2d() == "b"]

func _bottom_2d() -> String:
	if mode == "2p" and lesson.is_empty():
		return logic.turn if settings.rotate else "w"
	return player_color

func _sq_rect(sq: int, g: Array) -> Rect2:
	var f := sq % 8
	var r := sq / 8
	var col := 7 - f if g[2] else f
	var row := r if g[2] else 7 - r
	return Rect2(g[0] + Vector2(col, row) * g[1], Vector2(g[1], g[1]))

func _draw_2d() -> void:
	var ci := board2d
	var g := _geo2d()
	var sz: float = g[1]
	ci.draw_rect(Rect2(Vector2.ZERO, Vector2(board2d.size.x - 410.0, board2d.size.y)), Color(0.015, 0.025, 0.04, 0.97))
	var frame := Rect2(g[0] - Vector2(10, 10), Vector2(sz * 8 + 20, sz * 8 + 20))
	ci.draw_rect(frame, Color(0.05, 0.08, 0.11))
	ci.draw_rect(frame, UI.TEAL_DIM, false, 2.0)
	if _font2d == null:
		var sf := SystemFont.new()
		sf.font_names = PackedStringArray(["Apple Symbols", "Segoe UI Symbol", "DejaVu Sans", "Noto Sans Symbols2", "Noto Sans Symbols", "FreeSerif"])
		_font2d = sf
		_glyphs_ok = sf.has_char("♚".unicode_at(0))
	var mono := UI.font("mono")
	var check_sq: int = logic.king_sq(logic.turn) if logic.in_check(logic.turn) else -1
	for sq in 64:
		var rc := _sq_rect(sq, g)
		var light: bool = (sq % 8 + sq / 8) % 2 == 1
		var c := Color(0.76, 0.81, 0.86) if light else Color(0.25, 0.32, 0.41)
		if sq in last_move:
			c = c.lerp(Color(1.0, 0.72, 0.3), 0.45)
		if sq == selected:
			c = c.lerp(Color(0.3, 0.9, 1.0), 0.55)
		if sq == check_sq:
			c = c.lerp(Color(1.0, 0.15, 0.1), 0.65)
		ci.draw_rect(rc, c)
	# coordinates
	for i in 8:
		var fl := "abcdefgh"[7 - i if g[2] else i]
		var rk := str(i + 1 if g[2] else 8 - i)
		ci.draw_string(mono, g[0] + Vector2(i * sz + sz * 0.5 - 5, sz * 8 + 28), fl, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, UI.MUTED)
		ci.draw_string(mono, g[0] + Vector2(-26, i * sz + sz * 0.5 + 6), rk, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, UI.MUTED)
	# pieces
	for sq in 64:
		var p: String = logic.board[sq]
		if p == "":
			continue
		var rc := _sq_rect(sq, g)
		var white := p[0] == "w"
		var fill := Color(0.97, 0.97, 0.94) if white else Color(0.09, 0.09, 0.11)
		var edge := Color(0.08, 0.1, 0.13) if white else Color(1.0, 0.55, 0.25)
		var txt: String = GLYPH2D[p[1]] if _glyphs_ok else LETTER[p[1]]
		var fnt: Font = _font2d if _glyphs_ok else UI.font("title")
		var fs := int(sz * (0.82 if _glyphs_ok else 0.6))
		var ts := fnt.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		var pos := rc.position + Vector2((sz - ts.x) / 2.0, (sz + fnt.get_ascent(fs) - fnt.get_descent(fs)) / 2.0)
		ci.draw_string_outline(fnt, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, maxi(3, int(sz * 0.06)), edge)
		ci.draw_string(fnt, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, fill)
	# move targets
	for m in targets:
		var rc := _sq_rect(m.to, g)
		if logic.board[m.to] != "" or m.get("ep", false):
			ci.draw_arc(rc.get_center(), sz * 0.44, 0, TAU, 40, Color(1.0, 0.3, 0.2, 0.9), 4.0)
		else:
			ci.draw_circle(rc.get_center(), sz * 0.14, Color(0.2, 0.85, 1.0, 0.85))
	# suggestion arrow
	if arrow_sq[0] >= 0:
		var a := _sq_rect(arrow_sq[0], g).get_center()
		var b := _sq_rect(arrow_sq[1], g).get_center()
		var dir := (b - a).normalized()
		var side := Vector2(-dir.y, dir.x)
		var col := Color(1.0, 0.78, 0.3, 0.85)
		var tip := b - dir * sz * 0.12
		var base := tip - dir * sz * 0.42
		ci.draw_line(a + dir * sz * 0.2, base, col, sz * 0.16)
		ci.draw_colored_polygon(PackedVector2Array([tip, base + side * sz * 0.26, base - side * sz * 0.26]), col)

func _input_2d(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		var g := _geo2d()
		var rel: Vector2 = (ev.position - g[0]) / g[1]
		if rel.x < 0 or rel.y < 0 or rel.x >= 8 or rel.y >= 8:
			_click_square(-1)
			return
		var col := int(rel.x)
		var row := int(rel.y)
		var f := 7 - col if g[2] else col
		var r := row if g[2] else 7 - row
		_click_square(r * 8 + f)

# ================================================================= online duel

func _clear_menu(width: float) -> void:
	modal_root.visible = false
	for c in menu_box.get_children():
		menu_box.remove_child(c)
		c.queue_free()
	menu_box.custom_minimum_size.x = width

func _menu_title(text: String, col: Color) -> void:
	var t := UI.label(text, 46, UI.glow(col, 1.4), "title")
	t.add_theme_font_override("font", UI.spaced("title", 8))
	menu_box.add_child(t)

## Lobby: create a game (get a code) or join one with a code.
func _show_online() -> void:
	_clear_menu(860)
	_menu_title("ONLINE-DUELL", UI.TEAL)
	menu_box.add_child(UI.label("Spiele gegen einen Menschen an einem anderen Rechner – ohne Server, ohne VPN, ohne Anmeldung. Einer erstellt ein Spiel und schickt den Code per SMS, WhatsApp oder Mail, der andere gibt ihn ein.", 18, UI.MUTED))
	(menu_box.get_child(menu_box.get_child_count() - 1) as Label).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var srv := UI.label("Server: " + ("eigener MQTT-Server · " + str(settings.url) if settings.relay == "custom" and settings.url != "" else "öffentliches Relais (kostenlos)") + "   ·   ändern unter EINSTELLUNGEN", 15, UI.MUTED, "mono")
	menu_box.add_child(srv)
	menu_box.add_child(UI.header("SPIEL ERSTELLEN", UI.GOLD))
	var pick := ["w"]
	var crow := HBoxContainer.new()
	crow.add_theme_constant_override("separation", 8)
	var cl := UI.label("ICH SPIELE", 16, UI.MUTED, "mono")
	cl.custom_minimum_size.x = 140
	crow.add_child(cl)
	var cbtns := []
	for o in [["WEISS", "w"], ["SCHWARZ", "b"], ["ZUFALL", "r"]]:
		var b := UI.button(o[0], func():
			pick[0] = o[1]
			for i in cbtns.size():
				cbtns[i].modulate = Color(1, 1, 1) if ["w", "b", "r"][i] == o[1] else Color(0.55, 0.6, 0.65))
		b.custom_minimum_size = Vector2(150, 44)
		cbtns.append(b)
		crow.add_child(b)
	for i in cbtns.size():
		cbtns[i].modulate = Color(1, 1, 1) if i == 0 else Color(0.55, 0.6, 0.65)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	crow.add_child(spacer)
	var create := UI.button("CODE ERZEUGEN", func():
		var c: String = pick[0] if pick[0] != "r" else ["w", "b"].pick_random()
		net.host(c, 0, str(settings.clock))
		_show_online_wait(), true)
	create.custom_minimum_size = Vector2(220, 44)
	crow.add_child(create)
	menu_box.add_child(crow)
	menu_box.add_child(UI.header("SPIEL BEITRETEN", UI.GOLD))
	var jrow := HBoxContainer.new()
	jrow.add_theme_constant_override("separation", 8)
	var le := LineEdit.new()
	le.placeholder_text = "Code eingeben, z. B. 3DV2-Q974"
	le.custom_minimum_size = Vector2(0, 46)
	le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	le.add_theme_font_override("font", UI.font("mono"))
	le.add_theme_font_size_override("font_size", 22)
	le.max_length = 16
	jrow.add_child(le)
	var paste := UI.button("EINFÜGEN", func(): le.text = Net.pretty(Net.normalize(DisplayServer.clipboard_get())))
	paste.custom_minimum_size = Vector2(140, 46)
	jrow.add_child(paste)
	var err := UI.label("", 16, UI.RED)
	var do_join := func():
		var e: String = net.join(le.text)
		if e == "":
			_show_online_wait()
		else:
			err.text = e
	le.text_submitted.connect(func(_t): do_join.call())
	var join := UI.button("BEITRETEN", do_join, true)
	join.custom_minimum_size = Vector2(170, 46)
	jrow.add_child(join)
	menu_box.add_child(jrow)
	menu_box.add_child(err)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	var back := UI.button("ZURÜCK", func():
		net.stop()
		_show_menu())
	back.custom_minimum_size = Vector2(170, 46)
	row.add_child(back)
	menu_box.add_child(row)
	menu_root.visible = true

## Waiting screen: shows the code (host) or the join progress (guest).
func _show_online_wait() -> void:
	_clear_menu(760)
	_menu_title("ONLINE-DUELL", UI.TEAL)
	if net.role == "host":
		menu_box.add_child(UI.label("Dein Spielcode", 16, UI.MUTED, "mono"))
		var code_lbl := UI.label(Net.pretty(net.code), 64, UI.glow(UI.GOLD, 1.4), "mono")
		code_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		menu_box.add_child(code_lbl)
		var info := UI.label("Schick diesen Code per SMS, WhatsApp oder Mail an deinen Gegner. Das Spiel startet automatisch, sobald er beitritt. Du spielst %s." % ("Weiß" if net.my_color == "w" else "Schwarz"), 18, UI.TEXT)
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		menu_box.add_child(info)
		var copy := UI.button("CODE KOPIEREN", func():
			DisplayServer.clipboard_set("Spiel mit mir DEFCON GAMBIT! Mein Spielcode: %s" % Net.pretty(net.code))
			online_status_lbl.text = "Code kopiert – jetzt einfügen und verschicken."
			, true)
		copy.custom_minimum_size = Vector2(0, 50)
		menu_box.add_child(copy)
		# the code may change if the first relay is unreachable → keep the label current
		var tw := code_lbl.create_tween().set_loops()
		tw.tween_interval(0.5)
		tw.tween_callback(func(): code_lbl.text = Net.pretty(net.code))
	else:
		menu_box.add_child(UI.label("Trete Spiel %s bei …" % Net.pretty(net.code), 22, UI.TEXT))
	online_status_lbl = UI.label(net_status, 17, UI.TEAL, "mono")
	online_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	menu_box.add_child(online_status_lbl)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	var back := UI.button("ABBRECHEN", func():
		net.stop()
		_show_online())
	back.custom_minimum_size = Vector2(170, 46)
	row.add_child(back)
	menu_box.add_child(row)
	menu_root.visible = true

func _on_net_joined(_my_color: String) -> void:
	mode = "online"
	Sfx.play("helios")
	_start_game()
	_say("Verbindung steht. Zwei Menschen, ein Brett. Ich sehe nur zu.")

## Applies the opponent's latest state (move, resignation, time, rematch) once nothing is animating.
func _net_try_apply() -> void:
	if mode != "online" or net_pending.is_empty():
		return
	var d := net_pending
	var g := int(d.get("game", 0))
	# rematch handshake for the game that just ended
	if not game_active and g == online_round and bool(d.get("rematch", false)) and not opp_rematch:
		opp_rematch = true
		if my_rematch:
			_start_rematch()
		else:
			_end_modal_refresh()
		return
	# the opponent already started the rematch (we may have missed their request)
	if not game_active and g == online_round + 1 and my_rematch:
		_start_rematch()
		return
	if not game_active or g != online_round:
		return
	if bool(d.get("resign", false)):
		_online_over("SIEG", "Dein Gegner hat aufgegeben.", UI.GREEN, "win")
		return
	if bool(d.get("flag", false)):
		_time_over(Logic.other(player_color))
		return
	if busy or thinking or logic.turn == player_color:
		return
	var mine: Array = logic.uci_moves
	var theirs: Array = d.get("moves", [])
	if theirs.size() != mine.size() + 1:
		return
	for i in mine.size():
		if str(theirs[i]) != str(mine[i]):
			return
	var m = logic.find_uci(str(theirs[-1]))
	if m != null:
		var opp := Logic.other(player_color)
		var ck = d.get("clock", {})
		if clock_on and typeof(ck) == TYPE_DICTIONARY and ck.has(opp):
			clock[opp] = float(ck[opp])
		_execute(m)

func _net_send(extra := {}) -> void:
	var st := {"game": online_round, "moves": logic.uci_moves.duplicate(), "clock": {"w": int(clock.w), "b": int(clock.b)},
		"rematch": my_rematch, "flag": my_flag}
	st.merge(extra, true)
	net.send_state(st)

func _online_resign() -> void:
	_net_send({"resign": true})
	menu_root.visible = false
	_online_over("AUFGEGEBEN", "Du hast das Online-Duell aufgegeben.", UI.RED, "lose")

func _online_over(title: String, text: String, col: Color, sfx: String) -> void:
	game_active = false
	Sfx.play(sfx)
	_end_modal(title, text, col)
	_update_hud()

## End-of-game window; online it offers a rematch.
func _end_modal(title: String, text: String, col: Color) -> void:
	end_info = {"title": title, "text": text, "col": col}
	if mode != "online":
		_modal(title, text, col, [["NEUE PARTIE", _start_game], ["MENÜ", _show_menu]])
		return
	var t := text
	if my_rematch:
		t += "\n\n[color=#4fd8d0]Revanche angefragt – warte auf deinen Gegner …[/color]"
	elif opp_rematch:
		t += "\n\n[color=#ffd27a]Dein Gegner möchte eine Revanche![/color]"
	var buttons := []
	if not my_rematch:
		buttons.append(["REVANCHE (FARBEN TAUSCHEN)", _ask_rematch])
	buttons.append(["ONLINE-MENÜ", func():
		_online_leave()
		_show_online()])
	buttons.append(["HAUPTMENÜ", _online_leave])
	_modal(title, t, col, buttons)

func _end_modal_refresh() -> void:
	if not end_info.is_empty() and modal_root.visible:
		_end_modal(end_info.title, end_info.text, end_info.col)

func _ask_rematch() -> void:
	my_rematch = true
	_net_send()
	if opp_rematch:
		_start_rematch()
	else:
		_end_modal_refresh()

func _start_rematch() -> void:
	online_round += 1
	net.swap_colors()
	_start_game()
	_net_send()
	_say("Revanche. Diesmal mit vertauschten Farben.")

# ================================================================= chess clock

func _clock_setup(tc: String) -> void:
	clock_on = tc != "" and lesson.is_empty()
	if clock_on:
		var mins := float(tc.get_slice("+", 0))
		clock_inc = float(tc.get_slice("+", 1)) * 1000.0
		clock = {"w": mins * 60000.0, "b": mins * 60000.0}
	if clock_box:
		clock_box.visible = clock_on
	_update_clock_labels()

func _tick_clock(delta: float) -> void:
	if not clock_on or not game_active or busy or cinematic or not lesson.is_empty():
		return
	if menu_root.visible and mode != "online":
		return  # paused while the menu is open (not possible online)
	var c: String = logic.turn
	clock[c] = maxf(0.0, clock[c] - delta * 1000.0)
	_update_clock_labels()
	if clock[c] <= 0.0:
		if mode == "online" and c != player_color:
			return  # the opponent reports their own time-out
		_time_over(c)

func _update_clock_labels() -> void:
	_update_clock3d()
	if clock_lbls.is_empty():
		return
	for c in ["w", "b"]:
		var ms: float = clock[c]
		var secs := int(ceil(ms / 1000.0))
		var txt := "%d:%02d" % [secs / 60, secs % 60]
		if ms < 10000.0:
			txt = "%.1f" % (ms / 1000.0)
		var l: Label = clock_lbls[c]
		l.text = ("WEISS " if c == "w" else "SCHWARZ ") + txt
		var running: bool = game_active and logic.turn == c
		var col := UI.TEXT if running else UI.MUTED
		if ms < 20000.0:
			col = UI.RED
		l.add_theme_color_override("font_color", col)
		var pc := l.get_parent() as PanelContainer
		var edge := (UI.TEAL if c == "w" else UI.ORANGE) if running else UI.LINE
		pc.add_theme_stylebox_override("panel", UI.sb(Color(0.04, 0.07, 0.1, 0.9), edge, 2 if running else 1, 4, 6.0))

## `loser` ran out of time. With nothing left to mate, the opponent only draws.
func _time_over(loser: String) -> void:
	if not game_active:
		return
	game_active = false
	clock[loser] = 0.0
	_update_clock_labels()
	var winner := Logic.other(loser)
	var can_mate: bool = _can_mate(winner)
	var who := "WEISS" if loser == "w" else "SCHWARZ"
	if mode == "online" and loser == player_color:
		my_flag = true
		_net_send()
	var title := ""
	var text := ""
	var col := UI.TEAL
	var sfx := "helios"
	if not can_mate:
		title = "REMIS"
		text = "Die Zeit von %s ist abgelaufen – aber der Gegner kann nicht mehr mattsetzen." % who
	elif mode == "2p":
		title = "ZEIT ABGELAUFEN · %s GEWINNT" % ("WEISS" if winner == "w" else "SCHWARZ")
		text = "Die Uhr von %s ist abgelaufen." % who
		sfx = "win"
	elif winner == player_color:
		title = "SIEG AUF ZEIT"
		text = "Die Zeit deines Gegners ist abgelaufen." if mode == "online" else "[color=#ffd27a]HELIOS:[/color] Meine Uhr ist abgelaufen. Ein Rechenfehler, den ich nicht wiederholen werde."
		col = UI.GREEN
		sfx = "win"
	else:
		title = "ZEIT ABGELAUFEN"
		text = "Deine Zeit ist abgelaufen." if mode == "online" else "[color=#ffd27a]HELIOS:[/color] Ihre Zeit ist abgelaufen. Ich hätte gewartet – die Regeln nicht."
		col = UI.RED
		sfx = "lose"
	Sfx.play(sfx)
	_end_modal(title, text, col)
	_update_hud()

func _online_leave() -> void:
	online_round = 0
	net.stop()
	game_active = false
	mode = "ai"
	modal_root.visible = false
	_show_menu()

## ESC menu during an online game.
func _show_online_ingame() -> void:
	_clear_menu(620)
	_menu_title("ONLINE-DUELL", UI.TEAL)
	menu_box.add_child(UI.label("Code %s · %s" % [Net.pretty(net.code), "Gegner verbunden" if net.opponent_online() else "Gegner gerade nicht erreichbar"], 18, UI.MUTED))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var cont := UI.button("WEITERSPIELEN", func(): menu_root.visible = false, true)
	cont.custom_minimum_size = Vector2(0, 54)
	cont.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(cont)
	var res := UI.button("AUFGEBEN", _online_resign)
	res.custom_minimum_size = Vector2(160, 54)
	row.add_child(res)
	var leave := UI.button("VERLASSEN", _online_leave)
	leave.custom_minimum_size = Vector2(160, 54)
	row.add_child(leave)
	menu_box.add_child(row)
	menu_box.add_child(UI.label("Verlassen beendet die Partie für beide.", 15, UI.MUTED, "mono"))
	menu_root.visible = true

# ================================================================= move suggestion arrow

const ARROW_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 tint : source_color = vec4(1.0, 0.78, 0.3, 1.0);
uniform float len = 3.0;
uniform float appear = 0.0;
void fragment() {
	float along = UV.x;
	float across = abs(UV.y - 0.5) * 2.0;
	// soft edges + brighter spine
	float edge = smoothstep(1.0, 0.55, across);
	float spine = smoothstep(0.35, 0.0, across);
	// chevrons flowing towards the target
	float chev = fract(along * len * 1.6 - TIME * 1.4 - across * 0.35);
	float stripes = smoothstep(0.0, 0.12, chev) * smoothstep(0.55, 0.3, chev);
	// fade in from the start square, full strength near the head
	float grow = smoothstep(appear - 0.05, appear, along) ;
	float body = (0.62 + 0.38 * stripes + 0.3 * spine) * edge;
	float fade = mix(0.6, 1.0, smoothstep(0.0, 0.5, along));
	ALBEDO = mix(tint.rgb, vec3(1.0, 0.97, 0.85), stripes * 0.55 + spine * 0.25) * 1.25;
	ALPHA = clamp(body * fade * (1.0 - grow), 0.0, 1.0);
}
"""

func _clear_arrow() -> void:
	arrow_sq = [-1, -1]
	if board2d:
		board2d.queue_redraw()
	for c in arrow_root.get_children():
		c.queue_free()
	suggest_text = ""

## a glowing, animated arrow lying on the board from square a to square b
func _arrow(a: int, b: int, col := Color(1.0, 0.78, 0.3)) -> void:
	_clear_arrow()
	arrow_sq = [a, b]
	var p0 := sq_pos(a)
	var p1 := sq_pos(b)
	var d := p1 - p0
	d.y = 0.0
	var full := d.length()
	if full < 0.1:
		return
	var dir := d / full
	var side := Vector3(-dir.z, 0, dir.x)
	var start := 0.28
	var head_len := 0.48
	var tip := full - 0.12
	var w := 0.15
	var hw := 0.4
	var y := 0.025
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var L := tip
	# shaft quad (uv.x = along 0..1, uv.y = across 0..1, 0.5 = centre)
	var pts := [
		[start, -w], [tip - head_len, -w], [tip - head_len, w], [start, w],
	]
	var quad := [0, 1, 2, 0, 2, 3]
	for i in quad:
		var q: Array = pts[i]
		st.set_uv(Vector2(q[0] / L, 0.5 + q[1] / (2.0 * hw)))
		st.add_vertex(p0 + dir * q[0] + side * q[1] + Vector3.UP * y)
	# head triangle
	for q in [[tip - head_len, -hw], [tip, 0.0], [tip - head_len, hw]]:
		st.set_uv(Vector2(q[0] / L, 0.5 + q[1] / (2.0 * hw)))
		st.add_vertex(p0 + dir * q[0] + side * q[1] + Vector3.UP * y)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	if _arrow_shader == null:
		_arrow_shader = Shader.new()
		_arrow_shader.code = ARROW_SHADER
	var sm := ShaderMaterial.new()
	sm.shader = _arrow_shader
	sm.set_shader_parameter("tint", col)
	sm.set_shader_parameter("len", full)
	sm.set_shader_parameter("appear", 0.0)
	mi.material_override = sm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arrow_root.add_child(mi)
	# grows from the piece to the target
	var tw := mi.create_tween()
	tw.tween_method(func(v: float): sm.set_shader_parameter("appear", v), 0.0, 1.05, 0.45).set_trans(Tween.TRANS_SINE)
	# pulsing ring on the target square
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.33
	tm.outer_radius = 0.40
	tm.rings = 40
	ring.mesh = tm
	ring.material_override = Fx.glow_mat(col, 3.0, 0.9)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.position = p1 + Vector3.UP * 0.02
	arrow_root.add_child(ring)
	var rt := ring.create_tween().set_loops()
	rt.tween_property(ring, "scale", Vector3(1.12, 1, 1.12), 0.6).set_trans(Tween.TRANS_SINE)
	rt.tween_property(ring, "scale", Vector3.ONE, 0.6).set_trans(Tween.TRANS_SINE)
	Sfx.play("select", 1.4)

## shows the best move for the side to move (engine) or the lesson move
func _request_suggest() -> void:
	# automatic arrow only in the chess school; in a normal game help comes from H / TIPP
	if lesson.is_empty() or not suggest_on or not game_active or not _human_turn():
		return
	if not lesson.is_empty():
		var m = logic.find_uci(lesson.steps[lesson_step][0]) if lesson_step < lesson.steps.size() else null
		if m != null:
			_arrow(m.from, m.to)
			suggest_text = _de(logic.to_san(m))
			_update_hud()
		return
	if not engine.available:
		return
	if engine.busy:
		suggest_pending = true
		return
	suggest_ply = logic.uci_moves.size()
	search_turn = logic.turn
	engine.go(logic.uci_moves, 700, "suggest", logic.start_fen)

# ================================================================= chess school

## text for the chosen audience: a step [uci, kids, adults] or a {"k":…, "e":…} dict
func _lt(x) -> String:
	if x is Array:
		return x[1] if lesson_aud == "k" else x[2]
	return x.get(lesson_aud if lesson_aud == "k" else "e", "")

func _build_lesson_card() -> void:
	lesson_card = PanelContainer.new()
	var st := UI.sb(Color(0.03, 0.05, 0.08, 0.92), UI.LINE, 1, 6, 16.0)
	st.border_width_top = 3
	st.border_color = UI.GOLD
	lesson_card.add_theme_stylebox_override("panel", st)
	lesson_card.anchor_left = 0.5
	lesson_card.anchor_right = 0.5
	lesson_card.offset_left = -400
	lesson_card.offset_right = 360
	lesson_card.offset_top = 14
	lesson_card.visible = false
	hud.add_child(lesson_card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	lesson_card.add_child(v)
	lesson_head = UI.label("", 15, UI.GOLD, "mono")
	v.add_child(lesson_head)
	lesson_text = RichTextLabel.new()
	lesson_text.bbcode_enabled = true
	lesson_text.fit_content = true
	lesson_text.scroll_active = false
	lesson_text.add_theme_font_size_override("normal_font_size", 20)
	lesson_text.add_theme_font_size_override("bold_font_size", 20)
	v.add_child(lesson_text)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.alignment = BoxContainer.ALIGNMENT_END
	for b in [["ZEIGEN", _lesson_show], ["NEU STARTEN", func(): _start_lesson(lesson)], ["SCHACHSCHULE", _show_school]]:
		var bt := UI.button(b[0], b[1])
		bt.custom_minimum_size = Vector2(140, 36)
		row.add_child(bt)
	v.add_child(row)

func _load_progress() -> void:
	var cf := ConfigFile.new()
	if cf.load(PROGRESS_FILE) == OK:
		for k in cf.get_section_keys("done") if cf.has_section("done") else []:
			lessons_done[k] = true

func _mark_done(id: String) -> void:
	lessons_done[id] = true
	var cf := ConfigFile.new()
	for k in lessons_done:
		cf.set_value("done", k, true)
	cf.save(PROGRESS_FILE)

func _reset_progress() -> void:
	lessons_done.clear()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PROGRESS_FILE))
	_show_school()

func _show_school() -> void:
	modal_root.visible = false
	for c in menu_box.get_children():
		menu_box.remove_child(c)
		c.queue_free()
	menu_box.custom_minimum_size.x = 960
	var t := UI.label("SCHACHSCHULE", 46, UI.glow(UI.GOLD, 1.4), "title")
	t.add_theme_font_override("font", UI.spaced("title", 8))
	menu_box.add_child(t)
	menu_box.add_child(UI.label("Lernen mit HELIOS: Eröffnungen, berühmte Fallen und Taktik. Nach jeder Lektion kannst du ab der Stellung gegen HELIOS weiterspielen.", 18, UI.MUTED))
	var aud := HBoxContainer.new()
	aud.add_theme_constant_override("separation", 8)
	var al := UI.label("ERKLÄRUNGEN", 16, UI.MUTED, "mono")
	al.custom_minimum_size.x = 140
	aud.add_child(al)
	for o in [["FÜR KINDER", "k"], ["FÜR ERWACHSENE", "e"]]:
		var bt := UI.button(o[0], func():
			lesson_aud = o[1]
			_show_school(), o[1] == lesson_aud)
		bt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bt.custom_minimum_size.y = 40
		aud.add_child(bt)
	menu_box.add_child(aud)
	for cat in Lessons.CATEGORIES:
		var n_all := 0
		var n_done := 0
		for l in Lessons.LESSONS:
			if l.cat == cat[0]:
				n_all += 1
				n_done += 1 if lessons_done.has(l.id) else 0
		var hh := UI.header("%s   %d / %d" % [cat[1], n_done, n_all], UI.GOLD)
		menu_box.add_child(hh)
		var grid := GridContainer.new()
		grid.columns = 4
		grid.add_theme_constant_override("h_separation", 8)
		grid.add_theme_constant_override("v_separation", 8)
		for l in Lessons.LESSONS:
			if l.cat != cat[0]:
				continue
			var done: bool = lessons_done.has(l.id)
			var bt := UI.button(("✓  " if done else "") + l.title, func(): _start_lesson(l))
			bt.custom_minimum_size = Vector2(230, 40)
			if done:
				bt.add_theme_color_override("font_color", UI.GREEN)
				bt.add_theme_color_override("font_hover_color", UI.GREEN.lightened(0.3))
				bt.add_theme_stylebox_override("normal", UI.sb(Color(0.03, 0.12, 0.07), UI.GREEN.darkened(0.35)))
			bt.add_theme_font_size_override("font_size", 16)
			bt.tooltip_text = _lt(l.intro) + "\n(Du spielst %s)" % ("Weiß" if l.side == "w" else "Schwarz")
			grid.add_child(bt)
		menu_box.add_child(grid)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 10)
	var total := 0
	for l in Lessons.LESSONS:
		total += 1 if lessons_done.has(l.id) else 0
	var prog := UI.label("GESCHAFFT: %d / %d" % [total, Lessons.LESSONS.size()], 17, UI.GREEN if total > 0 else UI.MUTED, "mono")
	prog.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(prog)
	if total > 0:
		var rs := UI.button("FORTSCHRITT LÖSCHEN", _reset_progress)
		rs.custom_minimum_size = Vector2(230, 46)
		row.add_child(rs)
	var back := UI.button("ZURÜCK", _show_menu)
	back.custom_minimum_size = Vector2(170, 46)
	row.add_child(back)
	menu_box.add_child(row)
	menu_root.visible = true

func _start_lesson(l: Dictionary) -> void:
	if l.is_empty():
		return
	game_id += 1
	engine.cancel()
	engine.new_game()
	for c in fx_root.get_children():
		c.queue_free()
	lesson = l
	eval_hist.clear()
	_clear_arrow()
	if l.has("fen"):
		logic.load_fen(l.fen)
	else:
		logic.reset()
	_spawn_all()
	player_color = l.side
	yaw = 0.0 if player_color == "w" else PI
	busy = false
	thinking = false
	selected = -1
	targets = []
	last_move = []
	eval_cp = 0
	eval_mate = 0
	game_active = true
	menu_root.visible = false
	modal_root.visible = false
	lesson_step = 0
	lesson_fails = 0
	lesson_prefix = "[color=#cfd8e3]%s[/color]\n\n" % _lt(l.intro)
	lesson_card.visible = true
	lesson_card.modulate.a = 1.0
	_say("Unterricht. Ich bin geduldig – meistens.")
	_refresh_marks()
	_update_hud()
	_lesson_advance()

func _lesson_set(body: String) -> void:
	var total: int = lesson.steps.size()
	var mine := 0
	var done := 0
	for i in total:
		if (i % 2 == 0) == (_first_mover() == player_color):
			mine += 1
			if i < lesson_step:
				done += 1
	lesson_head.text = "%s  ·  %s  ·  ZUG %d / %d" % [_cat_name(lesson.cat), str(lesson.title).to_upper(), mini(done + 1, mine), mine]
	lesson_text.text = body

func _first_mover() -> String:
	return lesson.fen.split(" ")[1] if lesson.has("fen") else "w"

func _cat_name(id: String) -> String:
	for c in Lessons.CATEGORIES:
		if c[0] == id:
			return c[1]
	return ""

func _lesson_advance() -> void:
	var steps: Array = lesson.steps
	if lesson_step >= steps.size():
		_lesson_done()
		return
	var st: Array = steps[lesson_step]
	if logic.turn != player_color:
		var gid := game_id
		_lesson_set(lesson_prefix + "[color=#ffb35c]Der Gegner zieht …[/color]")
		await wait(0.9)
		if gid != game_id or lesson.is_empty():
			return
		lesson_prefix += "[color=#ffb35c]Gegner: [/color]%s\n\n" % _lt(st)
		_execute(logic.find_uci(st[0]))
		return
	lesson_fails = 0
	_lesson_set(lesson_prefix + "[color=#ffd27a][b]DEIN ZUG:[/b][/color] " + _lt(st))
	lesson_prefix = ""
	_request_suggest()

func _lesson_after_move() -> void:
	if engine.available and not engine.busy:
		search_turn = logic.turn
		engine.go(logic.uci_moves, 300, "eval", logic.start_fen)
	var was_mine: bool = logic.turn != player_color  # the move just played was the learner's
	if was_mine:
		lesson_prefix = "[color=#5fe08a]✓ Richtig![/color]  " + lesson_prefix
		Sfx.play("select")
	lesson_step += 1
	_lesson_advance()

func _lesson_check(m: Dictionary) -> bool:
	var want: String = lesson.steps[lesson_step][0]
	if logic.uci(m) == want:
		return true
	lesson_fails += 1
	Sfx.play("check")
	var tip := "Das ist ein erlaubter Zug, aber nicht der Zug dieser Lektion. Lies die Aufgabe noch einmal." if lesson_aud == "k" \
		else "Ein legaler Zug, aber nicht der Lektionszug. Lesen Sie die Aufgabe noch einmal."
	if lesson_fails >= 2:
		tip += " Ich zeige dir die Felder." if lesson_aud == "k" else " Ich markiere die Felder."
		_lesson_show()
	_lesson_set("[color=#ff6b5b]✗ %s[/color]\n\n[color=#ffd27a][b]DEIN ZUG:[/b][/color] %s" % [tip, _lt(lesson.steps[lesson_step])])
	return false

func _lesson_show() -> void:
	if lesson.is_empty() or lesson_step >= lesson.steps.size() or logic.turn != player_color:
		return
	var m = logic.find_uci(lesson.steps[lesson_step][0])
	if m == null:
		return
	_arrow(m.from, m.to)
	suggest_text = _de(logic.to_san(m))
	_update_hud()

func _lesson_done() -> void:
	var l := lesson
	if shot_mode:
		lessons_done[l.id] = true  # test run: don't touch the saved progress
	else:
		_mark_done(l.id)
	var over: bool = logic.status() != ""
	_lesson_set(lesson_prefix + "[color=#5fe08a][b]LEKTION GESCHAFFT![/b][/color]")
	var buttons := []
	if not over:
		buttons.append(["GEGEN HELIOS WEITERSPIELEN", _lesson_continue])
	var nxt := Lessons.next_of(l.id)
	if not nxt.is_empty():
		buttons.append(["NÄCHSTE LEKTION", func(): _start_lesson(nxt)])
	buttons.append(["SCHACHSCHULE", _show_school])
	game_active = not over
	_modal("LEKTION GESCHAFFT", "[b]%s[/b]\n\n%s" % [l.title, _lt(l.outro)], UI.GREEN, buttons)

func _lesson_continue() -> void:
	lesson = {}
	lesson_card.visible = false
	mode = "ai"
	engine.set_elo(elo)
	game_active = true
	_say("Die Lektion ist vorbei. Jetzt spiele ich ernsthaft.")
	_update_hud()
	if logic.turn != player_color:
		_engine_move()
	else:
		_request_suggest()

# ================================================================= screenshots (--shot)

func _shot(name: String) -> void:
	var dir := ProjectSettings.globalize_path("res://").path_join("shots")
	DirAccess.make_dir_recursive_absolute(dir)
	RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_png(dir.path_join(name + ".png"))

## Test: two game windows play a short online game against each other.
func _net_selftest(is_host: bool) -> void:
	var who := "host" if is_host else "guest"
	var code_file := "/tmp/defcon_net_code.txt"
	battle_mode = "short"
	await wait(1.0)
	_show_online()
	await wait(0.5)
	if is_host:
		_shot("n_%s_1_lobby" % who)
		net.host("w", 0, "3+2")
		_show_online_wait()
		while not net.connected:
			await wait(0.2)
		await wait(0.5)
		_shot("n_%s_2_code" % who)
		var f := FileAccess.open(code_file, FileAccess.WRITE)
		f.store_string(Net.pretty(net.code))
		f.close()
	else:
		var code := ""
		while code == "":
			await wait(0.3)
			if FileAccess.file_exists(code_file):
				code = FileAccess.get_file_as_string(code_file).strip_edges()
		DirAccess.remove_absolute(code_file)
		var je: String = net.join(code)
		if je != "":
			print("NETTEST %s JOIN ERROR %s" % [who, je])
		_show_online_wait()
		await wait(0.3)
		_shot("n_%s_2_joining" % who)
	var t0 := Time.get_ticks_msec()
	while mode != "online" or not game_active:
		await wait(0.2)
		if Time.get_ticks_msec() - t0 > 60000:
			print("NETTEST %s FAIL no opponent" % who)
			get_tree().quit(1)
			return
	print("NETTEST %s connected as %s after %.1fs" % [who, player_color, (Time.get_ticks_msec() - t0) / 1000.0])
	var line := ["e2e4", "e7e5", "f1c4", "b8c6", "d1h5", "g8f6", "h5f7"]
	var shot_n := 3
	while game_active and Time.get_ticks_msec() - t0 < 180000:
		await wait(0.4)
		if _human_turn() and logic.uci_moves.size() < line.size():
			await wait(0.8)
			var m = logic.find_uci(line[logic.uci_moves.size()])
			_execute(m)
			if shot_n < 6:
				await wait(0.3)
				_shot("n_%s_%d_game" % [who, shot_n])
				shot_n += 1
	for i in 40:
		await wait(0.25)
		if modal_root.visible:
			break
	await wait(0.6)
	_shot("n_%s_9_end" % who)
	print("NETTEST %s finished moves=%s status=%s result=%s clock=%s" % [who, " ".join(PackedStringArray(logic.uci_moves)), logic.status(), end_info.get("title", "?"), clock])
	# ---- rematch with swapped colours
	if not is_host:
		await wait(2.0)   # host asks first, guest sees the request
		_shot("n_%s_10_rematch_request" % who)
	var old_color := player_color
	_ask_rematch()
	t0 = Time.get_ticks_msec()
	while not (online_round == 1 and game_active):
		await wait(0.2)
		if Time.get_ticks_msec() - t0 > 40000:
			print("NETTEST %s FAIL rematch" % who)
			get_tree().quit(1)
			return
	print("NETTEST %s rematch round=%d color %s -> %s clock=%s" % [who, online_round, old_color, player_color, clock])
	# ---- game 2: two moves, then White lets the clock run out
	var line2 := ["d2d4", "d7d5"]
	while game_active and Time.get_ticks_msec() - t0 < 120000:
		await wait(0.4)
		if not _human_turn():
			continue
		if logic.uci_moves.size() < line2.size():
			await wait(0.6)
			_execute(logic.find_uci(line2[logic.uci_moves.size()]))
		elif player_color == "w" and clock.w > 3000.0:
			clock.w = 2500.0
	for i in 40:
		await wait(0.25)
		if modal_root.visible:
			break
	await wait(0.6)
	_shot("n_%s_11_timeout" % who)
	print("NETTEST %s game2 result=%s clock=%s" % [who, end_info.get("title", "?"), clock])
	get_tree().quit(0)

func _autoshot() -> void:
	await wait(1.5)
	if OS.get_environment("CLOCKSHOT") != "":
		mode = "2p"
		_start_game()
		_clock_setup("5+3")
		clock.w = 187000.0
		clock.b = 15400.0
		_update_clock_labels()
		await wait(1.0)
		_shot("14_clock3d")
		pitch = deg_to_rad(30)
		yaw = 0.25
		dist = 7.5
		_clock3d_press("w")
		await wait(1.4)
		_shot("15_clock3d_close")
		get_tree().quit()
		return
	if OS.get_environment("CLOCKSHOT") != "":
		mode = "2p"
		_start_game()
		_clock_setup("5+3")
		clock.w = 187000.0
		clock.b = 15400.0
		_update_clock_labels()
		await wait(1.0)
		_shot("14_clock3d")
		pitch = deg_to_rad(30)
		yaw = 0.25
		dist = 7.5
		_clock3d_press("w")
		await wait(1.4)
		_shot("15_clock3d_close")
		get_tree().quit()
		return
	_shot("1_menu")
	mode = "2p"
	_start_game()
	for u in ["e2e4", "d7d5", "g1f3", "c8g4"]:
		await _execute(logic.find_uci(u))
	await wait(1.0)
	_shot("2_board")
	# every capture below is filmed: [move, tag] ; null tag = just play it
	var seq := [["e4d5", "P"], ["d8d5", "Q"], ["b1c3", ""], ["g4f3", "B"], ["c3d5", "N"],
		["f3d1", ""], ["e1d1", "K"], ["b7b5", ""], ["a2a4", ""], ["b8c6", ""], ["a4b5", ""], ["e7e6", ""], ["a1a7", "R"]]
	for st in seq:
		var m = logic.find_uci(st[0])
		if m == null:
			print("AUTOSHOT illegal ", st[0])
			break
		if st[1] == "":
			await _execute(m)
			continue
		var done := [false]
		var run := func(): await _execute(m); done[0] = true
		run.call()
		var t0 := Time.get_ticks_msec()
		var k := 0
		while not done[0]:
			await wait(0.3)
			var el := (Time.get_ticks_msec() - t0) / 1000.0
			if el > 0.9 and k < 8:
				_shot("b_%s_%d" % [st[1], k])
				k += 1
		await wait(0.5)
	# wall screens with live engine data
	_request_suggest()
	await wait(2.0)
	var keep_pitch := pitch
	var keep_dist := dist
	pitch = deg_to_rad(12)
	dist = 9.0
	for k in [1, 3, 5, 7, 9]:
		yaw = -TAU * k / 10.0
		await wait(1.2)
		_shot("4_wall_%d" % k)
	pitch = keep_pitch
	dist = keep_dist
	yaw = 0.0
	dist = 16.0
	pitch = deg_to_rad(20)
	await wait(1.2)
	_shot("4_zoom_max")
	dist = keep_dist
	# chess school: menu, one full lesson incl. a wrong attempt
	_show_school()
	await wait(0.6)
	_shot("6_school")
	battle_mode = "short"
	_start_lesson(Lessons.by_id("scholar"))
	var shots_taken := 0
	var guard := 0
	while not lesson.is_empty() and game_active and guard < 400:
		guard += 1
		await wait(0.25)
		if _human_turn():
			if shots_taken == 1 and lesson_step == 4:
				await wait(1.4)
				_shot("7b_arrow")
				shots_taken = 2
			if shots_taken == 0:
				await wait(1.4)
				_shot("7_lesson")
				var wrong = logic.find_uci("a2a3")
				_lesson_check(wrong)
				await wait(0.4)
				_shot("8_wrong")
				shots_taken = 1
			var m = logic.find_uci(lesson.steps[lesson_step][0])
			if _lesson_check(m):
				_execute(m)
	for i in 40:
		await wait(0.25)
		if modal_root.visible:
			break
	await wait(0.6)
	_shot("9_done")
	_show_school()
	await wait(0.5)
	_shot("9b_school_progress")
	menu_root.visible = false
	modal_root.visible = false
	battle_mode = "full"
	_start_game()
	await wait(0.5)
	selected = logic.name_sq("g1")
	targets = logic.moves_from(selected)
	_refresh_marks()
	pitch = deg_to_rad(60)
	yaw = 0.5
	await wait(1.5)
	_shot("5_select")
	# settings screen (not saved) and the 2D board
	var keep_settings := settings.duplicate()
	settings.relay = "custom"
	settings.url = "mqtt://192.168.1.20:1883"
	_show_settings()
	await wait(0.6)
	_shot("10_settings")
	menu_root.visible = false
	settings = keep_settings
	settings.view2d = true
	_apply_settings()
	await wait(0.5)
	_shot("11_2d")
	_arrow(logic.name_sq("d2"), logic.name_sq("d4"))
	await wait(0.4)
	_shot("12_2d_arrow")
	_clock_setup("5+3")
	clock.b = 15400.0
	await wait(0.4)
	_shot("13_clock")
	settings.view2d = false
	_apply_settings()
	clock.w = 187000.0
	_update_clock_labels()
	await wait(0.8)
	_shot("14_clock3d")
	var keep_cam := [pitch, yaw, dist]
	pitch = deg_to_rad(34)
	yaw = 0.45
	dist = 8.5
	_clock3d_press("w")
	await wait(1.4)
	_shot("15_clock3d_close")
	pitch = keep_cam[0]
	yaw = keep_cam[1]
	dist = keep_cam[2]
	_clock_setup("")
	_clear_arrow()
	settings.view2d = false
	_apply_settings()
	get_tree().quit()

## FIDE: a side that runs out of time only loses if the opponent could still mate at all.
func _can_mate(side: String) -> bool:
	var minors := 0
	for p in logic.board:
		if p == "" or p[0] != side:
			continue
		match p[1]:
			"P", "Q", "R":
				return true
			"B", "N":
				minors += 1
	return minors >= 2


# ================================================================= performance probe

func _pipelines() -> int:
	var n := 0
	for m in [Performance.PIPELINE_COMPILATIONS_CANVAS, Performance.PIPELINE_COMPILATIONS_MESH,
			Performance.PIPELINE_COMPILATIONS_SURFACE, Performance.PIPELINE_COMPILATIONS_DRAW, Performance.PIPELINE_COMPILATIONS_SPECIALIZATION]:
		n += int(Performance.get_monitor(m))
	return n

func _perf_frame(delta: float) -> void:
	var pipe := _pipelines()
	var vp := get_viewport().get_viewport_rid()
	perf_frames.append({"gpu": RenderingServer.viewport_get_measured_render_time_gpu(vp), "cpu": RenderingServer.viewport_get_measured_render_time_cpu(vp) + Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, "ms": delta * 1000.0, "tag": perf_tag, "eng": engine.busy, "scr": perf_screens_us,
		"pipe": pipe - perf_last_pipe, "draw": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		"prim": Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)})
	perf_last_pipe = pipe
	perf_screens_us = 0

func _perf_report(title: String) -> void:
	var f := perf_frames.slice(30)   # skip warm-up
	if f.is_empty():
		return
	var ms: Array = f.map(func(x): return x.ms)
	ms.sort()
	var sum := 0.0
	for v in ms:
		sum += v
	var spikes := f.filter(func(x): return x.ms > 40.0)
	var gsum := 0.0
	var csum := 0.0
	for x in f:
		gsum += x.gpu
		csum += x.cpu
	print("PERF %s gpu_avg=%.1fms cpu_avg=%.1fms" % [title, gsum / f.size(), csum / f.size()])
	var draws: Array = f.map(func(x): return x.draw)
	draws.sort()
	var prims: Array = f.map(func(x): return x.prim)
	prims.sort()
	print("PERF %s frames=%d avg=%.1fms (%.0f fps) p50=%.1f p95=%.1f p99=%.1f max=%.1f spikes>40ms=%d draw_p50=%d prim_p50=%d" % [
		title, f.size(), sum / f.size(), 1000.0 * f.size() / sum, ms[ms.size() / 2], ms[int(ms.size() * 0.95)], ms[int(ms.size() * 0.99)], ms[-1],
		spikes.size(), draws[draws.size() / 2], prims[prims.size() / 2]])
	for x in spikes:
		print("  SPIKE %.0fms tag=%s engine=%s screens=%dus pipelines=%d draws=%d" % [x.ms, x.tag, x.eng, x.scr, x.pipe, x.draw])
	perf_frames.clear()

func _perf_run() -> void:
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	print("PERF display refresh=%.0fHz vsync=%d window=%s" % [DisplayServer.screen_get_refresh_rate(), DisplayServer.window_get_vsync_mode(), get_window().size])
	if OS.get_environment("PERFGFX") != "":
		_apply_graphics(OS.get_environment("PERFGFX"))
	if OS.get_environment("PERFCAP") != "":
		Engine.max_fps = int(OS.get_environment("PERFCAP"))
	print("PERF gfx=%s scale=%.2f max_fps=%d" % [gfx_level, get_viewport().scaling_3d_scale, Engine.max_fps])
	await wait(1.0)
	perf_on = true
	perf_last_pipe = _pipelines()
	perf_tag = "menu"
	await wait(3.0)
	_perf_report("menu")
	mode = "ai"
	battle_mode = "full"
	_start_game()
	perf_tag = "idle"
	await wait(5.0)
	_perf_report("board-idle")
	# orbit the camera for a while
	perf_tag = "orbit"
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 5000:
		yaw += 0.02
		await get_tree().process_frame
	_perf_report("camera-orbit")
	if OS.get_environment("PERFLEVELS") != "":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		var lv: Array = OS.get_environment("PERFLEVELS").split(",")
		for L in lv:
			var parts: PackedStringArray = str(L).split(":")
			_apply_graphics(parts[0])
			if parts.size() > 1:
				get_viewport().scaling_3d_scale = float(parts[1])
			await wait(0.5)
			perf_frames.clear()
			t0 = Time.get_ticks_msec()
			while Time.get_ticks_msec() - t0 < 4000:
				yaw += 0.02
				await get_tree().process_frame
			_perf_report("level " + str(L))
		get_tree().quit()
		return

	# a game with many captures and full battles, both sides played here
	mode = "2p"
	_start_game()
	var seq := ["e2e4", "d7d5", "e4d5", "d8d5", "b1c3", "d5a5", "d2d4", "c7c6", "g1f3", "c8g4", "f1e2", "g4f3", "e2f3", "e7e5", "d4e5", "a5e5", "c1e3", "e5e3", "f2e3"]
	for u in seq:
		var m = logic.find_uci(u)
		if m == null:
			print("PERF illegal ", u)
			break
		perf_tag = "move " + u + (" BATTLE" if logic.board[m.to] != "" else "")
		await _execute(m)
		perf_tag = "after " + u
		await wait(0.6)
	_perf_report("game-with-battles")
	# second round of the same battles: are the spikes gone once shaders are compiled?
	_start_game()
	for u in seq:
		var m = logic.find_uci(u)
		if m == null:
			break
		perf_tag = "move2 " + u + (" BATTLE" if logic.board[m.to] != "" else "")
		await _execute(m)
		await wait(0.6)
	_perf_report("game-repeat")
	get_tree().quit()


## Every effect once, hidden inside the table while the menu is shown, so their shaders are
## compiled before the first battle instead of stalling the frame of the first hit.
func _prewarm_fx() -> void:
	var p := Vector3(0, -0.6, 0)
	var c := Color(0.25, 0.85, 1.0)
	Fx.beam(fx_root, p, p + Vector3(0.5, 0, 0), c, 0.4)
	Fx.bolt(fx_root, p, p + Vector3(0.5, 0, 0), c, 0.2)
	Fx.lob(fx_root, p, p + Vector3(0.5, 0, 0), c, 0.3, 0.2)
	Fx.flash(fx_root, p, c, 1.0, 1.0, 0.3)
	Fx.sparks(fx_root, p, c, 10, 1.0)
	Fx.fireball(fx_root, p, c, 0.3)
	Fx.shockwave(fx_root, Vector3(0, -0.6, 0), c, 0.5)


## Debug: one capture per attacker type, a white marker on the computed weapon tip,
## and a burst of screenshots through the attack (shots/fx_<type>_<n>.png).
func _fx_check() -> void:
	await wait(1.0)
	menu_root.visible = false
	battle_mode = "full"
	mode = "2p"
	var cases := [["P", "4k3/8/8/3p4/4P3/8/8/4K3 w - - 0 1", "e4d5"], ["B", "4k3/8/8/8/8/2p5/8/B3K3 w - - 0 1", "a1c3"],
		["R", "4k3/8/8/8/8/p7/8/R3K3 w - - 0 1", "a1a3"], ["Q", "4k3/8/8/8/3p4/8/8/3QK3 w - - 0 1", "d1d4"],
		["N", "4k3/8/8/8/8/2p5/8/1N2K3 w - - 0 1", "b1c3"], ["K", "4k3/8/8/8/8/8/3p4/4K3 w - - 0 1", "e1d2"]]
	if OS.get_environment("FXBOLT") != "":
		_start_game()
		pitch = deg_to_rad(25)
		await wait(1.0)
		Fx.bolt(fx_root, Vector3(-2, 0.8, 0), Vector3(2, 0.8, 0), Color(0.25, 0.85, 1.0), 30.0)
		Fx.bolt(fx_root, Vector3(-2, 0.8, 1.5), Vector3(2, 1.6, -1.5), Color(1, 0.33, 0.1), 30.0)
		await wait(1.5)
		_shot("fx_boltstatic")
		get_tree().quit()
		return
	for c in cases:
		if OS.get_environment("FX") != "" and not c[0] in OS.get_environment("FX"):
			continue
		_start_game()
		logic.load_fen(c[1])
		_spawn_all()
		await wait(0.6)
		var m = logic.find_uci(c[2])
		var att: Node3D = pieces[m.from]
		var mk := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.03
		sm.height = 0.06
		mk.mesh = sm
		mk.material_override = Fx.glow_mat(Color.WHITE, 8.0)
		att.muzzle.add_child(mk)
		var done := [false]
		if OS.get_environment("FXSLOW") != "":
			Engine.time_scale = float(OS.get_environment("FXSLOW"))
		var run := func():
			await _execute(m)
			done[0] = true
		run.call()
		var t0 := Time.get_ticks_msec()
		var k := 0
		var nshots := int(OS.get_environment("FXN")) if OS.get_environment("FXN") != "" else 24 if OS.get_environment("FXSLOW") != "" else 14
		var gap := 0.3 if OS.get_environment("FXSLOW") != "" else 0.1
		while not done[0] and k < nshots:
			await get_tree().create_timer(gap, true, false, true).timeout
			if cinematic and Time.get_ticks_msec() - t0 > 700 / Engine.time_scale and (OS.get_environment("FXSLOW") == "" or Time.get_ticks_msec() - t0 > 3800):
				_shot("fx_%s_%02d" % [c[0], k])
				k += 1
		while not done[0]:
			await wait(0.2)
		print("FXCHECK %s shots=%d tip=%s" % [c[0], k, Piece._tips.get(c[0])])
	get_tree().quit()


# ================================================================= 3D chess clock

func _build_clock3d() -> void:
	clock_pivot = Node3D.new()      # turns with the player's side of the board
	add_child(clock_pivot)
	clock3d = load("res://assets/models/clock.glb").instantiate()
	clock_pivot.add_child(clock3d)
	clock3d.scale = Vector3.ONE * 0.68
	# on the table behind the board, facing the player (the side panel covers the right side)
	clock3d.position = Vector3(-1.7, -0.184, -5.45)
	clock3d.rotation_degrees.y = 0.0
	for mi in clock3d.find_children("*", "MeshInstance3D", true, false):
		(mi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var front: Node3D = clock3d.find_child("FrontAssembly", true, false)
	for c in ["w", "b"]:
		var up := "W" if c == "w" else "B"
		var anchor: Node3D = clock3d.find_child("Display" + up, true, false)
		var l := Label3D.new()
		l.font = UI.font("mono")
		l.font_size = 160
		l.outline_size = 0
		l.pixel_size = 0.0021
		l.modulate = Piece.TEAM[c].glow * 2.2
		l.shaded = false
		l.double_sided = false
		l.render_priority = 2
		l.text = "-:--"
		front.add_child(l)
		l.position = anchor.position + Vector3(0, 0.0, 0.012)
		clock_disp[c] = l
		var b: Node3D = clock3d.find_child("Button" + up, true, false)
		var cap: Node3D = clock3d.find_child("ButtonCap" + up, true, false)
		clock_btn[c] = [b, cap, b.position.y, cap.position.y if cap else 0.0]
		var led: MeshInstance3D = clock3d.find_child("Led" + up, true, false)
		if led:
			var m := (led.mesh.surface_get_material(0) as StandardMaterial3D).duplicate() as StandardMaterial3D
			led.set_surface_override_material(0, m)
			clock_led[c] = m
	clock_pivot.visible = false

func _update_clock3d() -> void:
	if clock_pivot == null:
		return
	clock_pivot.visible = clock_on and not settings.view2d
	if not clock_pivot.visible:
		return
	for c in ["w", "b"]:
		var ms: float = clock[c]
		var secs := int(ceil(ms / 1000.0))
		var txt := "%d:%02d" % [secs / 60, secs % 60] if ms >= 10000.0 else "%.1f" % (ms / 1000.0)
		var l: Label3D = clock_disp[c]
		if l.text != txt:
			l.text = txt
		var running: bool = game_active and logic.turn == c
		var col: Color = Color(1.0, 0.2, 0.12) if ms < 20000.0 else Piece.TEAM[c].glow
		l.modulate = col * (2.6 if running else 0.9)
		if clock_led.has(c):
			var m: StandardMaterial3D = clock_led[c]
			m.emission_energy_multiplier = 4.0 if running else 0.15

## The side that just moved presses its button.
func _clock3d_press(c: String) -> void:
	if not clock_on or not clock_btn.has(c):
		return
	var e: Array = clock_btn[c]
	for i in 2:
		var n: Node3D = e[i]
		if n == null:
			continue
		var y0: float = e[2 + i]
		var tw := n.create_tween()
		tw.tween_property(n, "position:y", y0 - 0.06, 0.06)
		tw.tween_property(n, "position:y", y0, 0.18).set_trans(Tween.TRANS_SINE)
	Sfx.play("click", 1.4)

## Keeps the clock on the player's side of the table (turns with the board in 2-player mode).
func _clock3d_side(target_yaw: float, dur := 0.0) -> void:
	if clock_pivot == null:
		return
	if dur <= 0.0:
		clock_pivot.rotation.y = target_yaw
		return
	var tw := clock_pivot.create_tween()
	tw.tween_property(clock3d, "scale", Vector3.ONE * 0.01, dur * 0.4)
	tw.tween_callback(func(): clock_pivot.rotation.y = target_yaw)
	tw.tween_property(clock3d, "scale", Vector3.ONE * 0.68, dur * 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# ================================================================= update check

func _app_version() -> String:
	if OS.get_environment("UPDATE_TEST_VERSION") != "":   # test hook: pretend to be an old build
		return OS.get_environment("UPDATE_TEST_VERSION")
	return str(ProjectSettings.get_setting("application/config/version", "0"))

## "1.10" > "1.9": compares the numbers part by part.
static func _version_newer(a: String, b: String) -> bool:
	var pa := a.trim_prefix("v").split(".")
	var pb := b.trim_prefix("v").split(".")
	for i in maxi(pa.size(), pb.size()):
		var x := int(pa[i]) if i < pa.size() else 0
		var y := int(pb[i]) if i < pb.size() else 0
		if x != y:
			return x > y
	return false

## Only the public release list is read; nothing about the player is sent.
func _check_update() -> void:
	var http := HTTPRequest.new()
	http.timeout = 10.0
	add_child(http)
	http.request_completed.connect(func(result: int, code: int, _h: PackedStringArray, body: PackedByteArray):
		http.queue_free()
		if result != HTTPRequest.RESULT_SUCCESS or code != 200:
			print("UPDATE: keine Antwort von GitHub (%d/%d)" % [result, code])
			return
		var data: Variant = JSON.parse_string(body.get_string_from_utf8())
		if not data is Dictionary:
			return
		var tag := str(data.get("tag_name", ""))
		print("UPDATE: installiert %s, neuestes Release %s" % [_app_version(), tag])
		if tag != "" and _version_newer(tag, _app_version()):
			update_ver = tag.trim_prefix("v")
			update_url = str(data.get("html_url", RELEASES_PAGE))
			_fill_update_slot()
			if OS.get_environment("UPDATE_SHOT") != "":
				await get_tree().create_timer(0.6).timeout
				DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://shots"))
				get_viewport().get_texture().get_image().save_png("res://shots/update.png")
				get_tree().quit())
	var err := http.request(RELEASES_API, ["User-Agent: DEFCON-Gambit", "Accept: application/vnd.github+json"])
	if err != OK:
		http.queue_free()

func _fill_update_slot() -> void:
	if update_ver == "" or not is_instance_valid(update_slot) or update_slot.get_child_count() > 0:
		return
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UI.sb(Color(0.05, 0.12, 0.10, 0.92), UI.GREEN, 2, 4, 12.0))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(UI.label("UPDATE VERFÜGBAR · VERSION %s" % update_ver, 19, UI.glow(UI.GREEN, 1.3), "mono"))
	v.add_child(UI.label("Du spielst Version %s. Die neue Version liegt auf GitHub bereit." % _app_version(), 15, UI.MUTED))
	h.add_child(v)
	var b := UI.button("HERUNTERLADEN", func(): OS.shell_open(update_url), true)
	b.custom_minimum_size = Vector2(200, 48)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(b)
	panel.add_child(h)
	update_slot.add_child(panel)
