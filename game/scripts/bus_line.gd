class_name BusLine extends Node3D
# Bus work: lines between real stations, stops, passengers who walk aboard, sit down, ask for their stop and pay
const URB := ["urbain","minibus"]; const LONG := ["inter","touriste","vip"]
var jb: Jobs; var P: Play; var W: World; var px := []; var wait := []; var stopn: Node3D; var at := -1; var bell := false; var bt := 0.0; var busy := 0.0; var la := 0.0; var phase := 0; var paid := 0.0; var say := 0.0; var lv := 0.0; var tk := 0.0; var shown := []
static var SM: Mesh
func setup(j: Jobs) -> void: jb = j; P = j.P; W = j.W
func J() -> Dictionary: return G.s.job
func cap() -> int: return [8,12,18,24][int(G.s.q)]
# ------------------------------------------------------------ lines
func offers(s: Dictionary) -> Array:
	var r := RandomNumberGenerator.new(); r.seed = hash(s.id); var out := []; var me := {"w":W.id,"id":s.id} # lines of a station are the same every day
	if W.scale_km == 1:
		var O := W.depots.L.filter(func(x): return x.k == "bus" and x.id != s.id); O.sort_custom(func(a,b): return a.p.distance_to(s.p) < b.p.distance_to(s.p))
		for x in O.slice(0,3): var st := _stops(s,x,r); out.append(_job("urb",me,{"w":W.id,"id":x.id},jb.road_km(s.road,x.road),st,URB))
		var U: Array = W.places.filter(func(q): return q[2] == "uni" and str(q[0]) != "" and Vector2(q[3]-s.p.x,q[4]-s.p.z).length() > 900); U.sort_custom(func(a,b): return Vector2(a[3]-s.p.x,a[4]-s.p.z).length() < Vector2(b[3]-s.p.x,b[4]-s.p.z).length())
		if U.size() > 0: # students or workers: everyone gets on here and off at one place
			var u: Array = U[r.randi()%mini(4,U.size())]; var e := W.near_edge(Vector3(u[3],0,u[4]),300.0); if not e.is_empty(): var p := Vector3(e.p.x,0,e.p.y); var rt := W.route(s.road,p); if rt.size() > 2: var q := rt[rt.size()-1]; var d := (q-rt[rt.size()-2]).normalized(); out.append(_job("shift",me,{"w":W.id,"id":s.id,"n":[u[0],u[1] if str(u[1]) != "" else u[0],u[1] if str(u[1]) != "" else u[0]]},jb.road_km(s.road,p),[_stop(q,d,[u[0],u[1],u[1]])],["minibus","urbain","inter"]))
		if O.size() > 1:
			var st2 := _stops(s,O[0],r); var sh: float = s.p.distance_to(O[0].p)/maxf(1.0,s.p.distance_to(O[0].p)+O[0].p.distance_to(O[1].p))
			for q in st2: q.f = float(q.f)*sh
			for q in _stops(O[0],O[1],r): q.f = sh+float(q.f)*(1.0-sh); st2.append(q)
			out.append(_job("urb",me,{"w":W.id,"id":O[1].id},jb.road_km(s.road,O[0].road)+jb.road_km(O[0].road,O[1].road),st2.slice(0,9),URB))
	for q in jb.places("bus",s,r,0,6): out.append(_job("vip" if r.randf() < 0.25 else "tour" if r.randf() < 0.25 else "int",me,{"w":q.w,"id":q.id},q.km,[],LONG))
	var no := {}; for c in out:
		if out.any(func(q): return q != c and q.no == c.no): c.no = Timetable.number(c.k,c.from.id,c.to.id+str(c.stops.size()))
		while no.has(c.no): c.no = str(c.no).left(1 if str(c.no).length() == 3 else 0)+str(int(str(c.no).right(2))%89+10)
		no[c.no] = 1
	return out
func _job(k: String, a: Dictionary, b: Dictionary, km: float, st: Array, V: Array) -> Dictionary:
	if k == "vip": V = ["vip"]
	if k == "tour": V = ["touriste"]
	return {"t":"bus","k":k,"v":V,"from":a,"to":b,"km":snappedf(km,0.1),"pay":fee(k,km,st.size()),"stops":st,"i":0,"st":0,"el":0.0,"n":0,"fare":0,"happy":100.0,"late":0,"rent":"","own":0,"px":[],"cond":100.0,"no":Timetable.number(k,a.id,b.id)}
