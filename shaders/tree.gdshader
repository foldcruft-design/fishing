shader_type spatial;
render_mode cull_disabled,depth_draw_opaque;
uniform sampler2D foliage : source_color, filter_linear_mipmap;
uniform vec2 tile=vec2(0.0);
uniform float brightness=0.92;
varying vec3 tint;
void vertex(){tint=COLOR.rgb; if(tile.x>.1 && tile.y>.1){VERTEX.y=(VERTEX.y+.5)*mix(.25,1.,smoothstep(1.,2.8,distance(MODEL_MATRIX[3].xz,CAMERA_POSITION_WORLD.xz)))-.5;}}
void fragment(){
	vec4 tex=texture(foliage,tile+clamp(UV,vec2(.008),vec2(.992))*0.5);
	float border=min(min(UV.x,1.-UV.x),min(UV.y,1.-UV.y));
	ALPHA=tex.a*smoothstep(.008,.045,border);
	ALPHA_SCISSOR_THRESHOLD=0.45;
	ALBEDO=tex.rgb*tint*brightness;
	ROUGHNESS=0.96;
	SPECULAR=0.1;
	BACKLIGHT=tex.rgb*0.10;
}
