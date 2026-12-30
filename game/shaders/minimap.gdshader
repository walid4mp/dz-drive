shader_type canvas_item;
uniform sampler2D map : filter_linear_mipmap; uniform vec2 center = vec2(0.5); uniform float ang = 0.0; uniform float zoom = 0.2;
void fragment(){ vec2 q = UV-0.5; float r = length(q); float c = cos(ang); float s = sin(ang); vec2 p = center+vec2(c*q.x-s*q.y,s*q.x+c*q.y)*zoom; vec3 col = texture(map,p).rgb; if (p.x<0.0||p.y<0.0||p.x>1.0||p.y>1.0) col = vec3(0.12,0.2,0.28);
	float rim = smoothstep(0.462,0.468,r); col = mix(col,vec3(0.03,0.07,0.14),rim); col = mix(col,vec3(1.0,0.76,0.1),smoothstep(0.004,0.0,abs(r-0.468))); COLOR = vec4(col*(1.0-0.25*smoothstep(0.3,0.46,r)),1.0-smoothstep(0.495,0.5,r)); }
