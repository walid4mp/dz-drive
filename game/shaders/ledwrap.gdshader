shader_type spatial;
render_mode unshaded;
// strings of lamps wrapped around the palms of the sea front: green, red and white, only at night
global uniform float night; varying vec3 c;
void vertex(){ int k = int(abs(MODEL_MATRIX[3].x)+abs(MODEL_MATRIX[3].z))%3; c = k == 0 ? vec3(0.10,1.0,0.35) : (k == 1 ? vec3(1.0,0.10,0.12) : vec3(1.0,0.92,0.80)); if (night < 0.05) VERTEX *= 0.0; }
void fragment(){ ALBEDO = c*night*1.6; }