static func fee(k: String, km: float, stops: int) -> int: return int(snappedf(250.0+km*({"urb":70.0,"shift":85.0,"int":17.0,"tour":21.0,"vip":27.0}.get(k,17.0))+stops*45.0,10.0))
static func price(k: String, km: float) -> int: return int(maxf(25.0,{"urb":25.0,"shift":30.0}.get(k,km*({"int":1.6,"tour":2.0,"vip":3.0}.get(k,1.6)))/(1.0 if k in ["urb","shift"] else 6.0)))
func _stop(p: Vector2, d: Vector2, n: Array, near := 14.0) -> Dictionary: # at the kerb, on the right of the way
	var e: Dictionary = (W as GeoWorld).near_edge(Vector3(p.x,W.ground(p.x,p.y),p.y),near,d); var hw: float = e.hw if not e.is_empty() else 4.0; var c: Vector2 = e.p if not e.is_empty() else p; var side := W.eside(e.e) if not e.is_empty() and e.e >= 0 else 1.0; var r := Vector2(-d.y,d.x); var q := c+r*(hw+clampf(side*0.6,0.7,1.8))
	for t in W.places: if t[2] == "tree" and absf(t[3]-q.x) < 3.0 and absf(t[4]-q.y) < 3.0: q += d*5.5; break
	return {"w":W.id,"x":q.x,"z":q.y,"dx":d.x,"dz":d.y,"n":n}
func _stops(a: Dictionary, b: Dictionary, _r: RandomNumberGenerator) -> Array: # real stops beside the way where the map has them, otherwise named after the street
	var rt := W.route(a.road,b.road); var L := 0.0; for k in range(1,rt.size()): L += rt[k].distance_to(rt[k-1])
	var n := clampi(int(L/650.0),1,6); var gap := L/(n+1); var out := []; var s := 0.0; var nx := gap; var real: Array = W.places.filter(func(q): return q[2] == "bus_stop"); var used := []
	for k in range(1,rt.size()):
		var l := rt[k].distance_to(rt[k-1]); while s+l >= nx and out.size() < n:
			var d := (rt[k]-rt[k-1])/maxf(l,0.01); var p := rt[k-1]+d*(nx-s); var nm := []; var bd := 130.0
			for q in real: var v := Vector2(q[3],q[4]); var dd := v.distance_to(p); if dd < bd and not v in used:
				for m in range(maxi(1,k-12),mini(rt.size(),k+12)): var c := Geometry2D.get_closest_point_to_segment(v,rt[m-1],rt[m]); if c.distance_to(v) < 24.0: bd = dd; used.append(v); p = c; d = (rt[m]-rt[m-1]).normalized(); nm = [q[0] if q[0] != "" else q[1],q[1] if q[1] != "" else q[0],q[1] if q[1] != "" else q[0]]; break
			nx += gap; if W.dks.at(p.x,p.y,9999.0) > 0.5: continue
			if nm.is_empty() or not _good(str(nm[0])): nm = _street(p,out)
			var sp := _stop(p,d,nm); sp.f = (s+d.dot(p-rt[k-1]))/maxf(L,1.0); out.append(sp)
		s += l
	return out
static func _good(t: String) -> bool: # a name, not a number or a reference
	var n := 0; for ch in t: if ch.to_lower() != ch.to_upper() or ch.unicode_at(0) > 0x620: n += 1
	return n >= 4
