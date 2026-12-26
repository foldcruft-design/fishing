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
var steps:=0.
var walk_speed:=Vector2.ZERO
var notice_time:=0.
var net_motion:=false
var quality:=1
var weather_clock:=0.0
var render_time:=0.0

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
	world.quality=quality
	world.setup(C.LOCATIONS[id])
	world.update_weather(sim.weather)
	world.set_quality(quality)
	gear=Gear.new()
	world.add_child(gear)
	gear.setup(sim.rod,sim.reel,sim.chair,sim.feeder)
	look_yaw=0
	look_pitch=0
	zoom=0

func start_session(id:int) -> void:
	var same:=sim.location==id and not in_session
	var hour:float=world.clock
	sim.select_location(id)
	if not same:load_world(id)
	world.update_time(hour)
	world.walking=false
	world.foot=Vector2(0,5.1)
	world.eye_height=1.19
	world.bob=0.
	look_yaw=0.
	look_pitch=-.055
	zoom=0.
	world.move_camera(look_yaw,look_pitch,zoom)
	gear.hide_fish()
	ui.stick.clear()
	last_state=-1
	in_session=true
	ui.clear_modal()
	ui.hud.visible=true
	ui.update_hud()
	on_notice("Зажми «Закорм» и отпусти. Первый бросок зафиксирует дистанцию.")

func end_session() -> void:
	in_session=false
	sim.fail("Рыбалка завершена.")
	sim.save()
	ui.show_home()

func on_notice(message:String) -> void:
	notice_time=4.5
	if is_instance_valid(ui):
		ui.message.text=message
		ui.toast.visible=true
func on_splash(p:Vector3) -> void:
	world.ripple(p)
	audio.play_fx("splash")
func on_catch(id:int,weight:float,reward:int) -> void:
	gear.show_fish(id,weight)
	sim.save()
	world.move_camera(0,-0.02,0.0)
	gear.origin=gear.rest_origin
	gear.rod_pose(.02,.225,.095)
	gear.draw_line(Vector3.ZERO,0,false)
	gear.feeder.visible=false
	gear.present_fish(world.camera,time)
	ui.show_catch(id,weight,reward)
	audio.play_fx("splash")
func finish_catch() -> void:
	gear.hide_fish()
	sim.finish_catch()
	world.move_camera(look_yaw,look_pitch,zoom)
	ui.clear_modal()
	ui.hud.visible=true

func cast_down() -> void:
	if not in_session or world.walking or ui.current_modal!="":return
	if absf(look_yaw)>.91:
		on_notice("Развернись к воде для заброса.")
		return
	sim.pitch_deg=clampf(36.+look_pitch*22.,20.,49.)
	if sim.start_cast():
		notice_time=0.
		audio.play_fx("cast")
func cast_up() -> void:
	if sim.state==sim.State.CHARGING and ui.current_modal=="":
		sim.release_cast(clampf(look_yaw,-.91,.91),gear.tip)
func strike() -> void:
	sim.strike()
func reel_on(active:bool) -> void:
	sim.reeling=active and sim.state==sim.State.FIGHT and in_session
	if is_instance_valid(audio): audio.set_reeling(sim.reeling)
func land() -> void:
	if net_motion:return
	if sim.state!=sim.State.FIGHT or sim.distance>3.1 or sim.tension>.88 or not is_instance_valid(gear.fish):
		sim.land()
		return
	net_motion=true
	reel_on(false)
	ui.hud.visible=false
	var net_node:Node3D=gear.landing_net
	var rest:=net_node.position
	var center:=Vector3(-.58,-.52,-3.33)
	var from:Vector3=gear.fish.position
	var contact:=Vector3(clampf(from.x,-1.15,1.15),.015,minf(from.z,-.54))
	var tween:=create_tween()
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_method(func(t:float):
		net_node.position=rest.lerp(contact-center-Vector3.UP*.11,t)
		gear.fish.position=from.lerp(contact,t)
		gear.fish.animate(time*13.,.11)
		world.move_camera(lerpf(look_yaw,0.,t),lerpf(look_pitch,-.24,t),zoom)
		gear.draw_line(gear.fish.position,.08,true),0.,1.,.51)
	tween.tween_callback(func():on_splash(contact))
	tween.tween_method(func(t:float):
		var p:=contact.lerp(Vector3(-.27,.68,.85),t)
		p.y+=.21*sin(t*PI)
		net_node.position=p-center+Vector3.UP*lerpf(-.11,.12,t)
		gear.fish.position=p
		gear.fish.animate(time*10.,.052)
		gear.draw_line(p,.18,true),0.,1.,.62)
	tween.tween_callback(func():
		net_node.position=rest
		net_motion=false
		sim.land())
