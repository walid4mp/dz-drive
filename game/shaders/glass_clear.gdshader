shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/env.gdshaderinc"
uniform float belt = 0.9;
varying float ly;
void vertex(){ ly = VERTEX.y; }
void fragment(){ float nv = clamp(dot(NORMAL,VIEW),0.0,1.0); float fr = 0.11+0.89*pow(1.0-nv,5.0); ALBEDO = vec3(0.004,0.006,0.008); ALPHA = max(clamp(0.24+fr*0.6,0.0,1.0),1.0-smoothstep(belt+0.19,belt+0.30,ly)); if (!FRONT_FACING) ALPHA = 0.10+fr*0.12; ROUGHNESS = 1.0; SPECULAR = 0.0; EMISSION = envmap(NORMAL,VIEW,INV_VIEW_MATRIX,0.4)*vec3(0.86,0.95,1.0)*fr*1.15; }
void light(){
	float nl = clamp(dot(NORMAL,LIGHT),0.0,1.0); vec3 h = normalize(LIGHT+VIEW); float nh = clamp(dot(NORMAL,h),0.0,1.0);
	DIFFUSE_LIGHT += ATTENUATION*LIGHT_COLOR*nl/PI*1.0; SPECULAR_LIGHT += ATTENUATION*LIGHT_COLOR*nl*(pow(nh,900.0)*5.0+pow(nh,60.0)*0.16)*1.0;
}
