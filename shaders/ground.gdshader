shader_type spatial;
uniform vec4 sand : source_color = vec4(0.45,0.4,0.29,1);
uniform vec4 grass : source_color = vec4(0.25,0.35,0.17,1);
varying vec3 w;
float hash(vec2 p){return fract(sin(dot(p,vec2(123.4,432.1)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p); vec2 f=fract(p); f=f*f*(3.0-2.0*f); return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
void vertex(){w=(MODEL_MATRIX*vec4(VERTEX,1)).xyz;}
void fragment(){
	float macro=noise(w.xz*0.23);
	float micro=noise(w.xz*10.0);
	float blend=smoothstep(0.10,0.90,w.y+macro*0.38);
	ALBEDO=mix(sand.rgb,grass.rgb,blend)*(0.76+macro*0.30+micro*0.17);
	ROUGHNESS=0.93;
}
