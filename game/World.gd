extends Node3D

var materials: Dictionary = {}
var batches: Dictionary = {}
var targets: Dictionary = {}
var target_names: Dictionary = {}
var chair: Node3D
var envelope: MeshInstance3D
var rng := RandomNumberGenerator.new()
var unit_cube := BoxMesh.new()
var unit_sphere := SphereMesh.new()
var rain_mesh: MultiMeshInstance3D
var evidence_paper: MeshInstance3D

func material(id: String, tint: String, texture := "", glow := 0.0) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(tint)
	m.roughness = 0.44 if id in ["tile","steel","water"] else 0.84
	if texture != "":
		m.albedo_texture = load("res://art/" + texture + ".jpg")
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3.ONE * (0.50 if id == "tile" else 0.8)
	if glow > 0:
		m.emission_enabled = true
		m.emission = Color(tint)
		m.emission_energy_multiplier = glow
	materials[id] = m

func batch(what: String, id: String, pos: Vector3, size: Vector3, rot := Vector3.ZERO):
	var key := what + "/" + id
	if not batches.has(key):
		batches[key] = []
	var basis := Basis.from_euler(rot) * Basis.from_scale(size)
	batches[key].append(Transform3D(basis, pos))

func box(pos: Vector3, size: Vector3, id: String, solid := false, rot := Vector3.ZERO):
	batch("c",id,pos,size,rot)
	if solid:
		var body := StaticBody3D.new()
		var hit := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		hit.shape = shape
		body.add_child(hit)
		body.position = pos
		body.rotation = rot
		add_child(body)

func oval(pos: Vector3, size: Vector3, id: String):
	batch("s",id,pos,size)

