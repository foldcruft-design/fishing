extends CanvasLayer
const C = preload("res://scripts/catalog.gd")
const LIGHT := Color(0.94,0.96,0.91)
const MUTED := Color(0.67,0.77,0.72)
const GOLD := Color(0.92,0.76,0.44)
const GREEN := Color(.16,.51,.50)
var game:Node
var theme_ui:Theme
var root:Control
var hud:Control
var modal:Control
var stick:Control
var dial:Control
var marker:Control
var toast:Label
var status:Label
var zone:Label
var strike:Button
var clutch:Label
var drag: HSlider
var less:Button
var more:Button
var hud_pointer:=-1
var sliding:=false
var window:ProgressBar
var scroll_pos:=0
var preview_camera:Camera3D
var preview_center:Vector3
var orbit:=0.
var zoom:=1.
var preview_scale:=1.
var gear_button:Button
var readout:Control
var line_info:Label
var tension:ProgressBar
var energy:ProgressBar
var current_modal:=""
var tab:=0
var check_info:Label
var peg_picker:Button
var loaded_id:=-1
const ATLAS=preload("res://assets/locations.jpg")

func style(bg: Color,border := Color(0.48,0.61,0.53,0.30),radius := 8) -> StyleBoxFlat:
	var s:=StyleBoxFlat.new()
	s.bg_color=bg
	s.border_color=border
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius)
	s.content_margin_left=14
	s.content_margin_right=14
	s.content_margin_top=8
	s.content_margin_bottom=8
	return s

func setup(parent_game:Node) -> void:
	game=parent_game
	theme_ui=Theme.new()
	theme_ui.default_font_size=19
	theme_ui.set_color("font_color","Label",LIGHT)
	theme_ui.set_color("font_color","Button",LIGHT)
	theme_ui.set_color("font_hover_color","Button",Color.WHITE)
	theme_ui.set_color("font_pressed_color","Button",Color.WHITE)
	theme_ui.set_color("font_disabled_color","Button",Color(0.53,0.59,0.55))
	theme_ui.set_stylebox("normal","Button",style(Color(0.048,0.096,0.112,0.92)))
	theme_ui.set_stylebox("hover","Button",style(Color(0.18,0.29,0.24,0.97),Color(0.60,0.77,0.65,0.65)))
	theme_ui.set_stylebox("pressed","Button",style(Color(0.25,0.40,0.30,1),Color(0.80,0.86,0.65)))
	theme_ui.set_stylebox("disabled","Button",style(Color(0.10,0.15,0.14,0.43),Color(0.30,0.38,0.33,0.25)))
	theme_ui.set_stylebox("focus","Button",style(Color(0,0,0,0),GOLD))
	theme_ui.set_stylebox("panel","PanelContainer",style(Color(0.019,0.052,0.069,0.84)))
	theme_ui.set_stylebox("background","ProgressBar",style(Color(0.11,0.17,0.15),Color(0.31,0.43,0.35),5))
	theme_ui.set_stylebox("fill","ProgressBar",style(GREEN,Color(0,0,0,0),5))
	root=Control.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter=Control.MOUSE_FILTER_IGNORE
	root.theme=theme_ui
	build_hud()
	show_home()

func label(value:String,size:=19,color:=LIGHT) -> Label:
	var n:=Label.new()
	n.text=value
	n.add_theme_font_size_override("font_size",size)
	n.add_theme_color_override("font_color",color)
	n.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return n
func button(value:String,cb:Callable,wide:=0.0,high:=48.0,primary:=false) -> Button:
	var n:=Button.new()
	n.text=value
	n.custom_minimum_size=Vector2(wide,high)
	n.focus_mode=Control.FOCUS_NONE
	if primary:
		n.add_theme_stylebox_override("normal",style(Color(0.06,0.39,0.36),Color(0.53,0.72,0.51,0.75)))
		n.add_theme_stylebox_override("hover",style(Color(0.108,0.48,0.464),GOLD))
	if cb.is_valid(): n.pressed.connect(cb)
	return n
func vbox(parent:Node,gap:=8) -> VBoxContainer:
	var n:=VBoxContainer.new()
	n.add_theme_constant_override("separation",gap)
	parent.add_child(n)
	return n
func hbox(parent:Node,gap:=8) -> HBoxContainer:
	var n:=HBoxContainer.new()
	n.add_theme_constant_override("separation",gap)
	parent.add_child(n)
	return n
