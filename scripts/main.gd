extends Node3D
## DEFCON GAMBIT – a war-room chess game against HELIOS (Stockfish) with animated battles.

const UI = preload("res://scripts/ui_kit.gd")
const Logic = preload("res://scripts/chess_logic.gd")
const Engine3 = preload("res://scripts/engine.gd")
const Piece = preload("res://scripts/piece.gd")
const Fx = preload("res://scripts/fx.gd")
const Lessons = preload("res://scripts/lessons.gd")
const Net = preload("res://scripts/net.gd")
const Meta = preload("res://scripts/meta.gd")
const Analysis = preload("res://scripts/analysis.gd")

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
var settings := {"rotate": true, "view2d": false, "relay": "public", "url": "", "user": "", "pass": "", "clock": "", "gfx": "auto", "auto_lvl": "hoch", "auto_cap": 0, "name": "", "style": "std", "film": true}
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
var profile := {}          ## player profile (statistics, achievements, puzzles, campaign)
var campaign := {}         ## mission being played ({} = free game)
var pending_resume := {}   ## saved game to restore in the next _start_game
var game_result := ""      ## "1-0", "0-1", "1/2-1/2" once the game is over
var _recorded_game := -1   ## game_id whose result went into the profile
var toast_box: VBoxContainer
var analyzer: Node          ## second Stockfish for the post-game analysis
var ana_game := {}          ## game being analysed: start_fen, moves, san, player_color, mode, result
var ana_res := {}           ## evals / best moves of the last analysis
var review_card: PanelContainer
const EMOTES := [["gut", "GUTER ZUG"], ["wow", "WOW!"], ["ups", "UPS …"], ["eile", "BEEIL DICH"], ["gg", "GG"]]
var emote_bar: HBoxContainer
var emote_seq := 0
var opp_emote_seen := -1
var lobby_box: VBoxContainer
var room_node: Node3D
var board_node: Node3D
var _vec_mats := {}         ## cached materials of the VEKTOR 1983 style
var post_mat: ShaderMaterial   ## screen look: colour, vignette; grain/scanlines only in battles
var _film := 0.0               ## 0 = calm (thinking), 1 = battle look
var _rim_mats := {}
var _push_tw: Tween
var scorches := []             ## [decal, ply]
var cam_attr: CameraAttributesPractical
var room_probe: ReflectionProbe
var aberr_rect: ColorRect
var review_text: RichTextLabel

# ---- update check: asks GitHub for the newest release once per start
const RELEASES_API := "https://api.github.com/repos/Currywurst/defcon-gambit/releases/latest"
const RELEASES_PAGE := "https://github.com/Currywurst/defcon-gambit/releases/latest"
var update_ver := ""             ## newer version found on GitHub ("" = none / not checked)
var update_url := RELEASES_PAGE
var update_slot: VBoxContainer   ## place for the notice in the main menu
var update_assets := {}          ## asset file name -> download URL of the newest release
var _upd_http: HTTPRequest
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
		var em = st.get("emote", null)
		if typeof(em) == TYPE_DICTIONARY and int(em.get("n", -1)) > opp_emote_seen:
			opp_emote_seen = int(em.n)
			_show_emote(str(em.get("e", "")), false)
		net_pending = st
		_net_try_apply())
	net.lobby_update.connect(_fill_lobby)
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
	profile = Meta.load_profile()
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
	elif "--lobbyshot" in uargs:
		shot_mode = true
		_show_lobby()
		await wait(9.0)
		_shot("f12_lobby")
		net.stop()
		await wait(0.3)
		get_tree().quit()
	elif "--featuretest" in uargs:
		shot_mode = true
		_feature_test.call_deferred()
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
	# colour grading: cool teal shadows, slightly warm highlights, a touch more contrast
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.07
	env.adjustment_saturation = 1.06
	var grad := Gradient.new()
	grad.set_color(0, Color(0.0, 0.018, 0.035))
	grad.set_color(1, Color(1.0, 0.975, 0.93))
	grad.add_point(0.5, Color(0.49, 0.505, 0.52))
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	gt.width = 256
	env.adjustment_color_correction = gt
	we.environment = env
	# a static reflection of the room for the glossy board (rendered once)
	var probe := ReflectionProbe.new()
	probe.update_mode = ReflectionProbe.UPDATE_ONCE
	probe.size = Vector3(30, 12, 30)
	probe.position = Vector3(0, 2.5, 0)
	probe.box_projection = true
	probe.intensity = 0.55
	probe.name = "RoomProbe"
	probe.visible = false        # only on HOCH (costs ~4 ms in Retina fullscreen on an M1)
	add_child(probe)
	room_probe = probe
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
	room_node = room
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
	board_node = board
	for mi in board.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		var bm: Mesh = (mi as MeshInstance3D).mesh
		for si in bm.get_surface_count():
			var sm := bm.surface_get_material(si) as BaseMaterial3D
			if sm and sm.resource_name == "LightSquare":
				var lm := sm.duplicate() as BaseMaterial3D
				lm.albedo_color = lm.albedo_color * Color(0.74, 0.76, 0.79)
				lm.roughness = 0.2
				lm.metallic = 0.08
				lm.metallic_specular = 0.6
				(mi as MeshInstance3D).set_surface_override_material(si, lm)
			elif sm and sm.resource_name == "DarkSquare":
				var dm := sm.duplicate() as BaseMaterial3D
				dm.albedo_color = dm.albedo_color * Color(0.8, 0.85, 0.9)
				dm.roughness = 0.11
				dm.metallic = 0.35
				dm.metallic_specular = 0.7
				(mi as MeshInstance3D).set_surface_override_material(si, dm)
	_build_clock3d()
	_build_grid_lines()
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
	_dress_piece(p)
	if settings.style == "vector":
		_vector_piece(p)
	p.position = sq_pos(sq)
	pieces[sq] = p
	return p

func _spawn_all() -> void:
	for sc in scorches:
		if is_instance_valid(sc[0]):
			sc[0].queue_free()
	scorches.clear()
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
	if post_mat:
		var target := 1.0 if cinematic and bool(settings.film) else 0.0
		_film = move_toward(_film, target, delta / maxf(Engine.time_scale, 0.01) * 1.6)
		post_mat.set_shader_parameter("film", _film)
		post_mat.set_shader_parameter("calm", 1.0 if bool(settings.film) else 0.0)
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
	_dof(pos.distance_to(look))
	for pnl in [side_panel, lesson_card]:
		if pnl:
			create_tween().tween_property(pnl, "modulate:a", 0.08, 0.35)
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(self, "cam_pos", pos, dur)
	tw.tween_property(self, "cam_look", look, dur)
	await tw.finished

func cine_back(dur: float) -> void:
	if _push_tw and _push_tw.is_valid():
		_push_tw.kill()
	_dof(0.0)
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
	engine.set_elo(_opp_elo())
	for c in fx_root.get_children():
		c.queue_free()
	var start_fen := ""
	if not campaign.is_empty():
		start_fen = str(campaign.get("fen", ""))
		if campaign.has("puzzle_kind"):
			start_fen = str(Meta.campaign_puzzle(campaign.puzzle_kind).get("fen", ""))
	if not pending_resume.is_empty():
		start_fen = str(pending_resume.get("start_fen", ""))
	if start_fen != "":
		logic.load_fen(start_fen)
	else:
		logic.reset()
	if not pending_resume.is_empty():
		for u in str(pending_resume.get("moves", "")).split(" ", false):
			var rm = logic.find_uci(u)
			if rm == null:
				break
			logic.play(rm)
	game_result = ""
	Meta.clear_game()
	eval_hist.clear()
	_clear_arrow()
	lesson = {}
	if lesson_card:
		lesson_card.visible = false
	_spawn_all()
	player_color = side_pref if side_pref != "r" else ["w", "b"].pick_random()
	if not campaign.is_empty():
		var cs := str(campaign.side)
		player_color = start_fen.split(" ")[1] if cs == "" else (["w", "b"].pick_random() if cs == "r" else cs)
	if mode == "2p":
		player_color = "w"
	if not pending_resume.is_empty():
		player_color = str(pending_resume.get("player_color", player_color))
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
	_clock_setup(net.tc if mode == "online" else (str(campaign.tc) if not campaign.is_empty() else str(settings.clock)))
	if not pending_resume.is_empty() and clock_on:
		clock = {"w": float(pending_resume.get("clock_w", clock.w)), "b": float(pending_resume.get("clock_b", clock.b))}
	pending_resume = {}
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
	_say(str(campaign.brief) if not campaign.is_empty() else L_START.pick_random())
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
	var castle_rook: Node3D = null
	if m.has("castle"):
		# castling: king and rook move at the same time and cross each other with a flash
		var rf: int = {"K": 7, "Q": 0, "k": 63, "q": 56}[m.castle]
		var rt: int = {"K": 5, "Q": 3, "k": 61, "q": 59}[m.castle]
		castle_rook = pieces[rf]
		pieces.erase(rf)
		pieces[rt] = castle_rook
		_castle_rook(castle_rook, sq_pos(rt), Piece.TEAM[mover[0]].glow, sq_pos((m.from + m.to) / 2))
	await att.walk_to(sq_pos(m.to))
	att.home_facing()
	Sfx.play("move")
	pieces[m.to] = att
	if castle_rook != null:
		while castle_rook.has_meta("castling"):
			await get_tree().process_frame
	if did_cine:
		await cine_back(0.6)
	if gid != game_id:
		return
	var san: String = logic.play(m)
	if mode != "online" or mover[0] == player_color:
		if m.has("promo") and m.promo == "Q" and (mode == "2p" or mover[0] == player_color):
			_unlock("promote")
		if m.get("ep", false) and (mode == "2p" or mover[0] == player_color):
			_unlock("en_passant")
	if m.has("promo") and not settings.view2d and att.anim and att.anim.has_animation("Promote"):
		att.idle = false
		att.play("Promote", 0.1)   # GPT animation: crouch, leap, spin
		Sfx.play("orb", 0.8)
		await wait(1.35)
		if gid != game_id:
			return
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