func _street(p: Vector2, out: Array) -> Array: # a landmark beside the stop, else the street
	var bd := 170.0; var nm := []; for q in W.places: if q[2] in ["mosque","uni","hosp","mall","park","hotel","police","pharm","food","cafe","stadium","garage","cars","air","beach"] and _good(str(q[0])+str(q[1])):
		var d := Vector2(q[3],q[4]).distance_to(p); var a: String = q[0] if q[0] != "" else q[1]; if d < bd and not out.any(func(o): return o.n[0] == a): bd = d; nm = [a,q[1] if q[1] != "" else q[0],q[1] if q[1] != "" else q[0]]
	if not nm.is_empty(): return nm
	var e := W.near_edge(Vector3(p.x,W.terr(p.x,p.y),p.y),25.0); var s: String = W.names[W.enm[e.e]] if not e.is_empty() and e.e >= 0 else ""; var a := s.split("|"); if a.size() < 2 or not _good(a[0]+a[1]): return ["موقف %d"%(out.size()+1),"Arrêt %d"%(out.size()+1),"Stop %d"%(out.size()+1)]
	var r := [a[0] if a[0] != "" else a[1],a[1] if a[1] != "" else a[0],a[1] if a[1] != "" else a[0]]; if out.any(func(o): return str(o.n[1]).begins_with(r[1])): r = r.map(func(x): return x+" %d"%(out.size()+1))
	return r
# ------------------------------------------------------------ taking a line
func owned(V: Array) -> String:
	if G.s.car in V: return G.s.car
	for v in V: if G.s.own.has(v) and not G.s.own[v].has("rent"): return v
	return ""
func quay(s: Dictionary) -> Array: var Y := W.depots.yard(s); return [Y.to_g(Vector3(0,0,-3.75)),s.yaw-PI*0.5]
func take(c: Dictionary, s: Dictionary) -> void:
	jb.drop_job(false); c = c.duplicate(true); Jobs.employ(c); var v := owned(c.v); c.rent = ""; var fl := -1; if v == "" and int(c.own): for q in c.v: if fl < 0: fl = Company.idle(q)
	if fl >= 0: var f: Dictionary = G.s.co.fleet[fl]; v = f.id; f.out = 1; c.fl = 1; c.rent = str(G.s.car); G.s.own[v] = {"c":int(f.col),"w":0,"s":0,"p":0,"rent":1}
	elif v == "": v = c.v[0]; c.rent = str(G.s.car); G.s.own[v] = {"c":int(G.car(v).col),"w":0,"s":0,"p":0,"rent":1}
	c.cap = 0; c.dep = c.dep if float(c.get("dep",0.0)) > Timetable.now()+15.0 else Timetable.next(c,1,Timetable.now()+45.0)[0]; c.off = 0.0; c.ar = []; G.s.job = c; P.clear_mission(); var q := quay(s); jb.swap(v,q[0],q[1]); P.rig.brake(true); c.cap = mini(cap(),P.car.spec.seats.size()-1); clear(); restore(); G.save(); G.snd("coin"); P.toast(G.t("b_signed")); Net.register(c)
func clear() -> void:
	for a in [px,wait]: for q in a: if is_instance_valid(q.h): q.h.queue_free()
	px = []; wait = []; for k in P.seats.size(): if P.seats[k] != null and P.seats[k].k == "pax": P.seats[k] = null
	if stopn: stopn.queue_free(); stopn = null
	at = -1; bell = false; phase = 0
func fits() -> bool: return jb.on() and G.s.car in J().v
func restore() -> void: # after loading a world the passengers are back in their seats
	clear(); if not fits(): jb.resume(); return
	var j := J(); if int(j.st) == 1: j.st = 0 if int(j.i) == 0 and j.px.is_empty() else 2
	for q in j.px:
		var p := _person(int(q[1])); p.dest = int(q[0]); p.seat = _seat(); if p.seat < 0: p.h.queue_free(); continue
		P.car.body.add_child(p.h); p.st = "sit"; _place(p); px.append(p)
	if W.id == "dz" and j.k in ["int","tour","vip"] and not j.has("mid"): _mid()
	jb.resume()
func _mid() -> void: # stations of the towns the road passes
	var j := J(); j.mid = 1; var g := _final(); if g.is_empty(): return
	var rt := W.route(P.pos,g.p); var L := []; var s := 0.0
	for k in range(1,rt.size()):
		s += rt[k].distance_to(rt[k-1]); if k%3: continue
		for x in W.depots.L: if x.k == "bus" and x.id != j.to.id and x.id != j.from.id and not L.any(func(o): return o[1].id == x.id) and Vector2(x.road.x,x.road.z).distance_to(rt[k]) < 260.0 and s > 1500.0: L.append([s,x])
	for q in L.slice(0,3): j.stops.append({"w":"dz","id":q[1].id,"n":q[1].n,"x":q[1].road.x,"z":q[1].road.z,"dx":0.0,"dz":0.0,"f":clampf(q[0]/maxf(s,1.0),0.05,0.97)*0.92+0.04})
