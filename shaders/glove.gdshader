shader_type spatial;
render_mode cull_disabled;
varying vec3 p;
varying vec3 n;
uniform bool cupped=false;
uniform bool pinch=false;
void vertex(){p=VERTEX*1000.; n=NORMAL;}
void fragment(){
	float side=pinch?-1.:1.;
	float seam=cupped?-n.y:(n.x*side+n.y*.23);
	float top=smoothstep(.12,.2,seam);
	float thread=sin(p.x*2.9+p.y*2.3)*sin(p.z*3.1-p.y*1.4);
	float leather=.89+.06*sin(p.z*1.25+p.y*.63)+.04*thread;
	vec3 palm=vec3(.255,.207,.158)*leather;
	vec3 fabric=vec3(.109,.151,.183)*(.96+.07*thread);
	vec3 col=mix(palm,fabric,top);
	float crease=abs(seam-.16);
	col*=.64+.36*smoothstep(.01,.08,crease);
	float stitch=(1.-smoothstep(.013,.039,abs(crease-.075)))*step(.15,sin(p.z*1.45+p.y*.66+p.x*.2));
	col=mix(col,vec3(.69,.61,.43),.60*stitch);
	float rib=p.z*.45+p.y*.12;
	float ridge=smoothstep(.15,.55,cos(rib))*top*smoothstep(.22,.6,abs(n.x))*(1.-smoothstep(20.,32.,abs(p.z)));
	col=mix(col,vec3(.067,.093,.106),ridge*.48);
	col*=1.-.24*smoothstep(52.,84.,p.z);
	ALBEDO=col;
	EMISSION=col*.085;
	ROUGHNESS=mix(.72,.86,top);
	SPECULAR=.18;
}
