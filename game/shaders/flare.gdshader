shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;
// soft halo around a lamp: a card that always faces the camera. UV2 = size and when it burns (0 at night, 1 always a little)
global uniform float night; uniform float on = 1.0; uniform float brake = 0.0; varying float a;
void vertex(){
	vec4 v = MODELVIEW_MATRIX*vec4(VERTEX,1.0); vec3 n = normalize((MODELVIEW_MATRIX*vec4(NORMAL,0.0)).xyz); float f = UV2.y > 0.5 ? smoothstep(0.0,0.7,dot(n,normalize(-v.xyz))) : 1.0; float k = COLOR.a < 0.5 ? max(brake,0.35*max(night,0.0)) : max(night,0.16)*on; a = f*k;
	v.xy += (UV*2.0-1.0)*UV2.x*(1.0+clamp(-v.z,0.0,120.0)*0.012); v.z += 0.25; POSITION = PROJECTION_MATRIX*v;
}
void fragment(){ float r = length(UV*2.0-1.0); float g = pow(max(0.0,1.0-r),2.6); ALBEDO = COLOR.rgb*(g+pow(max(0.0,1.0-r*3.2),2.0)*1.4)*a; }