func retrieve() -> void:
	sim.retrieve()
func toggle_zoom() -> void:
	zoom=1.0-zoom
	world.move_camera(look_yaw,look_pitch,zoom)
func toggle_clip() -> void:
	if sim.clip_distance>0:
		sim.clip_distance=0
		sim.mark=Vector3.ZERO
		on_notice("Клипса снята.")
	elif sim.cast_distance>0:
		sim.clip_distance=sim.cast_distance
		sim.mark=sim.target
		sim.mark_yaw=sim.aim
		sim.mark_pitch=sim.pitch_deg
		on_notice("Дистанция заклипсована: %.1f м." % sim.clip_distance)
	else:
		on_notice("Сначала сделай заброс для фиксации дистанции.")
func set_quality(value:int) -> void:
	quality=clampi(value,0,2)
	world.set_quality(quality)

func set_weather(value:int) -> void:
	sim.weather=value
	world.update_weather(value)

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

func _physics_process(dt:float) -> void:
	if not is_instance_valid(ui):return
	if in_session and ui.current_modal=="" and not net_motion:
		sim.tick(dt)
		move_player(dt)
		notice_time-=dt
		ui.toast.visible=notice_time>0.

func _process(dt:float) -> void:
	time+=dt
	if not is_instance_valid(ui):return
	world.tick(dt)
	if net_motion:return
	if in_session and ui.current_modal=="":
		weather_clock+=dt
		if weather_clock>0.5:
			world.update_time(minf(20.0,world.clock+weather_clock*0.004))
			weather_clock=0.0
		update_visual(dt)
	elif ui.current_modal=="catch":
		gear.present_fish(world.camera,time*4.0)
	elif not in_session:
		gear.animate(world.camera,dt,0.025+sin(time*2.0)*0.015,0.35,-0.07,0.0,0.0,0.0)
	if sim.state!=last_state:
		last_state=sim.state
		ui.update_hud()
	ui_tick+=dt
	if ui_tick>0.18:
		ui_tick=0
		if in_session:ui.update_hud()

func update_visual(dt:float) -> void:
	var bend:=0.020+sin(time*2.1)*0.012
	var angle:=0.35
	var target:=sim.target
	var line_active:=false
	var visible_feeder:=false
	var hold:=0.0
	var reel_speed:=0.0
	var yaw:=.095 if world.walking else look_yaw
	match sim.state:
		sim.State.CHARGING:
			hold=1.0
			angle=0.43+sim.power*0.82
			bend=sim.power*0.19
			visible_feeder=true
		sim.State.FLYING:
			hold=1.0
			var t:=sim.elapsed
			angle=0.44+0.45*exp(-t*8.0)-0.25*exp(-pow((t-0.24)*5.0,2.0))
			bend=sin(t*19.0)*exp(-t*5.5)*0.32
			target=sim.trajectory
			line_active=true
			visible_feeder=true
			yaw=sim.aim*0.9
		sim.State.SINKING:
			hold=clampf(1.0-sim.elapsed*0.8,0,1)
			angle=0.34
			bend=sim.tension*0.52
			target=sim.underwater_position
			line_active=true
			yaw=sim.aim*0.85
		sim.State.WAITING:
			angle=0.34
			bend=sim.tension*0.55
			target=sim.underwater_position
			line_active=true
			yaw=sim.aim*0.85
		sim.State.BITE:
			angle=0.34
			bend=sim.tension*1.36
			target=sim.underwater_position
			line_active=true
			yaw=sim.aim*0.85
		sim.State.RETRIEVING:
			hold=1
			angle=0.41+sin(time*2.4)*0.025
			bend=0.17+sim.tension*0.43
			target=sim.underwater_position
			line_active=true
			reel_speed=sim.reel_rate
			visible_feeder=target.y>-0.15 and sim.distance<8.0
			yaw=sim.aim*0.85
		sim.State.FIGHT:
			hold=1
			angle=0.56+sin(time*1.6)*0.045
			if sim.fish_fight_time<0.50:angle+=0.48*sin(sim.fish_fight_time/0.5*PI)
			bend=sim.tension*1.51
			target=sim.underwater_position
			line_active=true
			yaw=sim.aim*0.85
			reel_speed=sim.reel_rate
			if sim.distance<9 and world.ripple_time>1.6:world.ripple(Vector3(target.x,0.03,target.z))
			if sim.distance<6.0 and not is_instance_valid(gear.fish):gear.show_fish(sim.fish_id,sim.fish_weight)
			if is_instance_valid(gear.fish):
				gear.fish.position=target+Vector3(0,.08+.18*maxf(0.,sin(time*4.3))*(1.-sim.stamina),0)
				gear.fish.rotation.y=sim.aim+sin(time*3.1)*0.8
				gear.fish.animate(time*11.0,0.12*sim.stamina)
		sim.State.READY:
			gear.hide_fish()
	gear.animate(world.camera,minf(dt,0.05),bend,angle,yaw,hold,reel_speed,sim.elapsed)
	gear.feeder.visible=visible_feeder
	if sim.state==sim.State.CHARGING:
		gear.feeder.position=gear.tip-Vector3.UP*0.31+Vector3(sin(time*4)*0.035,0,cos(time*3)*0.055)
		gear.feeder.rotation=Vector3(sin(time*4.0)*0.19,0,cos(time*3.0)*0.15)
		target=gear.feeder.position
		line_active=true
	elif visible_feeder:
		gear.feeder.position=target
		gear.feeder.rotation.x=sin(time*9.0)*0.4
	gear.draw_line(target,maxf(0.01,(1-sim.tension)*minf(0.95,sim.distance*0.014+0.13)),line_active)
	audio.set_reeling(reel_speed>0.05)

