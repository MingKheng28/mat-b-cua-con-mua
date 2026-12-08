extends Node3D

# Dựng khu tập thể Bến Dâu bằng hình khối thật: tường chừa ô cửa, cửa chớp, lan can gạch,
# mái tôn lợn sóng, cột có bệ. Không dùng mảng ảnh dán lên mặt đứng.

var materials: Dictionary = {}
var batches: Dictionary = {}
var targets: Dictionary = {}
var target_names: Dictionary = {}
var anchors: Dictionary = {}
var safe_lights: Array = []
var chair: Node3D
var room_lamp: OmniLight3D
var landing_lamp: OmniLight3D
var disturb: Array = []
var envelope: MeshInstance3D
var evidence_paper: MeshInstance3D
var rain_mesh: MultiMeshInstance3D
var kitchen_door: Node3D
var dipper: Node3D
var rng := RandomNumberGenerator.new()
var unit_cube := BoxMesh.new()
var unit_sphere := SphereMesh.new()
var unit_cyl := CylinderMesh.new()
var environment: Environment

# ---------------------------------------------------------------- vật liệu

func pbr(id: String, tex: String, tint: String, scale: float, rough := 1.0, metal := 0.0) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(tint)
	m.albedo_texture = load("res://art/t/%s_albedo.jpg" % tex)
	m.normal_enabled = true
	m.normal_texture = load("res://art/t/%s_normal.png" % tex)
	m.normal_scale = 1.15
	m.roughness_texture = load("res://art/t/%s_rough.jpg" % tex)
	m.roughness = rough
	m.metallic = metal
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * scale
	materials[id] = m

func flat(id: String, tint: String, rough := 0.8, metal := 0.0, glow := 0.0) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(tint)
	m.roughness = rough
	m.metallic = metal
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = Color(tint)
		m.emission_energy_multiplier = glow
	materials[id] = m

func build_materials() -> void:
	pbr("wall_out", "plaster", "#cfc4a6", 0.33)
	pbr("wall_in", "plaster", "#ded6c0", 0.42)
	pbr("wall_band", "plaster", "#4d6658", 0.33, 0.85)
	pbr("concrete", "concrete", "#b9bdb4", 0.38)
	pbr("floor", "terrazzo", "#a9b3ac", 0.55, 0.62)
	pbr("brick", "brick", "#b98a72", 0.52)
	pbr("tin", "tin", "#9aa09c", 0.45, 0.75, 0.55)
	pbr("shutter", "shutter", "#6f8b7a", 0.55)
	pbr("wood", "shutter", "#9c8266", 0.8)
	pbr("wood_dark", "shutter", "#4a3d33", 0.8)
	flat("metal", "#5d666a", 0.45, 0.45)
	flat("enamel", "#a9a698", 0.3, 0.0)
	flat("recorder", "#8f9384", 0.55, 0.1)
	flat("rust", "#6d4a38", 0.72, 0.35)
	flat("glass", "#0b1216", 0.12, 0.2)
	flat("dark", "#151b1f", 0.95)
	var wet := StandardMaterial3D.new()
	wet.albedo_color = Color(0.09, 0.14, 0.17, 0.62)
	wet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wet.roughness = 0.07
	wet.metallic = 0.0
	wet.metallic_specular = 0.9
	wet.emission_enabled = true
	wet.emission = Color("#0d181e")
	wet.emission_energy_multiplier = 0.5
	materials["water"] = wet
	flat("ink", "#182021", 0.45)
	flat("paper", "#d9cba8", 0.85)
	flat("clay", "#8a5a44", 0.85)
	flat("coat", "#b7a57b", 0.7)
	flat("city", "#121a1f", 0.95)
	flat("shirt", "#3b4b61", 0.85)
	flat("red", "#8c2f2a", 0.6)
	flat("bulb", "#ffd9a0", 0.4, 0.0, 1.5)
	flat("tube", "#d8f2ee", 0.4, 0.0, 2.6)
	flat("windowlit", "#e0a35f", 0.5, 0.0, 1.5)
	flat("windowdim", "#4d5f5c", 0.5, 0.0, 0.42)

# ---------------------------------------------------------------- hình học

func batch(kind: String, id: String, pos: Vector3, size: Vector3, rot := Vector3.ZERO) -> void:
	var key := kind + "/" + id
	if not batches.has(key):
		batches[key] = []
	batches[key].append(Transform3D(Basis.from_euler(rot) * Basis.from_scale(size), pos))

func box(pos: Vector3, size: Vector3, id: String, rot := Vector3.ZERO) -> void:
	batch("c", id, pos, size, rot)

func oval(pos: Vector3, size: Vector3, id: String) -> void:
	batch("s", id, pos, size)

func cyl(pos: Vector3, radius: float, height: float, id: String, rot := Vector3.ZERO) -> void:
	batch("y", id, pos, Vector3(radius * 2.0, height, radius * 2.0), rot)

func collide(pos: Vector3, size: Vector3, rot := Vector3.ZERO) -> void:
	var body := StaticBody3D.new()
	var hit := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	hit.shape = shape
	body.add_child(hit)
	body.position = pos
	body.rotation = rot
	add_child(body)

func solid(pos: Vector3, size: Vector3, id: String) -> void:
	box(pos, size, id)
	collide(pos, size)

func rod(a: Vector3, b: Vector3, width: float, id: String) -> void:
	var delta := b - a
	var up := Vector3.UP if absf(delta.normalized().dot(Vector3.UP)) < 0.98 else Vector3.RIGHT
	var bas := Basis.looking_at(delta.normalized(), up)
	var key := "c/" + id
	if not batches.has(key):
		batches[key] = []
	batches[key].append(Transform3D(bas * Basis.from_scale(Vector3(width, width, delta.length())), (a + b) / 2.0))