func _castle_rook(rook: Node3D, to: Vector3, c: Color, cross: Vector3) -> void:
	rook.set_meta("castling", true)
	Sfx.play("servo")
	var t := create_tween()
	t.tween_interval(0.25)
	t.tween_callback(func():
		Fx.flash(fx_root, cross + Vector3.UP * 0.5, c, 4.0, 2.0, 0.4)
		Fx.sparks(fx_root, cross + Vector3.UP * 0.4, c, 30, 1.5))
	await rook.walk_to(to, 3.2)
	rook.home_facing()
	rook.remove_meta("castling")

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
	_age_scorches()
	_refresh_marks()
	_update_hud()
	if lesson.is_empty() and mode != "online" and game_active and logic.status() == "":
		Meta.save_game({"mode": mode, "player_color": player_color, "elo": elo, "start_fen": logic.start_fen,
			"moves": " ".join(PackedStringArray(logic.uci_moves)), "clock_w": clock.w, "clock_b": clock.b,
			"tc": str(campaign.tc) if not campaign.is_empty() else str(settings.clock), "campaign": str(campaign.get("id", "")),
			"plies": logic.uci_moves.size()})
	if _campaign_tick():
		return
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
	return int(450 + (mini(_opp_elo(), 3190) - 1320) / 1870.0 * 1700.0)

func _opp_elo() -> int:
	return int(campaign.elo) if not campaign.is_empty() else elo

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
		game_result = "1-0" if winner == "w" else "0-1"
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
		game_result = "1/2-1/2"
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
	king.idle = false
	for i in 3:
		Fx.beam(fx_root, kp + Vector3(randf_range(-0.4, 0.4), 8, randf_range(-0.4, 0.4)), kp + Vector3.UP * 0.6, c, 0.35)
		Sfx.play("beam")
		if i == 1:
			king.play("Checkmated", 0.1)   # GPT animation: staggers, kneels, drops the sword, collapses
		await wait(0.25)
	Sfx.play("boom", 0.8)
	Fx.flash(fx_root, kp + Vector3.UP * 0.6, c, 6.0, 3.0)
	Fx.sparks(fx_root, kp + Vector3.UP * 0.6, c, 60, 2.5)
	Fx.shockwave(fx_root, kp, c, 1.6)
	shake_amt = maxf(shake_amt, 0.08)
	await wait(0.95)          # the sword hits the base
	Sfx.play("thud", 0.8)
	Fx.sparks(fx_root, kp + Vector3.UP * 0.1, c, 25, 1.2)
	await wait(1.4)           # he sinks down and stays there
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
	var blob := vic.get_node_or_null("ContactShadow")
	if blob:
		blob.visible = false
	_scorch(vic.position, c)
	if cinematic and bool(settings.film):
		if aberr_rect:
			var amat := aberr_rect.material as ShaderMaterial
			aberr_rect.visible = true
			var ab := create_tween().set_ignore_time_scale(true)
			ab.tween_method(func(v: float): amat.set_shader_parameter("aberr", v), 1.0, 0.0, 0.55)
			ab.tween_callback(func(): aberr_rect.visible = false)
		if is_equal_approx(Engine.time_scale, 1.0):
			Engine.time_scale = 0.3
			get_tree().create_timer(0.38, true, false, true).timeout.connect(func():
				if is_equal_approx(Engine.time_scale, 0.3):
					Engine.time_scale = 1.0)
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
		# slow dolly towards the action while the fight runs
		_push_tw = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_push_tw.tween_property(self, "cam_pos", cam_pos.lerp(cam_look, 0.18), 3.0)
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
	if emote_bar == null:
		emote_bar = HBoxContainer.new()
		emote_bar.add_theme_constant_override("separation", 6)
		emote_bar.anchor_left = 0.0
		emote_bar.anchor_top = 1.0
		emote_bar.anchor_bottom = 1.0
		emote_bar.offset_left = 24
		emote_bar.offset_top = -150
		emote_bar.offset_bottom = -114
		hud.add_child(emote_bar)
		for e in EMOTES:
			var b := UI.button(e[1], func(): _send_emote(e[0]))
			b.custom_minimum_size = Vector2(0, 34)
			b.add_theme_font_size_override("font_size", 14)
			emote_bar.add_child(b)
	emote_bar.visible = mode == "online" and net.opponent_online() and not menu_root.visible
	# status line
	var st := ""
	var sc := UI.TEXT
	if not game_active:
		st = ("RÄTSEL GELÖST" if lesson.get("cat", "") == "puzzle" else "LEKTION GESCHAFFT") if not lesson.is_empty() else ("SIMULATION BEENDET" if not logic.history.is_empty() else "")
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
	_build_post()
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
	menu_box.custom_minimum_size.x = 860
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var start := UI.button("NEUE PARTIE", func():
		campaign = {}
		_start_game(), true)
	start.custom_minimum_size = Vector2(0, 54)
	start.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	start.add_theme_font_size_override("font_size", 18)
	row.add_child(start)
	var saved := Meta.load_game()
	if game_active:
		var cont := UI.button("WEITERSPIELEN", func():
			menu_root.visible = false
			engine.set_elo(_opp_elo()))
		cont.custom_minimum_size = Vector2(0, 54)
		cont.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(cont)
	elif not saved.is_empty():
		var cont := UI.button("FORTSETZEN · ZUG %d" % (int(saved.get("plies", 0)) / 2 + 1), _resume_game)
		cont.custom_minimum_size = Vector2(0, 54)
		cont.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(cont)
	for spec in [["KAMPAGNE", _show_campaign], ["RÄTSEL DES TAGES", _show_puzzles]]:
		var bt := UI.button(spec[0], spec[1])
		bt.custom_minimum_size = Vector2(0, 54)
		bt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(bt)
	menu_box.add_child(row)
	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 10)
	var specs := [["SCHACHSCHULE", _show_school], ["ONLINE", _show_online], ["PROFIL", _show_profile], ["EINSTELLUNGEN", _show_settings]]
	if game_active and not logic.san_moves.is_empty():
		specs.append(["PGN", _save_pgn])
	specs.append(["BEENDEN", func(): get_tree().quit()])
	for spec in specs:
		var bt := UI.button(spec[0], spec[1])
		bt.custom_minimum_size = Vector2(0, 48)
		bt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row2.add_child(bt)
	menu_box.add_child(row2)
	menu_box.add_child(UI.label("ESC Menü · V 2D/3D · F11 Vollbild · M Effekte an/aus", 15, UI.MUTED, "mono"))
	menu_root.visible = true
	_update_hud()

# ================================================================= settings

func _load_settings() -> void:
	var cf := ConfigFile.new()
	if cf.load(SETTINGS_FILE) == OK:
		for k in settings:
			settings[k] = cf.get_value("settings", k, settings[k])
	if OS.get_environment("STYLE") != "":   # test hook for screenshots
		settings.style = OS.get_environment("STYLE")
	_apply_settings()

func _save_settings() -> void:
	var cf := ConfigFile.new()
	for k in settings:
		cf.set_value("settings", k, settings[k])
	cf.save(SETTINGS_FILE)
	_apply_settings()

