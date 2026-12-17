shader_type spatial;
render_mode cull_disabled, depth_draw_never;
float hash(vec2 p) {
	return fract(sin(dot(p,vec2(17.73,74.85)))*4634.44);
}
void fragment(){
	vec2 uv = UV-.5;
	float d=length(uv);
	float edge = sin(uv.x*28.)*sin(uv.y*29.)*.05 + hash(floor(UV*48.))*.043;
	float pool = 1.-smoothstep(.19,.26,d+edge);
	float spray = step(.87,hash(floor(uv*18.))) * (1.-smoothstep(.1,.32,length(fract(uv*18.)-.5)));
	ALPHA = max(pool,spray)*.88;
	ALBEDO = mix(vec3(.065,.004,.015),vec3(.31,.012,.021),clamp(d*3.+edge,0.,1.));
	ROUGHNESS = .3+edge;
}
