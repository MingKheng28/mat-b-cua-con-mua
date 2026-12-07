extends RefCounted

const Story = preload("res://logic/Story.gd")

static func read_one(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var outer := JSON.new()
	if outer.parse(file.get_as_text()) != OK:
		return {}
	var record = outer.data
	if typeof(record) != TYPE_DICTIONARY:
		return {}
	var body = record.get("body")
	if typeof(body) != TYPE_STRING or body.sha256_text() != record.get("sha"):
		return {}
	var inner := JSON.new()
	if inner.parse(body) != OK:
		return {}
	var data = inner.data
	if typeof(data) != TYPE_DICTIONARY or typeof(data.get("save")) != TYPE_DICTIONARY:
		return {}
	var seq = data.get("seq")
	if typeof(seq) not in [TYPE_FLOAT, TYPE_INT] or seq < 1 or seq != floor(seq):
		return {}
	return data if Story.from_checkpoint(data.save) != null else {}

static func latest(prefix: String) -> Dictionary:
	var a := read_one(prefix + ".a")
	var b := read_one(prefix + ".b")
	return a if a.get("seq", 0) >= b.get("seq", 0) else b

static func commit(prefix: String, state) -> bool:
	var a := read_one(prefix + ".a")
	var b := read_one(prefix + ".b")
	var target := ".b" if a.get("seq", 0) > b.get("seq", 0) else ".a"
	var seq := maxi(int(a.get("seq", 0)), int(b.get("seq", 0))) + 1
	var body := JSON.stringify({"seq": seq, "save": state.checkpoint()})
	var file := FileAccess.open(prefix + target, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify({"body": body, "sha": body.sha256_text()}))
	file.flush()
	var success := file.get_error() == OK
	file.close()
	return success and read_one(prefix + target).get("seq", 0) == seq