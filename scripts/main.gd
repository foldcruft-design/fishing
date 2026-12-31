extends Node
const World=preload("res://scripts/world.gd")
const Gear=preload("res://scripts/equipment.gd")
const Simulation=preload("res://scripts/simulation.gd")
const UI=preload("res://scripts/ui.gd")
const Audio=preload("res://scripts/audio.gd")
const C=preload("res://scripts/catalog.gd")
const Geo=preload("res://scripts/geography.gd")
var sim:=Simulation.new()
var world:Node3D
var gear:Node3D
var ui:CanvasLayer
var audio:Node
var quality:=1
var session:=false
var session_start_count:=0
var yaw:=0.
var pitch:=-.155
var selected:=false
var aim:=Vector3.ZERO
var touch:=-1
var press:=Vector2.ZERO
var travel:=0.
var motion:=Vector2.ZERO
var clock:=0.
var stride:=0.
var ui_time:=0.
var last_state:=-1
var toast_until:=0.
var close_view:=false
var hour:=-1.
var previous_target:=Vector3.INF
var marker_tap:=-10.
var pressed_at:=0.
var last_pos:=Vector2.ZERO
var swipe_strike:=false

func _ready() -> void:
	Input.use_accumulated_input=false
	Engine.max_fps=60
	sim.restore()
	audio=Audio.new()
	add_child(audio)
	load_settings()
	sim.notice.connect(tell)
	sim.splash.connect(func(p):world.ripple(p);audio.play_fx("splash"))
	sim.bite.connect(func():audio.play_fx("bite"))
	sim.landed.connect(catch_fish)
	ui=UI.new()
	add_child(ui)
	ui.setup(self)

func start_session(id:int,peg:=1) -> void:
	session=false
	previous_target=Vector3.INF
	if is_instance_valid(world):
		world.free()
	sim.reset_session()
	session_start_count=sim.total
	sim.hour=hour
	sim.location=id
	world=World.new()
	add_child(world)
	world.quality=quality
	world.clock=C.HOURS[id] if hour<0 else hour
	world.setup(C.LOCATIONS[id],sim.weather)
	sim.shoreline=world.shore
	sim.opposing=world.far_shore
	gear=Gear.new()
	world.add_child(gear)
	gear.setup(sim.rod,sim.reel,sim.lure)
	session=true
	relocate(peg)
	ui.resume()
	tell("Коснись воды, затем дважды нажми на метку.")

func relocate(peg:int) -> void:
	if sim.state!=sim.State.READY:return
	close_view=false
	var x:float=Geo.PEG_X[peg]
	sim.last_lake=sim.location
	sim.last_peg=peg
	sim.save()
	world.far_bank=false
	world.crossing=false
	world.walk_to(Vector2(x,world.shore(x)+1.2))
	if sim.location==Geo.UZ:
		yaw=[1.34,-.88,-.39,.025,-1.29,-1.17,-.28][peg]
	else:yaw=[-.34,.28,.21,-.37,-.52,-.06,-.22,.07,.29][sim.location] if peg==1 else atan2(world.shore(x+.5)-world.shore(x-.5),1.)*.56
	pitch=([.054,.021,.011,-.026,.038,.026,.029][peg] if sim.location==Geo.UZ else -.104)
	world.bob=0.
	motion=Vector2.ZERO
	world.move_camera(yaw,pitch,float(close_view))
	selected=false
	gear.yaw_state=yaw+.29
	gear.angle_state=.08
	gear.hands.grip_amount=1.
	visual(.016)
	world.update_reflection()

func stop() -> void:
	session=false
	sim.reset()
	sim.save()
	audio.set_reeling(false)
	sim.shoreline=Callable()
	sim.opposing=Callable()
	if is_instance_valid(world):
		world.free()
	world=null
	gear=null
	ui.show_home()

func tell(msg:String) -> void:
	ui.toast.text=msg
	toast_until=clock+3.45

