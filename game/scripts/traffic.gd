class_name Traffic extends Node3D
# BOT drivers on the shared road network: lanes, traffic lights, honking, waiting, overtaking a parked player
var P: Play; var W: World; var rng := RandomNumberGenerator.new(); var near := PackedInt32Array(); var fl: FleetTrucks; var nt := 0.0; var np := Vector3(1e9,0,0)
const IDS := ["symbol","atlas","taxi","scooter","hilux","hino","clio","urbain","logan","actros","p301","golf7","boxer","vespa","picanto","isuzu","taxi","inter","clio4","symbol","p208","liberty","ranger","accent","pksedan","golf2","pkhatch","pkvan","pkcompact","pkwagon","pksuv","pkcoupe"]
func setup(p: Play) -> void:
	P = p; W = p.W; rng.randomize()
	var mw := W is Motorway; var F: Array = W.fleet() if mw else IDS
	for k in ([12,18,26,34] if mw else [9,13,18,24])[int(G.s.q)]:
		var c := CarVis.new().setup(F[k],Color(1,0.68,0.02) if F[k] == "taxi" else W.tone(rng) if mw else G.PAINT[rng.randi()%10],[0,5,3,1,2][k%5],0,rng.randi()%8); add_child(c); c.light(); if mw: c.thin()
		if c.bike: c.set_rider(G.look(G.rand_look(rng)),true)
		var h: bool = c.heavy; if h: cheap(c.body,Vector3(c.spec.W*0.94,c.spec.H*0.78,c.spec.L*0.97),Vector3(0,c.spec.H*0.58,0))
		if h: c.paint([Color(0.92,0.92,0.94),Color(0.10,0.25,0.55),Color(0.75,0.12,0.10),Color(0.95,0.62,0.08)][k%4])
		P.traffic.append({"n":c,"v":0.0,"p":Vector3(0,-500,0),"d":Vector3.FORWARD,"on":false,"bike":c.bike,"cool":0.0,"kind":"car"})
	if P.traffic.size() > 9:
		var a: Dictionary = P.traffic[9]; var t := Trailer.new().setup("tbox",Color(0.93,0.93,0.95),1); t.livery("WHSTO LOGISTICS"); cheap(t,Vector3(t.spec.W*0.94,2.7,float(t.spec.z1)-float(t.spec.z0)),Vector3(0,2.3,(float(t.spec.z1)+float(t.spec.z0))*0.5))
		add_child(t); t.visible = false; a.tl = t # one articulated lorry on the roads
	scan(true); for t in P.traffic: spawn(t,true)
	fl = FleetTrucks.new(); fl.setup(self)
static func cheap(n: Node3D, size: Vector3, at: Vector3) -> void: # long vehicles in traffic: coarser far meshes, and the shadow is thrown by a box
	for m in n.find_children("*","MeshInstance3D",true,false): m.lod_bias = 0.25; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var b := MeshInstance3D.new(); var q := BoxMesh.new(); q.size = size; b.mesh = q; b.position = at; b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; n.add_child(b)
func scan(force := false) -> void:
	var c := P.me_pos(); if not force and c.distance_to(np) < 40: return
	np = c; near = PackedInt32Array(); for e in W.edges_near(c,240.0 if W.scale_km == 1 else 700.0): var k := W.ecls(e); if (k <= 5 or k == 9) and W.elen[e] > 14: near.append(e)
	if W.geo and W.scale_km == 1: for e in W.edges_near(c,110.0): if near.has(e) and W.ecls(e) <= 5: near.append(e); near.append(e) # more of them on the streets around the player
static func offs(w: World, e: int, l: int) -> float:
	var hw := w.ew(e)*0.5
	if w.edual(e): var s := (hw-1.4)/3.0; return 1.4+s*(0.5+l%3)
	if w.eone(e): return 0.0 if hw < 2.9 else hw*(0.42 if l%2 else -0.30)
	return maxf(hw*0.5,1.3) if hw < 5.5 else hw*0.42
func hide_car(t: Dictionary) -> void: t.on = false; t.p = Vector3(0,-500,0); t.n.visible = false; if t.has("tl"): t.tl.visible = false
func body(t: Dictionary) -> Array: # centres of the circles that make up a long vehicle
	var o := []; var hl: float = t.n.spec.L*0.5-1.3; for q in ([1.0,0.33,-0.33,-1.0] if hl > 3.0 else [1.0,-1.0]): o.append(t.p+t.d*hl*q)
	if t.has("tl") and t.tl.visible: for q in 5: o.append(t.tl.global_position+t.tl.global_basis.z*(0.8+q*2.6))
	return o