func _final() -> Dictionary:
	var j := J(); var o: Dictionary = j.to; if j.k == "shift": return {}
	if o.w == W.id: var s := W.depots.find(o.id); return {"p":s.road,"n":jb.full(o),"s":s} if not s.is_empty() else {}
	var st := int(j.st); j.st = 2; var l := jb._way(); j.st = st; return l
func leg() -> Dictionary: # next halt
	var j := J(); if j.is_empty(): return {}
	if int(j.st) < 2: var s := W.depots.find(j.from.id) if j.from.w == W.id else {}; return {"p":s.road,"n":jb.full(j.from),"s":s} if not s.is_empty() else {}
	if int(j.i) < j.stops.size(): var q: Dictionary = j.stops[int(j.i)]; if q.w == W.id: return {"p":Vector3(q.x,0,q.z),"n":G.tr3(q.n),"stop":q,"s":W.depots.find(q.id) if q.has("id") else {}}
	return _final()
func last() -> bool: return int(J().i) >= J().stops.size()-(1 if J().k == "shift" else 0)
# ------------------------------------------------------------ people
func _person(sd: int) -> Dictionary: var r := RandomNumberGenerator.new(); r.seed = sd; var h := Human.new().setup(G.look(G.rand_look(r)),true); return {"h":h,"sd":sd,"st":"wait","dest":0,"seat":-1,"path":[],"t":0.0}
func _seat() -> int: # window and front seats first, in no fixed order
	var f := []; for k in range(1,P.car.spec.seats.size()): if P.seats[k] == null: f.append(k)
	if f.is_empty(): return -1
	var k2: int = f[P.rng.randi()%mini(f.size(),9)]; P.seats[k2] = {"k":"pax"}; return k2
func _place(p: Dictionary) -> void: settle_in(p.h,P.car,p.seat)
static func settle_in(h: Human, c: CarVis, k: int) -> void: var q := c.seat_at(k); q.x -= signf(q.x)*0.07; h.position = q; h.rotation = Vector3.ZERO; h.scale = Vector3(0.86,1.0,1.0); h.animate(0.0,0.0,12) # wide clothes stay inside the bus
func _floor(l: Vector3) -> float: # height of the bus floor under a person, with the entrance step
	var s: Dictionary = P.car.spec; return s.floor if absf(l.x) < s.W*0.5-0.45 else lerpf(s.floor,s.floor*0.45,clampf((absf(l.x)-(s.W*0.5-0.45))/0.45,0,1))
func doorp(g := 0) -> Array: var z: Array = P.car.spec.dz[clampi(g,0,P.car.spec.dz.size()-1)]; var m := (float(z[0])+float(z[1]))*0.5; return [Vector3(P.car.spec.W*0.5+0.9,0,m),Vector3(P.car.spec.W*0.5-0.35,0,m),Vector3(0.02,0,m)] # outside, step, aisle; local to the bus
func spawn_wait(o: Vector3, d: Vector3, n: int, seed0: int) -> void:
	for k in n: var p := _person(seed0*31+k*7+3); add_child(p.h); var q := o+d*(k%6*0.75-1.4)+Vector3(-d.z,0,d.x)*(0.5+0.7*(k/6)); q.y = W.ground(q.x,q.z)+(0.14 if p.has("x") else 0.02); p.h.position = q; p.h.rotation.y = atan2(d.z,-d.x)+PI+P.rng.randf_range(-0.4,0.4); wait.append(p)