func finish_batches():
	for key: String in batches:
		var parts := key.split("/")
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = unit_cube if parts[0] == "c" else unit_sphere
		mm.instance_count = batches[key].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i,batches[key][i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = materials[parts[1]]
		add_child(node)
	batches.clear()

func text3(s: String, pos: Vector3, size: float, col := Color("#e8dfbd"), yaw := 0.0):
	var label := Label3D.new()
	label.text = s
	label.font_size = 52
	label.pixel_size = size / 52.0
	label.modulate = col
	label.outline_size = 0
	label.position = pos
	label.rotation.y = yaw
	add_child(label)

func interactable(id: String, label: String, pos: Vector3, size: Vector3):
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

func light(pos: Vector3, color: Color, power: float, reach: float, shadow := false):
	var lamp := OmniLight3D.new()
	lamp.position = pos
	lamp.light_color = color
	lamp.light_energy = power
	lamp.omni_range = reach
	lamp.shadow_enabled = shadow
	lamp.omni_attenuation = 1.15
	add_child(lamp)

func bench(x: float, y: float, z: float, width: float, depth: float):
	box(Vector3(x,y+.76,z),Vector3(width,.095,depth),"wood",true)
	for dx in [-1,1]:
		for dz in [-1,1]:
			box(Vector3(x+dx*(width/2-.10),y+.37,z+dz*(depth/2-.09)),Vector3(.074,.74,.074),"wood")

func window_set(x: float, y: float, z: float, lit: bool, yaw := 0.0):
	var at := Vector3(x,y,z)
	var b := Basis(Vector3.UP,yaw)
	var r := Vector3(0,yaw,0)
	box(at,Vector3(1.40,1.35,.08),"trim",false,r)
	box(at+b*Vector3(0,0,.058),Vector3(1.21,1.17,.031),"windowlit" if lit else "glass",false,r)
	for s in [-1,1]:
		box(at+b*Vector3(s*.56,0,.097),Vector3(.28,1.17,.075),"green",false,r)
		for j in 7:
			box(at+b*Vector3(s*.56,-.45+j*.15,.142),Vector3(.25,.037,.034),"seam",false,r)
	box(at+b*Vector3(0,0,.09),Vector3(.054,1.23,.056),"trim",false,r)
	box(at+b*Vector3(0,.04,.091),Vector3(1.24,.06,.055),"trim",false,r)
	box(at+b*Vector3(0,-.74,.09),Vector3(1.57,.11,.30),"concrete",false,r)

func rod(a: Vector3, b: Vector3, width: float, id: String):
	var delta := b-a
	var u := Vector3.UP if absf(delta.normalized().dot(Vector3.UP))<.98 else Vector3.RIGHT
	var bas := Basis.looking_at(delta.normalized(),u)
	var key := "c/"+id
	if not batches.has(key): batches[key]=[]
	batches[key].append(Transform3D(bas*Basis.from_scale(Vector3(width,width,delta.length())),(a+b)/2))

func plant(pos: Vector3, scale_factor: float):
	oval(pos+Vector3(0,.20,0)*scale_factor,Vector3(.51,.45,.51)*scale_factor,"clay")
	for i in 11:
		var angle := i*2.40
		var offset := Vector3(cos(angle)*.18,.42+rng.randf_range(.01,.22),sin(angle)*.18)*scale_factor
		rod(pos+Vector3.UP*.30*scale_factor,pos+offset,.027*scale_factor,"leaves")
		oval(pos+offset,Vector3(.24,.16,.21)*scale_factor,"leaves" if i%3 else "leaflight")

func make_steps(z0: float, z1: float, y0: float, y1: float):
	var n := 11
	var length := z0-z1
	for j in n:
		var top := lerpf(y0,y1,float(j+1)/n)
		var zz := z0 - length*(j+.5)/n
		box(Vector3(4.8,top-.095,zz),Vector3(2.0,.19,length/n+.017),"concrete")
		box(Vector3(4.8,top-.009,zz+length/n*.45),Vector3(1.98,.022,.065),"trim")
	var theta := atan2(y1-y0,length)
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.0,.16,Vector2(length,y1-y0).length()+.09)
	var c := CollisionShape3D.new()
	c.shape=shape
	var body := StaticBody3D.new()
	body.position=Vector3(4.8,(y0+y1)/2-.060,(z0+z1)/2)
	body.rotation.x=theta
	body.add_child(c)
	add_child(body)
	for side in [-1,1]:
		var x: float=4.8+side*.96
		rod(Vector3(x,y0+.92,z0),Vector3(x,y1+.92,z1),.07,"green")
		for j in 6:
			var t := j/5.0
			var y := lerpf(y0,y1,t)
			box(Vector3(x,y+.45,lerpf(z0,z1,t)),Vector3(.055,.9,.055),"green")
		# Continuous rail collision under the visible rail.
		invisible_wall(Vector3(x,(y0+y1)/2+.48,(z0+z1)/2),Vector3(.075,.8,Vector2(length,y1-y0).length()),theta)

func individual(pos: Vector3, size: Vector3, id: String, host: Node3D) -> MeshInstance3D:
	var n:=MeshInstance3D.new()
	n.mesh=unit_cube
	n.material_override=materials[id]
	n.position=pos
	n.scale=size
	host.add_child(n)
	return n

