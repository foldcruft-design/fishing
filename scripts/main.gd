extends Node
const World = preload("res://scripts/world.gd")
const Gear = preload("res://scripts/equipment.gd")
const Simulation = preload("res://scripts/simulation.gd")
const UI = preload("res://scripts/ui.gd")
const Audio = preload("res://scripts/audio.gd")
const C = preload("res://scripts/catalog.gd")

var sim := Simulation.new()
var world: Node3D
var gear: Node3D
var ui: CanvasLayer
var audio: Node
var in_session := false
var ui_tick:=0.0
var look_yaw:=0.0
var look_pitch:=0.0
var zoom:=0.0
var dragging:=false
var last_touch:=Vector2.ZERO
var touch_id:=-1
var time:=0.0
var last_state:=-1

func _ready() -> void:
	Engine.max_fps=60
	sim.load_save()
	sim.notice.connect(on_notice)
	sim.splash.connect(on_splash)
	sim.caught.connect(on_catch)
	sim.bite_started.connect(func():audio.play_fx("bite"))
	audio=Audio.new()
	add_child(audio)
	load_world(0)
	ui=UI.new()
	add_child(ui)
	ui.setup(self)

func load_world(id:int) -> void:
	if is_instance_valid(world):
		remove_child(world)
		world.queue_free()
	world=World.new()
	add_child(world)
	world.setup(C.LOCATIONS[id])
	world.update_weather(sim.weather)
	gear=Gear.new()
	world.add_child(gear)
	gear.setup(sim.rod,sim.reel,sim.chair,sim.feeder)
	look_yaw=0
	look_pitch=0
	zoom=0

func start_session(id:int) -> void:
	sim.select_location(id)
	load_world(id)
	in_session=true
	ui.clear_modal()
	ui.hud.visible=true
	on_notice("Выбери направление. Зажми «Заброс», отпусти для броска.")

func end_session() -> void:
	in_session=false
	sim.fail("Рыбалка завершена.")
	sim.save()
	ui.show_home()

func on_notice(message:String) -> void:
	if is_instance_valid(ui): ui.message.text=message
func on_splash(p:Vector3) -> void:
	world.ripple(p)
	audio.play_fx("splash")
func on_catch(id:int,weight:float,reward:int) -> void:
	gear.show_fish(id,weight)
	sim.save()
	world.move_camera(0,-0.10,0.18)
	ui.show_catch(id,weight,reward)
	audio.play_fx("splash")
func finish_catch() -> void:
	gear.hide_fish()
	sim.finish_catch()
	world.move_camera(look_yaw,look_pitch,zoom)
	ui.clear_modal()
	ui.hud.visible=true

func cast_down() -> void:
	if in_session and ui.current_modal=="" and sim.start_cast(): audio.play_fx("cast")
func cast_up() -> void:
	if sim.state==sim.State.CHARGING and ui.current_modal=="":
		sim.release_cast(look_yaw,gear.tip)
func strike() -> void:
	sim.strike()
func reel_on(active:bool) -> void:
	sim.reeling=active and sim.state==sim.State.FIGHT and in_session
	if is_instance_valid(audio): audio.set_reeling(sim.reeling)
func land() -> void:
	sim.land()
func retrieve() -> void:
	sim.retrieve()
func toggle_zoom() -> void:
	zoom=1.0-zoom
	world.move_camera(look_yaw,look_pitch,zoom)
func toggle_clip() -> void:
	if sim.clip_distance>0:
		sim.clip_distance=0
		on_notice("Клипса снята.")
	elif sim.cast_distance>0:
		sim.clip_distance=sim.cast_distance
		on_notice("Дистанция заклипсована: %.1f м." % sim.clip_distance)
	else:
		on_notice("Сначала сделай заброс для фиксации дистанции.")
func set_weather(value:int) -> void:
	sim.weather=value
	world.update_weather(value)
func reset_rig() -> void:
	sim.fail("Оснастка вымотана.")
	gear.hide_fish()

func equip(kind:String,id:int) -> String:
	if sim.state!=sim.State.READY: return "Сначала вымотай оснастку."
	match kind:
		"rod","reel","chair":
			if not sim.buy(kind,id): return "Недостаточно кредитов. Лови рыбу, чтобы заработать."
			sim.set(kind,id)
		"feeder","bait","mix","rig","leader":
			sim.set(kind,id)
		_: return "Неизвестный предмет."
	gear.rebuild(sim.rod,sim.reel,sim.chair,sim.feeder)
	sim.save()
	return "Экипировка обновлена."

