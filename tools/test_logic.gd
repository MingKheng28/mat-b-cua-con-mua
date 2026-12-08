extends SceneTree
## Kiểm thử lõi trạng thái và lưu/khôi phục. Chạy:
## godot --headless --path game --script ../tools/test_logic.gd

const Story = preload("res://logic/Story.gd")
const SlotStore = preload("res://logic/SlotStore.gd")

var passed := 0
var failed := 0

func check(label: String, ok: bool) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		print("FAIL  ", label)

func walk_to(target: int) -> RefCounted:
	var s = Story.new()
	s.begin(true, true, true)
	if target >= 2:
		s.solve_route(Story.ROUTE)
	if target >= 3:
		for id: String in Story.MARKERS:
			s.sample(id)
	if target >= 4:
		s.take_b()
	if target >= 5:
		s.arrange_markers(Story.MARKERS)
		s.finish_transcript()
	if target >= 6:
		s.ask("mother")
		s.acknowledge_consent()
	if target >= 7:
		for step: String in Story.COPY_CHAIN:
			s.operate(step)
	return s

func _init() -> void:
	# --- begin
	var s = Story.new()
	check("begin từ chối khi thiếu máy", not s.begin(false, true, true))
	check("begin từ chối khi chưa nghe mặt A", not s.begin(true, false, true))
	check("begin từ chối khi chưa có yêu cầu", not s.begin(true, true, false))
	check("begin nhận khi đủ ba điều kiện", s.begin(true, true, true) and s.cp == 1)
	check("begin lặp lại bị từ chối", not s.begin(true, true, true))

	# --- tuyến kiểm đếm
	check("tuyến sai thứ tự 1", not s.solve_route(["gac", "bep", "san"]) and s.cp == 1)
	check("tuyến sai thứ tự 2", not s.solve_route(["san", "gac", "bep"]) and s.cp == 1)
	check("tuyến thiếu thẻ", not s.solve_route(["san", "bep"]) and s.cp == 1)
	check("tuyến đúng", s.solve_route(Story.ROUTE) and s.cp == 2)
	check("tuyến giải lại bị từ chối", not s.solve_route(Story.ROUTE) and s.cp == 2)

	# --- ba mẫu hiện trường
	check("mẫu lạ bị từ chối", not s.sample("san") and s.cp == 2)
	check("mẫu lấy không theo thứ tự vẫn nhận", s.sample("mua") and s.cp == 2)
	check("mẫu lặp lại bị từ chối", not s.sample("mua"))
	check("mẫu thứ hai", s.sample("gau") and s.cp == 2)
	check("mẫu thứ ba lên CP3", s.sample("cua") and s.cp == 3)
	check("mẫu sau CP3 bị từ chối", not s.sample("gau") and s.cp == 3)

	# --- cuộn B và ba mốc
	check("lấy cuộn B sớm bị từ chối", not walk_to(2).take_b())
	check("lấy cuộn B", s.take_b() and s.cp == 4)
	check("lấy cuộn B lặp lại bị từ chối", not s.take_b())
	check("mốc sai thứ tự", not s.arrange_markers(["gau", "mua", "cua"]))
	check("chưa giải mốc thì không đọc tiếp", not walk_to(4).finish_transcript())
	check("mốc đúng", s.arrange_markers(Story.MARKERS))
	check("mốc giải lại bị từ chối", not s.arrange_markers(Story.MARKERS))
	check("đọc tiếp lên CP5", s.finish_transcript() and s.cp == 5)

	# --- cuộc gọi
	check("hỏi chủ đề lạ", not s.ask("other"))
	check("hỏi về mẹ", s.ask("mother"))
	check("hỏi lại chủ đề cũ", not s.ask("mother"))
	check("hỏi về chiếc túi", s.ask("bag"))
	check("xác nhận khi chưa hỏi gì", not Story.new().acknowledge_consent())
	check("xác nhận lên CP6", s.acknowledge_consent() and s.cp == 6)

	# --- chép băng
	check("thao tác sai thứ tự", not s.operate("chep"))
	check("nội bộ", s.operate("noi_bo"))
	check("thao tác lặp", not s.operate("noi_bo"))
	check("kiểm âm", s.operate("kiem_am"))
	check("chép lên CP7", s.operate("chep") and s.cp == 7)
	check("thao tác thừa", not s.operate("chep") and s.cp == 7)

	# --- hai kết
	check("chọn kết khi chưa tới CP7", Story.new().choose("PRIVATE").is_empty())
	check("kết lạ bị từ chối", s.choose("OTHER").is_empty())
	var priv: Dictionary = s.choose("PRIVATE")
	check("kết riêng không lưu trích", priv.get("archive_clips", []) == [] and s.ending == "PRIVATE")
	check("chọn lại kết bị từ chối", s.choose("EXCERPT").is_empty() and s.ending == "PRIVATE")
	var ex = walk_to(7)
	var pub: Dictionary = ex.choose("EXCERPT")
	check("kết trích lưu Q01", pub.get("archive_clips", []) == ["Q01"] and ex.ending == "EXCERPT")

	# --- điểm lưu
	for target: int in range(0, 8):
		var state = Story.new() if target == 0 else walk_to(target)
		var back = Story.from_checkpoint(state.checkpoint())
		check("lưu rồi khôi phục CP%d" % target, back != null and back.cp == target)
	check("khôi phục CP3 có đủ ba mẫu", Story.from_checkpoint(walk_to(3).checkpoint()).evidence.size() == 3)
	check("khôi phục CP7 đã giải mốc", Story.from_checkpoint(walk_to(7).checkpoint()).p2_solved)
	check("schema sai", Story.from_checkpoint({"schema": 2, "cp": 3, "topics": []}) == null)
	check("thiếu schema", Story.from_checkpoint({"cp": 3, "topics": []}) == null)
	check("cp quá lớn", Story.from_checkpoint({"schema": 1, "cp": 8, "topics": []}) == null)
	check("cp âm", Story.from_checkpoint({"schema": 1, "cp": -1, "topics": []}) == null)
	check("cp không nguyên", Story.from_checkpoint({"schema": 1, "cp": 2.5, "topics": []}) == null)
	check("cp sai kiểu", Story.from_checkpoint({"schema": 1, "cp": "3", "topics": []}) == null)
	check("topics sai kiểu", Story.from_checkpoint({"schema": 1, "cp": 3, "topics": {}}) == null)
	check("topics có mục lạ", Story.from_checkpoint({"schema": 1, "cp": 6, "topics": ["other"]}) == null)
	check("topics lặp", Story.from_checkpoint({"schema": 1, "cp": 6, "topics": ["mother", "mother"]}) == null)
	check("CP6 thiếu topics", Story.from_checkpoint({"schema": 1, "cp": 6, "topics": []}) == null)
	check("CP5 thừa topics", Story.from_checkpoint({"schema": 1, "cp": 5, "topics": ["mother"]}) == null)

	# --- lưu xuống đĩa
	var prefix := "user://test_logic/slot"
	DirAccess.make_dir_recursive_absolute("user://test_logic")
	for ext: String in [".a", ".b"]:
		if FileAccess.file_exists(prefix + ext):
			DirAccess.remove_absolute(prefix + ext)
	check("không có bản lưu thì rỗng", SlotStore.latest(prefix).is_empty())
	check("ghi CP2", SlotStore.commit(prefix, walk_to(2)))
	check("đọc lại CP2", int(SlotStore.latest(prefix).save.cp) == 2)
	check("ghi CP5 đè sang khe còn lại", SlotStore.commit(prefix, walk_to(5)))
	check("đọc lại CP5", int(SlotStore.latest(prefix).save.cp) == 5)
	check("số thứ tự tăng", int(SlotStore.latest(prefix).seq) == 2)
	check("ghi CP7", SlotStore.commit(prefix, walk_to(7)))
	check("đọc lại CP7", int(SlotStore.latest(prefix).save.cp) == 7)

	# --- bản lưu hỏng
	var newest := prefix + (".b" if FileAccess.file_exists(prefix + ".b") and int(SlotStore.read_one(prefix + ".b").get("seq", 0)) == 3 else ".a")
	var keep := FileAccess.open(newest, FileAccess.READ).get_as_text()
	var f := FileAccess.open(newest, FileAccess.WRITE)
	f.store_string(keep.substr(0, keep.length() / 2))
	f.close()
	check("bản lưu cắt cụt không đọc được", SlotStore.read_one(newest).is_empty())
	check("vẫn còn bản lưu cũ hợp lệ", int(SlotStore.latest(prefix).save.cp) == 5)
	f = FileAccess.open(newest, FileAccess.WRITE)
	f.store_string("{\"body\": \"{}\", \"sha\": \"sai\"}")
	f.close()
	check("sai chữ ký bị từ chối", SlotStore.read_one(newest).is_empty())
	f = FileAccess.open(newest, FileAccess.WRITE)
	f.store_string("không phải json")
	f.close()
	check("rác không phải json", SlotStore.read_one(newest).is_empty())
	f = FileAccess.open(newest, FileAccess.WRITE)
	f.store_string("[1,2,3]")
	f.close()
	check("json không phải từ điển", SlotStore.read_one(newest).is_empty())
	var other := prefix + (".a" if newest.ends_with(".a") == false else ".b")
	f = FileAccess.open(other, FileAccess.WRITE)
	f.store_string("{\"body\": \"{\\\"seq\\\": 9, \\\"save\\\": {\\\"schema\\\": 1, \\\"cp\\\": 99, \\\"topics\\\": []}}\", \"sha\": \"x\"}")
	f.close()
	check("cả hai khe hỏng thì rỗng, không lỗi", SlotStore.latest(prefix).is_empty())
	check("ghi lại được sau khi hỏng", SlotStore.commit(prefix, walk_to(3)))
	check("đọc lại CP3", int(SlotStore.latest(prefix).save.cp) == 3)

	print("LÕI: %d đạt, %d hỏng" % [passed, failed])
	quit(0 if failed == 0 else 1)
