shader_type spatial;
global uniform float night; varying vec3 w;
float wv(vec2 p){ return sin(p.x*0.21+TIME*0.9)+sin(p.y*0.27-TIME*0.8+p.x*0.11)+0.6*sin((p.x+p.y)*0.63+TIME*1.7)+0.4*sin((p.x*0.8-p.y)*1.17-TIME*2.1); }
// the ground is drawn a little further away than it is (land.gdshader), so the sea has to step back as well or it covers low quays seen from above
void vertex(){ w = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; POSITION = PROJECTION_MATRIX*(MODELVIEW_MATRIX*vec4(VERTEX,1.0)); POSITION.z += PROJECTION_MATRIX[3][2]*(1.0/1.048-1.0); }
void fragment(){
	float d = length(w-CAMERA_POSITION_WORLD); float f = 1.0/(1.0+d*0.006); vec2 p = mod(w.xz,1885.0); float e = 0.4; vec3 n = normalize(vec3((wv(p)-wv(p+vec2(e,0.0)))*0.16*f,1.0,(wv(p)-wv(p+vec2(0.0,e)))*0.16*f)); NORMAL = normalize((VIEW_MATRIX*vec4(n,0.0)).xyz);
	float fr = pow(1.0-clamp(dot(normalize(CAMERA_POSITION_WORLD-w),n),0.0,1.0),4.0); vec3 c = mix(vec3(0.008,0.16,0.26),vec3(0.16,0.42,0.58),fr); ALBEDO = c*mix(1.0,0.35,night)+smoothstep(2.3,2.9,wv(p*0.8))*0.12*f; ROUGHNESS = 0.14; METALLIC = 0.1; SPECULAR = 0.7;
}
