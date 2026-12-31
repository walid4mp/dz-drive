class_name FleetTrucks extends RefCounted
# The vehicles of the player's hired drivers, on the road for real: each one is where its contract says it is by now.
# A trip leaves the depot of its city, takes the city gate, crosses the road world and ends at the other town.
const CITY := 900.0 # seconds to cross a full-size city; TRIP seconds per km outside
var T: Traffic; var P: Play; var W: World; var plan := {}; var E := {}; var t := 1.5; var pos := []
static func city(i: int) -> String: return {"Alger":"algiers","Oran":"oran","Constantine":"constantine","Annaba":"annaba","Guelma":"guelma"}.get(Jobs.KM.n[i],"")
static func phases(j: Dictionary) -> Array: return [30.0,CITY if city(int(j.a)) != "" else 0.0,float(j.km)*Company.TRIP,CITY if city(int(j.b)) != "" else 0.0]
static func span(j: Dictionary) -> float: var F := phases(j); return F[0]+F[1]+F[2]+F[3]
static func where(j: Dictionary, now: float) -> Array: # [world, phase 0 loading 1 leaving 2 road 3 arriving, progress 0..1]
	var F := phases(j); var u := clampf((now-float(j.t0))/maxf(1.0,float(j.t1)-float(j.t0)),0.0,1.0)*span(j); if u < F[0]: return [city(int(j.a)) if F[1] > 0 else "dz",0,0.0]
	u -= F[0]; if u < F[1]: return [city(int(j.a)),1,u/F[1]]
	u -= F[1]; if u < F[2] or F[3] <= 0.0: return ["dz",2,minf(1.0,u/F[2])]
	return [city(int(j.b)),3,(u-F[2])/F[3]]
func setup(tr: Traffic) -> void: T = tr; P = tr.P; W = tr.W
func _town(i: int, bus: bool) -> Vector3: # where a trip starts or ends in the road world
	var s: Dictionary = W.depots.find(("b_" if bus else "c_")+str(Jobs.KM.n[i])) if W.depots else {}; return s.road if not s.is_empty() else Vector3(Jobs.KM.p[i][0],0,Jobs.KM.p[i][1])
func _ends(j: Dictionary, ph: int) -> Array:
	var bus: bool = j.t == "bus"; if ph == 2: return [_town(int(j.a),bus),_town(int(j.b),bus)]
	var S: Array = W.depots.L.filter(func(s): return (s.k == "bus") == bus); if S.is_empty(): return []
	var d: Dictionary = S[absi(hash(str(j.t0)))%S.size()]; var g := Vector3.INF; var i := int(j.b) if ph < 3 else int(j.a); var me := int(j.a) if ph < 3 else int(j.b); var v := Vector2(Jobs.KM.p[i][0]-Jobs.KM.p[me][0],Jobs.KM.p[i][1]-Jobs.KM.p[me][1]).normalized(); var bd := -9.0
	for q in W.gates(): var x := v.dot(Vector2(q[0].x,q[0].z).normalized()); if x > bd: bd = x; g = q[0]
	return ([d.road,g] if ph < 3 else [g,d.road]) if g != Vector3.INF else []
func way(a: Vector3, b: Vector3) -> Dictionary: # the roads of a trip in order: [[edge, direction]], lengths added up
	(W as GeoWorld).route(a,b); var r: Dictionary = (W as GeoWorld).rlast; var o := []; var c := [0.0]; if r.is_empty(): return {}
	for k in range(1,r.ids.size()): var e: int = W.eby.get(r.ids[k-1]*1000003+r.ids[k],-1); if e >= 0: o.append([e,1 if W.eab[2*e] == r.ids[k-1] else -1]); c.append(c[-1]+W.elen[e])
	return {"E":o,"c":c,"L":c[-1]} if o.size() > 1 else {}
func spot(w: Dictionary, f: float) -> Array: # [index of the road, metres along it]
	var s: float = clampf(f,0,1)*w.L; var k := 0
	while k < w.E.size()-1 and w.c[k+1] < s: k += 1
	return [k,s-w.c[k]]
