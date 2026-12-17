shader_type spatial;
// Continuous tarnish across structural seams. Skin grain stays in object space.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform bool moving;
varying vec3 coord;
varying vec3 object_normal;

void vertex(){
	vec3 wp = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	object_normal = NORMAL;
	coord = moving ? VERTEX : wp;
}

void fragment(){
	vec2 uv = coord.xy+vec2(.57,-.85)*coord.z;
	float soft = texture(grain,uv*.38).r;
	float dust = texture(grain,uv*1.56).r;
	float grooves = texture(grain,uv*vec2(4.9,.57)).r;
	float distress = smoothstep(.34,.62,.43*soft+.36*dust+.21*grooves);
	float grazing = pow(1.-abs(dot(NORMAL,VIEW)),3.);
	vec3 paint = COLOR.rgb;
	float tarnish = moving ? .49+.31*distress : .335+.3*distress;
	paint *= tarnish;
	paint += vec3(.049,.038,.024)*max(0.,soft*1.6-.51);
	paint += vec3(.08,.095,.1)*grazing;
	if(!moving) {
		paint *= smoothstep(-.4,.54,coord.y)*.5+.5;
		paint *= 1.-.70*smoothstep(6.13,6.9,abs(coord.x));
	}
	ALBEDO = paint;
	ROUGHNESS = .35+.37*dust;
	METALLIC = moving?.19:.36;
	SPECULAR = .27;
}