func winter_arrival(x:float,other:bool,deck:=false)->void:
	if not session or sim.location!=Geo.UZ or sim.state!=sim.State.READY:return
	relocate(Geo.nearest(x))
	if deck:
		world.crossing=true
		world.far_bank=false
		world.foot=Vector2(Geo.BRIDGE_X+3.32,-5.)
		yaw=-1.52
		pitch=-.155
	else:
		if absf(x-Geo.BRIDGE_X)<8.:x=Geo.BRIDGE_X+9.
		world.far_bank=other
		world.foot=Vector2(x,world.far_shore(x)-1.12 if other else world.shore(x)+1.2)
		yaw=PI if other else 0.
		pitch=-.093
	world.walk_to(world.foot)
	world.move_camera(yaw,pitch,0.)
	gear.yaw_state=yaw+.29
	visual(.016)
	world.update_reflection()
	tell("Спустись с моста к воде для заброса." if deck else "Коснись воды и дважды нажми на метку.")

func to_street() -> void:
	if not session or sim.location!=Geo.UZ or sim.state!=sim.State.READY:return
	world.walk_to(Vector2(53.5,50.05))
	yaw=-1.637
	pitch=.026
	selected=false
	close_view=false
	motion=Vector2.ZERO
	gear.yaw_state=yaw+.29
	world.move_camera(yaw,pitch,0.)
	visual(.016)
	world.update_reflection()
	tell("К реке ведёт тропа у треноги. Поверни налево и пройди за забор.")

func to_pier() -> void:
	if not session or sim.state!=sim.State.READY:return
	var dock:=Geo.nearest_pier(sim.location,world.foot.x)
	if dock.is_empty():return
	world.foot=Vector2(dock[0],world.shore(dock[0])-dock[1]+.64)
	sim.last_peg=Geo.nearest(world.foot.x)
	selected=false
	motion=Vector2.ZERO
	yaw=0.
	pitch=-.12
	world.move_camera(yaw,pitch,float(close_view))
	visual(.016)
	world.update_reflection()

func edge() -> Vector3:
	if world.far_bank:return Vector3(world.foot.x,.035,world.far_shore(world.foot.x)+.08)
	if world.on_deck():return Vector3(world.foot.x,.035,minf(world.foot.y,world.shore(world.foot.x)-.08))
	return Vector3(world.foot.x,.035,world.shore(world.foot.x)-.08)

func toggle_lens() -> void:
	if not session or sim.state!=sim.State.READY:return
	close_view=not close_view
	marker_tap=-10.
	world.move_camera(yaw,pitch,float(close_view))
	world.update_reflection()
	ui.sync()

func tap_water(p:Vector2) -> void:
	if sim.state!=sim.State.READY:return
	if selected and not world.camera.is_position_behind(aim):
		var delta:Vector2=p-world.camera.unproject_position(aim)
		var offset:Vector2=ui.hud.get_global_transform_with_canvas().affine_inverse().basis_xform(delta)
		if offset.length()<46. or (absf(offset.x)<74. and offset.y>=-87. and offset.y<0.):
			if clock-marker_tap<=.42:
				marker_tap=-10.
				cast()
			else:marker_tap=clock
			return
	pick(p)

func pick(p:Vector2) -> bool:
	marker_tap=-10.
	if sim.state!=sim.State.READY:return false
	selected=false
	var ray:Vector3=world.camera.project_ray_normal(p)
	var start:Vector3=world.camera.project_ray_origin(p)
	if ray.y>=-.0001:
		tell("Коснись воды ниже горизонта.")
		return false
	var hit:=start+ray*((.035-start.y)/ray.y)
	var d:=hit.distance_to(edge())
	if world.bank_distance()>3.8:
		tell("Подойди ближе к кромке воды.")
		return false
	if hit.z>=world.shore(hit.x)-.24 or hit.z<=world.far_shore(hit.x)+.3 or d<2.:
		tell("Выбери открытую воду дальше двух метров.")
		return false
	if d>sim.limit():
		tell("Слишком далеко. Этой снастью можно забросить на %.0f м."%sim.limit())
		return false
	if not world.clear_cast(edge(),hit):
		tell("На пути берег или причал. Смести метку.")
		return false
	aim=hit
	selected=true
	toast_until=0.
	ui.sync()
	return true