func setup():
	rng.seed=19982012
	unit_sphere.radial_segments=14
	unit_sphere.rings=7
	for row in [["wall","#ebe2ce","plaster"],["tile","#b7c6bd","tile"],["concrete","#ccd0c7","concrete"],["wood","#c7b59b","wood"],["green","#c0cbbd","plank"],["roof","#acaea2","roof"]]:
		material(row[0],row[1],row[2])
	for row in [["trim","#454e46"],["seam","#537069"],["steel","#777e7a"],["ink","#202f30"],["paper","#ddcfac"],["shirt","#41536b"],["clay","#99634a"],["leaves","#35574b"],["leaflight","#537263"],["water","#405e60"],["railwire","#485c54"],["ochre","#b29a64"],["glass","#354b4d"],["coat","#bda87e"],["city","#45575d"]]:
		material(row[0],row[1])
	material("windowlit","#d6a267","",.62)
	material("bulb","#ffd28b","",2.0)
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky:=Sky.new()
	var sky_mat:=ProceduralSkyMaterial.new()
	sky_mat.sky_top_color=Color("#152332")
	sky_mat.sky_horizon_color=Color("#52616b")
	sky_mat.ground_horizon_color=Color("#465660")
	sky_mat.sun_angle_max=0.0
	sky.sky_material=sky_mat
	env.sky=sky
	env.background_color = Color("#586e77")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#a6b8c0")
	env.ambient_light_energy = .39
	env.fog_enabled = true
	env.fog_light_color=Color("#485964")
	env.fog_density=.011
	var we:=WorldEnvironment.new()
	we.environment=env
	add_child(we)
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-50,-25,0)
	sun.light_color=Color("#9db2be")
	sun.light_energy=.22
	sun.shadow_enabled=true
	add_child(sun)
	box(Vector3(0,-.15,0), Vector3(28,.30,26),"tile",true)
	# North wall opens into the elevated community radio room.
	box(Vector3(0,3.6,-10.0),Vector3(23,7.2,.34),"wall",true)
	for side in [-1,1]:
		var x:float=side*8.8
		box(Vector3(x,3.25,0),Vector3(1.05,6.5,20.4),"wall",true)
		for wing in 2:
			painted_panel(Vector3(side*8.24,3.27,-5.1+wing*10.2),Vector2(10.2,6.49),-side*PI/2,"facade")

		box(Vector3(x,3.04,0),Vector3(2.5,.20,20.6),"concrete")
		box(Vector3(x,6.59,0),Vector3(2.8,.18,21),"roof")
		for j in 7:box(Vector3(side*7.70,1.51,-8.7+j*2.9),Vector3(.21,3.02,.24),"concrete",true)
	for i in 8:window_set(-8.6+i*2.45,4.75,-9.79,i in [2,6])
	for i in 2:painted_panel(Vector3(-5.55+i*10.6,1.55,-9.80),Vector2(10.6,3.04),0,"facade")
	for i in 12:
		var z:=rng.randf_range(-27,-16)
		var h:=rng.randf_range(6,16)
		box(Vector3(-28+i*5.4,h/2,z),Vector3(4.4,h,3.8),"city")
		for j in 3:box(Vector3(-28+i*5.4+j*.66,h-1.3,z+1.93),Vector3(.2,.33,.02),"windowlit")
	box(Vector3(0,1.90,9.5),Vector3(19,3.8,.42),"wall",true)
	for i in 2:painted_panel(Vector3(-4.75+i*9.5,1.87,9.27),Vector2(9.5,3.72),PI,"facade")
	# Continuous gallery, room, rail with an opening at the stair.
	box(Vector3(-2.05,3.022,-7.25),Vector3(11.60,.22,4.90),"concrete",true)
	box(Vector3(5.39,3.022,-7.66),Vector3(3.28,.22,4.08),"concrete",true)
	box(Vector3(-.4,5.97,-7.4),Vector3(15.4,.18,5.4),"roof")
	box(Vector3(-2.1,3.58,-4.88),Vector3(11.45,.87,.15),"wall",true)
	box(Vector3(-2.1,4.08,-4.88),Vector3(11.6,.10,.23),"green")
	for x in [-7.5,-4.8,1.9,6.7]:box(Vector3(x,4.54,-5.05),Vector3(.17,2.86,.17),"trim")
	box(Vector3(-4.5,4.42,-8.58),Vector3(.18,2.62,2.52),"wall",true)
	box(Vector3(2.2,4.42,-8.58),Vector3(.18,2.62,2.52),"wall",true)
	box(Vector3(-1.16,5.70,-7.26),Vector3(6.84,.52,.2),"wall")
	box(Vector3(-3.82,4.45,-7.26),Vector3(1.3,2.4,.2),"green",true)
	box(Vector3(.98,4.45,-7.26),Vector3(2.35,2.4,.2),"green",true)
	text3("PHÒNG TRỰC",Vector3(-1.35,5.64,-7.14),.20)
	make_steps(6.3,.85,0,1.56)
	box(Vector3(4.8,1.48,0.0),Vector3(2.0,.17,1.78),"concrete",true)
	make_steps(-.84,-5.60,1.56,3.14)
	# The chair is beside the landing, keeping the walkable way open.
	box(Vector3(3.27,1.48,-.05),Vector3(1.24,.17,1.67),"concrete",true)
	chair=Node3D.new()
	chair.position=Vector3(3.36,1.57,-.17)
	add_child(chair)
	individual(Vector3(0,.47,0),Vector3(.50,.07,.46),"wood",chair)
	individual(Vector3(0,.78,-.18),Vector3(.48,.58,.065),"wood",chair)
	for dx in [-.18,.18]:
		for dz in [-.16,.16]:individual(Vector3(dx,.23,dz),Vector3(.052,.46,.052),"wood",chair)
	drape_coat()
	envelope=individual(Vector3(.02,.54,.07),Vector3(.33,.025,.19),"paper",chair)
	interactable("letter","Mở bì dưới áo mưa",Vector3(3.4,2.19,-.03),Vector3(.8,1.0,.8))
	# Dipper, enamel sink, door with latch and corrugated awning.
	box(Vector3(-4.8,1.33,-4.75),Vector3(4.8,2.66,.16),"wall",true)
	box(Vector3(-6.95,1.3,-3.62),Vector3(.17,2.6,2.3),"wall",true)
	box(Vector3(-4.8,2.66,-3.60),Vector3(5.0,.15,2.56),"roof",false,Vector3(.07,0,0))
	box(Vector3(-5.89,.49,-4.05),Vector3(1.58,.88,.72),"concrete",true)
	oval(Vector3(-5.85,.97,-3.96),Vector3(.74,.16,.55),"paper")
	oval(Vector3(-5.85,1.01,-3.96),Vector3(.66,.11,.48),"water")
	oval(Vector3(-5.64,1.08,-3.81),Vector3(.26,.16,.22),"steel")
	rod(Vector3(-5.60,1.10,-3.79),Vector3(-5.28,1.18,-3.63),.046,"steel")
	interactable("gau","Nhấc gáo nhôm",Vector3(-5.62,1.09,-3.78),Vector3(.77,.36,.54))
	box(Vector3(-4.0,1.07,-4.51),Vector3(.86,2.12,.10),"green",true)
	box(Vector3(-3.74,1.08,-4.42),Vector3(.20,.055,.065),"steel")
	interactable("cua","Thử chốt cửa",Vector3(-3.95,1.18,-4.38),Vector3(.90,1.62,.16))
	box(Vector3(-2.63,1.25,-3.53),Vector3(.09,2.5,.09),"trim")
	interactable("mua","Nghe mưa sát mái",Vector3(-2.64,1.36,-3.40),Vector3(.58,1.1,.55))
	text3("BẾP CHUNG",Vector3(-4.75,2.22,-4.62),.18)
	# Water tank and clotheslines suspended above the courtyard.
	box(Vector3(-1.55,.39,1.1),Vector3(2.1,.78,1.43),"concrete",true)
	box(Vector3(-1.55,.80,1.1),Vector3(2.16,.10,1.48),"trim")
	box(Vector3(-1.55,.855,1.1),Vector3(1.89,.013,1.21),"water")
	for j in 2:
		var z:float=-.30+j*2.6
		rod(Vector3(-7.7,4.2,z),Vector3(7.65,4.8,z+.8),.018,"trim")
		for k in 6:
			var x:float=-6.2+k*1.70
			cloth(Vector3(x,4.23+.39*k/6,z+.14+k*.09),.58+rng.randf()*.25,.64+.14*(k%3),k+j)
	# A tree canopy and potted plants create a silhouette against the blue courtyard.
	rod(Vector3(-6.25,0,3.85),Vector3(-6.4,5.9,3.92),.28,"wood")
	for i in 18:
		var ang:=rng.randf()*TAU
		var top:=Vector3(-6.35+cos(ang)*rng.randf_range(.5,2.4),rng.randf_range(4.7,6.3),3.8+sin(ang)*2.1)
		rod(Vector3(-6.35,3.2,3.85),top,.09,"wood")
		leaf_spray(top,2.3,rng.randf()*TAU)
		leaf_spray(top+Vector3(0,.22,0),1.8,rng.randf()*TAU)
	for pt in [Vector3(1.75,0,4.0),Vector3(-7,0,-1.6),Vector3(-6.4,0,6.4),Vector3(1.7,3.14,-6.0),Vector3(-6.6,3.14,-6.4)]:
		plant(pt,1.05)
	# Registration table and compact tape machine.
	bench(0,0,6.25,1.75,.75)
	box(Vector3(0,.87,6.22),Vector3(.55,.14,.27),"ink")
	box(Vector3(0,.95,6.22),Vector3(.26,.03,.16),"steel")
	interactable("intro","Nhấc máy nghe",Vector3(0,.99,6.23),Vector3(.82,.40,.55))
	text3("DÃY B   /   BẾN DÂU",Vector3(-.7,2.28,9.25),.25,Color("#d7c7a9"),PI)
	bench(-1.45,3.14,-8.99,3.6,.79)
	var deck:Node3D=preload("res://models/Deck_keys.glb").instantiate()
	deck.position=Vector3(-.85,3.98,-8.89)
	deck.scale=Vector3.ONE*2.35
	add_child(deck)
	interactable("deck","Dùng đầu băng",Vector3(-.85,4.17,-8.74),Vector3(1.12,.51,.51))
	box(Vector3(-2.57,3.97,-8.84),Vector3(.53,.055,.39),"paper")
	interactable("book","Mở sổ trực",Vector3(-2.55,4.04,-8.79),Vector3(.68,.27,.56))
	evidence_paper=individual(Vector3(-2.1,4.01,-8.73),Vector3(.24,.02,.16),"paper",self)
	evidence_paper.visible=false
	rod(Vector3(-1.72,3.98,-9.12),Vector3(-1.72,4.52,-9.12),.045,"steel")
	oval(Vector3(-1.72,4.55,-9.10),Vector3(.30,.16,.26),"green")
	oval(Vector3(-1.72,4.49,-9.09),Vector3(.19,.05,.18),"bulb")
	bench(4.4,3.14,-8.92,1.22,.61)
	box(Vector3(4.4,4.0,-8.9),Vector3(.24,.08,.18),"ink")
	interactable("phone","Gọi Hảo",Vector3(4.4,4.08,-8.82),Vector3(.64,.40,.48))
	text3("HIÊN NGHE MƯA",Vector3(4.5,5.34,-9.79),.17)
	light(Vector3(-1.72,4.46,-8.86),Color("#ffcc91"),2.5,5.6,true)
	light(Vector3(-4.75,2.30,-3.90),Color("#ffd19d"),2.75,5.1)
	light(Vector3(.28,2.70,6.20),Color("#f6cf90"),2.1,5.5)
	light(Vector3(3.56,3.52,.0),Color("#d2b38d"),1.35,4.7)
	for lp in [Vector3(-4.7,2.43,-4.55),Vector3(3.47,3.62,.02)]:
		oval(lp,Vector3(.16,.22,.16),"bulb")
	build_notes()
	finish_batches()
	make_rain()

