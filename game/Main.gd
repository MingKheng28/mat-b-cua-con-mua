extends Node3D

const Story = preload("res://logic/Story.gd")
const Slots = preload("res://logic/SlotStore.gd")
const Archive = preload("res://Notes.gd")
const Explorer = preload("res://Explorer.gd")
const Building = preload("res://World.gd")
const Interface = preload("res://Interface.gd")
const Horror = preload("res://Horror.gd")
const SLOT := "user://ben_dau"
const KEY_NAMES := {"forward":"W","back":"S","left":"A","right":"D","use":"E","journal":"J","tape":"Q"}
const SOUND_NAMES := {"gau":"Gáo","cua":"Cửa","mua":"Mưa sát mái","san":"Sân","bep":"Bếp","gac":"Gác"}
var story = Story.new()
var world = Building.new()
var player = Explorer.new()
var ui = Interface.new()
var horror = Horror.new()
var beacon: Node3D
var opening_step:=-1
var opening_t:=0.0
var rule_taught:=false
var last_cp:=-1
var settings:=ConfigFile.new()
var speech:Dictionary
var audio_cache:Dictionary={}
var ambience:=AudioStreamPlayer.new()
var score:=AudioStreamPlayer.new()
var voice:=AudioStreamPlayer.new()
var foley_player:=AudioStreamPlayer.new()
var step_player:=AudioStreamPlayer.new()
var rain_spots:Array=[]
var modal:="title"
var current_puzzle:=""
var cards:Array=[]
var oral:Dictionary={}
var indexed:Array=[]
var notes_seen:Array=[]
var receipts:Array=[]
var got_machine:=false
var got_message:=false
var heard_a:=false
var played_chair:=false
var transcript_part:=0
var intro_part:=0
var subtitle_left:=0.0
var rule_pending:=false
var rule_delay:=0.0
var pending_binding:=""
var mild:=false
var subtitles:=true
var save_warning:=""
var pending_return:=Callable()
var profile:=ConfigFile.new()
var archive_status:=""
var hint_level:=0
var question_page:=0

func _ready():
	get_tree().auto_accept_quit=false
	oral=JSON.parse_string(FileAccess.get_file_as_string("res://archive.json"))
	speech=JSON.parse_string(FileAccess.get_file_as_string("res://speech.json"))
	settings.load("user://settings.cfg")
	profile.load("user://profile.cfg")
	receipts=profile.get_value("history","endings",[])
	configure_input()
	add_child(world)
	world.setup()
	add_child(player)
	player.setup()
	player.used.connect(interact)
	player.inspected.connect(show_focus)
	player.footstep.connect(func(): play_sound("step",step_player,-12))
	add_child(ui)
	ui.setup()
	for stream in [ambience,score,voice,foley_player,step_player]:
		add_child(stream)
	add_child(horror)
	horror.setup(self)
	setup_buses()
	setup_rain_spots()
	beacon=_make_beacon()
	add_child(beacon)
	apply_settings()
	move_to_checkpoint()
	horror.sync(story.cp)
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			var harness: Node = load("res://AutoShot.gd").new()
			add_child(harness)
			harness.call("run", self, arg.trim_prefix("--shots="), "co-ban")
			return
		if arg.begins_with("--play="):
			var parts := arg.trim_prefix("--play=").split("|")
			title_menu()
			var bot: Node = load("res://Bot.gd").new()
			add_child(bot)
			bot.call("run", self, parts[0], parts[1] if parts.size() > 1 else "PRIVATE", parts[2] if parts.size() > 2 else "")
			return
		if arg.begins_with("--qa="):
			title_menu()
			var qa: Node = load("res://BotQA.gd").new()
			add_child(qa)
			qa.call("run_qa", self, arg.trim_prefix("--qa="))
			return
	title_menu()

func configure_input():
	var defaults={"forward":KEY_W,"back":KEY_S,"left":KEY_A,"right":KEY_D,"use":KEY_E,"journal":KEY_J,"tape":KEY_Q}
	for id:String in defaults:
		if not InputMap.has_action(id):InputMap.add_action(id)
		InputMap.action_erase_events(id)
		var event:=InputEventKey.new()
		event.physical_keycode=settings.get_value("keys",id,defaults[id])
		InputMap.action_add_event(id,event)

func binding(id:String)->String:
	var ev:InputEventKey=InputMap.action_get_events(id)[0]
	return OS.get_keycode_string(DisplayServer.keyboard_get_keycode_from_physical(ev.physical_keycode))

func apply_settings():
	mild=settings.get_value("options","mild",false)
	horror.mild=mild
	subtitles=settings.get_value("options","subtitles",true)
	ui.zoom=settings.get_value("options","zoom",1.0)
	player.eyes.fov=settings.get_value("options","fov",68)
	player.sensitivity=settings.get_value("options","sensitivity",.0024)
	AudioServer.set_bus_volume_db(0,linear_to_db(settings.get_value("options","volume",.82)))
	voice.volume_db=-2.0
	world.rain_mesh.visible=settings.get_value("options","rain",true)

func audio_asset(id:String):
	if not audio_cache.has(id):audio_cache[id]=load("res://audio/"+id+".ogg")
	return audio_cache[id]