func _apply_settings() -> void:
	_apply_style()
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
	if room_probe:
		room_probe.visible = level == "hoch"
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
	menu_box.add_child(_opt_row("FILMLOOK", [["AN (NUR IN KÄMPFEN)", "an"], ["AUS", "aus"]], "an" if bool(settings.film) else "aus", func(x):
		settings.film = x == "an"
		_save_settings()))
	menu_box.add_child(_opt_row("STIL", [["STANDARD", "std"], ["VEKTOR 1983", "vector"]], str(settings.style), func(x):
		settings.style = x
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
	if str(settings.name) == "":
		settings.name = "OPERATOR-" + Net._rand_str(4)
		_save_settings()
	var nrow := HBoxContainer.new()
	nrow.add_theme_constant_override("separation", 8)
	var nl := UI.label("DEIN NAME", 16, UI.MUTED, "mono")
	nl.custom_minimum_size.x = 140
	nrow.add_child(nl)
	var ne := LineEdit.new()
	ne.text = str(settings.name)
	ne.max_length = 20
	ne.custom_minimum_size = Vector2(0, 42)
	ne.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ne.text_changed.connect(func(t):
		settings.name = t.strip_edges()
		_save_settings())
	nrow.add_child(ne)
	var lob := UI.button("ÖFFENTLICHE SPIELE (LOBBY)", _show_lobby, true)
	lob.custom_minimum_size = Vector2(300, 42)
	nrow.add_child(lob)
	menu_box.add_child(nrow)
	menu_box.add_child(UI.header("SPIEL ERSTELLEN", UI.GOLD))
	var pick := ["w"]
	var public := [true]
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
	var pub := CheckBox.new()
	pub.text = "IN LOBBY ZEIGEN"
	pub.button_pressed = true
	pub.add_theme_font_size_override("font_size", 15)
	pub.toggled.connect(func(on): public[0] = on)
	crow.add_child(pub)
	var create := UI.button("SPIEL ERÖFFNEN", func():
		var c: String = pick[0] if pick[0] != "r" else ["w", "b"].pick_random()
		net.host(c, 0, str(settings.clock), public[0], str(settings.name))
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
	Meta.clear_game()
	if game_result == "":
		if "WEISS GEWINNT" in title:
			game_result = "1-0"
		elif "SCHWARZ GEWINNT" in title:
			game_result = "0-1"
		elif col == UI.GREEN or col == UI.RED:
			var me_w := player_color == "w"
			game_result = "1-0" if (col == UI.GREEN) == me_w else "0-1"
		else:
			game_result = "1/2-1/2"
	if _recorded_game != game_id:
		_recorded_game = game_id
		var extra := _record_result()
		if extra != "":
			text += "\n\n" + extra
		if not campaign.is_empty():
			var ok := _campaign_success()
			title = "MISSION ERFÜLLT" if ok else "MISSION GESCHEITERT"
			col = UI.GREEN if ok else UI.RED
			text = "[b]%s[/b]\n\n[color=#ffd27a]HELIOS:[/color] %s" % [str(campaign.title).to_upper(), campaign.win if ok else campaign.lose]
			if ok:
				_campaign_complete()
	end_info = {"title": title, "text": text, "col": col}
	var tools := [["ANALYSE", _show_analysis], ["PGN SPEICHERN", func():
		_save_pgn()
		_end_modal(end_info.title, end_info.text, end_info.col)]]
	if not campaign.is_empty():
		var idx := _campaign_index(str(campaign.id))
		var btns := []
		if _campaign_success() and idx + 1 < Meta.CAMPAIGN.size():
			btns.append(["NÄCHSTE MISSION", func(): _campaign_brief(idx + 1)])
		else:
			btns.append(["MISSION WIEDERHOLEN", func(): _campaign_brief(idx)])
		_modal(title, text, col, btns + tools + [["KAMPAGNE", _show_campaign]])
		return
	if mode != "online":
		_modal(title, text, col, [["NEUE PARTIE", _start_game]] + tools + [["MENÜ", _show_menu]])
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
	buttons.append(["ANALYSE", func():
		_online_leave()
		_show_analysis()])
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
	game_result = "1/2-1/2" if not can_mate else ("1-0" if winner == "w" else "0-1")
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
	for b in [["ZEIGEN", _lesson_show], ["NEU STARTEN", func(): _start_lesson(lesson)], ["ZURÜCK", func():
			if lesson.get("cat", "") == "puzzle":
				_show_puzzles()
			else:
				_show_school()]]:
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
	if lessons_done.size() >= Lessons.LESSONS.size():
		_unlock("school_all")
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
	_say("Ein Rätsel. Ich kenne die Lösung. Sie noch nicht." if l.get("cat", "") == "puzzle" else "Unterricht. Ich bin geduldig – meistens.")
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
	if id == "puzzle":
		return "RÄTSEL"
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
	if lesson.get("cat", "") == "puzzle" and lesson_step == lesson.steps.size() - 1:
		# any mate on the last move solves a mate puzzle
		logic.play(m)
		var mate: bool = logic.status() == "mate"
		logic.undo()
		if mate:
			return true
	if lesson.get("cat", "") == "puzzle":
		lesson_fails += 1
		Sfx.play("check")
		var tip2 := "Nicht der beste Zug. Schau noch einmal genau hin – welche Figur kann zuschlagen?"
		if lesson_fails >= 3:
			tip2 += " Ich markiere die Felder."
			_lesson_show()
		_lesson_set("[color=#ff6b5b]✗ %s[/color]\n\n[color=#ffd27a][b]AUFGABE:[/b][/color] %s" % [tip2, _lt(lesson.steps[lesson_step])])
		return false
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
	if l.get("cat", "") == "puzzle":
		_puzzle_done(l)
		return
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
	engine.set_elo(_opp_elo())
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
			for a in data.get("assets", []):
				if a is Dictionary:
					update_assets[str(a.get("name", ""))] = str(a.get("browser_download_url", ""))
			if OS.get_environment("UPDATE_AUTO") != "" and _can_self_update():
				_self_update.call_deferred()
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
	if _can_self_update():
		var b := UI.button("JETZT AKTUALISIEREN", _self_update, true)
		b.custom_minimum_size = Vector2(240, 48)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(b)
	var b2 := UI.button("RELEASE-SEITE" if _can_self_update() else "HERUNTERLADEN", func(): OS.shell_open(update_url), not _can_self_update())
	b2.custom_minimum_size = Vector2(190, 48)
	b2.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(b2)
	panel.add_child(h)
	update_slot.add_child(panel)


# ================================================================= saved game, PGN, toasts

func _resume_game() -> void:
	var d := Meta.load_game()
	if d.is_empty():
		return
	mode = str(d.get("mode", "ai"))
	elo = int(d.get("elo", elo))
	campaign = {}
	var cid := str(d.get("campaign", ""))
	if cid != "":
		campaign = Meta.CAMPAIGN[_campaign_index(cid)]
	pending_resume = d
	_start_game()
	_say("Die Partie ist wiederhergestellt. Ich habe nichts vergessen.")

func _pgn_text() -> String:
	var white := "Spieler"
	var black := "HELIOS (Elo %d)" % _opp_elo() if _opp_elo() < 3190 else "HELIOS (volle Stärke)"
	if mode == "2p":
		white = "Weiß"
		black = "Schwarz"
	elif mode == "online":
		white = "Ich"
		black = "Online-Gegner"
	if mode != "2p" and player_color == "b":
		var t := white
		white = black
		black = t
	var res := game_result if game_result != "" else "*"
	var ev := "DEFCON GAMBIT · Kampagne: %s" % campaign.title if not campaign.is_empty() else "DEFCON GAMBIT"
	return Meta.pgn(logic.san_moves, white, black, res, logic.start_fen, ev)

func _save_pgn() -> void:
	if logic.san_moves.is_empty():
		_toast("Noch keine Züge – nichts zu speichern.", UI.MUTED)
		return
	var text := _pgn_text()
	DisplayServer.clipboard_set(text)
	var path := Meta.write_pgn(text)
	if path == "":
		_toast("PGN in die Zwischenablage kopiert (Datei konnte nicht geschrieben werden).", UI.AMBER)
		return
	_toast("PGN gespeichert: Dokumente/DEFCON Gambit/%s – auch in der Zwischenablage." % path.get_file(), UI.GREEN)
	if not shot_mode:
		OS.shell_show_in_file_manager(path)

func _toast(text: String, col: Color = UI.TEAL) -> void:
	if toast_box == null:
		toast_box = VBoxContainer.new()
		toast_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
		toast_box.position = Vector2(-330, 14)
		toast_box.custom_minimum_size = Vector2(660, 0)
		toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		toast_box.add_theme_constant_override("separation", 6)
		hud.add_child(toast_box)
	hud.move_child(toast_box, -1)
	var pc := PanelContainer.new()
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pc.add_theme_stylebox_override("panel", UI.sb(Color(0.03, 0.06, 0.1, 0.94), col, 2, 4, 12.0))
	var l := UI.label(text, 18, UI.TEXT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pc.add_child(l)
	toast_box.add_child(pc)
	pc.modulate.a = 0.0
	var tw := pc.create_tween()
	tw.tween_property(pc, "modulate:a", 1.0, 0.25)
	tw.tween_interval(4.5)
	tw.tween_property(pc, "modulate:a", 0.0, 0.6)
	tw.tween_callback(pc.queue_free)

# ================================================================= profile & achievements

func _unlock(id: String) -> void:
	if shot_mode or profile.is_empty() or profile.ach.has(id):
		return
	for a in Meta.ACHIEVEMENTS:
		if a[0] == id:
			profile.ach[id] = Meta.today()
			Meta.save_profile(profile)
			Sfx.play("spawn", 1.4)
			_toast("ERFOLG FREIGESCHALTET · %s\n%s" % [a[1], a[2]], UI.GOLD)
			return

## Books the finished game into the profile; returns an extra line for the end window.
func _record_result() -> String:
	if shot_mode or profile.is_empty() or logic.san_moves.is_empty():
		return ""
	var score := 0.5
	if game_result == "1-0":
		score = 1.0 if player_color == "w" else 0.0
	elif game_result == "0-1":
		score = 1.0 if player_color == "b" else 0.0
	var extra := ""
	if mode == "2p":
		profile.two_player = int(profile.two_player) + 1
	elif mode == "online":
		var key := "w" if score == 1.0 else ("l" if score == 0.0 else "d")
		profile.online[key] = int(profile.online.get(key, 0)) + 1
		if score == 1.0:
			_unlock("online_win")
	else:
		profile.games = int(profile.games) + 1
		var key2 := "wins" if score == 1.0 else ("losses" if score == 0.0 else "draws")
		profile[key2] = int(profile[key2]) + 1
		var b := Meta.elo_bucket(_opp_elo())
		var row: Dictionary = profile.by_elo.get(b, {"w": 0, "d": 0, "l": 0})
		var k3 := "w" if score == 1.0 else ("l" if score == 0.0 else "d")
		row[k3] = int(row[k3]) + 1
		profile.by_elo[b] = row
		if logic.start_fen == "":
			var before := int(profile.elo)
			profile.elo = Meta.elo_update(before, _opp_elo(), score, int(profile.rated))
			profile.rated = int(profile.rated) + 1
			var diff := int(profile.elo) - before
			extra = "[color=#93a3b5]Deine geschätzte Elo: %d (%s%d)[/color]" % [profile.elo, "+" if diff >= 0 else "", diff]
		if score == 1.0:
			_unlock("first_win")
			if _opp_elo() >= 1800:
				_unlock("beat_1800")
			if _opp_elo() >= 2200:
				_unlock("beat_2200")
			if _opp_elo() >= 3190 and campaign.is_empty():
				_unlock("beat_max")
			if (logic.san_moves.size() + 1) / 2 <= 25:
				_unlock("quick_win")
			if clock_on:
				_unlock("clock_win")
	if score == 1.0 or (mode == "2p" and game_result != "1/2-1/2"):
		var last: String = logic.san_moves[-1] if not logic.san_moves.is_empty() else ""
		if last.ends_with("#") and last.length() > 0 and last[0] in "abcdefgh":
			_unlock("pawn_mate")
	Meta.save_profile(profile)
	return extra

func _show_profile() -> void:
	_clear_menu(900)
	_menu_title("PROFIL", UI.TEAL)
	var p := profile
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(0, 520)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 8)
	sc.add_child(v)
	menu_box.add_child(sc)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 30)
	for kv in [["GESCHÄTZTE ELO", str(p.elo) + ("" if int(p.rated) >= 5 else " ?")], ["PARTIEN GEGEN HELIOS", str(p.games)],
			["SIEG · REMIS · NIEDERLAGE", "%d · %d · %d" % [p.wins, p.draws, p.losses]], ["RÄTSEL GELÖST", str(p.puzzles)]]:
		var box := VBoxContainer.new()
		box.add_child(UI.label(kv[0], 13, UI.MUTED, "mono"))
		box.add_child(UI.label(kv[1], 30, UI.glow(UI.GOLD, 1.2), "title"))
		head.add_child(box)
	v.add_child(head)
	v.add_child(UI.label("Die Elo wird nur aus Partien von der Grundstellung geschätzt (ab 5 Partien belastbar).", 14, UI.MUTED))
	v.add_child(UI.header("GEGEN HELIOS NACH STÄRKE", UI.ORANGE))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 40)
	for t in ["HELIOS", "SIEGE", "REMIS", "NIEDERLAGEN"]:
		grid.add_child(UI.label(t, 14, UI.MUTED, "mono"))
	for b in ["1320+", "1500+", "1800+", "2200+", "2700+", "MAX"]:
		var r: Dictionary = p.by_elo.get(b, {"w": 0, "d": 0, "l": 0})
		grid.add_child(UI.label("Elo " + b if b != "MAX" else "volle Stärke", 16, UI.TEXT, "mono"))
		for k in ["w", "d", "l"]:
			grid.add_child(UI.label(str(r[k]), 16, UI.GREEN if k == "w" and int(r[k]) > 0 else UI.TEXT, "mono"))
	v.add_child(grid)
	var on: Dictionary = p.online
	v.add_child(UI.label("Online: %d Siege · %d Remis · %d Niederlagen   ·   Zwei Spieler: %d Partien   ·   Rätsel-Serie: %d Tage (Rekord %d)   ·   Kampagne: %d / %d Missionen" % [
		on.get("w", 0), on.get("d", 0), on.get("l", 0), p.two_player, p.streak, p.best_streak, p.campaign, Meta.CAMPAIGN.size()], 15, UI.MUTED))
	v.add_child(UI.header("ERFOLGE · %d / %d" % [p.ach.size(), Meta.ACHIEVEMENTS.size()], UI.GOLD))
	var ag := GridContainer.new()
	ag.columns = 2
	ag.add_theme_constant_override("h_separation", 24)
	ag.add_theme_constant_override("v_separation", 6)
	for a in Meta.ACHIEVEMENTS:
		var got: bool = p.ach.has(a[0])
		var l := UI.label(("✓ " if got else "· ") + a[1] + "  –  " + a[2], 15, UI.GOLD if got else UI.MUTED)
		l.custom_minimum_size.x = 420
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ag.add_child(l)
	v.add_child(ag)
	var back := UI.button("ZURÜCK", _show_menu)
	back.custom_minimum_size = Vector2(180, 48)
	menu_box.add_child(back)
	menu_root.visible = true

# ================================================================= daily puzzle

func _show_puzzles() -> void:
	_clear_menu(760)
	_menu_title("RÄTSEL DES TAGES", UI.GOLD)
	var all := Meta.puzzles()
	if all.is_empty():
		menu_box.add_child(UI.label("Keine Rätsel gefunden.", 18, UI.RED))
	else:
		var solved_today: bool = str(profile.last_daily) == Meta.today()
		var p: Dictionary = all[Meta.daily_index()]
		var kind := str(p.kind)
		var what := "Matt in %s" % kind.substr(4) if kind.begins_with("mate") else "Gewinne Material"
		menu_box.add_child(UI.label("%s · %s am Zug · Schwierigkeit ca. %d" % [what, "Weiß" if str(p.fen).split(" ")[1] == "w" else "Schwarz", int(p.get("rating", 1200))], 19, UI.TEXT))
		menu_box.add_child(UI.label(("✓ Heute schon gelöst. " if solved_today else "Jeden Tag ein neues Rätsel – für alle das gleiche. ") +
			"Serie: %d %s · Rekord: %d · Insgesamt gelöst: %d" % [profile.streak, "Tag" if int(profile.streak) == 1 else "Tage", profile.best_streak, profile.puzzles], 16, UI.GREEN if solved_today else UI.MUTED))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var b1 := UI.button("RÄTSEL DES TAGES", func(): _start_lesson(Meta.puzzle_lesson(Meta.daily_index(), true)), true)
		b1.custom_minimum_size = Vector2(0, 54)
		b1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b1)
		var b2 := UI.button("TRAINING: WEITERES RÄTSEL", _random_puzzle)
		b2.custom_minimum_size = Vector2(0, 54)
		b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b2)
		menu_box.add_child(row)
		menu_box.add_child(UI.label("%d Rätsel im Spiel – erzeugt mit Stockfish aus Computerpartien, jedes mit genau einer Lösung." % all.size(), 14, UI.MUTED))
	var back := UI.button("ZURÜCK", _show_menu)
	back.custom_minimum_size = Vector2(180, 48)
	menu_box.add_child(back)
	menu_root.visible = true

