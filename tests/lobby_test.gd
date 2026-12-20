extends SceneTree
## Lobby over the public relay: A opens a listed game, B finds it in the lobby and joins,
## an emote travels A -> B, and a third client C no longer sees the game afterwards.
const Net = preload("res://scripts/net.gd")
var A
var B
var C
var b_games := []
var c_games := []
var b_emote := ""

func _initialize() -> void:
	A = Net.new(); B = Net.new(); C = Net.new()
	for n in [A, B, C]:
		root.add_child(n)
	B.lobby_update.connect(func(g): b_games = g)
	C.lobby_update.connect(func(g): c_games = g)
	B.opponent_state.connect(func(d):
		if typeof(d.get("emote")) == TYPE_DICTIONARY:
			b_emote = str(d.emote.e))
	_run()

func wait_until(cond: Callable, ms: int) -> bool:
	var t0 := Time.get_ticks_msec()
	while not cond.call():
		await create_timer(0.2).timeout
		if Time.get_ticks_msec() - t0 > ms:
			return false
	return true

func _run() -> void:
	var tag := "LOBBYTEST-" + Net._rand_str(4)
	A.host("w", 0, "5+3", true, tag)
	if not await wait_until(func(): return A.connected, 15000):
		print("FAIL host connect"); quit(1); return
	print("host code ", Net.pretty(A.code), " name ", tag)
	B.browse_lobby()
	var hold := [{}]
	var ok: bool = await wait_until(func():
		for g in b_games:
			if g.name == tag:
				hold[0] = g
				return true
		return false, 20000)
	var found: Dictionary = hold[0]
	if not ok:
		print("FAIL game not in lobby (entries: %d)" % b_games.size()); quit(1); return
	print("PASS lobby shows game: ", found)
	if B.join(found.code) != "":
		print("FAIL join"); quit(1); return
	if not await wait_until(func(): return B.my_color != "" and A.opp_id != "", 20000):
		print("FAIL joined"); quit(1); return
	print("PASS joined, guest plays ", B.my_color)
	A.send_state({"game": 0, "moves": [], "emote": {"n": 1, "e": "gg"}})
	if not await wait_until(func(): return b_emote == "gg", 15000):
		print("FAIL emote"); quit(1); return
	print("PASS emote received")
	C.browse_lobby()
	await create_timer(6.0).timeout
	for g in c_games:
		if g.name == tag:
			print("FAIL game still listed after join"); quit(1); return
	print("PASS lobby entry removed after join")
	A.stop(); B.stop(); C.stop()
	await create_timer(0.5).timeout
	print("LOBBY TEST PASS")
	quit(0)