func build_notes():
	var items := {"tram":[-2.3,.0,6.7],"nuoc":[-3.3,0,1.8],"duong":[1.6,0,-2.1],"ao":[6.3,0,2.2],"gio":[-6.4,3.14,-7.9],"ve":[5.92,3.14,-8.4],"pin":[-6.5,0,5.6],"giay":[1.45,3.14,-8.9]}
	for key: String in items:
		var a: Array=items[key]
		var q:=Vector3(a[0],a[1],a[2])
		box(q+Vector3.UP*.71,Vector3(.67,.45,.12),"wood",true)
		for sign_x in [-1,1]:box(q+Vector3(sign_x*.23,.27,0),Vector3(.048,.54,.06),"green")
		box(q+Vector3(0,.78,.135),Vector3(.57,.32,.016),"paper")
		text3("BẾN DÂU",q+Vector3(0,.82,.15),.065,Color("#2f4940"))
		interactable("note_"+key,"Đọc mẩu lưu trữ",q+Vector3(0,.81,.16),Vector3(.66,.44,.18))

func make_rain():
	var shader:=ShaderMaterial.new()
	shader.shader=preload("res://Rain.gdshader")
	var quad:=QuadMesh.new()
	quad.size=Vector2(.012,.17)
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	mm.mesh=quad
	mm.instance_count=460
	for i in mm.instance_count:
		mm.set_instance_transform(i,Transform3D(Basis(Vector3.UP,rng.randf()*PI),Vector3(rng.randf_range(-6.8,7.0),0,rng.randf_range(-3.0,7.8))))
		mm.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),0,1))
	rain_mesh=MultiMeshInstance3D.new()
	rain_mesh.multimesh=mm
	rain_mesh.material_override=shader
	rain_mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rain_mesh.extra_cull_margin=9
	add_child(rain_mesh)
