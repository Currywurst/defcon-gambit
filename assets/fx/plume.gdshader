shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform vec4 tint : source_color;
uniform float age;
uniform float offset;
uniform bool scorch = false;

float hash(vec2 p) {
	vec3 v = fract(p.xyx * vec3(.1031,.1030,.0973));
	v += dot(v,v.yzx + 33.33);
	return fract((v.x+v.y)*v.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),
		mix(hash(i+vec2(0.,1.)),hash(i+1.),f.x),f.y);
}

void vertex() {
	if (!scorch) {
		float s = length(MODEL_MATRIX[0].xyz);
		MODELVIEW_MATRIX = mat4(vec4(s,0.,0.,0.),vec4(0.,s,0.,0.),vec4(0.,0.,1.,0.),MODELVIEW_MATRIX[3]);
	}
}

void fragment() {
	vec2 p = UV*2.-1.;
	vec2 q = p*3. + offset;
	if (!scorch) { q.y += age*2.; }
	float n = noise(q)*.55 + noise(q*2.7)*.30 + noise(q*6.1)*.15;
	float density = .67 - length(p) + (n-.5)*.64;
	float hot = smoothstep(.0,.48,density+.46-age*3.);
	vec3 flame = mix(tint.rgb*3.,vec3(9.,5.,1.7),hot*hot);
	ALBEDO = scorch ? vec3(.004) : mix(vec3(.035,.041,.05)*(.45+n),flame,hot);
	ALPHA = smoothstep(.0,.36,density) * (1.-smoothstep(.15,1.,age)) * (scorch ? .71 : .68+hot*.32);
}
