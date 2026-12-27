extends Control
# The same bottom samples drive the indicator and the lure's depth limit.
var origin:=Vector3.INF
var mark:=Vector3.INF
var region:=-1
var points:=PackedVector2Array()
var ceiling:=0.
var bottom:=0.
var indicator:=Vector2.ZERO
var caption:=""
var advice:=""
var shade:=Color("89ebcf")
var fight:=false
var value:=0.
var lean:=0.
var aim:=false
var bed:=PackedVector2Array()
var bg:=StyleBoxFlat.new()

func _ready() -> void:
	bg.bg_color=Color("0a1c22ce")
	bg.set_corner_radius_all(16)


func refresh(s:RefCounted,start:Vector3,target:Vector3,aiming:bool,speed:float) -> void:
	fight=s.state==s.State.FIGHT
	aim=aiming
	if fight:
		value=s.burst
		lean=s.direction
		caption="Рывков  %d     Сдержано  %d"%[s.runs,s.counters]
		shade=Color("f7c581") if s.running>0. else Color("94e6d1")
		if s.braced:
			advice="Удерживаешь рыбу"
			shade=Color("d4f590")
		elif s.running>0.:
			advice="←  Правый круг влево" if s.direction>0. else "Правый круг вправо  →"
		elif s.recovery>0.:
			advice="Подмотай на подъёме" if s.pump>0. else "Держи натяжение"
		else:advice="↑   Правый круг вверх"
	else:
		if origin!=start or mark!=target or region!=s.location:
			origin=start
			mark=target
			region=s.location
			points.clear()
			ceiling=1.
			for i in range(49):
				var t:=i/48.
				bottom=s.depth_at(origin.lerp(mark,t))
				points.append(Vector2(15.+t*(size.x-30.),bottom))
				ceiling=maxf(ceiling,bottom)
			for i in range(points.size()):points[i].y=37.+points[i].y/ceiling*42.
			bed=points.duplicate()
			bed.append(Vector2(size.x-15.,36))
			bed.append(Vector2(15.,36))
		var fraction:=1. if aim else clampf(s.distance/maxf(.1,s.range_start),0.,1.)
		indicator=Vector2(15.+fraction*(size.x-30.),37.+(bottom if aim else s.depth)/ceiling*42.)
		caption="Глубина в точке    %.1f м"%bottom if aim else "Темп    %.1f  /  %.1f м/с"%[s.speed,speed]
		shade=Color("d4f590") if aim or absf(s.speed-speed)<.28 else Color("ffcd91")
	queue_redraw()

func _draw() -> void:
	var f:=ThemeDB.fallback_font
	draw_style_box(bg,Rect2(Vector2.ZERO,size))
	draw_string(f,Vector2(16,24),caption,HORIZONTAL_ALIGNMENT_LEFT,size.x-28,16,Color("dfe9e5"))
	if fight:
		var mid:=Vector2(size.x*.5,72)
		draw_string(f,Vector2(16,53),advice,HORIZONTAL_ALIGNMENT_LEFT,size.x-24,19,shade)
		draw_line(mid-Vector2(125,0),mid+Vector2(125,0),Color("557473"),3.)
		draw_line(mid,mid+Vector2(lean*value*122.,0),shade,4.)
		draw_circle(mid+Vector2(lean*value*122.,0),5.,shade)
	elif points.size()>1:
		draw_line(Vector2(15,35),Vector2(size.x-15,35),Color("5bbfcb"),1.)
		draw_colored_polygon(bed,Color("235460"))
		draw_polyline(points,Color("b8c2a4"),1.7,true)
		draw_line(Vector2(indicator.x,35),indicator,Color("eae8db"),1.,true)
		draw_circle(indicator,5.,shade,true,-1.,true)
