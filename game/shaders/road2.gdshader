shader_type spatial;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pav : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
#include "res://shaders/wear.gdshaderinc"
global uniform float wet; global uniform float night;
// UV: x metres from centre, y metres along. UV2: half width, zebra. COLOR: r markings, g type (0 two way, .25 one way, .5 dual, .75 pavement, 1 dirt), b depth rank
// roads and land are draped on the same relief with different triangles, so lower layers are pushed back in depth only
void vertex(){ vec4 v = MODELVIEW_MATRIX*vec4(VERTEX,1.0); float l = max(length(v.xyz),0.1); float k = COLOR.b < 0.01 ? 0.22/l+0.013 : (1.0-COLOR.b)*0.008; vec4 p = PROJECTION_MATRIX*v; vec4 z = PROJECTION_MATRIX*vec4(v.xyz*(1.0+k),1.0); POSITION = v.z < -0.6 ? vec4(p.xy,z.z/z.w*p.w,p.w) : p; }
void fragment(){
	vec2 q = UV; float hw = UV2.x; float ax = abs(q.x); float ty = COLOR.g; vec3 c = texture(tex,q*0.16).rgb*(0.9+0.2*texture(tex,q*0.021).r); float w = max(fwidth(q.x),0.01); float m = 0.0; float rough = 0.85;
	if (ty > 0.9) { c = vec3(0.50,0.41,0.31)*(0.75+0.5*texture(pav,q*0.09).r)*(1.0-0.18*smoothstep(0.7,0.0,abs(ax-0.9))); }
	else if (ty > 0.6) { vec3 t = texture(pav,q*0.42).rgb; c = mix(vec3(dot(t,vec3(0.33))),t,0.30)*vec3(0.80,0.78,0.74); }
	else {
		c = tarmac(c,q); float worn = smoothstep(0.9,0.0,abs(mod(ax,3.4)-1.7)); c *= 1.0-0.10*worn; float d = step(fract(q.y/8.0),0.42);
		m = 1.0-smoothstep(0.06,0.06+w,abs(ax-(hw-0.3)));
		if (ty > 0.4) { float s = (hw-1.4)/3.0; float l = ax-1.4; m = max(m,(1.0-smoothstep(0.07,0.07+w,abs(l-s)))*d); m = max(m,(1.0-smoothstep(0.07,0.07+w,abs(l-2.0*s)))*d); m = max(m,1.0-smoothstep(0.08,0.08+w,abs(ax-1.75))); if (ax < 1.3) { c = vec3(0.62,0.61,0.58)*(0.85+0.3*texture(pav,q*0.2).r); m = 0.0; } }
		else if (ty > 0.15) { if (hw > 3.4) m = max(m,(1.0-smoothstep(0.06,0.06+w,ax))*d); if (hw > 5.0) m = max(m,(1.0-smoothstep(0.06,0.06+w,abs(ax-hw*0.36)))*d)*step(0.06+w*2.0,ax); }
		else m = max(m,(1.0-smoothstep(0.06,0.06+w,ax))*d);
		float yl = ty > 0.15 && ty < 0.4 && hw > 5.0 ? (1.0-smoothstep(0.07,0.07+w,abs(q.x+hw-0.3)))*COLOR.r : 0.0; if (hw > 5.0) c *= 1.0-0.75*joint(ax-hw*0.36-0.35,q.y,w);
		m *= COLOR.r; if (UV2.y > 0.5) m = step(fract(q.x/1.1),0.5)*step(ax,hw-0.5); c = mix(c,vec3(0.86,0.85,0.80),m*(0.68+0.28*texture(wear,q/19.0).b)); c = mix(c,vec3(0.84,0.60,0.12),yl*0.9);
	}
	// street lamps stand every 32 m on main roads: warm pools of light at night
	if (night > 0.01 && COLOR.b > 0.55) { vec2 lp = vec2(ax-hw*0.55,(fract(q.y/32.0+0.5)-0.5)*32.0); EMISSION = c*vec3(1.0,0.72,0.40)*exp(-dot(lp,lp)*0.022)*night*0.85; }
	ALBEDO = c*mix(1.0,0.74,wet); ROUGHNESS = mix(rough,0.16,wet*0.9); SPECULAR = mix(0.3,0.75,wet);
}