func _tow(t: Dictionary, dt: float) -> void: # the trailer follows the kingpin
	var tl: Trailer = t.tl; var h: Vector3 = t.n.global_transform*Vector3(0,0,t.n.spec.hitch); var D: float = tl.spec.D
	if not tl.visible or t.get("T",Vector3.ZERO).distance_to(h) > D*2.0: t.T = h-t.d*D; tl.visible = true
	var u: Vector3 = h-t.T; u.y = 0; u = u.normalized(); t.T = h-u*D; var b0 := atan2(-t.d.x,-t.d.z); var b1 := angle_difference(b0,atan2(-u.x,-u.z)); if absf(b1) > 1.15: var b2 := b0+signf(b1)*1.15; u = Vector3(-sin(b2),0,-cos(b2)); t.T = h-u*D # the front corners would meet the cab
	t.T.y = W.ground(t.T.x,t.T.z,t.p.y); var z: Vector3 = (t.T-h).normalized(); var x := Vector3.UP.cross(z).normalized(); tl.global_transform = Transform3D(Basis(x,z.cross(x),z),h); tl.yaw = atan2(-u.x,-u.z); tl.roll(dt,t.v)
func spawn(t: Dictionary, any := false) -> void:
	hide_car(t); if t.has("co"): t.gone = true; return # a company vehicle: its own timetable brings it back
	if near.is_empty(): return
	var c := P.me_pos(); var far := 185.0 if W is Motorway else 230.0 if W.scale_km == 1 else 420.0
	for k in 14:
		var e := near[rng.randi()%near.size()]; if W.ecls(e) == 5 and rng.randf() < 0.45: continue
		if t.has("tl") and W.ecls(e) > 3 and W.ecls(e) != 9 and k < 12: continue # long lorries keep to the main roads
		var dir := 1 if W.eone(e) or rng.randf() < 0.5 else -1; var ln := rng.randi()%3; var pts := W.lane(e,dir,offs(W,e,ln)); if pts.size() < 2: continue
		var i := rng.randi()%(pts.size()-1); var q := pts[i].lerp(pts[i+1],rng.randf()); var p := Vector3(q.x,W.eground(e,q.x,q.y),q.y); var d := p.distance_to(c)
		if d > far or d < (22.0 if any else 85.0): continue
		if not any and P.vel.length() > 14 and (p-c).dot(P.vel) < 0 and rng.randf() < 0.8: continue
		if W is Motorway and (p-c).dot(P.fwd(P.yaw)) < 10.0 and rng.randf() < 0.75: continue # most of them ahead of the player
		var free := true; for o in P.traffic: if o.on and o.p.distance_to(p) < (13 if not o.n.heavy and not t.n.heavy else 24): free = false
		if not free: continue
		t.merge({"e":e,"dir":dir,"ln":ln,"pts":pts,"i":i+1,"p":p,"on":true,"v":7.0,"sh":0.0,"shw":0.0,"wait":0.0,"stuck":0.0,"stop":-1,"block":0.0,"honk":0.0,"rush":0.0,"halt":0.0},true); var dd := (pts[i+1]-pts[i]).normalized(); t.d = Vector3(dd.x,0,dd.y); t.n.visible = true; return
func grow(t: Dictionary) -> void: # append a curve and the next road
	var node: int = W.eab[2*t.e+1] if t.dir > 0 else W.eab[2*t.e]; var op := []
	for e in W.adj[node]:
		if e == t.e: continue
		var k := W.ecls(e); if k > 5 and k != 9: continue
		var d := 1 if W.eab[2*e] == node else -1; if d < 0 and W.eone(e): continue
		op.append([e,d]); if k <= 3 or k == 9: op.append([e,d])
	var pts: PackedVector2Array = t.pts; var a := pts[-1]; var da := (pts[-1]-pts[-2]).normalized(); t.stop = pts.size()-1; t.node = node; t.sd = da
	if t.has("co"): # a company vehicle follows its contract
		t.co.k += 1; if t.co.k >= t.co.E.size(): t.end = true; return
		op = [t.co.E[t.co.k]]
	elif t.has("tl") and op.size() > 1: op = _wide(op,da)
	var c: Array = op[rng.randi()%op.size()] if op.size() else [t.e,-t.dir]
	if op.is_empty() and W.eone(t.e): t.end = true; return
	var nx := W.lane(c[0],c[1],offs(W,c[0],t.ln)); var b := nx[0]; var db := (nx[1]-nx[0]).normalized(); var m := (a+b)*0.5; var cr := da.cross(db)
	if absf(cr) > 0.15: var u := (b-a).cross(db)/cr; if u > 0 and u < 60: m = a+da*u
	for k in range(1,7): var f := k/7.0; pts.append(a.lerp(m,f).lerp(m.lerp(b,f),f))
	pts.append_array(nx); t.pts = pts; t.e = c[0]; t.dir = c[1]
