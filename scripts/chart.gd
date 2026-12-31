extends Control
const Geo=preload("res://scripts/geography.gd")
var region:=0
var here:=0.
var here_z:=0.
signal winter_move(x:float, other:bool)
var active:=false
signal selected(index:int)
const PAD:=34.

func plot(x:float,z:float) -> Vector2:
	if region==Geo.UZ:return Vector2(PAD+(size.x-2.*PAD)*(x+480.)/960.,size.y*.55+z*1.1)
	return Vector2(PAD+(size.x-2.*PAD)*(x+180.)/360.,size.y*.63+z*1.35)

func _gui_input(e:InputEvent) -> void:
	if region==Geo.UZ and ((e is InputEventScreenTouch and e.pressed) or (e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT)):
		var pos:Vector2=e.position
		accept_event()
		for j in range(7):
			var id:int=Geo.ORDER[j]
			if pos.distance_to(pin(j))<16.:
				selected.emit(id)
				return
		var m:=clampf((pos.x-PAD)/(size.x-2.*PAD)*960.-480.,-480.,480.)
		winter_move.emit(m,pos.y<plot(m,(Geo.coast(region,m)+Geo.opposite(region,m))*.5).y)
		return
	if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		var x:float=(e.position.x-PAD)/(size.x-2.*PAD)*360.-180.
		selected.emit(Geo.nearest(x))
		accept_event()

func pin(j:int)->Vector2:
	return Vector2(size.x*.5+(j-3)*45.,34.)

func winter_chart()->void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("3c5056"))
	var banks:=PackedVector2Array()
	var track:=PackedVector2Array()
	var way:=PackedVector2Array()
	for i in range(481):
		var x:float=(size.x*i/480.-PAD)/(size.x-2.*PAD)*960.-480.
		var z:=Geo.coast(region,x)
		banks.append(plot(x,z))
		track.append(plot(x,z+Geo.track(x)))
		way.append(plot(x,z+Geo.path(x)))
	for i in range(480,-1,-1):
		var x:float=(size.x*i/480.-PAD)/(size.x-2.*PAD)*960.-480.
		banks.append(plot(x,Geo.opposite(region,x)))
	draw_colored_polygon(banks,Color("79bdd4"))
	draw_polyline(track,Color("cbba98"),1.7,true)
	draw_polyline(way,Color("94a299"),1.,true)
	draw_line(plot(-42.,51.),plot(191.,51.),Color("c4d2d7"),5.)
	draw_line(plot(58.,51.),plot(58.,65.),Color("c4d2d7"),4.)
	draw_line(plot(-81.,-65.),plot(-81.,66.),Color("c4d2d7"),7.)
	for x in [-35.,-14.,8.,28.,44.,74.,93.,110.,129.,149.,170.]:
		draw_rect(Rect2(plot(x,57.),Vector2(7.,5.)),Color("eaac69"))
	var trail:=PackedVector2Array()
	for j in range(9,49):trail.append(plot(Geo.cut(j),j))
	draw_polyline(trail,Color("cebda7"),2.,true)
	var font:=ThemeDB.fallback_font
	for j in range(7):
		var x:float=Geo.PEG_X[Geo.ORDER[j]]
		var pt:=plot(x,Geo.coast(region,x))
		draw_line(pin(j),pt,Color("e7eeed"),1.2,true)
		draw_circle(pt,2.7,Color.WHITE)
		draw_circle(pin(j),14.,Color("ebefed"),true,-1.,true)
		draw_string(font,pin(j)+Vector2(-13.,5.),str(j+1),HORIZONTAL_ALIGNMENT_CENTER,26,15,Color("253936"))
	if active:
		var spot:=plot(here,here_z)
		draw_circle(spot,8.,Color("172727"))
		draw_circle(spot,5.,Color("ceff70"))
	draw_string(font,Vector2(13.,24.),"УЗДЯНКА   /   960 м",HORIZONTAL_ALIGNMENT_LEFT,170,15,Color.WHITE)
	draw_string(font,Vector2(13.,size.y-12.),"0 м",HORIZONTAL_ALIGNMENT_LEFT,54,15,Color.WHITE)
	draw_string(font,Vector2(size.x-64.,size.y-12.),"960 м",HORIZONTAL_ALIGNMENT_LEFT,60,15,Color.WHITE)

func _draw() -> void:
	if region==Geo.UZ:
		winter_chart()
		return
	draw_rect(Rect2(Vector2.ZERO,size),Color("13383f"))
	for i in range(22):
		draw_line(Vector2(i*40.,0.),Vector2(i*40.,size.y),Color(1,1,1,.04))
	for i in range(7):
		draw_line(Vector2(0,i*40.),Vector2(size.x,i*40.),Color(1,1,1,.04))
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
