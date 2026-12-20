extends SceneTree
func _init():
	var ok := 0
	var miss := []
	for l in FileAccess.get_file_as_string(OS.get_environment("VLINES")).split("\n", false):
		if ResourceLoader.exists("res://assets/voice/%s.wav" % l.strip_edges().md5_text()):
			ok += 1
		else:
			miss.append(l)
	print("VOICE ok=%d missing=%s" % [ok, miss])
	quit()
