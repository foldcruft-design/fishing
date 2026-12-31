extends CanvasLayer
const C = preload("res://scripts/catalog.gd")
const Geo=preload("res://scripts/geography.gd")
const LIGHT := Color("f6f9f2")
const MUTED := Color(0.67,0.77,0.72)
const GOLD := Color("d4f590")
const GREEN := Color("87e4c4")
var game:Node
var theme_ui:Theme
var root:Control
var hud:Control
var modal:Control
var stick:Control
var rod_pad:Control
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
var profile:Control
var repeat_button:Button
var readout:Control
var line_info:Label
var tension:ProgressBar
var energy:ProgressBar
var current_modal:=""
var tab:=0
var check_info:Label
var peg_picker:Button
var lens:Button
var loaded_id:=-1
var heavy_first:=false
const ATLAS=preload("res://assets/locations.jpg")

func style(bg: Color,border := Color(0.48,0.61,0.53,0.30),radius := 16) -> StyleBoxFlat:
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
	theme_ui.set_stylebox("normal","Button",style(Color("112e30eb"),Color("c5eeed32")))
	theme_ui.set_stylebox("hover","Button",style(Color("234945"),Color("c7eec59e")))
	theme_ui.set_stylebox("pressed","Button",style(Color("31635b"),GOLD))
	theme_ui.set_stylebox("disabled","Button",style(Color(0.10,0.15,0.14,0.43),Color(0.30,0.38,0.33,0.25)))
	theme_ui.set_stylebox("focus","Button",style(Color(0,0,0,0),GOLD))
	theme_ui.set_stylebox("panel","PanelContainer",style(Color("082123dd"),Color("b1cdc427"),19))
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
	n.add_theme_constant_override("h_separation",11)
	n.add_theme_constant_override("icon_max_width",23)
	var icons:={"Назад":5,"Мои снасти":1,"Снасти":1,"Меню":6,"Карта":0,"Дневник":2,"Настройки":3,"Сменить водоём":0,"Статистика":8,"Другой водоём":0,"Продолжить рыбалку":10}
	if icons.has(value):n.icon=icon(icons[value])
	if primary:accent(n)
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
	n.custom_minimum_size=Vector2(220,10)
	var track:=style(Color("254846"),Color.TRANSPARENT,5)
	track.set_content_margin_all(0)
	var progress:=track.duplicate() as StyleBoxFlat
	progress.bg_color=color
	n.add_theme_stylebox_override("background",track)
	n.add_theme_stylebox_override("fill",progress)
	parent.add_child(n)
	return n

func accent(n:Button) -> Button:
	var base:=style(GOLD,Color.TRANSPARENT,16)
	base.shadow_color=Color(0,0,0,.13)
	base.shadow_size=5
	base.shadow_offset=Vector2(0,3)
	n.add_theme_stylebox_override("normal",base)
	n.add_theme_stylebox_override("hover",style(Color("e6ffb5"),Color.TRANSPARENT,16))
	n.add_theme_stylebox_override("pressed",style(Color("accd73"),Color.TRANSPARENT,16))
	for key in ["font_color","font_hover_color","font_pressed_color","icon_normal_color","icon_hover_color","icon_pressed_color"]:n.add_theme_color_override(key,Color("102c29"))
	return n

func amber(n:Button) -> Button:
	accent(n)
	n.add_theme_font_size_override("font_size",23)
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
	zone=heavy("",20,LIGHT)
	col.add_child(zone)
	status=label("",16,GOLD)
	col.add_child(status)
	profile=preload("res://scripts/profile.gd").new()
	place(profile,hud,Vector2.ZERO,Vector2(24,112),Vector2(291,92))
	profile.mouse_filter=Control.MOUSE_FILTER_IGNORE
	repeat_button=button("Прошлая точка",func():game.retarget())
	place(repeat_button,hud,Vector2.ONE,Vector2(-223,-159),Vector2(193,56))
	gear_button=button("Снасти",show_gear)
	place(gear_button,hud,Vector2(1,0),Vector2(-293,22),Vector2(136,56))
	place(button("Меню",show_pause),hud,Vector2(1,0),Vector2(-146,22),Vector2(122,56))
	stick=preload("res://scripts/stick.gd").new()
	place(stick,hud,Vector2(0,1),Vector2(30,-214),Vector2(180,180))
	rod_pad=preload("res://scripts/stick.gd").new()
	rod_pad.rod_mode=true
	place(rod_pad,hud,Vector2.ONE,Vector2(-218,-433),Vector2(180,180))
	rod_pad.lift.connect(func():game.sim.twitch())
	dial=preload("res://scripts/dial.gd").new()
	place(dial,hud,Vector2(0,1),Vector2(20,-264),Vector2(244,244))
	dial.turned.connect(func(d):game.sim.wind(d))
	marker=preload("res://scripts/marker.gd").new()
	hud.add_child(marker)
	marker.mouse_filter=Control.MOUSE_FILTER_IGNORE
	lens=button("2×",game.toggle_lens,66,54)
	place(lens,hud,Vector2(1,0),Vector2(-102,105),Vector2(74,54))
	peg_picker=button("Карта",show_pegs)
	place(peg_picker,hud,Vector2.ONE,Vector2(-181,-92),Vector2(151,59))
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
	line_info=label("",16)
	v.add_child(line_info)
	tension=bar(v,GOLD)
	tension.step=.001
	energy=bar(v,Color("62d3be"))
	energy.step=.001
	clutch=label("",16)
	v.add_child(clutch)
	var row:=hbox(v,9)
	drag=HSlider.new()
	var track:=style(Color("335954"),Color.TRANSPARENT,5)
	track.set_content_margin_all(4)
	drag.add_theme_stylebox_override("slider",track)
	var part:=track.duplicate() as StyleBoxFlat
	part.bg_color=GOLD
	drag.add_theme_stylebox_override("grabber_area",part)
	drag.add_theme_stylebox_override("grabber_area_highlight",part)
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
	marker.visible=game.selected and s.state==s.State.READY
	if not marker.visible:return
	var p:Vector3=game.aim
	var cam:Camera3D=game.world.camera
	if cam.is_position_behind(p):
		marker.visible=false
		return
	marker.position=hud.get_global_transform_with_canvas().affine_inverse()*cam.unproject_position(p)
	marker.aiming=game.selected
	marker.armed=marker.aiming and game.clock-game.marker_tap<=.42
	marker.caption=("Ещё раз" if marker.armed else "2×   ·   %.1f м"%p.distance_to(game.edge()))
	marker.queue_redraw()

