extends Node
## Bot chơi thật: chỉ phát sự kiện phím và chuột qua Input.parse_input_event.
## Không set cờ, không dịch chuyển người chơi. Dùng để kiểm thử bản Windows.

var main: Node
var dir := ""
var ending := "PRIVATE"
var notes: Array = []
var shots := 0
var t0 := 0
var cp_log: Array = []
var last_cp := -1
var fps_min := 9999.0
var fps_sum := 0.0
var fps_n := 0
var sampled := 0
var low_fps: Array = []
var applied := ""
var threat_seen := {}
var rule_shot := false

func run(target: Node, out_dir: String, which: String, flags := "") -> void:
	main = target
	dir = out_dir
	ending = which
	applied = flags
	DirAccess.make_dir_recursive_absolute(dir)
	t0 = Time.get_ticks_msec()
	await _frames(30)
	await _apply_options(flags.split(",") if flags != "" else [])
	await _new_game()
	await _stage_intro()
	await _stage_ledger()
	await _stage_kitchen()
	await _stage_letter()
	if applied.contains("clip"):
		_note("DỪNG để xuất đoạn gameplay")
		_write_report()
		await _quit_clean()
		return
	await _stage_markers()
	await _stage_phone()
	await _stage_copy()
	await _stage_ending()
	_write_report()
	await _quit_clean()

func _quit_clean() -> void:
	# Thoát giữa lúc âm thanh còn chạy sẽ để lại tài nguyên ở cuối tiến trình.
	main.halt_audio()
	await _frames(6)
	get_tree().quit(0)

# ---------------------------------------------------------------- tiện ích nhập liệu

func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
		sampled += 1
		if sampled < 180:
			continue
		var f := Engine.get_frames_per_second()
		if f > 1.0:
			fps_min = minf(fps_min, f)
			fps_sum += f
			fps_n += 1
			if f < 55.0 and low_fps.size() < 12:
				low_fps.append([(Time.get_ticks_msec() - t0) / 1000.0, f, int(main.story.cp), str(main.modal)])

func _note(s: String) -> void:
	var line := "[%5.1fs] %s" % [(Time.get_ticks_msec() - t0) / 1000.0, s]
	print("BOT ", line)
	notes.append(line)