func _wide(op: Array, da: Vector2) -> Array: # turns an articulated lorry can take: gentle ones on main roads first, otherwise the straightest
	var g := []; var best := []; var bd := -2.0
	for o in op:
		var p := W.edge_pts(o[0]); var d := (p[1]-p[0]).normalized() if o[1] > 0 else (p[-2]-p[-1]).normalized(); var x := da.dot(d); if x > bd: bd = x; best = o
		if x > 0.35 and (W.ecls(o[0]) <= 3 or W.ecls(o[0]) == 9): g.append(o)
	return g if g.size() > 0 else [best]
func tick(dt: float) -> void:
	fl.tick(dt)
	nt -= dt; if nt < 0: nt = 0.7; scan()
	var me := P.me_pos(); var lim := 270.0 if W.scale_km == 1 else 480.0; var obs := [[P.pos,P.fwd(P.yaw),1.9,true]]; if not P.driving and P.seat < 0: obs.append([P.hp,Vector3.FORWARD,0.5,true])
	obs.append_array(P.rig.points()); if P.jobs: obs.append_array(P.jobs.points())
	for t in P.traffic:
		if not t.on: continue
		var hl: float = t.n.spec.L*0.5-1.6
		if t.has("tl") and t.tl.visible: for q in body(t): obs.append([q,t.d,1.9,false,t])
		elif hl < 1.6: obs.append([t.p,t.d,1.9,false,t])
		else: for q in [1.0,0.33,-0.33,-1.0]: obs.append([t.p+t.d*hl*q,t.d,1.9,false,t])
	for k in P.remotes: if P.remotes[k].car.visible: obs.append([P.remotes[k].car.position,-P.remotes[k].car.basis.z,1.9,false])
	for q in P.crowd.peds: if q.p.distance_squared_to(me) < 6400: obs.append([q.p,q.f,0.5,false])
	for c in P.police.cars: if c.on: obs.append([c.p,c.d,1.9,false])
	var cap := P.pulse.traffic(P.traffic.size()); var no := 0
	for t in P.traffic:
		if P.ms == "race": hide_car(t); continue
		no += 1
		if not t.on or t.p.distance_to(me) > lim or t.has("end"):
			t.erase("end"); if no > cap and not t.has("co"): hide_car(t); continue # the hour and the district decide how full the road is
			spawn(t); if not t.on: continue
		_drive(t,dt,obs,me)
