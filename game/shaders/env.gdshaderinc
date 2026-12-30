global uniform float night;
uniform sampler2D env : source_color, filter_linear_mipmap, repeat_enable;
uniform float env_gain = 1.0;
vec3 envmap(vec3 n, vec3 v, mat4 iv, float lod){
	vec3 r = (iv*vec4(reflect(-v,n),0.0)).xyz;
	vec2 u = vec2(atan(r.x,-r.z)*0.15915494+0.5, acos(clamp(r.y,-1.0,1.0))*0.31830989);
	return textureLod(env,u,lod).rgb*env_gain*mix(1.0,0.10,night);
}
