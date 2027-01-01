shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
void vertex() { float k = 1.0 - UV.y * 2.0; VERTEX.y *= 0.82 + 0.18 * sin(TIME * 61.0 + VERTEX.x * 40.0); }
void fragment() {
	float l = clamp(UV.y * 2.0, 0.0, 1.0);
	l *= smoothstep(0.0, 0.5, abs(dot(normalize(NORMAL), normalize(VIEW))));
	float f = 0.75 + 0.25 * sin(TIME * 90.0 + l * 22.0);
	ALBEDO = mix(vec3(0.05, 0.16, 1.0), vec3(0.65, 0.90, 1.0), l * l) * (0.25 + l * 1.5) * f;
	ALPHA = clamp(l * 1.3, 0.0, 1.0);
}
