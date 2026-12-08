extends Node3D
## Máy ghi là mỏ neo của mối đe dọa.
## Khi máy đang ghi, nó phát lại tiếng của chỗ vừa đi qua. Nếu tiếng phát ra ở nơi không có nguồn,
## An phải dừng máy (phím "tape") hoặc lùi về vùng sáng. Để mặc thì hiện diện tiến lại và đẩy An lùi về chỗ sáng.

signal caught

## Chỗ hiện diện đứng ở điềm báo đầu: giữa bếp, dưới bóng đèn, ngay trước cửa có chốt.
const OMEN_POS := Vector3(-4.3, 0.05, -3.4)

var main: Node
var world: Node
var player: Node
var recording := true
var presence: Node3D
var ghost: AudioStreamPlayer3D
var stage := 0
var timer := 0.0
var calm := 0.0
var cooldown := 8.0
var restart := 0.0
var in_light := false
var last_safe := Vector3(0, 0.05, 7.5)
var omen_done := false
var stair_done := false
var room_done := false
var mild := false
var caught_count := 0

func setup(m: Node) -> void:
	main = m
	world = m.world
	player = m.player
	presence = _build_presence()
	presence.visible = false
	add_child(presence)
	ghost = AudioStreamPlayer3D.new()
	ghost.unit_size = 7.0
	ghost.max_distance = 45.0
	ghost.volume_db = -1.0
	add_child(ghost)

func _build_presence() -> Node3D:
	var root := Node3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#0a0e10")
	mat.roughness = 0.9
	var body := MeshInstance3D.new()
	var coat := CylinderMesh.new()
	coat.top_radius = 0.19
	coat.bottom_radius = 0.36
	coat.height = 1.40
	body.mesh = coat
	body.material_override = mat
	body.position.y = 0.70
	root.add_child(body)
	var head := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.15
	ball.height = 0.30
	head.mesh = ball
	head.material_override = mat
	head.position.y = 1.55
	root.add_child(head)
	var hood := MeshInstance3D.new()
	var cap := CylinderMesh.new()
	cap.top_radius = 0.16
	cap.bottom_radius = 0.23
	cap.height = 0.24
	hood.mesh = cap
	hood.material_override = mat
	hood.position = Vector3(0, 1.63, 0.03)
	root.add_child(hood)
	var brim := MeshInstance3D.new()
	var edge := BoxMesh.new()
	edge.size = Vector3(0.34, 0.03, 0.16)
	brim.mesh = edge
	brim.material_override = mat
	brim.position = Vector3(0, 1.70, 0.12)
	root.add_child(brim)
	# Quầng sáng lạnh đặt bên trong thân: mặt ngoài của bóng vẫn đen, còn sàn và tường
	# quanh nó sáng lên, nên bóng luôn thành hình bóng rõ kể cả ở chỗ tối.
	var glow := OmniLight3D.new()
	glow.light_color = Color("#8fb4c4")
	glow.light_energy = 0.8
	glow.omni_range = 3.4
	glow.shadow_enabled = false
	glow.position = Vector3(0, 1.25, 0)
	root.add_child(glow)
	return root

func _face() -> void:
	var d: Vector3 = player.position - presence.position
	if Vector2(d.x, d.z).length() > 0.01:
		presence.rotation.y = atan2(d.x, d.z)

func sync(cp: int) -> void:
	omen_done = cp >= 2
	stair_done = cp >= 4
	room_done = cp >= 5
	stage = 0
	timer = 0.0
	calm = 0.0
	cooldown = 6.0
	recording = true
	presence.visible = false
	world.set_room_disturbed(cp >= 5)
	world.room_lamp.light_energy = 2.9
	world.room_lamp.light_color = Color("#ffc98c")
	world.landing_lamp.light_energy = 1.7

func set_recording(on: bool, auto := false) -> void:
	recording = on
	restart = 22.0
	main.play_sound("click" if on else "copy", main.foley_player, -11)
	if on:
		main.caption("[Máy ghi tự quay lại. Mô tơ kêu đều.]" if auto else "[An bật máy ghi.]", 3.2)
	else:
		main.caption("[An bấm dừng. Tiếng mô tơ tắt hẳn.]", 3.2)
	main.refresh()

func _near_light() -> bool:
	for l: Dictionary in world.safe_lights:
		var p: Vector3 = l["pos"]
		var flat := Vector2(player.position.x - p.x, player.position.z - p.z).length()
		if flat < float(l["radius"]) and absf(player.position.y + 1.0 - p.y) < 2.7:
			return true
	return false