func sync() -> void:
	var s=game.sim
	var ready:bool=s.state==s.State.READY
	zone.text=C.LOCATIONS[s.location].name
	var peg:=Geo.nearest(game.world.foot.x)
	status.text=C.PEGS[s.location][peg]+"   ·   "+str(roundi(Geo.LIMIT+game.world.foot.x))+" м   /   360 м"
	if s.location==Geo.UZ:
		var part:String=C.PEGS[s.location][peg]
		if absf(game.world.foot.x)>195.:part="Дальний плёс" if game.world.foot.x>0 else "За излучиной"
		if game.world.far_bank:part="Дальний берег"
		if game.world.foot.y>45.:part="Улица"
		if game.world.crossing:part="На мосту"
		status.text=part+"   ·   "+str(roundi(Geo.WINTER_LIMIT+game.world.foot.x))+" / 960 м"
	if game.world.on_deck():status.text="На пирсе    ·    "+C.PEGS[s.location][peg]
	if game.motion.length()>4.2:status.text="Бег   ·   "+status.text
	if s.active():status.text=["","","","Проводка","Удар!","Вываживание"][s.state]+"   ·   "+C.REELS[s.reel].size
	if s.state==s.State.FIGHT:status.text="Борьба  %02d:%02d    ·    Изгиб  %d°"%[int(s.elapsed/60.),int(s.elapsed)%60,roundi(rad_to_deg(game.gear.arc))]
	repeat_button.visible=ready and not game.selected and game.can_retarget()
	profile.visible=game.selected or s.state in [s.State.RETRIEVE,s.State.FIGHT]
	if profile.visible:
		profile.refresh(s,game.edge() if game.selected else s.anchor,game.aim if game.selected else s.mark,game.selected,C.LURES[s.lure].speed)
	stick.visible=ready
	rod_pad.visible=s.state in [s.State.RETRIEVE,s.State.FIGHT]
	if not rod_pad.visible and (rod_pad.finger!=-1 or not rod_pad.axis.is_zero_approx()):rod_pad.clear()
	gear_button.visible=ready
	peg_picker.visible=ready
	lens.visible=ready and s.location==Geo.UZ
	lens.text="1×" if game.close_view else "2×"
	strike.visible=s.state==s.State.BITE
	window.visible=strike.visible
	if strike.visible:window.value=1.-s.elapsed/s.strike_time
	clutch.text="Фрикцион  %d %%"%roundi(s.drag*100.)
	clutch.modulate=LIGHT
	if s.state==s.State.FIGHT:
		if s.spool_empty:
			clutch.text="Запас исчерпан! Затяни фрикцион"
			clutch.modulate=Color("ff856f")
		elif s.payout>.04:
			clutch.text+="    ·    Отдача  %.1f м/с"%s.payout
			clutch.modulate=Color("f7c885")
		elif s.tension>.88:
			clutch.text+="    ·    Ослабь!"
			clutch.modulate=Color("ff856f")
		elif s.pump>0. and s.burst<.3:
			clutch.text+="    ·    Подмотай!"
			clutch.modulate=GREEN
		elif s.slack>1.5:
			clutch.text+="    ·    Слабина!"
			clutch.modulate=GOLD
	toast.visible=game.clock<game.toast_until
	dial.visible=s.active()
	if not dial.visible and dial.finger!=-1:dial.clear()
	dial.speed=s.speed
	dial.tension=s.tension
	dial.queue_redraw()
	readout.visible=s.active()
	line_info.text="Леска  %.1f м    /    Глубина  %.1f м\n%s"%[s.paid,s.depth,"Натяжение   /   Силы рыбы" if s.state==s.State.FIGHT else ("На дне" if s.bottom-s.depth<.05 else "Натяжение")]
	if s.state==s.State.FIGHT:
		line_info.text="До рыбы   %.1f м      Отдано   %.1f м\nНатяжение   %d %%     Силы   %d %%"%[s.distance,s.slipped,roundi(s.tension*100.),roundi(s.fatigue*100.)]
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
	rod_pad.clear()
	dial.clear()
	game.sim.pending=0.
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

