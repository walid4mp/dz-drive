shader_type sky;
// the sky dome: big soft clouds (tex/clouds.png: cover, sunlight, depth) coloured for day, golden hour, dust, rain and night
uniform sampler2D clouds : filter_linear, repeat_enable;
uniform float gold = 0.0; uniform float dusk = 0.0; uniform float dust = 0.0; uniform float nightf = 0.0; uniform float rain = 0.0; uniform float cover = 1.0; uniform float clear = 0.0; uniform sampler2D wisps : filter_linear_mipmap, repeat_enable;
uniform vec3 sund = vec3(0.4,0.6,0.5);
float h1(vec2 p){ return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453); }
void sky(){
	vec3 d = EYEDIR; float y = max(d.y,0.0); float e = asin(clamp(y,0.0,1.0))/1.5707963;
	vec3 zen = mix(mix(vec3(0.115,0.300,0.640),vec3(0.150,0.290,0.520),gold),vec3(0.40,0.33,0.31),dust); vec3 hor = mix(mix(vec3(0.480,0.700,0.860),vec3(0.850,0.690,0.420),gold),vec3(0.62,0.43,0.30),dust);
	hor = mix(hor,vec3(0.95,0.42,0.16),dusk*0.8); zen = mix(zen,vec3(0.14,0.17,0.36),dusk*0.7);
	float cl = clear*(1.0-dusk*0.6); zen = mix(zen,vec3(0.072,0.300,0.610),cl*(1.0-gold)*(1.0-dust)); hor = mix(hor,vec3(0.700,0.835,0.900),cl*(1.0-gold)*(1.0-dust)*(1.0-dusk));
	vec3 s = mix(hor,zen,pow(clamp(e*2.0,0.0,1.0),0.62));
	float sd = max(dot(d,normalize(sund)),0.0); vec3 sc = mix(vec3(1.0,0.96,0.86),vec3(1.0,0.72,0.38),max(gold,dusk)); s += sc*(pow(sd,900.0)*6.0+pow(sd,40.0)*0.22+pow(sd,6.0)*0.10)*(1.0-rain);
	vec4 t = textureLod(clouds,vec2(atan(d.x,-d.z)*0.15915494+0.5,1.0-pow(e,0.625)),0.0); float a = clamp(pow(t.r,mix(0.62,0.40,gold))*1.08,0.0,1.0)*cover*step(0.0,d.y)*(1.0-cl);
	vec3 lo = mix(mix(vec3(0.300,0.365,0.500),vec3(0.700,0.560,0.420),gold),vec3(0.42,0.31,0.27),dust); vec3 hi = mix(mix(vec3(1.0,0.965,0.900),vec3(1.0,0.880,0.660),gold),vec3(0.80,0.60,0.47),dust); hi = mix(hi,vec3(1.0,0.55,0.30),dusk*0.8); lo = mix(lo,vec3(0.36,0.25,0.33),dusk*0.7);
	vec3 c = mix(lo,hi,smoothstep(0.05,0.80,t.g+0.22*(1.0-t.b))); c += sc*pow(sd,5.0)*(1.0-t.b)*0.22; s = mix(s,mix(c,hor,smoothstep(0.16,0.0,e)*0.75),a);
	vec2 wp = d.xz/(d.y+0.16); float ws = textureLod(wisps,wp*vec2(0.10,0.15)+0.13,0.0).r*0.75+textureLod(wisps,wp.yx*0.23,0.0).r*0.35; s = mix(s,mix(hi,hor,0.25),clamp(ws*1.15-0.18,0.0,0.80)*cl*smoothstep(0.02,0.22,d.y)*(1.0-rain));
	s = mix(s,vec3(0.30,0.34,0.40)*(0.75+0.45*t.g*t.r),rain*0.92);
	vec3 n = mix(vec3(0.020,0.030,0.060),vec3(0.004,0.007,0.020),pow(clamp(e*1.8,0.0,1.0),0.6)); vec2 g = vec2(atan(d.x,-d.z)*90.0,e*140.0); vec2 f = fract(g)-0.5; float st = step(0.965,h1(floor(g)))*smoothstep(0.16,0.0,length(f))*h1(floor(g)+7.0); n += vec3(0.8,0.9,1.0)*st*(1.0-t.r)*(1.0-rain)*smoothstep(0.03,0.2,e);
	n = mix(n,mix(vec3(0.010,0.013,0.024),vec3(0.042,0.050,0.078),t.g),a*0.92);
	s = mix(s,n,nightf); if (d.y < 0.0) s = mix(hor*0.8,vec3(0.010,0.014,0.026),nightf)*mix(1.0,0.6,rain); s += (h1(SCREEN_UV*917.0)-0.5)/255.0; COLOR = pow(max(s,vec3(0.0)),vec3(0.4545));
}