func _play(id: String, pos: Vector3) -> void:
	ghost.stream = main.audio_asset(id)
	ghost.position = pos
	ghost.play()

func _process(dt: float) -> void:
	if main.modal != "" or not player.active:
		return
	in_light = _near_light()
	if in_light:
		last_safe = player.position
	if cooldown > 0.0:
		cooldown -= dt
	if not recording:
		restart -= dt
		if restart <= 0.0:
			set_recording(true, true)
	match stage:
		0:
			_check_triggers()
		1:
			_tick_omen(dt)
		2:
			_tick_threat(dt, 0.85, 7.5)
		3:
			_tick_threat(dt, 0.95, 6.0)

func _check_triggers() -> void:
	if cooldown > 0.0:
		return
	var cp: int = main.story.cp
	var p: Vector3 = player.position
	# Điềm báo chỉ nổ ra khi An đang ở sân, phía nam bếp, trong khoảng nhìn rõ bóng trong bếp.
	var d_omen: float = p.distance_to(OMEN_POS)
	if not omen_done and cp >= 1 and p.y < 1.2 and p.z > -4.2 and d_omen > 4.0 and d_omen < 9.0:
		_start_omen()
	elif not stair_done and cp == 3 and p.x > 3.4 and p.y > 1.15 and p.y < 2.85:
		_start_stair()
	elif not room_done and cp >= 4 and p.y > 3.0 and p.distance_to(Vector3(-1.6, 3.18, -7.9)) < 2.3:
		_start_room()

func _start_omen() -> void:
	omen_done = true
	stage = 1
	timer = 5.5
	_play("gau", Vector3(-4.3, 1.2, -3.3))
	main.caption("[Máy ghi phát lại tiếng gáo — nhưng chiếc gáo vẫn treo trên tường bếp.]", 5.5)
	if not mild:
		presence.position = OMEN_POS
		presence.visible = true
		_face()
	main.teach_rule()

func _tick_omen(dt: float) -> void:
	timer -= dt
	if timer <= 0.0:
		presence.visible = false
		stage = 0
		cooldown = 12.0

func _start_stair() -> void:
	stair_done = true
	stage = 3
	timer = 0.0
	calm = 0.0
	_play("step", player.position + Vector3(0.0, -1.2, 2.4))
	main.caption("[Tiếng bước vọng lên từ dưới chân. An đang leo một mình.]", 5.5)
	if not mild:
		presence.position = Vector3(4.8, 3.18, -6.0)
		presence.visible = true
		_face()
	world.landing_lamp.light_energy = 0.2
	main.teach_rule()

func _start_room() -> void:
	room_done = true
	stage = 2
	timer = 0.0
	calm = 0.0
	world.set_room_disturbed(true)
	world.room_lamp.light_energy = 0.6
	world.room_lamp.light_color = Color("#9fc0c8")
	_play("cua", Vector3(4.4, 3.6, -8.6))
	main.caption("[Phòng trực không còn như lúc An rời đi. Tiếng chốt cửa phát ra từ phía hiên.]", 6.0)
	if not mild:
		presence.position = Vector3(-3.35, 3.18, -8.85)
		presence.visible = true
		_face()
	main.teach_rule()

func _tick_threat(dt: float, speed: float, reach: float) -> void:
	timer += dt
	if mild:
		if timer > 4.0:
			_withdraw()
		return
	if not recording or in_light:
		calm += dt
		if calm > 2.2:
			_withdraw()
		return
	calm = 0.0
	if not presence.visible:
		return
	var to: Vector3 = player.position - presence.position
	to.y = 0.0
	var d: float = to.length()
	if d < 1.25 or timer > reach * 3.0:
		_catch()
		return
	if d < reach:
		presence.position += to.normalized() * speed * dt
	_face()

func _withdraw() -> void:
	presence.visible = false
	stage = 0
	calm = 0.0
	timer = 0.0
	cooldown = 14.0
	world.landing_lamp.light_energy = 1.7
	main.caption("[Máy ngừng. Tiếng bước tắt dần. Đèn chiếu nghỉ sáng lại.]", 4.5)
	main.refresh()

func _catch() -> void:
	caught_count += 1
	presence.visible = false
	stage = 0
	calm = 0.0
	timer = 0.0
	cooldown = 16.0
	world.landing_lamp.light_energy = 1.7
	player.position = last_safe
	player.velocity = Vector3.ZERO
	main.play_sound("chair", main.foley_player, -8)
	main.caption("[An lùi về vùng sáng. Máy ghi vẫn chạy — bấm " + main.binding("tape") + " để dừng máy.]", 6.5)
	caught.emit()