func _halt() -> Dictionary: # {o: where people stand, d: direction of travel, y}
	var l := leg(); if l.is_empty() or l.has("gate"): return {}
	if l.has("s") and not l.s.is_empty(): var Y := W.depots.yard(l.s); var f := P.fwd(l.s.yaw-PI*0.5); return {"o":Y.to_g(Vector3(-3.4,0,-0.9)),"d":f,"q":true}
	var q: Dictionary = l.stop; return {"o":Vector3(q.x,0,q.z),"d":Vector3(q.dx,0,q.dz),"q":false}
func _shelter(h: Dictionary, n: String) -> void:
	if stopn: stopn.queue_free()
	stopn = Node3D.new(); add_child(stopn); if h.q: return
	if SM == null:
		var b := ML.MB.new(); var K := Color(0.02,0.045,0.11); for z in [-1.5,1.5]: b.bx(Vector3(1.0,1.15,z),Vector3(0.08,2.5,0.08),K)
		b.bx(Vector3(0.55,2.42,0),Vector3(1.5,0.09,3.6),K,true); b.bx(Vector3(-0.18,2.38,0),Vector3(0.05,0.16,3.6),Color(1,0.72,0.08)); b.bx(Vector3(1.03,1.35,0),Vector3(0.03,1.7,2.9),Color(0.35,0.45,0.52)); b.bx(Vector3(0.8,0.45,0),Vector3(0.4,0.07,2.4),Color(0.55,0.36,0.2)); b.bx(Vector3(-0.1,1.3,-2.6),Vector3(0.07,2.9,0.07),Color(0.5,0.5,0.52)); b.bx(Vector3(-0.1,2.65,-2.6),Vector3(0.62,0.62,0.06),Color(0.03,0.28,0.66)); SM = b.commit(ArrayMesh.new(),ML.std("shop",Color.WHITE,0.7))
	var m := MeshInstance3D.new(); m.mesh = SM; stopn.add_child(m); var r := Vector3(-h.d.z,0,h.d.x); var p: Vector3 = h.o+r*0.5; stopn.position = Vector3(p.x,W.ground(p.x,p.z)+0.03,p.z); stopn.rotation.y = atan2(-h.d.x,-h.d.z)
	for e in [0.0,PI]: var l := Label3D.new(); l.text = "BUS"; l.font = UI.font(); l.font_size = 48; l.pixel_size = 0.0048; l.outline_size = 0; l.position = Vector3(-0.1,2.65,-2.6)+Vector3(0,0,0.04 if e == 0.0 else -0.04); l.rotation.y = e; stopn.add_child(l)
	var t := Label3D.new(); t.text = n; t.font = UI.font(); t.font_size = 48; t.pixel_size = 0.0045; t.outline_size = 0; t.position = Vector3(-0.22,2.38,0); t.rotation.y = -PI*0.5; stopn.add_child(t)