func invisible_wall(pos:Vector3,size:Vector3,tilt:float):
	var body:=StaticBody3D.new()
	var cs:=CollisionShape3D.new()
	var sh:=BoxShape3D.new()
	sh.size=size
	cs.shape=sh
	body.add_child(cs)
	body.position=pos
	body.rotation.x=tilt
	add_child(body)

func atlas(id:String,alpha:=false)->StandardMaterial3D:
	if materials.has("atlas_"+id):return materials["atlas_"+id]
	var mat:=StandardMaterial3D.new()
	mat.albedo_texture=load("res://art/"+id+(".png" if alpha else ".jpg"))
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.roughness=.82
	if alpha:
		mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mat.alpha_scissor_threshold=.52
	materials["atlas_"+id]=mat
	return mat

func painted_panel(pos:Vector3,size:Vector2,yaw:float,id:String):
	var n:=MeshInstance3D.new()
	var q:=QuadMesh.new()
	q.size=size
	n.mesh=q
	n.material_override=atlas(id)
	n.position=pos
	n.rotation.y=yaw
	add_child(n)

func leaf_spray(pos:Vector3,size:float,yaw:float):
	var n:=MeshInstance3D.new()
	var q:=QuadMesh.new()
	q.size=Vector2(size,size*.65)
	n.mesh=q
	n.material_override=atlas("leaf",true)
	n.position=pos
	n.rotation=Vector3(-.23+rng.randf()*.55,yaw,rng.randf_range(-.43,.43))
	add_child(n)