func _random_puzzle() -> void:
	var all := Meta.puzzles()
	if all.is_empty():
		return
	# prefer puzzles near the player's level
	var target := clampi(int(profile.get("elo", 1200)), 900, 1700)
	var pool := []
	for i in all.size():
		if absi(int(all[i].get("rating", 1200)) - target) <= 250 and i != Meta.daily_index():
			pool.append(i)
	var idx: int = pool.pick_random() if not pool.is_empty() else randi() % all.size()
	_start_lesson(Meta.puzzle_lesson(idx, false))

func _puzzle_done(l: Dictionary) -> void:
	var first_try := lesson_fails == 0
	if not shot_mode:
		profile.puzzles = int(profile.puzzles) + 1
		if l.get("daily", false) and str(profile.last_daily) != Meta.today():
			var yesterday := Meta.day_number(Meta.today()) - 1
			var cont: bool = str(profile.last_daily) != "" and Meta.day_number(str(profile.last_daily)) == yesterday
			profile.streak = int(profile.streak) + 1 if cont else 1
			profile.best_streak = maxi(int(profile.best_streak), int(profile.streak))
			profile.last_daily = Meta.today()
		Meta.save_profile(profile)
		_unlock("puzzle_1")
		if int(profile.streak) >= 3:
			_unlock("streak_3")
		if int(profile.streak) >= 7:
			_unlock("streak_7")
		if int(profile.puzzles) >= 25:
			_unlock("puzzles_25")
	_lesson_set(lesson_prefix + "[color=#5fe08a][b]GELÖST![/b][/color]")
	game_active = false
	var body := "[b]%s[/b]\n\n%s" % [l.title, "Auf Anhieb gelöst – stark!" if first_try else "Gelöst."]
	if l.get("daily", false):
		body += "\n\nSerie: %d %s. Morgen wartet das nächste Rätsel." % [profile.streak, "Tag" if int(profile.streak) == 1 else "Tage"]
	_modal("RÄTSEL GELÖST", body, UI.GREEN, [["WEITERES RÄTSEL", _random_puzzle], ["RÄTSEL-MENÜ", _show_puzzles], ["MENÜ", _show_menu]])

# ================================================================= campaign

func _campaign_index(id: String) -> int:
	for i in Meta.CAMPAIGN.size():
		if Meta.CAMPAIGN[i].id == id:
			return i
	return 0

func _show_campaign() -> void:
	_clear_menu(900)
	_menu_title("KAMPAGNE GEGEN HELIOS", UI.RED)
	var done := int(profile.campaign)
	menu_box.add_child(UI.label("Zehn Missionen. Mit jeder Stufe sinkt die DEFCON-Stufe – und HELIOS wird stärker. Fortschritt: %d / %d" % [done, Meta.CAMPAIGN.size()], 16, UI.MUTED))
	var cols := {5: UI.TEAL, 4: UI.GREEN, 3: UI.AMBER, 2: UI.ORANGE, 1: UI.RED}
	for i in Meta.CAMPAIGN.size():
		var c: Dictionary = Meta.CAMPAIGN[i]
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 14)
		var tag := UI.label("DEFCON %d" % c.defcon, 15, cols[int(c.defcon)], "mono")
		tag.custom_minimum_size.x = 110
		h.add_child(tag)
		var name := UI.label("%d · %s" % [i + 1, c.title], 18, UI.TEXT if i <= done else UI.MUTED)
		name.custom_minimum_size.x = 250
		h.add_child(name)
		var goal := UI.label(Meta.goal_text(str(c.goal)), 14, UI.MUTED)
		goal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		goal.clip_text = true
		h.add_child(goal)
		var bt: Button
		if i < done:
			bt = UI.button("✓ NOCHMAL", func(): _campaign_brief(i))
		elif i == done:
			bt = UI.button("SPIELEN", func(): _campaign_brief(i), true)
		else:
			bt = UI.button("GESPERRT", func(): pass)
			bt.disabled = true
		bt.custom_minimum_size = Vector2(150, 40)
		h.add_child(bt)
		menu_box.add_child(h)
	var back := UI.button("ZURÜCK", _show_menu)
	back.custom_minimum_size = Vector2(180, 48)
	menu_box.add_child(back)
	menu_root.visible = true

func _campaign_brief(i: int) -> void:
	var c: Dictionary = Meta.CAMPAIGN[i]
	var strength := "volle Stärke" if int(c.elo) >= 3190 else "Elo %d" % c.elo
	var tc := "ohne Uhr" if str(c.tc) == "" else "Uhr %s" % c.tc
	var side: String = {"w": "Weiß", "b": "Schwarz", "r": "Zufall", "": "laut Stellung"}[str(c.side)]
	var body := "[color=#ffd27a]HELIOS:[/color] %s\n\n[b]ZIEL:[/b] %s\n[color=#93a3b5]HELIOS: %s · %s · Du spielst: %s[/color]" % [c.brief, Meta.goal_text(str(c.goal)), strength, tc, side]
	_modal("MISSION %d · %s" % [i + 1, str(c.title).to_upper()], body, UI.RED, [["MISSION STARTEN", func():
		campaign = c
		mode = "ai"
		_start_game()], ["ZURÜCK", _show_campaign]])

func _player_moves_made() -> int:
	var n := 0
	var t: String = logic.start_fen.split(" ")[1] if logic.start_fen != "" else "w"
	for i in logic.uci_moves.size():
		if t == player_color:
			n += 1
		t = Logic.other(t)
	return n

## Objectives that end a mission before the game is over (survive N, mate within N).
func _campaign_tick() -> bool:
	if campaign.is_empty() or not game_active or logic.status() != "":
		return false
	var goal := str(campaign.goal)
	var n := int(goal.get_slice(":", 1)) if ":" in goal else 0
	var made := _player_moves_made()
	if goal.begins_with("survive") and made >= n and logic.turn == player_color:
		game_active = false
		game_result = "campaign"
		Sfx.play("win")
		_end_modal("MISSION ERFÜLLT", "", UI.GREEN)
		return true
	if goal.begins_with("mate_in") and made >= n and logic.turn != player_color:
		game_active = false
		game_result = "campaign"
		Sfx.play("lose")
		_end_modal("MISSION GESCHEITERT", "", UI.RED)
		return true
	return false

