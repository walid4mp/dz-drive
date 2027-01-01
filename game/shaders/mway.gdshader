shader_type spatial;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
#include "res://shaders/wear.gdshaderinc"
global uniform float wet; global uniform float night;
// UV: x metres right of the middle, y metres along. UV2.x sand blown over the road, UV2.y lamps here
void fragment(){
	vec2 q = UV; float ax = abs(q.x); vec3 c = tarmac(texture(tex,q*0.16).rgb*(0.9+0.2*texture(tex,q*0.021).r),q); float w = max(fwidth(q.x),0.012); float n = texture(wear,q/19.0).b;
	float l = mod(ax-1.4,4.2); c *= 1.0-0.10*smoothstep(0.8,0.0,abs(abs(l-2.1)-0.85)); c *= mix(1.0,0.88,smoothstep(14.1,14.5,ax));
	float tar = max(joint(ax-5.95,q.y,w),max(joint(ax-10.15,q.y+371.0,w),joint(ax-6.35,q.y*1.07+911.0,w)*0.8)); c *= 1.0-0.80*tar;
	float d = step(fract(q.y/13.0),0.42); float m = 0.0; for (int k = 1; k < 3; k++) m = max(m,(1.0-smoothstep(0.11,0.11+w,abs(ax-1.4-4.2*float(k))))*d);
	m = max(m,1.0-smoothstep(0.11,0.11+w,abs(ax-14.0))); float y = 1.0-smoothstep(0.09,0.09+w,abs(ax-1.50)); c = mix(c,vec3(0.90,0.90,0.88),m*(0.74+0.24*n)); c = mix(c,vec3(0.84,0.60,0.12),y*(0.74+0.24*n));
	// steel joint of a concrete slab every 96 m
	float jy = abs(fract(q.y/96.0)-0.5)*96.0; float jw = max(fwidth(q.y),0.008); float js = clamp(0.22/jw,0.0,1.0); c = mix(c,vec3(0.030),(1.0-smoothstep(0.17,0.17+jw,jy))*js*0.9); c = mix(c,vec3(0.34,0.35,0.36),(1.0-smoothstep(0.022,0.022+jw,abs(jy-0.085)))*js*(1.0-UV2.x));
	float s = UV2.x*smoothstep(0.35,0.9,n+0.55*smoothstep(8.0,16.5,ax)+0.20*sin(q.y*0.05+q.x*0.4)); c = mix(c,vec3(0.50,0.30,0.16)*(0.8+0.5*n),clamp(s,0.0,0.92));
	if (night > 0.01) { vec2 lp = vec2(ax-6.0,(fract(q.y/40.0+0.5)-0.5)*40.0); EMISSION = c*vec3(1.0,0.86,0.66)*(exp(-dot(lp,lp)*0.009)*3.4+0.25)*night*UV2.y; }
	ALBEDO = c*mix(1.0,0.74,wet); ROUGHNESS = mix(0.80,0.16,wet*0.9); SPECULAR = mix(0.34,0.75,wet);
}