func icon(index:int) -> AtlasTexture:
	var at:=AtlasTexture.new()
	at.atlas=preload("res://assets/nav.svg")
	at.region=Rect2(index*32,0,32,32)
	return at

func symbol(parent:Control,index:int,at:Vector2,extent:float,color:Color) -> void:
	var tx:=TextureRect.new()
	tx.texture=icon(index)
	tx.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	tx.modulate=color
	tx.mouse_filter=Control.MOUSE_FILTER_IGNORE
	place(tx,parent,Vector2.ZERO,at,Vector2.ONE*extent)

func fade(parent:Control,left:Color,right:Color,vertical:=false) -> void:
	var tint:=TextureRect.new()
	var grad:=GradientTexture2D.new()
	grad.gradient=Gradient.new()
	grad.gradient.colors=PackedColorArray([left,right])
	grad.fill_to=Vector2(0,.94) if vertical else Vector2(.76,0)
	tint.texture=grad
	tint.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	tint.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(tint)
	fill(tint)

func heavy(value:String,size:int,color:Color,slant:=false) -> Label:
	var n:=label(value,size,color)
	var font:=FontVariation.new()
	font.base_font=ThemeDB.fallback_font
	font.variation_embolden=.87
	if slant:font.variation_transform=Transform2D(Vector2(1.,.15),Vector2.DOWN,Vector2.ZERO)
	n.add_theme_font_override("font",font)
	return n

func home_tile(m:Control,idx:int,text:String,cb:Callable,x:float) -> void:
	var tile:=button("",cb)
	place(tile,m,Vector2(0,1),Vector2(x,-146),Vector2(172,100))
	symbol(tile,idx,Vector2(19,15),29,GOLD)
	place(label(text,19),tile,Vector2.ZERO,Vector2(20,54),Vector2(150,33))

func show_home() -> void:
	var m:=modal_start("home",1.)
	var image:=TextureRect.new()
	image.texture=preload("res://assets/cover.jpg")
	image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	m.add_child(image)
	fill(image)
	fade(m,Color("051718fc"),Color("08181200"))
	fade(m,Color("08171900"),Color("051717a0"),true)
	symbol(m,11,Vector2(62,41),36,GOLD)
	place(label("Б Е Л А Р У С Ь    /    С П И Н Н И Н Г",15,LIGHT),m,Vector2.ZERO,Vector2(112,42),Vector2(380,32))
	var stats:=button("Уловы   %d      ·      Рекорд   %.2f кг"%[game.sim.total,game.sim.best],show_trophies)
	stats.icon=icon(8)
	place(stats,m,Vector2(1,0),Vector2(-448,37),Vector2(386,54))
	place(heavy("BELARUS",76,LIGHT,true),m,Vector2(0,.5),Vector2(57,-233),Vector2(550,96))
	place(heavy("SPIN",124,GOLD,true),m,Vector2(0,.5),Vector2(53,-163),Vector2(500,152))
	var play:=amber(button("Выбрать водоём",show_locations))
	play.icon=icon(4)
	play.icon_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	play.alignment=HORIZONTAL_ALIGNMENT_LEFT
	place(play,m,Vector2(0,.5),Vector2(64,29),Vector2(388,78))
	home_tile(m,1,"Снасти",show_gear,64.)
	home_tile(m,2,"Дневник",show_journal,248.)
	home_tile(m,3,"Настройки",show_settings,432.)
	home_tile(m,8,"Задания",show_quests,616.)
	place(heavy("%d / %d"%[game.sim.medals.size(),C.QUESTS.size()],16,GOLD),m,Vector2(0,1),Vector2(704,-128),Vector2(81,24))
	var id:int=game.sim.last_lake
	var peg:int=game.sim.last_peg
	var recent:=button("",func():enter(id,peg))
	place(recent,m,Vector2.ONE,Vector2(-471,-146),Vector2(415,100))
	symbol(recent,7,Vector2(19,31),33,GOLD)
	place(label("БЫСТРЫЙ СТАРТ     /     "+Geo.NAMES[id][peg].to_upper(),13,MUTED),recent,Vector2.ZERO,Vector2(68,18),Vector2(330,25))
	place(heavy(C.LOCATIONS[id].name,20,LIGHT),recent,Vector2.ZERO,Vector2(68,45),Vector2(330,35))

