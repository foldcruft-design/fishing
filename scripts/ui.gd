extends CanvasLayer
const C = preload("res://scripts/catalog.gd")
const LIGHT := Color(0.94,0.96,0.91)
const MUTED := Color(0.67,0.77,0.72)
const GOLD := Color(0.92,0.76,0.44)
const GREEN := Color(0.27,0.51,0.38)
var game: Node
var theme_ui: Theme
var root: Control
var hud: Control
var modal: Control
var status: Label
var loc_label: Label
var time_label: Label
var credit_label: Label
var metrics: Label
var equipment_label: Label
var message: Label
var cast_button: Button
var hook_button: Button
var reel_button: Button
var net_button: Button
var cancel_button: Button
var clip_button: Button
var power_bar: ProgressBar
var tension_bar: ProgressBar
var stamina_bar: ProgressBar
var meter_label: Label
var drag_value: Label
var drag_slider: HSlider
var zoom_button: Button
var action_bar: HBoxContainer
var current_modal := ""
var selected_tab := "Удилища"
var shop_status := ""
var gear_box: VBoxContainer

func style(bg: Color,border := Color(0.48,0.61,0.53,0.30),radius := 12) -> StyleBoxFlat:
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
	theme_ui.set_stylebox("normal","Button",style(Color(0.10,0.18,0.16,0.92)))
	theme_ui.set_stylebox("hover","Button",style(Color(0.18,0.29,0.24,0.97),Color(0.60,0.77,0.65,0.65)))
	theme_ui.set_stylebox("pressed","Button",style(Color(0.25,0.40,0.30,1),Color(0.80,0.86,0.65)))
	theme_ui.set_stylebox("disabled","Button",style(Color(0.10,0.15,0.14,0.43),Color(0.30,0.38,0.33,0.25)))
	theme_ui.set_stylebox("focus","Button",style(Color(0,0,0,0),GOLD))
	theme_ui.set_stylebox("panel","PanelContainer",style(Color(0.038,0.062,0.058,0.84)))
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
		n.add_theme_stylebox_override("normal",style(Color(0.23,0.44,0.32),Color(0.53,0.72,0.51,0.75)))
		n.add_theme_stylebox_override("hover",style(Color(0.29,0.52,0.38),GOLD))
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

