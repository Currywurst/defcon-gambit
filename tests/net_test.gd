extends SceneTree
var got_a := []
var got_b := []
## Two clients meet on the public relay and exchange moves.
const Net = preload("res://scripts/net.gd")
var A
var B
var log := []

func _initialize() -> void:
	A = Net.new()
	B = Net.new()
	root.add_child(A)
	root.add_child(B)
	A.status_changed.connect(func(t): print("A: ", t))
	B.status_changed.connect(func(t): print("B: ", t))
	A.opponent_joined.connect(func(c): print("A joined as ", c))
	B.opponent_joined.connect(func(c): print("B joined as ", c))
	A.opponent_state.connect(func(d): print("A got ", d.moves); got_a.append(d.moves.size()))
	B.opponent_state.connect(func(d): print("B got ", d.moves); got_b.append(d.moves.size()))
	var url := OS.get_environment("URL")
	if url != "":
		for n in [A, B]:
			n.use_custom = true
			n.custom_url = url
			n.custom_user = OS.get_environment("MUSER")
			n.custom_pass = OS.get_environment("MPASS")
	_run()

func _run() -> void:
	var c: String = A.host("w", int(OS.get_environment("BROKER") if OS.get_environment("BROKER") != "" else "0"))
	print("CODE ", c)
	var t0 := Time.get_ticks_msec()
	while A.code == "" or not A.connected:
		await create_timer(0.2).timeout
		if Time.get_ticks_msec() - t0 > 15000:
			print("FAIL host connect"); quit(1); return
	print("host on broker ", A._broker, " code ", Net.pretty(A.code))
	var je: String = B.join(Net.pretty(A.code).to_lower())
	if je != "": print("JOIN ERROR ", je)
	while B.my_color == "" or A.opp_id == "":
		await create_timer(0.2).timeout
		if Time.get_ticks_msec() - t0 > 45000:
			print("FAIL join"); quit(1); return
	A.send_state({"game": 0, "moves": ["e2e4"]})
	await create_timer(2.0).timeout
	B.send_state({"game": 0, "moves": ["e2e4", "e7e5"]})
	await create_timer(2.0).timeout
	if not (1 in got_b and 2 in got_a):
		print("FAIL moves not delivered"); quit(1); return
	print("PASS")
	print("ELAPSED ", (Time.get_ticks_msec() - t0) / 1000.0)
	A.stop(); B.stop()
	await create_timer(0.5).timeout
	print("DONE")
	quit(0)
