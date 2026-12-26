shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
uniform float wind=0.5;
uniform float is_reed=0.0;
varying float height;
void vertex(){
	VERTEX.y*=mix(.32,1.,smoothstep(.85,2.1,distance(MODEL_MATRIX[3].xz,CAMERA_POSITION_WORLD.xz)));
	height=UV.y;
	vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	float bend=pow(UV.y,1.7)*wind;
	VERTEX.x+=sin(TIME*1.85+w.x*0.6+w.z*0.43)*bend*(0.055+is_reed*0.075);
	VERTEX.z+=cos(TIME*1.22+w.z*0.75)*bend*0.035;
}
void fragment(){
	vec3 base=COLOR.rgb;
	ALBEDO=base*mix(0.55,1.10,height);
	ROUGHNESS=0.86;
	SPECULAR=0.16;
	BACKLIGHT=base*0.23;
}
