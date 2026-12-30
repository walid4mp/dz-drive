shader_type spatial;
uniform vec3 col : source_color = vec3(0.95);
varying vec3 p;
void vertex(){ p=normalize(VERTEX); }
void fragment(){ // twelve dark pentagons on the vertices of an icosahedron, thin seams
	float g=1.618; float best=-1.0; float second=-1.0; vec3 v[6]={vec3(0,1,g),vec3(0,-1,g),vec3(1,g,0),vec3(-1,g,0),vec3(g,0,1),vec3(-g,0,1)};
	for(int i=0;i<6;i++){ float d=abs(dot(p,normalize(v[i]))); if(d>best){second=best;best=d;} else if(d>second) second=d; }
	float s=smoothstep(0.006,0.012,abs(best-second)); ALBEDO=mix(mix(vec3(0.25),col,s),vec3(0.03),smoothstep(0.932,0.938,best)); ROUGHNESS=0.45; }
