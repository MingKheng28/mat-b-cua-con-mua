extends RefCounted

const ROUTE := ["san", "bep", "gac"]
const MARKERS := ["gau", "cua", "mua"]
const COPY_CHAIN := ["noi_bo", "kiem_am", "chep"]
const ENDINGS := ["PRIVATE", "EXCERPT"]

var cp := 0
var evidence: Dictionary = {}
var p2_solved := false
var copy_step := 0
var topics: Array = []
var ending := ""

func begin(has_player: bool, heard_a: bool, request: bool) -> bool:
	if cp != 0 or not (has_player and heard_a and request):
		return false
	cp = 1
	return true

func solve_route(order: Array) -> bool:
	if cp != 1 or order != ROUTE:
		return false
	cp = 2
	return true

func sample(id: String) -> bool:
	if cp != 2 or id not in MARKERS or evidence.has(id):
		return false
	evidence[id] = true
	if evidence.size() == MARKERS.size():
		cp = 3
	return true

func take_b() -> bool:
	if cp != 3:
		return false
	cp = 4
	return true

func arrange_markers(order: Array) -> bool:
	if cp != 4 or order != MARKERS or p2_solved:
		return false
	p2_solved = true
	return true

func finish_transcript() -> bool:
	if cp != 4 or not p2_solved:
		return false
	cp = 5
	return true

func ask(topic: String) -> bool:
	if cp != 5 or topic not in ["mother", "bag"] or topic in topics:
		return false
	topics.append(topic)
	return true

func acknowledge_consent() -> bool:
	if cp != 5 or topics.is_empty():
		return false
	cp = 6
	return true

func operate(action: String) -> bool:
	if cp != 6 or action != COPY_CHAIN[copy_step]:
		return false
	copy_step += 1
	if copy_step == COPY_CHAIN.size():
		cp = 7
	return true

func choose(which: String) -> Dictionary:
	if cp != 7 or which not in ENDINGS or not ending.is_empty():
		return {}
	ending = which
	var archive := ["Q01"] if which == "EXCERPT" else []
	return {"private_recipient": "HAO", "private_clip": "B_FULL",
		"archive_clips": archive, "archive_has_name": false}

func checkpoint() -> Dictionary:
	# Các thay đổi dở dang được khôi phục từ đầu cảnh tương ứng.
	return {"schema": 1, "cp": cp, "topics": topics.duplicate() if cp >= 6 else []}

static func from_checkpoint(d: Dictionary):
	if d.get("schema") != 1 or typeof(d.get("cp")) not in [TYPE_FLOAT, TYPE_INT]:
		return null
	var raw: float = d.cp
	if raw != floor(raw) or raw < 0 or raw > 7:
		return null
	if typeof(d.get("topics")) != TYPE_ARRAY:
		return null
	var seen: Array = []
	for item in d.topics:
		if item not in ["mother", "bag"] or item in seen:
			return null
		seen.append(item)
	if (raw >= 6) != (not seen.is_empty()):
		return null
	var state = new()
	state.cp = int(raw)
	state.topics = seen
	if state.cp >= 3:
		for id in MARKERS:
			state.evidence[id] = true
	state.p2_solved = state.cp >= 5
	state.copy_step = COPY_CHAIN.size() if state.cp >= 7 else 0
	return state