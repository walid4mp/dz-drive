shader_type spatial;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
#include "res://shaders/wear.gdshaderinc"
// UV: x = metres from centre, y = metres along. UV2.x = half width. COLOR.r = zebra, COLOR.g = boulevard
void fragment(){
	vec2 q = UV; float hw = UV2.x; float ax = abs(q.x);
	vec3 c = texture(tex,q*0.16).rgb*(0.9+0.2*texture(tex,q*0.021).r);
	c = tarmac(c,q); float worn = smoothstep(0.9,0.0,abs(mod(ax,3.4)-1.7)); c *= 1.0-0.10*worn;
	float w = max(fwidth(q.x),0.01); float m = 0.0;
	m = max(m,1.0-smoothstep(0.07,0.07+w,abs(ax-(hw-0.35))));
	if (COLOR.g > 0.5) { m = max(m,(1.0-smoothstep(0.06,0.06+w,abs(ax-5.7)))*step(fract(q.y/7.0),0.45)); }
	else { m = max(m,(1.0-smoothstep(0.06,0.06+w,abs(ax)))*step(fract(q.y/7.0),0.45)); }
	if (COLOR.r > 0.5) m = step(fract(q.x/1.1),0.5)*step(ax,hw-0.5);
	ALBEDO = mix(c,vec3(0.86,0.85,0.80),m*0.85); ROUGHNESS = 0.82; SPECULAR = 0.35;
}