func can_retarget() -> bool:
	return previous_target.is_finite() and previous_target.distance_to(edge())<=sim.limit() and previous_target.distance_to(edge())>=2. and world.bank_distance()<3.8

func retarget() -> void:
	if not can_retarget() or sim.state!=sim.State.READY:return
	if not world.clear_cast(edge(),previous_target):
		tell("На пути препятствие. Сместись вдоль берега.")
		return
	var offset:Vector3=previous_target-world.camera.global_position
	yaw=atan2(-offset.x,-offset.z)
	pitch=clampf(atan2(offset.y,Vector2(offset.x,offset.z).length())+.09,-.87,.45)
	world.move_camera(yaw,pitch,float(close_view))
	pick(world.camera.unproject_position(previous_target))

func cast() -> void:
	if not selected or sim.state!=sim.State.READY:return
	if sim.cast(gear.tip,aim,edge()):
		close_view=false
		previous_target=aim
		ui.marker.visible=false
		marker_tap=-10.
		sim.from_pier=world.on_deck()
		selected=false
		motion=Vector2.ZERO
		ui.stick.clear()
		audio.play_fx("cast")
		toast_until=0.

func catch_fish() -> void:
	audio.set_reeling(false)
	audio.play_fx("splash")
	sim.save()
	if not is_instance_valid(gear.fish):gear.show_fish(sim.fish_id,sim.fish_weight)
	gear.rod_root.visible=false
	gear.lure_node.visible=false
	gear.draw_line(Vector3.ZERO,0.,false)
	world.move_camera(yaw,-.035,0.)
	gear.present_fish(world.camera,clock)
	ui.show_catch()

func release() -> void:
	gear.hide_fish()
	gear.rod_root.visible=true
	sim.reset()
	world.move_camera(yaw,pitch,float(close_view))
	ui.resume()
	tell("Рыба отпущена. Выбери новую точку.")

func _physics_process(dt:float) -> void:
	if not session or ui.current_modal!="":return
	if sim.state==sim.State.READY:
		var keys:=Vector2(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W)))
		var dir:Vector2=(keys+ui.stick.axis).limit_length().rotated(-yaw)
		var pace:=5.9 if ui.stick.sprint or Input.is_key_pressed(KEY_SHIFT) else 3.25
		motion=motion.lerp(dir*pace,1.-exp(-dt*13.))
		if motion.length()>.025:
			selected=false
			var step:Vector2=motion*dt
			# Strafe along the waterline when facing open water; diagonal input still leaves the bank.
			var steer:Vector2=keys+ui.stick.axis
			if not world.far_bank and not world.on_deck() and absf(steer.y)<.13 and absf(steer.x)>.35 and absf(yaw)<.85 and world.bank_distance()<3.6:
				step.y=world.shore(world.foot.x+step.x)-world.shore(world.foot.x)
			if world.far_bank and absf(steer.y)<.13 and absf(steer.x)>.35 and cos(yaw)<-.66 and world.bank_distance()<3.6:
				step.y=world.far_shore(world.foot.x+step.x)-world.far_shore(world.foot.x)
			world.walk_to(world.foot+step)
			sim.last_peg=Geo.nearest(world.foot.x)
			stride+=dt*minf(4.,motion.length())*4.7
		world.bob=sin(stride)*minf(4.,motion.length())*.007
	if sim.state==sim.State.FIGHT and absf(ui.rod_pad.axis.x)>.28:
		sim.lean(ui.rod_pad.axis.x)
		sim.brace_timer=.09
	world.move_camera(yaw,pitch,float(close_view))
	sim.tick(dt)
	if sim.state==sim.State.SWING and sim.elapsed>=.32:sim.launch(gear.tip)

