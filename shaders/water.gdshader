shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_opaque;
uniform vec4 water_color : source_color = vec4(0.13,0.24,0.22,1.0);
uniform sampler2D reflection_map : filter_linear;
uniform float reflection_strength=0.0;
uniform vec3 sun_direction=vec3(-0.4,0.6,-0.6);
uniform vec3 horizon_color=vec3(0.59,0.70,0.76);
uniform float wind=0.45;
uniform float flow=0.1;
uniform sampler2D coastline : filter_linear,repeat_disable;
uniform sampler2D other_edge : filter_linear,repeat_disable;
uniform int region=0;
uniform vec3 ripple_center=vec3(0.0);
uniform float ripple_age=100.0;
varying vec3 w;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float n(vec2 p){vec2 i=floor(p);vec2 f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
float shore(float x){return texture(coastline,vec2((x*2.+1024.5)/2048.,.5)).r;}
float wave(vec2 p,float t){
	float v=sin(dot(p,vec2(1.3,1.7))+t*1.1+n(p*0.29)*2.5)*0.078;
	v+=sin(dot(p,vec2(-2.7,0.84))+t*1.52+n(p*0.41)*3.1)*0.043;
	v+=sin(dot(p,vec2(4.1,-3.0))+t*2.7+n(p*0.7)*3.8)*0.017;
	v+=n(p*vec2(2.2,7.6)+vec2(t*0.17,-t*0.14))*0.023;
	return v;
}
void vertex(){w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
	vec2 p=w.xz+vec2(-TIME*flow*0.42,0.0);
	float t=TIME*(0.48+wind*0.44);
	p+=vec2(n(p*.46+vec2(t*.06,0.)),n(p*.31-vec2(0.,t*.11)))*1.6;
	float h=wave(p,t);
	float dx=(wave(p+vec2(0.085,0.0),t)-h)/0.085;
	float dz=(wave(p+vec2(0.0,0.085),t)-h)/0.085;
	float d=length(w.xz-ripple_center.xz);
	float ring=exp(-pow(abs(d-ripple_age*1.3)*2.4,2.0))*sin((d-ripple_age*1.3)*33.0)*exp(-ripple_age*0.4);
	float view_dist=length(CAMERA_POSITION_WORLD-w);
	float normal_fade=mix(1.0,0.23,smoothstep(12.0,115.0,view_dist));
	if(region==9){normal_fade*=.30+.055*n(p*.6);}
	vec3 normal=normalize(vec3(-dx*(0.32+wind*0.31)*normal_fade,1.0,-dz*(0.32+wind*0.31)*normal_fade+ring*0.09));
	vec3 v=normalize(CAMERA_POSITION_WORLD-w);
	float fres=0.025+0.975*pow(1.0-max(dot(v,normal),0.0),4.5);
	vec3 refl=reflect(-v,normal);
	vec3 fake=mix(horizon_color,vec3(0.27,0.47,0.64),clamp(refl.y*2.1,0.0,1.0));
	vec2 refuv=vec2(SCREEN_UV.x,1.0-SCREEN_UV.y)+normal.xz*vec2(.052,.126);
	refuv=clamp(refuv,vec2(0.007),vec2(0.993));
	vec2 blur=vec2(0.003,0.005)*(0.5+smoothstep(10.0,90.0,view_dist));
	vec3 real_ref=(texture(reflection_map,refuv).rgb*2.0+texture(reflection_map,refuv+blur).rgb+texture(reflection_map,refuv-blur).rgb)*0.25;
	real_ref=mix(real_ref,real_ref*vec3(0.68,0.77,0.76),0.52);
	vec3 sky_ref=mix(fake*0.83,real_ref,reflection_strength*.87);
	float shore_d=max(0.,shore(w.x)-w.z);
	if(region==9){
		float far_z=texture(other_edge,vec2((w.x*2.+1024.5)/2048.,.5)).r;
		shore_d=min(shore_d,max(0.,w.z-far_z));
	}
	float near_depth=smoothstep(.15,region==3?12.:(region==2?7.:4.),shore_d);
	vec3 shallow=vec3(.31,.30,.21)*(.77+n(w.xz*31.+normal.xz*.7)*.28+n(w.xz*4.)*.18);
	vec3 deep=water_color.rgb*(0.69+n(p*0.13)*0.32);
	if(region==3){shallow*=vec3(1.54,1.67,1.58);deep=mix(vec3(.085,.42,.41),vec3(.016,.14,.25),smoothstep(4.,37.,shore_d));}
	if(region==2){deep*=vec3(1.41,.84,.64);shallow*=vec3(1.,.83,.56);}
	if(region==5){deep*=vec3(.61,.76,.55);}
	if(region==6){deep=mix(vec3(.048,.32,.33),vec3(.017,.095,.23),smoothstep(3.,22.,shore_d));}
	if(region==7){deep*=vec3(.78,.89,1.16);shallow*=vec3(.77,.85,.98);}
	if(region==8){deep*=vec3(.57,.84,.64);shallow*=vec3(.98,1.15,.88);}
	if(region==4){deep+=vec3(.13)*smoothstep(.76,.97,n(p*vec2(.7,12.)))*smoothstep(1.,4.,shore_d);}
	if(region==9){
		deep*=vec3(.83,.88,.84);
		shallow*=vec3(.68,.76,.58);
	}
	vec3 base=mix(shallow,deep,near_depth);
	float wash=shore_d+n(w.xz*4.)*.15+.039*sin(TIME*2.+w.x*5.);
	base*=.59+.41*smoothstep(0.,.75,wash);
	base+=vec3(.09,.085,.07)*(1.-smoothstep(.0,.11,abs(wash-.19)))*n(w.xz*18.);
	float glitter=pow(max(dot(refl,normalize(sun_direction)),0.0),135.0);
	vec3 col=mix(base,sky_ref,fres*.74+(region==3?.045:.134))+vec3(0.88,0.77,0.53)*glitter*.45;
	if(region==9){
		vec3 mirror=mix(vec3(.55,.61,.66),real_ref,reflection_strength*1.12);
		col=mix(vec3(.093,.116,.127),mirror,.46+.43*fres);
		col*=vec3(.88,.94,.98);
		col*=.62+.38*smoothstep(.04,.44,shore_d);
		col*=.54+.46*smoothstep(4.6,6.6,abs(w.x+81.));
	}
	col+=vec3(0.18,0.22,0.17)*max(ring,0.0)*0.15;
	ALBEDO=clamp(col,vec3(0.0),vec3(1.0));
}