func _drive(t: Dictionary, dt: float, obs: Array, me: Vector3) -> void:
	var pts: PackedVector2Array = t.pts; var p2: Vector2 = Vector2(t.p.x,t.p.z)-Vector2(t.d.z,-t.d.x)*t.sh; var k := W.ecls(t.e); var top: float = {0:25.0,1:20.0,2:14.5,3:13.0,4:11.5,9:29.0}.get(k,8.5); if W.scale_km > 1 and k < 4: top = 24.0
	if t.rush > 0: t.rush -= dt; top *= 1.35
	var left := 0.0; for q in range(t.i,mini(pts.size(),t.i+12)): left += pts[q].distance_to(pts[q-1])
	if left < 30 and pts.size()-t.i < 12: grow(t); if t.has("end"): return
	pts = t.pts; var want := top; var ahd: Vector2 = pts[mini(t.i+2,pts.size()-1)]-p2; if ahd.length() > 0.5: want = minf(want,lerpf(top,4.5,clampf(Vector2(t.d.x,t.d.z).angle_to(ahd)*signf(Vector2(t.d.x,t.d.z).angle_to(ahd))*1.5,0,1)))
	if t.stop > t.i and t.stop < pts.size():
		var ds: float = p2.distance_to(pts[t.stop]); if ds < 40 and W.sig[t.node] == 1 and SignalPost.state(t.sd,t.node) > 0 and W.deg[t.node] > 2: want = minf(want,maxf(0.0,(ds-2.5)*0.8))
		elif ds < 14 and W.deg[t.node] > 2 and k > 2: want = minf(want,6.5)
	var blk = null; var bah := 99.0; var side := Vector3(-t.d.z,0,t.d.x); var pp: Vector3 = t.p
	for o in obs:
		if o.size() > 4 and is_same(o[4],t): continue
		var d: Vector3 = o[0]-pp; if absf(d.y) > 4: continue
		d.y = 0; var ah := d.dot(t.d); if ah <= 0 or ah > 26: continue
		var la := absf(d.dot(side)); var wd: float = 1.7 if o[2] > 1 else 1.3; if absf(o[1].dot(side)) > 0.6 and o[2] > 1: wd = 2.6
		if la < wd and ah < bah: if ah < 4.6+t.v*1.1 or ah < 12: bah = ah; blk = o; want = minf(want,maxf(0.0,(ah-6.2)*1.1))
	if t.halt > 0: t.halt -= dt; want = 0.0
	# the player blocks the road: honk, complain, wait, then pass on the left when it is clear
	if blk != null and blk[3] and bah < 11 and t.v < 1.0:
		t.block += dt; t.honk -= dt
		if t.block > 2.2 and t.honk <= 0: t.honk = rng.randf_range(3.5,6.0); P.snd3("horn",t.p,1.5 if t.bike else rng.randf_range(0.9,1.15)); if t.cool <= 0: t.cool = 6.0; P.say(t,"blocked",2.0)
		if t.block > 7.0 and t.shw == 0:
			var clear := true
			for o in obs:
				if o.size() > 4 and is_same(o[4],t): continue
				if is_same(o,blk): continue
				var d: Vector3 = o[0]-pp; d.y = 0; var ah := d.dot(t.d); var la := d.dot(side); if ah > -5 and ah < 26 and la < -1.2 and la > -5.0: clear = false
			var q2: Vector3 = pp+t.d*8.0-side*3.3; if W.resolve(q2.x,q2.z,1.0).length() > 0.01: clear = false
			if clear: t.shw = -3.3; t.pass = 5.0
			else: t.block = 3.5
	else: t.block = maxf(0.0,t.block-dt*0.5)
	if t.shw != 0: t.pass -= dt; want = maxf(want,3.5) if bah > 7 or absf(t.sh) > 1.6 else want; if t.pass < 0: t.shw = 0.0
	t.sh = move_toward(t.sh,t.shw,dt*1.7); t.cool -= dt; t.v = move_toward(t.v,want,dt*(3.6 if want > t.v else 11.0)); t.stuck = t.stuck+dt if t.v < 0.3 else 0.0
	if t.stuck > 45 or t.stuck > 14 and (blk == null or not blk[3]) and pp.distance_to(me) > 30: spawn(t); return
	var mv: float = t.v*dt
	while mv > 0 and t.i < pts.size():
		var dd: Vector2 = pts[t.i]-p2; var l: float = dd.length(); if l <= mv: p2 = pts[t.i]; mv -= l; t.i += 1
		else: p2 += dd/l*mv; mv = 0
	if t.i >= pts.size(): spawn(t); return
	var hd: Vector2 = pts[t.i]-p2; if hd.length() > 0.6: t.d = t.d.lerp(Vector3(hd.x,0,hd.y).normalized(),minf(1.0,dt*(3.0+t.v*0.7))).normalized()
	p2 += Vector2(t.d.z,-t.d.x)*t.sh; t.p = Vector3(p2.x,W.ground(p2.x,p2.y,t.p.y),p2.y); var n: CarVis = t.n; n.position = t.p; var pit := 0.0; if W.geo: var f := p2+Vector2(t.d.x,t.d.z)*2.0; pit = atan2(W.ground(f.x,f.y,t.p.y)-t.p.y,2.0)
	n.rotation = Vector3(pit,atan2(-t.d.x,-t.d.z),0); if pp.distance_squared_to(me) < 10000: n.animate(dt,t.v,0,want < t.v-0.5)
	if t.has("tl"): _tow(t,dt)
	if t.i > 40: t.pts = pts.slice(t.i-2); t.stop -= t.i-2; t.i = 2
func horn(p: Vector3, f: Vector3) -> void: # the player honked: drivers in front speed up and move over
	for t in P.traffic:
		if not t.on: continue
		var d: Vector3 = t.p-p; if d.length() > 30 or d.normalized().dot(f) < 0.8 or t.d.dot(f) < 0.3: continue
		if t.has("co"): t.rush = 5.0; t.cool = 9.0; P.speak(t,["أهلا يا مدير، كل شيء على ما يرام","الحمولة في أمان يا مدير","نوصل في الوقت إن شاء الله"][rng.randi()%3],float(t.n.spec.H)+0.3); continue
		t.rush = 5.0; if not W.eone(t.e) and t.v > 2: t.shw = 0.9; t.pass = 3.0
		if t.cool <= 0 and rng.randf() < 0.55: t.cool = 9.0; P.say(t,"horn_car",2.0)
func bumped(t: Dictionary, sp: float) -> void:
	t.halt = 2.5 if sp < 7 else 6.0; t.v = 0.0; if t.cool <= 0: t.cool = 6.0; P.say(t,"hit_light" if sp < 7 else "hit_hard",2.0)