func setup_buses():
	# Bốn bus riêng để từng lớp âm thanh đi đường riêng về Master.
	for bus_name:String in ["Ambience","Music","Voice","Foley"]:
		if AudioServer.get_bus_index(bus_name)>=0:continue
		AudioServer.add_bus()
		var index:int=AudioServer.bus_count-1
		AudioServer.set_bus_name(index,bus_name)
		AudioServer.set_bus_send(index,"Master")
	ambience.bus="Ambience"
	score.bus="Music"
	voice.bus="Voice"
	foley_player.bus="Foley"
	step_player.bus="Foley"
	horror.ghost.bus="Foley"

func setup_rain_spots():
	# Mưa dội trên mái tôn ở hiên và mái sân: nghe được hướng của hai chỗ An phải quay lại.
	for spot:Array in [[Vector3(4.4,5.0,-8.6),-13.0],[Vector3(0.0,2.5,6.2),-15.0]]:
		var emitter:=AudioStreamPlayer3D.new()
		emitter.bus="Ambience"
		emitter.unit_size=4.0
		emitter.max_distance=18.0
		emitter.volume_db=spot[1]
		emitter.set_meta("base_db",spot[1])
		emitter.position=spot[0]
		add_child(emitter)
		rain_spots.append(emitter)

func play_sound(id:String,channel:AudioStreamPlayer,db:float):
	channel.stream=audio_asset(id)
	channel.volume_db=db
	channel.play()

func play_loop(id:String,channel:AudioStreamPlayer,db:float):
	var resource:AudioStreamOggVorbis=audio_asset(id).duplicate()
	resource.loop=true
	channel.stream=resource
	channel.volume_db=db
	channel.play()

func say(id:String,who:String):
	play_sound("v_"+id,voice,-1)
	caption(who+"   ·   "+str(speech[id]),maxf(3.2,voice.stream.get_length()+.5))

func caption(s:String,seconds:float):
	subtitle_left=seconds
	ui.subtitle(s if subtitles else "")

func _process(dt:float):
	_tick_opening(dt)
	if subtitle_left>0 and modal=="":
		subtitle_left-=dt
		if subtitle_left<=0:ui.subtitle("")
	if rule_pending and modal=="":
		rule_delay-=dt
		if rule_delay<=0:
			rule_pending=false
			caption(Archive.RULE,9.0)
	if modal=="" and player.position.y< -2:
		move_to_checkpoint()
	if modal=="" and story.cp==3 and not played_chair:
		if player.position.distance_to(Vector3(4.67,1.59,.15))<1.5 and player.eyes.is_position_in_frustum(world.targets.letter):
			trigger_chair()
	if voice.playing:
		ambience.volume_db=move_toward(ambience.volume_db,-21,dt*18)
	else:
		ambience.volume_db=move_toward(ambience.volume_db,-15,dt*12)
	for emitter:AudioStreamPlayer3D in rain_spots:
		var base:float=emitter.get_meta("base_db")
		emitter.volume_db=move_toward(emitter.volume_db,base-6.0 if voice.playing else base,dt*12.0)
	if modal=="":
		var target:=objective_pos()
		var far:float=player.position.distance_to(target)
		beacon.position=target+Vector3(0,0.42,0)
		beacon.rotation.y+=dt*1.4
		# Ẩn vòng khi đã tới gần và trong lúc hiện diện xuất hiện, để cảnh kinh dị không có vật lạ.
		beacon.visible=far>3.6 and horror.stage==0
		beacon.scale=Vector3.ONE*(1.0+0.07*sin(Time.get_ticks_msec()*0.0024))
		ui.status_text.text=("● MÁY ĐANG GHI" if horror.recording else "○ MÁY ĐÃ DỪNG")+"   ·   "+binding("tape")+" dừng máy   ·   cách "+str(roundi(far))+" m"

func _input(event:InputEvent):
	if not ui.root:return
	# Sau khi alt-tab, chuột có thể bị nhả: bấm chuột lần nữa là khoá lại để nhìn quanh.
	if event is InputEventMouseButton and event.pressed and modal=="" and player.active and Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	if not pending_binding.is_empty() and event is InputEventKey and event.pressed and not event.echo:
		var action:=pending_binding
		pending_binding=""
		if event.keycode!=KEY_ESCAPE:
			for id:String in KEY_NAMES:
				var old:InputEventKey=InputMap.action_get_events(id)[0]
				if id!=action and old.physical_keycode==event.physical_keycode:
					menu("keys","Cài đặt","Phím đã dùng","Chọn một phím còn trống.",[["Quay lại",keys_menu]])
					get_viewport().set_input_as_handled()
					return
			settings.set_value("keys",action,event.physical_keycode)
			settings.save("user://settings.cfg")
			configure_input()
		keys_menu()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel") and not event.is_echo():
		get_viewport().set_input_as_handled()
		match modal:
			"": pause_menu()
			"title": pass
			"settings","keys": settings_back()
			"credits":title_menu()
			"confirm_new","about":title_menu()
			_: resume()
	elif event.is_action_pressed("journal") and not event.is_echo() and modal in ["","journal","samples","notes"]:
		get_viewport().set_input_as_handled()
		if modal=="":journal()
		else:resume()
	elif event.is_action_pressed("tape") and not event.is_echo() and modal=="":
		get_viewport().set_input_as_handled()
		horror.set_recording(not horror.recording)

