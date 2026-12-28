shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
uniform float wind = .1;
uniform sampler2D blades : source_color, filter_linear_mipmap;
uniform bool volume = false;
varying vec3 shade;
void vertex(){
	vec3 p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float gust = sin(p.x*.83+p.z*.72+TIME*1.76)+.42*cos(p.z*1.8-TIME*2.);
	float h = max(0.,VERTEX.y);
	VERTEX.x += h*h*gust*(.022+wind*.14);
	VERTEX.z += h*h*(.009+.06*wind)*sin(TIME*1.2+p.x*.72);
	shade = COLOR.rgb*(.62+smoothstep(.0,.84,h)*.53);
	NORMAL = normalize(vec3(.26*NORMAL.x,.96,.26*NORMAL.z));
}
void fragment(){
	vec4 leaf=texture(blades,UV);
	if(volume)leaf=vec4(1.);
	ALPHA=leaf.a;
	ALPHA_SCISSOR_THRESHOLD=.35;
	ALBEDO=leaf.rgb*shade;
	ROUGHNESS=.86;
	SPECULAR=.12;
	BACKLIGHT=ALBEDO*.25;
}