func _campaign_success() -> bool:
	var goal := str(campaign.goal)
	var won := (game_result == "1-0" and player_color == "w") or (game_result == "0-1" and player_color == "b")
	var lost := (game_result == "1-0" and player_color == "b") or (game_result == "0-1" and player_color == "w")
	if goal == "win":
		return won
	if goal == "draw":
		return not lost
	if goal.begins_with("survive"):
		return not lost and (game_result != "campaign" or _player_moves_made() >= int(goal.get_slice(":", 1)))
	if goal.begins_with("mate_in"):
		return won and _player_moves_made() <= int(goal.get_slice(":", 1))
	return false

func _campaign_complete() -> void:
	if shot_mode:
		return
	var idx := _campaign_index(str(campaign.id))
	if idx + 1 > int(profile.campaign):
		profile.campaign = idx + 1
		Meta.save_profile(profile)
	if int(profile.campaign) >= 4:
		_unlock("campaign_3")
	if int(profile.campaign) >= Meta.CAMPAIGN.size():
		_unlock("campaign_done")

# ================================================================= post-game analysis

func _show_analysis() -> void:
	if logic.uci_moves.size() < 2:
		_toast("Für eine Analyse braucht es mindestens zwei Züge.", UI.MUTED)
		return
	var g := {"start_fen": logic.start_fen, "moves": logic.uci_moves.duplicate(), "san": logic.san_moves.duplicate(),
		"player_color": player_color, "mode": mode, "result": game_result}
	if ana_game.get("moves", []) == g.moves and ana_game.start_fen == g.start_fen and not ana_res.is_empty():
		_analysis_page()
		return
	ana_game = g
	ana_res = {}
	if analyzer == null:
		analyzer = Analysis.new()
		add_child(analyzer)
	_clear_menu(760)
	_menu_title("PARTIE-ANALYSE", UI.TEAL)
	var lbl := UI.label("Stockfish prüft jede Stellung der Partie …", 18, UI.TEXT)
	menu_box.add_child(lbl)
	var bar := UI.bar(UI.TEAL, 16.0)
	bar.max_value = g.moves.size() + 1
	menu_box.add_child(bar)
	var cancel := UI.button("ABBRECHEN", func():
		analyzer.cancelled = true
		_show_menu())
	cancel.custom_minimum_size = Vector2(180, 44)
	menu_box.add_child(cancel)
	menu_root.visible = true
	var cb := func(d: int, t: int):
		if is_instance_valid(bar):
			bar.value = d
		if is_instance_valid(lbl):
			lbl.text = "Stockfish prüft jede Stellung der Partie … %d / %d" % [d, t]
	analyzer.progress.connect(cb)
	var ms := 220 if g.moves.size() < 80 else 140
	var res: Dictionary = await analyzer.run(g.start_fen, g.moves, ms)
	analyzer.progress.disconnect(cb)
	if analyzer.cancelled:
		return
	if res.is_empty():
		_toast("Stockfish nicht gefunden – keine Analyse möglich.", UI.RED)
		_show_menu()
		return
	ana_res = res
	_analysis_page()

func _ana_mover(i: int) -> String:
	var first: String = ana_game.start_fen.split(" ")[1] if ana_game.start_fen != "" else "w"
	return first if i % 2 == 0 else Logic.other(first)

func _ana_move_label(i: int) -> String:
	var first: String = ana_game.start_fen.split(" ")[1] if ana_game.start_fen != "" else "w"
	var full := int(ana_game.start_fen.split(" ")[5]) if ana_game.start_fen != "" else 1
	var offset := 1 if first == "b" else 0
	var n := full + (i + offset) / 2
	return ("%d. " % n if _ana_mover(i) == "w" else "%d… " % n) + _de(ana_game.san[i])

func _analysis_page() -> void:
	_clear_menu(1000)
	_menu_title("PARTIE-ANALYSE", UI.TEAL)
	var evals: Array = ana_res.evals
	var n: int = ana_game.moves.size()
	var mine: String = ana_game.player_color
	var both: bool = ana_game.mode == "2p"
	var counts := {"w": {"Patzer": 0, "Fehler": 0, "Ungenauigkeit": 0}, "b": {"Patzer": 0, "Fehler": 0, "Ungenauigkeit": 0}}
	var items := []
	var worst := {"w": [-1, 0], "b": [-1, 0]}
	for i in n:
		var who := _ana_mover(i)
		var c := Analysis.classify(evals, i, who)
		if c.cat != "":
			counts[who][c.cat] += 1
			if both or who == mine:
				items.append([i, c])
		if int(c.loss) > int(worst[who][1]):
			worst[who] = [i, int(c.loss)]
	# summary
	var sum := HBoxContainer.new()
	sum.add_theme_constant_override("separation", 40)
	for side in ["w", "b"]:
		var name := ("WEISS" if side == "w" else "SCHWARZ")
		if not both:
			name = ("DU" if side == mine else "HELIOS") if ana_game.mode != "online" else ("DU" if side == mine else "GEGNER")
		var box := VBoxContainer.new()
		box.add_child(UI.label(name, 15, UI.MUTED, "mono"))
		box.add_child(UI.label("%d Patzer · %d Fehler · %d Ungenau" % [counts[side].Patzer, counts[side].Fehler, counts[side].Ungenauigkeit], 20,
			UI.GREEN if counts[side].Patzer == 0 and counts[side].Fehler == 0 else UI.TEXT))
		sum.add_child(box)
	menu_box.add_child(sum)
	# turning point
	var tp := ""
	var res: String = ana_game.result
	var lost := (res == "1-0" and mine == "b") or (res == "0-1" and mine == "w")
	var won := (res == "1-0" and mine == "w") or (res == "0-1" and mine == "b")
	if not both and lost and int(worst[mine][0]) >= 0:
		tp = "Wendepunkt: [b]%s[/b] – hier hast du die Partie verloren." % _ana_move_label(worst[mine][0])
	elif not both and won and int(worst[Logic.other(mine)][0]) >= 0 and int(worst[Logic.other(mine)][1]) >= 150:
		tp = "Wendepunkt: [b]%s[/b] – hier hat dein Gegner gepatzt." % _ana_move_label(worst[Logic.other(mine)][0])
	else:
		var wi: Array = worst.w if int(worst.w[1]) >= int(worst.b[1]) else worst.b
		if int(wi[0]) >= 0 and int(wi[1]) >= 150:
			tp = "Größter Fehler der Partie: [b]%s[/b]." % _ana_move_label(wi[0])
	if tp != "":
		var rt := RichTextLabel.new()
		rt.bbcode_enabled = true
		rt.fit_content = true
		rt.add_theme_font_size_override("normal_font_size", 19)
		rt.add_theme_font_size_override("bold_font_size", 19)
		rt.text = "[color=#ffd27a]%s[/color]" % tp
		menu_box.add_child(rt)
	# evaluation graph
	var graph := Control.new()
	graph.custom_minimum_size = Vector2(0, 150)
	graph.mouse_filter = Control.MOUSE_FILTER_STOP
	var marks := {}
	for it in items:
		marks[int(it[0])] = it[1].cat
	graph.draw.connect(func():
		var sz := graph.size
		graph.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.03, 0.06, 0.1, 0.9))
		graph.draw_line(Vector2(0, sz.y / 2), Vector2(sz.x, sz.y / 2), Color(1, 1, 1, 0.15), 1.0)
		var pts := PackedVector2Array()
		for i in evals.size():
			var x := sz.x * i / maxf(1.0, evals.size() - 1.0)
			var y := sz.y / 2 - clampf(float(evals[i]) / 600.0, -1.0, 1.0) * (sz.y / 2 - 6)
			pts.append(Vector2(x, y))
		var poly := PackedVector2Array([Vector2(0, sz.y / 2)])
		poly.append_array(pts)
		poly.append(Vector2(sz.x, sz.y / 2))
		if pts.size() >= 2:
			graph.draw_polyline(pts, UI.TEAL, 2.0, true)
		for i in marks:
			var p: Vector2 = pts[i + 1]
			graph.draw_circle(p, 5.0, UI.RED if marks[i] == "Patzer" else (UI.ORANGE if marks[i] == "Fehler" else UI.AMBER))
		graph.draw_string(UI.font("mono"), Vector2(6, 16), "WEISS BESSER", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1, 0.45))
		graph.draw_string(UI.font("mono"), Vector2(6, sz.y - 6), "SCHWARZ BESSER", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1, 0.45)))
	graph.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			var i := clampi(int(round(ev.position.x / graph.size.x * (evals.size() - 1))) - 1, 0, n - 1)
			_review_ply(i))
	menu_box.add_child(graph)
	menu_box.add_child(UI.label("Klick auf die Kurve oder einen Zug: das Brett springt zur Stellung und zeigt den besseren Zug.", 14, UI.MUTED))
	# list of mistakes
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(0, 230)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(list)
	if items.is_empty():
		list.add_child(UI.label("Keine nennenswerten Fehler – eine saubere Partie!", 18, UI.GREEN))
	for it in items:
		var i: int = it[0]
		var c: Dictionary = it[1]
		var mark: String = {"Patzer": "??", "Fehler": "?", "Ungenauigkeit": "?!"}[c.cat]
		var better := ""
		var bm = _uci_to_san(i, str(ana_res.best[i]))
		if bm != "":
			better = "  ·  besser: " + bm
		var col: Color = UI.RED if c.cat == "Patzer" else (UI.ORANGE if c.cat == "Fehler" else UI.AMBER)
		var b := UI.button("%s%s   %s (%+.1f)%s" % [_ana_move_label(i), mark, c.cat, -float(c.loss) / 100.0, better], func(): _review_ply(i))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_color_override("font_color", col)
		b.custom_minimum_size = Vector2(0, 36)
		list.add_child(b)
	menu_box.add_child(sc)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	for spec in [["PGN SPEICHERN", _save_pgn], ["MENÜ", _show_menu]]:
		var bt := UI.button(spec[0], spec[1])
		bt.custom_minimum_size = Vector2(200, 46)
		row.add_child(bt)
	menu_box.add_child(row)
	menu_root.visible = true
	if not shot_mode and ana_game.moves.size() >= 40 and counts[mine].Patzer == 0 and not both:
		_unlock("clean_game")

