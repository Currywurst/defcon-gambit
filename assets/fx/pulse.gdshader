shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add;

uniform vec4 tint : source_color;
uniform float age = 0.0;
uniform bool ground = false;

void vertex() {
	if (!ground) {
		MODELVIEW_MATRIX = mat4(vec4(length(MODEL_MATRIX[0].xyz),0.,0.,0.),
			vec4(0.,length(MODEL_MATRIX[1].xyz),0.,0.), vec4(0.,0.,1.,0.), MODELVIEW_MATRIX[3]);
	}
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float intensity;
	if (ground) {
		float d = abs(r - .89);
		float edge = max(.012, fwidth(r));
		intensity = 3.0 * exp(-d / edge) + .55 * exp(-d * 14.0);
		intensity += .72 * exp(-abs(r - .71) * 55.0);
		intensity *= 1.0 - smoothstep(.93,1.,r);
	} else {
		intensity = 4.0 * exp(-r*9.) + 1.4 * exp(-abs(p.y)*64.-abs(p.x)*4.);
		intensity *= 1.0 - smoothstep(.65,1.,r);
	}
	ALBEDO = tint.rgb * intensity;
	ALPHA = (1.0-age)*(1.0-age);
}