func finish_batches() -> void:
	for key: String in batches:
		var parts := key.split("/")
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = unit_cube if parts[0] == "c" else (unit_sphere if parts[0] == "s" else unit_cyl)
		mm.instance_count = batches[key].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, batches[key][i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = materials[parts[1]]
		if parts[1] in ["glass", "water", "dark", "windowlit", "windowdim", "bulb", "tube"]:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
	batches.clear()

func individual(pos: Vector3, size: Vector3, id: String, host: Node3D) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = unit_cube
	n.material_override = materials[id]
	n.position = pos
	n.scale = size
	host.add_child(n)
	return n

func text3(s: String, pos: Vector3, size: float, col := Color("#e8dfbd"), yaw := 0.0) -> void:
	var label := Label3D.new()
	label.text = s
	label.font_size = 52
	label.pixel_size = size / 52.0
	label.modulate = col
	label.outline_size = 0
	label.position = pos
	label.rotation.y = yaw
	add_child(label)

func interactable(id: String, label: String, pos: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	body.position = pos
	body.set_meta("action_id", id)
	body.collision_layer = 2
	add_child(body)
	targets[id] = pos
	target_names[id] = label

func light(pos: Vector3, color: Color, power: float, reach: float, shadow := false, safe := false) -> OmniLight3D:
	var lamp := OmniLight3D.new()
	lamp.position = pos
	lamp.light_color = color
	lamp.light_energy = power
	lamp.omni_range = reach
	lamp.shadow_enabled = shadow
	lamp.omni_attenuation = 1.25
	lamp.light_volumetric_fog_energy = 1.4
	lamp.shadow_blur = 1.6
	add_child(lamp)
	if safe:
		safe_lights.append({"pos": pos, "radius": reach * 0.62})
	return lamp

func tube_light(pos: Vector3, yaw: float, energy: float) -> SpotLight3D:
	var lamp := SpotLight3D.new()
	lamp.position = pos
	lamp.rotation = Vector3(-PI / 2.0, yaw, 0)
	lamp.light_color = Color("#cfe9e2")
	lamp.light_energy = energy
	lamp.spot_range = 6.5
	lamp.spot_angle = 62
	lamp.spot_attenuation = 1.1
	lamp.shadow_enabled = true
	lamp.light_volumetric_fog_energy = 2.0
	add_child(lamp)
	return lamp

# ---------------------------------------------------------------- mô-đun kiến trúc

func _seg(origin: Vector3, along: Vector3, a: float, b: float, y0: float, y1: float, thick: float, id: String) -> void:
	if b - a < 0.01 or y1 - y0 < 0.01:
		return
	var mid := origin + along * ((a + b) / 2.0)
	mid.y = (y0 + y1) / 2.0
	var size := Vector3(b - a, y1 - y0, thick) if absf(along.x) > 0.5 else Vector3(thick, y1 - y0, b - a)
	box(mid, size, id)

## Tường dọc theo trục, chừa ô cửa thật. openings: [tâm dọc, rộng, y dưới, y trên]
func wall_line(origin: Vector3, along: Vector3, length: float, y0: float, y1: float, thick: float, openings: Array, id: String) -> void:
	var cuts := openings.duplicate()
	cuts.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var cursor := 0.0
	for o: Array in cuts:
		var c: float = o[0]
		var w: float = o[1]
		var left := c - w / 2.0
		if left > cursor + 0.01:
			_seg(origin, along, cursor, left, y0, y1, thick, id)
		if o[2] > y0 + 0.01:
			_seg(origin, along, left, c + w / 2.0, y0, o[2], thick, id)
		if o[3] < y1 - 0.01:
			_seg(origin, along, left, c + w / 2.0, o[3], y1, thick, id)
		cursor = c + w / 2.0
	if cursor < length - 0.01:
		_seg(origin, along, cursor, length, y0, y1, thick, id)

## Cửa sổ lõm: khung, kính lùi sâu, bệ, cánh chớp mở hé.
func window_unit(center: Vector3, normal: Vector3, w: float, h: float, lit: String, open_ratio := 0.55) -> void:
	var right := normal.cross(Vector3.UP).normalized()
	var bas := Basis(Vector3.UP.cross(normal).normalized(), Vector3.UP, normal)
	var r := bas.get_euler()
	var depth := 0.16
	var pane := center - normal * depth
	box(pane, Vector3(w, h, 0.04), lit, r)
	box(pane - normal * 0.08, Vector3(w, h, 0.04), "dark", r)
	var ft := 0.07
	box(center + right * (w / 2.0), Vector3(ft, h + ft, 0.10), "shutter", r)
	box(center - right * (w / 2.0), Vector3(ft, h + ft, 0.10), "shutter", r)
	box(center + Vector3.UP * (h / 2.0), Vector3(w + ft, ft, 0.10), "shutter", r)
	box(center - Vector3.UP * (h / 2.0), Vector3(w + ft, ft, 0.10), "shutter", r)
	box(center, Vector3(0.045, h, 0.07), "shutter", r)
	box(center + Vector3.UP * 0.08, Vector3(w, 0.045, 0.07), "shutter", r)
	box(center - Vector3.UP * (h / 2.0 + 0.06) + normal * 0.10, Vector3(w + 0.28, 0.08, 0.26), "concrete", r)
	box(center + Vector3.UP * (h / 2.0 + 0.09) + normal * 0.05, Vector3(w + 0.22, 0.07, 0.16), "concrete", r)
	var slat_count := 7
	for side: float in [-1.0, 1.0]:
		var hinge := center + right * side * (w / 2.0 + 0.02) + normal * 0.06
		var leaf_w := w * 0.5
		var swing := side * (0.25 + open_ratio * 1.05)
		var leaf_dir := (right * side).rotated(Vector3.UP, -swing)
		var leaf_mid := hinge + leaf_dir * (leaf_w / 2.0)
		var leaf_r := Basis(leaf_dir, Vector3.UP, leaf_dir.cross(Vector3.UP).normalized()).get_euler()
		box(leaf_mid, Vector3(leaf_w, 0.05, 0.035), "shutter", leaf_r)
		box(leaf_mid + Vector3.UP * (h / 2.0 - 0.02), Vector3(leaf_w, 0.05, 0.035), "shutter", leaf_r)
		box(leaf_mid - Vector3.UP * (h / 2.0 - 0.02), Vector3(leaf_w, 0.05, 0.035), "shutter", leaf_r)
		for i in slat_count:
			var t := (i + 0.5) / slat_count
			var y := lerpf(-h / 2.0 + 0.08, h / 2.0 - 0.08, t)
			box(leaf_mid + Vector3.UP * y, Vector3(leaf_w - 0.04, 0.035, 0.075), "shutter", leaf_r)

## Lan can gạch thông gió: khung bê tông và các ô gạch đặt cách nhau.
func lattice_rail(a: Vector3, b: Vector3, height: float, id := "brick") -> void:
	var delta := b - a
	var length := delta.length()
	var dir := delta.normalized()
	var right := dir.cross(Vector3.UP).normalized()
	var bas := Basis(dir, Vector3.UP, right)
	var r := bas.get_euler()
	var mid := (a + b) / 2.0
	box(mid + Vector3.UP * (height - 0.05), Vector3(length, 0.10, 0.22), "concrete", r)
	box(mid + Vector3.UP * 0.06, Vector3(length, 0.12, 0.22), "concrete", r)
	var cells := int(length / 0.34)
	var step := length / maxf(cells, 1.0)
	for i in cells:
		var p := a + dir * (step * (i + 0.5))
		for row in 3:
			var y := 0.20 + (height - 0.34) * (row + 0.5) / 3.0
			box(p + Vector3.UP * y, Vector3(step * 0.44, (height - 0.34) / 3.0 * 0.62, 0.11), id, r)
			box(p + Vector3.UP * y + right * 0.0, Vector3(step * 0.9, 0.035, 0.12), id, r)
	box(mid + Vector3.UP * (height / 2.0), Vector3(length, 0.03, 0.02), "dark", r)

## Mái tôn lợn sóng có gờ sóng thật, máng nước và ống thoát.
## along_x = true khi mái dốc về phía trục X: sóng chạy dọc X, mép thấp nằm ở low_side.
func tin_roof(center: Vector3, size: Vector2, euler: Vector3, id := "tin", along_x := false, low_side := 1.0) -> void:
	var bas := Basis.from_euler(euler)
	var span := size.y if along_x else size.x
	var run := size.x if along_x else size.y
	var ridges := int(span / 0.16)
	for i in ridges:
		var t := (i + 0.5) / ridges
		var along := lerpf(-span / 2.0, span / 2.0, t)
		if along_x:
			batch("c", id, center + bas * Vector3(0, 0.035, along), Vector3(run, 0.07, 0.075), bas.get_euler())
		else:
			batch("c", id, center + bas * Vector3(along, 0.035, 0), Vector3(0.075, 0.07, run), bas.get_euler())
	batch("c", id, center, Vector3(size.x, 0.04, size.y), bas.get_euler())
	if along_x:
		batch("c", "metal", center + bas * Vector3(low_side * size.x / 2.0, -0.02, 0), Vector3(0.10, 0.09, size.y), bas.get_euler())
	else:
		batch("c", "metal", center + bas * Vector3(0, -0.02, low_side * size.y / 2.0), Vector3(size.x, 0.09, 0.10), bas.get_euler())

func door_frame(center: Vector3, normal: Vector3, w: float, h: float, id := "shutter") -> void:
	var right := normal.cross(Vector3.UP).normalized()
	var r := Basis(Vector3.UP.cross(normal).normalized(), Vector3.UP, normal).get_euler()
	box(center + right * (w / 2.0), Vector3(0.08, h, 0.14), id, r)
	box(center - right * (w / 2.0), Vector3(0.08, h, 0.14), id, r)
	box(center + Vector3.UP * (h / 2.0), Vector3(w + 0.08, 0.09, 0.14), id, r)
	box(center - Vector3.UP * (h / 2.0) + normal * 0.02, Vector3(w + 0.10, 0.06, 0.22), "concrete", r)

func column(pos: Vector3, height: float, width := 0.24, solid := true) -> void:
	box(pos + Vector3.UP * (height / 2.0), Vector3(width, height, width), "concrete")
	box(pos + Vector3.UP * 0.10, Vector3(width + 0.14, 0.20, width + 0.14), "concrete")
	box(pos + Vector3.UP * (height - 0.12), Vector3(width + 0.18, 0.24, width + 0.18), "concrete")
	if solid:
		collide(pos + Vector3.UP * (height / 2.0), Vector3(width, height, width))

func potted(pos: Vector3, s: float) -> void:
	cyl(pos + Vector3(0, 0.17, 0) * s, 0.17 * s, 0.34 * s, "clay")
	cyl(pos + Vector3(0, 0.35, 0) * s, 0.185 * s, 0.05 * s, "clay")
	for i in 9:
		var a := i * TAU / 9.0 + rng.randf() * 0.6
		var lift := rng.randf_range(0.22, 0.55)
		var p := pos + Vector3(0, 0.34, 0) * s + Vector3(cos(a) * 0.15, lift, sin(a) * 0.15) * s
		leaf_spray(p, (0.36 + rng.randf() * 0.18) * s, a)

func leaf_spray(pos: Vector3, size: float, yaw: float) -> void:
	var n := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(size, size * 0.7)
	n.mesh = q
	n.material_override = atlas("leaf", true)
	n.position = pos
	n.rotation = Vector3(-0.35 + rng.randf() * 0.6, yaw, rng.randf_range(-0.4, 0.4))
	add_child(n)

func atlas(id: String, alpha := false) -> StandardMaterial3D:
	if materials.has("atlas_" + id):
		return materials["atlas_" + id]
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load("res://art/" + id + (".png" if alpha else ".jpg"))
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.85
	if alpha:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mat.alpha_scissor_threshold = 0.5
	materials["atlas_" + id] = mat
	return mat

func cloth(pos: Vector3, w: float, h: float, seed_id: int) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var folds := 6
	for x in folds:
		for uv: Vector2 in [Vector2(x, 0), Vector2(x, 1), Vector2(x + 1, 1), Vector2(x, 0), Vector2(x + 1, 1), Vector2(x + 1, 0)]:
			var t: float = uv.x / folds
			var bottom: float = uv.y
			st.set_uv(Vector2(t, bottom))
			st.add_vertex(Vector3(t * w, -bottom * (h + 0.03 * sin(uv.x + seed_id)) - 0.04 * sin(t * PI), sin(uv.x * 2.4 + seed_id) * (0.02 + bottom * 0.08) + bottom * 0.09))
	st.generate_normals()
	var node := MeshInstance3D.new()
	node.mesh = st.commit()
	node.material_override = atlas(["ao_hoa", "khan", "vai_cham"][seed_id % 3])
	node.position = pos
	add_child(node)

# ---------------------------------------------------------------- môi trường

func build_environment() -> void:
	environment = Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("#0a1119")
	sky_mat.sky_horizon_color = Color("#1d2930")
	sky_mat.ground_horizon_color = Color("#18222a")
	sky_mat.ground_bottom_color = Color("#0a0f13")
	sky_mat.sun_angle_max = 0.0
	sky_mat.sky_curve = 0.35
	sky.sky_material = sky_mat
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#5d7384")
	environment.ambient_light_energy = 1.75
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	environment.tonemap_exposure = 1.35
	environment.fog_enabled = true
	environment.fog_light_color = Color("#22323a")
	environment.fog_density = 0.011
	environment.fog_sky_affect = 0.6
	environment.volumetric_fog_enabled = true
	environment.volumetric_fog_density = 0.016
	environment.volumetric_fog_albedo = Color("#9fb4be")
	environment.volumetric_fog_emission = Color("#0a1116")
	environment.volumetric_fog_length = 48.0
	environment.volumetric_fog_ambient_inject = 0.4
	environment.ssao_enabled = true
	environment.ssao_intensity = 2.2
	environment.ssao_radius = 1.1
	environment.ssil_enabled = true
	environment.ssil_intensity = 0.7
	environment.ssr_enabled = true
	environment.ssr_max_steps = 48
	environment.ssr_fade_in = 0.2
	environment.ssr_fade_out = 2.0
	environment.glow_enabled = true
	environment.glow_intensity = 0.55
	environment.glow_bloom = 0.08
	environment.glow_hdr_threshold = 1.1
	environment.adjustment_enabled = true
	environment.adjustment_contrast = 1.02
	environment.adjustment_saturation = 0.92
	var we := WorldEnvironment.new()
	we.environment = environment
	add_child(we)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-58, -32, 0)
	moon.light_color = Color("#8ea6b8")
	moon.light_energy = 0.9
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 42.0
	moon.light_volumetric_fog_energy = 0.35
	add_child(moon)
	var probe := ReflectionProbe.new()
	probe.size = Vector3(21, 9, 24)
	probe.position = Vector3(0, 3.6, 0.5)
	probe.update_mode = ReflectionProbe.UPDATE_ONCE
	probe.intensity = 0.7
	add_child(probe)
	# Đèn nền lạnh từ phố ngoài cổng và trời, giữ hình khối đọc được trong bóng tối
	light(Vector3(0.0, 4.9, 9.6), Color("#a9c6d6"), 2.4, 14.0)
	light(Vector3(-0.5, 7.4, 1.5), Color("#6d8ea2"), 1.3, 17.0)
	light(Vector3(-1.4, 5.35, -8.15), Color("#ffd7a8"), 0.95, 5.2)
	light(Vector3(4.6, 4.9, -6.6), Color("#9fb8c4"), 0.8, 6.0)

# ---------------------------------------------------------------- dựng cảnh

func setup() -> void:
	rng.seed = 19982012
	unit_sphere.radial_segments = 18
	unit_sphere.rings = 9
	unit_cyl.radial_segments = 16
	unit_cyl.rings = 1
	unit_cyl.height = 1.0
	build_materials()
	build_environment()
	build_courtyard()
	build_wings()
	build_north()
	build_south()
	build_gallery()
	build_room()
	build_stairs()
	build_kitchen()
	build_props()
	build_notes()
	build_disturb()
	finish_batches()
	make_rain()

func build_courtyard() -> void:
	solid(Vector3(0, -0.15, 0), Vector3(28, 0.30, 26), "floor")
	# Vũng nước đọng trên nền gạch.
	for p: Array in [[2.6, 4.6, 1.9, 1.2], [-2.9, 3.6, 1.5, 1.0], [1.2, -2.2, 2.3, 1.3], [5.6, 2.6, 1.4, 1.7], [-5.4, 6.6, 1.8, 1.1], [0.6, 8.1, 2.2, 0.9], [-6.6, 1.0, 1.2, 1.5]]:
		var q := Vector3(p[0], 0.006, p[1])
		var s := Vector3(p[2], 0.012, p[3])
		box(q, s, "water")
		box(q + Vector3(0.28, 0, 0.22), Vector3(s.x * 0.55, 0.012, s.z * 0.6), "water")
	# Bể nước chung có thành và nắp.
	box(Vector3(-1.55, 0.39, 1.1), Vector3(2.1, 0.78, 1.43), "concrete")
	box(Vector3(-1.55, 0.80, 1.1), Vector3(2.16, 0.10, 1.48), "concrete")
	box(Vector3(-1.55, 0.855, 1.1), Vector3(1.89, 0.013, 1.21), "water")
	for side: float in [-1.0, 1.0]:
		box(Vector3(-1.55 + side * 1.0, 0.90, 1.1), Vector3(0.14, 0.10, 1.48), "concrete")
		box(Vector3(-1.55, 0.90, 1.1 + side * 0.67), Vector3(2.16, 0.10, 0.14), "concrete")
	cyl(Vector3(-2.35, 0.98, 1.62), 0.06, 0.30, "rust")
	collide(Vector3(-1.55, 0.45, 1.1), Vector3(2.16, 0.92, 1.48))
	# Loa phát thanh của dãy nhà trên cột sân.
	cyl(Vector3(3.9, 2.6, 7.9), 0.075, 5.2, "concrete")
	cyl(Vector3(3.9, 5.15, 7.9), 0.11, 0.12, "metal")
	box(Vector3(3.62, 4.86, 7.9), Vector3(0.46, 0.30, 0.34), "metal")
	cyl(Vector3(3.62, 4.86, 8.08), 0.14, 0.03, "shutter", Vector3(PI / 2.0, 0, 0))
	for i in 3:
		rod(Vector3(3.9, 5.1, 7.9), Vector3(3.9 - i * 0.02, 6.3, 7.9 + 0.0), 0.012, "metal")
	# Dây điện và dây phơi.
	for j in 2:
		var z: float = -0.30 + j * 2.6
		rod(Vector3(-7.7, 4.2, z), Vector3(7.65, 4.8, z + 0.8), 0.018, "metal")
		for k in 6:
			var x: float = -6.2 + k * 1.70
			cloth(Vector3(x, 4.23 + 0.39 * k / 6.0, z + 0.14 + k * 0.09), 0.58 + rng.randf() * 0.25, 0.64 + 0.14 * (k % 3), k + j)
	rod(Vector3(-8.2, 6.1, 9.0), Vector3(8.2, 6.0, 9.0), 0.014, "metal")
	rod(Vector3(-8.2, 6.3, 8.7), Vector3(8.2, 6.25, 8.7), 0.014, "metal")
	# Cây to ở góc sân.
	rod(Vector3(-6.25, 0, 3.85), Vector3(-6.4, 5.9, 3.92), 0.28, "wood_dark")
	cyl(Vector3(-6.25, 0.12, 3.85), 0.34, 0.24, "brick")
	for i in 20:
		var ang := rng.randf() * TAU
		var top := Vector3(-6.35 + cos(ang) * rng.randf_range(0.5, 2.6), rng.randf_range(4.6, 6.4), 3.8 + sin(ang) * 2.2)
		rod(Vector3(-6.35, 3.2, 3.85), top, 0.09, "wood_dark")
		for k in 3:
			leaf_spray(top + Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.1, 0.4), rng.randf_range(-0.5, 0.5)), 2.2 + rng.randf() * 0.8, rng.randf() * TAU)
	for pt: Vector3 in [Vector3(1.75, 0, 4.0), Vector3(-7, 0, -1.6), Vector3(-6.4, 0, 6.4), Vector3(1.7, 3.14, -6.0), Vector3(-6.6, 3.14, -6.4), Vector3(7.3, 0, 6.9), Vector3(-7.2, 0, 8.2)]:
		potted(pt, 1.05)
	# Bàn giao máy dưới mái hiên.
	bench(0, 0, 6.25, 1.75, 0.75)
	box(Vector3(0, 0.87, 6.22), Vector3(0.42, 0.13, 0.26), "recorder")
	box(Vector3(0, 0.942, 6.22), Vector3(0.30, 0.02, 0.17), "ink")
	for dx: float in [-0.08, 0.08]:
		cyl(Vector3(dx, 0.958, 6.22), 0.035, 0.014, "metal")
	box(Vector3(0.55, 0.86, 6.22), Vector3(0.16, 0.02, 0.10), "ink")
	box(Vector3(0.55, 0.875, 6.22), Vector3(0.13, 0.012, 0.085), "glass")
	interactable("intro", "Nhấc máy nghe", Vector3(0, 0.99, 6.23), Vector3(0.82, 0.40, 0.55))
	interactable("intro_phone", "Mở tin nhắn của Hảo", Vector3(0.55, 0.93, 6.22), Vector3(0.42, 0.24, 0.34))
	text3("DÃY B   /   BẾN DÂU", Vector3(-0.7, 2.28, 9.25), 0.25, Color("#d7c7a9"), PI)
	anchors["spawn"] = Vector3(0, 0.04, 7.58)

