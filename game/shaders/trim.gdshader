shader_type spatial;
#include "res://shaders/env.gdshaderinc"
uniform vec3 rim : source_color = vec3(1.0);
uniform float seat_on = 0.0; uniform vec3 seat : source_color = vec3(0.1); uniform float dash_on = 0.0; uniform vec3 dash : source_color = vec3(0.1);
varying vec3 p; varying vec3 ln;
float near(vec3 a, vec3 b){ return step(distance(a,b),0.02); }
void vertex(){ p = VERTEX; ln = NORMAL; }
float hexa(vec2 u){ u.x *= 1.1547; u.y += mod(floor(u.x),2.0)*0.5; u = abs(mod(u,1.0)-0.5); return abs(max(u.x*1.5+u.y,u.y*2.0)-1.0); }
void fragment(){
	float a = COLOR.a; vec3 c = COLOR.rgb; float ro = 0.85; float me = 0.0;
	if (a < 0.2) { // colours chosen by the player for the seats and the dashboard
		if (seat_on > 0.5) c = mix(c,seat,max(max(near(c,vec3(0.05,0.10,0.26)),near(c,vec3(0.26,0.04,0.05))),max(near(c,vec3(0.33,0.21,0.12)),near(c,vec3(0.085,0.09,0.11)))));
		if (dash_on > 0.5) { c = mix(c,dash*0.55,near(c,vec3(0.050,0.050,0.056))); c = mix(c,dash,near(c,vec3(0.17,0.17,0.18))); }
	}
	if (a > 0.96) { vec2 q = vec2(p.x+p.z*0.5,p.y)*34.0; float d = hexa(q); float w = fwidth(q.x)+fwidth(q.y); float g = (1.0-smoothstep(0.16,0.16+w,d)); g = mix(g,0.3,clamp(w*0.9-0.3,0.0,1.0)); c = mix(vec3(0.002),vec3(0.055),g); ro = 0.45; }
	else if (a > 0.85) { float q = p.y*30.0; float w = fwidth(q); float g = smoothstep(0.5-w,0.5+w,abs(fract(q)-0.5)*2.0); g = mix(g,0.5,clamp(w*1.2-0.4,0.0,1.0)); c = mix(vec3(0.004),vec3(0.16,0.165,0.17),g); ro = 0.28; me = 0.6*g; }
	else if (a > 0.77) { float q = (abs(p.x)+0.0)*21.0; float w = fwidth(q); float g = smoothstep(0.52-w,0.52+w,abs(fract(q)-0.5)*2.0); g = mix(g,0.5,clamp(w*1.2-0.4,0.0,1.0)); c = mix(vec3(0.003),vec3(0.30,0.31,0.33),g); ro = 0.2; me = 0.75*g; }
	else if (a > 0.6) { ro = 0.16; me = 0.92; }
	else if (a > 0.4) { ro = 0.10; me = 0.0; }
	else if (a > 0.2) { ro = 0.42; }
	float nv = clamp(dot(NORMAL,VIEW),0.0,1.0); float gl = clamp(1.0-ro*1.6,0.0,1.0); vec3 f0 = mix(vec3(0.05),c,me); vec3 fr = f0+(1.0-f0)*pow(1.0-nv,5.0); EMISSION = envmap(NORMAL,VIEW,INV_VIEW_MATRIX,1.0+ro*7.0)*fr*gl; ALBEDO = c*(1.0-me*0.8); ROUGHNESS = ro; METALLIC = me*0.3; SPECULAR = 0.25;
}
