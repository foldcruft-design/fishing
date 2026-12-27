shader_type canvas_item;
uniform vec2 tile=vec2(0.);
uniform bool landed=false;
void fragment(){
	vec3 paint=texture(TEXTURE,(tile+vec2(.01,.015)+UV*vec2(.98,.97))/vec2(2.,3.)).rgb;
	float mask=1.-smoothstep(.825,.978,min(min(paint.r,paint.g),paint.b));
	COLOR=vec4(landed?paint:vec3(.34,.45,.44),mask);
}