func bench(x: float, y: float, z: float, width: float, depth: float) -> void:
	box(Vector3(x, y + 0.76, z), Vector3(width, 0.095, depth), "wood")
	box(Vector3(x, y + 0.70, z), Vector3(width - 0.06, 0.05, depth - 0.06), "wood_dark")
	for dx: float in [-1.0, 1.0]:
		for dz: float in [-1.0, 1.0]:
			box(Vector3(x + dx * (width / 2.0 - 0.10), y + 0.37, z + dz * (depth / 2.0 - 0.09)), Vector3(0.074, 0.74, 0.074), "wood_dark")
	collide(Vector3(x, y + 0.70, z), Vector3(width, 0.24, depth))

func build_wings() -> void:
	for side: float in [-1.0, 1.0]:
		var x_in: float = side * 8.275
		var normal := Vector3(-side, 0, 0)
		# Thân tường chịu lực nằm lùi phía sau lớp mặt đứng.
		collide(Vector3(side * 8.95, 3.25, 0), Vector3(0.60, 6.5, 20.4))
		box(Vector3(side * 8.95, 3.25, 0), Vector3(0.60, 6.5, 20.4), "dark")
		var openings: Array = []
		var bay_centers: Array = []
		for j in 7:
			var zc: float = -8.7 + j * 2.9 + 1.45
			bay_centers.append(zc)
			var is_door := j in [1, 4]
			if is_door:
				openings.append([zc + 10.2, 1.10, 0.0, 2.25])
			else:
				openings.append([zc + 10.2, 1.36, 0.92, 2.22])
			openings.append([zc + 10.2, 1.36, 4.08, 5.44])
		wall_line(Vector3(x_in, 0, -10.2), Vector3(0, 0, 1), 20.4, 0.0, 6.5, 0.34, openings, "wall_out")
		box(Vector3(x_in - side * 0.19, 0.62, 0), Vector3(0.03, 1.24, 20.4), "wall_band")
		for zc: float in bay_centers:
			var j := bay_centers.find(zc)
			var is_door := j in [1, 4]
			var center_low := Vector3(x_in, 1.57, zc)
			var center_up := Vector3(x_in, 4.76, zc)
			if is_door:
				door_frame(Vector3(x_in, 1.13, zc), normal, 1.10, 2.25)
				box(Vector3(x_in - side * 0.12, 1.10, zc), Vector3(0.06, 2.18, 1.02), "shutter")
				box(Vector3(x_in - side * 0.08, 1.02, zc + 0.36), Vector3(0.05, 0.05, 0.14), "metal")
			else:
				window_unit(center_low, normal, 1.36, 1.30, "windowdim" if j % 3 else "windowlit", 0.5 + 0.3 * (j % 2))
			window_unit(center_up, normal, 1.36, 1.36, "windowlit" if j in [2, 5] else "windowdim", 0.35 + 0.4 * (j % 3))
		for j in 8:
			var zcol: float = -8.7 + j * 2.9
			column(Vector3(side * 7.70, 0, zcol), 3.0)
			box(Vector3(x_in - side * 0.20, 3.25, zcol), Vector3(0.10, 6.5, 0.34), "concrete")
		box(Vector3(side * 8.02, 3.04, 0), Vector3(2.5, 0.20, 20.6), "concrete")
		box(Vector3(side * 7.92, 3.16, 0), Vector3(2.7, 0.06, 20.6), "concrete")
		tin_roof(Vector3(side * 8.15, 6.62, 0), Vector2(2.6, 20.9), Vector3(0, 0, side * 0.08), "tin", true, -side)
		tin_roof(Vector3(side * 6.62, 3.06, 0.0), Vector2(0.95, 20.4), Vector3(0, 0, side * 0.22), "tin", true, -side)
		# Ống thoát nước chạy dọc mặt đứng.
		for zz: float in [-5.8, 2.9]:
			cyl(Vector3(x_in - side * 0.24, 3.2, zz), 0.055, 6.4, "rust")
			box(Vector3(x_in - side * 0.24, 3.05, zz), Vector3(0.16, 0.10, 0.16), "metal")
		anchors["wing_left_door" if side < 0 else "wing_right_door"] = Vector3(x_in - side * 0.6, 0, bay_centers[1])