func build_hud() -> void:
	hud=rect(root,Vector4(0,0,1,1),Vector4.ZERO)
	var top_holder:=rect(hud,Vector4(0,0,1,0),Vector4(20,18,-20,92))
	var top:=hbox(top_holder,12)
	fill(top)
	var p:=panel(top)
	var title_column:=vbox(p,1)
	loc_label=label("",25)
	title_column.add_child(loc_label)
	time_label=label("",17,MUTED)
	title_column.add_child(time_label)
	var spacer:=Control.new()
	spacer.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	spacer.mouse_filter=Control.MOUSE_FILTER_IGNORE
	top.add_child(spacer)
	credit_label=label("",18,GOLD)
	var credit_panel:=panel(top)
	credit_panel.add_child(credit_label)
	top.add_child(button("Снасти",func(): show_gear(),108))
	top.add_child(button("Меню",func(): show_pause(),100))
	var statwrap:=rect(hud,Vector4(0,0,0,0),Vector4(20,104,300,270))
	var st:=panel(statwrap)
	fill(st)
	var sv:=vbox(st,6)
	status=label("",19,GOLD)
	sv.add_child(status)
	metrics=label("",18,LIGHT)
	sv.add_child(metrics)
	equipment_label=label("",15,MUTED)
	equipment_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	sv.add_child(equipment_label)
	var msgwrap:=rect(hud,Vector4(0.5,0,0.5,0),Vector4(-278,105,278,171))
	var mp:=panel(msgwrap)
	fill(mp)
	message=label("Зажми «Заброс» и отпусти.",20,LIGHT)
	message.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	message.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	mp.add_child(message)
	var aimwrap:=rect(hud,Vector4(0.5,0.5,0.5,0.5),Vector4(-12,-12,12,12))
	var cross:=label("+",25,Color(1,1,1,0.55))
	cross.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	aimwrap.add_child(cross)
	fill(cross)
	var bottom_left:=rect(hud,Vector4(0,1,0,1),Vector4(20,-216,315,-25))
	var bp:=panel(bottom_left)
	fill(bp)
	var bv:=vbox(bp,7)
	meter_label=label("Сила заброса",17,GOLD)
	bv.add_child(meter_label)
	power_bar=bar(bv,GOLD)
	tension_bar=bar(bv,Color(0.44,0.74,0.46))
	stamina_bar=bar(bv,Color(0.46,0.66,0.78))
	drag_value=label("Фрикцион 52%",17,MUTED)
	bv.add_child(drag_value)
	drag_slider=HSlider.new()
	drag_slider.min_value=0.15
	drag_slider.max_value=0.9
	drag_slider.step=0.01
	drag_slider.value=0.52
	drag_slider.custom_minimum_size=Vector2(220,35)
	drag_slider.value_changed.connect(func(value):game.sim.drag=value)
	bv.add_child(drag_slider)
	var pair:=hbox(bv,5)
	clip_button=button("Клипса",func(): game.toggle_clip(),100,43)
	pair.add_child(clip_button)
	zoom_button=button("Оптика",func():game.toggle_zoom(),100,43)
	pair.add_child(zoom_button)
	var actions:=rect(hud,Vector4(1,1,1,1),Vector4(-560,-172,-20,-24))
	var av:=vbox(actions,9)
	fill(av)
	var a1:=hbox(av,8)
	cast_button=button("ЗАБРОС",Callable(),176,62,true)
	cast_button.button_down.connect(func(): game.cast_down())
	cast_button.button_up.connect(func(): game.cast_up())
	a1.add_child(cast_button)
	hook_button=button("ПОДСЕЧКА",func(): game.strike(),170,62,true)
	a1.add_child(hook_button)
	net_button=button("ПОДСАК",func():game.land(),160,62)
	a1.add_child(net_button)
	var a2:=hbox(av)
	cancel_button=button("Вымотать",func():game.retrieve(),176,56)
	a2.add_child(cancel_button)
	reel_button=button("ПОДМАТЫВАТЬ",Callable(),340,56,true)
	reel_button.button_down.connect(func():game.reel_on(true))
	reel_button.button_up.connect(func():game.reel_on(false))
	a2.add_child(reel_button)
	hud.visible=false

func clear_modal() -> void:
	if is_instance_valid(modal):
		root.remove_child(modal)
		modal.queue_free()
	modal=null
	current_modal=""
func modal_start(kind:String,shade:=0.54) -> Control:
	clear_modal()
	current_modal=kind
	modal=Control.new()
	root.add_child(modal)
	fill(modal)
	modal.mouse_filter=Control.MOUSE_FILTER_STOP
	var dim:=ColorRect.new()
	dim.color=Color(0.023,0.049,0.042,shade)
	modal.add_child(dim)
	fill(dim)
	dim.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return modal

func show_home() -> void:
	hud.visible=false
	game.reel_on(false)
	var m:=modal_start("home",0.12)
	var side:=rect(m,Vector4(0,0,0,1),Vector4(36,28,440,-28))
	var p:=panel(side)
	fill(p)
	var v:=vbox(p,14)
	v.add_child(label("BELARUS",47,LIGHT))
	v.add_child(label("F E E D E R",35,GOLD))
	var desc:=label("3D-симулятор фидерной ловли\nБелорусские водоёмы",21,MUTED)
	v.add_child(desc)
	var space:=Control.new()
	space.size_flags_vertical=Control.SIZE_EXPAND_FILL
	v.add_child(space)
	v.add_child(button("НАЧАТЬ РЫБАЛКУ",func():show_locations(),0,64,true))
	v.add_child(button("Снасти и оборудование",func():show_gear(),0,54))
	v.add_child(button("Дневник уловов",func():show_journal(),0,54))
	v.add_child(button("Настройки",func():show_settings(),0,54))
	v.add_child(label("Уровень %d  ·  %d кредитов" % [1+game.sim.xp/150,game.sim.credits],18,GOLD))
	v.add_child(label("Версия 0.2.1  /  офлайн",16,MUTED))
	var caption_wrap:=rect(m,Vector4(1,1,1,1),Vector4(-530,-114,-30,-24))
	var cap_panel:=panel(caption_wrap)
	fill(cap_panel)
	var cv:=vbox(cap_panel,4)
	cv.add_child(label(C.LOCATIONS[game.sim.location].name,26))
	cv.add_child(label(C.LOCATIONS[game.sim.location].region,18,MUTED))

