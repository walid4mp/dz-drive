shader_type spatial;
render_mode cull_disabled;
// cards with painted leaves. NORMAL points away from the middle of the crown, so the whole crown is shaded like a soft body. COLOR: tint, a = how much it moves in the wind
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable; uniform float cutoff = 0.42; global uniform float wet;
varying vec3 nn;
void vertex(){ vec3 w = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; float t = TIME*1.3+w.x*0.31+w.z*0.27; vec3 o = vec3(sin(t)+0.5*sin(t*2.7+VERTEX.y),0.35*sin(t*1.9+VERTEX.x*2.0),cos(t*0.8))*0.055*COLOR.a; VERTEX += o; nn = normalize((MODELVIEW_MATRIX*vec4(NORMAL,0.0)).xyz); }
void fragment(){
	vec4 t = texture(tex,UV); vec2 dx = dFdx(UV)*1024.0; vec2 dy = dFdy(UV)*1024.0; float lod = max(0.0,0.5*log2(max(dot(dx,dx),dot(dy,dy)))); ALPHA = t.a*(1.0+lod*0.30); ALPHA_SCISSOR_THRESHOLD = cutoff;
	vec3 lc = t.rgb*COLOR.rgb; lc = mix(vec3(dot(lc,vec3(0.3,0.59,0.11))),lc,0.80)*vec3(0.84,0.80,0.84); ALBEDO = lc*mix(1.0,0.75,wet); NORMAL = normalize(nn); ROUGHNESS = 0.9; SPECULAR = 0.08;
}
void light(){ float d = dot(NORMAL,LIGHT); float back = clamp(dot(VIEW,-LIGHT),0.0,1.0); DIFFUSE_LIGHT += (clamp(d*0.62+0.38,0.0,1.0)+back*back*0.35)*(LIGHT_IS_DIRECTIONAL ? mix(0.35,1.0,ATTENUATION) : ATTENUATION)*LIGHT_COLOR/PI; }
