shader_type spatial;
render_mode cull_disabled;
uniform int kind=0;
uniform vec4 base_color : source_color=vec4(0.16,0.17,0.15,1.0);
uniform float rough=0.5;
uniform float metal=0.0;
varying vec3 loc;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float n(vec2 p){vec2 i=floor(p);vec2 f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
void vertex(){loc=VERTEX; if(kind==6){ VERTEX*=smoothstep(.85,1.9,distance(MODEL_MATRIX[3].xz,CAMERA_POSITION_WORLD.xz)); }}
void fragment(){
	vec2 p=UV;
	float pat=1.0;
	float gray;
	if(kind==0){
		vec2 q=p*vec2(50.0,90.0);
		float w=sin((q.x+q.y)*3.14159)*sin((q.x-q.y)*3.14159);
		pat=0.84+0.19*w+0.10*n(q*0.7);
	}else if(kind==8){
		vec2 uv=vec2(atan(loc.y,loc.x)*3.81972,loc.z*380.);
		vec2 weave=vec2(uv.x+uv.y,uv.x-uv.y);
		float strip=mod(floor(weave.x)+floor(weave.y),2.);
		float thread=mix(weave.x,weave.y,strip);
		pat=.44+.85*pow(abs(sin(thread*3.14159)),.63)+.25*strip+.08*sin(thread*25.);
	}else if(kind==1){
		vec2 q=p*vec2(80.0,42.0);
		gray=n(q);
		float holes=smoothstep(0.72,0.90,n(q*2.1));
		pat=0.78+gray*0.38-holes*0.36;
	}else if(kind==2){
		pat=0.83+n(p*vec2(105.0,160.0))*0.28;
	}else if(kind==3){
		pat=0.92+sin(p.y*300.0)*0.038+n(p*vec2(9.0,100.0))*0.09;
	}else if(kind==4){
		float f=sin(p.x*450.0)*sin(p.y*450.0);
		float trim=smoothstep(.961,.981,cos(p.x*12.56637));
		float seam=trim*(.45+.32*step(.0,sin(p.y*220.)));
		pat=.8+f*.08+n(p*36.)*.21+.21*sin(p.y*92.+p.x*8.)*exp(-p.y*4.)-seam*.42;
	}else if(kind==7){
		pat=.82+.17*sin(p.y*349.+1.8*sin(p.x*19.))+.09*n(p*150.);
	}else if(kind==5){
		pat=0.93+n(p*36.0)*0.10+n(p*200.0)*0.035;
	}
	ALBEDO=base_color.rgb*pat;
	METALLIC=metal;
	ROUGHNESS=rough;
	SPECULAR=0.42;
	if(kind==3){
		vec3 r=reflect(-VIEW,NORMAL);
		float strip=pow(max(0.,1.-abs(r.y-.5)),12.)+.48*pow(max(0.,1.-abs(r.x+.7)),19.);
		EMISSION=(vec3(.06,.07,.09)+vec3(.44,.49,.56)*strip)*metal*(1.-rough);
	}
}