func _process(dt:float) -> void:
	time+=dt
	if not is_instance_valid(ui):return
	world.tick(dt)
	if in_session and ui.current_modal=="":
		sim.tick(dt)
		world.update_time(minf(20.0,world.clock+dt*0.004))
		update_visual(dt)
	elif not in_session:
		gear.rod_pose(0.04+sin(time*2.0)*0.02,0.39,-0.07)
	if sim.state!=last_state:
		last_state=sim.state
		ui.update_hud()
	ui_tick+=dt
	if ui_tick>0.18:
		ui_tick=0
		if in_session: ui.update_hud()

func update_visual(dt:float) -> void:
	var bend:=0.04+sin(time*2.1)*0.025
	var angle:=0.37
	var target:=sim.target
	var line_active:=false
	var visible_feeder:=false
	var yaw:=lerpf(-0.07,look_yaw,0.52)
	match sim.state:
		sim.State.CHARGING:
			angle=0.42+sim.power*0.53
			bend=sim.power*0.18
			visible_feeder=true
		sim.State.FLYING:
			angle=0.26+sin(minf(sim.elapsed*1.6,PI))*0.23
			target=sim.trajectory
			line_active=true
			visible_feeder=true
		sim.State.SINKING,sim.State.WAITING:
			angle=0.33
			bend=sim.tension*0.45
			target.x+=sim.drift
			line_active=true
			yaw=sim.aim*0.85
		sim.State.BITE:
			angle=0.36
			bend=0.20+sim.tension*1.07
			target.x+=sim.drift
			line_active=true
			yaw=sim.aim*0.85
		sim.State.FIGHT:
			angle=0.55
			bend=sim.tension*1.65
			target=Vector3(-sin(sim.aim)*sim.distance+sin(time*2)*0.60,0.05,-cos(sim.aim)*sim.distance+0.8)
			line_active=true
			yaw=sim.aim*0.85
			if sim.reeling: gear.handle.rotate_x(dt*14.0)
			if sim.distance<7 and world.ripple_time>1.3: world.ripple(target)
			if sim.distance<4.2 and not is_instance_valid(gear.fish): gear.show_fish(sim.fish_id,sim.fish_weight)
			if is_instance_valid(gear.fish):
				gear.fish.position=target+Vector3(0,0.05,0)
				gear.fish.rotation.y=sin(time*5)*0.6
		sim.State.READY:
			gear.hide_fish()
	gear.rod_pose(bend,angle,yaw)
	gear.feeder.visible=visible_feeder
	if sim.state==sim.State.CHARGING:
		gear.feeder.position=gear.tip-Vector3.UP*0.32
		target=gear.feeder.position
		line_active=true
	elif visible_feeder: gear.feeder.position=target
	gear.draw_line(target,maxf(0.01,(1-sim.tension)*0.22),line_active)

func _unhandled_input(event:InputEvent) -> void:
	if not is_instance_valid(ui):return
	if event is InputEventKey and not event.echo:
		if event.keycode==KEY_ESCAPE and event.pressed:
			if ui.current_modal=="catch": finish_catch()
			elif ui.current_modal!="": ui.back()
			elif in_session:ui.show_pause()
		if in_session and ui.current_modal=="":
			match event.keycode:
				KEY_SPACE:
					if event.pressed:cast_down()
					else:cast_up()
				KEY_E:
					if event.pressed:strike()
				KEY_R:reel_on(event.pressed)
				KEY_F:
					if event.pressed:land()
				KEY_C:
					if event.pressed:toggle_clip()
	if not in_session or ui.current_modal!="":return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		dragging=event.pressed
	if event is InputEventMouseMotion and dragging:
		look(event.relative)
	if event is InputEventScreenTouch:
		if event.pressed and touch_id<0: touch_id=event.index
		elif not event.pressed and touch_id==event.index:touch_id=-1
	if event is InputEventScreenDrag and event.index==touch_id:
		look(event.relative)

func look(relative:Vector2) -> void:
	look_yaw=clampf(look_yaw-relative.x*0.003,-0.87,0.87)
	look_pitch=clampf(look_pitch-relative.y*0.0025,-0.44,0.28)
	world.move_camera(look_yaw,look_pitch,zoom)

func _notification(what:int) -> void:
	if what==NOTIFICATION_APPLICATION_PAUSED or what==NOTIFICATION_WM_CLOSE_REQUEST:
		sim.save()
		if is_instance_valid(audio):reel_on(false)
