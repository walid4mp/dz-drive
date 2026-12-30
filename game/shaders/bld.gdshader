shader_type spatial;
render_mode cull_disabled;
uniform sampler2DArray fac : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float white = 0.0; global uniform float night; global uniform float wet;
// UV texture coordinates, UV2.x layer, UV2.y seed, COLOR tint
void fragment(){
	vec4 t = texture(fac,vec3(UV,UV2.x)); float win = clamp((1.0-t.a)*2.0,0.0,1.0); ALBEDO = t.rgb*mix(COLOR.rgb,vec3(1.0),win*0.9)*mix(1.0,0.8,wet); ROUGHNESS = mix(0.9,0.12,win); SPECULAR = mix(0.2,0.9,win);
	if (UV2.x < 1.5 || abs(UV2.x-6.0) < 0.5) { float g = dot(ALBEDO,vec3(0.3,0.5,0.2)); ALBEDO = mix(ALBEDO,vec3(1.0,0.98,0.94)*min(1.0,g*1.35),white*(1.0-win)); } // Algiers the White
	vec2 c = floor(UV*2.0); float h = fract(sin(dot(c+UV2.y*17.0,vec2(12.9898,78.233)))*43758.5453); float lit = UV2.x > 7.5 && UV2.x < 10.5 ? 0.9 : step(0.52,h)*(0.5+0.5*fract(h*7.0)); EMISSION = win*lit*night*mix(vec3(1.0,0.72,0.38),vec3(0.85,0.92,1.0),step(0.9,fract(h*13.0)))*0.85;
}
