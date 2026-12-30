shader_type spatial;
uniform vec3 deep : source_color = vec3(0.01,0.16,0.30); uniform vec3 shal : source_color = vec3(0.05,0.48,0.56);
varying vec3 w;
void vertex(){ w = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
float wv(vec2 p){ return sin(p.x*0.21+TIME*0.9)+sin(p.y*0.27-TIME*0.8+p.x*0.11)+0.6*sin((p.x+p.y)*0.63+TIME*1.7)+0.4*sin((p.x*0.8-p.y)*1.17-TIME*2.1); }
void fragment(){
	float d = length(w-CAMERA_POSITION_WORLD); float f = 1.0/(1.0+d*0.006); vec2 p = w.xz; float e = 0.4;
	vec3 n = normalize(vec3((wv(p)-wv(p+vec2(e,0.0)))*0.16*f,1.0,(wv(p)-wv(p+vec2(0.0,e)))*0.16*f)); NORMAL = normalize((VIEW_MATRIX*vec4(n,0.0)).xyz);
	float sh = smoothstep(-420.0,-300.0,w.z); vec3 c = mix(deep,shal,sh*0.9); float foam = smoothstep(2.0,2.8,wv(p*0.8))*0.25*sh;
	ALBEDO = c+foam; ROUGHNESS = 0.12; METALLIC = 0.1; SPECULAR = 0.7;
}
