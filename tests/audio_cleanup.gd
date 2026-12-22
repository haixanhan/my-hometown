extends RefCounted


static func drain(tree: SceneTree) -> void:
	var audio := tree.root.get_node("AudioManager")
	audio.set_process(false)
	for child in audio.get_children():
		if child is AudioStreamPlayer:
			child.stop()
	# The dummy mixer runs on wall time even under --fixed-fps.
	for tick in 12:
		await tree.process_frame
		OS.delay_msec(35)