func panel(parent:Node) -> PanelContainer:
	var n:=PanelContainer.new()
	parent.add_child(n)
	return n
func rect(parent:Control,anchor:Vector4,offsets:Vector4) -> Control:
	var n:=Control.new()
	parent.add_child(n)
	n.anchor_left=anchor.x
	n.anchor_top=anchor.y
	n.anchor_right=anchor.z
	n.anchor_bottom=anchor.w
	n.offset_left=offsets.x
	n.offset_top=offsets.y
	n.offset_right=offsets.z
	n.offset_bottom=offsets.w
	n.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return n
func fill(n:Control) -> void:
	n.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
func bar(parent:Node,color:Color) -> ProgressBar:
	var n:=ProgressBar.new()
	n.max_value=1
	n.show_percentage=false
	n.custom_minimum_size=Vector2(220,15)
	n.add_theme_stylebox_override("fill",style(color,Color(0,0,0,0),5))
	parent.add_child(n)
	return n

func amber(n:Button) -> Button:
	n.add_theme_stylebox_override("normal",style(Color("ffbe60"),Color.TRANSPARENT,10))
	n.add_theme_stylebox_override("hover",style(Color("ffd18b"),Color.TRANSPARENT,10))
	for key in ["font_color","font_hover_color"]:n.add_theme_color_override(key,Color("112229"))
	n.add_theme_font_size_override("font_size",22)
	return n

func place(n:Control,parent:Control,anchor:Vector2,offset:Vector2,extent:Vector2) -> void:
	parent.add_child(n)
	n.anchor_left=anchor.x
	n.anchor_right=anchor.x
	n.anchor_top=anchor.y
	n.anchor_bottom=anchor.y
	n.offset_left=offset.x
	n.offset_top=offset.y
	n.offset_right=offset.x+extent.x
	n.offset_bottom=offset.y+extent.y

func build_hud() -> void:
	hud=rect(root,Vector4(0,0,1,1),Vector4.ZERO)
	var info:=PanelContainer.new()
	place(info,hud,Vector2.ZERO,Vector2(24,22),Vector2(332,80))
	var col:=vbox(info,2)
	zone=label("",21)
	col.add_child(zone)
	status=label("",16,GOLD)
	col.add_child(status)
	gear_button=button("Снасти",show_gear)
	place(gear_button,hud,Vector2(1,0),Vector2(-256,22),Vector2(118,54))
	place(button("Меню",show_pause),hud,Vector2(1,0),Vector2(-128,22),Vector2(104,54))
	stick=preload("res://scripts/stick.gd").new()
	place(stick,hud,Vector2(0,1),Vector2(30,-214),Vector2(180,180))
	dial=preload("res://scripts/dial.gd").new()
	place(dial,hud,Vector2(0,1),Vector2(20,-264),Vector2(244,244))
	dial.turned.connect(func(d):game.sim.wind(d))
	marker=preload("res://scripts/marker.gd").new()
	hud.add_child(marker)
	marker.mouse_filter=Control.MOUSE_FILTER_IGNORE
	peg_picker=button("Участки берега",show_pegs)
	place(peg_picker,hud,Vector2.ONE,Vector2(-246,-92),Vector2(218,59))
	strike=button("Подсечь   ↑",Callable(),0.,60.,true)
	strike.button_down.connect(func():game.sim.hook())
	place(strike,hud,Vector2.ONE,Vector2(-250,-310),Vector2(222,66))
	window=ProgressBar.new()
	window.show_percentage=false
	window.max_value=1.
	window.step=.001
	window.add_theme_stylebox_override("fill",style(Color("8bf1dc"),Color.TRANSPARENT,3))
	place(window,hud,Vector2.ONE,Vector2(-250,-242),Vector2(222,8))
	toast=label("",18)
	toast.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	toast.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	toast.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	toast.add_theme_stylebox_override("normal",style(Color(.03,.08,.10,.9)))
	place(toast,hud,Vector2(.5,0),Vector2(-262,22),Vector2(524,64))
	readout=PanelContainer.new()
	place(readout,hud,Vector2.ONE,Vector2(-366,-223),Vector2(338,199))
	var v:=vbox(readout,5)
	line_info=label("",17)
	v.add_child(line_info)
	tension=bar(v,GOLD)
	tension.step=.001
	energy=bar(v,Color("62d3be"))
	energy.step=.001
	clutch=label("",17)
	v.add_child(clutch)
	var row:=hbox(v,9)
	drag=HSlider.new()
	drag.min_value=.1
	drag.max_value=.95
	drag.step=.01
	drag.value=game.sim.drag
	drag.custom_minimum_size=Vector2(174,54)
	drag.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	drag.value_changed.connect(func(value):game.sim.drag=value)
	drag.drag_ended.connect(func(changed):game.sim.save())
	less=button("−",func():drag.value-=.03;game.sim.save(),54,54)
	row.add_child(less)
	row.add_child(drag)
	more=button("+",func():drag.value+=.03;game.sim.save(),54,54)
	row.add_child(more)
	hud.visible=false