func back() -> void:
	if current_modal=="catch":game.release()
	elif current_modal=="" and game.session:show_pause()
	elif current_modal=="peg" and not game.session:show_locations()
	elif game.session:resume()
	else:show_home()

func screen(kind:String,title:String) -> VBoxContainer:
	var m:=modal_start(kind,.92)
	fade(m,Color("13373be0"),Color("071818e8"),true)
	var wrap:=rect(m,Vector4(0,0,1,1),Vector4(48,30,-48,-32))
	var v:=vbox(wrap,15)
	fill(v)
	var row:=hbox(v)
	var heading:=heavy(title,33,LIGHT)
	heading.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	row.add_child(heading)
	row.add_child(button("Назад",back,123,52))
	return v

var river_photo:Texture2D
func photo(i:int) -> Texture2D:
	if i==Geo.UZ:
		if not river_photo:river_photo=preload("res://scripts/material_pack.gd").texture("uzdyanka",1152)
		if river_photo:return river_photo
		return preload("res://assets/materials/sky.jpg")
	var at:=AtlasTexture.new()
	at.atlas=ATLAS if i<6 else preload("res://assets/extra.jpg")
	var w:=at.atlas.get_width()/3.
	var h:=at.atlas.get_height()/(2. if i<6 else 1.)
	at.region=Rect2(i%3*w+3,(floori(i/3.)*h if i<6 else 0.)+3,w-6,h-6)
	return at

func river_tile(v:VBoxContainer,task:bool) -> void:
	var action_callback:=start_quest.bind(Geo.UZ) if task else choose_peg.bind(Geo.UZ)
	var b:=button("",action_callback,0.,88.)
	v.add_child(b)
	var cover:=TextureRect.new()
	cover.mouse_filter=Control.MOUSE_FILTER_IGNORE
	cover.texture=photo(Geo.UZ)
	cover.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	cover.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	place(cover,b,Vector2.ZERO,Vector2(12,9),Vector2(168,70))
	var q:Array=C.QUESTS[Geo.UZ]
	var title:String="Уздянка  ·  "+q[1] if task else "Уздянка"
	var sub:String=q[2]+"    /    "+C.RODS[q[3]].name if task else "Зимняя оттепель   /   960 м   ·   оба берега"
	place(heavy(title,22,LIGHT),b,Vector2.ZERO,Vector2(202,11),Vector2(570,34))
	place(label(sub,16,MUTED),b,Vector2.ZERO,Vector2(202,47),Vector2(580,27))
	var action:=heavy("К заданию   →" if task else "Выбрать берег   →",18,GOLD)
	if Geo.UZ in game.sim.medals:action.text="✓  Медаль получена"
	place(action,b,Vector2(1,.5),Vector2(-216,-16),Vector2(210,34))

func show_quests() -> void:
	var v:=screen("quests","Задания     /     %d из %d"%[game.sim.medals.size(),C.QUESTS.size()])
	river_tile(v,true)
	var grid:=GridContainer.new()
	grid.columns=3
	grid.size_flags_vertical=Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation",15)
	grid.add_theme_constant_override("v_separation",15)
	v.add_child(grid)
	for i in range(C.QUESTS.size()):
		if i==Geo.UZ:continue
		var task:Array=C.QUESTS[i]
		var done:bool=i in game.sim.medals
		var b:=button("",func():start_quest(i))
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		b.size_flags_vertical=Control.SIZE_EXPAND_FILL
		grid.add_child(b)
		var art:=TextureRect.new()
		art.texture=photo(i)
		art.mouse_filter=Control.MOUSE_FILTER_IGNORE
		art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
		place(art,b,Vector2.ZERO,Vector2(17,17),Vector2(54,48))
		place(label(C.LOCATIONS[i].name,15,MUTED),b,Vector2.ZERO,Vector2(84,13),Vector2(266,24))
		place(heavy(task[1],19,GOLD if done else LIGHT),b,Vector2.ZERO,Vector2(84,37),Vector2(248,29))
		place(label(task[2],17,LIGHT),b,Vector2.ZERO,Vector2(18,76),Vector2(340,24))
		place(label("Медаль получена" if done else C.RODS[task[3]].name,15,GREEN),b,Vector2(0,1),Vector2(18,-45),Vector2(315,28))
		symbol(b,8 if done else 4,Vector2(333,32),25,GOLD)

func start_quest(id:int) -> void:
	if game.sim.state!=game.sim.State.READY:return
	game.sim.kit(id)
	if game.session and game.sim.location==id:game.gear.rebuild(game.sim.rod,game.sim.reel,game.sim.lure)
	await enter(id,1)
	if game.session and game.sim.location==id:game.tell(C.QUESTS[id][2])

