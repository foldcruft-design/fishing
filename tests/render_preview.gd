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
	im.save_jpg("/tmp/spin-preview-"+name+".jpg",0.68)
func run() -> void:
	var game:Node=load("res://main.tscn").instantiate()
	game.sim.persistence=false
	root.add_child(game)
	await process_frame
	await shot("01-menu")
	game.ui.show_locations()
	await shot("07-map")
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
	game.cast()
	for i in range(130):game._physics_process(1./60.)
	game.ui.sync()
	for i in range(9):game.visual(.05)
	game.sim.wind(PI*.48)
	game.sim.trigger=99.
	game.toast_until=0.
	await shot("03-retrieve")
	for i in range(2):
		game.sim.state=game.sim.State.LANDED
		game.sim.fish_weight=[.49,1.56][i]
		game.sim.fish_id=i
		game.catch_fish()
		await shot("04-perch" if i==0 else "05-pike")
		game.release()
	game.start_session(4,0)
	game.yaw=-.48
	game.toast_until=0.
	await shot("06-river")
	game.audio.toggle()
	await create_timer(.15).timeout
	game.queue_free()
	await process_frame
	print("RENDER CHECK PASSED")
	quit(0)
