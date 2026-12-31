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
	float worn=0.;
	float trail=1.-smoothstep(.75,2.25,abs(w.x+.4*sin(w.z*.9)));
	float blend=smoothstep(.26,.64,w.y+.30*(coarse-.5)+.22*(n(w.xz*4.)-.5)-trail*.58);
	if(region==9){
		float d=w.z-texture(bank_edge,vec2((w.x*2.+1024.5)/2048.,.5)).r;
		float x=w.x;
		float way=1.65+.37*sin(x*.32)+.64*cos(.135*x)+3.6*exp(-pow(abs((x-41.)/6.),2.))+1.6*exp(-pow(abs((x-137.)/8.),2.));
		float track=5.4+3.1*pow(abs(sin(x*.049+.5)),2.)+.54*sin(.14*x)+2.4*exp(-pow(abs((x-61.)/15.),2.));
		float crossroad=abs(x-44.+.34*(w.z-10.)-1.61*sin(w.z*.23));
		float fuzz=(n(w.xz*4.)-.5)*.2+(coarse-.5)*.34;
		float wheel=abs(abs(d-track)-.68);
		worn=max(1.-smoothstep(.085,.32,wheel+fuzz),1.-smoothstep(.07,.49,abs(d-way)+fuzz));
		worn=max(worn,(1.-smoothstep(.2,.82,crossroad+fuzz))*smoothstep(4.,9.,w.z)*(1.-smoothstep(46.,49.,w.z)));
		worn=max(worn,(1.-smoothstep(.1,.48,abs(w.z-46.+.4*sin(x*.2))+fuzz))*smoothstep(-52.,-38.,x)*(1.-smoothstep(192.,206.,x)));
		blend=smoothstep(.03,.37,w.y+.28*(coarse-.5)+.095*(n(w.xz*5.)-.5))*(1.-.81*worn);
		if(w.x> -41. && abs(w.z-51.5)<3.02+coarse*.48)blend*=.25;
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
		turf*=.73+.29*n(w.xz*9.)+.17*n(w.xz*vec2(9.2,17.));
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
		// Crusted snow follows the hummocks, with fine broken edges on matted stems.
		vec2 q=w.xz+vec2(coarse,n(w.zx*1.6))*.22;
		float detail=1.-smoothstep(5.,29.,length(w-CAMERA_POSITION_WORLD));
		vec2 p=vec2(dot(q,vec2(.82,.57)),dot(q,vec2(-.57,.82)));
		float fibers=mix(.5,n(p*vec2(12.,69.))*.53+n(vec2(p.x-p.y,p.x+p.y)*vec2(39.,7.))*.47,detail);
		float grain=mix(.5,n(q*65.),detail);
		float litter=clamp(dot(turf,vec3(.69,.94,.33)),0.,.65);
		vec3 straw=mix(vec3(.215,.169,.108),vec3(.49,.381,.235),n(q*1.35));
		straw*=.24+.77*fibers+.23*grain+1.25*litter;
		vec3 mud=vec3(.089,.070,.056)+soil*(.28+.32*grain);
		ALBEDO=mix(mud,straw,blend)*(1.-.49*wet)*contact;
		ALBEDO*=1.-.24*worn;
		float crust=n(q*.61)*.41+n(p*2.7)*.23+n(q*9.)*.19+grain*.10+fibers*.07;
		float snow=smoothstep(.521,.621,crust-.158*worn)*smoothstep(.12,.42,w.y)*(1.-.87*wet);
		snow*=smoothstep(4.6,6.2,abs(w.x+81.));
		vec3 thaw=mix(vec3(.39,.406,.39),vec3(.679,.718,.752),smoothstep(.524,.72,crust));
		ALBEDO=mix(ALBEDO,thaw*(.8+.23*grain),snow);
		ROUGHNESS=mix(.97,.57,worn);
	}
}