## SAN of a UCI move in the position before move i of the analysed game.
func _uci_to_san(i: int, u: String) -> String:
	if u == "" or u == "(none)":
		return ""
	var lg = Logic.new()
	if ana_game.start_fen != "":
		lg.load_fen(ana_game.start_fen)
	else:
		lg.reset()
	for k in i:
		var m = lg.find_uci(ana_game.moves[k])
		if m == null:
			return ""
		lg.play(m)
	var bm = lg.find_uci(u)
	return _de(lg.to_san(bm)) if bm != null else ""

## Puts the board into the position before move i and points at the better move.
func _review_ply(i: int) -> void:
	game_id += 1
	game_active = false
	engine.cancel()
	if ana_game.start_fen != "":
		logic.load_fen(ana_game.start_fen)
	else:
		logic.reset()
	for k in i:
		logic.play(logic.find_uci(ana_game.moves[k]))
	_spawn_all()
	selected = -1
	targets = []
	var played = logic.find_uci(ana_game.moves[i])
	last_move = [played.from, played.to] if played != null else []
	_refresh_marks()
	_clear_arrow()
	var bm = logic.find_uci(str(ana_res.best[i]))
	if bm != null:
		_arrow(bm.from, bm.to, Color(0.35, 1.0, 0.55))
	yaw = 0.0 if ana_game.player_color == "w" else PI
	menu_root.visible = false
	if review_card == null:
		review_card = PanelContainer.new()
		var st := UI.sb(Color(0.03, 0.05, 0.08, 0.92), UI.LINE, 1, 6, 16.0)
		st.border_width_top = 3
		st.border_color = UI.TEAL
		review_card.add_theme_stylebox_override("panel", st)
		review_card.anchor_left = 0.5
		review_card.anchor_right = 0.5
		review_card.offset_left = -400
		review_card.offset_right = 360
		review_card.offset_top = 14
		hud.add_child(review_card)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 8)
		review_card.add_child(v)
		review_text = RichTextLabel.new()
		review_text.bbcode_enabled = true
		review_text.fit_content = true
		review_text.add_theme_font_size_override("normal_font_size", 20)
		review_text.add_theme_font_size_override("bold_font_size", 20)
		v.add_child(review_text)
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_END
		row.add_theme_constant_override("separation", 8)
		for spec in [["◀ ZUG", func(): _review_step(-1)], ["ZUG ▶", func(): _review_step(1)], ["ZURÜCK ZUR ANALYSE", func():
				review_card.visible = false
				_clear_arrow()
				_analysis_page()]]:
			var bt := UI.button(spec[0], spec[1])
			bt.custom_minimum_size = Vector2(120, 36)
			row.add_child(bt)
		v.add_child(row)
	review_card.set_meta("ply", i)
	review_card.visible = true
	var c := Analysis.classify(ana_res.evals, i, _ana_mover(i))
	var verdict := "" if c.cat == "" else "  –  [color=#ff6b5b]%s (%+.1f)[/color]" % [c.cat, -float(c.loss) / 100.0]
	var better := _uci_to_san(i, str(ana_res.best[i]))
	review_text.text = "[color=#4fd8d0]ZUG %s[/color]\nGespielt: [b]%s[/b]%s\nStockfish empfiehlt: [color=#5fe08a][b]%s[/b][/color] (grüner Pfeil)\n[color=#93a3b5]Bewertung vorher %+.1f · nachher %+.1f (aus Sicht von Weiß)[/color]" % [
		_ana_move_label(i), _de(ana_game.san[i]), verdict, better if better != "" else "–",
		float(ana_res.evals[i]) / 100.0, float(ana_res.evals[i + 1]) / 100.0]

func _review_step(d: int) -> void:
	var i := clampi(int(review_card.get_meta("ply", 0)) + d, 0, ana_game.moves.size() - 1)
	_review_ply(i)


# ================================================================= online lobby & emotes

func _show_lobby() -> void:
	_clear_menu(860)
	_menu_title("ÖFFENTLICHE SPIELE", UI.TEAL)
	menu_box.add_child(UI.label("Offene Spiele anderer Spieler – ein Klick auf BEITRETEN genügt, kein Code nötig.", 17, UI.MUTED))
	online_status_lbl = UI.label("Verbinde mit der Lobby …", 15, UI.MUTED, "mono")
	menu_box.add_child(online_status_lbl)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(0, 320)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lobby_box = VBoxContainer.new()
	lobby_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lobby_box.add_theme_constant_override("separation", 6)
	sc.add_child(lobby_box)
	menu_box.add_child(sc)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var host := UI.button("EIGENES SPIEL ERÖFFNEN", func():
		var c: String = ["w", "b"].pick_random()
		if str(settings.name) == "":
			settings.name = "OPERATOR-" + Net._rand_str(4)
		net.host(c, 0, str(settings.clock), true, str(settings.name))
		_show_online_wait(), true)
	host.custom_minimum_size = Vector2(280, 46)
	row.add_child(host)
	var back := UI.button("ZURÜCK", func():
		net.stop()
		_show_online())
	back.custom_minimum_size = Vector2(170, 46)
	row.add_child(back)
	menu_box.add_child(row)
	menu_root.visible = true
	_fill_lobby([])
	net.browse_lobby()

func _fill_lobby(games: Array) -> void:
	if lobby_box == null or not is_instance_valid(lobby_box):
		return
	for c in lobby_box.get_children():
		c.queue_free()
	if games.is_empty():
		lobby_box.add_child(UI.label("Gerade ist kein öffentliches Spiel offen. Eröffne selbst eines – andere sehen es dann hier.", 16, UI.MUTED))
		return
	for g in games:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 14)
		var n := UI.label(str(g.name), 19, UI.TEXT)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(n)
		var you := "du spielst SCHWARZ" if g.host_color == "w" else "du spielst WEISS"
		h.add_child(UI.label("%s · %s" % [you, "ohne Uhr" if str(g.tc) == "" else "Uhr " + str(g.tc)], 15, UI.MUTED, "mono"))
		var code: String = g.code
		var b := UI.button("BEITRETEN", func():
			var e: String = net.join(code)
			if e == "":
				_show_online_wait()
			else:
				_toast(e, UI.RED), true)
		b.custom_minimum_size = Vector2(150, 40)
		h.add_child(b)
		lobby_box.add_child(h)

func _send_emote(key: String) -> void:
	if mode != "online":
		return
	emote_seq += 1
	_net_send({"emote": {"n": emote_seq, "e": key}})
	_show_emote(key, true)

func _show_emote(key: String, mine: bool) -> void:
	var txt := key
	for e in EMOTES:
		if e[0] == key:
			txt = e[1]
	Sfx.play("select", 1.2 if mine else 0.9)
	_toast(("DU: " if mine else "GEGNER: ") + txt, UI.TEAL if mine else UI.GOLD)


# ================================================================= style VEKTOR 1983

const VEC_SOLID := """
shader_type spatial;
render_mode unshaded, cull_back;
uniform vec4 col : source_color;
uniform float base = 0.04;
uniform float rim = 1.1;
void fragment() {
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	ALBEDO = col.rgb * (base + f * rim);
}
"""
const VEC_WIRE := """
shader_type spatial;
render_mode unshaded, wireframe, cull_disabled;
uniform vec4 col : source_color;
uniform float energy = 1.6;
void fragment() {
	ALBEDO = col.rgb * energy;
}
"""
const VEC_BOARD := """
shader_type spatial;
render_mode unshaded;
uniform vec4 col : source_color;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 g = wp.xz + vec2(4.0);
	vec2 cell = floor(g);
	vec2 d = abs(fract(g) - 0.5);
	float inside = step(abs(wp.x), 4.02) * step(abs(wp.z), 4.02);
	float line = smoothstep(0.47, 0.5, max(d.x, d.y)) * inside;
	float light = mod(cell.x + cell.y, 2.0) * inside;
	ALBEDO = col.rgb * (0.02 + light * 0.07 + line * 1.4);
}
"""

func _vec_mat(kind: String, c: Color, a := 1.0, b := 0.0) -> ShaderMaterial:
	var key := "%s%s%.2f%.2f" % [kind, c.to_html(), a, b]
	if _vec_mats.has(key):
		return _vec_mats[key]
	var sh := Shader.new()
	sh.code = {"solid": VEC_SOLID, "wire": VEC_WIRE, "board": VEC_BOARD}[kind]
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("col", c)
	if kind == "solid":
		m.set_shader_parameter("rim", a)
		m.set_shader_parameter("base", b)
	elif kind == "wire":
		m.set_shader_parameter("energy", a)
	_vec_mats[key] = m
	return m

func _vec_team(color: String) -> Color:
	return Color(0.25, 1.0, 0.45) if color == "w" else Color(1.0, 0.55, 0.12)

func _vector_piece(p: Node3D) -> void:
	var c := _vec_team(p.color)
	var solid := _vec_mat("solid", c, 1.1, 0.04).duplicate() as ShaderMaterial
	solid.next_pass = _vec_mat("wire", c, 1.5)
	for mi in p.find_children("*", "MeshInstance3D", true, false):
		if mi.name == "ContactShadow":
			continue
		(mi as MeshInstance3D).material_override = solid
		(mi as MeshInstance3D).material_overlay = null

func _apply_style() -> void:
	if room_node == null:
		return
	var vec: bool = settings.style == "vector"
	var green := Color(0.2, 0.95, 0.4)
	var gl := get_node_or_null("GridLines")
	if gl:
		gl.visible = not vec
	for mi in room_node.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = _vec_mat("solid", green, 0.22, 0.004) if vec else null
	for mi in board_node.find_children("*", "MeshInstance3D", true, false):
		var aabb: AABB = (mi as MeshInstance3D).get_aabb()
		var flat := aabb.size.y < 0.6 and aabb.size.x > 7.0
		(mi as MeshInstance3D).material_override = (_vec_mat("board", green) if flat else _vec_mat("solid", green, 0.35, 0.006)) if vec else null
	if clock3d:
		for mi in clock3d.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_override = _vec_mat("solid", green, 0.9, 0.03) if vec else null
	for p in pieces_root.get_children():
		if vec:
			_vector_piece(p)
		else:
			for mi in p.find_children("*", "MeshInstance3D", true, false):
				if mi.name == "ContactShadow":
					continue
				(mi as MeshInstance3D).material_override = null
				(mi as MeshInstance3D).material_overlay = _rim_mats.get(p.color)
	if world_env:
		if not world_env.has_meta("glow0"):
			world_env.set_meta("glow0", world_env.glow_intensity)
		world_env.glow_intensity = 1.25 if vec else float(world_env.get_meta("glow0"))


