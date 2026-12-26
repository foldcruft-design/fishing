shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
uniform vec4 water_color : source_color = vec4(0.12,0.32,0.34,1);
uniform float wind = 0.7;
uniform float flow = 0.1;
uniform vec3 ripple_center = vec3(999.0,0.0,999.0);
uniform float ripple_age = 100.0;
varying vec3 world_pos;
void vertex(){
	world_pos = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
}
void fragment(){
	vec2 p = world_pos.xz;
	float t = TIME * (0.65+wind*0.4);
	float a = sin(p.x*3.2+p.y*1.1-t*2.6-flow*TIME);
	float b = sin(p.y*4.4-p.x*1.4+t*1.5);
	float c = sin(p.x*8.0+p.y*6.1-t*3.1);
	float d = distance(p,ripple_center.xz);
	float ring = sin(d*29.0-ripple_age*14.0)*exp(-abs(d-ripple_age*1.8)*4.0)*exp(-ripple_age*0.5);
	vec3 n = normalize(vec3(a*0.09+c*0.026,1.0,b*0.10+ring*0.10));
	NORMAL = normalize((VIEW_MATRIX * vec4(n,0.0)).xyz);
	float fres = pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),3.0);
	vec3 sky = vec3(0.53,0.68,0.72);
	float bands = a*b*0.016 + c*0.008;
	ALBEDO = mix(water_color.rgb+bands,sky,0.15+fres*0.70)+max(ring,0.0)*0.07;
	ROUGHNESS = 0.22+wind*0.09;
	SPECULAR = 0.75;
	METALLIC = 0.13;
}
