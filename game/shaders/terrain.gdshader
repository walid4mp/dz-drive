shader_type spatial;
uniform sampler2D grass : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D sand : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D rock : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0);
varying vec3 w;
void vertex(){ w = VERTEX; }
void fragment(){
	vec2 q = w.xz; vec3 g = texture(grass,q*0.11).rgb*0.55+texture(grass,q*0.013).rgb*0.5;
	vec3 s = texture(sand,q*0.07).rgb*0.6+texture(sand,q*0.009).rgb*0.4; vec3 r = texture(rock,q*0.05+w.y*0.04).rgb*0.6+texture(rock,q*0.011).rgb*0.4;
	vec3 c = mix(s,g,COLOR.g); c = mix(c,r,COLOR.r); ALBEDO = c*tint; ROUGHNESS = 0.95; SPECULAR = 0.1;
}
