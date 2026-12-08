extends Node

# Harness QA: chụp các góc cố định từ camera người chơi (không dùng làm bằng chứng đã chơi).
# Chạy: Mat_B.exe -- --shots=<thư mục> [--shotset=co-ban]

var main: Node
var dir := ""
var points: Array = []

func run(target: Node, out_dir: String, set_name: String) -> void:
	main = target
	dir = out_dir
	DirAccess.make_dir_recursive_absolute(dir)
	points = _points(set_name)
	main.modal = ""
	main.ui.clear_panel()
	main.player.active = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	await get_tree().process_frame
	await get_tree().process_frame
	for entry in points:
		var pos: Vector3 = entry[0]
		var look: Vector3 = entry[1]
		main.player.position = pos
		main.player.velocity = Vector3.ZERO
		main.player.aim(look - (pos + Vector3.UP * 1.55))
		for i in 6:
			await get_tree().physics_frame
		await RenderingServer.frame_post_draw
		var shot: Image = get_viewport().get_texture().get_image()
		shot.save_png(dir.path_join(str(entry[2]) + ".png"))
		print("SHOT ", entry[2])
	await get_tree().create_timer(0.2).timeout
	get_tree().quit(0)

func _points(set_name: String) -> Array:
	match set_name:
		"co-ban":
			return [
				[Vector3(0, .04, 7.58), Vector3(0, 1.0, 6.2), "A_san_ban_may"],
				[Vector3(0, .04, 7.58), Vector3(0, 2.6, -6.0), "B_san_nhin_len"],
				[Vector3(-3.0, .04, 2.0), Vector3(-5.6, 1.1, -4.0), "C_bep"],
				[Vector3(-4.8, .04, -2.6), Vector3(-5.6, 1.1, -4.0), "D_bep_gan"],
				[Vector3(2.2, .04, 3.2), Vector3(4.8, 1.6, 0.0), "E_cau_thang"],
				[Vector3(4.8, 1.6, 0.0), Vector3(3.4, 2.1, -0.1), "F_chieu_nghi"],
				[Vector3(-1.6, 3.18, -6.4), Vector3(-0.85, 4.1, -8.8), "G_phong_truc"],
				[Vector3(4.3, 3.18, -7.5), Vector3(4.4, 4.05, -8.8), "H_hien"],
				[Vector3(-6.5, .04, 5.5), Vector3(0, 2.5, -4.0), "I_san_goc_trai"],
				[Vector3(5.5, .04, 6.0), Vector3(0, 3.0, -6.0), "J_san_goc_phai"],
			]
	return []
