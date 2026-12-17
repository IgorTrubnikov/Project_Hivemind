shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float clock;
void fragment(){
	float rim = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.);
	float streak = exp(-abs(dot(NORMAL,VIEW)-.695)*119.);
	float sediment = texture(grain,UV*vec2(3.,1.24)+vec2(0.,clock*.019)).r;
	float air = texture(grain,UV*vec2(15.,4.)+vec2(.17,clock*.46)).r;
	float vapor = pow(2.*abs(UV.y-.5),6.);
	float bubble = smoothstep(.724,.85,air);
	ALBEDO = vec3(.066,.46,.451)*(.31+sediment+vapor)+vec3(.54,.81,.79)*(streak+rim+bubble);
	ALPHA = .20+rim*.78+vapor*.34+streak*.46+bubble*.49;
}