# ================================================================= one-click update

func _update_asset_name() -> String:
	match OS.get_name():
		"Windows":
			return "DEFCON-Gambit-Windows.zip"
		"macOS":
			return "DEFCON-Gambit-Mac.zip"
		"Linux":
			return "DEFCON-Gambit-Linux.tar.gz"
	return ""

## Only the exported game can replace itself (not a run from the editor or source).
func _can_self_update() -> bool:
	var forced := OS.get_environment("UPDATE_ALLOW_DEV") != ""
	return (OS.has_feature("template") or forced) and update_assets.has(_update_asset_name())

func _self_update() -> void:
	var name := _update_asset_name()
	var url: String = update_assets.get(name, "")
	if url == "":
		OS.shell_open(update_url)
		return
	var dir := ProjectSettings.globalize_path("user://update")
	DirAccess.make_dir_recursive_absolute(dir)
	var file := dir.path_join(name)
	_clear_menu(700)
	_menu_title("UPDATE AUF %s" % update_ver, UI.GREEN)
	var lbl := UI.label("Lade %s …" % name, 18, UI.TEXT)
	menu_box.add_child(lbl)
	var bar := UI.bar(UI.GREEN, 16.0)
	bar.max_value = 100
	menu_box.add_child(bar)
	var cancel := UI.button("ABBRECHEN", func():
		if _upd_http:
			_upd_http.cancel_request()
			_upd_http.queue_free()
			_upd_http = null
		_show_menu())
	cancel.custom_minimum_size = Vector2(180, 44)
	menu_box.add_child(cancel)
	menu_root.visible = true
	_upd_http = HTTPRequest.new()
	_upd_http.download_file = file
	_upd_http.use_threads = true
	add_child(_upd_http)
	var http := _upd_http
	var tick := Timer.new()
	tick.wait_time = 0.2
	tick.autostart = true
	add_child(tick)
	tick.timeout.connect(func():
		if not is_instance_valid(http) or not is_instance_valid(bar):
			tick.queue_free()
			return
		var total := http.get_body_size()
		var got := http.get_downloaded_bytes()
		if total > 0:
			bar.value = 100.0 * got / total
			lbl.text = "Lade %s … %.0f / %.0f MB" % [name, got / 1048576.0, total / 1048576.0])
	http.request_completed.connect(func(result: int, code: int, _h, _b):
		tick.queue_free()
		if http == _upd_http:
			_upd_http = null
		http.queue_free()
		if result != HTTPRequest.RESULT_SUCCESS or code != 200:
			_toast("Download fehlgeschlagen (%d/%d). Bitte über die Release-Seite aktualisieren." % [result, code], UI.RED)
			_show_menu()
			return
		lbl.text = "Entpacke und installiere …"
		await get_tree().process_frame
		var err: String = await _install_update(file)
		if err != "":
			_toast("Update konnte nicht installiert werden: %s" % err, UI.RED)
			_show_menu())
	var e := http.request(url)
	if e != OK:
		_toast("Download konnte nicht starten.", UI.RED)
		_show_menu()

## Unpacks the download and hands over to a small script that waits until the game has quit,
## replaces the old files and starts the new version. Returns "" or an error text.
func _install_update(archive: String) -> String:
	var exe := OS.get_executable_path()
	var pid := OS.get_process_id()
	var work := ProjectSettings.globalize_path("user://update/new")
	_rm_tree(work)
	DirAccess.make_dir_recursive_absolute(work)
	var script := ""
	match OS.get_name():
		"macOS":
			var app := exe.get_base_dir().get_base_dir().get_base_dir()   # …/DEFCON Gambit.app
			if not app.ends_with(".app"):
				return "App-Paket nicht gefunden"
			if OS.execute("/usr/bin/ditto", ["-x", "-k", archive, work]) != 0:
				return "Entpacken fehlgeschlagen"
			var new_app := work.path_join("DEFCON Gambit.app")
			if not DirAccess.dir_exists_absolute(new_app):
				return "Neue App nicht im Paket"
			script = work.get_base_dir().path_join("install.sh")
			_write_text(script, "#!/bin/sh\nwhile kill -0 %d 2>/dev/null; do sleep 0.3; done\nrm -rf \"%s.old\"\nmv \"%s\" \"%s.old\" && mv \"%s\" \"%s\" && rm -rf \"%s.old\"\nopen \"%s\"\n" % [pid, app, app, app, new_app, app, app, app])
			OS.create_process("/bin/sh", [script])
		"Linux":
			var dir := exe.get_base_dir()
			if OS.execute("tar", ["-xzf", archive, "-C", work]) != 0:
				return "Entpacken fehlgeschlagen"
			var src := work.path_join("DEFCON-Gambit-Linux")
			script = work.get_base_dir().path_join("install.sh")
			_write_text(script, "#!/bin/sh\nwhile kill -0 %d 2>/dev/null; do sleep 0.3; done\ncp -rf \"%s/.\" \"%s/\"\nchmod +x \"%s\" \"%s/stockfish/stockfish\"\n\"%s\" &\n" % [pid, src, dir, exe, dir, exe])
			OS.create_process("/bin/sh", [script])
		"Windows":
			var dir := exe.get_base_dir()
			var zr := ZIPReader.new()
			if zr.open(archive) != OK:
				return "Paket beschädigt"
			for f in zr.get_files():
				var out := work.path_join(f)
				if f.ends_with("/"):
					DirAccess.make_dir_recursive_absolute(out)
					continue
				DirAccess.make_dir_recursive_absolute(out.get_base_dir())
				var fa := FileAccess.open(out, FileAccess.WRITE)
				if fa == null:
					return "Schreiben fehlgeschlagen"
				fa.store_buffer(zr.read_file(f))
				fa.close()
			zr.close()
			var src := work.path_join("DEFCON-Gambit-Windows").replace("/", "\\")
			var d2 := dir.replace("/", "\\")
			script = work.get_base_dir().path_join("install.bat")
			_write_text(script, "@echo off\r\n:wait\r\ntasklist /FI \"PID eq %d\" | find \"%d\" >nul && (ping -n 2 127.0.0.1 >nul & goto wait)\r\nxcopy /E /Y /I /Q \"%s\\*\" \"%s\\\" >nul\r\nstart \"\" \"%s\"\r\n" % [pid, pid, src, d2, exe.replace("/", "\\")])
			OS.create_process("cmd.exe", ["/c", script.replace("/", "\\")])
		_:
			return "System nicht unterstützt"
	_toast("Update wird installiert – das Spiel startet gleich neu.", UI.GREEN)
	await get_tree().create_timer(0.8).timeout
	get_tree().quit()
	return ""

