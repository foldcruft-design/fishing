extends Control
signal turned(delta:float)
var finger:=-1
var last:=Vector2.ZERO
var angle:=-.83
var speed:=0.
var tension:=0.
var signed_total:=0.
var direction:=0.
const GOLD:=Color("ffbf64")
const INK:=Color("0a1a22")
const STEEL:=Color("799299")
const PALE:=Color("e1ece8")

func clear() -> void:
	finger=-1
	last=Vector2.ZERO
	signed_total=0.
	direction=0.
	queue_redraw()

func advance(v:Vector2) -> void:
	if v.length()<29. or v.length()>size.x*.77:
		last=Vector2.ZERO
		return
	if last.length()>0.:
		var step:=last.angle_to(v)
		if absf(step)<1.9:
			signed_total+=step
			if direction==0. and absf(signed_total)>.026:direction=signf(signed_total)
			if step*direction>0.:
				angle+=step
				turned.emit(absf(step))
	last=v
	queue_redraw()

func _input(e:InputEvent) -> void:
	if not is_visible_in_tree() or e.device==InputEvent.DEVICE_ID_EMULATION:return
	var touch:=e is InputEventScreenTouch or e is InputEventScreenDrag
	if not touch and not (e is InputEventMouseMotion or e is InputEventMouseButton):return
	var id:int=e.index if touch else -2
	var p:Vector2=get_global_transform_with_canvas().affine_inverse()*e.position-size*.5
	if e is InputEventScreenTouch or e is InputEventMouseButton:
		if not touch and e.button_index!=MOUSE_BUTTON_LEFT:return
		if e.pressed and finger==-1 and p.length()<size.x*.5:
			finger=id
			advance(p)
		elif not e.pressed and id==finger:clear()
		else:return
	elif id==finger:advance(p)
	else:return
	get_viewport().set_input_as_handled()

func _draw() -> void:
	var c:=size*.5
	var hot:=GOLD.lerp(Color("ff664f"),smoothstep(.72,1.,tension))
	draw_circle(c+Vector2(0,6),121,Color(0,0,0,.24))
	draw_circle(c,121,Color(.018,.056,.075,.94))
	draw_arc(c,119,0,TAU,112,STEEL,1.7,true)
	draw_arc(c,113,-PI*.5,-PI*.5+TAU*minf(speed/4.,1.),100,hot,4,true)
	for j in range(60):
		var d:=Vector2.from_angle(j*TAU/60.)
		draw_line(c+d*99,c+d*(108 if j%5==0 else 103),hot if j%5==0 else STEEL,1.6,true)
	for pair in [[94,STEEL],[92,INK],[88,Color("263d46")],[78,Color("152832")],[72,hot],[69,INK]]:
		draw_circle(c,pair[0],pair[1])
	for i in range(12):
		var a:=i*TAU/12.+angle*1.35
		draw_arc(c,81,a,a+.26,10,INK,7,true)
		draw_arc(c,80,a,a+.26,10,STEEL,1,true)
	var end:=c+Vector2.from_angle(angle)*87.
	draw_line(c,end,INK,21,true)
	draw_line(c,end,STEEL,15,true)
	draw_line(c,end,Color("d9e7e5"),5,true)
	draw_circle(c,55,STEEL)
	draw_circle(c,53,INK)
	draw_string(ThemeDB.fallback_font,c+Vector2(-50,4),"%.1f"%speed,HORIZONTAL_ALIGNMENT_CENTER,100,29,PALE)
	draw_string(ThemeDB.fallback_font,c+Vector2(-50,26),"м/с",HORIZONTAL_ALIGNMENT_CENTER,100,15,hot)
	draw_circle(end,24,INK)
	draw_circle(end,21,hot)
	draw_circle(end,16,Color("38484b") if finger==-1 else Color("8c6338"))
	draw_circle(end,10,INK)
	draw_circle(end,5,hot)