func build_north() -> void:
	collide(Vector3(0, 3.6, -10.2), Vector3(23, 7.2, 0.5))
	box(Vector3(0, 3.6, -10.2), Vector3(23, 7.2, 0.5), "dark")
	var openings: Array = []
	for i in 8:
		openings.append([-8.6 + i * 2.45 + 11.5, 1.34, 4.08, 5.42])
	for i in 4:
		openings.append([-7.2 + i * 4.9 + 11.5, 1.20, 0.95, 2.20])
	wall_line(Vector3(-11.5, 0, -9.83), Vector3(1, 0, 0), 23.0, 0.0, 7.2, 0.30, openings, "wall_out")
	for i in 8:
		window_unit(Vector3(-8.6 + i * 2.45, 4.75, -9.83), Vector3(0, 0, 1), 1.34, 1.34, "windowlit" if i in [2, 6] else "windowdim", 0.3 + 0.2 * (i % 3))
	for i in 4:
		window_unit(Vector3(-7.2 + i * 4.9, 1.58, -9.83), Vector3(0, 0, 1), 1.20, 1.25, "windowdim", 0.6)
	box(Vector3(0, 0.62, -9.66), Vector3(23, 1.24, 0.03), "wall_band")
	for x: float in [-9.3, -5.0, 0.0, 5.0, 9.3]:
		box(Vector3(x, 3.6, -9.72), Vector3(0.34, 7.2, 0.14), "concrete")
	box(Vector3(0, 6.9, -9.70), Vector3(23, 0.30, 0.30), "concrete")
	tin_roof(Vector3(0, 7.32, -9.3), Vector2(23.4, 1.5), Vector3(0.10, 0, 0))

