shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene : hint_screen_texture, filter_linear;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float bond = 0.0;
uniform float clock = 0.0;
uniform bool indoor;

void fragment(){
	vec2 p = SCREEN_UV-.5;
	vec3 color = texture(scene,SCREEN_UV).rgb;
	float v = dot(color,vec3(.27,.63,.1));
	vec3 graded = mix(vec3(v),color,.79);
	graded *= mix(vec3(.82,.995,1.03),vec3(1.12,1.045,.953),smoothstep(.115,.68,v));
	float edge = smoothstep(.065,.44,dot(p,p));
	float mist = texture(grain,p*vec2(1.17,2.9)+vec2(.026,-.011)*clock).r;
	float haze = texture(grain,p*vec2(3.42,4.9)+clock*.014).r;
	float x = p.x + SCREEN_UV.y*.132;
	float rays = texture(grain,vec2(x*4.,clock*.009)).r;
	float shaft = pow(max(.0,rays*1.38-.44),2.) * (1.-SCREEN_UV.y);
	float plume = exp(-abs(p.y+(indoor?-.075:.264)+.15*(mist-.5))*8.);
	float contrast = indoor ? 1.04 : .94;
	graded = max(graded*contrast-.028,vec3(0.));
	if(!indoor) {
		float shade = smoothstep(.36,.51,abs(p.x))+.42*smoothstep(.28,.42,abs(p.y));
		graded *= 1.-.36*shade;
		float width = abs(abs(p.x+.146*p.y)-.259);
		float lit = exp(-width*17.-SCREEN_UV.y*2.);
		graded += vec3(.46,.66,.72)*lit*(.14+.31*mist);
	}

	graded += vec3(.59,.748,.81)*(.54*shaft+.23*plume)*(.27+.82*mist)*haze;
	graded *= 1.-.56*edge;
	graded += bond*edge*vec3(.14,.008,.006)*mist;
	float dust = fract(52.982 * fract(dot(floor(FRAGCOORD.xy),vec2(.06711,.00583)) + floor(clock*12.)*.013));
	COLOR = vec4(graded+vec3(.012,.015,.018)+(dust-.5)*.027,1.);
}