func marker_tick() -> void:
	var s=game.sim
	marker.visible=game.selected or s.active() or s.state in [s.State.SWING,s.State.FLIGHT]
	if not marker.visible:return
	var p:Vector3=game.aim if not s.active() else Vector3(s.position.x,.035,s.position.z)
	var cam:Camera3D=game.world.camera
	if cam.is_position_behind(p):
		marker.visible=false
		return
	marker.position=hud.get_global_transform_with_canvas().affine_inverse()*cam.unproject_position(p)
	marker.aiming=game.selected
	marker.armed=marker.aiming and game.clock-game.marker_tap<=.42
	marker.caption=("Ещё раз" if marker.armed else "2×   ·   %.1f м"%p.distance_to(game.edge())) if marker.aiming else "%.1f м"%s.distance
	marker.queue_redraw()

func sync() -> void:
	var s=game.sim
	var ready:bool=s.state==s.State.READY
	zone.text=C.LOCATIONS[s.location].name
	var peg:int=clampi(roundi(game.world.foot.x/23.)+1,0,2)
	status.text=C.PEGS[s.location][peg]+"   ·   "+C.LURES[s.lure].name
	if s.active():status.text=["","","","Проводка","Удар!","Вываживание"][s.state]+"   ·   "+C.REELS[s.reel].size
	stick.visible=ready
	gear_button.visible=ready
	peg_picker.visible=ready
	strike.visible=s.state==s.State.BITE
	window.visible=strike.visible
	if strike.visible:window.value=1.-s.elapsed/s.strike_time
	clutch.text="Фрикцион   %d %%"%roundi(s.drag*100.)
	toast.visible=game.clock<game.toast_until
	dial.visible=s.active()
	if not dial.visible:dial.clear()
	dial.speed=s.speed
	dial.tension=s.tension
	dial.queue_redraw()
	readout.visible=s.active()
	line_info.text="Леска  %.1f м    /    Глубина  %.1f м\n%s"%[s.paid,s.depth,"Натяжение   /   Силы рыбы" if s.state==s.State.FIGHT else ("На дне" if s.bottom-s.depth<.05 else "Натяжение")]
	tension.value=s.tension
	energy.visible=s.state==s.State.FIGHT
	energy.value=s.fatigue
	tension.modulate=Color("f45b53") if s.tension>.82 else Color.WHITE

func clear_modal() -> void:
	if is_instance_valid(modal):
		root.remove_child(modal)
		modal.queue_free()
	modal=null
	current_modal=""

func resume() -> void:
	clear_modal()
	hud.visible=true
	game.touch=-1
	sync()

func modal_start(kind:String,shade:=.73) -> Control:
	clear_modal()
	hud.visible=false
	stick.clear()
	dial.clear()
	game.audio.set_reeling(false)
	game.touch=-1
	hud_pointer=-1
	game.marker_tap=-10.
	current_modal=kind
	modal=Control.new()
	root.add_child(modal)
	fill(modal)
	var dim:=ColorRect.new()
	dim.color=Color(.009,.029,.042,shade)
	modal.add_child(dim)
	fill(dim)
	return modal

