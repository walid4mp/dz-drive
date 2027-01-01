class_name Crowd extends Node3D
# People on the pavements. States: walk stand talk phone hitch dodge fall up angry flee look come ride wait
var P: Play; var W: World; var rng := RandomNumberGenerator.new(); var peds := []; var near := PackedInt32Array(); var np := Vector3(1e9,0,0)
func setup(p: Play) -> void:
	P = p; W = p.W; rng.randomize()
	for k in [8,16,24,34][int(G.s.q)]: var lk := G.rand_look(rng); var h := Human.new().setup(G.look(lk),true); add_child(h); peds.append({"n":h,"p":Vector3(0,-500,0),"f":Vector3.FORWARD,"st":"off","t":0.0,"v":rng.randf_range(1.05,1.65),"cool":0.0,"lk":lk,"id":k,"like":0})
	scan(true); for q in peds: spawn(q,true)
func scan(force := false) -> void:
	var c := P.me_pos(); if not force and c.distance_to(np) < 30: return
	np = c; near = PackedInt32Array(); for e in W.edges_near(c,130.0): if W.ecls(e) in [2,3,4,5,8,1] and (W.eside(e) > 0.5 or W.geo and W.scale_km == 1 and W.ecls(e) == 5) and W.elen[e] > 12: near.append(e)
	if W.geo: for e in W.edges_near(c,45.0): if near.has(e): near.append(e); near.append(e); near.append(e) # most people where the player can see them
func so(e: int) -> float: # where people walk; in small streets on the inner side, past the parked cars
	if W.geo and W.ecls(e) in [4,5] and W.eside(e) >= 1.6: return W.ew(e)*0.5+clampf(W.eside(e)*0.8,1.6,2.2)
	if W.geo and W.ecls(e) == 5 and W.eside(e) <= 0.5: return maxf(0.6,W.ew(e)*0.5-0.45) # alleys without a pavement
	return W.ew(e)*0.5+clampf(W.eside(e)*0.55,0.5,1.4)
func spawn(q: Dictionary, any := false) -> void:
	q.st = "off"; q.p = Vector3(0,-500,0); q.n.visible = false; if near.is_empty(): return
	var c := P.me_pos(); var far := 72.0 if P.pulse.hood > 0.7 else 120.0 # in a busy street they stay where they can be seen
	for k in 10:
		var e := near[rng.randi()%near.size()]; var dir := 1 if rng.randf() < 0.5 else -1; var pts := W.lane(e,dir,so(e)); if pts.size() < 2: continue
		var i := rng.randi()%(pts.size()-1); var g := pts[i].lerp(pts[i+1],rng.randf()); var p := Vector3(g.x,W.eground(e,g.x,g.y),g.y); var d := p.distance_to(c); if d > far or d < (6.0 if any else 34.0) or W.resolve(g.x,g.y,0.3).length() > 0.05: continue
		var r := rng.randf(); q.merge({"e":e,"dir":dir,"pts":pts,"i":i+1,"p":p,"st":"walk" if r < 0.68 else "stand" if r < 0.78 else "phone" if r < 0.87 else "hitch" if r < 0.94 else "talk","t":rng.randf_range(12,40)},true); var dd := (pts[i+1]-pts[i]).normalized(); q.f = Vector3(dd.x,0,dd.y); var rr := Vector3(-q.f.z,0,q.f.x)
		if q.st == "hitch" and W.ecls(e) == 5: q.st = "walk"
		if q.st in ["stand","phone","hitch"]: q.f = -rr
		if q.st == "talk": for o in peds: if o != q and o.st == "walk" and o.p.distance_to(c) > 34: o.p = p+q.f*1.1; o.p.y = W.ground(o.p.x,o.p.z,p.y); o.f = -q.f; o.st = "talk"; o.t = q.t; o.e = e; o.dir = dir; o.pts = pts; o.i = i+1; break
		q.n.visible = true; return