func titled_modal(kind:String,title:String) -> VBoxContainer:
	var m:=modal_start(kind,0.62)
	var r:=rect(m,Vector4(0,0,1,1),Vector4(60,28,-60,-28))
	var p:=panel(r)
	fill(p)
	var v:=vbox(p,10)
	var head:=hbox(v,10)
	var title_l:=label(title,28)
	title_l.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	head.add_child(title_l)
	head.add_child(button("Назад",func():back(),120,48))
	return v

func back() -> void:
	if current_modal=="catch":
		game.finish_catch()
		return
	if game.in_session:
		clear_modal()
		hud.visible=true
	else: show_home()

func show_locations() -> void:
	var v:=titled_modal("locations","Выбор водоёма")
	var caption:=label("Реальные названия и характер водоёмов · авторская геометрия берегов",17,MUTED)
	v.add_child(caption)
	var grid:=GridContainer.new()
	grid.columns=2
	grid.add_theme_constant_override("h_separation",12)
	grid.add_theme_constant_override("v_separation",12)
	grid.size_flags_vertical=Control.SIZE_EXPAND_FILL
	v.add_child(grid)
	for i in range(C.LOCATIONS.size()):
		var d:Dictionary=C.LOCATIONS[i]
		var card:=panel(grid)
		card.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		card.size_flags_vertical=Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel",style(Color(0.12,0.22,0.18,0.97)))
		var cv:=vbox(card,7)
		cv.add_child(label(d.name,24,GOLD))
		cv.add_child(label(d.region,16,MUTED))
		var desc:=label(d.description,19)
		desc.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		desc.custom_minimum_size=Vector2(0,67)
		cv.add_child(desc)
		cv.add_child(label(("Сильное течение" if d.current>0.5 else "Стоячая вода")+"  ·  "+str(d.depth)+" м (игровая глубина)",16,MUTED))
		cv.add_child(button("Ловить здесь",func():game.start_session(i),0,49,true))

func show_pause() -> void:
	game.reel_on(false)
	if game.sim.state==game.sim.State.CHARGING: game.retrieve()
	var v:=titled_modal("pause","Пауза")
	v.add_child(button("Продолжить",func():clear_modal(),0,62,true))
	v.add_child(button("Снасти",func():show_gear(),0,58))
	v.add_child(button("Дневник",func():show_journal(),0,58))
	v.add_child(button("Погода и настройки",func():show_settings(),0,58))
	v.add_child(button("Другой водоём",func():show_locations(),0,58))
	v.add_child(button("Завершить рыбалку",func():game.end_session(),0,58))

func show_gear() -> void:
	game.reel_on(false)
	if game.sim.state==game.sim.State.CHARGING: game.retrieve()
	var v:=titled_modal("gear","Снасти  ·  %d кредитов" % game.sim.credits)
	if game.sim.state!=game.sim.State.READY:
		v.add_child(label("Сначала вымотай оснастку перед заменой снастей.",18,GOLD))
		v.add_child(button("Вымотать оснастку",func(): game.reset_rig();show_gear(),0,58))
		return
	var tabs:=hbox(v,5)
	for name in ["Удилища","Катушки","Оснастка","Прикормка","Кресла"]:
		var b:=button(name,func():selected_tab=name;show_gear(),0,48,name==selected_tab)
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		tabs.add_child(b)
	var info:=label(shop_status,17,GOLD)
	v.add_child(info)
	var scroll:=ScrollContainer.new()
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	gear_box=vbox(scroll,6)
	gear_box.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	match selected_tab:
		"Удилища":
			for i in range(C.RODS.size()):
				var d:Dictionary=C.RODS[i]
				gear_row(d.name,"%0.2f м  /  до %d г  /  карбоновый бланк" % [d.length,d.test],game.sim.rod==i,d.cost,i in game.sim.unlocked_rods,func():choose("rod",i))
		"Катушки":
			for i in range(C.REELS.size()):
				var d:Dictionary=C.REELS[i]
				gear_row(d.name,"Скорость подмотки ×%.2f" % d.speed,game.sim.reel==i,d.cost,i in game.sim.unlocked_reels,func():choose("reel",i))
		"Кресла":
			for i in range(C.CHAIRS.size()):
				gear_row(C.CHAIRS[i],["Складная рама · боковой стол","Телескопические ноги · фидер-арм","Платформа · педана · обвесы"][i],game.sim.chair==i,C.CHAIR_COSTS[i],i in game.sim.unlocked_chairs,func():choose("chair",i))
		"Оснастка":
			option("Кормушка",C.FEEDERS.map(func(d):return str(d.name)),game.sim.feeder,func(i):choose("feeder",i))
			option("Монтаж",C.RIGS,game.sim.rig,func(i):choose("rig",i))
			option("Поводок",C.LEADERS.map(func(d):return "%.2f мм" % d),game.sim.leader,func(i):choose("leader",i))
			gear_box.add_child(label("Вес кормушки с кормом: %d г · тест удилища: %d г" % [C.FEEDERS[game.sim.feeder].mass+16,C.RODS[game.sim.rod].test],18,GOLD))
		"Прикормка":
			option("Насадка",C.BAITS,game.sim.bait,func(i):choose("bait",i))
			option("Прикормочная смесь",C.MIXES,game.sim.mix,func(i):choose("mix",i))
			gear_box.add_child(label("Повторные точные забросы концентрируют рыбу на кормовом пятне.",18,MUTED))

