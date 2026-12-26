shader_type spatial;
render_mode cull_disabled;
uniform sampler2D skin_atlas : source_color, filter_linear_mipmap;
uniform vec4 species_color : source_color=vec4(0.65,0.70,0.62,1.0);
uniform float body_height=0.15;
uniform float swim=0.0;
uniform int species_id=0;
uniform float phase=0.0;
uniform float length=0.5;
uniform float is_fin=0.0;
uniform vec4 fin_color : source_color=vec4(0.35,0.2,0.12,1.0);
varying vec3 local_p;
void vertex(){
	local_p=VERTEX;
	float x=VERTEX.x/max(length,0.1);
	float wave=pow(clamp(-x+0.12,0.0,1.0),2.0);
	VERTEX.z+=sin(phase-x*7.0)*wave*swim*length;
}
void fragment(){
	float h=clamp(local_p.y/max(body_height,0.01)*0.5+0.5,0.0,1.0);
	float x=local_p.x/max(length,0.1);
	if(is_fin>0.5){
		float ray=pow(max(0.0,sin(UV.x*86.0)),7.0);
		float edge=smoothstep(0.0,0.18,UV.y)*(1.0-smoothstep(0.82,1.0,UV.y));
		ALBEDO=fin_color.rgb*(0.62+0.34*edge+ray*0.18);
		ROUGHNESS=0.55;
		SPECULAR=0.40;
	}else{
		vec2 repeat_uv=fract(vec2(UV.x*1.8,UV.y*1.35));
		vec3 scales=texture(skin_atlas,vec2(0.506)+repeat_uv*0.486).rgb;
		float face=smoothstep(0.24,0.42,x);
		vec3 silver=mix(vec3(0.65,0.67,0.62),species_color.rgb,0.53);
		vec3 flank=mix(silver*vec3(0.94,0.94,0.90),species_color.rgb*vec3(0.29,0.35,0.30),smoothstep(0.50,0.98,h));
		vec3 col=flank*(0.31+scales*1.13);
		col=mix(col,flank*vec3(0.95,0.96,0.89),face*0.84);
		col*=1.0-0.18*(1.0-smoothstep(0.001,0.018,abs(local_p.y-max(body_height,0.01)*0.08)))*(1.0-face);
		float bars=sin(43.*x+1.6*h+sin(25.*x)*.36);
		if(species_id==0 || species_id==2){
			col*=1.-smoothstep(.15,.83,bars)*smoothstep(.25,.75,h)*.70*(1.-face);
			col=mix(col,vec3(.86,.76,.51),.21*(1.-h));
		}
		if(species_id==1){
			vec2 cells=vec2(x*35.+h*1.4,h*8.);
			cells.x+=mod(floor(cells.y),2.)*.5;
			col=mix(col,vec3(.78,.76,.39),.52*(1.-smoothstep(.16,.29,distance(fract(cells),vec2(.5))))*(1.-face)*smoothstep(.08,.38,h));
		}
		ALBEDO=col*.79;
		METALLIC=0.10;
		ROUGHNESS=0.42;
		SPECULAR=0.43;
	}
}
