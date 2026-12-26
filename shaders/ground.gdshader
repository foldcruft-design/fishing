shader_type spatial;
render_mode cull_disabled;
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 sand : source_color = vec4(0.55,0.49,0.38,1.0);
uniform vec4 grass : source_color = vec4(0.32,0.42,0.23,1.0);
varying vec3 w;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float n(vec2 p){vec2 i=floor(p);vec2 f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
vec3 sample_tile(vec2 p,vec2 off){
	vec2 t=fract(p);
	vec2 uv=off+0.012+t*0.476;
	vec3 a=texture(atlas,uv).rgb;
	vec3 b=texture(atlas,off+0.012+fract(p*0.61+vec2(0.37,0.61))*0.476).rgb;
	return mix(a,b,0.30);
}
void vertex(){w=(MODEL_MATRIX*vec4(VERTEX,1)).xyz;}
void fragment(){
	float coarse=n(w.xz*0.24);
	float wet=1.0-smoothstep(0.0,0.36,w.y);
	float path=1.0-smoothstep(0.7,2.4,abs(w.x+0.25*sin(w.z)));
	float grassness=smoothstep(0.16,0.78,w.y+coarse*0.48-path*0.55);
	vec3 soil=sample_tile(w.xz*0.92,vec2(0.5,0.0))*mix(vec3(0.94),sand.rgb*1.65,0.22);
	vec3 green=sample_tile(w.xz*0.76,vec2(0.0))*mix(vec3(0.83),grass.rgb*1.6,0.20);
	ALBEDO=mix(soil,green,grassness)*(0.82+coarse*0.30)*(1.0-wet*0.34);
	ROUGHNESS=mix(0.94,0.54,wet);
	SPECULAR=0.22+wet*0.12;
}
