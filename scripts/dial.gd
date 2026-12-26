extends Control
signal turned(delta:float)
var finger:=-1
var last:=Vector2.ZERO
var angle:=-.83
var speed:=0.
var tension:=0.
var signed_total:=0.
var direction:=0.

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
	var radius:=size.x*.392
	var alpha:=.52 if finger==-1 else .82
	var ink:=Color(1,1,1,alpha)
	draw_circle(c,radius+17.,Color(0,0,0,.115))
	draw_arc(c,radius,0.,TAU,112,ink,2.,true)
	draw_arc(c,radius,angle-.66,angle,24,ink,4.,true)
	draw_circle(c+Vector2.from_angle(angle)*radius,14.,ink,true,-1.,true)
	draw_string(ThemeDB.fallback_font,c+Vector2(-55,7),"%.1f м/с"%speed,HORIZONTAL_ALIGNMENT_CENTER,110,21,Color(1,1,1,alpha+.13))