func _next(q: Dictionary, lim: int) -> void: # fewer people at night and in empty places
	if q.id < lim: spawn(q)
	elif q.st != "off": q.st = "off"; q.p = Vector3(0,-500,0); q.n.visible = false
func nearest(p: Vector3, r: float) -> Dictionary:
	var b := {}; for q in peds: if not q.st in ["off","ride","fall","flee"]: var d: float = q.p.distance_to(p); if d < r: r = d; b = q
	return b
func tick(dt: float) -> void:
	scan(); P.pulse.tick(dt); var c := P.me_pos(); var lim := P.pulse.people(peds.size())
	for q in peds:
		if q.st == "ride": continue
		var d2: float = q.p.distance_squared_to(c); if not q.get("keep",false) and (d2 > (9600.0 if P.pulse.hood > 0.7 else 19600.0) or q.st == "off" or q.id >= lim and d2 > 2500 and q.st in ["walk","stand","phone"]): _next(q,lim); if q.st == "off": continue
		q.t -= dt; q.cool -= dt; var mode := 0; var sp := 0.0; _cars(q,dt)
		match q.st:
			"walk":
				var pts: PackedVector2Array = q.pts; var g := pts[q.i]-Vector2(q.p.x,q.p.z)
				if g.length() < 0.5:
					q.i += 1; if q.i >= pts.size(): _turn(q)
				else: q.f = q.f.lerp(Vector3(g.x,0,g.y).normalized(),minf(1,dt*5)).normalized(); sp = q.v
				if q.t < 0: q.t = rng.randf_range(4,12); q.st = "stand" if rng.randf() < 0.4 else "walk"
			"stand": if q.t < 0: q.st = "walk"; q.t = rng.randf_range(15,50)
			"phone": mode = 8; if q.t < 0: q.st = "walk"; q.t = 30.0
			"talk": mode = 4; if q.t < 0: q.st = "walk"; q.t = 30.0
			"hitch": mode = 5; if q.t < 0: q.st = "walk"; q.t = 40.0
			"look": var g: Vector3 = q.at-q.p; g.y = 0; if g.length() > 5: sp = 2.4; q.f = g.normalized()
			"dodge": sp = 5.0; if q.t < 0: q.st = "angry"; q.t = 2.0; P.say(q,"dodge",1.95)
			"fall": mode = 6; if q.t < 0: q.st = "up"; q.t = 0.9
			"up": mode = 9; if q.t < 0: q.st = "angry"; q.t = 4.0; if q.cool < 0: P.say(q,"hit_hard" if q.get("hard",false) else "hit_light",1.95); q.cool = 5.0
			"angry": mode = 4; var g: Vector3 = c-q.p; g.y = 0; q.f = g.normalized(); if q.t < 0: q.st = "walk"; q.t = 30.0; q.hard = false
			"flee": sp = 5.2; if q.t < 0: q.st = "walk"; q.t = 30.0
			"come": # walks to the passenger side, then boards
				var tg := P.pos+Vector3(-P.fwd(P.yaw).z,0,P.fwd(P.yaw).x)*1.7; var g: Vector3 = tg-q.p; g.y = 0; sp = 3.2; q.f = g.normalized(); if g.length() < 1.0: P.board(q); continue
				if P.vel.length() > 5 or q.t < 0: q.st = "walk"; q.t = 20.0
		if q.st == "look" and q.t < 0: q.st = "walk"; q.t = 30.0
		if sp > 0:
			q.p += q.f*sp*dt; if d2 < 3600 and not (q.st == "walk"): var r := W.resolve(q.p.x,q.p.z,0.3,q.p.y); q.p.x += r.x; q.p.z += r.y
		q.p.y = W.ground(q.p.x,q.p.z,q.p.y); if q.st == "walk" and not W.geo: q.p.y = 0.17
		q.n.position = q.p; q.n.rotation.y = lerp_angle(q.n.rotation.y,atan2(-q.f.x,-q.f.z),minf(1,dt*8)); q.n.visible = d2 < 14400; if d2 < 6400 or Engine.get_physics_frames()%3 == q.id%3: q.n.animate(dt if d2 < 6400 else dt*3,sp,mode)
