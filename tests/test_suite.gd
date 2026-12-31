extends SceneTree
const S=preload("res://scripts/simulation.gd")
const C=preload("res://scripts/catalog.gd")
var checks:=0
var failures:=0
func _initialize() -> void:call_deferred("run")
func check(test:bool,label:String) -> void:
	checks+=1
	if not test:
		failures+=1
		printerr("FAIL: "+label)
	else:print("PASS: "+label)

func simulate(sim:RefCounted,seconds:float) -> void:
	for i in range(roundi(seconds*60.)):sim.tick(1./60.)

func touch(node:Control,id:int,p:Vector2,pressed:bool) -> void:
	var event:=InputEventScreenTouch.new()
	event.index=id
	event.position=node.get_global_transform_with_canvas()*p
	event.pressed=pressed
	node._input(event)

func drag(node:Control,id:int,p:Vector2) -> void:
	var event:=InputEventScreenDrag.new()
	event.index=id
	event.position=node.get_global_transform_with_canvas()*p
	node._input(event)

func pointer(id:int,pos:Vector2,down:bool) -> void:
	var e:=InputEventScreenTouch.new()
	e.index=id
	e.position=pos
	e.pressed=down
	root.push_input(e,true)

func fight(weight:float,drag_level:float) -> RefCounted:
	var s:=S.new()
	s.rng.seed=121
	s.fish_id=1
	s.fish_weight=weight
	s.range_start=20.
	s.distance=20.
	s.drag=drag_level
	s.mark=Vector3.FORWARD*20.
	s.position=s.mark
	s.state=S.State.BITE
	s.hook()
	s.next_run=0.
	return s

func sample_uzdyanka() -> void:
	var sample:=S.new()
	sample.rng.seed=23267
	sample.location=S.Geo.UZ
	var large:=[0,0]
	var limits:=true
	var species:={}
	for j in range(10000):
		var place:=j%2
		sample.lure=(j/2)%C.LURES.size()
		sample.distance=7.
		sample.position=Vector3(0.,0.,-1.) if place==0 else Vector3(-71.,0.,-.5)
		sample.choose_fish()
		var fish:Dictionary=C.FISH[sample.fish_id]
		species[sample.fish_id]=true
		if sample.fish_weight<fish.min or sample.fish_weight>fish.max or sample.state!=S.State.BITE:limits=false
		if sample.fish_weight>=1.:large[place]+=1
	print("UZ_DISTRIBUTION open=",large[0],"/5000 bridge=",large[1],"/5000 kg>=1")
	check(large[0]>3450 and large[1]>large[0]+300 and large[1]<4900,"large fish prefer cover")
	check(limits and species.size()==4,"species limits and manual strike window")