func _process(dt:float) -> void:
	clock+=dt
	if not session:return
	if ui.current_modal=="catch":
		gear.present_fish(world.camera,clock*4.)
		return
	if ui.current_modal!="":return
	world.tick(dt)
	visual(minf(dt,.05))
	ui.marker_tick()
	ui_time+=dt
	if ui_time>=(.032 if sim.active() else .08) or last_state!=sim.state:
		ui_time=0.
		last_state=sim.state
		ui.sync()

func visual(dt:float) -> void:
	var a:=.055+pitch*.68+sin(clock*1.7)*.006
	var bend:=sim.rod_bend()
	var y:=yaw+.32
	if sim.state==sim.State.SWING:
		var phase:=clampf(sim.elapsed/.32,0.,1.)
		a+=pow(sin(phase*PI),2.)*.88
		bend+=.14*sin(phase*TAU)
	elif sim.state==sim.State.FLIGHT:
		bend+=sin(sim.elapsed*27.)*.078*exp(-sim.elapsed*9.)
	elif sim.active():
		var axis:Vector2=ui.rod_pad.axis
		var fighting:=sim.state==sim.State.FIGHT
		y=yaw+.22-axis.x*.73
		a+=.095+(.23 if fighting else 0.)-axis.y*.36
		a+=sim.jerk*(.13 if axis.y>-.45 else .035)
		if fighting:a+=sim.burst*.045+sim.shake*.015
		a=clampf(a,-.52,1.12)
	gear.tracking=sim.state==sim.State.FIGHT
	gear.taut=sim.state==sim.State.FIGHT
	gear.load_target=sim.position
	gear.clutch_setting=sim.drag
	gear.bail_open=1. if sim.state in [sim.State.SWING,sim.State.FLIGHT] else 0.
	gear.hands.watch_time(sim.elapsed if sim.state==sim.State.FIGHT else sim.play_time)
	gear.animate(world.camera,dt,bend,a,y,sim.turns,1. if sim.active() else 0.,world.bob*.36)
	gear.spool.rotation.z=-TAU*sim.payout_turns()
	var attached:=sim.state in [sim.State.READY,sim.State.SWING]
	var p:Vector3=gear.tip+Vector3(.025*sin(clock*3.),-.32,.042*cos(clock*2.7)) if attached else sim.position
	gear.lure_node.visible=attached or sim.state==sim.State.FLIGHT or (sim.state==sim.State.RETRIEVE and sim.depth<.06)
	gear.lure_node.position=p
	gear.lure_node.rotation=Vector3(1.48 if attached else 0.,yaw+sin(clock*7.)*.2,clock*2.)
	gear.draw_line(p,.003 if attached else maxf(.002,(1.-sim.tension)*sim.distance*(.0012 if gear.taut else .009)),true)
	if sim.state==sim.State.FIGHT:
		if sim.distance<5. and not is_instance_valid(gear.fish):gear.show_fish(sim.fish_id,sim.fish_weight)
		if is_instance_valid(gear.fish):
			gear.fish.position=p+Vector3.UP*.1
			gear.fish.rotation.y=sim.swim_yaw+sin(clock*3.)*.12
			gear.fish.animate(clock*(9.+sim.burst*6.),(.08+.17*sim.burst)*sim.fatigue)
		if world.ripple_time>1.2: world.ripple(Vector3(p.x,.03,p.z))
	elif is_instance_valid(gear.fish):gear.hide_fish()
	elif sim.active() and sim.depth<.06 and sim.speed>.1 and world.ripple_time>.85:world.ripple(Vector3(p.x,.03,p.z))
	audio.set_reeling(sim.active() and sim.speed>.09,sim.payout)

