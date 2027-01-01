shader_type spatial;
#include "res://shaders/env.gdshaderinc"
uniform vec3 paint : source_color = vec3(0.8,0.05,0.05); uniform vec3 stripe : source_color = vec3(0.02); uniform float stripe_on = 0.0; uniform vec3 checker : source_color = vec3(0.0); uniform float two = 0.0;
uniform float d1 = -0.5; uniform float d2 = 0.65; uniform float d3 = 9.0; uniform float hood = -1.1; uniform float boot = 1.9; uniform float hl = 2.3; uniform float hw = 0.95; uniform float belt = 0.93; uniform float car = 1.0; uniform float dirt = 0.0; uniform float band = 0.0;
uniform sampler2D stk : source_color, filter_linear_mipmap, repeat_disable; uniform vec4 sta = vec4(0.0); uniform vec4 stb = vec4(0.0); uniform vec4 stc = vec4(0.0); // stickers: centre z, centre y, size, cell+1
uniform float tdes = 0.0; uniform vec3 tcol : source_color = vec3(1.0,0.72,0.08);
uniform sampler2D tx : source_color, filter_linear_mipmap, repeat_disable; uniform float tex_on = 0.0;
varying vec3 p; varying vec3 ln;
vec3 stick(vec3 c, vec4 a, vec2 q, float m){ vec2 u = q/max(a.z,0.01)+0.5; vec2 v = clamp(u,0.01,0.99); float i = a.w-1.0; vec4 t = texture(stk,(v+vec2(mod(i,4.0),floor(i/4.0)))/4.0); return mix(c,t.rgb,t.a*m*step(abs(u.x-0.5),0.49)*step(abs(u.y-0.5),0.49)); }
vec3 livery(vec3 c){ // patterns along the sides of a trailer
	float z = p.z+1.55; float y = p.y; float e = 0.0; vec3 k = tcol;
	if (tdes < 1.5) e = step(y,1.92)+step(1.98,y)*step(y,2.04);
	else if (tdes < 2.5) { float h = 1.75+0.42*sin(z*0.62+0.6); e = step(y,h)+step(h+0.07,y)*step(y,h+0.16); }
	else if (tdes < 3.5) { float d = z+y*0.8; e = step(9.6,d)*step(d,11.4)+step(11.9,d)*step(d,12.5)+step(12.9,d)*step(d,13.2); }
	else if (tdes < 4.5) { float s = 0.62; vec2 q = vec2(fract(z/s)-0.5,(y-1.62)/s); float a = max(abs(q.x),abs(q.y)); float b = (abs(q.x)+abs(q.y))*0.7071; float r = min(a,b); float in_ = step(abs(y-1.62),s*0.5); e = in_*(step(r,0.36)-step(r,0.27)+step(r,0.17))+step(abs(abs(y-1.62)-s*0.5-0.04),0.025); }
	else if (tdes < 5.5) { float h = 1.40+0.75*abs(fract(z*0.21)-0.5)*2.0+0.30*abs(fract(z*0.57+0.3)-0.5)*2.0; e = step(y,h)+step(h+0.06,y)*step(y,h+0.12); }
	else { vec2 q = floor(vec2(z,y)/0.24); e = step(3.42,y)*step(y,3.90)*mod(q.x+q.y,2.0); }
	return mix(c,k,clamp(e,0.0,1.0)*step(0.6,abs(ln.x))*step(1.12,y));
}
void vertex(){ p = VERTEX; ln = NORMAL; }
float seam(float d){ float w = max(fwidth(d),0.0008); return (1.0-smoothstep(0.0022,0.0022+w*1.3,abs(d)))*clamp(0.0045/w,0.0,1.0); }
void fragment(){
	float ax = abs(p.x); vec3 c = paint; float body = 1.0-step(0.5,COLOR.g); float l = 0.0; float mk = 1.0;
	if (tex_on > 0.5 && UV.x >= 0.0) { vec4 t = texture(tx,UV); mk = smoothstep(0.55,0.95,t.a); c = mix(t.rgb,paint*pow(t.rgb,vec3(0.4545))*1.25,mk); }
	if (car > 0.5) {
		if (stripe_on > 0.5 && mk > 0.5 && ln.y > 0.25 && ax > 0.07 && ax < 0.27) c = stripe;
		if (body > 0.5) {
			float side = step(0.55,abs(ln.x))*step(0.32,p.y);
			l = max(l,seam(p.z-d1)*side); l = max(l,seam(p.z-d2)*side); if (d3 < 8.0) l = max(l,seam(p.z-d3-(belt-p.y)*-0.30)*side*step(0.55,p.y)); l = max(l,seam(p.y-0.33)*step(d1,p.z)*step(p.z,d3 < 8.0 ? d3-0.2 : d2)*step(0.55,abs(ln.x)));
			float up = step(0.45,ln.y); l = max(l,seam(p.z+hl-0.30-ax*ax*0.22)*up*step(ax,hw*0.80)); l = max(l,seam(ax-hw*0.80-(p.z+hl)*0.01)*step(0.3,ln.y)*step(p.z,hood+0.3)*step(-hl+0.42,p.z)); l = max(l,seam(ax-hw*0.76)*up*step(boot-0.15,p.z)*step(p.z,hl-0.12));
			float fc = p.z-(d3 < 8.0 ? d3+0.30 : d2+0.55); vec2 q = vec2(fc,p.y-belt+0.17); if (p.x > 0.0) l = max(l,seam(length(q)-0.075)*side);
		}
	}
	if (band > 0.5 && stripe_on > 0.5 && abs(ln.x) > 0.6) { float y = p.y-1.02-max(0.0,-p.z-hl*0.2)*0.05; if ((y > 0.0 && y < 0.20) || (y > 0.26 && y < 0.31)) c = stripe; }
	if (tdes > 0.5) c = livery(c);
	if (sta.w > 0.5) c = stick(c,sta,vec2(ln.x > 0.0 ? sta.x-p.z : p.z-sta.x,sta.y-p.y),step(0.5,abs(ln.x)));
	if (stb.w > 0.5) c = stick(c,stb,vec2(ln.x > 0.0 ? stb.x-p.z : p.z-stb.x,stb.y-p.y),step(0.5,abs(ln.x)));
	if (stc.w > 0.5) c = stick(c,stc,vec2(-p.x,stc.x-p.z),step(0.45,ln.y));
	float mud = 0.0; if (dirt > 0.01) { float n = fract(sin(dot(floor(p.zy*42.0),vec2(12.99,78.23)))*43758.5); mud = clamp(dirt*(1.25-p.y*(car > 0.5 ? 0.55 : 0.30))*(0.72+0.28*n)*(0.55+0.45*sin(p.z*3.1)*sin(p.z*1.3+p.y*4.0)+0.25),0.0,0.86); c = mix(c,vec3(0.27,0.20,0.13),mud); }
	float ao = car > 0.5 ? (body > 0.5 ? mix(0.80,1.0,smoothstep(0.10,0.48,p.y)) : mix(0.55,1.0,COLOR.r)) : 1.0; float nv = clamp(dot(NORMAL,VIEW),0.0,1.0); float fr = 0.085+0.915*pow(1.0-nv,5.0); float k = 1.0-l*0.95;
	vec3 sharp = envmap(NORMAL,VIEW,INV_VIEW_MATRIX,2.6); vec3 soft = envmap(NORMAL,VIEW,INV_VIEW_MATRIX,5.0);
	vec3 deep = c*mix(0.62,1.0,nv); ALBEDO = mix(deep*0.72,vec3(0.002),l*0.95)*ao; METALLIC = 0.0; ROUGHNESS = 1.0; SPECULAR = 0.0;
	EMISSION = ((c*0.95+0.045)*soft*0.72+sharp*fr*1.05*(1.0-mud)*mix(0.30,1.0,mk))*ao*k;
}
void light(){
	float nl = clamp(dot(NORMAL,LIGHT),0.0,1.0); vec3 h = normalize(LIGHT+VIEW); float nh = clamp(dot(NORMAL,h),0.0,1.0);
	DIFFUSE_LIGHT += ATTENUATION*LIGHT_COLOR*nl/PI*1.0; SPECULAR_LIGHT += ATTENUATION*LIGHT_COLOR*nl*(pow(nh,900.0)*5.0+pow(nh,60.0)*0.16)*1.0;
}
