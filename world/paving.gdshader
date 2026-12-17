shader_type spatial;
// Position, joins and light footprints are all in metres on the combat plane.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform bool chapel;
uniform float clock;

float n(vec2 p) { return texture(grain,p).r; }
float band(float d, float w) {
	return 1. - smoothstep(w,w+.012,abs(d));
}
void fragment(){
	vec2 p = (UV-.5)*vec2(13.1,9.25);
	vec2 a = abs(p);
	if(a.x>6.19||a.y>4.3){discard;}
	float broad = n(p*.082);
	float grit = n(p*.42);
	float dust = n(p*1.87);
	float rag = broad*.56+grit*.31+dust*.13;
	float wet = smoothstep(.41,.61,rag);
	float wear = smoothstep(.42,.64,grit*.55+dust*.45);
	vec2 tile = p/vec2(1.33,1.01);
	if(chapel){tile = mat2(vec2(.82,.82),vec2(-.82,.82))*tile;}
	vec2 q = abs(fract(tile)-.5);
	float edge = .5-max(q.x,q.y);
	float joint = band(edge,.002);
	float rim = band(edge-.016,.002);
	float square = n(floor(tile)*.231);
	float dist = length(p);
	float theta = atan(p.y,p.x);
	float fleck = smoothstep(.43,.61,dust);
	float rough = (.43+rag*1.1+square*.22+fleck*.18);
	vec3 stone = (chapel? vec3(.163,.146,.134):vec3(.133,.153,.156))*rough;
	stone *= 1.-.62*joint-.18*band(edge,.032);
	stone += vec3(.09)*rim*wear;
	stone *= mix(1.,.71,wet);
	// Inlaid grooves, engraved division marks and interrupted safety paint.
	float marks = 0.;
	float drain = min(abs(a.x-5.23),abs(a.y-3.58));
	if (!chapel) {
		float bolt = length(q-.453);
		stone *= 1.-.73*band(bolt,.011);
		stone += vec3(.11)*band(bolt-.018,.002);
		// Half of a stencilled vertebral seal, mirrored through the hatch.
		vec2 u = vec2(a.x,p.y+.44);
		float socket = length(vec2(u.x,u.y*1.22));
		float sigil = band(socket-.59,.028)*step(-.09,u.y);
		sigil += band(socket-.66,.015)*step(u.y,-.12);
		sigil += band(u.x+abs(u.y)*.59-.182,.026)*step(abs(u.y),.304);
		sigil += band(u.x,.019)*step(.58,abs(u.y))*step(abs(u.y),1.22);
		float rib = floor((u.y-u.x*.45+.20)*5.);
		float cut = abs(fract((u.y-u.x*.45+.20)*5.)-.5);
		sigil += band(cut,.076)*step(3.,rib)*step(rib,7.)*step(.085,u.x)*step(u.x,1.25-rib*.133);
		sigil += band(u.y+.26-u.x*.43,.02)*step(.63,u.x)*step(u.x,1.46);
		stone += vec3(.125,.112,.079)*min(1.,sigil)*wear;
		float dash = step(.48,fract((p.x+p.y)*2.15));
		marks = band(drain-.22,.014)+band(drain-.158,.035)*dash;
		marks += band(dist-2.23,.01)+band(dist-2.36,.009);
		marks += band(dist-2.30,.03)*band(fract(theta*15.278)-.5,.046);
		marks += band(a.x,.014)*band(a.y-2.23,.31)+band(a.y,.014)*band(a.x-2.23,.31);
		stone += vec3(.14,.124,.087)*marks*wear;
	} else {
		float polar = fract(theta*3.81972+.5)-.5;
		float rose = abs(length(vec2(dist*cos(polar*1.5)-1.12,dist*sin(polar*1.5)))-1.46);
		marks = band(rose,.016)+band(dist-2.76,.02)+band(dist-2.87,.01)+band(dist-.81,.013);
		marks += band(dist-2.81,.04)*band(polar,.065);
		stone += marks*vec3(.25,.17,.088)*(.3+.7*wear);
	}
	float bars = smoothstep(.11,.28,abs(fract((p.x+p.y)*8.)-.5));
	stone *= 1.-band(drain,.112)*(.38+.57*bars);
	stone += vec3(.13,.116,.091)*band(drain-.115,.009);
	// Layered runoff breaks vertical reflections beneath each wall light.
	float ripple = n(p*vec2(.45,1.8)+vec2(0.,clock*.015));
	float smear = (ripple-.5)*1.1+(grit-.5)*.71;
	float back = p.y+4.;
	float lamp = exp(-abs(a.x-2.82+smear)*3.4-back*.57);
	float gate = exp(-abs(p.x+smear*.6)*4.1-back*.94);
	float side = exp(-max(0.,5.8-a.x)*1.74-abs(sin((p.y+.24)*1.27)+smear)*2.9);
	vec3 flame = chapel? vec3(1.,.52,.17):vec3(1.,.25,.07);
	vec3 spill = lamp*(chapel?vec3(.64,.73,.97):vec3(.58,.82,.86))+flame*(gate+side);
	float occlusion = smoothstep(.0,.93,min(5.94-a.x,4.16-a.y));
	// Fan of window light cut by the overhead ironwork.
	float window_x = p.x+.44*p.y;
	float window = exp(-.48*pow(abs(window_x-.6),2.));
	float grille = smoothstep(.056,.157,abs(fract(window_x*1.42)-.5));
	float key = window*(.46+.54*grille);
	ALBEDO = stone*(.36+.64*occlusion)*(.81+.48*key);
	EMISSION = spill*(.13+wet*.47+smoothstep(.53,.67,ripple)*.31)*(1.-joint*.58);
	EMISSION += vec3(.036,.052,.058)*key*(.4+wet);
	ROUGHNESS = mix(.87,.38,wet);
	METALLIC = .17;
	SPECULAR = .27;
	NORMAL_MAP = vec3(.5+(grit-.5)*.16,.5+(dust-.5)*.26,1.);
}
