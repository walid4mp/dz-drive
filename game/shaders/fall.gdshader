shader_type spatial; render_mode cull_disabled, depth_draw_never;
// thin sheets of hot water running down the travertine. UV.x along the wall in metres, UV.y metres down from the edge
global uniform float night;
float h(float n){ return fract(sin(n*91.7)*43758.5); }
float ns(vec2 p){ vec2 i = floor(p); vec2 f = fract(p); f = f*f*(3.0-2.0*f); float a = h(i.x+i.y*57.0); float b = h(i.x+1.0+i.y*57.0); float c = h(i.x+(i.y+1.0)*57.0); float d = h(i.x+1.0+(i.y+1.0)*57.0); return mix(mix(a,b,f.x),mix(c,d,f.x),f.y); }
void fragment(){
	float t = mod(TIME,300.0); float band = smoothstep(0.42,0.72,ns(vec2(UV.x*0.35,3.0))); float s = ns(vec2(UV.x*3.2,UV.y*0.9-t*3.4))*0.6+ns(vec2(UV.x*9.0,UV.y*2.2-t*6.0))*0.4;
	ALBEDO = mix(vec3(0.80,0.88,0.90),vec3(1.0),s)*mix(1.0,0.25,night); ALPHA = clamp(band*(0.16+smoothstep(0.38,0.8,s)*0.75),0.0,0.9); ROUGHNESS = 0.2; SPECULAR = 0.5;
}
