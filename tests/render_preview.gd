extends SceneTree
# Actual GL Compatibility game frames. Not mock-ups; used by CI for visual QA.
func _initialize() -> void:
	call_deferred("run")
func shot(name:String) -> void:
	for i in range(3):
		await process_frame
		await RenderingServer.frame_post_draw
	var im:=root.get_texture().get_image()
	if im==null or im.is_empty():
		printerr("PREVIEW ERROR: no framebuffer")
		quit(1)
		return
	var dir:=ProjectSettings.globalize_path("res://build/previews")
	DirAccess.make_dir_recursive_absolute(dir)
	var result:=im.save_jpg(dir+"/"+name+".jpg",0.86)
	if result!=OK:
		printerr("PREVIEW ERROR: save failed")
		quit(1)
		return
	print("FRAME SAVED: "+name+" "+str(im.get_size()))
	im.resize(768,432,Image.INTERPOLATE_LANCZOS)
	im.save_jpg("/tmp/spin-preview-"+name+".jpg",0.68)
func run() -> void:
	var game:Node=load("res://main.tscn").instantiate()
	game.sim.persistence=false
	root.add_child(game)
	await process_frame
	await shot("01-menu")
	# Capture actual in-game landscape before the menu and Android export.
	game.start_session(9,0)
	game.ui.hud.visible=false
	game.gear.visible=false
	game.world.walk_to(Vector2(-40.,game.world.shore(-40.)+1.6))
	game.yaw=1.468
	game.pitch=.075
	game.toggle_lens()
	await shot("uz-bridge")
	var cover:=root.get_texture().get_image()
	if cover.save_jpg("res://assets/hd/uzdyanka.bank",.93)!=OK:
		printerr("PREVIEW ERROR: river cover")
		quit(1)
		return
	for k in [1,2,3,4,5,6]:
		game.relocate(k)
		game.toggle_lens()
		await shot("uz-"+str(k))
		if k==5:
			game.world.walk_to(Vector2(136.,11.1))
			game.yaw=-1.21
			game.pitch=.158
			game.world.move_camera(game.yaw,game.pitch,1.)
			game.world.update_reflection()
			await shot("uz-line")
	game.relocate(1)
	game.yaw=-.20
	game.world.move_camera(game.yaw,.06,0.)
	game.pitch=.06
	game.world.update_reflection()
	await shot("uz-meadow")
	game.to_street()
	game.toggle_lens()
	await shot("uz-street")
	game.world.walk_to(Vector2(45.,49.65))
	game.yaw=1.39
	game.pitch=-.068
	game.world.move_camera(game.yaw,game.pitch,1.)
	game.world.update_reflection()
	await shot("uz-cover")
	game.world.walk_to(Vector2(41.8,game.world.shore(41.8)+3.6))
	game.yaw=-.14
	game.pitch=-.305
	game.toggle_lens()
	await shot("uz-willow")
	game.world.walk_to(Vector2(-48.,game.world.shore(-48.)+1.4))
	game.yaw=1.34
	game.pitch=.04
	game.world.move_camera(game.yaw,game.pitch,0.)
	game.world.update_reflection()
	await shot("uz-bend")
	for desc in [[-141.,1.22,-.92,-.073,"track"],[102.,1.46,-1.34,-.063,"wires"],[6.,1.22,-.98,-.055,"house"],[270.,1.63,1.04,-.083,"reach"]]:
		var px:float=desc[0]
		var offset:float=desc[1] if px!=102. else preload("res://scripts/geography.gd").track(px)
		game.world.walk_to(Vector2(px,game.world.shore(px)+offset))
		game.yaw=desc[2]
		game.pitch=desc[3]
		game.world.move_camera(game.yaw,game.pitch,0.)
		game.world.update_reflection()
		await shot("uz-"+desc[4])
	game.winter_arrival(-81.,false,true)
	await shot("uz-cross")
	game.winter_arrival(18.,true)
	await shot("uz-far")
	game.relocate(1)
	game.gear.visible=true
	game.ui.hud.visible=true
	game.toast_until=0.
	game.ui.sync()
	await shot("lake-9")
	game.stop()
	game.ui.choose_peg(9)
	await shot("uz-map")
	game.ui.show_home()
	game.ui.show_quests()
	await shot("21-quests")
	game.ui.show_locations()
	await shot("07-map")
	game.ui.choose_peg(4)
	await shot("16-shore")
	game.ui.show_settings()
	await shot("19-settings")
	game.sim.journal=[{"lake":4,"spot":1,"fish":3,"lure":0,"cast":17.4,"time":15.8,"paid_out":3.4,"kg":.94}]
	game.sim.total=1
	game.sim.best=.94
	game.ui.show_journal()
	await shot("20-journal")
	game.sim.trophies["3"]=game.sim.journal[0]
	game.sim.trophies["1"]={"lake":6,"spot":1,"fish":1,"lure":10,"kg":1.1,"time":72.4,"runs":14,"paid_out":11.}
	game.ui.show_trophies()
	await shot("25-trophies")
	game.sim.journal=[]
	game.sim.total=0
	game.sim.best=0.
	game.sim.rod=5
	game.sim.reel=4
	game.ui.tab=0
	game.ui.show_gear()
	await shot("09-rod")
	game.sim.rod=8
	game.sim.lure=10
	game.ui.show_gear()
	await shot("22-air")
	game.sim.rod=7
	game.ui.show_gear()
	await shot("23-zero")
	game.ui.tab=1
	game.ui.show_gear()
	await shot("08-tackle")
	game.start_session(0)
	await process_frame
	var chosen:bool=game.pick(game.world.camera.unproject_position(Vector3(-3.2,.035,-12.)))
	if not chosen:
		printerr("PREVIEW ERROR: projection")
		quit(1)
		return
	await shot("02-cast")
	var target:Vector2=game.world.camera.unproject_position(game.aim)
	game.tap_water(target)
	game.tap_water(target)
	for i in range(130):game._physics_process(1./60.)
	game.ui.sync()
	for i in range(9):game.visual(.05)
	game.sim.wind(PI*.48)
	game.sim.trigger=99.
	game.toast_until=0.
	await shot("03-retrieve")
	game.ui.show_pause()
	await shot("10-pause")
	game.ui.resume()
	game.sim.choose_fish()
	game.set_physics_process(false)
	game.sim.elapsed=.21
	game.ui.sync()
	await shot("11-strike")
	game.sim.hook()
	game.sim.fish_id=1
	game.sim.fish_weight=1.
	game.sim.next_run=0.
	game.sim.tick(.23)
	game.sim.tick(.23)
	for i in range(13):game.visual(.045)
	game.ui.sync()
	await shot("17-run")
	game.sim.position=game.edge()+Vector3(2.62,-.52,-5.7)
	game.sim.distance=6.27
	game.sim.turns=1.62
	game.toast_until=0.
	for j in range(18):game.visual(.033)
	game.ui.sync()
	await shot("26-side")
	game.ui.rod_pad.aim(game.ui.rod_pad.size*.5+Vector2(62,-15))
	for j in range(12):game.visual(.033)
	await shot("29-steer")
	game.ui.rod_pad.clear()
	game.sim.turns=2.06
	for j in range(10):game.visual(.033)
	await shot("27-knob")
	game.set_physics_process(true)
	for i in range(6):
		game.sim.state=game.sim.State.LANDED
		game.sim.fish_weight=[.49,1.56,1.8,.65,.56,1.3][i]
		game.sim.fish_id=i
		game.catch_fish()
		await shot(["04-perch","05-pike","12-zander","13-chub","14-ide","15-asp"][i])
		game.release()
	for i in range(9):
		if i!=0:game.start_session(i,1)
		else:game.relocate(1)
		game.toast_until=0.
		game.ui.hud.visible=false
		game.gear.visible=false
		await shot("lake-"+str(i))
		game.ui.hud.visible=true
		game.gear.visible=true
		if i==4:await shot("06-river")
		if i==7:
			game.world.walk_to(Vector2(-14.,game.world.shore(-14.)+.8))
			game.yaw=0.
			game.pitch=.04
			game.world.move_camera(game.yaw,game.pitch,0.)
			game.ui.sync()
			await shot("28-vitebsk")
		if i==6:
			game.to_pier()
			for step in range(24):game.world.walk_to(game.world.foot+Vector2.DOWN*.25)
			game.pitch=-.27
			game.world.move_camera(game.yaw,game.pitch,0.)
			game.ui.sync()
			await shot("24-pier")
	game.relocate(6)
	await shot("18-east")
	game.audio.toggle()
	await create_timer(.15).timeout
	game.queue_free()
	await process_frame
	print("RENDER CHECK PASSED")
	quit(0)
