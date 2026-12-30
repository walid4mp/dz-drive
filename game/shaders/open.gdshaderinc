// Panels that open: 1 front left, 2 front right, 3 rear left, 4 rear right, 5 bonnet, 6 boot or tailgate.
// The shell drops the fragments of open panels, a second copy of the body keeps only one panel and turns on its hinge.
uniform int op_part = 0; uniform int op_mask = 0; uniform vec4 oa = vec4(0.0); uniform vec4 ob = vec4(0.0); uniform vec4 oc = vec4(0.0); uniform vec4 ow = vec4(-9.0,9.0,0.3,0.0); uniform float ohatch = 0.0;
varying vec3 oq;
int panel_at(vec3 q){ // oa: d1 d2 d3 hood, ob: boot half-length half-width belt, oc: height, lower edge of the boot, slope, has boot
	float ax = abs(q.x);
	if (q.y > 0.36 && q.y < oc.x-0.09 && ax > ob.z*0.50 && q.z > oa.x && distance(q.zy,vec2(ow.x,ow.z)) > ow.z+0.10 && distance(q.zy,vec2(ow.y,ow.z)) > ow.z+0.10) {
		if (q.z < oa.y) return q.x < 0.0 ? 1 : 2;
		if (oa.z < 8.0 && q.z < oa.z-0.30*(ob.w-q.y)*step(0.55,q.y)) return q.x < 0.0 ? 3 : 4;
	}
	if (ax > ob.z*0.45 && min(distance(q.zy,vec2(ow.x,ow.z)),distance(q.zy,vec2(ow.y,ow.z))) < ow.z+0.12) return 0;
	if (q.y > 0.62 && ax < ob.z*0.80 && q.z < oa.w+0.02 && q.z > -ob.y+0.30+ax*ax*0.22) return 5;
	if (oc.w > 0.5 && ax < ob.z*0.76 && q.y > oc.y) { if (ohatch > 0.5) { if (q.y < oc.x-0.05 && q.z > ob.y-0.16-(q.y-oc.y)*oc.z) return 6; } else if (q.z > ob.x-0.20) return 6; }
	return 0;
}
void panel_cut(vec3 q){ int r = panel_at(q); if (op_part == 0) { if (r > 0 && ((op_mask >> (r-1)) & 1) == 1) discard; } else if (r != op_part) discard; }