func show_locations() -> void:
	var v:=screen("locations","Выбери водоём")
	river_tile(v,false)
	var grid:=GridContainer.new()
	grid.columns=3
	grid.size_flags_vertical=Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation",18)
	grid.add_theme_constant_override("v_separation",18)
	v.add_child(grid)
	for i in range(C.LOCATIONS.size()):
		if i==Geo.UZ:continue
		var d:Dictionary=C.LOCATIONS[i]
		var card:=button("",func():choose_peg(i))
		card.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		card.size_flags_vertical=Control.SIZE_EXPAND_FILL
		grid.add_child(card)
		var art:=TextureRect.new()
		art.texture=photo(i)
		art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
		var mask:=rect(card,Vector4(0,0,1,1),Vector4(3,3,-3,-3))
		mask.add_theme_stylebox_override("panel",style(Color.WHITE))
		var clip:=Panel.new()
		clip.add_theme_stylebox_override("panel",style(Color.WHITE,Color.TRANSPARENT,16))
		clip.clip_children=CanvasItem.CLIP_CHILDREN_ONLY
		clip.mouse_filter=Control.MOUSE_FILTER_IGNORE
		mask.add_child(clip)
		fill(clip)
		clip.add_child(art)
		fill(art)
		art.mouse_filter=Control.MOUSE_FILTER_IGNORE
		fade(clip,Color("06191a00"),Color("031415fd"),true)
		var tag:=label(Geo.TAGS[i]+"  ·  7 точек",15,LIGHT)
		tag.add_theme_stylebox_override("normal",style(Color("0b2427cf"),Color("ffffff29"),18))
		place(tag,card,Vector2.ZERO,Vector2(16,14),Vector2(160,36))
		place(heavy(d.name,21,LIGHT),card,Vector2(0,1),Vector2(21,-79),Vector2(340,36))
		place(label(d.region,14,MUTED),card,Vector2(0,1),Vector2(21,-42),Vector2(340,24))
		if i in game.sim.medals:symbol(card,8,Vector2(327,18),27,GOLD)
		var arrow:=label("→",23,GOLD)
		place(arrow,card,Vector2.ONE,Vector2(-45,-78),Vector2(40,34))

func choose_peg(i:int) -> void:
	loaded_id=i
	var v:=screen("peg",C.LOCATIONS[i].name)
	var h:=hbox(v,26)
	h.size_flags_vertical=Control.SIZE_EXPAND_FILL
	var left:=vbox(h,14)
	left.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var pic:=TextureRect.new()
	pic.texture=photo(i)
	pic.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.size_flags_vertical=Control.SIZE_EXPAND_FILL
	left.add_child(pic)
	var desc:=label(Geo.HINT[i] if i!=Geo.UZ else "Нажми на схеме выше или ниже русла, чтобы перейти на любой берег. Крупную рыбу ищи у моста и камыша.",18)
	desc.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	left.add_child(desc)
	var chart:=preload("res://scripts/chart.gd").new()
	chart.region=i
	chart.active=game.session and game.sim.location==i
	if chart.active:chart.here=game.world.foot.x
	chart.custom_minimum_size.y=167
	chart.selected.connect(func(idx):enter(i,idx))
	if i==Geo.UZ:
		if chart.active:chart.here_z=game.world.foot.y
		chart.winter_move.connect(func(x,far):enter(i,Geo.nearest(x),false,false,x,far))
	left.add_child(chart)
	var names:=PackedStringArray()
	for id in C.LOCATIONS[i].species:
		if not names.has(C.FISH[id].name):names.append(C.FISH[id].name)
	left.add_child(label("  ·  ".join(names),16,MUTED))
	var c:=vbox(h,10)
	c.custom_minimum_size.x=406
	c.alignment=BoxContainer.ALIGNMENT_CENTER
	c.add_child(label("ТОЧКА СТАРТА",16,GOLD))
	for j in range(Geo.ORDER.size()):
		var k:int=Geo.ORDER[j]
		var current:bool=chart.active and k==Geo.nearest(chart.here)
		var dest:=button("  %02d      %s"%[j+1,Geo.NAMES[i][k]],func():enter(i,k),0,56,current or (not chart.active and k==1))
		dest.alignment=HORIZONTAL_ALIGNMENT_LEFT
		var dist:=label("Здесь" if current else "%d м"%int(Geo.PEG_X[k]+Geo.extent(i)),16,Color("113431") if current or (not chart.active and k==1) else MUTED)
		place(dist,dest,Vector2(1,.5),Vector2(-82,-14),Vector2(78,28))
		c.add_child(dest)
	var travel:=hbox(c,9)
	if i==Geo.UZ:
		travel.add_child(button("На мост",func():enter(i,0,false,false,Geo.BRIDGE_X,false,true),120,52))
		travel.add_child(button("Улица",func():enter(i,2,false,true),108,52))
	else:travel.add_child(button("На пирс",func():enter(i,Geo.nearest(chart.here) if chart.active else 1,true),163,52))
	var other:=button("Водоёмы",show_locations,0,52)
	other.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	travel.add_child(other)

