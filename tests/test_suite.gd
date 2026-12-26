extends SceneTree
const S = preload("res://scripts/simulation.gd")
const C = preload("res://scripts/catalog.gd")
var failures := 0
var checks := 0

func _initialize() -> void:
	call_deferred("run")

func check(condition:bool,description:String) -> void:
	checks+=1
	if not condition:
		failures+=1
		printerr("FAIL: "+description)
	else: print("PASS: "+description)

func run() -> void:
	var sim:=S.new()
	sim.rng.seed=12345
	sim.feeder=4
	check(not sim.start_cast(),"overweight feeder rejected")
	sim.feeder=0
	sim.feeding=false
	sim.feed_spots.append({"pos":Vector3(0,0,-53),"grams":100.,"mix":0,"radius":10.})
	check(sim.start_cast(),"cast begins")
	sim.tick(2)
	check(is_equal_approx(sim.power,1),"power clamps")
	sim.release_cast(0,Vector3(0,2,2))
	check(sim.state==S.State.FLYING and sim.distance>20,"cast has trajectory and distance")
	for i in range(80): sim.tick(0.1)
	check(sim.state==S.State.WAITING and sim.feed>0,"settles and creates feed spot")
	sim.bite_wait=0.01
	sim.tick(0.2)
	check(sim.state==S.State.BITE,"bite arrives")
	sim.tick(0.4)
	check(sim.strike(),"timed strike hooks fish")
	sim.fish_id=1
	sim.fish_weight=0.3
	sim.drag=0.52
	sim.reeling=true
	for i in range(1000):
		sim.tick(0.05)
		if sim.distance<=3.1 or sim.state!=S.State.FIGHT:break
	check(sim.state==S.State.FIGHT and sim.distance<=3.1,"reeling brings fish to landing range")
	var old:=sim.credits
	check(sim.land(),"landing net catches fish")
	check(sim.total_caught==1 and sim.credits>old and sim.journal.size()==1,"progress and journal update")
	sim.finish_catch()
	check(sim.state==S.State.READY,"new cast after catch")
	check(sim.buy("reel",0),"owned equipment is selectable")
	sim.credits=0
	check(not sim.buy("rod",3),"insufficient currency blocks purchase")
	sim.credits=1000
	check(sim.buy("chair",2) and 2 in sim.unlocked_chairs,"chair purchase")
	sim.select_location(2)
	sim.rod=3
	sim.feeder=4
	check(sim.start_cast(),"heavy rod accepts river feeder")
	sim.tick(2)
	sim.clip_distance=27
	sim.release_cast(0,Vector3.ZERO)
	check(sim.cast_distance<=27,"clipped distance works")
	sim.state=S.State.BITE
	sim.elapsed=0.5
	sim.fish_id=4
	sim.fish_weight=5.5
	sim.leader=0
	sim.drag=0.9
	sim.strike()
	sim.reeling=true
	for i in range(160):sim.tick(0.05)
	check(sim.state==S.State.READY,"overload can break weak leader")
	# Ballistics, sinking, line and finite retrieval.
	var phys:=S.new()
	phys.rng.seed=1234
	phys.feeding=false
	phys.start_cast()
	phys.tick(0.8)
	phys.release_cast(0,Vector3(0,1.8,2))
	phys.tick(phys.flight_duration*0.4)
	check(phys.trajectory.y>1.8 and phys.line_paid>0,"ballistic flight rises and pays line")
	phys.tick(phys.flight_duration)
	check(phys.state in [S.State.SINKING,S.State.WAITING],"water contact transitions to sinking")
	for i in range(160):
		phys.tick(0.05)
		if phys.state==S.State.WAITING:break
	check(phys.state==S.State.WAITING and phys.underwater_position.y<0,"feeder settles beneath surface")
	phys.retrieve()
	check(phys.state==S.State.RETRIEVING and phys.distance>0,"retrieval starts instead of teleporting")
	var before:=phys.distance
	phys.tick(0.4)
	check(phys.distance<before and phys.state==S.State.RETRIEVING,"retrieval advances continuously")
	for i in range(300):
		phys.tick(0.05)
		if phys.state==S.State.READY:break
	check(phys.state==S.State.READY,"retrieval finishes at shore")
	var feed:=S.new()
	feed.rng.seed=314
	check(feed.feeding and feed.actual_mass()==44.,"start in unhooked feed mode with correct loaded mass")
	for j in range(2):
		feed.start_cast()
		feed.tick(.7)
		feed.release_cast(0.,Vector3(0,2,2))
		check(feed.clip_distance>0. and feed.state==S.State.FLYING,"automatic distance clip")
		for i in range(600):
			feed.tick(.05)
			if feed.state in [S.State.READY,S.State.BITE]:break
		check(feed.state==S.State.READY,"unhooked deposit and automatic retrieval")
		if j==0:check(feed.feed<S.ACTIVE_GRAMS,"one small cage does not prime the mark")
	var grams:=feed.concentration(feed.mark)
	check(grams>S.ACTIVE_GRAMS and feed.bucket==1472,"repeat deposits build a swim and consume mix")
	check(feed.concentration(feed.mark+Vector3.RIGHT*8.)<.1,"missed cast cannot borrow distant bait")
	feed.tick(2.)
	check(feed.concentration(feed.mark)<grams,"loose feed decays")
	feed.switch_mode()
	feed.start_cast()
	feed.tick(1.7)
	feed.release_cast(0.,Vector3(0,2,2))
	for j in range(800):
		feed.tick(.05)
		if feed.state==S.State.BITE:break
	check(feed.state==S.State.BITE,"fishing on a prepared mark triggers bite")
	feed.select_location(1)
	check(feed.feed_spots.is_empty() and feed.clip_distance==0 and feed.feeding,"new session clears swim")
	feed.bucket=0.
	check(not feed.start_cast(),"empty bucket blocks throw")
	feed.bucket=1500.
	feed.switch_mode()
	feed.start_cast()
	feed.tick(.4)
	feed.release_cast(.2,Vector3(0,2,2))
	for i in range(40):feed.tick(1.)
	check(feed.state==S.State.WAITING and feed.bite_wait>0,"cold swim has no automatic bite")
	# Instantiate the actual scene, including UI and 3D equipment.
	var game:Node=load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	check(is_instance_valid(game.world.camera),"main scene has 3D camera")
	check(is_instance_valid(game.world.reflect_camera),"planar reflection camera")
	check(game.gear.rod_segments.size()>=40 and game.gear.guides.size()>=9,"detailed rod geometry")
	check(is_instance_valid(game.gear.hands.right) and is_instance_valid(game.gear.hands.left),"first person hand models")
	for i in range(C.LOCATIONS.size()):
		game.start_session(i)
		await process_frame
		check(game.sim.location==i and is_instance_valid(game.gear.feeder),"location "+str(i)+" generates and loads equipment")
		check(absf(game.world.camera.position.x-game.gear.chair_root.position.x)<.001 and absf(game.world.camera.position.z-game.gear.chair_root.position.z)<.001,"seat anchored to chair")
		game.toggle_seat()
		game.ui.stick.axis=Vector2.RIGHT
		var start:Vector2=game.world.foot
		for step in range(12):game.move_player(.016)
		check(game.world.walking and game.world.foot.distance_to(start)>.12,"virtual stick moves player")
		game.cast_down()
		check(game.sim.state==S.State.READY,"no cast while walking")
		game.world.walk_to(Vector2(15,-40))
		check(game.world.foot.y>game.world.shore(15),"shore collision")
		game.toggle_seat()
		check(game.world.walking,"distant seat button turns to station")
		game.world.walk_to(Vector2(.85,5.4))
		game.toggle_seat()
		check(not game.world.walking,"sit back down in reach")
		game.ui.show_gear()
		for tab in ["Удилища","Катушки","Оснастка","Прикормка","Кресла"]:
			game.ui.selected_tab=tab
			game.ui.show_gear()
			await process_frame
		game.ui.show_settings()
		game.ui.show_journal()
		game.ui.show_pause()
		game.ui.clear_modal()
		game.ui.hud.visible=true
	game.sim.state=S.State.FIGHT
	game.sim.fish_weight=0.5
	game.sim.fish_id=0
	game.sim.distance=2
	game.sim.tension=0.4
	game.land()
	await process_frame
	check(game.ui.current_modal=="catch" and is_instance_valid(game.gear.fish),"catch dialog and fish model")
	game.finish_catch()
	check(game.sim.state==S.State.READY,"catch release")
	game.sim.state=S.State.FIGHT
	game.sim.fish_weight=1.
	game.sim.fish_id=3
	game.sim.distance=2.
	game.sim.tension=.31
	game.sim.underwater_position=Vector3(.1,-.12,-1.6)
	game.update_visual(.05)
	game.land()
	check(game.net_motion,"animated net takes control near shore")
	var count:int=game.sim.total_caught
	game.land()
	await create_timer(1.42).timeout
	check(game.ui.current_modal=="catch" and game.sim.total_caught==count+1,"scoop lands fish exactly once")
	game.finish_catch()
	game.audio.toggle()
	await create_timer(.14).timeout
	await process_frame
	game.queue_free()
	await process_frame
	print("TESTS PASSED: %d" % checks if failures==0 else "TESTS FAILED: %d/%d" % [failures,checks])
	quit(0 if failures==0 else 1)
