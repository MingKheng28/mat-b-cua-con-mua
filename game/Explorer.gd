extends CharacterBody3D

signal used(id:String)
signal inspected(id:String)
signal footstep
var eyes:=Camera3D.new()
var ray:=RayCast3D.new()
var viewmodel:=Node3D.new()
var active:=false
var pitch:=0.0
var sensitivity:=.0024
var step_distance:=0.0
var step_last:=Vector3.ZERO
var focus_id:=""
var has_machine:=false
var recording: Node3D
var legs:Node3D

func setup():
	var collider:=CollisionShape3D.new()
	var capsule:=CapsuleShape3D.new()
	capsule.radius=.27
	capsule.height=1.67
	collider.shape=capsule
	collider.position.y=.835
	add_child(collider)
	floor_snap_length=.35
	floor_max_angle=deg_to_rad(52)
	eyes.position.y=1.55
	eyes.fov=68
	eyes.near=.04
	add_child(eyes)
	eyes.add_child(ray)
	ray.target_position=Vector3(0,0,-1.85)
	ray.collision_mask=3
	ray.add_exception(self)
	ray.enabled=true
	eyes.add_child(viewmodel)
	var arms:Node3D=preload("res://models/An_hands.glb").instantiate()
	arms.rotation.x=deg_to_rad(70)
	arms.scale=Vector3.ONE*.55
	arms.position=Vector3(.15,-.43,-.80)
	viewmodel.add_child(arms)
	recording=Node3D.new()
	viewmodel.add_child(recording)
	recording.position=Vector3(.13,-.205,-.40)
	recording.rotation.x=-.28
	var shell:=MeshInstance3D.new()
	var cube:=BoxMesh.new()
	cube.size=Vector3(.135,.086,.08)
	shell.mesh=cube
	var m:=StandardMaterial3D.new()
	m.albedo_color=Color("#97978a")
	m.roughness=.6
	shell.material_override=m
	recording.add_child(shell)
	var face:=MeshInstance3D.new()
	var plate:=BoxMesh.new()
	plate.size=Vector3(.091,.012,.047)
	face.mesh=plate
	var dark:=StandardMaterial3D.new()
	dark.albedo_color=Color("#23342e")
	face.material_override=dark
	face.position.y=.045
	recording.add_child(face)
	var cover:=MeshInstance3D.new()
	var quad:=QuadMesh.new()
	quad.size=Vector2(.131,.084)
	cover.mesh=quad
	var ink:=StandardMaterial3D.new()
	ink.albedo_texture=preload("res://art/recorder.jpg")
	ink.roughness=.65
	cover.material_override=ink
	cover.position.z=.041
	recording.add_child(cover)
	recording.hide()
	legs=preload("res://models/An_legs.glb").instantiate()
	legs.scale=Vector3.ONE*.89
	legs.position=Vector3(0,0,.17)
	legs.rotation.y=PI
	add_child(legs)
func aim(dir:Vector3):
	var flat:=Vector2(dir.x,dir.z).length()
	rotation.y=atan2(-dir.x,-dir.z)
	pitch=clampf(atan2(dir.y,flat),-1.27,1.27)
	eyes.rotation.x=pitch
func _unhandled_input(event:InputEvent):
	if not active:return
	if event is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		rotation.y-=event.relative.x*sensitivity
		pitch=clampf(pitch-event.relative.y*sensitivity,-1.27,1.27)
		eyes.rotation.x=pitch
	if event.is_action_pressed("use") and not event.is_echo():
		ray.force_raycast_update()
		var obj=ray.get_collider()
		if obj and obj.has_meta("action_id"):
			used.emit(str(obj.get_meta("action_id")))
			get_viewport().set_input_as_handled()
func _physics_process(dt:float):
	if not active:return
	var axis:=Input.get_vector("left","right","forward","back")
	var direction:=transform.basis*Vector3(axis.x,0,axis.y)
	velocity.x=move_toward(velocity.x,direction.x*2.1,9.0*dt)
	velocity.z=move_toward(velocity.z,direction.z*2.1,9.0*dt)
	if not is_on_floor():velocity.y-=17.0*dt
	move_and_slide()
	step_distance+=Vector2(velocity.x,velocity.z).length()*dt
	if step_distance>.94 and is_on_floor():
		step_distance=0
		footstep.emit()
	var obj=ray.get_collider()
	var id:=str(obj.get_meta("action_id")) if obj and obj.has_meta("action_id") else ""
	if id!=focus_id:
		focus_id=id
		inspected.emit(id)
	legs.visible=pitch<-.70
	viewmodel.visible=has_machine
	recording.visible=has_machine
