shader_type spatial;
render_mode cull_disabled;
varying vec3 p;
varying vec3 n;
uniform bool cupped=false;
void vertex(){p=VERTEX*1000.; n=NORMAL;}
void fragment(){
	float panel=cupped? -n.y : n.x;
	float seam=abs(panel-.32);
	float weave=sin(p.x*3.1+p.y*2.8)*sin(p.z*3.7-p.y*.8);
	float strap=smoothstep(69.,70.,p.z)*(1.-smoothstep(91.,92.,p.z));
	vec3 rubber=vec3(.115,.135,.141);
	vec3 shell=vec3(.235,.314,.295);
	vec3 col=mix(rubber,shell,smoothstep(.29,.34,panel));
	col=mix(col,rubber,strap);
	float piping=1.-smoothstep(.65,1.4,abs(p.z-87.));
	float stitching=(1.-smoothstep(.012,.036,seam))*step(0.,sin(p.z*1.1+p.x*.39));
	col=mix(col,vec3(.85,.55,.22),piping*.76+stitching*.48);
	EMISSION=col*.103;
	ALBEDO=col*(1.+.065*weave);
	ROUGHNESS=.76-.21*strap;
	SPECULAR=.26;
}