func show_home() -> void:
	var m:=modal_start("home",1.)
	var image:=TextureRect.new()
	image.texture=preload("res://assets/cover.jpg")
	image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	m.add_child(image)
	fill(image)
	var tint:=TextureRect.new()
	var grad:=GradientTexture2D.new()
	grad.gradient=Gradient.new()
	grad.gradient.colors=PackedColorArray([Color(.016,.052,.066,.96),Color(.014,.036,.048,.03)])
	grad.fill_to=Vector2(.61,0)
	tint.texture=grad
	tint.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	m.add_child(tint)
	fill(tint)
	var side:=rect(m,Vector4(0,0,0,1),Vector4(72,52,464,-54))
	var v:=vbox(side,9)
	fill(v)
	v.add_child(label("B E L A R U S",26,GOLD))
	var logo:=label("SPIN",98)
	var font:=FontVariation.new()
	font.base_font=ThemeDB.fallback_font
	font.variation_embolden=.85
	logo.add_theme_font_override("font",font)
	v.add_child(logo)
	v.add_child(label("Уловов   %d       Рекорд   %.2f кг"%[game.sim.total,game.sim.best],19))
	var spacer:=Control.new()
	spacer.size_flags_vertical=Control.SIZE_EXPAND_FILL
	v.add_child(spacer)
	v.add_child(amber(button("На воду     →",show_locations,0,69)))
	v.add_child(button("Мои снасти",show_gear,0,57))
	var links:=hbox(v,10)
	for pair in [["Дневник",show_journal],["Настройки",show_settings]]:
		var link:=button(pair[0],pair[1],0,55)
		link.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		links.add_child(link)

func back() -> void:
	if current_modal=="catch":game.release()
	elif current_modal=="" and game.session:show_pause()
	elif game.session:resume()
	else:show_home()

func screen(kind:String,title:String) -> VBoxContainer:
	var m:=modal_start(kind,.95)
	var wrap:=rect(m,Vector4(0,0,1,1),Vector4(48,30,-48,-32))
	var v:=vbox(wrap,16)
	fill(v)
	var row:=hbox(v)
	var heading:=label(title,32)
	heading.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	row.add_child(heading)
	row.add_child(button("Назад",back,123,52))
	return v

func photo(i:int) -> AtlasTexture:
	var at:=AtlasTexture.new()
	at.atlas=ATLAS
	var w:=ATLAS.get_width()/3.
	var h:=ATLAS.get_height()/2.
	at.region=Rect2(i%3*w+3,floori(i/3.)*h+3,w-6,h-6)
	return at

func show_locations() -> void:
	var v:=screen("locations","Водоёмы Беларуси")
	var grid:=GridContainer.new()
	grid.columns=3
	grid.size_flags_vertical=Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation",15)
	grid.add_theme_constant_override("v_separation",15)
	v.add_child(grid)
	for i in range(C.LOCATIONS.size()):
		var d:Dictionary=C.LOCATIONS[i]
		var card:=button("",func():choose_peg(i))
		card.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		card.size_flags_vertical=Control.SIZE_EXPAND_FILL
		grid.add_child(card)
		var art:=TextureRect.new()
		art.texture=photo(i)
		art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
		card.add_child(art)
		fill(art)
		art.offset_left=5
		art.offset_top=5
		art.offset_right=-5
		art.offset_bottom=-78
		art.mouse_filter=Control.MOUSE_FILTER_IGNORE
		place(label(d.name,21),card,Vector2(0,1),Vector2(15,-69),Vector2(340,29))
		place(label(d.region,16,MUTED),card,Vector2(0,1),Vector2(15,-36),Vector2(340,20))

func choose_peg(i:int) -> void:
	loaded_id=i
	var v:=screen("peg",C.LOCATIONS[i].name)
	var h:=hbox(v,28)
	h.size_flags_vertical=Control.SIZE_EXPAND_FILL
	var pic:=TextureRect.new()
	pic.texture=photo(i)
	pic.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	h.add_child(pic)
	var c:=vbox(h,12)
	c.custom_minimum_size.x=452
	c.alignment=BoxContainer.ALIGNMENT_CENTER
	c.add_child(label("Стартовый участок",26,GOLD))
	c.add_child(label("Течение  %.2f м/с"%C.LOCATIONS[i].current,18,MUTED))
	var names:=PackedStringArray()
	for id in C.LOCATIONS[i].species:
		if not names.has(C.FISH[id].name):names.append(C.FISH[id].name)
	var l:=label(" · ".join(names),18)
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	c.add_child(l)
	for k in range(3):
		c.add_child(button(C.PEGS[i][k],func():enter(i,k),0,65,k==1))
	c.add_child(button("Другой водоём",show_locations,0,49))

func show_pegs() -> void:
	if game.sim.state==game.sim.State.READY:choose_peg(game.sim.location)

