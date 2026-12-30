shader_type spatial;
uniform sampler2D grass : source_color, filter_linear_mipmap, repeat_enable; uniform sampler2D sand : source_color, filter_linear_mipmap, repeat_enable; uniform sampler2D rock : source_color, filter_linear_mipmap, repeat_enable; uniform sampler2D pav : source_color, filter_linear_mipmap, repeat_enable;
global uniform float wet; varying vec3 w;
void vertex(){ w = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; vec4 v = MODELVIEW_MATRIX*vec4(VERTEX,1.0); vec4 p = PROJECTION_MATRIX*v; vec4 z = PROJECTION_MATRIX*vec4(v.xyz*(1.0+0.8/max(length(v.xyz),0.1)+0.032),1.0); POSITION = v.z < -0.6 ? vec4(p.xy,z.z/z.w*p.w,p.w) : p; }
// COLOR: rgb ground tint, a: texture 0 earth, .33 grass, .66 rock, 1 concrete
void fragment(){
	vec2 q = mod(w.xz,1000.0); vec3 s = texture(sand,q*0.07).rgb*0.6+texture(sand,q*0.009).rgb*0.4; vec3 g = texture(grass,q*0.11).rgb*0.6+texture(grass,q*0.013).rgb*0.5; vec3 r = texture(rock,q*0.05+w.y*0.04).rgb*0.6+texture(rock,q*0.011).rgb*0.4; vec3 p = texture(pav,q*0.16).rgb;
	float a = COLOR.a*3.0; vec3 c = mix(s,g,clamp(a,0.0,1.0)); c = mix(c,r,clamp(a-1.0,0.0,1.0)); c = mix(c,p,clamp(a-2.0,0.0,1.0)); float l = dot(c,vec3(0.3,0.59,0.11)); ALBEDO = mix(vec3(l),c,0.25)*COLOR.rgb*2.0*mix(1.0,0.72,wet); ROUGHNESS = 0.95; SPECULAR = 0.1;
}
