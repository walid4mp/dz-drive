uniform sampler2D wear : filter_linear_mipmap_anisotropic, repeat_enable; // R cracks, G patches, B dust; 32 m
// bitumen run into the joints between two passes of the paver: thin, black, broken, a little wandering
float joint(float x, float y, float w){ float n = texture(wear,vec2(y/210.0,0.37)).b; float o = 0.16*sin(y*0.071)+0.07*sin(y*0.37)+0.03*sin(y*1.9); return (1.0-smoothstep(0.016,0.016+w*1.2,abs(x-o)))*clamp(0.05/w,0.0,1.0)*smoothstep(0.34,0.46,n+0.18*sin(y*0.23)); }
// old Algerian tarmac: blue grey, darker repairs, long cracks, light grit close to the camera
vec3 tarmac(vec3 c, vec2 q){
	vec3 a = texture(wear,q/32.0).rgb; vec3 b = texture(wear,q.yx/71.0+vec2(0.31,0.17)).rgb; float l = dot(c,vec3(0.3,0.5,0.2)); vec3 o = mix(vec3(l),c,0.25)*vec3(0.97,0.985,1.03); o = mix(vec3(dot(o,vec3(0.333))),o,0.5)*0.90;
	o *= mix(0.90,1.10,b.b)*(1.0-0.16*a.g)*(1.0-0.55*smoothstep(0.35,0.8,a.r)*smoothstep(0.52,0.78,b.b)); vec2 g = floor(q*34.0); float f = max(fwidth(q.x),fwidth(q.y))*34.0; float h = fract(sin(dot(mod(g,511.0),vec2(12.9898,78.233)))*43758.5453); return o+vec3(0.055)*step(0.965,h)*clamp(1.0-f*0.9,0.0,1.0)*(0.4+a.b);
}
