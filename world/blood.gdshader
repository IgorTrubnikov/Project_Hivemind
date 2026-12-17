shader_type spatial;
render_mode cull_disabled, depth_draw_never;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec2 offset;
void vertex(){
	offset = MODEL_MATRIX[3].xz;
}
void fragment(){
	vec2 uv = UV-.5;
	float a = texture(grain,uv*.96+offset).r;
	float b = texture(grain,uv*4.21-offset).r;
	float d = length(uv*vec2(.92,1.1))+.42*(a-.5)+.23*(b-.5);
	float pool = 1.-smoothstep(.16,.22,d);
	float spray = smoothstep(.61,.72,b)*smoothstep(.48,.68,a);
	ALPHA = max(pool,spray)*.91*(1.-smoothstep(.32,.48,length(uv)));
	ALBEDO = mix(vec3(.044,.008,.012),vec3(.36,.022,.014),clamp(d*3.+a-.26,0.,1.));
	ROUGHNESS = .28+b*.31;
}