func show_pegs() -> void:
	if game.sim.state==game.sim.State.READY:choose_peg(game.sim.location)

func show_pause() -> void:
	var m:=modal_start("pause",.38)
	var s=game.sim
	var card:=PanelContainer.new()
	place(card,m,Vector2(.5,.5),Vector2(-357,-232),Vector2(714,464))
	card.add_theme_stylebox_override("panel",style(Color("0a2223fa"),Color(.66,.79,.78,.28),20))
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
	if s.state==s.State.READY:
		stack.add_child(button("Задания   /   "+("Медаль получена" if s.location in s.medals else C.QUESTS[s.location][2]),show_quests,0,47))
	stack.add_child(button("Продолжить рыбалку",resume,0,60,true))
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
	gear.setup(game.sim.rod,game.sim.reel,game.sim.lure,false)
	gear.origin=Vector3.ZERO
	gear.rod_pose(0.,0.,0.)
	gear.lure_node.visible=tab==2
	gear.rod_root.visible=tab!=2
	gear.handle.rotation.x=PI+.61
	gear.rotor.rotation.z=1.22
	gear.lure_node.rotation.x=.24
	preview_center=[gear.reel_root.position+Vector3(0,-.043,.004),gear.reel_root.position+Vector3(-.011,-.061,-.008),Vector3.ZERO][tab]
	preview_scale=[.55 if gear.seat<.23 else .83,.316,.154][tab]
	orbit=[-.1,-.48,-.37][tab]
	zoom=1.
	update_view()
	picture.gui_input.connect(rotate_view)
	var row:=hbox(box,8)
	row.add_child(button("−",func():zoom=minf(zoom+.18,1.55);update_view(),54,51))
	var tip:=label(C.PROFILES[game.sim.rod][4] if tab==0 else "Вращай пальцем",16,LIGHT)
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
	if not is_instance_valid(preview_camera) or not preview_camera.is_inside_tree():return
	preview_camera.get_viewport().render_target_update_mode=SubViewport.UPDATE_ONCE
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
	var order:=range(items.size())
	if tab==0:order=[7,8,5,6,0,1,2,3,4]
	if tab==2:order.sort_custom(func(a,b):return s.fits(a) and not s.fits(b))
	for i in order:
		var d:Dictionary=items[i]
		var card:=panel(list)
		var h:=hbox(card,14)
		if tab==0:
			var stripe:=ColorRect.new()
			stripe.custom_minimum_size.x=5.
			stripe.color=Color(C.PROFILES[i][3])
			h.add_child(stripe)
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
				hint="%.2f г    /    %s"%[d.mass,d.hint]
				if d.mass>C.RODS[s.rod].test or d.mass<C.RODS[s.rod].low:hint+="  ·  Вне теста"
		column.add_child(label(title,18))
		column.add_child(label(hint,17,MUTED))
		var chosen:bool=i==[s.rod,s.reel,s.lure][tab]
		var use:=button("Установлено" if chosen else "Выбрать",func():equip(i),148,57,chosen)
		if tab==2 and not s.fits(i):
			use.disabled=true
			use.text="Вне теста"
			hint="%.2f г   /   Выбери другой спиннинг"%d.mass
			column.get_child(-1).text=hint
		h.add_child(use)

func equip(i:int) -> void:
	if tab==2 and not game.sim.fits(i):return
	game.sim.set(["rod","reel","lure"][tab],i)
	if tab==0 and not game.sim.fits(game.sim.lure):
		game.sim.lure=8 if i==7 else (12 if i==8 else 0)
	game.selected=false
	if game.session:game.gear.rebuild(game.sim.rod,game.sim.reel,game.sim.lure)
	game.sim.save()
	show_gear()