func menu(id:String,kicker:String,heading:String,body:String,opts:Array,cover:=false):
	modal=id
	player.active=false
	player.velocity=Vector3.ZERO
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	ui.page(kicker,heading,body,opts,cover)

func resume():
	if modal=="title":return
	if not ambience.playing:play_loop("rain",ambience,-15)
	if not score.playing:play_loop("music",score,-22)
	start_rain_spots()
	modal=""
	ui.clear_panel()
	player.active=true
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	refresh()
	show_focus(player.focus_id)

func title_menu():
	halt_audio()
	var opts:Array=[]
	var d:=Slots.latest(SLOT)
	if not d.is_empty():opts.append(["Tiếp tục   ·   Điểm lưu "+str(int(d.save.cp)),load_progress])
	opts.append(["Bắt đầu đêm mưa",func():
		if not d.is_empty():menu("confirm_new","Bến Dâu","Bắt đầu lượt mới?","Lượt mới sẽ thay tiến độ hiện tại. Các kết đã xem được giữ trong hồ sơ.",[["Giữ lượt hiện tại",title_menu],["Bắt đầu lượt mới",new_game]])
		else:new_game()])
	opts.append(["Âm thanh và điều khiển",func():pending_return=title_menu;options_menu()])
	opts.append(["Thông tin tác phẩm",about])
	opts.append(["Thoát game",quit_clean])
	menu("title","Bến Dâu  /  Hà Nội, 2012  ·  Bản "+ProjectSettings.get_setting("application/config/version"),"Mặt B của cơn mưa","Mười bốn năm sau đêm điểm danh, An trở về dãy nhà cũ để trả một cuộn băng cho người từng cất tiếng trong đó.",opts,true)

func about():
	menu("about","Hồ sơ tác phẩm","Một dãy nhà, hai mặt băng","Truyện hư cấu về sinh hoạt chung ở Hà Nội. Tranh concept được tạo bằng ImageGen. Kiến trúc, mô hình, hiệu ứng, nhạc và âm vật được dựng riêng. Giọng đọc tổng hợp tiếng Việt bằng Piper với giọng VAIS-1000.\n\nGodot Engine 4.4.1. Thông tin ghi công và nguồn âm giọng có trong tệp THIRD_PARTY của bản phát hành.",[["Trở về",title_menu]],true)

func new_game():
	story=Story.new()
	got_machine=false
	got_message=false
	heard_a=false
	notes_seen=[]
	indexed=[]
	played_chair=false
	cards=[]
	current_puzzle=""
	world.chair.rotation.z=0
	world.evidence_paper.hide()
	save_progress()
	move_to_checkpoint()
	horror.sync(0)
	rule_taught=false
	rule_pending=false
	last_cp=0
	modal="intro"
	resume()
	opening()

func move_to_checkpoint():
	var points:=[Vector3(0,.04,7.58),Vector3(-1.6,3.18,-7.61),Vector3(-1.5,3.18,-6.42),Vector3(4.73,.05,6.75),Vector3(-1.55,3.18,-7.55),Vector3(4.28,3.18,-7.57),Vector3(3.85,3.18,-7.02),Vector3(-1.42,3.18,-7.61)]
	var ids:=["intro","book","gau","letter","deck","phone","deck","deck"]
	player.position=points[story.cp]
	player.velocity=Vector3.ZERO
	player.aim(world.targets[ids[story.cp]]-(player.position+Vector3.UP*1.55))
	player.has_machine=story.cp>0 or got_machine

func save_progress():
	if not Slots.commit(SLOT,story):
		save_warning="Tiến độ đang ở trong phiên. Ghi đĩa chưa thành công."
	else:save_warning=""
	profile.set_value("journal","notes",notes_seen)
	profile.set_value("journal","indexed",indexed)
	profile.save("user://profile.cfg")

func load_progress():
	var data:=Slots.latest(SLOT)
	if data.is_empty():
		menu("about","Tiến độ","Chưa đọc được điểm lưu","Có thể bắt đầu một lượt mới.",[["Trở về",title_menu]])
		return
	story=Story.from_checkpoint(data.save)
	notes_seen=profile.get_value("journal","notes",[])
	indexed=profile.get_value("journal","indexed",[])
	got_machine=story.cp>0
	got_message=got_machine
	heard_a=got_machine
	played_chair=story.cp>=4
	world.chair.rotation.z=-.13 if played_chair else 0.0
	world.evidence_paper.hide()
	cards=[]
	current_puzzle=""
	move_to_checkpoint()
	horror.sync(story.cp)
	rule_taught=story.cp>=2
	rule_pending=false
	last_cp=story.cp
	modal="load"
	resume()

func refresh():
	var goal:String=Archive.GOALS[story.cp]
	if story.cp==2:goal+="   "+str(story.evidence.size())+"/3"
	if not story.ending.is_empty():goal="Mang bì xuống bàn dưới mái hiên để bàn giao"
	ui.goal_text.text=goal+"    ·    "+binding("journal")+"  Sổ"
	world.envelope.visible=story.cp<4
	player.has_machine=got_machine or story.cp>0
	if not save_warning.is_empty():ui.goal_text.text+="   /   "+save_warning
	if story.cp!=last_cp:
		if last_cp>=0 and story.cp>0 and story.ending.is_empty():
			caption("✓ "+str(Archive.DONE[story.cp]),4.5)
		last_cp=story.cp

