shader_type sky;
uniform bool winter=false;
uniform bool panorama=false;
uniform float rotation_offset=0.;
uniform float daylight=0.8;
uniform sampler2D sky_photo : source_color, filter_linear_mipmap;
uniform float photo_strength=0.0;
uniform float overcast=0.0;
uniform vec3 sun_direction=vec3(-0.4,0.6,-0.6);
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float n(vec2 p){vec2 i=floor(p);vec2 f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
float fbm(vec2 p){float f=0.0;float a=0.52;for(int i=0;i<5;i++){f+=a*n(p);p=mat2(vec2(1.7,1.2),vec2(-1.2,1.7))*p+4.2;a*=0.49;}return f;}
void sky(){
	vec3 dir=normalize(EYEDIR);
	float h=clamp(dir.y,0.0,1.0);
	vec3 horizon=mix(vec3(0.69,0.51,0.38),vec3(0.79,0.81,0.82),daylight);
	vec3 zenith=mix(vec3(0.11,0.21,0.36),vec3(0.23,0.46,0.68),daylight);
	vec3 col=mix(horizon,zenith,pow(h,0.48));
	vec2 p=dir.xz/(max(dir.y,0.045)+0.12)*2.1;
	float c=fbm(p+vec2(0.13,0.0));
	float cloud=smoothstep(0.44-overcast*0.17,0.72-overcast*0.09,c)*smoothstep(0.015,0.17,h);
	float detail=fbm(p+vec2(0.25,-0.12));
	vec3 cloud_color=mix(vec3(0.53,0.58,0.62),vec3(0.93,0.94,0.93),smoothstep(0.32,0.65,detail));
	col=mix(col,cloud_color,cloud*(0.89+0.1*overcast));
	vec2 sky_uv=vec2(fract(atan(dir.x,-dir.z)/(6.2831853)+0.5),1.0-pow(h,0.62));
	if(panorama){sky_uv.y=1.-asin(h)*.63661977;sky_uv.x=fract(sky_uv.x+rotation_offset);}
	vec3 photo=texture(sky_photo,sky_uv).rgb;
	col=mix(col,photo*mix(vec3(0.81,0.77,0.72),vec3(0.99),daylight),photo_strength*(1.0-overcast*0.55)*smoothstep(0.0,0.026,h));
	float s=max(dot(dir,normalize(sun_direction)),0.0);
	col+=vec3(1.0,0.77,0.47)*pow(s,70.0)*0.16*(1.0-overcast*0.7);
	col=mix(col,vec3(1.0,0.93,0.77),smoothstep(0.99952,0.99985,s)*(1.0-overcast));
	if(dir.y<0.0){col=mix(horizon,vec3(0.18,0.23,0.20),smoothstep(0.0,0.3,-dir.y));}
	if(winter){
		vec3 mist=mix(vec3(.71,.775,.815),vec3(.39,.49,.59),pow(h,.76));
		float silver=dot(photo,vec3(.23,.66,.11));
		col=mist*(.82+.16*silver+.067*(detail-.5))*(.8+.2*daylight);
	}
	COLOR=col;
}