func build_south() -> void:
	collide(Vector3(0, 1.9, 9.6), Vector3(19, 3.8, 0.4))
	box(Vector3(0, 1.9, 9.6), Vector3(19, 3.8, 0.4), "dark")
	var openings: Array = [[4.2, 1.5, 0.0, 2.35], [9.2, 1.1, 0.0, 2.25], [14.6, 1.1, 0.0, 2.25]]
	wall_line(Vector3(-9.5, 0, 9.3), Vector3(1, 0, 0), 19.0, 0.0, 3.8, 0.30, openings, "wall_out")
	box(Vector3(0, 0.62, 9.13), Vector3(19, 1.24, 0.03), "wall_band")
	door_frame(Vector3(-5.3, 1.18, 9.3), Vector3(0, 0, -1), 1.5, 2.35)
	box(Vector3(-5.3, 1.15, 9.42), Vector3(1.42, 2.26, 0.06), "shutter")
	box(Vector3(-5.3, 1.15, 9.38), Vector3(0.05, 2.26, 0.05), "metal")
	for x: float in [-0.3, 5.1]:
		door_frame(Vector3(x, 1.13, 9.3), Vector3(0, 0, -1), 1.1, 2.25)
		box(Vector3(x, 1.10, 9.42), Vector3(1.02, 2.18, 0.06), "shutter")
		box(Vector3(x + 0.36, 1.02, 9.36), Vector3(0.05, 0.05, 0.14), "metal")
	for x: float in [-9.3, -7.4, 1.6, 3.2, 6.8, 9.3]:
		box(Vector3(x, 1.9, 9.16), Vector3(0.32, 3.8, 0.14), "concrete")
	box(Vector3(0, 3.72, 9.12), Vector3(19, 0.24, 0.30), "concrete")
	lattice_rail(Vector3(-8.9, 3.86, 9.2), Vector3(8.9, 3.86, 9.2), 0.62)
	box(Vector3(-0.7, 2.28, 9.12), Vector3(3.4, 0.52, 0.06), "wall_in")
	text3("DÃY B   /   BẾN DÂU", Vector3(-0.7, 2.28, 9.07), 0.25, Color("#3d4a3f"), PI)
	tin_roof(Vector3(0, 4.02, 9.0), Vector2(19.4, 1.2), Vector3(-0.12, 0, 0))

func build_gallery() -> void:
	# Sàn hành lang tầng trên và mái che.
	solid(Vector3(-2.25, 3.022, -7.25), Vector3(12.0, 0.22, 4.90), "concrete")
	solid(Vector3(6.0, 3.022, -7.66), Vector3(4.5, 0.22, 4.08), "concrete")
	box(Vector3(-2.25, 3.14, -7.25), Vector3(11.96, 0.02, 4.86), "floor")
	box(Vector3(6.0, 3.14, -7.66), Vector3(4.46, 0.02, 4.04), "floor")
	tin_roof(Vector3(-0.1, 5.99, -7.35), Vector2(16.6, 5.6), Vector3(0.06, 0, 0))
	for x: float in [-7.5, -4.8, 1.9, 6.7]:
		column(Vector3(x, 3.14, -5.05), 2.82, 0.20)
	box(Vector3(-2.25, 3.58, -4.88), Vector3(12.0, 0.87, 0.15), "wall_out")
	collide(Vector3(-2.25, 3.58, -4.88), Vector3(12.0, 0.87, 0.15))
	box(Vector3(-2.25, 4.08, -4.88), Vector3(12.1, 0.10, 0.23), "concrete")
	# Lan can sắt phía sân.
	for x: float in [-7.6, -6.0, -4.4, -2.8, -1.2, 0.4, 2.0, 3.6]:
		box(Vector3(x, 4.24, -4.82), Vector3(0.04, 0.30, 0.04), "metal")
	box(Vector3(-2.0, 4.38, -4.82), Vector3(11.4, 0.05, 0.06), "metal")
	box(Vector3(-2.0, 4.22, -4.82), Vector3(11.4, 0.03, 0.03), "metal")
	lattice_rail(Vector3(5.86, 3.14, -5.62), Vector3(8.1, 3.14, -5.62), 0.95)
	collide(Vector3(6.98, 3.6, -5.62), Vector3(2.3, 1.0, 0.24))
	# Đèn huỳnh quang hành lang.
	# Đèn huỳnh quang hành lang: máng đèn và hai ty treo lên mái tôn.
	for x: float in [-5.2, 1.2]:
		box(Vector3(x, 5.72, -6.3), Vector3(1.25, 0.07, 0.12), "tube")
		box(Vector3(x, 5.775, -6.3), Vector3(1.36, 0.05, 0.22), "metal")
		for dx: float in [-0.55, 0.55]:
			rod(Vector3(x + dx, 5.80, -6.3), Vector3(x + dx, 5.99, -6.3), 0.02, "metal")
	tube_light(Vector3(-5.2, 5.66, -6.3), 0.0, 2.1)
	tube_light(Vector3(1.2, 5.66, -6.3), 0.0, 1.6)
	# Bảng tin và loa phát thanh trong phòng trực.
	box(Vector3(-6.2, 4.5, -9.70), Vector3(1.5, 1.0, 0.05), "wood")
	box(Vector3(-6.2, 4.5, -9.66), Vector3(1.36, 0.86, 0.03), "paper")
	text3("THÔNG BÁO DÃY B", Vector3(-6.2, 4.82, -9.63), 0.085, Color("#2b3a34"))
	text3("20:07  BĂNG A NGẮT\n20:09  SỔ GHI ĐỦ", Vector3(-6.2, 4.42, -9.63), 0.075, Color("#40231f"))
	anchors["gallery_left"] = Vector3(-6.4, 3.18, -7.4)
	anchors["gallery_mid"] = Vector3(-0.8, 3.18, -6.2)

