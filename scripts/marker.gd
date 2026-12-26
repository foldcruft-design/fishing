extends Control
var caption:=""
var aiming:=true
var armed:=false

func _draw() -> void:
	var c:=Color.WHITE if not armed else Color("96efda")
	var font:=ThemeDB.fallback_font
	var w:=font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+24
	draw_rect(Rect2(-w/2,-80,w,31),Color(.02,.07,.08,.82))
	draw_string(font,Vector2(-w/2,-58),caption,HORIZONTAL_ALIGNMENT_CENTER,w,18,c)
	draw_line(Vector2(0,-49),Vector2(0,-9),c,1.5,true)
	draw_circle(Vector2.ZERO,4,c)
	if aiming:
		for i in range(4):
			var a:=i*PI*.5
			draw_arc(Vector2.ZERO,29.,a-.48,a+.48,16,c,3.,true)
	draw_set_transform(Vector2.ZERO,0.,Vector2(1.,.36))
	draw_arc(Vector2.ZERO,19.,0,TAU,60,c,2.,true)
