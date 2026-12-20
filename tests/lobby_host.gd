extends SceneTree
## Opens a listed public game and keeps it open for SECS seconds (for lobby screenshots).
const Net = preload("res://scripts/net.gd")
func _initialize() -> void:
	var n = Net.new()
	root.add_child(n)
	n.host(OS.get_environment("COLOR") if OS.get_environment("COLOR") != "" else "w", 0, OS.get_environment("TC"), true, OS.get_environment("NAME") if OS.get_environment("NAME") != "" else "OPERATOR-TEST")
	await create_timer(float(OS.get_environment("SECS")) if OS.get_environment("SECS") != "" else 60.0).timeout
	n.stop()
	await create_timer(0.5).timeout
	quit()
