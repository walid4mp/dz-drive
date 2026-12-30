shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/env.gdshaderinc"
uniform float belt = 0.9;
varying float ly; varying vec3 gp; varying vec3 gn; global uniform float wet;
void vertex(){ ly = VERTEX.y; gp = VERTEX; gn = NORMAL; }
float h21(vec2 q){ q = fract(q*vec2(123.34,345.45)); q += dot(q,q+34.345); return fract(q.x*q.y); }
vec2 drops(vec2 u, float s, float live, float slide){ // offset inside a drop, zero elsewhere
	u *= s; float col = floor(u.x); u.y += TIME*slide*(0.4+h21(vec2(col,3.1))); vec2 id = floor(u); vec2 f = fract(u)-0.5; float r = h21(id); vec2 o = vec2(h21(id+7.3),h21(id+1.7))*0.5-0.25; f = (f-o)*vec2(1.0,0.72); float d = length(f); float a = step(1.0-live,r)*smoothstep(0.23*r+0.05,0.23*r+0.01,d); return f*a*4.0; }
void fragment(){ float nv = clamp(dot(NORMAL,VIEW),0.0,1.0); float fr = 0.11+0.89*pow(1.0-nv,5.0); ALBEDO = vec3(0.004,0.006,0.008); ALPHA = max(clamp(0.24+fr*0.6,0.0,1.0),1.0-smoothstep(belt+0.19,belt+0.30,ly)); if (!FRONT_FACING) ALPHA = 0.10+fr*0.12; ROUGHNESS = 1.0; SPECULAR = 0.0; EMISSION = envmap(NORMAL,VIEW,INV_VIEW_MATRIX,0.4)*vec3(0.86,0.95,1.0)*fr*1.15;
	if (wet > 0.03) { // rain on the panes; the wiper clears the windscreen every 1.5 s
		bool front = gn.z < -0.45; vec2 u = abs(gn.x) > 0.6 ? gp.zy : gp.xy; float live = front ? fract(TIME/1.5)*0.75+0.08 : 0.7; vec2 q = drops(u,26.0,live*wet,0.0)+drops(u+3.7,14.0,(front ? live*0.5 : 0.35)*wet,front ? 0.0 : 0.9); float a = clamp(length(q)*2.4,0.0,1.0);
		EMISSION += vec3(0.62,0.70,0.78)*clamp(0.10*a+max(0.0,-q.y)*0.75,0.0,0.6)*(FRONT_FACING ? 0.8 : 1.0); ALPHA = max(ALPHA,a*0.34); }
}
void light(){
	float nl = clamp(dot(NORMAL,LIGHT),0.0,1.0); vec3 h = normalize(LIGHT+VIEW); float nh = clamp(dot(NORMAL,h),0.0,1.0);
	DIFFUSE_LIGHT += ATTENUATION*LIGHT_COLOR*nl/PI*1.0; SPECULAR_LIGHT += ATTENUATION*LIGHT_COLOR*nl*(pow(nh,900.0)*5.0+pow(nh,60.0)*0.16)*1.0;
}
