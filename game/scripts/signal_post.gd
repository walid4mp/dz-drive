class_name SignalPost extends Node3D
# real traffic light positions (OpenStreetMap); two phases by approach direction, shared clock for all players
var L := []; var lt := -1
static var MT := {}
static func lm(k: int) -> StandardMaterial3D:
	if not MT.has(k): var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = [Color(0.1,0.95,0.3),Color(1,0.72,0.1),Color(1,0.12,0.08),Color(0.06,0.06,0.06)][k]; MT[k] = m
	return MT[k]
static func state(d: Vector2, node: int) -> int: # 0 green 1 amber 2 red for traffic heading d
	var t := fmod(Time.get_unix_time_from_system()+node*7.0,36.0); var ew := absf(d.x) > absf(d.y); if ew: t = fmod(t+18.0,36.0)
	return 0 if t < 14.0 else 1 if t < 17.0 else 2
func setup(w: World, q: int, o: Vector3) -> void:
	var c := Vector2(w.nodes[2*q],w.nodes[2*q+1])
	for e in w.adj[q]:
		var into: bool = w.eab[2*e+1] == q; if not into and w.eone(e): continue
		if w.ecls(e) > 5: continue
		var p := w.edge_pts(e); if p.size() < 2: continue
		if not into: p.reverse()
		var d := (p[-1]-p[-2]).normalized(); var r := Vector2(-d.y,d.x); var a := c-d*(w.jr[q]+2.2)+r*(w.ew(e)*0.5+0.6); var n := Node3D.new(); n.position = Vector3(a.x-o.x,w.eground(e,a.x,a.y)-0.03,a.y-o.z); n.rotation.y = atan2(-d.x,-d.y); add_child(n)
		var b := ML.MB.new(); b.bx(Vector3(0,1.6,0),Vector3(0.12,3.2,0.12),Color(0.2,0.2,0.22)); b.bx(Vector3(0,3.4,0),Vector3(0.34,1.0,0.26),Color(0.05,0.05,0.06)); var m := MeshInstance3D.new(); m.mesh = b.commit(ArrayMesh.new(),ML.std("trim2",Color.WHITE,0.9)); m.visibility_range_end = 250; n.add_child(m); var bl := []
		for k in 3: var s := MeshInstance3D.new(); var g := SphereMesh.new(); g.radius = 0.11; g.height = 0.22; g.radial_segments = 8; g.rings = 4; s.mesh = g; s.position = Vector3(0,3.08+0.31*k,0.12); s.visibility_range_end = 250; n.add_child(s); bl.append(s)
		L.append([d,bl,q])
	lt = -1
func _process(_d: float) -> void:
	if Engine.get_process_frames()%15: return
	for l in L: var s := state(l[0],l[2]); for k in 3: l[1][k].material_override = lm(k if k == s else 3)