func build_room() -> void:
	# Phòng trực: tường hai bên, tường trước có hai cửa, trần, sàn gỗ.
	collide(Vector3(-4.5, 4.42, -8.58), Vector3(0.18, 2.62, 2.52))
	box(Vector3(-4.5, 4.42, -8.58), Vector3(0.18, 2.62, 2.52), "wall_in")
	collide(Vector3(2.2, 4.42, -8.58), Vector3(0.18, 2.62, 2.52))
	box(Vector3(2.2, 4.42, -8.58), Vector3(0.18, 2.62, 2.52), "wall_in")
	var front: Array = [[2.82, 2.975, 3.14, 5.20]]
	wall_line(Vector3(-4.5, 0, -7.26), Vector3(1, 0, 0), 6.7, 3.14, 5.70, 0.20, front, "wall_in")
	collide(Vector3(-3.82, 4.42, -7.26), Vector3(1.3, 2.62, 0.20))
	collide(Vector3(0.98, 4.42, -7.26), Vector3(2.35, 2.62, 0.20))
	box(Vector3(-1.16, 5.70, -7.26), Vector3(6.84, 0.52, 0.20), "wall_in")
	box(Vector3(-3.82, 4.17, -7.15), Vector3(1.26, 2.02, 0.04), "shutter")
	box(Vector3(0.98, 4.17, -7.15), Vector3(2.30, 2.02, 0.04), "shutter")
	box(Vector3(-3.82, 4.17, -7.13), Vector3(1.20, 0.05, 0.03), "metal")
	box(Vector3(0.98, 4.17, -7.13), Vector3(2.24, 0.05, 0.03), "metal")
	door_frame(Vector3(-1.68, 4.17, -7.26), Vector3(0, 0, 1), 2.975, 2.06)
	box(Vector3(-1.16, 3.16, -8.58), Vector3(6.5, 0.04, 2.4), "wood")
	box(Vector3(-1.16, 5.86, -8.58), Vector3(6.7, 0.10, 2.6), "wall_in")
	text3("PHÒNG TRỰC", Vector3(-1.35, 5.64, -7.14), 0.20)
	# Bàn trực, đầu băng, sổ, đèn bàn.
	bench(-1.45, 3.14, -8.99, 3.6, 0.79)
	var deck: Node3D = preload("res://models/Deck_keys.glb").instantiate()
	deck.position = Vector3(-0.85, 3.98, -8.89)
	deck.scale = Vector3.ONE * 2.35
	add_child(deck)
	box(Vector3(-0.85, 3.90, -8.89), Vector3(0.90, 0.06, 0.36), "ink")
	interactable("deck", "Dùng đầu băng", Vector3(-0.85, 4.17, -8.74), Vector3(1.12, 0.51, 0.51))
	box(Vector3(-2.57, 3.97, -8.84), Vector3(0.53, 0.055, 0.39), "paper")
	box(Vector3(-2.57, 4.00, -8.84), Vector3(0.49, 0.02, 0.35), "wall_band")
	interactable("book", "Mở sổ trực", Vector3(-2.55, 4.04, -8.79), Vector3(0.68, 0.27, 0.56))
	evidence_paper = individual(Vector3(-2.1, 4.01, -8.73), Vector3(0.24, 0.02, 0.16), "paper", self)
	evidence_paper.visible = false
	rod(Vector3(-1.72, 3.98, -9.12), Vector3(-1.72, 4.52, -9.12), 0.045, "metal")
	cyl(Vector3(-1.72, 4.55, -9.10), 0.16, 0.14, "shutter")
	cyl(Vector3(-1.72, 4.47, -9.09), 0.07, 0.10, "bulb")
	room_lamp = light(Vector3(-1.72, 4.44, -8.58), Color("#ffc98c"), 2.9, 6.2, true, true)
	# Máy tăng âm và mic của loa phát thanh.
	box(Vector3(0.45, 4.02, -8.98), Vector3(0.62, 0.26, 0.34), "metal")
	box(Vector3(0.45, 4.16, -8.98), Vector3(0.56, 0.02, 0.28), "ink")
	cyl(Vector3(0.30, 4.22, -8.86), 0.02, 0.24, "metal")
	oval(Vector3(0.30, 4.36, -8.86), Vector3(0.08, 0.08, 0.08), "metal")
	oval(Vector3(0.62, 4.18, -8.80), Vector3(0.03, 0.03, 0.03), "red")
	# Kệ hồ sơ và lịch.
	box(Vector3(-4.2, 4.20, -9.55), Vector3(0.42, 1.70, 0.40), "wood_dark")
	for i in 4:
		box(Vector3(-4.2, 3.60 + i * 0.40, -9.34), Vector3(0.36, 0.30, 0.03), "paper")
	box(Vector3(1.75, 4.75, -9.68), Vector3(0.52, 0.70, 0.03), "paper")
	text3("1998", Vector3(1.75, 4.92, -9.65), 0.09, Color("#7a2420"))
	text3("THÁNG 9", Vector3(1.75, 4.62, -9.65), 0.06, Color("#2b3a34"))
	# Bàn điện thoại ở hiên.
	bench(4.4, 3.14, -8.92, 1.22, 0.61)
	box(Vector3(4.4, 4.0, -8.9), Vector3(0.24, 0.08, 0.18), "ink")
	box(Vector3(4.4, 4.05, -8.86), Vector3(0.20, 0.03, 0.06), "metal")
	interactable("phone", "Gọi Hảo", Vector3(4.4, 4.08, -8.82), Vector3(0.64, 0.40, 0.48))
	text3("HIÊN NGHE MƯA", Vector3(4.5, 5.34, -9.79), 0.17)
	light(Vector3(4.5, 5.0, -8.6), Color("#9fc0c8"), 1.1, 5.0, false, true)
	anchors["room_desk"] = Vector3(-1.45, 3.18, -8.0)
	anchors["room_door"] = Vector3(-2.9, 3.18, -6.6)
	anchors["veranda"] = Vector3(4.4, 3.18, -7.6)

func build_stairs() -> void:
	make_steps(6.3, 0.85, 0.0, 1.56)
	solid(Vector3(4.8, 1.48, 0.0), Vector3(2.0, 0.17, 1.78), "concrete")
	box(Vector3(4.8, 1.575, 0.0), Vector3(1.96, 0.02, 1.74), "floor")
	make_steps(-0.84, -5.60, 1.56, 3.14)
	solid(Vector3(3.27, 1.48, -0.05), Vector3(1.24, 0.17, 1.67), "concrete")
	box(Vector3(3.27, 1.575, -0.05), Vector3(1.20, 0.02, 1.63), "floor")
	# Dầm đỡ và trụ dưới chiếu nghỉ.
	box(Vector3(4.2, 0.72, 0.0), Vector3(0.20, 1.44, 0.20), "concrete")
	box(Vector3(4.2, 1.36, 0.0), Vector3(0.20, 0.12, 1.7), "concrete")
	chair = Node3D.new()
	chair.position = Vector3(3.36, 1.57, -0.17)
	add_child(chair)
	individual(Vector3(0, 0.47, 0), Vector3(0.50, 0.07, 0.46), "wood", chair)
	individual(Vector3(0, 0.78, -0.18), Vector3(0.48, 0.58, 0.065), "wood", chair)
	individual(Vector3(0, 0.58, -0.18), Vector3(0.48, 0.05, 0.075), "wood_dark", chair)
	for dx: float in [-0.18, 0.18]:
		for dz: float in [-0.16, 0.16]:
			individual(Vector3(dx, 0.23, dz), Vector3(0.052, 0.46, 0.052), "wood_dark", chair)
	drape_coat()
	envelope = individual(Vector3(0.02, 0.54, 0.07), Vector3(0.33, 0.025, 0.19), "paper", chair)
	interactable("letter", "Mở bì dưới áo mưa", Vector3(3.4, 2.19, -0.03), Vector3(0.8, 1.0, 0.8))
	# Đèn dưới chiếu nghỉ.
	cyl(Vector3(4.05, 2.55, 0.6), 0.02, 0.42, "metal")
	oval(Vector3(4.05, 2.32, 0.6), Vector3(0.12, 0.14, 0.12), "bulb")
	landing_lamp = light(Vector3(4.05, 2.26, 0.6), Color("#ffcf96"), 1.7, 4.6, true, true)
	anchors["landing"] = Vector3(4.8, 1.6, 0.0)
	anchors["stair_top"] = Vector3(4.8, 3.18, -6.2)
	anchors["stair_mid"] = Vector3(4.8, 2.4, -3.2)
	anchors["stair_low"] = Vector3(4.8, 0.7, 3.4)