func tick(dt: float) -> void:
	for i in E.keys(): if E[i].has("gone"): var q: Dictionary = E[i]; P.traffic.erase(q); if q.has("tl"): q.tl.queue_free(); q.n.queue_free(); E.erase(i)
	t -= dt; if t > 0 or not W is GeoWorld or not Company.has() or W.depots == null: return
	t = 1.0; Company.update(); pos = []; var made := false; var me := P.me_pos(); var lim := 230.0 if W.scale_km == 1 else 420.0; var D: Array = G.s.co.drv
	for i in G.s.co.fleet.size():
		var f: Dictionary = G.s.co.fleet[i]; if f.job.is_empty(): continue
		var w := where(f.job,Company.now()); if w[0] != W.id or w[1] == 0: continue
		var key := "%d|%d|%d"%[i,int(f.job.t0),w[1]]; if not plan.has(key):
			if made: continue
			made = true; var A := _ends(f.job,w[1]); plan[key] = way(A[0],A[1]) if A.size() == 2 else {}
		var y: Dictionary = plan[key]; if y.is_empty(): continue
		var s := spot(y,w[2]); var e: Array = y.E[s[0]]; var pts := W.lane(e[0],e[1],Traffic.offs(W,e[0],0)); if pts.size() < 2: continue
		var k := 1; var left: float = s[1]
		while k < pts.size()-1 and left > pts[k].distance_to(pts[k-1]): left -= pts[k].distance_to(pts[k-1]); k += 1
		var p2 := pts[k-1].move_toward(pts[k],left); var p := Vector3(p2.x,W.eground(e[0],p2.x,p2.y),p2.y); var dr: Array = D.filter(func(q): return int(q.v) == i); var nm: String = G.tr3(dr[0].n) if dr.size() > 0 else ""
		if E.has(i): pos.append([E[i].p,f.id,nm]); continue
		pos.append([p,f.id,nm]); var d := p.distance_to(me); if d > lim or d < 28.0 or P.ms == "race" or P.sky == null: continue
		_make(i,f,y,s[0],e,pts,k,p,nm)
func _make(i: int, f: Dictionary, y: Dictionary, ei: int, e: Array, pts: PackedVector2Array, k: int, p: Vector3, nm: String) -> void:
	for o in P.traffic: if o.on and not o.has("co") and o.p.distance_to(p) < 26: T.spawn(o)
	var co: Dictionary = G.s.co; var col: Color = G.PAINT[int(f.col)]; var n := CarVis.new().setup(f.id,col,1,0,i); T.add_child(n); n.light(); if n.heavy: T.cheap(n.body,Vector3(n.spec.W*0.94,n.spec.H*0.78,n.spec.L*0.97),Vector3(0,n.spec.H*0.58,0))
	var dd := (pts[k]-pts[k-1]).normalized(); var q := {"n":n,"v":8.0,"p":p,"d":Vector3(dd.x,0,dd.y),"on":true,"bike":false,"cool":0.0,"kind":"car","e":e[0],"dir":e[1],"ln":0,"pts":pts,"i":k,"sh":0.0,"shw":0.0,"wait":0.0,"stuck":0.0,"stop":-1,"block":0.0,"honk":0.0,"rush":0.0,"halt":0.0,"co":{"E":y.E,"k":ei,"n":nm}}
	if f.job.has("tr") and Trailer.SPEC.has(f.job.tr):
		var a := Trailer.new().setup(f.job.tr,col if f.job.tr != "ttank" else Color(0.8,0.82,0.85),1); a.livery(str(co.name),G.tr3(Cargo.GOODS[f.job.g].n)); a.logo(int(co.logo)); a.design(int(co.get("td",0)),G.PAINT[int(co.get("tc",0))]); T.cheap(a,Vector3(a.spec.W*0.94,2.7,float(a.spec.z1)-float(a.spec.z0)),Vector3(0,2.3,(float(a.spec.z1)+float(a.spec.z0))*0.5)); RigNet._fill(a.load,f.job.g,f.job.tr,i); T.add_child(a); a.visible = false; q.tl = a
	elif f.job.has("g") and Cargo.GOODS[f.job.g].veh.has(f.id): var cg := Node3D.new(); n.body.add_child(cg); RigNet._fill(cg,f.job.g,f.id,i)
	var l := Label3D.new(); l.text = str(co.name)+(" · "+nm if nm != "" else ""); l.font = UI.font(); l.font_size = 44; l.pixel_size = 0.008; l.outline_size = 14; l.outline_modulate = Color(0.02,0.05,0.12,0.9); l.modulate = UI.YEL; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.position = Vector3(0,float(n.spec.H)+0.7,-1.0); l.visibility_range_end = 90; n.add_child(l)
	n.position = p; n.rotation.y = atan2(-dd.x,-dd.y); P.traffic.append(q); E[i] = q