func hint()->String:
	return str(Archive.HINT[story.cp][0])

func teach_rule():
	if rule_taught:return
	rule_taught=true
	# Giữ phụ đề của tình huống đang diễn ra cho đọc trọn, rồi mới đưa ra quy tắc.
	rule_pending=true
	rule_delay=maxf(subtitle_left,0.0)+0.5

func objective_pos()->Vector3:
	if not story.ending.is_empty():return world.targets["intro"]
	match story.cp:
		0:return world.targets["intro"]
		1:return world.targets["book"]
		2:
			for id:String in ["gau","cua","mua"]:
				if id not in story.evidence:return world.targets[id]
			return world.targets["gau"]
		3:return world.targets["letter"]
		5:return world.targets["phone"]
	return world.targets["deck"]

func _make_beacon()->Node3D:
	var n:=Node3D.new()
	var ring:=MeshInstance3D.new()
	var torus:=TorusMesh.new()
	# Vòng dẫn đường phải mảnh và dịu: nó chỉ để chỉ hướng, không được thành vệt trắng lấn át cảnh.
	torus.inner_radius=0.118
	torus.outer_radius=0.128
	ring.mesh=torus
	var m:=StandardMaterial3D.new()
	m.albedo_color=Color("#acc8bb")
	m.emission_enabled=true
	m.emission=Color("#acc8bb")
	m.emission_energy_multiplier=0.5
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material_override=m
	ring.rotation.x=PI/2
	n.add_child(ring)
	var lamp:=OmniLight3D.new()
	lamp.light_color=Color("#acc8bb")
	lamp.light_energy=0.45
	lamp.omni_range=2.4
	n.add_child(lamp)
	return n

func opening():
	opening_step=0
	opening_t=0.0
	caption("Bến Dâu, khu tập thể dãy B — Hà Nội, một đêm mưa năm 2012.",5.5)

## Mở đầu chạy theo đồng hồ trong _process chứ không dùng coroutine: thoát game giữa chừng
## không để lại GDScriptFunctionState đang treo, nên không còn cảnh báo rò rỉ ObjectDB lúc tắt.
func _tick_opening(dt:float):
	if opening_step<0:return
	opening_t+=dt
	if opening_step==0 and opening_t>=5.7:
		if modal!="" or story.cp!=0:
			opening_step=-1
			return
		opening_step=1
		caption("An trở về để trả cuộn băng của mẹ. Hảo nhắn: “Cuộn băng đêm 1998 vẫn còn ở phòng trực.”",7.0)
	elif opening_step==1 and opening_t>=12.9:
		if modal!="" or story.cp!=0:
			opening_step=-1
			return
		opening_step=2
		caption("Việc đầu tiên: nhấc chiếc máy ghi trên bàn dưới mái hiên. Đi bằng "+binding("forward")+binding("left")+binding("back")+binding("right")+", nhìn bằng chuột, bấm "+binding("use")+".",9.0)

func show_focus(id:String):
	ui.prompt_text.text=binding("use")+"   "+str(world.target_names.get(id,"")) if not id.is_empty() else ""

func pause_menu():
	menu("pause","Bến Dâu","Tạm dừng","Tiến độ được lưu ở cuối từng chặng.\n"+str(Archive.GOALS[story.cp]),[["Tiếp tục đi",resume],["Mở sổ An",journal],["Cài đặt",func():pending_return=pause_menu;options_menu()],["Về màn hình chính",title_menu]])
func settings_back():
	if pending_return.is_valid():pending_return.call()
	else:pause_menu()
func cycle_setting(id:String,values:Array):
	var current= settings.get_value("options",id,values[0])
	settings.set_value("options",id,values[(values.find(current)+1)%values.size()])
	settings.save("user://settings.cfg")
	apply_settings()
	options_menu()
func options_menu():
	var opts:Array=[
		["Âm lượng   "+str(roundi(settings.get_value("options","volume",.82)*100))+"%",cycle_setting.bind("volume",[.82,.55,.28,0.0,1.0])],
		["Phụ đề khi di chuyển   "+("Bật" if subtitles else "Tắt"),cycle_setting.bind("subtitles",[true,false])],
		["Cỡ chữ   "+str(roundi(ui.zoom*100))+"%",cycle_setting.bind("zoom",[1.0,1.35,2.0])],
		["Hù nhẹ   "+("Bật" if mild else "Tắt"),cycle_setting.bind("mild",[false,true])],
		["Góc nhìn dọc   "+str(int(player.eyes.fov))+"°",cycle_setting.bind("fov",[68,75,85,55])],
		["Độ nhạy chuột   "+str(snappedf(player.sensitivity*1000,.1)),cycle_setting.bind("sensitivity",[.0024,.0035,.0015])],
		["Hạt mưa   "+("Bật" if world.rain_mesh.visible else "Tắt"),cycle_setting.bind("rain",[true,false])],
		["Đổi phím",keys_menu],["Trở lại",settings_back]]
	menu("settings","Tùy chọn","Âm thanh và điều khiển","Chọn một dòng để đổi mức. Camera đứng vững khi bước. Bản chép trong sổ luôn đọc được.",opts)
