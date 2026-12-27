extends Control
var axis:=Vector2.ZERO
var finger:=-1
var sprint:=false
func _ready() -> void:
	mouse_filter=MOUSE_FILTER_STOP
func clear() -> void:
	sprint=false
	axis=Vector2.ZERO
	finger=-1
	queue_redraw()
func aim(p:Vector2) -> void:
	sprint=p.distance_to(size*.5)>85.
	axis=((p-size*.5)/62.).limit_length()
	queue_redraw()
func _gui_input(e:InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and finger==-1:
		if e.pressed:aim(e.position)
		else:clear()
	elif e is InputEventMouseMotion and finger==-1 and e.button_mask&MOUSE_BUTTON_MASK_LEFT:aim(e.position)
func _input(e:InputEvent) -> void:
	if not is_visible_in_tree():return
	if e is InputEventScreenTouch:
		if e.pressed and finger<0 and Rect2(Vector2.ZERO,size).has_point(get_global_transform_with_canvas().affine_inverse()*e.position):
			finger=e.index
			aim(get_global_transform_with_canvas().affine_inverse()*e.position)
			get_viewport().set_input_as_handled()
		elif not e.pressed and finger==e.index:
			clear()
			get_viewport().set_input_as_handled()
	elif e is InputEventScreenDrag and finger==e.index:
		aim(get_global_transform_with_canvas().affine_inverse()*e.position)
		get_viewport().set_input_as_handled()
func _draw() -> void:
	var c:=size*.5
	draw_circle(c,82,Color(.02,.07,.08,.22))
	if sprint:draw_arc(c,84,0,TAU,92,Color("d4fb8c"),4.,true)
	draw_arc(c,79,0,TAU,64,Color(1,1,1,.48),1.6,true)
	for i in range(4):
		var d:=Vector2.UP.rotated(i*PI*.5)
		draw_line(c+d*65,c+d*72,Color(1,1,1,.8),3,true)
	draw_circle(c+axis*56,27,Color(.88,.96,.93,.86))