func show_pause() -> void:
	var m:=modal_start("pause",.38)
	var s=game.sim
	var card:=PanelContainer.new()
	place(card,m,Vector2(.5,.5),Vector2(-357,-211),Vector2(714,422))
	card.add_theme_stylebox_override("panel",style(Color(.022,.071,.089,.96),Color(.66,.79,.78,.28),20))
	var stack:=vbox(card,14)
	stack.alignment=BoxContainer.ALIGNMENT_CENTER
	var top:=hbox(stack,26)
	var art:=TextureRect.new()
	art.texture=photo(s.location)
	art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.custom_minimum_size=Vector2(221,124)
	top.add_child(art)
	var title:=vbox(top,6)
	title.alignment=BoxContainer.ALIGNMENT_CENTER
	title.add_child(label("П А У З А    /    %02d:%02d"%[int(s.play_time/60.),int(s.play_time)%60],15,GOLD))
	title.add_child(label(C.LOCATIONS[s.location].name,26))
	title.add_child(label("Забросы  %d     Поклёвки  %d     Улов  %d"%[s.casts,s.bites,session_fish()],17,MUTED))
	stack.add_child(button("Продолжить рыбалку    →",resume,0,60,true))
	var grid:=GridContainer.new()
	grid.columns=2
	grid.add_theme_constant_override("h_separation",12)
	grid.add_theme_constant_override("v_separation",10)
	stack.add_child(grid)
	var choices:=[["Дневник",show_journal],["Настройки",show_settings]]
	if s.state==s.State.READY:choices.append_array([["Мои снасти",show_gear],["Сменить водоём",show_locations]])
	else:choices.append_array([["Прервать заброс",abort_cast],["Статистика",show_stats]])
	for pair in choices:
		var b:=button(pair[0],pair[1],0,51)
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		grid.add_child(b)
	var leave:=button("В главное меню",func():game.stop())
	leave.flat=true
	leave.add_theme_color_override("font_color",MUTED)
	stack.add_child(leave)

func session_fish() -> int:
	return game.sim.total-game.session_start_count

func abort_cast() -> void:
	game.sim.reset()
	game.gear.hide_fish()
	resume()

func preview(view:HBoxContainer) -> void:
	var box:=vbox(panel(view),8)
	box.custom_minimum_size.x=442
	var picture:=TextureRect.new()
	picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	picture.size_flags_vertical=Control.SIZE_EXPAND_FILL
	box.add_child(picture)
	var viewport:=SubViewport.new()
	viewport.size=Vector2i(884,800)
	viewport.own_world_3d=true
	viewport.msaa_3d=Viewport.MSAA_2X
	picture.add_child(viewport)
	picture.texture=viewport.get_texture()
	var cam:=Camera3D.new()
	viewport.add_child(cam)
	preview_camera=cam
	cam.current=true
	cam.near=.005
	cam.fov=33.
	var env:=Environment.new()
	cam.environment=env
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("40525c")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("d9e7fa")
	env.ambient_light_energy=.93
	for d in [Vector3(-1,1,-1),Vector3(1,.6,1),Vector3(-1,-.3,1)]:
		var light:=DirectionalLight3D.new()
		viewport.add_child(light)
		light.look_at(-d)
		light.light_energy=1.3 if d.y>0. else .52
	var gear:=preload("res://scripts/equipment.gd").new()
	viewport.add_child(gear)
	gear.setup(game.sim.rod,game.sim.reel,game.sim.lure)
	gear.origin=Vector3.ZERO
	gear.rod_pose(0.,0.,0.)
	gear.hands.visible=false
	gear.lure_node.visible=tab==2
	gear.rod_root.visible=tab!=2
	gear.handle.rotation.x=PI+.61
	gear.rotor.rotation.z=1.22
	gear.lure_node.rotation.x=.24
	preview_center=[Vector3(0,-.045,-.238),gear.reel_root.position+Vector3(-.011,-.061,-.008),Vector3.ZERO][tab]
	preview_scale=[.70,.316,.154][tab]
	orbit=[-.1,-.48,-.37][tab]
	zoom=1.
	update_view()
	picture.gui_input.connect(rotate_view)
	var row:=hbox(box,8)
	row.add_child(button("−",func():zoom=minf(zoom+.18,1.55);update_view(),54,51))
	var tip:=label("Вращай пальцем",17,MUTED)
	tip.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	tip.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	row.add_child(tip)
	row.add_child(button("+",func():zoom=maxf(zoom-.18,.46);update_view(),54,51))