func _unhandled_input(event:InputEvent) -> void:
	if net_motion:return
	if not is_instance_valid(ui):return
	if event is InputEventKey and not event.echo:
		if event.keycode==KEY_ESCAPE and event.pressed:
			if ui.current_modal=="catch": finish_catch()
			elif ui.current_modal!="": ui.back()
			elif in_session:ui.show_pause()
		if in_session and ui.current_modal=="":
			match event.keycode:
				KEY_Q:
					if event.pressed:toggle_seat()
				KEY_G:
					if event.pressed and not world.walking:sim.switch_mode()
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
	if event.device==InputEvent.DEVICE_ID_EMULATION:return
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
	look_yaw-=relative.x*.003
	look_yaw=wrapf(look_yaw,-PI,PI) if world.walking else clampf(look_yaw,-1.47,1.47)
	look_pitch=clampf(look_pitch-relative.y*0.0025,-1.25,1.06)
	world.move_camera(look_yaw,look_pitch,zoom)

func _notification(what:int) -> void:
	if what==NOTIFICATION_APPLICATION_PAUSED or what==NOTIFICATION_WM_CLOSE_REQUEST:
		sim.save()
		if is_instance_valid(audio):reel_on(false)

func toggle_seat() -> void:
	if sim.state!=sim.State.READY:
		on_notice("Сначала вымотай оснастку.")
		return
	ui.stick.clear()
	walk_speed=Vector2.ZERO
	zoom=0.
	if world.walking:
		if world.foot.distance_to(Vector2(0,5.1))>2.25:
			var dir:=Vector2(0,5.1)-Vector2(world.foot)
			look_yaw=atan2(-dir.x,-dir.y)
			look_pitch=-.18
			on_notice("Иди прямо к креслу. Рядом появится кнопка «Сесть».")
		else:
			world.walking=false
			world.foot=Vector2(0,5.1)
			look_yaw=sim.mark_yaw if sim.clip_distance>0 else 0.
			look_pitch=-.055
			on_notice("Ты в кресле. Столик слева, фидер справа.")
	else:
		world.walking=true
		world.foot=Vector2(.86,5.48)
		look_yaw=.69
		look_pitch=-.48
		on_notice("Джойстик слева. Для обзора проведи по экрану.")
	world.move_camera(look_yaw,look_pitch,0.)
	ui.update_hud()

func move_player(dt:float) -> void:
	var height:float=1.68 if world.walking else 1.19
	if not world.walking and absf(world.eye_height-height)<.001 and absf(world.bob)<.001:return
	world.eye_height=lerpf(world.eye_height,height,1.-exp(-dt*8.))
	if world.walking:
		var key:=Vector2(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W)))
		var direction:Vector2=(key+ui.stick.axis).limit_length().rotated(-look_yaw)
		walk_speed=walk_speed.lerp(direction*2.7,1.-exp(-dt*11.))
		world.walk_to(world.foot+walk_speed*dt)
		steps+=dt*walk_speed.length()*4.6
		world.bob=sin(steps)*.011*walk_speed.length()
	else:world.bob=0.
	world.move_camera(look_yaw,look_pitch,zoom)

func align_mark() -> void:
	if sim.mark==Vector3.ZERO:return
	look_yaw=sim.mark_yaw
	look_pitch=(sim.mark_pitch-36.)/22.
	world.move_camera(look_yaw,look_pitch,zoom)
	on_notice("Направление восстановлено. Забрось с запасом до клипсы.")