func keys_menu():
	var opts:Array=[]
	for id:String in KEY_NAMES:opts.append([id+"      "+binding(id),wait_key.bind(id)])
	opts.append(["Trở lại",options_menu])
	menu("keys","Điều khiển","Đổi phím","Chọn một hành động, rồi nhấn phím mới.",opts)
func wait_key(id:String):
	pending_binding=id
	menu("keys","Điều khiển","Nhấn phím mới",id+"  ·  Esc để hủy.",[])

func interact(id:String):
	if modal!="":return
	play_sound("click",foley_player,-15)
	if id.begins_with("note_"):
		read_note(id.trim_prefix("note_"),resume)
		return
	match id:
		"intro","intro_phone":
			if story.ending!="":end_scene()
			else:intro_menu()
		"book":
			if story.cp==1:puzzle("route")
			elif story.cp<1:message("Sổ trực chưa mở","Trên bàn dưới sân còn máy của An và lời nhắn của Hảo.")
			else:message("Sổ trực dãy B","20:07 — Băng A ngắt ở chữ bếp.\n20:09 — Sổ đã ghi đủ người.\n\nQuy ước của tổ trực: đi từ sân, qua bếp, cuối cùng lên gác.")
		"gau","cua","mua":listen_sample(id)
		"letter":open_letter()
		"deck":
			if story.cp==4:
				if story.p2_solved:transcript(0)
				else:puzzle("markers")
			elif story.cp==6:copy_menu()
			elif story.cp==7:
				if story.ending.is_empty():choose_menu()
				else:message("Bản chép đã đóng bì","An mang bì riêng xuống chiếc bàn nơi cô đã nhấc máy.")
			else:message("Đầu băng hai hộc","Hộc trái để nghe. Hộc phải để chép. "+hint())
		"phone":
			if story.cp==5:phone_menu()
			elif story.cp>=6:message("Lời Hảo","“Bản đủ thì gửi riêng cho tớ. Hồ sơ của nhà chỉ để câu Bếp đã lên gác đủ. Đừng ghi tên.”")
			else:message("Điện thoại ngoài hiên","An muốn nghe hết cuộn băng trước khi gọi lại. "+str(Archive.GOALS[story.cp]))

func message(title:String,body:String):
	menu("read","Sổ của An",title,body,[["Khép lại",resume]])

func intro_menu():
	var opts:Array=[]
	opts.append(["Nghe lời nhắn của Hảo"+("   ✓" if got_message else ""),func():got_message=true;say("intro","Hảo");intro_detail("Tin nhắn năm 2012",speech.intro)])
	opts.append(["Nhấc máy và nghe mặt A"+("   ✓" if heard_a else ""),func():got_machine=true;heard_a=true;say("side_a","Liên");intro_detail("Mặt A   /   20:07",str(speech.side_a)+"\n\n[Phím dừng. Một tiếng gáo lại vọng tới từ bếp.]")])
	if got_message and heard_a and story.cp==0:opts.append(["Cất máy, đi tìm sổ trực",func():
		if story.begin(got_machine,heard_a,got_message):save_progress()
		resume();say("stop","An")])
	opts.append(["Rời bàn",resume])
	menu("intro","C01   /   Bàn dưới mái hiên","Chiếc máy của mẹ","Bên máy nghe là chiếc điện thoại có một tin nhắn chưa mở. Mưa quẩn ngoài sân. Trong phòng trực tầng trên vẫn sáng đèn.",opts)
func intro_detail(title:String,body:String):
	menu("intro","Bản chép",title,body,[["Trở lại chiếc bàn",intro_menu]])

func puzzle(id:String):
	if current_puzzle!=id:
		current_puzzle=id
		cards=[]
		hint_level=0
	draw_puzzle("")
func draw_puzzle(feedback:String):
	var route:=current_puzzle=="route"
	var pool:Array=["gac","san","bep"] if route else ["mua","gau","cua"]
	var opts:Array=[]
	for key:String in pool:
		if key not in cards:opts.append(["Đặt thẻ   ·   "+str(SOUND_NAMES[key]),select_card.bind(key)])
	if not cards.is_empty():opts.append(["Nhấc thẻ cuối ra",func():cards.pop_back();draw_puzzle("")])
	if cards.size()==3:opts.push_front(["Đối chiếu ba thẻ",check_puzzle])
	opts.append(["Đọc chứng cứ / gợi ý",puzzle_hint])
	opts.append(["Rời bàn",resume])
	var names:PackedStringArray=[]
	for key:String in cards:names.append(SOUND_NAMES[key])
	while names.size()<3:names.append("_____")
	var clue:="“Bắt đầu ở sân. Qua chỗ lấy nước. Cuối cùng lên nơi khô nhất.”" if route else "Tờ giấy của An: “Con nghe gáo trước. Con chạy tới cửa. Lúc ngẩng lên mới nghe mưa trên tôn.”"
	var body:=clue+"\n\n"+ "     →     ".join(names)
	if feedback!="":body+="\n\n"+feedback
	menu("puzzle","C02   /   Sổ điểm danh" if route else "C05   /   Cuộn B","Tuyến kiểm đếm" if route else "Ba mốc âm thanh",body,opts)
func select_card(key:String):
	if key not in cards:cards.append(key)
	if key in Story.MARKERS:play_sound(key,foley_player,-8)
	draw_puzzle("")