func show_settings() -> void:
	game.store_settings()
	var page:=screen("settings","Настройки")
	var columns:=hbox(page,22)
	columns.size_flags_vertical=Control.SIZE_EXPAND_FILL
	var v:=vbox(panel(columns),14)
	var help:=panel(columns)
	help.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var guide:=vbox(help,14)
	guide.alignment=BoxContainer.ALIGNMENT_CENTER
	guide.add_child(heavy("Управление",23,GOLD))
	for text in ["Правый круг управляет удилищем. Веди против рывка, в паузе тяни вверх. По пейзажу двигай камеру.", "Вытяни джойстик за круг для бега. Движение вбок у воды повторяет берег.", "Коснись воды. Дважды нажми на метку для заброса.", "Веди пальцем по кольцу. При ударе смахни вверх или нажми «Подсечь».","Шнур уходит? Подтяни фрикцион. При перегрузке ослабь и дай рыбе уйти в рывок."]:
		var hint:=label(text,17)
		hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		guide.add_child(hint)
	v.alignment=BoxContainer.ALIGNMENT_CENTER
	v.add_child(label("Оборотов ручки за круг пальцем",21,GOLD))
	var row:=hbox(v)
	for value in [1.,2.5,4.]:
		row.add_child(button("× %.1f"%value,func():game.sim.gain=value;game.sim.save();show_settings(),153,52,game.sim.gain==value))
	v.add_child(label("Качество графики",21,GOLD))
	var graphics:=hbox(v)
	for i in range(3):
		graphics.add_child(button(["Экономное","Высокое","Ультра"][i],func():set_graphics(i),153,52,game.quality==i))
	graphics.add_child(button("%d FPS"%Engine.max_fps,func():Engine.max_fps=30 if Engine.max_fps==60 else 60;show_settings(),111,52))
	graphics.add_child(button("Звук  "+("вкл." if game.audio.sound_enabled else "выкл."),func():game.audio.toggle();show_settings(),136,52))
	v.add_child(label("Погода и освещение",21,GOLD))
	var sky:=hbox(v)
	for i in range(3):
		sky.add_child(button(["Ясно","Облачно","Туман"][i],func():set_sky(i),153,52,game.sim.weather==i))
	var light:=hbox(v)
	for t in [-1.,7.,13.,18.5]:
		light.add_child(button("По месту" if t<0 else "%02d:%02d"%[int(t),int(fmod(t,1.)*60)],func():game.hour=t;set_sky(game.sim.weather),153,52,game.hour==t))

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

func show_trophies() -> void:
	var s=game.sim
	var page:=screen("trophies","Личные рекорды     /     %d из %d"%[s.trophies.size(),C.FISH.size()])
	var grid:=GridContainer.new()
	grid.columns=3
	grid.add_theme_constant_override("h_separation",15)
	grid.add_theme_constant_override("v_separation",15)
	grid.size_flags_vertical=Control.SIZE_EXPAND_FILL
	page.add_child(grid)
	for id in range(C.FISH.size()):
		var entry:Dictionary=s.trophies.get(str(id),{})
		var found:=not entry.is_empty()
		var card:=button("",func():visit_record(entry))
		card.disabled=not found or s.state!=s.State.READY
		card.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		card.size_flags_vertical=Control.SIZE_EXPAND_FILL
		grid.add_child(card)
		place(heavy(C.FISH[id].name,22,LIGHT),card,Vector2.ZERO,Vector2(18,9),Vector2(154,36))
		var weight:=label("%.2f кг"%entry.kg if found else "Не пойман",18,GOLD if found else MUTED)
		weight.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
		place(weight,card,Vector2(1,0),Vector2(-185,12),Vector2(165,32))
		var art:=TextureRect.new()
		art.texture=preload("res://assets/fish.jpg")
		art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		art.mouse_filter=Control.MOUSE_FILTER_IGNORE
		var shader:=ShaderMaterial.new()
		shader.shader=preload("res://shaders/collection.gdshader")
		shader.set_shader_parameter("tile",Vector2(id%2,floori(id*.5)))
		shader.set_shader_parameter("landed",found)
		art.material=shader
		place(art,card,Vector2(.5,.5),Vector2(-137,-90),Vector2(274,122))
		if found:
			place(label(C.LOCATIONS[int(entry.lake)].name+"   ·   "+C.LURES[int(entry.lure)].name,15,MUTED),card,Vector2(0,1),Vector2(18,-102),Vector2(354,28))
			place(label("%.1f с   /   Рывки  %d   /   Отдано %.1f м"%[entry.get("time",0.),entry.get("runs",0),entry.get("paid_out",0.)],15,LIGHT),card,Vector2(0,1),Vector2(18,-74),Vector2(345,27))
			if not card.disabled:place(label("К месту поимки    →",17,GREEN),card,Vector2(0,1),Vector2(18,-42),Vector2(328,27))
		else:
			var spots:=PackedStringArray()
			for lake in C.LOCATIONS:
				if id in lake.species:spots.append(lake.name)
				if spots.size()==2:break
			place(label("Где искать",15,GREEN),card,Vector2(0,1),Vector2(18,-78),Vector2(342,25))
			place(label("   ·   ".join(spots),15,MUTED),card,Vector2(0,1),Vector2(18,-49),Vector2(348,28))

func visit_record(entry:Dictionary) -> void:
	if entry.is_empty() or game.sim.state!=game.sim.State.READY:return
	var id:=int(entry.lake)
	game.sim.rod=int(entry.get("rod",game.sim.rod))
	game.sim.lure=int(entry.lure)
	if not game.sim.fits(game.sim.lure):game.sim.rod=7 if C.LURES[game.sim.lure].mass<.4 else 4
	if game.session and game.sim.location==id:game.gear.rebuild(game.sim.rod,game.sim.reel,game.sim.lure)
	await enter(id,int(entry.get("spot",1)),entry.get("pier",false))

