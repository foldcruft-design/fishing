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
	check(sim.start_cast(),"cast begins")
	sim.tick(2)
	check(is_equal_approx(sim.power,1),"power clamps")
	sim.release_cast(0,Vector3(0,2,2))
	check(sim.state==S.State.FLYING and sim.distance>20,"cast has trajectory and distance")
	for i in range(80): sim.tick(0.1)
	check(sim.state==S.State.WAITING and sim.feed>0,"settles and creates feed spot")
	sim.bite_wait=0.1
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
	game.audio.toggle()
	await process_frame
	game.queue_free()
	await process_frame
	print("TESTS PASSED: %d" % checks if failures==0 else "TESTS FAILED: %d/%d" % [failures,checks])
	quit(0 if failures==0 else 1)