func rotate_view(e:InputEvent) -> void:
	if e is InputEventScreenDrag or (e is InputEventMouseMotion and e.button_mask&MOUSE_BUTTON_MASK_LEFT):
		if e.device!=InputEvent.DEVICE_ID_EMULATION:
			orbit+=e.relative.x*.012
			update_view()

func update_view() -> void:
	preview_camera.position=preview_center+Vector3(-cos(orbit),.13,sin(orbit))*preview_scale*zoom
	preview_camera.look_at(preview_center)

func show_gear() -> void:
	if game.sim.state!=game.sim.State.READY:return
	var s=game.sim
	var v:=screen("gear","Мои снасти")
	var tabs:=hbox(v)
	for i in range(3):
		var b:=button(["Спиннинги","Катушки","Приманки"][i],func():tab=i;scroll_pos=0;show_gear(),0,56,tab==i)
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		tabs.add_child(b)
	var good:bool=C.LURES[s.lure].mass<=C.RODS[s.rod].test and C.LURES[s.lure].mass>=C.RODS[s.rod].low
	v.add_child(label("%s    /    %s    /    %s    ·    %s"%[C.RODS[s.rod].name,C.REELS[s.reel].name,C.LURES[s.lure].name,"до %.0f м"%s.limit() if good else "Вне теста"],18,GOLD if good else Color("ff7759")))
	var scroll:=ScrollContainer.new()
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	var body:=hbox(v,16)
	body.size_flags_vertical=Control.SIZE_EXPAND_FILL
	preview(body)
	scroll.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	body.add_child(scroll)
	scroll.set_deferred("scroll_vertical",scroll_pos)
	scroll.get_v_scroll_bar().value_changed.connect(func(y):scroll_pos=int(y))
	var list:=vbox(scroll,8)
	list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var items:Array=[C.RODS,C.REELS,C.LURES][tab]
	for i in range(items.size()):
		var d:Dictionary=items[i]
		var card:=panel(list)
		var h:=hbox(card,14)
		var column:=vbox(h,2)
		column.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		var title:String=d.name
		var hint:=""
		match tab:
			0:
				title=d.get("brand","Major Craft")+" "+title
				hint="%.2f м    /    %.1f–%.1f г    /    %s"%[d.length,d.low,d.test,d.action]
			1:
				title="Shimano "+title
				hint="%.1f : 1    /    %.0f см за оборот    /    %d г"%[d.ratio,d.pick*100,d.mass]
			2:
				hint="%.1f г    /    %s"%[d.mass,d.hint]
				if d.mass>C.RODS[s.rod].test or d.mass<C.RODS[s.rod].low:hint+="  ·  Вне теста"
		column.add_child(label(title,18))
		column.add_child(label(hint,17,MUTED))
		var chosen:bool=i==[s.rod,s.reel,s.lure][tab]
		var use:=button("Установлено" if chosen else "Выбрать",func():equip(i),148,57,chosen)
		h.add_child(use)

func equip(i:int) -> void:
	game.sim.set(["rod","reel","lure"][tab],i)
	game.selected=false
	if game.session:game.gear.rebuild(game.sim.rod,game.sim.reel,game.sim.lure)
	game.sim.save()
	show_gear()

func show_settings() -> void:
	var v:=screen("settings","Настройки")
	v.add_child(label("Оборотов ручки за круг пальцем",21,GOLD))
	var row:=hbox(v)
	for value in [1.,2.5,4.]:
		row.add_child(button("× %.1f"%value,func():game.sim.gain=value;game.sim.save();show_settings(),165,52,game.sim.gain==value))
	v.add_child(label("Качество графики",21,GOLD))
	var graphics:=hbox(v)
	for i in range(3):
		graphics.add_child(button(["Экономное","Высокое","Ультра"][i],func():set_graphics(i),165,52,game.quality==i))
	graphics.add_child(button("%d FPS"%Engine.max_fps,func():Engine.max_fps=30 if Engine.max_fps==60 else 60;show_settings(),135,52))
	graphics.add_child(button("Звук  "+("вкл." if game.audio.sound_enabled else "выкл."),func():game.audio.toggle();show_settings(),151,52))
	v.add_child(label("Погода и освещение",21,GOLD))
	var sky:=hbox(v)
	for i in range(3):
		sky.add_child(button(["Ясно","Облачно","Туман"][i],func():set_sky(i),165,52,game.sim.weather==i))
	var light:=hbox(v)
	for t in [-1.,7.,13.,18.5]:
		light.add_child(button("По месту" if t<0 else "%02d:%02d"%[int(t),int(fmod(t,1.)*60)],func():game.hour=t;set_sky(game.sim.weather),165,52,game.hour==t))
	v.add_child(label("Проведи по воде для обзора. Коснись для прицеливания. Крути катушку по окружности.\nДважды нажми на метку для заброса. При ударе жми «Подсечь» или резко смахни вверх.",18,MUTED))