func run() -> void:
	sample_uzdyanka()
	var sim:=S.new()
	var dest:=Vector3(3,.035,-16)
	var edge:=Vector3(0,.035,0)
	var tip:=Vector3(0,2,-1)
	sim.rng.seed=1234
	sim.lure=7
	check(not sim.cast(tip,dest,edge),"UL overload")
	sim.lure=0
	check(not sim.cast(tip,Vector3(0,0,-94),edge),"range")
	check(not sim.cast(tip,Vector3(0,0,9),edge),"dry land")
	check(sim.cast(tip,dest,edge),"valid mark")
	sim.launch(tip)
	simulate(sim,.35)
	check(sim.position.y>tip.y,"ballistic rise")
	simulate(sim,2.)
	check(sim.state==S.State.RETRIEVE and sim.position.distance_to(dest)<1.,"splash on target")
	var dist:=sim.distance
	simulate(sim,4.)
	check(is_equal_approx(sim.distance,dist) and sim.state==S.State.RETRIEVE,"idle cannot reel or trigger bite")
	for idx in range(C.REELS.size()):
		sim.gain=1.
		sim.reel=idx
		sim.trigger=999.
		dist=sim.distance
		sim.wind(TAU)
		simulate(sim,.4)
		check(absf(dist-sim.distance-C.REELS[idx].pick)<.001,"one revolution "+str(idx))
	sim.lure=4
	simulate(sim,9.)
	check(sim.depth<.001,"floating popper")
	sim.lure=1
	simulate(sim,12.)
	check(absf(sim.depth-sim.bottom)<.01,"jig settles")
	sim.twitch()
	check(sim.depth<sim.bottom,"twitch lifts jig")
	sim.lure=2
	var level:=sim.depth
	simulate(sim,2.)
	check(absf(sim.depth-level)<.01,"suspending minnow")
	sim.trigger=0.
	sim.wind(.5)
	simulate(sim,.2)
	check(sim.state==S.State.BITE,"active lure strike")
	sim.wind(TAU*.3)
	sim.twitch()
	simulate(sim,.15)
	check(sim.state==S.State.BITE,"rotation and tapping cannot set hook")
	simulate(sim,1.8)
	sim.hook()
	check(sim.state==S.State.RETRIEVE and sim.missed==1,"missed opportunity cannot set hook")
	sim.trigger=0.
	sim.wind(.6)
	simulate(sim,.2)
	sim.hook()
	check(sim.state==S.State.FIGHT,"manual strike")

	sim.fish_id=0
	sim.fish_weight=.21
	for i in range(350):
		if sim.state!=S.State.FIGHT:break
		sim.wind(.52)
		simulate(sim,.05)
	check(sim.total==1 and sim.state==S.State.LANDED and sim.journal.size()==1,"full manual landing")
	sim.reset()
	sim.state=S.State.FIGHT
	sim.fish_id=1
	sim.fish_weight=4.
	sim.distance=20.
	sim.drag=.95
	sim.fatigue=1.
	sim.phase=1.
	# A sustained run at a locked clutch, independent of the previous fish.
	sim.running=1.8
	sim.next_run=3.
	sim.elapsed=0.
	sim.wind(TAU*24)
	simulate(sim,2.)
	check(sim.state==S.State.READY,"overload breaks line")
	var light:=fight(.18,.48)
	var heavy:=fight(3.2,.48)
	var loose:=fight(3.2,.16)
	simulate(light,.5)
	simulate(heavy,.5)
	simulate(loose,.5)
	check(heavy.rod_bend()>light.rod_bend()+.2,"heavy fish visibly bends rod further")
	check(heavy.distance>20. and heavy.slipped>0. and heavy.payout_turns()>0.,"fish pays out line against stationary handle")
	check(loose.slipped>heavy.slipped and loose.tension<heavy.tension,"drag trades load for payout")
	var wild:=fight(1.3,.42)
	var directed:=fight(1.3,.42)
	# A run changes direction at its start.
	directed.lean(directed.direction)
	simulate(wild,.41)
	simulate(directed,.41)
	check(directed.counters==1 and directed.slipped<wild.slipped,"steer against run to reduce payout")
	var bank_run:=fight(1.,.51)
	bank_run.distance=3.1
	bank_run.fatigue=.13
	simulate(bank_run,.21)
	check(bank_run.last_dash and bank_run.running>.0,"one final dash near the bank")
	check(sim.trophies.has("0") and sim.trophies["0"].kg==.21,"personal best per species")
	var tired:=fight(3.2,.48)
	tired.fatigue=.11
	simulate(tired,.5)
	check(tired.slipped<heavy.slipped,"tired fish loses power")
	var trial:=S.new()
	trial.rng.seed=739
	trial.gain=1.
	var auto_count:=0
	for i in range(300):
		trial.reset()
		trial.memory.clear()
		trial.cast(tip,Vector3(0,.035,-20),edge)
		trial.launch(tip)
		trial.tick(2.)
		for frame in range(230):
			if trial.state==S.State.READY:break
			trial.wind(.105*TAU/.69)
			trial.tick(.1)
		if trial.state==S.State.FIGHT:auto_count+=1
	print("BITE_TRIAL: ",trial.bites," bites in ",trial.casts," retrieves")
	check(trial.bites==300 and trial.missed==300 and auto_count==0 and trial.total==0,"one bite per retrieve and zero auto-hook")
	check(trial.pressure_at(trial.mark)<trial.pressure_at(trial.mark+Vector3.RIGHT*20),"repeated cast pressure")
	for rate in [.14,.36,1.]:
		var pike:=fight(1.,.48)
		pike.rod=7
		pike.distance=14.
		pike.range_start=14.
		pike.mark=Vector3.FORWARD*14.
		pike.position=pike.mark
		pike.next_run=.45
		for i in range(2500):
			if pike.state!=S.State.FIGHT:break
			pike.wind(rate)
			pike.tick(.05)
		print("NANO_PIKE: ",rate," => ",pike.elapsed," s, ",pike.slipped," m")
		check(pike.total==1 and pike.elapsed>=59.5 and pike.elapsed<120. and pike.slipped>4.,"Nano Zero pike fight "+str(rate))
	var steady:=fight(1.,.48)
	var lift:=fight(1.,.48)
	for rig in [steady,lift]:
		rig.rod=7
		rig.next_run=2.
		rig.wind(TAU)
	lift.twitch()
	simulate(steady,.2)
	simulate(lift,.2)
	check(lift.distance<steady.distance and lift.recovery>0.,"pump and wind between runs")
	var remaining:float=lift.pump
	lift.twitch()
	check(lift.pump==remaining,"pump recovery")
	var perch:=fight(.09,.48)
	perch.rod=7
	perch.fish_id=0
	simulate(perch,.43)
	var deep_bend:float=perch.rod_bend()
	perch.rod=4
	check(deep_bend>.16 and deep_bend<.47 and deep_bend>perch.rod_bend()*2.,"tiny perch flexes the solid tip without folding")
	for r in [0,4,7,8]:
		for species in [0,1,5]:
			var small:=fight(.50,.48)
			small.fish_id=species
			small.rod=r
			small.distance=14.
			small.range_start=14.
			small.mark=Vector3.FORWARD*14.
			small.position=small.mark
			for i in range(900):
				if small.state!=S.State.FIGHT:break
				small.wind(TAU/60.)
				small.tick(1./60.)
			print("HALF_KG: ",r," / ",species," => ",small.elapsed," s, ",small.slipped," m")
			check(small.total==1 and small.elapsed<12. and small.elapsed>6. and small.slipped<.1 and not small.last_dash,"half kilo on "+str(r)+" species "+str(species))
	for hz in [15,30,60]:
		var batched:=fight(.50,.48)
		batched.rod=7
		batched.distance=14.
		for i in range(900):
			if batched.state!=S.State.FIGHT:break
			if i%(60/hz)==0:batched.wind(TAU/hz)
			batched.tick(1./60.)
		print("TOUCH_HZ: ",hz," time ",batched.elapsed)
		check(batched.total==1 and batched.elapsed<8.5 and batched.elapsed>7.5,"consistent winding at "+str(hz)+" Hz")
	var quick:=S.new()
	quick.cast(tip,dest,edge)
	quick.launch(tip)
	simulate(quick,2.)
	quick.trigger=INF
	quick.wind(TAU*2.)
	quick.tick(1./60.)
	var at_stop:float=quick.distance
	simulate(quick,.6)
	check(quick.pending==0. and is_equal_approx(quick.distance,at_stop) and is_equal_approx(quick.range_start-at_stop,5.*C.REELS[0].pick),"no queued winding on release")
	for id in range(C.LOCATIONS.size()):
		var mission:=S.new()
		mission.location=id
		mission.fish_id=C.QUESTS[id][0]
		mission.kit(id)
		mission.award()
		mission.award()
		check(mission.fits(mission.lure) and mission.medals==[id] and not mission.earned and mission.fish_id in C.LOCATIONS[id].species and mission.fish_id in C.LURES[mission.lure].fish,"unique achievable mission "+str(id))
	for range_m in [2.,2.15,5.,15.]:
		var sprint:=S.new()
		sprint.cast(tip,Vector3(0,.035,-range_m),edge)
		sprint.launch(tip)
		for j in range(28):
			sprint.wind(TAU*2.)
			sprint.tick(.25)
		check(sprint.bites==1 and sprint.missed==1 and sprint.state==S.State.READY,"fast short retrieve "+str(range_m))
	var game:Node=load("res://main.tscn").instantiate()
	game.sim.persistence=false
	root.add_child(game)
	await process_frame
	game.ui.show_quests()
	await process_frame
	var quest_card=game.ui.modal.get_child(-1).get_child(0).get_child(1)
	quest_card.pressed.emit()
	for frame in range(4):await process_frame
	check(game.session and game.sim.location==S.Geo.UZ and game.sim.rod==7 and game.sim.lure==9,"river quest loads Nano Zero and spoon")
	game.stop()
	game.sim.rod=0
	game.sim.lure=0
	game.ui.show_locations()
	await process_frame
	var feature=game.ui.modal.get_child(-1).get_child(0).get_child(1)
	feature.pressed.emit()
	check(game.ui.current_modal=="peg" and game.ui.loaded_id==S.Geo.UZ,"featured river opens map")
	game.ui.choose_peg(0)
	game.ui.show_settings()
	await process_frame
	await process_frame
	check(game.ui.modal.get_child(-1).get_child(0).size.x<=1280.,"settings fit landscape")
	game.sim.journal=[{"lake":1,"fish":4,"kg":.61,"lure":0,"cast":11.},{"lake":5,"spot":6,"time":13.6,"paid_out":4.1,"fish":1,"kg":1.2,"lure":1,"cast":16.}]
	game.ui.heavy_first=true
	game.sim.trophies["4"]=game.sim.journal[0]
	game.ui.show_trophies()
	await process_frame
	check(game.ui.current_modal=="trophies","open records from a legacy catch")
	game.ui.show_journal()
	check(game.sim.journal[0].kg==.61,"sort preserves legacy journal order")
	game.ui.show_home()
	for i in range(C.LOCATIONS.size()):
		game.start_session(i,1)
		await process_frame
		check(game.world.ground.get_shader_parameter("hd")==true,"PBR biome "+str(i))
		for k in range(S.Geo.PEG_X.size()):
			game.relocate(k)
			check(absf(game.world.foot.x-S.Geo.PEG_X[k])<.6,"spawn "+str(k))
			var x:float=game.world.foot.x
			var goal:=Vector3(x,.035,maxf(game.world.far_shore(x)+1.4,game.world.shore(x)-14.))
			if i==S.Geo.UZ:
				game.world.move_camera(0.,-.1,0.)
				check(game.sim.depth_at(goal)>.2 and game.sim.depth_at(goal)<2.4,"channel depth "+str(k))
				check(game.pick(game.world.camera.unproject_position(goal)),"pick inside channel "+str(k))
				check(not game.world.clear_cast(game.edge(),Vector3(x,.035,game.world.far_shore(x)-.3)),"cannot cast into field "+str(k))
			check(game.world.clear_cast(game.edge(),goal),"clear casting lane %d/%d"%[i,k])
		var safe:=true
		for x in range(-180,181):
			game.world.walk_to(Vector2(x,-400.))
			if absf(game.world.foot.x-x)>.6 or game.world.foot.y<game.world.shore(game.world.foot.x):safe=false
		check(safe and game.world.foot.x==180.,"360 m walk "+str(i))
		game.world.walk_to(Vector2(-610.,-400.))
		check(game.world.foot.x==-S.Geo.extent(i),"western limit "+str(i))
		for jetty in S.Geo.PIERS[i]:
			var dx:float=jetty[0]
			var dz:float=game.world.shore(dx)
			game.world.walk_to(Vector2(dx,dz+2.))
			for j in range(250):game.world.walk_to(game.world.foot+Vector2.UP*.1)
			check(game.world.on_deck() and absf(game.world.foot.y-(dz-jetty[1]))<.5,"walk to end of pier "+str(dx))
			var line_start:Vector3=game.edge()
			check(game.world.clear_cast(line_start,line_start+Vector3.FORWARD*6.) and not game.world.clear_cast(line_start,line_start+Vector3.BACK*2.),"cast off pier "+str(dx))
			for j in range(250):game.world.walk_to(game.world.foot+Vector2.DOWN*.1)
			check(not game.world.on_deck() and game.world.foot.y>dz,"walk off pier "+str(dx))
		if i in [0,7]:check(game.world.landmarks.wall_count>=24,"textured buildings "+str(i))
		check(game.world.landmarks.kinds>0,"landmark geometry "+str(i))
		game.relocate(1)
		game.sim.rod=0
		game.sim.lure=0
		var point:=Vector3(2.,.035,-5. if i==S.Geo.UZ else -14.)
		check(game.pick(game.world.camera.unproject_position(point)) and game.aim.distance_to(point)<.02,"ray marker "+str(i))
		check(not game.pick(game.world.camera.unproject_position(Vector3(0,8,-2))),"sky blocked")
		game.world.walk_to(Vector2(4.,-30.))
		check(game.world.foot.y>game.world.shore(4.),"shore limit")
	for peg in range(7):
		game.relocate(peg)
		game.toggle_lens()
		var view_size:Vector2=game.get_viewport().get_visible_rect().size
		var valid:=false
		for row in range(1,9):
			if game.pick(view_size*Vector2(.5,.53+row*.047)):
				valid=true
				break
		check(valid,"cast from default zoomed river view "+str(peg))
	game.winter_arrival(450.,true)
	check(game.world.far_bank and absf(game.world.foot.x-450.)<.6,"remote north landing")
	var goal_far:=Vector3(450.,.035,game.world.far_shore(450.)+5.)
	check(game.pick(game.world.camera.unproject_position(goal_far)),"pick from opposite bank")
	game.winter_arrival(-478.,false)
	check(not game.world.far_bank and game.world.foot.x< -477.,"west end of winter reach")
	game.winter_arrival(S.Geo.BRIDGE_X,false,true)
	check(game.world.crossing and game.world.camera.position.y>5. and game.world.bank_distance()>3.8,"deck above lower passage")
	for k in range(220):game.world.walk_to(game.world.foot+Vector2.UP*.1)
	check(game.world.far_bank and not game.world.crossing,"cross to north approach")
	for k in range(460):game.world.walk_to(game.world.foot+Vector2.DOWN*.1)
	check(not game.world.far_bank and not game.world.crossing and game.world.foot.y>17.,"cross back to meadow")
	for side in [true,false]:
		game.winter_arrival(-480.,side)
		var walk_ok:=true
		for j in range(9601):
			var wx:=-480.+j*.1
			var wz:float=game.world.far_shore(wx)-1. if side else game.world.shore(wx)+1.
			game.world.walk_to(Vector2(wx,wz))
			if game.world.far_bank!=side or game.world.bank_distance()<.25 or not is_finite(game.world.height_at(wx,wz)):walk_ok=false
		check(walk_ok and game.world.foot.x>=479.,"960 m dry walk side "+str(side))
	game.to_street()
	check(game.world.foot.distance_to(Vector2(53.5,50.05))<.1,"street entrance")
	for j in range(200):game.world.walk_to(game.world.foot+Vector2.RIGHT*.1)
	check(game.world.foot.x>73. and game.world.foot.y>17.,"continuous village road")
	for j in range(850):game.world.walk_to(game.world.foot+Vector2.UP*.1)
	check(absf(game.world.foot.y-game.world.shore(game.world.foot.x)-.35)<.08,"meadow leads to the water")
	game.relocate(0)
	check(game.world.landmarks.kinds>=1000 and not game.world.on_deck(),"river landmarks and no artificial pier")
	var target_bridge:=Vector3(S.Geo.BRIDGE_X,3.,-5.)
	check(game.world.camera.is_position_in_frustum(target_bridge),"bridge appears from first bend")
	game.toggle_lens()
	check(game.world.camera.fov<35. and game.ui.lens.visible,"river inspection zoom")
	var x0:=S.Geo.BRIDGE_X
	check(not game.world.clear_cast(Vector3(x0-8.,.035,-4.),Vector3(x0+8.,.035,-4.)),"bridge intercepts cast")
	for x in range(-95,-66):
		game.world.walk_to(Vector2(x,game.world.shore(x)+1.))
		if absf(x-x0)<5.:check(game.world.foot.y>=1.8 and game.world.foot.y<5.2,"pass under bridge "+str(x))
	game.relocate(1)
	game.sim.rod=7
	game.sim.lure=9
	game.gear.rebuild(7,0,9)
	var pool:Vector3=game.edge()+Vector3(4.,0.,-7.)
	check(game.pick(game.world.camera.unproject_position(pool)),"Nano Zero short cast on Uzdyanka")
	game.cast()
	for j in range(120):game._physics_process(1./60.)
	check(game.sim.state==S.State.RETRIEVE and not game.close_view,"splash in river")
	game.ui.abort_cast()
	game.sim.rod=0
	game.sim.lure=0
	game.start_session(8,1)
	game.to_pier()
	check(game.world.on_deck() and game.edge().z<game.world.shore(game.world.foot.x)-3.,"direct pier travel")
	game.relocate(1)
	game.previous_target=game.edge()+Vector3.FORWARD*9.
	game.retarget()
	check(game.selected and game.aim.distance_to(game.previous_target)<.01 and game.sim.state==S.State.READY,"restore mark with no automatic cast")
	game.relocate(1)
	var stick:Control=game.ui.stick
	touch(stick,0,stick.size*.5,true)
	drag(stick,0,stick.size*.5+Vector2(66,0))
	for i in range(15):game._physics_process(.016)
	touch(stick,0,stick.size*.5,false)
	check(game.world.foot.x>.25 and stick.axis.is_zero_approx(),"touch walk")
	game.relocate(3)
	touch(stick,0,stick.size*.5,true)
	drag(stick,0,stick.size*.5+Vector2(103,0))
	for i in range(4000):game._physics_process(.016)
	check(game.world.foot.x>170. and game.world.foot.y-game.world.shore(game.world.foot.x)<3.8,"follow a winding shore at a run")
	touch(stick,0,stick.size*.5,false)
	check(not stick.sprint,"release sprint")
	game.relocate(1)
	game.ui.tab=0
	for k in range(C.RODS.size()):
		game.ui.equip(k)
		check(game.sim.fits(game.sim.lure) and absf(game.gear.seat-.001*C.PROFILES[k][0])<.001,"grip and compatible lure "+str(k))
		await process_frame
	for i in range(3):
		game.ui.tab=i
		game.ui.show_gear()
		game.ui.equip(i)
		await process_frame
	game.ui.resume()
	var px:Vector2=game.world.camera.unproject_position(Vector3(0,.035,-16))
	game.tap_water(px)
	game.tap_water(px)
	check(game.selected and game.sim.state==S.State.READY,"marker needs double tap after selection")
	game.clock+=.5
	game.tap_water(px)
	check(game.sim.state==S.State.READY,"slow pair rejected")
	game.tap_water(px)
	check(game.sim.state==S.State.SWING,"double tap casts")

	for i in range(135):game._physics_process(1./60.)
	game.ui.sync()
	check(game.sim.state==S.State.RETRIEVE and game.ui.dial.visible,"cast transitions to dial")
	game.ui.marker_tick()
	check(not game.ui.marker.visible and game.ui.rod_pad.visible,"cast target removed during retrieve")
	game.sim.trigger=INF
	game.sim.speed=8.
	game.sim.position=game.world.camera.global_position+Vector3(6.,-2.,-3.)
	for i in range(22):game.visual(.033)
	check(game.gear.arc<.065 and absf(angle_difference(game.gear.tip_yaw,game.gear.rod_yaw))<.001,"straight fast retrieve even across the bank")
	var dial:Control=game.ui.dial
	check(dial.position.x<100 and game.ui.readout.position.x>500,"left reel and right clutch")
	game.ui.drag.value=.73
	check(absf(game.sim.drag-.73)<.001,"clutch adjustment")
	var mid:=dial.size*.5
	var p:=mid+Vector2(90,0)
	game.sim.gain=1.
	var before:float=game.sim.turns
	touch(dial,3,p,true)
	drag(dial,4,mid+Vector2(0,85))
	for j in range(10):drag(dial,3,p)
	check(game.sim.turns==before,"no winding for tap or wrong finger")
	for sign_v in [1,-1]:
		for j in range(1,49):drag(dial,3,mid+Vector2.from_angle(sign_v*TAU*j/48.)*90)
		touch(dial,3,p,false)
		check(absf(game.sim.turns-before-1.)<.003,"one circular gesture "+str(sign_v))
		before=game.sim.turns
		touch(dial,3,p,true)
	await process_frame
	var pad:Control=game.ui.rod_pad
	var pc:Vector2=pad.get_global_transform_with_canvas()*(pad.size*.5)
	var turn_before:float=game.sim.turns
	drag(dial,3,mid+Vector2(0,100))
	drag(dial,3,mid+Vector2(100,0))
	check(absf(game.sim.turns-turn_before-.5)<.001 and absf(dial.angle)<.001,"reverse without lifting thumb")
	pointer(5,pc,true)
	var move:=InputEventScreenDrag.new()
	move.index=5
	move.position=pc+Vector2.RIGHT*63.
	root.push_input(move,true)
	for j in range(10):game.visual(.033)
	var right_yaw:float=game.gear.rod_yaw
	move.position=pc+Vector2.LEFT*63.
	root.push_input(move,true)
	for j in range(10):game.visual(.033)
	check(dial.finger==3 and pad.finger==5 and angle_difference(right_yaw,game.gear.rod_yaw)>1.2,"right pad steers rod while winding")
	pointer(5,pc,false)
	var slider:Control=game.ui.drag
	var target:Vector2=slider.get_global_transform_with_canvas()*(slider.size*Vector2(.3,.5))
	pointer(1,target,true)
	pointer(1,target,false)
	check(dial.finger==3 and game.sim.drag<.45,"adjust clutch while cranking")
	game.sim.choose_fish()
	game.ui.sync()
	target=game.ui.strike.get_global_transform_with_canvas()*(game.ui.strike.size*.5)
	pointer(2,target,true)
	pointer(2,target,false)
	check(dial.finger==3 and game.sim.state==S.State.FIGHT,"second thumb can strike during rotation")
	game.sim.choose_fish()
	var start:=Vector2(556,438)
	pointer(2,start,true)
	var up:=InputEventScreenDrag.new()
	up.index=2
	up.relative=Vector2(5,-88)
	up.position=start+up.relative
	root.push_input(up,true)
	pointer(2,up.position,false)
	check(game.sim.state==S.State.FIGHT,"swipe strikes during rotation")
	game.ui.sync()
	game.ui.marker_tick()
	check(not game.ui.marker.visible,"no marker follows a hooked fish")
	var initial_yaw:float=game.yaw
	pointer(7,start,true)
	move.index=7
	move.position=start+Vector2(120,1)
	root.push_input(move,true)
	move.position=start+Vector2(251,-10)
	root.push_input(move,true)
	check(angle_difference(game.yaw,initial_yaw)>.8,"scenery drag continues past old swipe threshold")
	pointer(7,target,false)
	check(game.touch==-1,"release over HUD ends camera drag")
	pointer(6,pc,true)
	move.index=6
	move.position=pc+Vector2.UP*74.
	root.push_input(move,true)
	check(game.sim.pump>0. and pad.axis.y<-.7,"lift through right pad")
	game.sim.running=.4
	game.sim.direction=1.
	move.position=pc+Vector2.LEFT*72.
	root.push_input(move,true)
	game._physics_process(.016)
	check(game.sim.braced and game.sim.brace<0.,"right pad counters run")
	pointer(6,pc,false)
	game.yaw=initial_yaw
	game.world.move_camera(game.yaw,game.pitch,0.)
	var rig=game.gear
	var cam=game.world.camera
	rig.tracking=true
	rig.taut=true
	var worst:=0.
	var contact:=0.
	for length_m in [2.4,4.9,12.]:
		for offset in [-.7,0.,.7]:
			rig.load_target=cam.global_position+cam.global_basis*Vector3(length_m*offset,-1.7,-length_m)
			for j in range(16):
				rig.animate(cam,1./30.,1.26,.49,game.yaw+.32,j*.075,1.,0.)
				if j>6:contact=maxf(contact,rig.knob.global_position.distance_to(rig.hands.left.global_position))
			var d:Vector3=rig.load_target-rig.guide_points[-1]
			var t:Vector3=rig.tip_tangent
			var err:=absf(rad_to_deg(Vector2(t.x,t.z).angle_to(Vector2(d.x,d.z))))
			var pitch_err:=rad_to_deg(t.angle_to(d))
			var handle_dir:Vector3=-rig.grip_pose.basis.z
			var cap_reached:bool=rig.arc>=1.259
			if cap_reached:
				# At short range forcing exact tangency would fold the tip back.
				check(pitch_err<rad_to_deg(handle_dir.angle_to(d)) and rig.arc<=1.261,"load-limited bend aims toward fish")
				check(absf(handle_dir.cross(t).normalized().dot(d.normalized()))<.01,"loaded blank in force plane")
			else:
				worst=maxf(worst,maxf(err,pitch_err))
				check(pitch_err<1.6,"3D line error %.2f degrees"%pitch_err)
				check(err<1.6,"tip tracks line %.2f degrees at %.1f m"%[err,length_m])
			rig.draw_line(rig.load_target,.01,true)
			var measured:=0.
			for i in range(1,rig.rod_points.size()):measured+=rig.rod_points[i].distance_to(rig.rod_points[i-1])
			check(absf(measured-rig.rod_len)<.0001,"conserved rod length")
	print("TRACKING: worst ",worst," degrees, knob error ",contact)
	check(contact<.00005,"left pinch follows handle through the turn")
	game.ui.show_pause()
	check(dial.finger==-1 and not game.ui.hud.visible,"pause clears pointer")
	game.ui.resume()
	game.visual(.05)
	check(is_equal_approx(game.gear.rot_phase,game.sim.turns*TAU),"3D handle follows finger")
	for i in range(6):
		game.gear.show_fish(i,.52)
		game.gear.present_fish(game.world.camera,1.)
		check(game.gear.fish.species==i and game.gear.hands.cup_l.visible,"predator mesh "+str(i))
		game.gear.hide_fish()
	game.world.ease_gpu()
	game.world.tick(.3)
	check(game.world.reduced and game.world.reflect_view.render_target_update_mode==SubViewport.UPDATE_DISABLED,"low memory degrades GPU effects")
	game.audio.toggle()
	await create_timer(.75).timeout
	game.queue_free()
	await process_frame
	print("TESTS PASSED: %d"%checks if failures==0 else "TESTS FAILED: %d"%failures)
	quit(0 if failures==0 else 1)
