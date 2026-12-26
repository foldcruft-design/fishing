shader_type spatial;
render_mode cull_disabled;
uniform sampler2D skin_atlas : source_color, filter_linear_mipmap_anisotropic;
uniform float span=.5;
uniform float phase=0.;
uniform float swim=0.;
uniform bool membrane=false;
void vertex(){
	float x=VERTEX.x/span;
	float flex=pow(clamp(.19-x,0.,1.),2.);
	VERTEX.z+=sin(phase-x*7.)*flex*swim*span;
	if(membrane) VERTEX.z+=sin(phase*1.4+x*6.)*span*.004;
}
void fragment(){
	vec3 skin=textureLod(skin_atlas,UV,0.).rgb;
	if(membrane && min(min(skin.r,skin.g),skin.b)>.85){discard;}
	ALBEDO=skin*.82;
	EMISSION=skin*.16;
	ROUGHNESS=membrane?.46:.31;
	SPECULAR=membrane?.18:.38;
	METALLIC=.075;
	if(!FRONT_FACING) NORMAL=-NORMAL;
}