func make_steps(z0: float, z1: float, y0: float, y1: float) -> void:
	var n := 11
	var length := z0 - z1
	for j in n:
		var top := lerpf(y0, y1, float(j + 1) / n)
		var zz := z0 - length * (j + 0.5) / n
		box(Vector3(4.8, top - 0.095, zz), Vector3(2.0, 0.19, length / n + 0.017), "concrete")
		box(Vector3(4.8, top - 0.009, zz + length / n * 0.45), Vector3(1.98, 0.022, 0.065), "concrete")
		box(Vector3(4.8, top - 0.19, zz - length / n * 0.48), Vector3(1.96, 0.18, 0.03), "dark")
	var theta := atan2(y1 - y0, length)
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.0, 0.16, Vector2(length, y1 - y0).length() + 0.09)
	var c := CollisionShape3D.new()
	c.shape = shape
	var body := StaticBody3D.new()
	body.position = Vector3(4.8, (y0 + y1) / 2.0 - 0.060, (z0 + z1) / 2.0)
	body.rotation.x = theta
	body.add_child(c)
	add_child(body)
	for side: float in [-1.0, 1.0]:
		var x: float = 4.8 + side * 0.96
		rod(Vector3(x, y0 + 0.92, z0), Vector3(x, y1 + 0.92, z1), 0.07, "metal")
		rod(Vector3(x, y0 + 0.50, z0), Vector3(x, y1 + 0.50, z1), 0.03, "metal")
		for j in 6:
			var t := j / 5.0
			var y := lerpf(y0, y1, t)
			box(Vector3(x, y + 0.45, lerpf(z0, z1, t)), Vector3(0.055, 0.9, 0.055), "metal")
		invisible_wall(Vector3(x, (y0 + y1) / 2.0 + 0.48, (z0 + z1) / 2.0), Vector3(0.075, 0.8, Vector2(length, y1 - y0).length()), theta)

func invisible_wall(pos: Vector3, size: Vector3, tilt: float) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	body.add_child(cs)
	body.position = pos
	body.rotation.x = tilt
	add_child(body)

func build_kitchen() -> void:
	# Bếp chung: ba tường, mái tôn, bệ nước, gáo, cửa có chốt.
	collide(Vector3(-4.8, 1.33, -4.75), Vector3(4.8, 2.66, 0.16))
	box(Vector3(-4.8, 1.33, -4.75), Vector3(4.8, 2.66, 0.16), "wall_in")
	collide(Vector3(-6.95, 1.3, -3.62), Vector3(0.17, 2.6, 2.3))
	box(Vector3(-6.95, 1.3, -3.62), Vector3(0.17, 2.6, 2.3), "wall_in")
	box(Vector3(-4.8, 0.62, -4.66), Vector3(4.8, 1.24, 0.03), "wall_band")
	tin_roof(Vector3(-4.8, 2.72, -3.55), Vector2(5.2, 2.8), Vector3(0.07, 0, 0))
	box(Vector3(-2.63, 1.25, -3.53), Vector3(0.09, 2.5, 0.09), "concrete")
	box(Vector3(-7.1, 1.3, -2.55), Vector3(0.09, 2.6, 0.09), "concrete")
	# Bệ nước men và chậu.
	solid(Vector3(-5.89, 0.49, -4.05), Vector3(1.58, 0.88, 0.72), "concrete")
	box(Vector3(-5.89, 0.94, -4.05), Vector3(1.66, 0.05, 0.80), "concrete")
	oval(Vector3(-5.85, 0.99, -3.96), Vector3(0.74, 0.16, 0.55), "enamel")
	oval(Vector3(-5.85, 1.03, -3.96), Vector3(0.66, 0.11, 0.48), "water")
	dipper = Node3D.new()
	dipper.position = Vector3(-5.64, 1.08, -3.81)
	add_child(dipper)
	var bowl := MeshInstance3D.new()
	bowl.mesh = unit_cyl
	bowl.material_override = materials["metal"]
	bowl.scale = Vector3(0.26, 0.15, 0.26)
	dipper.add_child(bowl)
	var inside := MeshInstance3D.new()
	inside.mesh = unit_cyl
	inside.material_override = materials["dark"]
	inside.position = Vector3(0, 0.045, 0)
	inside.scale = Vector3(0.22, 0.07, 0.22)
	dipper.add_child(inside)
	individual(Vector3(0.20, 0.05, 0.10), Vector3(0.34, 0.03, 0.03), "metal", dipper)
	interactable("gau", "Nhấc gáo nhôm", Vector3(-5.62, 1.09, -3.78), Vector3(0.77, 0.36, 0.54))
	# Cửa bếp có chốt.
	door_frame(Vector3(-4.0, 1.06, -4.51), Vector3(0, 0, 1), 0.86, 2.12)
	kitchen_door = Node3D.new()
	kitchen_door.position = Vector3(-4.43, 1.06, -4.51)
	add_child(kitchen_door)
	individual(Vector3(0.43, 0, 0), Vector3(0.82, 2.06, 0.06), "shutter", kitchen_door)
	individual(Vector3(0.76, -0.02, 0.05), Vector3(0.10, 0.04, 0.05), "metal", kitchen_door)
	individual(Vector3(0.43, 0.55, 0.035), Vector3(0.74, 0.04, 0.02), "metal", kitchen_door)
	individual(Vector3(0.43, -0.55, 0.035), Vector3(0.74, 0.04, 0.02), "metal", kitchen_door)
	interactable("cua", "Thử chốt cửa", Vector3(-3.95, 1.18, -4.38), Vector3(0.90, 1.62, 0.16))
	interactable("mua", "Nghe mưa sát mái", Vector3(-2.64, 1.36, -3.40), Vector3(0.58, 1.1, 0.55))
	text3("BẾP CHUNG", Vector3(-5.45, 2.22, -4.62), 0.18)
	# Bếp than, kệ, xoong, ống nước.
	box(Vector3(-3.2, 0.34, -4.30), Vector3(0.62, 0.68, 0.56), "brick")
	cyl(Vector3(-3.2, 0.72, -4.30), 0.20, 0.10, "metal")
	cyl(Vector3(-3.2, 0.20, -4.02), 0.07, 0.14, "rust")
	box(Vector3(-5.9, 1.82, -4.60), Vector3(1.7, 0.05, 0.26), "wood_dark")
	for i in 4:
		cyl(Vector3(-6.5 + i * 0.40, 1.92, -4.60), 0.11, 0.14, "metal")
		cyl(Vector3(-6.5 + i * 0.40, 1.95, -4.60), 0.09, 0.04, "rust")
	cyl(Vector3(-6.80, 1.30, -4.62), 0.035, 2.6, "rust")
	cyl(Vector3(-6.80, 1.10, -4.50), 0.035, 0.30, "rust")
	# Đèn bếp.
	oval(Vector3(-4.75, 2.38, -3.95), Vector3(0.16, 0.22, 0.16), "bulb")
	rod(Vector3(-4.75, 2.66, -3.95), Vector3(-4.75, 2.50, -3.95), 0.02, "metal")
	light(Vector3(-4.75, 2.26, -3.42), Color("#ffcf96"), 2.8, 6.0, true, true)
	anchors["kitchen"] = Vector3(-4.6, 0.05, -3.2)
	anchors["kitchen_door"] = Vector3(-4.0, 0.05, -4.0)
	anchors["kitchen_sink"] = Vector3(-5.85, 0.05, -3.2)
	anchors["kitchen_column"] = Vector3(-2.2, 0.05, -2.6)

