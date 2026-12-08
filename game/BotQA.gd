extends "res://Bot.gd"
## Kiểm thử độ bền: đáp sai rồi sửa, nghe lại, hủy, đi ngược về sân, thoát rồi tiếp tục.
## Vẫn chỉ dùng phím và chuột thật qua Input.parse_input_event.

func run_qa(target: Node, out_dir: String) -> void:
	main = target
	dir = out_dir
	ending = "QA"
	DirAccess.make_dir_recursive_absolute(dir)
	t0 = Time.get_ticks_msec()
	await _frames(30)
	await _choose("Bắt đầu đêm mưa")
	if main.modal == "confirm_new":
		await _choose("Bắt đầu lượt mới")
	await _frames(120)
	_track()
	await _stage_intro()
	await _walk_path([Vector3(3.2, 0, 7.3), Vector3(4.8, 0, 7.3), Vector3(4.8, 0, 0.4), Vector3(4.8, 0, -5.9), Vector3(-1.68, 0, -6.4), Vector3(-2.45, 0, -7.95)])
	await _use_at(Vector3(-2.55, 4.04, -8.79), Vector3(-2.45, 3.18, -7.95))
	# Đáp sai có chủ đích: Gác, Bếp, Sân.
	await _choose("Đặt thẻ   ·   Gác")
	await _choose("Đặt thẻ   ·   Bếp")
	await _choose("Đặt thẻ   ·   Sân")
	await _choose("Đối chiếu ba thẻ")
	_note("ĐÁP SAI: cp=%d, màn=%s" % [int(main.story.cp), str(main.modal)])
	await _shot("qa_01_dap_sai")
	# Gợi ý ba mức vẫn mở được sau khi sai.
	for i in 3:
		await _choose("Đọc chứng cứ / gợi ý")
	await _shot("qa_02_goi_y")
	# Sửa lại cho đúng.
	for i in 3:
		await _choose("Nhấc thẻ cuối ra")
	await _choose("Đặt thẻ   ·   Sân")
	await _choose("Đặt thẻ   ·   Bếp")
	await _choose("Đặt thẻ   ·   Gác")
	await _choose("Đối chiếu ba thẻ")
	await _choose("Khép lại")
	_track()
	_note("SỬA ĐÚNG: cp=%d" % int(main.story.cp))
	# Đi ngược về sân rồi mới xuống bếp: thứ tự đi không làm hỏng trạng thái.
	await _walk_path([Vector3(-1.68, 0, -6.4), Vector3(4.8, 0, -6.4), Vector3(4.8, 0, -5.7), Vector3(4.8, 0, 0.5), Vector3(4.8, 0, 7.3), Vector3(3.2, 0, 7.3), Vector3(2.6, 0, 5.2), Vector3(0, 0, 7.05)])
	_note("ĐI NGƯỢC: cp=%d, vị trí=%s" % [int(main.story.cp), str(main.player.position)])
	await _shot("qa_03_ve_san")
	await _walk_path([Vector3(-3.6, 0, 2.8), Vector3(-4.4, 0, 0.6), Vector3(-5.3, 0, -2.9)])
	await _use_at(Vector3(-5.62, 1.09, -3.78), Vector3(-5.3, 0, -2.9))
	await _choose("Nghe lại tiếng vật")
	await _choose("Nghe An nhận xét")
	await _choose("Rời vật")
	_note("NGHE LẠI rồi hủy: cp=%d" % int(main.story.cp))
	# Mất tiêu điểm rồi lấy lại như khi alt-tab: chuột phải được khoá lại để nhìn quanh.
	get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	await _frames(10)
	_note("MẤT TIÊU ĐIỂM: chuột=%d, màn=%s" % [Input.mouse_mode, str(main.modal)])
	get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	await _frames(6)
	_note("LẤY LẠI TIÊU ĐIỂM: chuột=%d (2 là đã khoá)" % Input.mouse_mode)
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	Input.parse_input_event(click)
	await _frames(6)
	_note("BẤM CHUỘT KHI CHUỘT LỎNG: chuột=%d (2 là đã khoá)" % Input.mouse_mode)
	await _use_at(Vector3(-3.95, 1.18, -4.38), Vector3(-3.9, 0, -3.3))
	await _choose("Rời vật")
	await _use_at(Vector3(-2.64, 1.36, -3.40), Vector3(-2.64, 0, -2.5))
	await _choose("Rời vật")
	_track()
	# Thoát về màn hình chính rồi tiếp tục từ điểm lưu.
	await _frames(30)
	await _tap(KEY_ESCAPE)
	await _frames(20)
	_note("TẠM DỪNG: màn=%s" % str(main.modal))
	await _choose("Về màn hình chính")
	await _frames(40)
	await _shot("qa_04_man_chinh")
	await _choose("Tiếp tục")
	await _frames(120)
	_note("TIẾP TỤC: cp=%d, vị trí=%s, màn=%s" % [int(main.story.cp), str(main.player.position), str(main.modal)])
	await _shot("qa_05_tiep_tuc")
	# Bản lưu hỏng: làm hỏng ô mới nhất rồi tiếp tục lại, phải quay về ô còn lại.
	var slots = main.Slots
	var prefix := "user://ben_dau"
	var sa: Dictionary = slots.read_one(prefix + ".a")
	var sb: Dictionary = slots.read_one(prefix + ".b")
	_note("LƯU: a=%s b=%s" % [str(sa.get("seq", 0)), str(sb.get("seq", 0))])
	_corrupt(prefix + (".a" if int(sa.get("seq", 0)) >= int(sb.get("seq", 0)) else ".b"))
	await _frames(20)
	await _tap(KEY_ESCAPE)
	await _frames(20)
	await _choose("Về màn hình chính")
	await _frames(40)
	_note("MỘT Ô HỎNG: màn=%s, nút=%s" % [str(main.modal), _menu_text()])
	await _shot("qa_06_luu_hoi_mot_o")
	if _find_button("Tiếp tục") >= 0:
		await _choose("Tiếp tục")
		await _frames(120)
		_note("TIẾP TỤC SAU HỎNG: cp=%d, vị trí=%s, màn=%s" % [int(main.story.cp), str(main.player.position), str(main.modal)])
		await _shot("qa_07_tiep_tuc_sau_hoi")
	else:
		_note("MỘT Ô HỎNG: không có nút Tiếp tục")
	# Cả hai ô đều hỏng: màn hình chính không được có nút Tiếp tục và vẫn chơi mới được.
	_corrupt(prefix + ".a")
	_corrupt(prefix + ".b")
	await _frames(20)
	await _tap(KEY_ESCAPE)
	await _frames(20)
	await _choose("Về màn hình chính")
	await _frames(40)
	_note("HAI Ô HỎNG: màn=%s, nút=%s" % [str(main.modal), _menu_text()])
	await _shot("qa_08_hai_o_hoi")
	await _choose("Bắt đầu đêm mưa")
	if main.modal == "confirm_new":
		await _choose("Bắt đầu lượt mới")
	await _frames(90)
	_note("CHƠI MỚI SAU HỎNG: cp=%d, màn=%s" % [int(main.story.cp), str(main.modal)])
	await _shot("qa_09_choi_moi_sau_hoi")
	_write_report()
	main.halt_audio()
	await _frames(6)
	get_tree().quit(0)

func _corrupt(path: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		_note("KHÔNG MỞ ĐƯỢC " + path)
		return
	f.store_string("{\"body\":\"rac\",\"sha\":\"0\"}")
	f.close()
	_note("LÀM HỎNG " + path)

func _menu_text() -> String:
	var buttons: VBoxContainer = main.ui.buttons
	if buttons == null:
		return "(không có menu)"
	var all := ""
	for i in buttons.get_child_count():
		all += "[" + str(buttons.get_child(i).text) + "]"
	return all