func _turn(q: Dictionary) -> void:
	var node: int = W.eab[2*q.e+1] if q.dir > 0 else W.eab[2*q.e]; var op := []
	for e in W.adj[node]: if W.eside(e) > 0.5: op.append([e,1 if W.eab[2*e] == node else -1])
	if op.is_empty(): op = [[q.e,-q.dir]]
	var c: Array = op[rng.randi()%op.size()]; q.e = c[0]; q.dir = c[1]; q.pts = W.lane(q.e,q.dir,so(q.e)); q.i = 0
func _cars(q: Dictionary, _dt: float) -> void: # react to the player's vehicle
	if not P.driving or q.st in ["fall","up","come"]: return
	var d: Vector3 = q.p-P.pos; if d.length_squared() > 400 or absf(d.y) > 3: return
	d.y = 0; var v := P.vel.length(); var f := P.fwd(P.yaw); var r := Vector3(-f.z,0,f.x); var al := d.dot(f); var la := d.dot(r); var hl: float = P.car.spec.L*0.5; var hw: float = P.car.spec.W*0.5
	if absf(al) < hl+0.25 and absf(la) < hw+0.25:
		if v > 2.2: hit(q,v,P.vel.normalized())
		else: q.p += r*signf(la)*(hw+0.3-absf(la))
	elif v > 3.5 and q.st != "dodge" and P.vel.dot(d) > 0 and d.length() < v*0.75+1.5 and absf(la) < hw+0.7 and rng.randf() < (0.16 if v < 14 else 0.06): q.st = "dodge"; q.t = 0.7; q.f = r*(1.0 if la >= 0 else -1.0)
func hit(q: Dictionary, v: float, dir: Vector3) -> void:
	q.st = "fall"; q.hard = v > 8; q.t = 2.2 if v < 8 else 5.0; q.p += dir*minf(v*0.12,1.6); P.snd3("thud",q.p,1.0); P.crime(0.35 if v < 8 else 1.0); P.vel *= 0.8
	if v > 8: for o in peds: if o != q and o.st in ["walk","stand","phone","talk"] and o.p.distance_to(q.p) < 30: o.st = "look"; o.at = q.p; o.t = 12.0; if o.cool < 0 and rng.randf() < 0.4: o.cool = 9.0; P.say(o,"helper",1.95)
	if v > 8: P.police.ambulance(q)
func horn(p: Vector3) -> void:
	for q in peds:
		var d: float = q.p.distance_to(p); if d > 16 or q.st in ["off","ride","fall","up"]: continue
		if q.st == "hitch" and P.vel.length() < 4 and P.free_seat() >= 0: q.st = "come"; q.t = 12.0; P.say(q,"accept",1.95); continue
		q.f = (p-q.p).normalized(); q.f.y = 0; q.f = q.f.normalized()
		if q.cool < 0 and rng.randf() < 0.5: q.cool = 8.0; P.say(q,"horn_ped",1.95); if q.st == "walk": q.st = "stand"; q.t = 1.6
func shot(from: Vector3, dir: Vector3) -> Dictionary: # paint marker
	var b := {}; var bd := 45.0
	for q in peds: if q.st != "off" and q.st != "ride": var d: Vector3 = q.p+Vector3(0,1.1,0)-from; var al := d.dot(dir); if al > 0 and al < bd and (d-dir*al).length() < 0.55: bd = al; b = q
	return b

func adopt(h: Human, _sd: int) -> void: # a passenger who got off walks away and disappears round the corner
	var t := h.create_tween(); var d := Vector3(sin(h.rotation.y),0,cos(h.rotation.y))*-1.0; var p := h.position; t.tween_method(func(k: float): var q := p+d*k*9.0; q.y = W.ground(q.x,q.z)+0.02; h.position = q; h.animate(get_physics_process_delta_time(),1.5,0),0.0,1.0,6.0); t.tween_callback(h.queue_free)