func build_props() -> void:
	build_skyline()
	# Thùng nước, ghế đẩu, chổi, thang tre trong sân.
	cyl(Vector3(6.6, 0.42, -2.4), 0.42, 0.84, "metal")
	cyl(Vector3(6.6, 0.86, -2.4), 0.44, 0.05, "rust")
	cyl(Vector3(6.6, 1.25, -2.4), 0.40, 0.76, "metal")
	cyl(Vector3(6.6, 1.65, -2.4), 0.42, 0.05, "rust")
	collide(Vector3(6.6, 0.85, -2.4), Vector3(0.84, 1.7, 0.84))
	for p: Vector3 in [Vector3(-3.1, 0, 2.0), Vector3(6.0, 0, 5.2)]:
		cyl(p + Vector3(0, 0.42, 0), 0.17, 0.04, "wood")
		for a in 3:
			var ang := a * TAU / 3.0
			rod(p + Vector3(cos(ang) * 0.13, 0.0, sin(ang) * 0.13), p + Vector3(cos(ang) * 0.10, 0.40, sin(ang) * 0.10), 0.035, "wood_dark")
	rod(Vector3(-2.2, 0.0, -2.9), Vector3(-2.05, 1.5, -2.95), 0.03, "wood")
	box(Vector3(-2.02, 1.56, -2.96), Vector3(0.30, 0.10, 0.10), "wood")
	# Thang tre dựng tường.
	for side: float in [-1.0, 1.0]:
		rod(Vector3(-7.3 + side * 0.22, 0, 8.6), Vector3(-7.3 + side * 0.22, 2.9, 9.15), 0.045, "wood")
	for i in 8:
		var t := (i + 0.5) / 8.0
		rod(Vector3(-7.52, 0.1 + t * 2.7, 8.63 + t * 0.5), Vector3(-7.08, 0.1 + t * 2.7, 8.63 + t * 0.5), 0.03, "wood")

func build_skyline() -> void:
	for i in 14:
		var x := -30.0 + i * 4.6
		var h := rng.randf_range(7.0, 17.0)
		var z := rng.randf_range(14.5, 24.0)
		box(Vector3(x, h / 2.0, z), Vector3(4.2, h, 3.6), "city")
		for j in 3:
			if rng.randf() < 0.45:
				box(Vector3(x - 1.1 + j * 1.1, h - 1.4 - (i % 3) * 1.3, z - 1.83), Vector3(0.55, 0.62, 0.03), "windowlit")
	for side: float in [-1.0, 1.0]:
		for i in 6:
			var z := -14.0 + i * 5.2
			var h := rng.randf_range(8.0, 15.0)
			var sx := side * rng.randf_range(15.0, 20.0)
			box(Vector3(sx, h / 2.0, z), Vector3(3.8, h, 4.4), "city")
			if rng.randf() < 0.6:
				box(Vector3(sx - side * 1.92, h - 2.0, z), Vector3(0.03, 0.6, 0.55), "windowlit")

func build_notes() -> void:
	var items := {"tram": [-2.3, 0.0, 6.7], "nuoc": [-3.3, 0, 1.8], "duong": [1.6, 0, -2.1], "ao": [6.3, 0, 2.2], "gio": [-6.4, 3.14, -7.9], "ve": [5.92, 3.14, -8.4], "pin": [-6.5, 0, 5.6], "giay": [1.45, 3.14, -8.9]}
	for key: String in items:
		var a: Array = items[key]
		var q := Vector3(a[0], a[1], a[2])
		box(q + Vector3.UP * 0.71, Vector3(0.67, 0.45, 0.12), "wood_dark")
		box(q + Vector3.UP * 0.94, Vector3(0.72, 0.04, 0.16), "wood")
		for sign_x: float in [-1.0, 1.0]:
			box(q + Vector3(sign_x * 0.23, 0.27, 0), Vector3(0.048, 0.54, 0.06), "wood")
		box(q + Vector3(0, 0.78, 0.135), Vector3(0.57, 0.32, 0.016), "paper")
		text3("BẾN DÂU", q + Vector3(0, 0.82, 0.15), 0.065, Color("#2f4940"))
		interactable("note_" + key, "Đọc mẩu lưu trữ", q + Vector3(0, 0.81, 0.16), Vector3(0.66, 0.44, 0.18))

func build_disturb() -> void:
	var items := [
		[Vector3(-0.42, 3.30, -7.62), Vector3(0.46, 0.24, 0.34), "metal"],
		[Vector3(-2.98, 3.21, -8.16), Vector3(0.40, 0.06, 0.40), "wood_dark"],
		[Vector3(-0.92, 3.20, -7.98), Vector3(0.28, 0.05, 0.20), "red"],
		[Vector3(-1.95, 3.20, -7.44), Vector3(0.34, 0.04, 0.24), "paper"],
	]
	for row: Array in items:
		var n := individual(row[0], row[1], row[2], self)
		n.visible = false
		disturb.append(n)

func set_room_disturbed(on: bool) -> void:
	for n: Node3D in disturb:
		n.visible = on

func make_rain() -> void:
	var shader := ShaderMaterial.new()
	shader.shader = preload("res://Rain.gdshader")
	var quad := QuadMesh.new()
	quad.size = Vector2(0.009, 0.30)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = 900
	var placed := 0
	while placed < mm.instance_count:
		var x := rng.randf_range(-6.0, 6.0)
		var z := rng.randf_range(-4.4, 8.2)
		# Mái bếp che kín phía tây bắc sân: mưa không được rơi xuyên mái tôn.
		if x < -2.0 and z < -2.0:
			continue
		mm.set_instance_transform(placed, Transform3D(Basis(Vector3.UP, rng.randf() * PI), Vector3(x, 0, z)))
		mm.set_instance_custom_data(placed, Color(rng.randf(), rng.randf(), 0, 1))
		placed += 1
	rain_mesh = MultiMeshInstance3D.new()
	rain_mesh.multimesh = mm
	rain_mesh.material_override = shader
	rain_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rain_mesh.extra_cull_margin = 9
	add_child(rain_mesh)

func drape_coat() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 5:
		for k in 18:
			for d: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var t: float = (j + d.y) / 5.0
				var a: float = (k + d.x) * TAU / 18.0
				var fold: float = 0.023 * sin(a * 7 + 0.5 * t) * t
				var radius: float = 0.18 + 0.11 * sin(t * PI / 2) + fold
				surface.add_vertex(Vector3(cos(a) * radius, 1.05 - 0.71 * t + 0.055 * sin(a * 3) * t, -0.16 + sin(a) * (0.09 + 0.07 * t + fold)))
	surface.generate_normals()
	var n := MeshInstance3D.new()
	n.mesh = surface.commit()
	var m: StandardMaterial3D = materials["coat"].duplicate()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	n.material_override = m
	chair.add_child(n)
	var hood := MeshInstance3D.new()
	hood.mesh = unit_sphere
	hood.position = Vector3(0.02, 1.06, -0.16)
	hood.scale = Vector3(0.31, 0.22, 0.21)
	hood.material_override = m
	chair.add_child(hood)
