shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
// tyre smoke and dust: four painted puffs, turned at random, faded near the ground and near the camera
uniform sampler2D tex : filter_linear_mipmap, repeat_disable; varying vec2 cell; varying float vz;
void vertex(){
	float r = float(INSTANCE_ID)*2.399; float s = length(MODEL_MATRIX[0].xyz); float c = cos(r); float n = sin(r); vec2 p = mat2(vec2(c,n),vec2(-n,c))*VERTEX.xy;
	vec4 v = VIEW_MATRIX*vec4(MODEL_MATRIX[3].xyz,1.0); v.xy += p*s; vz = -v.z; POSITION = PROJECTION_MATRIX*v; int k = INSTANCE_ID%4; cell = vec2(float(k%2),float(k/2));
}
void fragment(){ vec4 t = texture(tex,(clamp(UV,0.01,0.99)+cell)*0.5); ALBEDO = COLOR.rgb*mix(0.62,1.08,t.r); ALPHA = clamp(t.a*COLOR.a*1.5,0.0,1.0)*smoothstep(0.6,2.2,vz); }
