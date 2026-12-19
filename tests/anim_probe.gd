extends SceneTree
## Samples the "Attack" clip of every piece: weapon tip height and barrel pitch per frame.
func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	await process_frame
	var Piece = load("res://scripts/piece.gd")
	for t in ["P", "B", "R", "Q", "N", "K"]:
		var p = Piece.new()
		root.add_child(p)
		p.setup(t, "w")
		await process_frame
		var bone: String = p.WEAPON[t][0]
		var bi: int = p.skel.find_bone(bone)
		var line := ""
		p.anim.play("Attack", 0.0)
		for f in range(0, 37, 1):
			p.anim.seek(f / 30.0, true)
			p.anim.advance(0.0)
			p.skel.force_update_all_bone_transforms()
			var tip: Vector3 = p.weapon_tip()
			var org: Vector3 = p.skel.global_transform * p.skel.get_bone_global_pose(bi).origin
			var d := tip - org
			var pitch := rad_to_deg(atan2(d.y, Vector2(d.x, d.z).length())) if d.length() > 0.01 else 0.0
			line += "%d:%.2f/%+.0f " % [f, tip.y, pitch]
		print(t, " ", line)
		p.queue_free()
	quit()