func _talk(w: Dictionary, k: String) -> void: if tk <= 0.0: tk = 3.2; P.say(w,k,1.95)
func open() -> bool: return P.car.op != null and P.car.op.any_open()
# ------------------------------------------------------------ frame
func tick(dt: float) -> void:
	if not jb.on() or J().t != "bus":
		if px.size()+wait.size() > 0: clear()
		return
	if not fits() or not P.driving or P.ms != "bus": return
	var j := J(); if int(j.st) >= 2: j.el += dt
	var inv: Transform3D = P.car.body.global_transform.affine_inverse(); var v := P.vel.length()
	for p in px: _walk(p,dt)
	for p in wait:
		if p.st != "wait": _walk(p,dt)
		elif p.h.global_position.distance_squared_to(P.pos) < 1600: p.h.animate(dt,0.0,2 if v > 1.0 and v < 9.0 and p.sd%5 == 0 else 0)
	wait = wait.filter(func(p): return p.st != "gone"); px = px.filter(func(p): return p.st != "gone")
	for p in wait.duplicate(): if p.st in ["in","sit"]: wait.erase(p); px.append(p)
	# comfort: hard braking and fast bends are felt by the passengers
	var a := absf(v-lv)/maxf(dt,0.001); lv = v; la = lerpf(la,a,0.08); if px.size() > 0: if la > 5.0: j.happy = maxf(0.0,j.happy-(la-5.0)*dt*1.5)
	if px.size() > 0 and absf(P.rig.ay) > 3.4: j.happy = maxf(0.0,j.happy-(absf(P.rig.ay)-3.4)*dt*2.0)
	tk -= dt; say -= dt; if say < 0 and px.size() > 0: say = P.rng.randf_range(18,34); var q: Dictionary = px[P.rng.randi()%px.size()]; if q.st == "sit": P.say({"p":q.h.global_position-Vector3(0,1.2,0),"n":q.h},"chat",1.95)
	if int(j.st) == 0 and j.has("dep") and Timetable.now() > float(j.dep)+120.0 and px.is_empty(): j.dep = Timetable.next(j,1,Timetable.now()+45.0)[0]; P.toast(G.tr3(["فاتك الموعد، الرحلة التالية ","Départ manqué, prochain à ","Missed, the next one leaves at "])+Timetable.hm(j.dep))
	var h := _halt(); if h.is_empty(): return
	P.beacon.visible = h.o.distance_squared_to(P.pos) > 3600.0
	var key := int(j.i) if int(j.st) >= 2 else 999; var ds: float = h.o.distance_to(Vector3(P.pos.x,h.o.y,P.pos.z)); if at != key and ds < 220.0: at = key; _arrive(h)
	if not bell and int(j.st) >= 2 and ds < 260.0 and v > 2.0 and px.any(func(p): return int(p.dest) == int(j.i)): bell = true; G.snd("ding",0.8); P.toast(G.t("b_bell"))
	var D: Vector3 = P.car.body.global_transform*doorp()[0]; var ok2: bool = v < 0.35 and _near(h,D); if phase == 0 and ok2 and open(): phase = 1; bt = 0.4; busy = 0.0; _off()
	if phase == 1:
		if not open():
			if _moving(): P.car.op.group(-1,true); P.toast(G.t("b_wait")); return
			_leave(); return
		bt -= dt; busy = 1.0 if _moving() else 0.0; if bt <= 0 and not px.any(func(p): return p.st == "off"): _next_on()
	elif phase == 0 and v > 3.0 and at >= 0 and at < 999 and ds > 60.0 and int(j.st) >= 2 and get_meta("nr",false): _missed()
	if ok2: set_meta("nr",true)
	elif ds < 20.0 and int(j.st) >= 2: set_meta("nr",true)
func _near(h: Dictionary, D: Vector3) -> bool: var r: Vector3 = D-h.o; var f: Vector3 = h.d; return absf(r.dot(f)) < (13.0 if h.q else 11.0) and absf(r.dot(Vector3(-f.z,0,f.x))) < (4.5 if h.q else 5.5)
func _moving() -> bool: return px.any(func(p): return p.st in ["in","off"]) or wait.any(func(p): return p.st == "go")
func _arrive(h: Dictionary) -> void: # people are waiting before the bus comes
	var j := J(); for p in wait: p.h.queue_free()
	wait = []; bell = false; set_meta("nr",false); _shelter(h,G.tr3(j.stops[int(j.i)].n) if int(j.st) >= 2 and int(j.i) < j.stops.size() else ""); var n := 0; var c := int(j.cap)
	if int(j.st) == 0: n = mini(c,int(c*(0.65 if j.k == "urb" else 0.9))+1)
	elif not last(): n = clampi(P.rng.randi_range(1,4),0,6)
	spawn_wait(h.o+(Vector3(-h.d.z,0,h.d.x)*0.6 if h.q else Vector3.ZERO),h.d,n,hash(str(j.from.id)+str(j.i)+str(int(j.n)))%9973); if h.q: for p in wait: p.h.position.y += 0.14
func _off() -> void: # those who reached their stop get up
	var j := J(); if int(j.st) < 2: j.st = 1; return
	var g: int = P.car.spec.dz.size()-1; var n := 0; for p in px:
		if int(p.dest) == int(j.i) or last(): p.st = "off"; p.t = -0.75*n; n += 1; var d := doorp(g if n%2 else 0); p.h.rotation = Vector3.ZERO; p.h.scale = Vector3.ONE; var s: Vector3 = P.car.seat_at(p.seat); p.path = [Vector3(d[2].x,0,s.z),d[2],d[1],d[0]+Vector3(0.3,0,0)]; p.h.position = Vector3(s.x,_floor(s),s.z)
