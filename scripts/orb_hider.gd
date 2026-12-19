extends SkeletonModifier3D
## Scales single bones after the animation has posed the skeleton. The queen uses it to make
## her two light orbs vanish when she throws them and grow back afterwards: every vertex of an
## orb is bound to its own bone, so a bone scale of 0 hides exactly that orb.

var scales := {}  ## bone index -> scale factor (1 = normal, 0 = gone)

func _process_modification_with_delta(_delta: float) -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	for b in scales:
		var k: float = scales[b]
		if k < 0.999:
			sk.set_bone_pose_scale(b, Vector3.ONE * maxf(k, 0.0001))