func _write_text(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()

func _rm_tree(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	if OS.get_name() != "Windows":
		OS.execute("rm", ["-rf", path])
		return
	var d := DirAccess.open(path)
	d.include_hidden = true
	for f in d.get_files():
		DirAccess.remove_absolute(path.path_join(f))
	for sub in d.get_directories():
		_rm_tree(path.path_join(sub))
	DirAccess.remove_absolute(path)


# ================================================================= feature test (--featuretest)

func _ft(ok: bool, what: String) -> void:
	print(("FT PASS " if ok else "FT FAIL ") + what)

func _feature_test() -> void:
	await wait(1.0)
	battle_mode = "off"
	# 1. menus
	_show_menu()
	await wait(0.4)
	_shot("f01_menu")
	_show_campaign()
	await wait(0.3)
	_shot("f02_campaign")
	_campaign_brief(1)
	await wait(0.3)
	_shot("f03_brief")
	_show_puzzles()
	await wait(0.3)
	_shot("f04_puzzles")
	_show_profile()
	await wait(0.3)
	_shot("f05_profile")
	# 2. every puzzle is legal and its solution playable
	var bad := 0
	for p in Meta.puzzles():
		var lg = Logic.new()
		lg.load_fen(p.fen)
		for u in p.moves:
			var m = lg.find_uci(u)
			if m == null:
				bad += 1
				break
			lg.play(m)
		if str(p.kind).begins_with("mate") and lg.status() != "mate":
			bad += 1
	_ft(bad == 0, "puzzles legal (%d puzzles, %d bad)" % [Meta.puzzles().size(), bad])
	# 3. puzzle flow: play the solution through the lesson machinery
	var pl := Meta.puzzle_lesson(Meta.daily_index(), true)
	_start_lesson(pl)
	await wait(0.6)
	_shot("f06_puzzle")
	var t1 := Time.get_ticks_msec()
	while not lesson.is_empty() and lesson_step < pl.steps.size() and Time.get_ticks_msec() - t1 < 20000:
		if not busy and logic.turn == player_color:
			var m = logic.find_uci(pl.steps[lesson_step][0])
			if m != null and _lesson_check(m):
				_execute(m)
		await wait(0.2)
	await wait(1.5)
	_ft(modal_root.visible, "puzzle solved -> modal")
	_shot("f07_puzzle_done")
	# 4. campaign mission 2 (rook mate) starts from its position against full strength
	campaign = Meta.CAMPAIGN[1]
	mode = "ai"
	_start_game()
	await wait(0.5)
	_ft(logic.start_fen == str(campaign.fen) and player_color == "w", "campaign mission start position")
	_shot("f08_mission")
	campaign = {}
	# 5. free game: a few moves, autosave, resume, PGN, analysis
	mode = "2p"
	_start_game()
	for u in ["e2e4", "e7e5", "g1f3", "b8c6", "f1c4", "g8f6", "f3g5", "d7d5", "e4d5", "f6d5", "g5f7"]:
		while busy:
			await wait(0.05)
		_execute(logic.find_uci(u))
		await wait(0.1)
		while busy:
			await wait(0.05)
	var sv := Meta.load_game()
	_ft(int(sv.get("plies", 0)) == 11, "autosave after 11 plies (%s)" % sv.get("plies", "-"))
	var pgn := _pgn_text()
	_ft(pgn.contains("6. Nxf7") and pgn.contains("[Result \"*\"]"), "PGN text")
	print(pgn)
	game_active = false
	logic.reset()
	_spawn_all()
	_resume_game()
	await wait(0.5)
	_ft(logic.uci_moves.size() == 11 and logic.board[53] == "wN", "resume restores the game")
	_shot("f09_resumed")
	game_result = "*"
	_show_analysis()
	var t0 := Time.get_ticks_msec()
	while ana_res.is_empty() and Time.get_ticks_msec() - t0 < 30000:
		await wait(0.2)
	await wait(0.5)
	_ft(not ana_res.is_empty() and ana_res.evals.size() == 12, "analysis evaluated 12 positions")
	_shot("f10_analysis")
	var worst := 0
	for i in 11:
		worst = maxi(worst, int(Analysis.classify(ana_res.evals, i, _ana_mover(i)).loss))
	print("FT analysis evals: ", ana_res.evals)
	_review_ply(10)
	await wait(0.6)
	_shot("f11_review")
	# main menu with the resume button (save the game again)
	review_card.visible = false
	Meta.save_game({"mode": "2p", "player_color": "w", "moves": logic.uci_moves.duplicate(), "start_fen": logic.start_fen, "plies": logic.uci_moves.size()})
	_show_menu()
	await wait(0.4)
	_shot("f13_menu_resume")
	menu_root.visible = false
	# hint arrow
	mode = "2p"
	player_color = "w"
	_start_game()
	await wait(0.4)
	for u in ["e2e4", "e7e5", "g1f3", "b8c6"]:
		_execute(logic.find_uci(u))
		await wait(0.1)
		while busy:
			await wait(0.05)
	while engine.busy:
		await wait(0.1)
	if engine.available:
		_hint()
		await wait(3.0)
		_shot("f14_hint")
	# campaign: mission briefing in game and MISSION ERFÜLLT
	campaign = Meta.CAMPAIGN[0]
	mode = "ai"
	_start_game()
	await wait(0.8)
	_shot("f15_mission_game")
	game_result = "1-0"
	_end_modal("SIEG", "", UI.GREEN)
	await wait(0.5)
	_shot("f16_mission_ok")
	modal_root.visible = false
	campaign = {}
	# settings with the new rows
	_show_settings()
	await wait(0.5)
	_shot("f18_settings")
	menu_root.visible = false
	# emotes (bar shown as in an online game)
	mode = "2p"
	_start_game()
	await wait(0.3)
	_update_hud()
	emote_bar.visible = true
	_show_emote("gut", false)
	await wait(0.4)
	_shot("f17_emote")
	emote_bar.visible = false
	Meta.clear_game()
	print("FT DONE")
	get_tree().quit()


# ================================================================= polish: screen look, board, battle camera

const POST_SHADER := """
shader_type canvas_item;
// drawn on top of the 3D view without reading it back: darkening and grain as a thin overlay
uniform float film = 0.0;    // 0 while the player thinks, 1 in battle scenes
uniform float calm = 1.0;    // the always-on part: a soft vignette only
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 d = SCREEN_UV - 0.5;
	float r2 = dot(d * vec2(1.0, 0.8), d * vec2(1.0, 0.8));
	float dark = smoothstep(0.12, 0.55, r2) * 0.42 * calm;
	dark = mix(dark, smoothstep(0.05, 0.45, r2) * 0.62, film);
	if (film > 0.001) {
		float sl = 0.5 + 0.5 * sin(FRAGCOORD.y * 3.14159 * 0.5);
		float g = hash(floor(FRAGCOORD.xy * 0.5) + fract(TIME) * 91.7);
		// scanlines and grain only darken a little, so the picture stays clean
		dark = 1.0 - (1.0 - dark) * (1.0 - sl * 0.035 * film) * (1.0 - g * 0.035 * film);
	}
	COLOR = vec4(0.0, 0.0, 0.0, dark);
}
"""

const ABERR_SHADER := """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float aberr = 0.0;
void fragment() {
	vec2 o = (SCREEN_UV - 0.5) * 0.012 * aberr;
	COLOR = vec4(texture(screen_tex, SCREEN_UV + o).r, texture(screen_tex, SCREEN_UV).g, texture(screen_tex, SCREEN_UV - o).b, 1.0);
}
"""

func _build_post() -> void:
	var layer := CanvasLayer.new()
	layer.layer = -1
	add_child(layer)
	# colour split on impact: reads the screen, so it only exists for half a second
	aberr_rect = ColorRect.new()
	aberr_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	aberr_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ash := Shader.new()
	ash.code = ABERR_SHADER
	var am := ShaderMaterial.new()
	am.shader = ash
	aberr_rect.material = am
	aberr_rect.visible = false
	layer.add_child(aberr_rect)
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = POST_SHADER
	post_mat = ShaderMaterial.new()
	post_mat.shader = sh
	post_mat.set_shader_parameter("calm", 1.0 if bool(settings.film) else 0.0)
	rect.material = post_mat
	layer.add_child(rect)

const GRID_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 col : source_color = vec4(0.25, 0.8, 1.0, 1.0);
uniform float energy = 0.32;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 g = wp.xz + vec2(4.0);
	vec2 dd = abs(fract(g + 0.5) - 0.5);          // distance to the nearest square edge
	vec2 w = fwidth(g) * 1.2;
	float line = max(1.0 - smoothstep(0.0, w.x + 0.012, dd.x), 1.0 - smoothstep(0.0, w.y + 0.012, dd.y));
	float cross = (1.0 - smoothstep(0.0, 0.09, dd.x)) * (1.0 - smoothstep(0.0, 0.09, dd.y));
	float edge = step(abs(wp.x), 4.0) * step(abs(wp.z), 4.0);
	ALBEDO = col.rgb * (line * 0.55 + cross * 0.5) * energy * edge;
}
"""

func _build_grid_lines() -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(8.0, 8.0)
	mi.mesh = pm
	mi.position.y = 0.004
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sh := Shader.new()
	sh.code = GRID_SHADER
	var m := ShaderMaterial.new()
	m.shader = sh
	mi.material_override = m
	mi.name = "GridLines"
	add_child(mi)

const RIM_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;
uniform vec4 col : source_color;
uniform float strength = 0.9;
void fragment() {
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = col.rgb * f * strength;
}
"""

const BLOB_SHADER := """
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;
void fragment() {
	float r = length(UV - 0.5) * 2.0;
	ALBEDO = vec3(0.0);
	ALPHA = (1.0 - smoothstep(0.25, 1.0, r)) * 0.6;
}
"""

## Team-coloured rim light and a soft contact shadow under every piece.
func _dress_piece(p: Node3D) -> void:
	if not _rim_mats.has(p.color):
		var sh := Shader.new()
		sh.code = RIM_SHADER
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("col", Piece.TEAM[p.color].glow)
		m.set_shader_parameter("strength", 0.45 if p.color == "w" else 0.9)
		_rim_mats[p.color] = m
		var bs := Shader.new()
		bs.code = BLOB_SHADER
		var bm := ShaderMaterial.new()
		bm.shader = bs
		_rim_mats["blob"] = bm
	for mi in p.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_overlay = _rim_mats[p.color]
	var blob := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(1.05, 1.05)
	blob.mesh = q
	blob.name = "ContactShadow"
	blob.position.y = 0.006
	blob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	blob.material_override = _rim_mats["blob"]
	p.add_child(blob)

func _dof(dist_: float) -> void:
	if cam == null:
		return
	if cam_attr == null:
		cam_attr = CameraAttributesPractical.new()
		cam.attributes = cam_attr
		RenderingServer.camera_attributes_set_dof_blur_quality(RenderingServer.DOF_BLUR_QUALITY_VERY_LOW, false)
		RenderingServer.camera_attributes_set_dof_blur_bokeh_shape(RenderingServer.DOF_BOKEH_BOX)
	# depth of field only on HOCH: on MITTEL it broke the 30 fps floor in battles (M1, Retina)
	var on := dist_ > 0.0 and bool(settings.film) and gfx_level == "hoch"
	cam_attr.dof_blur_far_enabled = on
	if on:
		cam_attr.dof_blur_far_distance = dist_ + 2.2
		cam_attr.dof_blur_far_transition = 5.0
		cam_attr.dof_blur_amount = 0.07

var _scorch_tex: ImageTexture
var _scorch_emit: ImageTexture

func _scorch_textures() -> void:
	var n := 128
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var em := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.frequency = 0.06
	for y in n:
		for x in n:
			var d := Vector2(x - n * 0.5, y - n * 0.5).length() / (n * 0.5)
			var nz := noise.get_noise_2d(x, y) * 0.5 + 0.5
			var a := clampf((1.0 - d) * 1.6 - nz * 0.55, 0.0, 1.0)
			img.set_pixel(x, y, Color(0.02, 0.018, 0.016, a * 0.85))
			var e := clampf((1.0 - d * 1.6) * 2.0 - nz, 0.0, 1.0)
			em.set_pixel(x, y, Color(e, e * 0.45, e * 0.12, 1.0))
	_scorch_tex = ImageTexture.create_from_image(img)
	_scorch_emit = ImageTexture.create_from_image(em)

## A burn mark where a piece was destroyed; it glows for a moment and fades after a few moves.
func _scorch(at: Vector3, c: Color) -> void:
	if _scorch_tex == null:
		_scorch_textures()
	var dc := Decal.new()
	dc.size = Vector3(1.25, 0.4, 1.25)
	dc.position = Vector3(at.x, 0.0, at.z)
	dc.rotation.y = randf() * TAU
	dc.texture_albedo = _scorch_tex
	dc.texture_emission = _scorch_emit
	dc.emission_energy = 3.0
	dc.modulate = Color(1, 1, 1).lerp(c, 0.25)
	dc.cull_mask = 1
	add_child(dc)
	create_tween().tween_property(dc, "emission_energy", 0.0, 3.5)
	scorches.append([dc, logic.history.size()])

func _age_scorches() -> void:
	var keep := []
	for sc in scorches:
		var dc: Decal = sc[0]
		if not is_instance_valid(dc):
			continue
		if logic.history.size() - int(sc[1]) >= 8:
			var tw := create_tween()
			tw.tween_property(dc, "albedo_mix", 0.0, 1.2)
			tw.tween_callback(dc.queue_free)
		else:
			keep.append(sc)
	scorches = keep