func puzzle_hint():
	hint_level+=1
	var tips:=["Tờ bìa ghi cách đi theo từng chỗ.","Chỗ lấy nước đứng giữa sân và gác.","Lần lượt chọn Sân, Bếp, Gác."] if current_puzzle=="route" else ["Nghe lại hoặc đọc ba mẫu trong sổ.","Mưa ở đây là tiếng mưa sát mái sau khi qua cửa.","Lần lượt chọn Gáo, Cửa, Mưa sát mái."]
	draw_puzzle(tips[mini(hint_level,3)-1])
func check_puzzle():
	var route:=current_puzzle=="route"
	var ok:bool=story.solve_route(cards) if route else story.arrange_markers(cards)
	if not ok:
		draw_puzzle("Hai mép ghi chú chưa khớp. Nhấc thẻ cuối để sửa hoặc xem gợi ý.")
		return
	current_puzzle=""
	cards=[]
	if route:
		save_progress()
		say("ledger","An")
		message("Hai phút còn thiếu","20:07 — Băng dừng giữa câu.\n20:09 — Mẹ ghi đủ người vào sổ.\n\nGiữa hai mốc có tiếng gì ở bếp? Xuống tầng đất, thử gáo, chốt cửa và mép mái.")
	else:transcript(0)
func listen_sample(id:String):
	var items={"gau":["Gáo nhôm","Hai tiếng nhôm chạm vành men.","gau_line"],"cua":["Chốt cửa bếp","Chân cửa cạ nền, rồi ngừng.","door_line"],"mua":["Mưa sát mái","Tiếng hạt mưa gõ đều trên tôn, gần hơn tiếng mưa ngoài sân.","rain_line"]}
	var row:Array=items[id]
	play_sound(id,foley_player,-5)
	if story.cp==2:
		var previous:int=story.cp
		story.sample(id)
		if previous!=story.cp:save_progress()
	var status:="Mẫu đã ghi trong sổ." if story.evidence.has(id) else "Trở lại ghi mẫu sau khi đã xem sổ trực."
	menu("sample","Bếp chung   /   Mẫu hiện trường",row[0],"["+str(row[1])+"]\n\nAn: “"+str(speech[row[2]])+"”\n\n"+status,[["Nghe lại tiếng vật",func():play_sound(id,foley_player,-5)],["Nghe An nhận xét",func():say(row[2],"An")],["Rời vật",resume]])
func trigger_chair():
	if played_chair:return
	played_chair=true
	var tw:=create_tween()
	tw.tween_property(world.chair,"rotation:z",-.13,.65 if mild else .16)
	play_sound("chair",foley_player,-17 if mild else -6)
	caption("[Chiếc ghế sụt một chân. Áo mưa tuột xuống.]",4.0)
func open_letter():
	if story.cp<3:
		message("Áo mưa trên ghế","Mép áo che một bì giấy. "+str(Archive.GOALS[story.cp]))
		return
	if story.cp==3:trigger_chair()
	var opts:Array=[]
	if story.cp==3:opts.append(["Cất cuộn B và tờ giấy",func():story.take_b();save_progress();resume();say("letter","An")])
	opts.append(["Khép lại",resume])
	menu("letter","C04   /   Chiếu nghỉ","Bì B — bản giữ lại","Trên mặt bì, mẹ An viết: “Để khô. Khi chép, nhớ giữ cả chỗ im.”\n\nTrong bì có cuộn sao B. Liên đã nối âm hiện trường từ máy của An với phần kiểm tra ghi sau đó ở gác. Tờ giấy năm 1998 ghi: “Con nghe gáo trước. Con chạy tới cửa. Lúc ngẩng lên mới nghe mưa trên tôn.”",opts)
func transcript(part:int):
	transcript_part=part
	var ids:=["child_an","lien","full","an_understand"]
	var who:=["An lúc nhỏ, nhắc lại","Liên trên băng","Hảo trên băng","An hiện tại"]
	say(ids[part],who[part])
	var opts:Array=[["Nghe lại",transcript.bind(part)]]
	if part<3:opts.push_front(["Đọc tiếp",transcript.bind(part+1)])
	else:opts.push_front(["Ghi vào sổ và gọi Hảo",func():story.finish_transcript();save_progress();resume()])
	opts.append(["Tạm rời bàn",resume])
	menu("transcript","C05   /   Kiểm tra sau sự việc","Khoảng lặng có người nghe",str(who[part])+"\n“"+str(speech[ids[part]])+"”\n\nGhi kiểm tra lúc 20:09, sau khi An và Hảo đã từ bếp lên gác. "+str(part+1)+"/4",opts)
func phone_menu():
	say("phone","Hảo")
	var opts:Array=[]
	for key in ["mother","bag"]:
		if key not in story.topics:opts.append(["Hỏi về mẹ" if key=="mother" else "Hỏi về chiếc túi",phone_topic.bind(key)])
	if not story.topics.is_empty():opts.append(["Hỏi Hảo muốn dùng băng thế nào",consent_menu])
	opts.append(["Ngắt máy, gọi lại sau",resume])
	menu("phone","C06   /   Cuộc gọi hiện tại","Hảo nhấc máy","An: “Cậu nghe được không? Mình tìm được cả đoạn sau.”\n\nHảo: “Ừ, tớ vừa ra cửa. Cậu nói đi.”",opts)
