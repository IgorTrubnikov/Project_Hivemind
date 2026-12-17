shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene : hint_screen_texture, filter_linear;
uniform float bond = 0.0;
uniform float clock = 0.0;

float noise(vec2 pos) {
	vec2 a = floor(pos);
	vec2 f = smoothstep(vec2(0.),vec2(1.),fract(pos));
	vec4 s = vec4(0.,1.,51.,52.)+a.x+a.y*51.;
	vec4 v = fract(sin(s)*3842.33);
	return mix(mix(v.x,v.y,f.x),mix(v.z,v.w,f.x),f.y);
}

void fragment(){
	vec2 p = SCREEN_UV - 0.5;
	vec3 base = textureLod(scene, SCREEN_UV, 0.0).rgb;
	float value = dot(base,vec3(.24,.68,.08));
	vec3 cold = vec3(.84,.975,1.045);
	vec3 light = vec3(1.18,1.10,.99);
	vec3 graded = mix(vec3(value),base,.91)*mix(cold,light,smoothstep(.09,.5,value));
	graded = max(vec3(0.),graded * 1.12 - .024);
	float edge = smoothstep(.088,.375,dot(p,p));
	float dust = fract(52.982 * fract(dot(floor(FRAGCOORD.xy),vec2(.06711,.00583)) + floor(TIME*14.)*.013));
	vec2 uv = vec2(p.x*5.0+clock*.11,p.y*7.);
	float mist = noise(uv)*.58 + noise(uv*2.4-clock*.097)*.42;
	float x = p.x+SCREEN_UV.y*.164;
	float rays = smoothstep(.62,.99,noise(vec2(x*15.,clock*.1))) * (1.-SCREEN_UV.y);
	graded += (.025+.095*edge)*vec3(.53,.7,.81)*mist + vec3(.65,.79,.88)*rays*(.08+.12*mist);
	graded *= 1.-.64*edge;
	graded += bond*edge*vec3(.18,.012,.014)*mist;
	COLOR = vec4(graded + vec3(.004,.006,.011) + (dust-.5)*.023,1.);
}
