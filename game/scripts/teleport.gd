class_name Teleport extends RefCounted
# Instant travel to a place chosen on the map. A chase, a mission or a signed contract cannot be skipped with it,
# the way back is remembered, and the player always appears on a checked free spot beside a road.
static var last := -100000
static func block(P: Play) -> Array: # why not now, [] when it is allowed
	if P.police.heat > 0.0: return ["الشرطة تلاحقك: لا انتقال قبل الإفلات منها","La police vous poursuit : voyage impossible","Police are after you: no travel until you escape"]
	if not G.s.job.is_empty(): return ["لديك عقد نقل جارٍ: أنهه أو ألغه أولاً","Contrat de transport en cours : terminez-le d'abord","A transport contract is running: finish it first"]
	if P.ms != "": return ["لديك مهمة جارية: أنهها أو ألغها أولاً","Mission en cours : terminez-la d'abord","A mission is running: finish or cancel it first"]
	if P.seat >= 0: return ["أنت راكب مع صديق: انزل أولاً","Vous êtes passager : descendez d'abord","You are a passenger: get out first"]
	if P.out > 0 or P.fall > 0: return ["لا يمكن الانتقال الآن","Impossible maintenant","Not possible right now"]
	if Time.get_ticks_msec()-last < 3000: return ["انتظر لحظة قبل انتقال آخر","Patientez un instant","Wait a moment before travelling again"]
	return []
static func far(P: Play, d: Dictionary) -> bool: return d.r != G.region or P.me_pos().distance_to(d.p) > 900.0
static func here(P: Play) -> Dictionary: # where the player stands, to come back later
	var p := P.me_pos(); var e: Dictionary = P.plc.at_point(p); return {"r":G.region,"n":e.n,"p":p}
static func spot(W: World, to: Vector3, big: bool) -> Dictionary: # {car, yaw, foot}: a quiet stretch of road close to the wish, checked against walls, relief, bridges and junctions
	if not W is GeoWorld:
		var e := W.near_edge(to,400.0); if e.is_empty(): return {}
		var d: Vector2 = e.dir; var r: Vector2 = Vector2(-d.y,d.x); var c: Vector2 = e.p+r*float(e.hw)*0.5; var f: Vector2 = e.p+r*(float(e.hw)+1.4); var k := W.resolve(f.x,f.y,0.4,W.ground(f.x,f.y)); f += k
		return {"car":Vector3(c.x,0,c.y),"yaw":atan2(-d.x,-d.y),"foot":Vector3(f.x,0,f.y)}
	var g: GeoWorld = W; var best := {}; var bs := 1e18; var t2 := Vector2(to.x,to.z); var hl := 7.5 if big else 2.4
	for rad in [160.0,420.0,1100.0]:
		for e in g.edges_near(to,rad):
			var cl := g.ecls(e); if cl == 0 or cl == 8 or cl == 7 or cl == 1 and g.scale_km == 1 or big and (cl > 4 and cl != 9) or g.elen[e] < 26 or not g._easy(e): continue
			var P2 := g.edge_pts(e); var hw := g.ew(e)*0.5; if hw < 2.0: continue
			var L := 0.0; for q in range(1,P2.size()): L += P2[q].distance_to(P2[q-1])
			var s := 0.0
			for q in range(1,P2.size()):
				var a := P2[q-1]; var b := P2[q]; var l := a.distance_to(b); var n := maxi(1,int(l/9.0))
				for i in n:
					var u := (i+0.5)/n; var m := a.lerp(b,u); var at := s+l*u; if at < g.jr[g.eab[2*e]]+hl+5 or at > L-g.jr[g.eab[2*e+1]]-hl-5: continue
					var sc := m.distance_to(t2)+(18.0 if cl <= 3 else 0.0); if sc >= bs or m.distance_to(t2) > rad: continue
					var d := (b-a)/maxf(l,0.01); var r := Vector2(-d.y,d.x); var c := m+r*(0.0 if hw < 2.6 else hw-1.35 if not big else hw*0.5); var ok := g.terr(c.x,c.y) > 0.25
					for h in [-hl,0.0,hl]: var w: Vector2 = c+d*h; if ok and (g.resolve(w.x,w.y,1.15,g.ground(w.x,w.y)).length() > 0.01 or absf(g.terr(w.x,w.y)-g.terr(c.x,c.y)) > hl*0.22+0.1): ok = false
					if not ok: continue
					var ft := Vector2.INF
					for o in [[1.0,0.9],[-1.0,0.9],[1.0,1.5],[-1.0,1.5],[1.0,0.45],[-1.0,0.45]]:
						var f: Vector2 = m+r*o[0]*(hw+o[1])+d*(3.4+(hl if big else 0.0)); if g.terr(f.x,f.y) > 0.25 and g.resolve(f.x,f.y,0.42,g.ground(f.x,f.y)).length() < 0.01 and absf(g.terr(f.x,f.y)-g.terr(m.x,m.y)) < 0.9: ft = f; break
					if ft == Vector2.INF: continue
					bs = sc; best = {"car":Vector3(c.x,0,c.y),"yaw":atan2(-d.x,-d.y),"foot":Vector3(ft.x,0,ft.y),"e":e}
				s += l
		if not best.is_empty(): break
	return best
static func land(P: Play, to: Vector3, foot: bool) -> bool: # put the player down and clear the place
	var W := P.W; var s := spot(W,to,P.car.heavy and not foot); if s.is_empty() and P.car.heavy: s = spot(W,to,false)
	if s.is_empty(): return false
	for k in range(1,P.seats.size()): if P.seats[k] != null: P.unboard(k)
	P.vel = Vector3.ZERO; P.fall = 0; P.route = PackedVector2Array(); P.rtT = 0.0
	var sd := Landmarks.stand(W,to) if foot else [] # a sight with a place to look at it from
	if sd.size() > 0 and W.resolve(sd[0].x,sd[0].z,0.4,W.ground(sd[0].x,sd[0].z)).length() < 0.05: _walk(P,sd[0],sd[1])
	elif foot: _walk(P,s.foot,s.yaw)
	else: P.driving = true; P.me.visible = false; P.place_car(s.car,s.yaw); P._ignite()
	for t in P.traffic: if t.p.distance_to(P.me_pos()) < 60.0: P.tr.hide_car(t)
	last = Time.get_ticks_msec(); return true
static func _walk(P: Play, f: Vector3, y: float) -> void:
	P.driving = false; P.eon = false; P.hp = f; P.hp.y = P.W.ground(f.x,f.z); P.hyaw = y; P.hspd = 0; P.look = Vector2(y,0.0); P.emote = 0; P.me.visible = true; P.cpos = P.hp+Vector3(sin(y),1.0,cos(y))*4.0
static func to_car(P: Play) -> bool: # beside the player's own vehicle
	var f := P.fwd(P.yaw); for o in [1.75,-1.75,2.6,-2.6]:
		var p: Vector3 = P.pos+Vector3(f.z,0,-f.x)*o*(1.0 if not P.car.heavy else 1.4); p.y = P.W.ground(p.x,p.z,P.pos.y+0.5); if P.W.resolve(p.x,p.z,0.36,p.y).length() < 0.05: _walk(P,p,P.yaw); last = Time.get_ticks_msec(); return true
	return false