func phone_topic(key:String):
	story.ask(key)
	say(key,"Hảo")
	menu("phone","C06   /   Hồi ức","Một bên tai nghe" if key=="mother" else "Góc vở bị nhăn",str(speech[key]),[["Tiếp tục cuộc gọi",phone_menu],["Hỏi về quyền lưu băng",consent_menu]])
func consent_menu():
	say("consent","Hảo")
	menu("consent","C06   /   Lời nhắn cho An","Ai được nghe?","An: “Cậu muốn mình làm gì với băng?”\n\nHảo: “"+str(speech.consent)+"”",[["Đã nghe / đọc. Ghi lời Hảo vào sổ",func():story.acknowledge_consent();save_progress();resume()],["Nghe lại",consent_menu],["Gọi tiếp sau",resume]])
func copy_menu(feedback:=""):
	var opts:Array=[]
	for k in ["chep","noi_bo","kiem_am"]:
		opts.append([{"noi_bo":"NỘI BỘ","kiem_am":"KIỂM ÂM","chep":"CHÉP"}[k],operate.bind(k)])
	opts.append(["Rời bàn",resume])
	menu("copy","C07   /   Hai hộc băng","Chép bản dành riêng","Hộc trái: cuộn B. Hộc phải: băng trắng đã lắp.\n\nThẻ của Liên: “Để đường NỘI BỘ. Bấm KIỂM ÂM nghe thử hai hộc. Đèn đều mới bấm CHÉP.”\n\nĐã thực hiện "+str(story.copy_step)+"/3.  "+feedback,opts)
func operate(action:String):
	if not story.operate(action):
		copy_menu("Bước này chưa phù hợp. Xem lại thẻ chỉ dẫn.")
		return
	play_sound("copy" if action=="chep" else "click",foley_player,-6)
	if story.cp==7:
		save_progress()
		choose_menu()
	else:copy_menu("Đã nhận tín hiệu ở hộc máy.")
func choose_menu():
	menu("choice","C07   /   Phạm vi bàn giao","Một cuộn băng, hai chiếc bì","Bản đầy đủ đã chép xong cho Hảo. Có thể thêm đúng một câu vô danh vào hồ sơ dãy B. Nghe thử câu được phép trước khi chọn.",[["Nghe thử câu trích Q01",func():say("q01","Hảo trên băng")],["Chỉ gửi bản đầy đủ cho Hảo",confirm_choice.bind("PRIVATE")],["Gửi Hảo và lưu một câu vô danh",confirm_choice.bind("EXCERPT")],["Rời bàn",resume]])
func confirm_choice(which:String):
	var text:="Hảo nhận bản đầy đủ. Hồ sơ dãy B để trống." if which=="PRIVATE" else "Hảo nhận bản đầy đủ. Hồ sơ chỉ giữ câu “Bếp đã lên gác đủ.” Phiếu không kèm tên."
	menu("confirm","C07   /   Xem trước","Gập bì bàn giao",text,[["Xem lại",choose_menu],["Xác nhận và mang bì xuống sân",seal.bind(which)]])
func seal(which:String):
	if story.choose(which).is_empty():return
	world.evidence_paper.visible=which=="EXCERPT"
	resume()
	say("private" if which=="PRIVATE" else "excerpt","An")
func end_scene():
	var which:String=story.ending
	if which not in receipts:receipts.append(which)
	profile.set_value("history","endings",receipts)
	profile.save("user://profile.cfg")
	say("end_private" if which=="PRIVATE" else "end_excerpt","Hảo")
	menu("end","C08   /   Bàn giao","Giữ riêng" if which=="PRIVATE" else "Một câu trong sổ","Hảo: “"+str(speech["end_private" if which=="PRIVATE" else "end_excerpt"])+"”\n\n"+("Giấy lót ôm lấy chiếc hộp. Giọt nước rơi vào lòng gáo." if which=="PRIVATE" else "Một tấm phiếu còn trên bàn trực. Từ tai nghe, câu điểm danh khép lại."),[["Bấm dừng máy",credits]])
func credits():
	voice.stop()
	play_sound("click",foley_player,-5)
	menu("credits","Bến Dâu   /   Hết","Mặt B của cơn mưa","Cảm ơn bạn đã nghe hết khoảng lặng.\n\nThiết kế, kịch bản, tranh, mô hình và âm thanh thực hiện cho dự án Bến Dâu. Giọng đọc tổng hợp Piper / VAIS-1000. Godot Engine.\n\nĐã xem "+str(receipts.size())+"/2 kết thúc.",[["Trở lại bàn chép",load_progress],["Về màn hình chính",title_menu]],true)