func _key(code: int, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = code
	ev.keycode = code
	ev.pressed = pressed
	Input.parse_input_event(ev)

func _tap(code: int) -> void:
	_key(code, true)
	await _frames(2)
	_key(code, false)
	await _frames(3)

func _shot(shot_name: String) -> void:
	if applied.contains("noshot"):
		return
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png(dir.path_join(shot_name + ".png"))
	shots += 1
	_note("SHOT " + shot_name)

## Chẩn đoán: vật thể gần nhất theo tia từ điểm ảnh, để biết vệt lạ trong khung hình là gì.
func _probe(tag: String, uvs: Array) -> void:
	var cam: Camera3D = main.player.eyes
	var size: Vector2 = get_viewport().get_visible_rect().size
	for uv: Vector2 in uvs:
		var p := Vector2(uv.x * size.x, uv.y * size.y)
		var from: Vector3 = cam.project_ray_origin(p)
		var dir: Vector3 = cam.project_ray_normal(p)
		var best := 1e9
		var best_name := ""
		var best_point := Vector3.ZERO
		for n: Node in get_tree().root.find_children("*", "MeshInstance3D", true, false):
			var mi: MeshInstance3D = n
			if not mi.is_visible_in_tree():
				continue
			var hit: Variant = (mi.global_transform * mi.get_aabb()).intersects_ray(from, dir)
			if hit == null:
				continue
			var d: float = from.distance_to(hit)
			if d < best:
				best = d
				best_name = str(mi.name)
				best_point = hit
		_note("PROBE %s %s -> %s tại %s (%.2f m)" % [tag, str(uv), best_name, str(best_point), best])

func _look(p: Vector3) -> void:
	var eye: Vector3 = main.player.position + Vector3.UP * 1.55
	var v: Vector3 = p - eye
	var yaw := atan2(-v.x, -v.z)
	var flat := Vector2(v.x, v.z).length()
	await _aim(yaw, clampf(atan2(v.y, flat), -1.2, 1.2))

## Chỉnh hướng cho tới khi trùng khít. Mỗi vòng chờ một khung hình thật,
## vì chuyển động chuột được gộp và áp dụng theo khung hình, không theo khung vật lý.
func _aim(yaw: float, pitch: float) -> void:
	for i in 90:
		var dyaw := wrapf(yaw - float(main.player.rotation.y), -PI, PI)
		var dpitch: float = pitch - float(main.player.pitch)
		if absf(dyaw) < 0.012 and absf(dpitch) < 0.012:
			return
		var ev := InputEventMouseMotion.new()
		var sens: float = main.player.sensitivity
		ev.relative = Vector2(-dyaw / sens, -dpitch / sens)
		Input.parse_input_event(ev)
		await get_tree().process_frame

func _walk_to(p: Vector3, stop := 0.42, timeout := 12.0) -> bool:
	var elapsed := 0.0
	var stuck_t := 0.0
	var last_pos: Vector3 = main.player.position
	_key(KEY_W, true)
	while elapsed < timeout:
		var pos: Vector3 = main.player.position
		var flat := Vector2(p.x - pos.x, p.z - pos.z)
		if flat.length() < stop:
			break
		var yaw := atan2(-flat.x, -flat.y)
		var dyaw := wrapf(yaw - float(main.player.rotation.y), -PI, PI)
		var dpitch: float = -float(main.player.pitch)
		if absf(dyaw) > 0.03 or absf(dpitch) > 0.05:
			var ev := InputEventMouseMotion.new()
			var sens: float = main.player.sensitivity
			ev.relative = Vector2(-dyaw / sens * 0.6, -dpitch / sens * 0.25)
			Input.parse_input_event(ev)
			await get_tree().process_frame
		await _frames(1)
		elapsed += 1.0 / 60.0
		stuck_t += 1.0 / 60.0
		if stuck_t > 2.0:
			stuck_t = 0.0
			if pos.distance_to(last_pos) < 0.25:
				_note("STUCK at %s heading %s" % [str(pos), str(p)])
				_key(KEY_W, false)
				await _tap(KEY_S)
				_key(KEY_W, true)
			last_pos = pos
		if main.horror.stage != 0 and not threat_seen.has(main.horror.stage):
			await _handle_threat()
			_key(KEY_W, true)
	_key(KEY_W, false)
	await _frames(4)
	return elapsed < timeout

func _walk_path(points: Array) -> void:
	for p: Vector3 in points:
		var ok: bool = await _walk_to(p)
		if not ok:
			_note("TIMEOUT toward %s" % str(p))

func _use_at(target: Vector3, stand: Vector3) -> void:
	await _walk_to(stand, 0.3)
	for attempt in 3:
		await _look(target)
		await _frames(4)
		await _tap(KEY_E)
		await _frames(8)
		if main.modal != "":
			return
		var pos: Vector3 = main.player.position
		_note("E chưa mở được (lần %d): đứng %s, cách vật %.2f m" % [attempt + 1, str(pos), pos.distance_to(target)])
		await _walk_to(stand, 0.2, 3.0)

func _find_button(text: String) -> int:
	var buttons: VBoxContainer = main.ui.buttons
	if buttons == null:
		return -2
	var idx := -1
	for i in buttons.get_child_count():
		var b: Button = buttons.get_child(i)
		if b.text.contains(text):
			idx = i
	return idx

func _press(text: String) -> void:
	var idx := _find_button(text)
	if idx < 0:
		return
	var buttons: VBoxContainer = main.ui.buttons
	var current := 0
	for i in buttons.get_child_count():
		var b: Button = buttons.get_child(i)
		if b.has_focus():
			current = i
	var delta := idx - current
	for i in absi(delta):
		await _tap(KEY_DOWN if delta > 0 else KEY_UP)
	await _tap(KEY_ENTER)
	await _frames(6)

func _choose(text: String) -> void:
	var idx := -2
	for attempt in 240:
		idx = _find_button(text)
		if idx >= 0:
			break
		await _frames(1)
	var buttons: VBoxContainer = main.ui.buttons
	if idx < 0:
		if buttons == null:
			_note("MENU_NONE for " + text)
		else:
			var all := ""
			for i in buttons.get_child_count():
				all += "[" + str(buttons.get_child(i).text) + "]"
			_note("MENU_MISS %s in %s" % [text, all])
			for closing: String in ["Khép lại", "Trở lại"]:
				if _find_button(closing) >= 0:
					await _press(closing)
					break
		return
	await _press(text)

func _handle_threat() -> void:
	var st: int = main.horror.stage
	var pending: bool = main.rule_pending
	threat_seen[st] = true
	_note("THREAT stage %d" % st)
	_key(KEY_W, false)
	await _frames(4)
	var figure: Node3D = main.horror.presence
	if figure != null and figure.visible:
		await _look(figure.position + Vector3.UP * 1.15)
	await _frames(3)
	await _shot("kinh_di_%d" % st)
	if applied.contains("probe"):
		_probe("kinh_di_%d" % st, [Vector2(0.785, 0.458), Vector2(0.76, 0.46), Vector2(0.81, 0.46), Vector2(0.785, 0.42), Vector2(0.785, 0.50)])
	if st >= 2:
		await _tap(KEY_Q)
		await _frames(160)
	_note("THREAT handled")
	# Quy tắc của máy ghi hiện ra sau phụ đề của tình huống: chụp lại để chứng minh
	# manh mối vẫn đọc được khi tắt tiếng.
	if pending and not rule_shot:
		rule_shot = true
		for i in 700:
			if not main.rule_pending and main.subtitle_left > 3.0:
				break
			await _frames(1)
		await _frames(4)
		await _shot("quy_tac")

func _track() -> void:
	if main.story.cp != last_cp:
		last_cp = main.story.cp
		cp_log.append([(Time.get_ticks_msec() - t0) / 1000.0, last_cp])
		_note("CP %d" % last_cp)

# ---------------------------------------------------------------- các chặng

func _apply_options(flags: Array) -> void:
	if flags.is_empty():
		return
	await _choose("Âm thanh và điều khiển")
	if flags.has("mute"):
		await _cycle_until("Âm lượng", "volume", 0.0)
	if flags.has("zoom"):
		await _cycle_until("Cỡ chữ", "zoom", 2.0)
	if flags.has("mild"):
		await _cycle_until("Hù nhẹ", "mild", true)
	await _shot("00_tuy_chon")
	await _choose("Trở lại")
	_note("TÙY CHỌN đã áp: %s" % str(flags))

func _cycle_until(prefix: String, key: String, target: Variant) -> void:
	for i in 6:
		# Hồ sơ mới chưa có mục này: đọc khi chưa có khoá sẽ sinh dòng lỗi của engine.
		if main.settings.has_section_key("options", key) and main.settings.get_value("options", key) == target:
			return
		await _choose(prefix)
	_note("TÙY CHỌN %s chưa đạt %s" % [key, str(target)])

func _new_game() -> void:
	await _choose("Bắt đầu đêm mưa")
	if main.modal == "confirm_new":
		await _choose("Bắt đầu lượt mới")
	await _frames(120)
	await _shot("01_mo_dau")
	_track()

func _stage_intro() -> void:
	await _use_at(Vector3(0, 0.99, 6.23), Vector3(0, 0, 7.05))
	await _shot("02_ban_may")
	await _choose("Nghe lời nhắn")
	await _choose("Trở lại chiếc bàn")
	await _choose("Nhấc máy")
	await _choose("Trở lại chiếc bàn")
	await _choose("Cất máy")
	await _frames(60)
	_track()
	await _walk_path([Vector3(1.8, 0, 7.05), Vector3(2.6, 0, 5.2), Vector3(3.2, 0, 3.4)])
	await _look(Vector3(0, 3.2, -6.0))
	await _frames(20)
	await _shot("03_san")

func _stage_ledger() -> void:
	await _walk_path([Vector3(3.2, 0, 7.3), Vector3(4.8, 0, 7.3), Vector3(4.8, 0, 0.4), Vector3(4.8, 0, -5.9), Vector3(-1.68, 0, -6.4), Vector3(-2.45, 0, -7.95)])
	await _shot("04_phong_truc")
	await _use_at(Vector3(-2.55, 4.04, -8.79), Vector3(-2.45, 3.18, -7.95))
	await _choose("Đặt thẻ   ·   Sân")
	await _choose("Đặt thẻ   ·   Bếp")
	await _choose("Đặt thẻ   ·   Gác")
	await _choose("Đối chiếu ba thẻ")
	await _choose("Khép lại")
	await _frames(40)
	_track()

func _stage_kitchen() -> void:
	await _walk_path([Vector3(-1.68, 0, -6.4), Vector3(4.8, 0, -6.4), Vector3(4.8, 0, -5.7), Vector3(4.8, 0, 0.5), Vector3(4.8, 0, 7.3), Vector3(3.2, 0, 7.3), Vector3(2.6, 0, 5.2), Vector3(-3.6, 0, 2.8), Vector3(-4.4, 0, 0.6), Vector3(-5.3, 0, -2.9)])
	await _shot("05_bep")
	await _use_at(Vector3(-5.62, 1.09, -3.78), Vector3(-5.3, 0, -2.9))
	await _choose("Rời vật")
	await _use_at(Vector3(-3.95, 1.18, -4.38), Vector3(-3.9, 0, -3.3))
	await _choose("Rời vật")
	await _use_at(Vector3(-2.64, 1.36, -3.40), Vector3(-2.64, 0, -2.5))
	await _choose("Rời vật")
	await _frames(40)
	_track()

func _stage_letter() -> void:
	await _walk_path([Vector3(-3.6, 0, 2.8), Vector3(2.6, 0, 5.2), Vector3(3.2, 0, 7.3), Vector3(4.8, 0, 7.3), Vector3(4.8, 0, 0.4)])
	await _shot("06_cau_thang")
	await _walk_to(Vector3(4.4, 0, 0.0), 0.3)
	await _shot("07_chieu_nghi")
	await _use_at(Vector3(3.4, 2.19, -0.03), Vector3(4.4, 1.57, 0.0))
	await _choose("Cất cuộn B")
	await _frames(40)
	_track()

func _stage_markers() -> void:
	await _walk_path([Vector3(4.8, 0, -0.9), Vector3(4.8, 0, -5.9), Vector3(-1.68, 0, -6.4), Vector3(-1.68, 0, -7.45), Vector3(-1.9, 0, -7.75)])
	# Đứng lùi trong phòng để khung hình thấy cả bàn trực, đầu băng và lịch.
	await _look(Vector3(-1.45, 4.05, -8.9))
	await _frames(6)
	await _shot("08_phong_truc_lai")
	await _use_at(Vector3(-0.85, 4.17, -8.74), Vector3(-0.9, 3.18, -7.95))
	await _choose("Đặt thẻ   ·   Gáo")
	await _choose("Đặt thẻ   ·   Cửa")
	await _choose("Đặt thẻ   ·   Mưa sát mái")
	await _choose("Đối chiếu ba thẻ")
	for i in 3:
		await _choose("Đọc tiếp")
	await _choose("Ghi vào sổ và gọi Hảo")
	await _frames(40)
	_track()

func _stage_phone() -> void:
	await _walk_path([Vector3(-1.68, 0, -6.5), Vector3(4.4, 0, -6.5), Vector3(4.4, 0, -7.9)])
	await _shot("09_hien")
	await _use_at(Vector3(4.4, 4.08, -8.82), Vector3(4.4, 3.18, -7.9))
	await _choose("Hỏi về mẹ")
	await _choose("Tiếp tục cuộc gọi")
	await _choose("Hỏi về chiếc túi")
	await _choose("Tiếp tục cuộc gọi")
	await _choose("Hỏi Hảo muốn dùng băng thế nào")
	await _choose("Đã nghe")
	await _frames(40)
	_track()

func _stage_copy() -> void:
	await _walk_path([Vector3(4.4, 0, -6.5), Vector3(-1.68, 0, -6.5), Vector3(-0.9, 0, -7.95)])
	await _use_at(Vector3(-0.85, 4.17, -8.74), Vector3(-0.9, 3.18, -7.95))
	await _choose("NỘI BỘ")
	await _choose("KIỂM ÂM")
	await _choose("CHÉP")
	await _frames(30)
	_track()
	await _choose("Nghe thử câu trích Q01")
	await _frames(60)
	await _choose("Chỉ gửi bản đầy đủ cho Hảo" if ending == "PRIVATE" else "Gửi Hảo và lưu một câu vô danh")
	await _choose("Xác nhận và mang bì xuống sân")
	await _frames(60)

func _stage_ending() -> void:
	await _walk_path([Vector3(-1.68, 0, -6.5), Vector3(4.8, 0, -6.4), Vector3(4.8, 0, -5.7), Vector3(4.8, 0, 0.5), Vector3(4.8, 0, 7.3), Vector3(2.0, 0, 7.3), Vector3(0, 0, 7.05)])
	await _shot("10_ve_san")
	await _use_at(Vector3(0, 0.99, 6.23), Vector3(0, 0, 7.05))
	await _frames(60)
	await _shot("11_ket_thuc")
	await _choose("Bấm dừng máy")
	await _frames(40)
	await _shot("12_credits")
	_note("ENDING %s" % str(main.story.ending))
	await _choose("Về màn hình chính")

func _write_report() -> void:
	var f := FileAccess.open(dir.path_join("bao_cao.txt"), FileAccess.WRITE)
	f.store_line("Bot chơi thật — Mặt B của cơn mưa")
	f.store_line("Kết thúc yêu cầu: " + ending)
	f.store_line("Kết thúc đạt được: " + str(main.story.ending))
	f.store_line("Tùy chọn áp trước khi chơi: " + (applied if applied != "" else "(mặc định)"))
	f.store_line("Âm lượng: %.2f | Cỡ chữ: %.2f | Hù nhẹ: %s" % [
		float(main.settings.get_value("options", "volume", .82)),
		float(main.settings.get_value("options", "zoom", 1.0)),
		str(main.horror.mild)])
	f.store_line("Số lần bị đẩy lùi: " + str(main.horror.caught_count))
	f.store_line("FPS thấp nhất: %.1f, trung bình: %.1f" % [fps_min, fps_sum / maxf(1.0, fps_n)])
	f.store_line("Khung hình dưới 55 fps (giây, fps, cp, màn): " + str(low_fps))
	f.store_line("Mốc chặng (giây, cp): " + str(cp_log))
	f.store_line("Ảnh: " + str(shots))
	f.store_line("--- nhật ký ---")
	for line: String in notes:
		f.store_line(line)
	f.close()
