class_name Clando extends RefCounted
# The unlicensed cab of every Algerian motorway: now and then somebody waits on the hard shoulder ahead. Stop beside them and they get in,
# name a real place and pay the announced price on arrival. It feeds the trips and the money that already exist (Play.board, trip, _win).
var P: Play; var W; var q := {}; var t := 12.0; var rng := RandomNumberGenerator.new(); var gone := 0.0; var near := 1e9
func setup(p: Play) -> void: P = p; W = p.W; rng.randomize()
func waiting() -> bool: return not q.is_empty() and q.st in ["hitch","come"]
func dist() -> int: return int(maxf(0.0,P.pos.distance_to(q.p)-4.0)*W.scale_km)
func clear() -> void:
	if q.is_empty(): return
	P.crowd.peds.erase(q); if is_instance_valid(q.n): q.n.queue_free()
	q = {}; t = rng.randf_range(50,110)
func _spot(ahead: float) -> Array: # [place on the hard shoulder, direction of travel]
	var d := Vector2(P.vel.x,P.vel.z).normalized()
	if W is Motorway:
		var l: Vector3 = W.loc(P.pos.x,P.pos.z); var s := 1.0 if l.y >= 0 else -1.0; var k: float = l.x+s*ahead/W.total*Motorway.M; var y: float = W.yaw_at(k)
		for w in Motorway.WORKS: if absf(wrapf(k/Motorway.M-w[0],-0.5,0.5))*W.total < 220.0: return []
		return [W.at(k,15.4*s),P.fwd(y)*s]
	if not W.geo: return []
	var e: Dictionary = W.near_edge(P.pos,30.0,d); if e.is_empty() or not W.ecls(e.e) in [0,1,9]: return []
	var c := P.pos; var f := d; var s := 0.0 # follow the same road forward
	while s < ahead:
		c += Vector3(f.x,0,f.y)*25.0; s += 25.0; c.y = W.ground(c.x,c.z,c.y); e = W.near_edge(c,30.0,f); if e.is_empty() or e.e < 0 or not W.ecls(e.e) in [0,1,9]: return []
		var g: Vector2 = e.dir; if g.dot(f) < 0.0: if W.eone(e.e) != 0: return []
		f = g if g.dot(f) >= 0 else -g; c = Vector3(e.p.x,c.y,e.p.y)
	if W.dks.ad.has(e.e) or W.elen[e.e] < 60.0: return []
	var r := Vector2(-f.y,f.x); var p: Vector2 = e.p+r*(e.hw-0.55); var w := Vector3(p.x,W.ground(p.x,p.y),p.y); var o: Dictionary = W.near_edge(w,20.0,f); if o.is_empty() or o.e != e.e: return []
	return [w,Vector3(f.x,0,f.y)]
func _dest(p: Vector3) -> Array:
	if W is Motorway:
		var s := 1.0 if W.loc(p.x,p.z).y >= 0 else -1.0; var L := []; for z in Motorway.Z: var g: Vector3 = W.at((z[2]+z[3])*0.5*Motorway.M,11.0*s); if g.distance_to(p) > 900: L.append([z[1],g])
		return L[rng.randi()%L.size()]
	var L: Array = W.dests().filter(func(d): return d[1].distance_to(p) > 900 and d[1].distance_to(p) < 6000)
	for h in W.places: if h[2] == "hood" and h[0] != "" and h[1] != "": var g := Vector3(h[3],0,h[4]); var d := g.distance_to(p); if d > 900 and d < 4500: L.append([[h[0],h[1],h[1]],g])
	for k in 8:
		if L.is_empty(): return []
		var d: Array = L[rng.randi()%L.size()]; var e: Dictionary = W.near_edge(d[1],120.0); L.erase(d); if not e.is_empty() and e.e >= 0: return [d[0],Vector3(e.p.x,W.ground(e.p.x,e.p.y),e.p.y)]
	return []
func place(ahead: float) -> bool:
	var s := _spot(ahead); if s.is_empty(): return false
	var d := _dest(s[0]); if d.is_empty(): return false
	var L: float = P._rl(s[0],d[1]); if L < 500: return false
	var lk := G.rand_look(rng); var h := Human.new().setup(G.look(lk),true); P.crowd.add_child(h); var f: Vector3 = s[1]; near = 1e9; gone = 0.0
	q = {"n":h,"p":s[0],"f":Vector3(f.z,0,-f.x),"st":"hitch","t":1e9,"v":1.3,"cool":0.0,"lk":lk,"id":0,"like":3,"keep":true,"dest":d,"fee":clampi(int(200+L*0.7)/50*50,300,9000),"len":L}; P.crowd.peds.append(q); G.snd("coin",0.35,0.8); return true
func tick(dt: float) -> void:
	if q.is_empty():
		t -= dt; if t > 0 or not P.driving or P.seat >= 0 or P.ms != "" or P.nav or P.car.bike or P.car.heavy or P.free_seat() < 1 or P.vel.length() < 12 or P.police.level() > 0: return
		t = 4.0; if place(rng.randf_range(380,560)): return
		return
	if q.st == "ride": gone += dt; return
	if q.st in ["fall","up","angry","flee","dodge"] or not P.driving or P.ms != "" and P.ms != "trip": clear(); return
	if q.st in ["walk","stand","look"]: q.st = "hitch"; q.t = 1e9
	var d := P.pos.distance_to(q.p); near = minf(near,d); if d > near+90.0 or d > 1400: clear(); return
	if q.st == "hitch" and d < 15.0 and P.vel.length() < 1.6 and P.free_seat() > 0: q.st = "come"; q.t = 14.0; P.say(q,"accept",1.95)
func left(w: Dictionary) -> void: if not q.is_empty() and is_same(w,q): q.keep = false; q = {}; t = rng.randf_range(50,110) # got out: an ordinary pedestrian from now on