func journal():
	var hints:Array=Archive.HINT[story.cp]
	hint_level=mini(hint_level,hints.size()-1)
	var body:String=Archive.GOALS[story.cp]+"\n\nGợi ý "+str(hint_level+1)+"/3: "+str(hints[hint_level])
	if story.ending!="":body="Bì đã niêm. Trở về bàn đầu tiên ở sân để bàn giao."
	if story.cp>=1:body+="\n\nHảo nhờ tìm cuộn băng. Mặt A ngắt ở chữ bếp."
	if story.cp>=2:body+="\n20:07 — băng ngắt. 20:09 — sổ ghi đủ."
	if story.cp>=5:body+="\nHảo đã lên gác. Liên tắt loa để nghe tiếng gọi."
	if story.cp>=6:body+="\nHảo nhận bản đủ. Hồ sơ chỉ được giữ Q01, không có tên."
	if rule_taught:body+="\n\n"+str(Archive.RULE)
	menu("journal","Sổ An   /   Việc đang làm","Nhật ký đêm mưa",body,[["Gợi ý tiếp theo   "+str(hint_level+1)+"/3",func():hint_level=(hint_level+1)%3;journal()],["Vật chứng và bản chép",sample_journal],["Những mẩu giấy đã đọc   "+str(notes_seen.size())+"/8",notes_menu],["Cất sổ",resume]])
func sample_journal():
	var opts:Array=[]
	for key:String in story.evidence:opts.append(["Nghe lại   ·   "+str(SOUND_NAMES[key]),func():play_sound(key,foley_player,-6)])
	if story.cp>=5:opts.append(["Nghe lại câu của Hảo trên cuộn B",func():say("full","Hảo trên băng")])
	opts.append(["Trở về sổ",journal])
	var body:="Các mẫu được ghi khi An tự chạm vào vật ở gian bếp."
	if story.evidence.has("gau"):body+="\nGáo: hai tiếng nhôm chạm men."
	if story.evidence.has("cua"):body+="\nCửa: chân gỗ cạ nền rồi ngừng."
	if story.evidence.has("mua"):body+="\nMưa: hạt gõ sát mái tôn."
	if story.cp>=5:body+="\n\nHảo trên băng: “Bếp đã lên gác đủ. Còn tên cháu, cô đừng đọc.”"
	menu("samples","Sổ An","Vật chứng và bản chép",body,opts)
func notes_menu():
	var opts:Array=[]
	for id:String in notes_seen:opts.append([Archive.NOTES[id][0],read_note.bind(id,notes_menu)])
	opts.append(["Trở về sổ",journal])
	menu("notes","Sổ An   /   Lưu trữ","Lề giấy của dãy B","Tám giá hồ sơ ở sân và hành lang có bản đọc hồi ức riêng. Mở mục rồi chọn Nghe và đối chiếu hồi ức. Đã đối chiếu "+str(indexed.size())+"/8.",opts)
func read_note(id:String,back:Callable):
	if not Archive.NOTES.has(id):return
	if id not in notes_seen:notes_seen.append(id)
	var row:Array=Archive.NOTES[id]
	menu("note","Dãy B   /   Mẩu lưu trữ",row[0],row[1],[["Nghe và đối chiếu hồi ức",oral_page.bind(id,back)],["Gấp giấy lại",back]])

var quitting:=false
func halt_audio():
	for channel in [ambience,score,voice,foley_player,step_player]:
		if is_instance_valid(channel):
			channel.stop()
			channel.stream=null
	for emitter:AudioStreamPlayer3D in rain_spots:
		if is_instance_valid(emitter):
			emitter.stop()
			emitter.stream=null

func start_rain_spots():
	for emitter:AudioStreamPlayer3D in rain_spots:
		if emitter.stream==null:
			var resource:AudioStreamOggVorbis=audio_asset("rain").duplicate()
			resource.loop=true
			emitter.stream=resource
		if not emitter.playing:emitter.play()

func quit_clean():
	if quitting:return
	quitting=true
	halt_audio()
	await get_tree().create_timer(.25).timeout
	get_tree().quit()

func _notification(what:int):
	if what==NOTIFICATION_WM_CLOSE_REQUEST and is_inside_tree():
		quit_clean()
	elif what==NOTIFICATION_APPLICATION_FOCUS_IN and modal=="" and player.active:
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func _exit_tree():
	halt_audio()

func oral_page(id:String,back:Callable):
	var item:Array=oral[id]
	play_sound("oral_"+id,voice,-2)
	menu("note","Lưu trữ Bến Dâu   /   Giọng đọc",item[0],item[1],[["Đối chiếu chi tiết",oral_question.bind(id,back)],["Gấp giấy lại",func():voice.stop();back.call()]])

func oral_question(id:String,back:Callable,feedback:=""):
	var item:Array=oral[id]
	voice.stop()
	var opts:Array=[[item[3],index_oral.bind(id,back)],[item[4],oral_question.bind(id,back,"Đối chiếu lại đoạn ghi của An.")]]
	if id.length()%2:opts.reverse()
	opts.append(["Đọc / nghe lại",oral_page.bind(id,back)])
	menu("note","Phiếu đối chiếu",item[0],str(item[2])+"\\n"+feedback,opts)

func index_oral(id:String,back:Callable):
	if id not in indexed:indexed.append(id)
	profile.set_value("journal","notes",notes_seen)
	profile.set_value("journal","indexed",indexed)
	profile.save("user://profile.cfg")
	menu("note","Lưu trữ Bến Dâu","Đã đối chiếu "+str(indexed.size())+"/8",str(oral[id][3])+"."+("\\n\\nTám phiếu đã đủ. An gài sơ đồ, nét vá, hai mốc giờ và hình đôi giày vào cùng một bìa. Bên trong bìa, cô chừa một ô cho người sẽ nhận lại cuộn băng." if indexed.size()==8 else ""),[["Gấp giấy lại",back]])
