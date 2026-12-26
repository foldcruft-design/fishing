extends Control
var caption:=""
var aiming:=true
func _draw() -> void:
	var c:=Color("ffbf64") if aiming else Color("8feadd")
	var font:=ThemeDB.fallback_font
	var w:=font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+24
	draw_rect(Rect2(-w/2,-80,w,31),Color(.02,.07,.08,.92))
	draw_string(font,Vector2(-w/2,-58),caption,HORIZONTAL_ALIGNMENT_CENTER,w,18,c)
	draw_line(Vector2(0,-49),Vector2(0,-9),Color(.03,.07,.08),5,true)
	draw_line(Vector2(0,-49),Vector2(0,-9),c,2,true)
	draw_circle(Vector2.ZERO,5,c)
	draw_set_transform(Vector2.ZERO,0.,Vector2(1.,.36))
	for r in [16.,26.]:draw_arc(Vector2.ZERO,r,0,TAU,60,c,2.,true)
