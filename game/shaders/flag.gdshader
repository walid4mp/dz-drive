shader_type spatial;
render_mode cull_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap;
void vertex(){ float a=UV.x; VERTEX.z += sin(TIME*6.0-a*7.0)*0.07*a; VERTEX.y -= a*a*0.05; }
void fragment(){ ALBEDO=texture(tex,FRONT_FACING?UV:vec2(UV.x,UV.y)).rgb; ROUGHNESS=0.85; }
