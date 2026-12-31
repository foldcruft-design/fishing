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
	shade = COLOR.rgb*(.48+smoothstep(.0,.84,h)*.47);
	shade *= vec3(.91,.97,.99)*(.91+.10*sin(p.x*3.2+p.z*1.72));
	NORMAL = normalize(vec3(.26*NORMAL.x,.96,.26*NORMAL.z));
}
void fragment(){
	vec4 leaf=texture(blades,UV);
	if(volume){
		leaf=vec4(1.);
	}else{
		leaf.a*=smoothstep(.0,.18,min(UV.x,1.-UV.x))*smoothstep(.0,.085,1.-UV.y);
	}
	ALPHA=leaf.a;
	ALPHA_SCISSOR_THRESHOLD=.22;
	float l=dot(leaf.rgb*shade,vec3(.31,.56,.13));
	vec3 straw=mix(vec3(.64,.48,.33),vec3(.96,.80,.58),smoothstep(.09,.47,l));
	ALBEDO=straw*(sqrt(max(l,0.))*.77+.062);
	if(volume)ALBEDO*=.85;
	ROUGHNESS=.86;
	SPECULAR=.12;
	BACKLIGHT=ALBEDO*.17;
}
