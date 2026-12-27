shader_type spatial;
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
}
