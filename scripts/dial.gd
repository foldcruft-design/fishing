extends Control
signal turned(delta:float)
var finger:=-1
var last:=Vector2.ZERO
var angle:=-.83
var speed:=0.
var tension:=0.

func clear() -> void:
	finger=-1
	last=Vector2.ZERO
	queue_redraw()

func advance(v:Vector2) -> void:
	# Keep capture beyond the edge. Crossing the hub is not half a revolution.
	if v.length_squared()<18.*18.:
		last=Vector2.ZERO
		return
	angle=v.angle()
	if not last.is_zero_approx():
		var step:=absf(last.angle_to(v))
		if step<2.55 and step>.00001:turned.emit(step)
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
		if e.pressed and not e.canceled and finger in [-1,id] and p.length()<size.x*.5:
			last=Vector2.ZERO
			finger=id
			advance(p)
		elif id==finger and (not e.pressed or e.canceled):clear()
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
