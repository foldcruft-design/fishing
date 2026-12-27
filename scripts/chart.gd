extends Control
const Geo=preload("res://scripts/geography.gd")
var region:=0
var here:=0.
var active:=false
signal selected(index:int)
const PAD:=34.

func plot(x:float,z:float) -> Vector2:
	return Vector2(PAD+(size.x-2.*PAD)*(x+180.)/360.,size.y*.63+z*1.35)

func _gui_input(e:InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		var x:float=(e.position.x-PAD)/(size.x-2.*PAD)*360.-180.
		selected.emit(Geo.nearest(x))
		accept_event()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("13383f"))
	for i in range(22):
		draw_line(Vector2(i*40.,0.),Vector2(i*40.,size.y),Color(1,1,1,.04))
	for i in range(7):
		draw_line(Vector2(0,i*40.),Vector2(size.x,i*40.),Color(1,1,1,.04))
	for contour in [28.,17.,9.,3.,0.]:
		var points:=PackedVector2Array()
		for i in range(161):
			var x:=size.x*i/160.
			var m:float=(x-PAD)/(size.x-2.*PAD)*360.-180.
			var d:float=Geo.coast(region,m)-contour*(1.+.14*sin(m*.06))
			points.append(plot(m,d))
		draw_polyline(points,Color(.42,.85,.82,.22),1.,true)
		if contour==0.:
			points.append(size)
			points.append(Vector2(0,size.y))
			draw_colored_polygon(points,Color("3a5240"))
	for dock in Geo.PIERS[region]:
		var start:=plot(dock[0],Geo.coast(region,dock[0]))
		draw_line(start,start+Vector2.UP*dock[1]*1.35,Color("d9b786"),3.,true)
	var font:=ThemeDB.fallback_font
	for j in range(7):
		var id:int=Geo.ORDER[j]
		var x:float=Geo.PEG_X[id]
		var p:=plot(x,Geo.coast(region,x))
		var ink:=Color("d4f590") if active and Geo.nearest(here)==id else Color("f6f7ed")
		draw_line(p,p+Vector2.UP*29,ink,1.8,true)
		draw_circle(p,4.,ink,true,-1.,true)
		draw_circle(p+Vector2.UP*38,16.,ink,true,-1.,true)
		draw_string(font,p+Vector2(-16,-32),str(j+1),HORIZONTAL_ALIGNMENT_CENTER,32,17,Color("172727"))
	if active:
		var pos:=plot(here,Geo.coast(region,here))
		draw_colored_polygon(PackedVector2Array([pos+Vector2(0,6),pos+Vector2(-8,22),pos+Vector2(8,22)]),Color("d4f590"))
	draw_string(font,Vector2(18,26),"БЕРЕГ    /    360 м",HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color("c0dcd5"))
