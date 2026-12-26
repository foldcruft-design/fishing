extends SceneTree
# Actual GL Compatibility game frames. Not mock-ups; used by CI for visual QA.
func _initialize() -> void:
	call_deferred("run")
func shot(name:String) -> void:
	for i in range(4):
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
	im.save_jpg("/tmp/feeder-preview-"+name+".jpg",0.68)
func run() -> void:
	var game:Node=load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_quality(1)
	await shot("01-menu")
	game.start_session(0)
	await process_frame
	game.toggle_seat()
	game.world.walk_to(Vector2(1.85,7.35))
	game.look_yaw=.63
	game.look_pitch=-.32
	game.move_player(.6)
	await shot("06-walk")
	game.world.walk_to(Vector2(.9,5.4))
	game.toggle_seat()
	game.move_player(.6)
	await shot("07-seat")
	game.ui.selected_tab="Прикормка"
	game.ui.show_gear()
	await shot("08-bait")
	game.ui.back()
	game.cast_down()
	game.sim.power=0.56
	for i in range(10):game.update_visual(0.05)
	await shot("02-cast")
	game.sim.state=game.sim.State.WAITING
	game.sim.distance=23
	game.sim.cast_distance=23
	game.sim.depth=3.0
	game.sim.underwater_position=Vector3(0,-3,-23)
	game.retrieve()
	for i in range(12):game.update_visual(0.05)
	await shot("03-retrieve")
	game.sim.state=game.sim.State.FIGHT
	game.sim.fish_weight=0.69
	game.sim.fish_id=1
	game.sim.distance=2
	game.sim.tension=0.4
	game.land()
	await shot("04-roach")
	game.finish_catch()
	game.sim.state=game.sim.State.FIGHT
	game.sim.fish_weight=1.85
	game.sim.fish_id=0
	game.sim.distance=2
	game.sim.tension=0.4
	game.land()
	await shot("05-bream")
	game.audio.toggle()
	await create_timer(.15).timeout
	game.queue_free()
	await process_frame
	print("RENDER CHECK PASSED")
	quit(0)
