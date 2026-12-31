uniform sampler2D wear : filter_linear_mipmap_anisotropic, repeat_enable; // R cracks, G patches, B dust; 32 m
// old Algerian tarmac: blue grey, darker repairs, long cracks, light grit close to the camera
vec3 tarmac(vec3 c, vec2 q){
	vec3 a = texture(wear,q/32.0).rgb; vec3 b = texture(wear,q.yx/71.0+vec2(0.31,0.17)).rgb; float l = dot(c,vec3(0.3,0.5,0.2)); vec3 o = mix(vec3(l),c,0.25)*vec3(0.94,0.98,1.09);
	o *= mix(0.86,1.16,b.b)*(1.0-0.24*a.g)*(1.0-0.40*a.r*smoothstep(0.35,0.75,b.b)); vec2 g = floor(q*34.0); float f = max(fwidth(q.x),fwidth(q.y))*34.0; float h = fract(sin(dot(mod(g,511.0),vec2(12.9898,78.233)))*43758.5453); return o+vec3(0.16)*step(0.965,h)*clamp(1.0-f*0.9,0.0,1.0)*(0.4+a.b);
}