func _next_on() -> void:
	var j := J(); if last() and int(j.st) >= 2: return
	for p in wait: if p.st == "wait":
		if px.size()+wait.filter(func(q): return q.st == "go").size() >= int(j.cap): return
		var k := _seat(); if k < 0: return
		p.seat = k; p.st = "go"; p.path = [P.car.body.global_transform*doorp()[0]]; bt = 0.85; var a := int(j.i)+(1 if int(j.st) >= 2 else 0); p.dest = P.rng.randi_range(a,_nstop()) if j.k != "shift" else 0; return
func _nstop() -> int: return J().stops.size()-(1 if J().k == "shift" else 0)
func _walk(p: Dictionary, dt: float) -> void:
	if p.st == "sit":
		if p.h.visible and P.cammode in [2,3] or Engine.get_physics_frames()%4 == p.sd%4: p.h.animate(dt*(1.0 if P.cammode in [2,3] else 4.0),0.0,12)
		return
	if p.st == "off" and p.t < 0: p.t += dt; return
	var h: Human = p.h; if p.path.is_empty(): return
	var tg: Vector3 = p.path[0]; var inside: bool = p.st in ["in","off"]; if not inside: tg.y = h.position.y
	var fl := _floor(h.position) if inside else 0.0; var c := h.position; if inside: c.y = 0.0
	var d := tg-c; if not inside: d.y = 0
	var sp := 1.7; if d.length() <= sp*dt+0.02:
		p.path.pop_front(); if p.path.is_empty(): _reached(p)
		return
	c += d.normalized()*sp*dt; h.rotation.y = lerp_angle(h.rotation.y,atan2(-d.x,-d.z),0.25); if inside: h.position = Vector3(c.x,_floor(c) if absf(c.x) < P.car.spec.W*0.5 else maxf(0.02,(P.car.body.global_transform.affine_inverse()*Vector3(h.global_position.x,W.ground(h.global_position.x,h.global_position.z),h.global_position.z)).y),c.z)
	else: h.position = Vector3(c.x,W.ground(c.x,c.z)+(0.16 if not W.depots.at(c).is_empty() and W.depots.at(c).k == "bus" and c.distance_to(p.path[0]) > 1.2 else 0.02),c.z)
	h.animate(dt,sp,0); if fl < -99: return
func _reached(p: Dictionary) -> void:
	var j := J(); match p.st:
		"go": # through the door, a word to the driver, the fare, then along the aisle
			p.h.reparent(P.car.body); var d := doorp(); p.h.position = d[0]; p.st = "in"; var s: Vector3 = P.car.seat_at(p.seat); p.path = [d[1],d[2],Vector3(d[2].x,0,s.z),Vector3(s.x,0,s.z)]; j.n = int(j.n)+1; var f := price(j.k,j.km); j.fare = int(j.fare)+f; if p.sd%3 == 0: _talk({"p":P.pos+Vector3(0,0.8,0)},"greet")
			G.snd("coin",0.25,1.6)
		"in": p.st = "sit"; _place(p)
		"off":
			p.h.reparent(self); p.st = "gone"; if P.seats[p.seat] != null: P.seats[p.seat] = null
			if p.sd%4 == 0: _talk({"p":p.h.global_position},"bye")
			P.crowd.adopt(p.h,p.sd)
func _leave() -> void: # doors are closed: the stop is done
	var j := J(); phase = 0; set_meta("nr",false); for p in wait: if p.st == "wait": pass
	if int(j.st) < 2:
		if px.is_empty(): j.st = 0; return
		if j.has("dep"): j.off = Timetable.now()-float(j.dep); if absf(j.off-20.0) > 50.0: j.late = int(j.late)+1; P.toast(G.tr3(["غادرت قبل الموعد","Parti en avance","Left early"]) if j.off < 0 else G.tr3(["غادرت متأخرا","Parti en retard","Left late"]))
		j.st = 2; j.i = 0; j.el = 0.0; P.toast(G.t("b_go"))
	else:
		if last(): _end(); return
		var dl := Timetable.delay(j); if dl > 60.0: j.late = int(j.late)+1
		if j.has("ar"): j.ar.append(int(dl))
		j.i = int(j.i)+1
	at = -1; bell = false; _keep(); G.save(); jb._aim()
