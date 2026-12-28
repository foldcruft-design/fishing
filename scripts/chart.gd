extends Control
const Geo=preload("res://scripts/geography.gd")
var region:=0
var here:=0.
var active:=false
signal selected(index:int)
const PAD:=34.

func plot(x:float,z:float) -> Vector2:
	if region==Geo.UZ:return Vector2(PAD+(size.x-2.*PAD)*(x+180.)/360.,size.y*.68+z*2.35)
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
	if region==Geo.UZ:
		var outer:=PackedVector2Array()
		for i in range(161):
			var m:float=(size.x*i/160.-PAD)/(size.x-2.*PAD)*360.-180.
			outer.append(plot(m,Geo.opposite(region,m)))
		outer.append(Vector2(size.x,0))
		outer.append(Vector2.ZERO)
		draw_colored_polygon(outer,Color("3a5240"))
	var contours:=[5.,2.,0.] if region==Geo.UZ else [28.,17.,9.,3.,0.]
	for contour in contours:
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
	if region==Geo.UZ:
		var px:=plot(Geo.BRIDGE_X,0.).x
		draw_line(Vector2(px,0),Vector2(px,size.y),Color("b1b1a1"),13.)
		draw_dashed_line(Vector2(px,0),Vector2(px,size.y),Color("fffbdf"),1.5,6.)
		draw_string(ThemeDB.fallback_font,Vector2(px-20,size.y-10),"мост",HORIZONTAL_ALIGNMENT_LEFT,60,15,Color.WHITE)
		for j in range(9):
			var x:=plot(j*18.-10.,0.).x
			draw_rect(Rect2(x,11.+j%3*3.,11.,7.),Color("cfad80"))
		draw_rect(Rect2(plot(91.,0.).x-18.,27.,36.,9.),Color("b1bdba"))
		var y:=size.y-12.
		draw_line(Vector2(plot(-40.,0.).x,y),Vector2(size.x,y),Color("81917f"),4.)
		draw_line(Vector2(plot(58.,0.).x,y),Vector2(plot(58.,0.).x,size.y),Color("81917f"),4.)
		draw_string(ThemeDB.fallback_font,Vector2(plot(58.,0.).x-20.,y-4.),"улица",HORIZONTAL_ALIGNMENT_LEFT,80,14,Color.WHITE)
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
