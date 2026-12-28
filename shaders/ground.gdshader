shader_type spatial;
render_mode cull_disabled;
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D bank_Diffuse : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bank_nor_gl : filter_linear_mipmap, repeat_enable;
uniform sampler2D bank_arm : filter_linear_mipmap, repeat_enable;
uniform sampler2D field_Diffuse : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D field_nor_gl : filter_linear_mipmap, repeat_enable;
uniform sampler2D field_arm : filter_linear_mipmap, repeat_enable;
uniform bool hd=false;
uniform int region=0;
uniform sampler2D bank_edge : filter_linear,repeat_disable;
uniform vec4 sand : source_color;
uniform vec4 grass : source_color;
varying vec3 w;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float n(vec2 p){vec2 i=floor(p);vec2 f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
void vertex(){w=(MODEL_MATRIX*vec4(VERTEX,1)).xyz;}
void fragment(){
	if(CAMERA_POSITION_WORLD.y<0. && w.y<.025){discard;}
	float coarse=n(w.xz*.35);
	float wet=1.-smoothstep(.04,.31,w.y+.04*n(w.xz*4.));
	float trail=1.-smoothstep(.75,2.25,abs(w.x+.4*sin(w.z*.9)));
	float blend=smoothstep(.26,.64,w.y+.30*(coarse-.5)+.22*(n(w.xz*4.)-.5)-trail*.58);
	if(region==9){
		float d=w.z-texture(bank_edge,vec2((w.x*2.+1024.5)/2048.,.5)).r;
		float path=abs(d-2.9-.38*sin(w.x*.32))+.21*(coarse-.5)+.09*(n(w.xz*4.)-.5);
		float broken=.18+.49*n(w.xz*1.1);
		blend=smoothstep(.03,.37,w.y+.28*(coarse-.5)+.095*(n(w.xz*5.)-.5))*(1.-broken*(1.-smoothstep(.18,.73,path)));
		if(w.x> -41. && abs(w.z-19.5)<3.02+coarse*.48)blend*=.25;
	}
	vec2 a=w.xz/3.7;
	vec2 b=w.xz/3.15;
	vec3 soil=texture(atlas,vec2(.51,.01)+fract(a)*.48).rgb;
	vec3 turf=texture(atlas,.01+fract(b)*.48).rgb;
	vec3 arm=vec3(.84,.93,0.);
	if(hd){
		soil=texture(bank_Diffuse,a).rgb;
		turf=texture(field_Diffuse,b).rgb;
		arm=mix(texture(bank_arm,a).rgb,texture(field_arm,b).rgb,blend);
		vec3 nm=mix(texture(bank_nor_gl,a).xyz,texture(field_nor_gl,b).xyz,blend)*2.-1.;
		NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(nm.x,0.,-nm.y)*.53);
	}
	float contact=.91+.09*coarse;
	if(region==3){soil=mix(soil,vec3(.75,.655,.46),.46);blend*=smoothstep(.32,.68,w.y);}
	if(region==2){soil=mix(soil,vec3(.63,.47,.29),.23);turf*=vec3(1.1,1.,.77);}
	if(region==9){
		float variation=.69+.31*n(w.xz*.19)+.13*n(w.xz*1.1);
		turf*=vec3(.46,.59,.31)*variation;
		turf*=.71+.25*n(w.xz*9.)+.21*n(w.xz*vec2(2.2,22.));
		contact*=.54+.46*smoothstep(4.5,7.2,abs(w.x+81.));
		soil*=vec3(.76,.71,.64);
	}
	if(region==1 || region==4){turf*=vec3(.47,.53,.44);}
	ALBEDO=mix(soil*vec3(.87,.91,.94),turf,blend)*(.87+coarse*.22)*(1.-wet*.35)*mix(.70,1.,arm.r)*contact;
	ROUGHNESS=mix(max(.38,arm.g),.3,wet);
	SPECULAR=.19+wet*.27;
	if(region==9){
		SPECULAR=.085;
		ROUGHNESS=max(ROUGHNESS,.79);
		ALBEDO*=1.-.32*wet;
	}
}
