shader_type spatial;
uniform bool pad=false;
varying vec3 local;
varying vec3 p;
varying float variant;
float hash(vec2 v){return fract(sin(dot(v,vec2(23.159,89.477)))*42341.437);}
float noise(vec2 v){
	vec2 i=floor(v);
	vec2 f=fract(v);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),f.x),f.y);
}
void vertex(){
	local=VERTEX;
	variant=hash(MODEL_MATRIX[3].xz);
	if(pad){
		VERTEX.y+=.004*sin(TIME*1.6+variant*21.+VERTEX.x*14.);
	}else{
		vec3 v=VERTEX;
		VERTEX*=.80+.35*noise(v.xz*4.4+variant*34.)+.07*noise(v.xy*16.);
		VERTEX.y=min(VERTEX.y,.24+variant*.2); VERTEX.y+=v.z*(variant-.5)*.51;
		VERTEX.x+=v.y*.21;
	}
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	if(pad){
		vec2 q=local.xz/.12;
		if(q.x>0. && abs(q.y)<q.x*.28){discard;}
		float u=atan(q.y,q.x);
		float vein=pow(abs(cos(u*7.+length(q)*.63)),27.)*.23;
		ALBEDO=mix(vec3(.095,.21,.091),vec3(.29,.43,.117),variant)*(.71+vein+.17*noise(q*5.)+.13*length(q));
		ROUGHNESS=.42;
	}else{
		float v=noise(p.xz*19.+p.y*4.)*.52+noise(p.xy*93.)*.25+noise(p.xz*239.)*.23;
		float wet=1.-smoothstep(.025,.076,p.y);
		ALBEDO=mix(vec3(.23,.216,.19),vec3(.38,.37,.31),variant)*(.34+v*.78)*(1.-wet*.44);
		float vein=smoothstep(.945,.989,abs(sin(p.y*49.+p.x*7.+noise(p.xz*4.)*2.))); ALBEDO*=.86+vein*.22; ALBEDO=mix(ALBEDO,vec3(.101,.122,.049),smoothstep(.59,.82,noise(p.xz*7.))*.67*(1.-wet)); ROUGHNESS=.89-.52*wet;
		SPECULAR=.29;
	}
}
