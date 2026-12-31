shader_type spatial;
uniform bool uz=false;
varying vec3 world_pos;
varying vec3 paint;
varying float plank;
varying float variation;
float hash(vec2 p){return fract(sin(dot(p,vec2(131.7,311.1)))*41531.79);}
float noise(vec2 p){
	vec2 i=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),f.x),f.y);
}
void vertex(){
	world_pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	paint=COLOR.rgb;
	plank=1.-step(.006,abs(length(MODEL_MATRIX[1].xyz)-1.74));
	variation=hash(MODEL_MATRIX[3].xz);
}
void fragment(){
	vec3 p=world_pos;
	float fade=1.-smoothstep(6.,24.,distance(CAMERA_POSITION_WORLD,p));
	float pattern=.91+.07*variation;
	if(plank>.5 && fade>0.){
		vec2 q=vec2(p.x*1.7,(p.z+variation)*45.);
		q.y+=noise(q*.16)*1.6;
		float grain=noise(q)+.55*noise(q*vec2(2.,4.));
		float wear=noise(vec2(p.x*7.,p.z*124.));
		pattern=mix(pattern,.55+grain*.32+wear*.28,fade);
	}
	if(plank<.5 && fade>0.){
		vec2 q=vec2(p.x+p.z,p.y);
		float grit=noise(q*43.)*.23+noise(q*5.)*.18;
		float tide=1.-smoothstep(.12,.79,p.y+noise(q*2.)*.19);
		pattern*=mix(1.,.74+grit-tide*.31,fade);
	}
	float wet=1.-smoothstep(.05,.4,p.y);
	ALBEDO=paint*pattern*(.66-.22*wet);
	ROUGHNESS=.88-.4*wet;
	SPECULAR=.13;
	if(uz && abs(p.x+81.)<5.4 && p.y<4.24){
		vec2 q=vec2(p.x+p.z,p.y);
		float joint=abs(fract(q.y*3.+.013*noise(q*4.))-.5);
		float wash=noise(q*vec2(4.,.78))*.55+noise(q*vec2(11.,1.4))*.45;
		float lime=smoothstep(.57,.84,noise(q*4.)*.4+wash*.6);
		float rust=smoothstep(.6,.81,wash)*smoothstep(2.5,4.2,p.y);
		ALBEDO*=.61+.28*wash+.23*noise(q*23.)+.12*noise(q*.7);
		ALBEDO+=vec3(.17,.148,.11)*lime;
		ALBEDO=mix(ALBEDO,vec3(.24,.098,.045),rust*.55);
		ALBEDO*=1.-.21*smoothstep(.471,.495,joint)*fade;
		ALBEDO*=.67+.33*smoothstep(2.86,3.8,p.y);
	}
	if(uz && abs(p.y-.734)<.002 && p.x> -41.){
		vec2 q=p.xz-vec2(0.,32.);
		float edge=min(abs(q.y-19.5),q.y>22.14 ? abs(q.x-58.5) : 99.);
		float gravel=noise(q*135.)*.38+noise(q*28.)*.32+noise(q*.76)*.30;
		float cracks=1.-smoothstep(.0,.034,abs(noise(q*1.6+noise(q*7.)*.18)-.45));
		float verge=smoothstep(2.24,2.77,edge+gravel*.34);
		float patch=smoothstep(.60,.71,noise(q*vec2(.74,1.3))*.75+gravel*.25);
		ALBEDO=mix(vec3(.175,.17,.169),vec3(.22,.184,.131),verge)*(.41+gravel);
		ALBEDO*=1.-.3*patch-cracks*fade*.24;
		ROUGHNESS=.89-.52*patch;
	}
	if(uz && p.y>2.9 && abs(p.x+81.)>5.5){
		float up=(INV_VIEW_MATRIX*vec4(NORMAL,0.)).y;
		float frost=smoothstep(.52,.81,up)*smoothstep(.27,.65,noise(p.xz*.53)+.14*noise(p.xz*4.));
		ALBEDO=mix(ALBEDO,vec3(.73,.79,.84),.69*frost);
	}
	if(uz && p.y>1. && p.z>56. && fade>.0){
		float board=noise(vec2(p.x*.9+p.z*1.2,p.y*76.));
		ALBEDO*=1.+(board-.5)*.24*fade;
	}
}
