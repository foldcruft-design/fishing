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
	float grain=sin(dot(floor(p*1.5),vec3(19.2,32.4,11.3)));
	float leather=.98+.034*grain+.03*thread;
	vec3 palm=vec3(.235,.228,.208)*leather;
	vec3 fabric=vec3(.089,.138,.169)*(.96+.07*thread);
	vec3 col=mix(palm,fabric,top);
	float crease=abs(seam-.16);
	col*=.64+.36*smoothstep(.01,.08,crease);
	float stitch=(1.-smoothstep(.02,.068,abs(crease-.085)))*step(.15,sin(p.z*1.45+p.y*.66+p.x*.2));
	col=mix(col,vec3(.5,.46,.39),.30*stitch);
	float rib=p.z*.45+p.y*.12;
	float ridge=smoothstep(.15,.55,cos(rib))*top*smoothstep(.22,.6,abs(n.x))*(1.-smoothstep(20.,32.,abs(p.z)));
	col=mix(col,vec3(.067,.093,.106),ridge*.48);
	if(!pinch && !cupped){
		vec2 thumb=vec2((p.z-2.)*.026,(p.x-18.-.3*p.z)*.076);
		float edge=length(thumb);
		float pad=(1.-smoothstep(.85,1.,edge))*smoothstep(15.,23.,p.y);
		col=mix(col,vec3(.074,.10,.118)*(1.+thread*.06),pad);
		col+=vec3(.14,.122,.096)*pad*smoothstep(.71,.81,edge);
		// Separate the padded back from the four curling finger sections.
		float back=smoothstep(8.,18.,p.x)*smoothstep(12.,38.,p.z);
		col=mix(col,fabric*.84,back*.79);
	}
	col*=1.-.24*smoothstep(52.,84.,p.z);
	ALBEDO=col;
	EMISSION=col*.085;
	ROUGHNESS=mix(.72,.86,top);
	SPECULAR=.18;
}
