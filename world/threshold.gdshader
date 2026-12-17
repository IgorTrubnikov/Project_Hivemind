shader_type spatial;
render_mode unshaded;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float clock;
uniform bool ground;
void fragment() {
	vec2 p = UV-.5;
	float t = clock*.018;
	if(ground) {
		vec2 m = p*17.;
		float stain = texture(grain,m*vec2(.17,.84)).r;
		float sparkle = texture(grain,m*vec2(.83,3.09)).r;
		float x = m.x+(stain-.5)*1.87+(sparkle-.5)*.77;
		float fade = clamp(1.-abs(m.y)*.17,0.,1.);
		float split = smoothstep(.01,.035,abs(fract(m.x*.84)-.5));
		vec3 spill = vec3(.89,.089,.026)*exp(-abs(x)*2.);
		spill += vec3(1.,.53,.14)*exp(-abs(x+3.95)*2.);
		spill += vec3(.21,.66,.69)*exp(-abs(x-3.95)*2.);
		ALBEDO = (vec3(.084,.102,.108)*stain+spill*pow(sparkle,2.)*fade)*split;
	} else {
		float r = length(p);
		float a = atan(p.y,p.x);
		float dust = texture(grain,p*2.+vec2(t,-t)).r;
		float smoke = texture(grain,p*vec2(3.,1.6)-vec2(t*.73,t)).r;
		float rim = exp(-abs(r-.409)*51.);
		float fire = exp(-abs(r-.4)*8.)*smoothstep(.02,.85,smoke*.61+dust*.35);
		float veins = texture(grain,vec2(a*1.2,r*.3-t)).r;
		vec3 ember = vec3(.86,.137,.031)*fire*(.73+.52*veins);
		ember += vec3(1.,.56,.23)*rim*(.76+veins*.81);
		ember += vec3(.87,.12,.05)*exp(-abs(p.x)*48.)*smoothstep(.18,.4,r);
		ALBEDO = (ember+vec3(.082,.032,.025))*(1.-smoothstep(.455,.498,r));
	}
}
