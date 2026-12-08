extends SceneTree
# In ra mọi khối dài và mảnh để tìm vật nằm sai chỗ trong cảnh.

func _init() -> void:
	var scene: Node = load("res://Main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame
	var world: Node = scene.get("world")
	var found := 0
	for child in world.get_children():
		if child is MultiMeshInstance3D:
			var mm: MultiMesh = (child as MultiMeshInstance3D).multimesh
			for i in mm.instance_count:
				var t: Transform3D = child.global_transform * mm.get_instance_transform(i)
				found += _report(t, mm.mesh)
		elif child is MeshInstance3D:
			found += _report(child.global_transform, (child as MeshInstance3D).mesh)
	print("TỔNG ", found)
	quit(0)

func _report(t: Transform3D, mesh: Mesh) -> int:
	var a: AABB = mesh.get_aabb()
	var lens := [
		t.basis.x.length() * a.size.x,
		t.basis.y.length() * a.size.y,
		t.basis.z.length() * a.size.z,
	]
	var longest := maxf(lens[0], maxf(lens[1], lens[2]))
	var shortest := minf(lens[0], minf(lens[1], lens[2]))
	if longest > 5.0 and shortest < 0.35:
		print("LONG tâm %s | dài %.2f | mảnh %.3f | trục %s" % [str(t.origin), longest, shortest, str(t.basis.z.normalized())])
		return 1
	return 0
