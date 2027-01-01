shader_type spatial;
#include "res://shaders/env.gdshaderinc"
uniform float brake = 0.0; uniform float lights = 1.0; uniform float indl = 0.0; uniform float indr = 0.0;
uniform sampler2D tx : source_color, filter_linear_mipmap, repeat_disable; uniform float tex_on = 0.0;
varying float lx;
void vertex(){ lx = VERTEX.x; }
void fragment(){
	float a = COLOR.a; vec3 c = COLOR.rgb; vec3 e = vec3(0.0); if (tex_on > 0.5 && UV.x >= 0.0) { c *= texture(tx,UV).rgb; if (a < 0.3) c = min(c*1.7,vec3(1.0)); }
	if (a > 0.9) { float d = tex_on > 0.5 ? 0.16 : 0.7; e = c*(d+lights*1.2); ALBEDO = c*0.6; }
	else if (a > 0.6) { e = c*1.7; ALBEDO = c*0.7; }
	else if (a > 0.4) { e = c*(1.35+brake*2.2); ALBEDO = c*0.5; }
	else if (a > 0.2) { e = c*(0.55+brake*2.4); ALBEDO = c*0.45; }
	else if (a > 0.05) { e = c*0.10; ALBEDO = c*0.25; }
	else { e = c*(0.12+2.6*(lx < 0.0 ? indl : indr)); ALBEDO = c*0.6; }
	float fr = 0.06+0.94*pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),5.0); float red = step(a,0.55); EMISSION = e+envmap(NORMAL,VIEW,INV_VIEW_MATRIX,0.5)*fr*mix(1.0,0.35,red); ROUGHNESS = mix(0.08,0.35,red); SPECULAR = mix(0.7,0.15,red);
}