func cloth(pos:Vector3,w:float,h:float,seed_id:int):
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var folds:=5
	for x in folds:
		for uv in [Vector2(x,0),Vector2(x,1),Vector2(x+1,1),Vector2(x,0),Vector2(x+1,1),Vector2(x+1,0)]:
			var t:float=uv.x/folds
			var bottom:float=uv.y
			st.set_uv(Vector2(t,bottom))
			st.add_vertex(Vector3(t*w,-bottom*(h+.032*sin(uv.x+seed_id))-.042*sin(t*PI),sin(uv.x*2.4+seed_id)*(.018+bottom*.075)+bottom*.09))
	st.generate_normals()
	var node:=MeshInstance3D.new()
	node.mesh=st.commit()
	node.material_override=atlas(["ao_hoa","khan","vai_cham"][seed_id%3])
	node.position=pos
	add_child(node)

func drape_coat():
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 5:
		for k in 18:
			for d in [Vector2i(0,0),Vector2i(1,0),Vector2i(1,1),Vector2i(0,0),Vector2i(1,1),Vector2i(0,1)]:
				var t:float=(j+d.y)/5.0
				var a:float=(k+d.x)*TAU/18.0
				var fold:float=.023*sin(a*7+.5*t)*t
				var radius:float=.18+.11*sin(t*PI/2)+fold
				surface.add_vertex(Vector3(cos(a)*radius,1.05-.71*t+.055*sin(a*3)*t,-.16+sin(a)*(.09+.07*t+fold)))
	surface.generate_normals()
	var n:=MeshInstance3D.new()
	n.mesh=surface.commit()
	var m:StandardMaterial3D=materials["coat"].duplicate()
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	n.material_override=m
	chair.add_child(n)
	var hood:=MeshInstance3D.new()
	hood.mesh=unit_sphere
	hood.position=Vector3(.02,1.06,-.16)
	hood.scale=Vector3(.31,.22,.21)
	hood.material_override=m
	chair.add_child(hood)