func _missed() -> void: # drove past people who wanted to get off or on
	var j := J(); if last(): set_meta("nr",false); return
	for p in px: if int(p.dest) == int(j.i): p.dest = int(j.i)+1; j.happy = maxf(0.0,j.happy-6.0)
	set_meta("nr",false); j.i = int(j.i)+1; at = -1; bell = false; P.toast(G.t("b_missed")); _keep(); jb._aim()
func _keep() -> void: J().px = px.filter(func(p): return p.st == "sit").map(func(p): return [int(p.dest),int(p.sd)])
static func settle(j: Dictionary) -> Array:
	var p := float(j.pay); var L := [["j_base",p],["b_fares",float(j.fare)]]; if j.happy >= 90.0: L.append(["b_happy",p*0.12])
	elif j.happy < 60.0: L.append(["b_unhappy",-p*0.25])
	if int(j.late) == 0: L.append(["b_ontime",p*0.08])
	if j.rent != "" and not j.has("fl"): L.append(["j_rent",-p*0.25])
	var t := 0.0; for q in L: t += q[1]
	return [maxi(0,int(t)),L]
func _end() -> void:
	var j: Dictionary = J().duplicate(true); var r := settle(j); clear(); G.s.job = {}; G.s.jd = int(G.s.jd)+1; var N := await Net.claim(j,r[0]); var S := []; var got := Jobs.share(N,S); jb.note(j,got); var mine := Company.income(j,got); var L := [[G.t("b_pax"),str(int(j.n))],[G.t("j_dist"),"%.1f km"%j.km],[G.t("b_mood"),"%d%%"%int(j.happy)]]; for q in r[1]: L.append([G.t(q[0]),("+" if q[1] >= 0 else "-")+G.money(int(absf(q[1])))])
	if j.rent != "": var s := W.depots.at(P.pos); jb._give_back(j,s if not s.is_empty() else {})
	L.append_array(S); if mine != got: L.append([G.t("c_cash"),G.money(int(G.s.co.cash))])
	P._win(mine,int(40+minf(float(j.km),900.0)*0.8)+int(j.n)*3,L)
func cancel(pay: bool) -> int:
	var j: Dictionary = J(); var f := mini(int(j.pay*0.1),int(G.s.coins)) if pay else 0; G.s.coins -= f; clear(); G.s.job = {}; jb.free_fleet(); if j.rent != "": jb._give_back(j,{})
	if P.ms == "bus": P.clear_mission()
	G.save(); return f
func text() -> String:
	var j := J(); if not fits(): return G.t("j_back")
	var l := leg(); var n: String = l.get("n","")
	if phase == 1: return G.t("b_board")+"  %d/%d"%[px.size(),int(j.cap)] if _moving() else G.t("b_close")
	if int(j.st) == 0: return G.t("b_open") if P.vel.length() < 0.4 else G.t("b_quay")
	return (G.t("b_last") if last() else G.t("b_next"))+"  "+n
func sub() -> String:
	var j := J(); if j.is_empty(): return ""
	var r := P.dist_text(); if leg().has("gate"): r += "  "+G.t("j_exit")
	return r+"    "+G.t("b_pax")+" %d"%px.size()+"    "+G.t("b_mood")+" %d%%"%int(j.happy)+"    "+plan()
func plan() -> String: # departure time at the station, then the time planned for the next stop and the delay
	var j := J(); if not j.has("dep"): return ""
	if int(j.st) < 2: var w := float(j.dep)-Timetable.now(); return G.tr3(["المغادرة ","Départ ","Departs "])+Timetable.hm(j.dep)+("  -"+P.fmt(w).left(5) if w > 0 else "")
	var d := Timetable.delay(j); var s := G.tr3(["الموعد ","Prévu ","Due "])+Timetable.hm(float(j.dep)+Timetable.at(j,int(j.i))); return s if d < 60.0 else s+"  +%d "%int(d/60.0)+G.tr3(["د","min","min"])