func show_journal() -> void:
	var v:=screen("journal","Дневник уловов")
	var order:=hbox(v,14)
	var summary:=label("Уловов   %d     /     Рекорд   %.2f кг"%[game.sim.total,game.sim.best],22,GOLD)
	summary.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	order.add_child(summary)
	order.add_child(button("Трофеи",show_trophies,136,52))
	order.add_child(button("Сначала новые",func():heavy_first=false;show_journal(),194,52,not heavy_first))
	order.add_child(button("По весу",func():heavy_first=true;show_journal(),135,52,heavy_first))
	var scroll:=ScrollContainer.new()
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	v.add_child(scroll)
	var list:=vbox(scroll)
	list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	if game.sim.journal.is_empty():list.add_child(label("Здесь появятся пойманные рыбы и удачные приманки.",20,MUTED))
	var entries:Array=game.sim.journal.duplicate()
	if heavy_first:entries.sort_custom(func(a,b):return a.kg>b.kg)
	for entry in entries:
		var row:=hbox(panel(list),23)
		var art:=TextureRect.new()
		art.texture=photo(int(entry.lake))
		art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art.custom_minimum_size=Vector2(124,76)
		row.add_child(art)
		var fish:=vbox(row,5)
		fish.alignment=BoxContainer.ALIGNMENT_CENTER
		fish.custom_minimum_size.x=197
		fish.add_child(heavy("%s    %.2f кг"%[C.FISH[int(entry.fish)].name,entry.kg],20,LIGHT))
		fish.add_child(label(C.LURES[int(entry.lure)].name,16,MUTED))
		var spot:=vbox(row,5)
		spot.alignment=BoxContainer.ALIGNMENT_CENTER
		spot.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		spot.add_child(label(C.LOCATIONS[int(entry.lake)].name,19))
		var where:String=Geo.NAMES[int(entry.lake)][int(entry.spot)]+"   ·   " if entry.has("spot") else ""
		spot.add_child(label(where+"Заброс %.1f м"%entry.cast,16,MUTED))
		if entry.has("time"):
			row.add_child(label("Борьба   %.1f с     /     Отдано   %.1f м"%[entry.time,entry.paid_out],17,GOLD))

func show_catch() -> void:
	var s=game.sim
	var m:=modal_start("catch",.035)
	var card:=PanelContainer.new()
	place(card,m,Vector2(1,.5),Vector2(-405,-220),Vector2(369,440))
	var v:=vbox(card,12)
	v.alignment=BoxContainer.ALIGNMENT_CENTER
	v.add_child(label(C.FISH[s.fish_id].name,38))
	v.add_child(label(C.FISH[s.fish_id].latin,18,MUTED))
	v.add_child(label("%.2f кг"%s.fish_weight,44,GOLD))
	v.add_child(label(C.LURES[s.lure].name+"   /   %.1f м"%s.last_cast,18))
	v.add_child(label("Борьба   %.1f с   ·   Отдано   %.1f м"%[s.elapsed,s.slipped],16,MUTED))
	v.add_child(label("Рывки  %d    ·    Сдержано  %d"%[s.runs,s.counters],16,MUTED))
	if s.record:v.add_child(heavy("Личный рекорд",18,GREEN))
	if s.earned:v.add_child(heavy("Медаль   /   "+C.QUESTS[s.location][1],17,GOLD))
	v.add_child(amber(button("Отпустить",func():game.release(),0,62)))

func enter(id:int,peg:int,pier:=false,street:=false,x:=INF,far_side:=false,deck:=false) -> void:
	if not game.session or game.sim.location!=id:
		var wait:=modal_start("loading",1.)
		var art:=TextureRect.new()
		art.texture=photo(id)
		art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
		wait.add_child(art)
		fill(art)
		fade(wait,Color("04181544"),Color("051d20fa"),true)
		place(heavy(C.LOCATIONS[id].name,42,LIGHT),wait,Vector2(0,1),Vector2(61,-210),Vector2(880,67))
		place(label("Загрузка берега     /     "+Geo.NAMES[id][peg],21,GOLD),wait,Vector2(0,1),Vector2(64,-135),Vector2(800,47))
		await get_tree().process_frame
		await get_tree().process_frame
		if current_modal!="loading":return
	if game.session and game.sim.location==id:
		game.relocate(peg)
		resume()
	else:game.start_session(id,peg)
	if is_finite(x):game.winter_arrival(x,far_side,deck)
	if street:game.to_street()
	if pier:
		game.to_pier()
		game.tell("Ты на пирсе. Для выхода иди в сторону берега.")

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
		if e is InputEventScreenTouch and (not e.pressed or e.canceled):
			hud_pointer=-1
			if sliding:game.sim.save()
		get_viewport().set_input_as_handled()
		return
	if hud_pointer!=-1 or not (e is InputEventScreenTouch and e.pressed and not e.canceled):return
	sliding=over(drag,e.position)
	if sliding:slide_drag(e.position)
	elif over(strike,e.position):game.sim.hook()
	elif over(less,e.position):less.pressed.emit()
	elif over(more,e.position):more.pressed.emit()
	else:return
	hud_pointer=e.index
	get_viewport().set_input_as_handled()