func set_graphics(i:int) -> void:
	game.quality=i
	if game.session:game.world.set_quality(i)
	show_settings()
func set_sky(i:int) -> void:
	game.sim.hour=game.hour
	game.sim.weather=i
	if game.session:
		game.world.update_time(C.HOURS[game.sim.location] if game.hour<0 else game.hour)
		game.world.update_weather(i)
	show_settings()

func show_journal() -> void:
	var v:=screen("journal","Дневник уловов")
	v.add_child(label("Уловов   %d     /     Рекорд   %.2f кг"%[game.sim.total,game.sim.best],22,GOLD))
	var scroll:=ScrollContainer.new()
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	v.add_child(scroll)
	var list:=vbox(scroll)
	list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	if game.sim.journal.is_empty():list.add_child(label("Здесь появятся пойманные рыбы и удачные приманки.",20,MUTED))
	for entry in game.sim.journal:
		var row:=panel(list)
		row.add_child(label("%s   ·   %.2f кг      /      %s      /      %s      /      %.1f м"%[C.FISH[int(entry.fish)].name,entry.kg,C.LOCATIONS[int(entry.lake)].name,C.LURES[int(entry.lure)].name,entry.cast],19))

func show_catch() -> void:
	var s=game.sim
	var m:=modal_start("catch",.035)
	var card:=PanelContainer.new()
	place(card,m,Vector2(1,.5),Vector2(-393,-184),Vector2(357,368))
	var v:=vbox(card,12)
	v.alignment=BoxContainer.ALIGNMENT_CENTER
	v.add_child(label(C.FISH[s.fish_id].name,38))
	v.add_child(label(C.FISH[s.fish_id].latin,18,MUTED))
	v.add_child(label("%.2f кг"%s.fish_weight,44,GOLD))
	v.add_child(label(C.LURES[s.lure].name+"   /   %.1f м"%s.last_cast,18))
	v.add_child(amber(button("Отпустить",func():game.release(),0,62)))

func enter(id:int,peg:int) -> void:
	if game.session and game.sim.location==id:
		game.relocate(peg)
		resume()
	else:game.start_session(id,peg)

func show_stats() -> void:
	var s=game.sim
	var v:=screen("stats","Текущая рыбалка")
	v.add_child(label(C.LOCATIONS[s.location].name,28,GOLD))
	for pair in [["Забросы",s.casts],["Поклёвки",s.bites],["Пропущенные удары",s.missed],["Поймано",session_fish()]]:
		v.add_child(label("%s     %d"%pair,22))
	v.add_child(button("Вернуться к паузе",show_pause))

# Mouse emulation maps a single finger. Keep the second thumb independent from the dial.
func over(control:Control,pos:Vector2) -> bool:
	return control.is_visible_in_tree() and Rect2(Vector2.ZERO,control.size).has_point(control.get_global_transform_with_canvas().affine_inverse()*pos)

func slide_drag(pos:Vector2) -> void:
	var local:Vector2=drag.get_global_transform_with_canvas().affine_inverse()*pos
	drag.value=lerpf(drag.min_value,drag.max_value,clampf((local.x-8.)/maxf(drag.size.x-16.,1.),0.,1.))

func _input(e:InputEvent) -> void:
	if not (e is InputEventScreenTouch or e is InputEventScreenDrag):return
	if not is_instance_valid(hud) or not hud.visible:return
	if e.index==hud_pointer:
		if e is InputEventScreenDrag and sliding:slide_drag(e.position)
		if e is InputEventScreenTouch and not e.pressed:
			hud_pointer=-1
			if sliding:game.sim.save()
		get_viewport().set_input_as_handled()
		return
	if hud_pointer!=-1 or not (e is InputEventScreenTouch and e.pressed):return
	sliding=over(drag,e.position)
	if sliding:slide_drag(e.position)
	elif over(strike,e.position):game.sim.hook()
	elif over(less,e.position):less.pressed.emit()
	elif over(more,e.position):more.pressed.emit()
	else:return
	hud_pointer=e.index
	get_viewport().set_input_as_handled()