func gear_row(name:String,description:String,equipped:bool,cost:int,owned:bool,cb:Callable) -> void:
	var card:=panel(gear_box)
	var h:=hbox(card,10)
	var textcol:=vbox(h,2)
	textcol.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	textcol.add_child(label(name,22))
	textcol.add_child(label(description,17,MUTED))
	var b:=button("Выбрано" if equipped else ("Выбрать" if owned else "%d кр."%cost),cb,160,52,not equipped)
	b.disabled=equipped
	h.add_child(b)
func option(title:String,choices:Array,idx:int,cb:Callable) -> void:
	gear_box.add_child(label(title,20,GOLD))
	var flow:=HFlowContainer.new()
	flow.add_theme_constant_override("h_separation",7)
	flow.add_theme_constant_override("v_separation",7)
	gear_box.add_child(flow)
	for i in range(choices.size()):
		var b:=button(str(choices[i]),func():cb.call(i),130,49,i==idx)
		flow.add_child(b)
func choose(kind:String,id:int) -> void:
	shop_status=game.equip(kind,id)
	show_gear()

func show_journal() -> void:
	var v:=titled_modal("journal","Дневник уловов")
	v.add_child(label("Поймано: %d  ·  Общий вес: %.2f кг  ·  Рекорд: %.2f кг" % [game.sim.total_caught,game.sim.total_weight,game.sim.record],22,GOLD))
	var scroll:=ScrollContainer.new()
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	v.add_child(scroll)
	var list:=vbox(scroll,7)
	list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	if game.sim.journal.is_empty():
		list.add_child(label("Дневник пока пуст. Первый улов появится после рыбалки.",20,MUTED))
	for entry in game.sim.journal:
		if not entry is Dictionary: continue
		var id:=clampi(int(entry.get("species",0)),0,C.FISH.size()-1)
		var loc:=clampi(int(entry.get("location",0)),0,C.LOCATIONS.size()-1)
		var p:=panel(list)
		var h:=hbox(p)
		var l:=label("%s  ·  %s" % [C.FISH[id].name,C.LOCATIONS[loc].name],21)
		l.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		h.add_child(l)
		h.add_child(label("%.2f кг  /  +%d кр." % [float(entry.get("weight",0)),int(entry.get("reward",0))],20,GOLD))