func _unhandled_input(e:InputEvent) -> void:
	if not is_instance_valid(ui):return
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_ESCAPE:ui.back()
		elif session and ui.current_modal=="":
			if e.keycode==KEY_E:sim.hook()
	if not session or ui.current_modal!="" or e.device==InputEvent.DEVICE_ID_EMULATION:return
	if touch!=-1 or not (e is InputEventScreenTouch or e is InputEventMouseButton):return
	if not e.pressed or e.canceled:return
	if e is InputEventMouseButton and e.button_index!=MOUSE_BUTTON_LEFT:return
	touch=e.index if e is InputEventScreenTouch else -2
	press=e.position
	last_pos=press
	pressed_at=clock
	travel=0.
	swipe_strike=sim.state==sim.State.BITE

# A gesture starts on the scenery after GUI hit testing. Keep receiving its
# motion and release even when it crosses a button or the other thumb's pad.
func _input(e:InputEvent) -> void:
	if touch==-1 or not session or ui.current_modal!="" or e.device==InputEvent.DEVICE_ID_EMULATION:return
	var mobile:=e is InputEventScreenTouch or e is InputEventScreenDrag
	if not mobile and not (e is InputEventMouseMotion or e is InputEventMouseButton):return
	var id:int=e.index if mobile else -2
	if id!=touch:return
	if e is InputEventScreenTouch or e is InputEventMouseButton:
		if not mobile and e.button_index!=MOUSE_BUTTON_LEFT:return
		touch=-1
		if e.pressed and not e.canceled:return
		if not e.canceled and maxf(travel,press.distance_to(e.position))<10. and clock-pressed_at<.48:
			if sim.active():sim.twitch()
			else:tap_water(e.position)
	else:
		travel=maxf(travel,press.distance_to(e.position))
		if travel>5.:
			var change:Vector2=(e.position-last_pos)*(.5 if close_view else 1.)
			last_pos=e.position
			yaw=wrapf(yaw-change.x*.0034,-PI,PI)
			pitch=clampf(pitch-change.y*.0028,-1.05,.63)
			world.move_camera(yaw,pitch,float(close_view))
			var delta:Vector2=e.position-press
			if swipe_strike and clock-pressed_at<.32 and -delta.y>58. and absf(delta.x)<-delta.y*.68:
				swipe_strike=false
				sim.hook()
	get_viewport().set_input_as_handled()

func _notification(what:int) -> void:
	if what==NOTIFICATION_OS_MEMORY_WARNING and session and is_instance_valid(world):
		world.ease_gpu()
		sim.save()
	if what==NOTIFICATION_WM_GO_BACK_REQUEST and is_instance_valid(ui):ui.back()
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_WM_CLOSE_REQUEST,NOTIFICATION_APPLICATION_FOCUS_OUT] and is_node_ready():
		sim.save()
		if session and ui.current_modal=="":ui.show_pause()

func load_settings() -> void:
	if not sim.persistence:return
	var cfg:=ConfigFile.new()
	if cfg.load("user://preferences.cfg")!=OK:return
	quality=clampi(int(cfg.get_value("game","quality",1)),0,2)
	hour=clampf(float(cfg.get_value("game","hour",-1.)),-1.,19.)
	sim.weather=clampi(int(cfg.get_value("game","weather",0)),0,2)
	Engine.max_fps=30 if cfg.get_value("game","fps",60)==30 else 60
	if not cfg.get_value("game","sound",true):audio.toggle()

func store_settings() -> void:
	if not sim.persistence:return
	var cfg:=ConfigFile.new()
	cfg.set_value("game","quality",quality)
	cfg.set_value("game","weather",sim.weather)
	cfg.set_value("game","hour",hour)
	cfg.set_value("game","fps",Engine.max_fps)
	cfg.set_value("game","sound",audio.sound_enabled)
	cfg.save("user://preferences.cfg")