func show_settings() -> void:
	var v:=titled_modal("settings","Настройки")
	v.add_child(label("Погода",23,GOLD))
	var h:=hbox(v,8)
	for i in range(3):
		h.add_child(button(["Ясно","Облачно","Туман"][i],func():game.set_weather(i);show_settings(),160,52,game.sim.weather==i))
	v.add_child(label("Время суток",23,GOLD))
	var hours:=HSlider.new()
	hours.min_value=6
	hours.max_value=20
	hours.step=0.25
	hours.value=game.world.clock
	hours.custom_minimum_size=Vector2(0,38)
	hours.value_changed.connect(func(x):game.world.update_time(x))
	v.add_child(hours)
	v.add_child(button("Звук: "+("включён" if game.audio.sound_enabled else "выключен"),func():game.audio.toggle();show_settings(),0,46))
	v.add_child(label("Качество графики",21,GOLD))
	var graphics:=hbox(v,8)
	for i in range(3):
		graphics.add_child(button(["Экономное","Высокое","Ультра"][i],func():game.set_quality(i);show_settings(),150,48,game.quality==i))
	v.add_child(button("Частота кадров: "+str(Engine.max_fps)+" FPS",func():Engine.max_fps=30 if Engine.max_fps==60 else 60;show_settings(),0,48))
	v.add_child(label("Управление: перетаскивай пейзаж для обзора. Зажми заброс или подмотку.",19,MUTED))
	v.add_child(label("Клавиатура: Space — заброс, E — подсечка, R — подмотка, F — подсак, Esc — меню.",17,MUTED))

func show_catch(id:int,weight:float,reward:int) -> void:
	hud.visible=false
	var m:=modal_start("catch",0.05)
	var r:=rect(m,Vector4(1,0,1,1),Vector4(-400,130,-28,-105))
	var p:=panel(r)
	fill(p)
	var v:=vbox(p,11)
	v.add_child(label("УЛОВ",20,GOLD))
	v.add_child(label(C.FISH[id].name,40))
	v.add_child(label(C.FISH[id].latin,18,MUTED))
	v.add_child(label("%.2f кг" % weight,42,GOLD))
	v.add_child(label("+%d кредитов  ·  опыт начислен" % reward,20))
	v.add_child(label("Результат сохранён в дневник",17,MUTED))
	var spacer:=Control.new()
	spacer.size_flags_vertical=Control.SIZE_EXPAND_FILL
	v.add_child(spacer)
	v.add_child(button("Отпустить и продолжить",func():game.finish_catch(),0,64,true))

func update_hud() -> void:
	if not is_instance_valid(status): return
	var s=game.sim
	var w=game.world
	loc_label.text=C.LOCATIONS[s.location].name
	time_label.text="%02d:%02d  ·  %s" % [int(w.clock),int(fmod(w.clock,1.0)*60),["Ясно","Облачно","Туман"][s.weather]]
	credit_label.text="%d кр.  /  ур. %d" % [s.credits,1+int(s.xp/150)]
	status.text=s.state_label()
	status.add_theme_color_override("font_color",Color(1,0.68,0.25) if s.state==s.State.BITE else GOLD)
	metrics.text="Дистанция  %.1f м\nГлубина  %.1f м\nКормовое пятно  %.1f" % [s.distance,s.depth,s.feed]
	equipment_label.text="%s\n%s  ·  %s" % [C.RODS[s.rod].name,C.FEEDERS[s.feeder].name,C.BAITS[s.bait]]
	meter_label.text="Натяжение / силы рыбы" if s.state==s.State.FIGHT else ("Сила заброса  %d%%" % int(s.power*100) if s.state==s.State.CHARGING else "Натяжение лески")
	power_bar.visible=s.state==s.State.CHARGING
	power_bar.value=s.power
	tension_bar.visible=s.state!=s.State.CHARGING
	tension_bar.value=clampf(s.tension,0,1)
	tension_bar.add_theme_stylebox_override("fill",style(Color(0.90,0.31,0.23) if s.tension>0.86 else Color(0.54,0.77,0.41),Color(0,0,0,0),5))
	stamina_bar.visible=s.state==s.State.FIGHT
	stamina_bar.value=s.stamina
	drag_value.text="Фрикцион  %d%%" % int(s.drag*100)
	clip_button.text="Клипса %.0f м"%s.clip_distance if s.clip_distance>0 else "Клипса"
	cast_button.disabled=not s.state in [s.State.READY,s.State.CHARGING]
	hook_button.disabled=not s.state in [s.State.BITE,s.State.WAITING]
	reel_button.disabled=s.state!=s.State.FIGHT
	net_button.disabled=s.state!=s.State.FIGHT or s.distance>3.1
	cancel_button.disabled=not s.state in [s.State.CHARGING,s.State.WAITING,s.State.BITE,s.State.SINKING]
	cancel_button.text="Выматывание…" if s.state==s.State.RETRIEVING else "Вымотать"
