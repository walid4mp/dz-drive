class_name Jobs extends Node3D
const OP := ["","",""]; const RG := {"algiers":0,"oran":1,"constantine":2,"annaba":3,"guelma":9}; const CT := {"algiers":"Alger","oran":"Oran","constantine":"Constantine","annaba":"Annaba","guelma":"Guelma"}
static var KM: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dz/km.json")) if FileAccess.file_exists("res://dz/km.json") else {}
var P: Play; var W: World; var wk := {}; var mark: MeshInstance3D; var helped := false; var says := 0.0; var guide: Human; var bus: BusLine; var held := false; var chk := 0.0; var bay := -1; var tw := 0.0; var road: RoadLife
func setup(p: Play) -> void:
	P = p; W = p.W; var b := ML.MB.new(); for q in [[-1.75,0.0,0.18,12.0],[1.75,0.0,0.18,12.0],[0.0,6.0,3.7,0.25],[0.0,-6.0,3.7,0.25]]: b.bx(Vector3(q[0],0.0,q[1]),Vector3(q[2],0.05,q[3]),Color(0.15,1.0,0.45,0.85))
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.vertex_color_use_as_albedo = true; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.disable_fog = true; mark = MeshInstance3D.new(); mark.mesh = b.commit(ArrayMesh.new(),m); mark.visible = false; add_child(mark); bus = BusLine.new(); add_child(bus); bus.setup(self); road = RoadLife.new(); add_child(road); road.setup(self)
func J() -> Dictionary: return G.s.job
func on() -> bool: return not G.s.job.is_empty()
func cargo() -> bool: return on() and G.s.job.t == "cargo"
func points() -> Array: return [] if wk.is_empty() else wk.fl.map(func(f): return [f.global_position,P.fwd(f.global_rotation.y),0.9,false])
func on_vehicle() -> void: if is_inside_tree() and P.active: restore()
func unhook() -> void:
	if not wk.is_empty(): P.toast(G.t("j_wait")); return
	P.rig.drop()
func doors() -> void:
	if P.vel.length() > 1.0: return
	P.car.op.group(-1,not P.car.op.any_open()); G.snd("busdoor",0.7)
# ------------------------------------------------------------ places and distances
static func city_km(a: String, b: String) -> float: var i: int = KM.n.find(a); var j: int = KM.n.find(b); return 0.0 if i < 0 or j < 0 else float(KM.d[i][j])
func here_city(s: Dictionary) -> String: return CT.get(W.id,"") if W.scale_km == 1 else str(s.n[1])
static func site_name(w: String, id: String) -> Array:
	for q in Depots.AT.get(w,[]): if q[0] == id: return [q[2],q[3],q[4]]
	var i: int = KM.n.find(id.substr(2)); return [KM.ar[i],KM.n[i],KM.n[i]] if i >= 0 else [id,id,id]
static func city_of(w: String, id: String) -> Array: return {"oran":["وهران","Oran","Oran"],"algiers":["الجزائر","Alger","Algiers"],"constantine":["قسنطينة","Constantine","Constantine"],"annaba":["عنابة","Annaba","Annaba"],"guelma":["قالمة","Guelma","Guelma"]}.get(w,site_name(w,id))
func full(e: Dictionary) -> String: var n := G.tr3(site_name(e.w,e.id)); return n if e.w == "dz" else G.tr3(city_of(e.w,e.id))+" · "+n
static func KM_name(j: Dictionary, l: int) -> String: var a := site_name(j.from.w,j.from.id); var b := site_name(j.to.w,j.to.id); return str(a[l])+" - "+str(b[l])
func road_km(a: Vector3, b: Vector3) -> float: return maxf(0.3,P._rl(a,b)*W.scale_km/1000.0)
func places(k: String, s: Dictionary, r: RandomNumberGenerator, n_near: int, n_far: int) -> Array: # [{w,id,km}] near ones first, then other wilayas
	var L := []; var ks: Array = ["bus"] if k == "bus" else ["cargo","port","parcel"]; var me := here_city(s)
	if W.scale_km == 1:
		var q := W.depots.L.filter(func(x): return x.k in ks and x.id != s.id); for i in range(q.size()-1,0,-1): var j := r.randi()%(i+1); var x = q[i]; q[i] = q[j]; q[j] = x
		for x in q.slice(0,n_near): L.append({"w":W.id,"id":x.id,"km":road_km(s.road,x.road)})
	var F := []; for i in KM.n.size():
		var c: String = KM.n[i]; var km := city_km(me,c); if c == me or km < 25: continue
		var w: String = {"Alger":"algiers","Oran":"oran","Constantine":"constantine","Annaba":"annaba","Guelma":"guelma"}.get(c,"dz"); if w == "dz" and not KM.s.has(("b_" if k == "bus" else "c_")+c): continue
		var id := ("b_" if k == "bus" else "c_")+c; if w != "dz": var A: Array = Depots.AT[w].filter(func(x): return x[1] in ks); id = A[r.randi()%A.size()][0]
		F.append([km*r.randf_range(0.6,1.6)*(0.55 if w != "dz" else 1.0),{"w":w,"id":id,"km":km}])
	F.sort_custom(func(a,b): return a[0] < b[0]); for q in F.slice(0,n_far): L.append(q[1])
	return L
func offers(s: Dictionary) -> Array: # the same list for everyone at this place during half an hour
	var r := RandomNumberGenerator.new(); r.seed = hash(s.id+str(int(Time.get_unix_time_from_system()/1800.0))); var K: Array = {"port":["cont","goods","cars","fluid","cont","goods","food"],"parcel":["parcel","food","parcel","bikes","furn","parcel","food"]}.get(s.k,["food","furn","build","cold","agri","timber","heavy","cars","fluid","bikes"]).duplicate(); var out := []
	for i in range(K.size()-1,0,-1): var j := r.randi()%(i+1); var x = K[i]; K[i] = K[j]; K[j] = x
	var D := places("cargo",s,r,3,5); for i in mini(D.size(),8):
		var g: String = K[i%K.size()]; var d: Dictionary = Cargo.GOODS[g]; var v: String = d.veh[r.randi()%d.veh.size()]; if v in ["boxer","crafter"] and D[i].km > 250: v = "hino" if "hino" in d.veh else v
		var km: float = D[i].km; var kg: float = snappedf(Cargo.cap(v)*d.t*r.randf_range(0.7,1.0),50.0); var urgent := r.randf() < 0.35; out.append(contract(g,v,{"w":W.id,"id":s.id},{"w":D[i].w,"id":D[i].id},km,kg,urgent,r.randi()%8))
	return out
static func fee(g: String, v: String, km: float, kg: float, urgent: bool) -> int: # one formula, also used by the host of a room to check a claim
	return int(snappedf((350.0+km*(13.0+sqrt(kg/1000.0)*3.2)*float(Cargo.GOODS[g].pay)*(0.85 if km > 300 else 1.0))*(1.3 if urgent else 1.0),10.0))
func contract(g: String, v: String, a: Dictionary, b: Dictionary, km: float, kg: float, urgent: bool, c: int) -> Dictionary: var far: bool = b.w != a.w or a.w == "dz"; return {"t":"cargo","g":g,"v":v,"from":a,"to":b,"km":snappedf(km,0.1),"kg":kg,"pay":fee(g,v,km,kg,urgent),"lim":(240.0+km*1000.0/(10.0 if far else 1.0)/(15.0 if far else 8.5)) if urgent else 0.0,"st":0,"el":0.0,"cond":100.0,"c":c,"rent":"","own":0,"ass":0}
# ------------------------------------------------------------ vehicles
func needs(v: String) -> String: return "tractor" if Trailer.SPEC.has(v) else v
func fits(c: String, v: String) -> bool: return CarVis.SPEC[c].get("kind","") == "tractor" if Trailer.SPEC.has(v) else c == v
func owned(v: String) -> String: # a suitable vehicle of the player, the present one first
	if fits(G.s.car,v): return G.s.car
	for k in G.s.own: if fits(k,v) and not G.s.own[k].has("rent"): return k
	return ""
func swap(id: String, at: Vector3, yaw: float) -> void: # change vehicle at a depot
	P.rig.clear(); G.s.car = id; P.refresh(); P.driving = true; P.me.visible = false; P.place_car(at,yaw); P._ignite()
func take(c: Dictionary, s: Dictionary) -> void:
	drop_job(false); var v := owned(c.v); c = c.duplicate(true); c.rent = ""; employ(c); var fl := Company.idle(c.v) if int(c.own) else -1
	if v == "" and fl >= 0: var f: Dictionary = G.s.co.fleet[fl]; v = f.id; c.rent = str(G.s.car); c.fl = 1; f.out = 1; G.s.own[v] = {"c":int(f.col),"w":0,"s":0,"p":0,"rent":1}
	elif v == "": v = "actros" if needs(c.v) == "tractor" else c.v; c.rent = str(G.s.car); G.s.own[v] = {"c":int(G.car(v).col),"w":int(G.car(v).w),"s":0,"p":0,"rent":1}
	G.s.job = c; P.clear_mission(); helped = false; if v != G.s.car or not P.driving: var Y := W.depots.yard(s); swap(v,Y.to_g(Vector3(12.0,0,-8.0)),s.yaw)
	restore(); G.s.jd = int(G.s.get("jd",0)); G.save(); G.snd("coin"); P.toast(G.t("j_signed")); Net.register(G.s.job)
static func employ(c: Dictionary) -> void: # a driver of a friend's company works for it, unless the contract is their own
	if int(c.get("own",0)) == 1: c.erase("boss"); return
	if not c.has("boss") and not G.s.emp.is_empty(): c.boss = G.s.emp.uid; c.bn = G.s.emp.name; c.bl = int(G.s.emp.logo)
	if c.has("boss"): G.s.tasks = G.s.tasks.filter(func(q): return str(q.get("tid","")) != str(c.get("tid","-")))
static func share(a: Array, L: Array) -> int: # what the host of the room answered, as lines of the result
	if a[3] and a[4] != "": L.append([[G.t("n_no"),""],["",""]][0]); return 0
	if a[1] > 0: L.append([G.t("n_conv"),"+"+G.money(a[1])])
	if a[2] > 0: L.append([G.t("n_boss"),"-"+G.money(a[2])])
	return int(a[0])+int(a[1])
func restore() -> void: # after a contract is signed, a world is loaded or the vehicle has changed
	if not on(): return
	if J().t != "cargo": bus.restore(); return
	var j := J(); if Trailer.SPEC.has(j.v) and trailer() == null:
		var t := Trailer.new().setup(j.v,G.PAINT[int(j.c) if not int(j.own) else int(G.s.co.get("col",0))] if j.v != "ttank" else Color(0.8,0.82,0.85),int(j.c)%4); P.add_child(t); t.set_meta("job",1); t.livery(str(G.s.co.get("name","WHSTO LOGISTICS")) if int(j.own) else str(j.get("bn","WHSTO LOGISTICS")),G.tr3(Cargo.GOODS[j.g].n)); if int(j.own): t.logo(int(G.s.co.get("logo",0))); t.design(int(G.s.co.get("td",0)),G.PAINT[int(G.s.co.get("tc",0))])
		elif j.has("bl"): t.logo(clampi(int(j.bl),0,Company.LOGOS.size()-1))
		if int(j.st) >= 2:
			if fits(G.s.car,j.v): P.rig.attach(t)
			else: P.rig.park_at(t,P.pos-P.fwd(P.yaw)*9.0,P.yaw)
		else: var s := W.depots.find(j.from.id); if not s.is_empty(): var Y := W.depots.yard(s); bay = int(j.c)%4; P.rig.park_at(t,Y.to_g(Vector3(Yard.BAYS[bay],0,Yard.REAR-float(t.spec.z1))),s.yaw)
	if int(j.st) == 1: j.st = 0
	if int(j.st) >= 2: j.st = 2; if load_node() and load_node().get_child_count() == 0 and fits(G.s.car,j.v): fill()
	resume()
func trailer() -> Trailer:
	if P.rig.tl and P.rig.tl.has_meta("job"): return P.rig.tl
	for t in P.rig.loose: if t.has_meta("job"): return t
	return null
func load_node() -> Node3D: # where the cargo hangs
	if Trailer.SPEC.has(J().v): var t := trailer(); return t.load if t else null
	if not P.car.body.has_node("cargo"): var n := Node3D.new(); n.name = "cargo"; P.car.body.add_child(n)
	return P.car.body.get_node("cargo")
func unit(i: int) -> Node3D: var j := J(); return Cargo.unit(Cargo.GOODS[j.g].u,int(j.c)+i,Cargo.fit(j.v))
func fill() -> void:
	var L := load_node(); var S := Cargo.slots(J().g,J().v); for i in S.size(): var u := unit(i); L.add_child(u); u.position = S[i][0]; u.rotation.x = S[i][1]
	P.rig.kg = J().kg; P.rig.cond = J().cond
func resume() -> void: if on() and P.ms in ["","cargo","bus"]: P.ms = J().t; P.nav = false; P.stage = 1; P.tleft = 9999; _aim()
func leg() -> Dictionary: # where to drive now: {p, n, gate}
	var j := J(); if j.t == "bus" and not get_meta("raw",false): return bus.leg()
	return _way()
func _way() -> Dictionary:
	var j := J(); var e: Dictionary = j.from if int(j.st) < 2 else j.to
	if e.w == W.id: var s := W.depots.find(e.id); return {} if s.is_empty() else {"p":s.road,"n":full(e),"s":s}
	if W.id == "dz": for g in W.gates(): if g[1] == RG.get(e.w,-1): return {"p":g[0],"n":G.tr3(g[2]),"gate":1}
	var a: int = KM.n.find(CT.get(W.id,"")); var b: int = KM.n.find(city_of(e.w,e.id)[1]); var best := {}; var bd := -9.0
	for g in W.gates(): var d := Vector2(KM.p[b][0]-KM.p[a][0],KM.p[b][1]-KM.p[a][1]).normalized().dot(Vector2(g[0].x,g[0].z).normalized()) if a >= 0 and b >= 0 else 0.0; if d > bd: bd = d; best = {"p":g[0],"n":G.tr3(city_of(e.w,e.id)),"gate":1}
	return best
func _aim() -> void: var l := leg(); if not l.is_empty(): P.set_target(l.p)
func at_site() -> Dictionary: return W.depots.at(P.me_pos()) if W.depots else {}
func rear() -> Vector3: return P.rig.tl.at(P.rig.tl.spec.z1) if P.rig.tl else P.pos-P.fwd(P.yaw)*(P.car.spec.L*0.5)
func ryaw() -> float: return P.rig.tl.yaw if P.rig.tl else P.yaw
func bay_at(s: Dictionary) -> int: # the bay the rear of the vehicle stands in
	var Y := W.depots.yard(s); var l := Y.to_l(rear()); if absf(wrapf(ryaw()-s.yaw,-PI,PI)) > 0.26: return -1
	for k in 4: if absf(l.x-Yard.BAYS[k]) < 1.45 and absf(l.z-Yard.REAR) < 2.6: return k
	return -1
func can_help() -> bool: return cargo() and P.driving and wk.is_empty() and int(J().st) in [0,2] and P.vel.length() < 2.0 and ready_vehicle() and in_yard() and bay_at(at_site()) < 0
func in_yard() -> bool: var s := at_site(); return not s.is_empty() and on() and s.id == (J().from if int(J().st) < 2 else J().to).id and s.k != "bus"
func ready_vehicle() -> bool: return cargo() and fits(G.s.car,J().v) and (not Trailer.SPEC.has(J().v) or P.rig.tl != null and P.rig.tl.has_meta("job"))
func help_park() -> void: # paid help: a yard driver puts the vehicle into the bay
	if not can_help(): return
	var s := at_site(); var Y := W.depots.yard(s); var b := bay if bay >= 0 else 1; J().ass = 1; P.hud.black = 1.0; G.snd("air",0.6); var z: float = Yard.REAR-P.car.spec.L*0.5
	if P.rig.tl: z = Yard.REAR-float(P.rig.tl.spec.z1)-float(P.car.spec.hitch)
	P.place_car(Y.to_g(Vector3(Yard.BAYS[b],0,z)),s.yaw); P.rig.brake(true)
# ------------------------------------------------------------ frame
func tick(dt: float) -> void:
	road.tick(dt); if not on(): mark.visible = false; bus.tick(dt); return
	var j := J(); if P.ms == "" and not P.nav: resume()
	if j.t != "cargo": mark.visible = false; bus.tick(dt); return
	if int(j.st) == 2 and P.active: j.el += dt; j.cond = P.rig.cond if P.rig.kg > 0 else j.cond
	if not wk.is_empty(): _work(dt); return
	chk -= dt; if chk > 0: return
	chk = 0.2; var s := at_site(); var here := in_yard(); mark.visible = here and ready_vehicle(); if int(j.st) == 0 and Trailer.SPEC.has(j.v) and ready_vehicle() and here: pass
	if P.ms != "cargo": return
	if here: P.beacon.visible = false
	elif not P.beacon.visible and P.ms == "cargo": _aim()
	if not here or not ready_vehicle(): held = false; return
	var Y := W.depots.yard(s); if bay < 0: bay = int(j.c)%4
	var b := bay_at(s); var sh := b if b >= 0 else bay; var c := Y.to_g(Vector3(Yard.BAYS[sh],0,Yard.REAR-6.0)); mark.position = c+Vector3(0,Y.gy(Yard.BAYS[sh],Yard.REAR-6.0)+0.12,0); var gz := Y.gy(Yard.BAYS[sh],Yard.REAR)-Y.gy(Yard.BAYS[sh],Yard.REAR-12.0); mark.rotation = Vector3(-atan2(gz,12.0),s.yaw,0)
	if b >= 0 and P.vel.length() < 0.3 and (P.rig.park or not P.car.heavy or not P.driving): bay = b; _open(s,b)
func text() -> String:
	var j := J(); if j.is_empty(): return ""
	if j.t != "cargo": return bus.text()
	var g := G.tr3(Cargo.GOODS[j.g].n); if not wk.is_empty(): return G.t("j_loading" if wk.load else "j_unloading")+"  %d%%"%int(100.0*wk.done/maxi(1,wk.n))+"  ·  "+g
	if not fits(G.s.car,j.v): return G.t("j_back")
	if not ready_vehicle(): return G.t("j_couple")
	if in_yard(): return G.t("j_park") if bay_at(at_site()) >= 0 else G.t("j_bay")
	var l := leg(); return ("" if l.is_empty() else (G.t("j_pickup") if int(j.st) < 2 else g)+"  >  "+full(j.from if int(j.st) < 2 else j.to))
func sub() -> String:
	var j := J(); if j.is_empty() or j.t != "cargo": return bus.sub()
	var r := P.dist_text() if P.beacon.visible else ""; var l := leg(); if l.has("gate"): r += "  "+G.t("j_exit")
	if int(j.st) >= 2: r += "    "+G.t("j_cond")+" %d%%"%int(j.cond); if j.lim > 0: r += "    "+P.fmt(maxf(0.0,j.lim-j.el))
	return r
# ------------------------------------------------------------ loading and unloading
func _open(s: Dictionary, b: int) -> void:
	var j := J(); var ld: bool = int(j.st) < 2; var S := Cargo.slots(j.g,j.v); var Y := W.depots.yard(s); var way: String = Cargo.GOODS[j.g].way; var n := S.size() if way != "hose" else 10; j.st = 1 if ld else 3; var L := load_node()
	if ld: for c in L.get_children(): c.free()
	elif way != "hose" and L.get_child_count() == 0: fill()
	wk = {"load":ld,"b":b,"s":s,"Y":Y,"n":n,"done":0,"way":way,"S":S,"t":0.0,"fl":[],"ph":[],"u":[null,null],"next":0,"slide":[],"x":Yard.BAYS[b],"L":L}; if P.rig.tl: P.rig.tl.door(true)
	elif P.car.op and P.car.op.has(6): P.car.op.swing(6)
	var rz: Vector3 = Y.to_l(rear()); wk.rz = rz.z; wk.rx = rz.x; var top: float = S[0][0].y if S.size() > 0 else 1.0; wk.deck = top+Y.gy(rz.x,rz.z)
	if way == "fork": for k in 2: var f := Forklift.new().setup(); Y.add_child(f); f.position = Vector3(wk.x+[-1.1,1.1][k],Y.fl,15.0); wk.fl.append(f); wk.ph.append(-0.35-0.5*k)
	if way == "crane": wk.crane = _crane(Y,wk.x,rz.z)
	if way == "hose": wk.hose = _hose(Y,rz)
	if way == "roll": wk.pl = Cargo.mesh("plank",func(b2: ML.MB): for x in [-0.72,0.72]: b2.bx(Vector3(x,-0.03,0.5),Vector3(0.5,0.05,1.0),Color(0.85,0.62,0.08))); L.add_child(wk.pl)
	guide = Human.new().setup(G.look({"f":0,"skin":1,"face":1,"hair":5,"hc":0,"top":18,"tc":10,"bot":1,"pants":1,"shoe":0}),true); Y.add_child(guide); guide.position = Vector3(wk.x+2.6,Y.gy(wk.x+2.6,wk.rz+1.6)+0.03,wk.rz+1.6); guide.rotation.y = 0.9; P.toast(G.t("j_loading" if ld else "j_unloading"))
func _progress() -> void:
	wk.done += 1; P.rig.kg = J().kg*(float(wk.done)/wk.n if wk.load else 1.0-float(wk.done)/wk.n)
func _work(dt: float) -> void:
	var w := wk; w.t += dt; if not is_instance_valid(w.Y) or not is_instance_valid(w.L): wk = {}; J().st = 0 if w.load else 2; return
	if guide: guide.animate(dt,0.0,2 if fmod(w.t,6.0) < 2.2 else 0)
	if P.driving and P.vel.length() > 0.8 or P.rig.tl == null and Trailer.SPEC.has(J().v): _abort(); return
	for q in w.slide.duplicate(): # the load rolls along the floor to its place, or back to the door
		if not is_instance_valid(q[0]): w.slide.erase(q); continue
		q[0].position = q[0].position.move_toward(q[1],dt*7.0); if q[0].position.distance_to(q[1]) < 0.01: w.slide.erase(q); if w.load: q[0].rotation.x = q[2]
	match w.way:
		"fork": for k in 2: _fork(k,dt)
		"roll": _roll(dt)
		"crane": _hoist(dt)
		"hose": tw += dt; if tw > 1.4: tw = 0.0; _progress(); G.snd("gas",0.25,0.8)
	if w.done >= w.n and w.slide.is_empty() and w.fl.all(func(f): return f.position.z > 11.5): _done()
func _fork(k: int, dt: float) -> void:
	var w := wk; var f: Forklift = w.fl[k]; var Y: Yard = w.Y; if w.next >= w.n and w.u[k] == null and w.ph[k] <= 0.0: return
	var o: float = w.ph[k]; w.ph[k] += dt/4.6; var p: float = w.ph[k]; if p < 0: return
	var xs: float = w.x+[-1.1,1.1][k]; var rz: float = w.rz; var L: Node3D = w.L
	if o < 0.02 and w.u[k] == null and w.next < w.n and p < 0.5: # a new round: which load?
		w.ph[k] = maxf(p,0.02); w.u[k] = [w.next if w.load else w.n-1-w.next,false]; w.next += 1
		if w.load: var u := unit(w.u[k][0]); f.grab(u); w.u[k].append(u)
		else:
			var u: Node3D = null; for c in L.get_children(): if not c.has_meta("tk"): u = c # the one nearest the doors
			w.u[k].append(u); if u: u.set_meta("tk",1); w.slide.append([u,Vector3(0,w.S[0][0].y,_z1()-0.62),0.0])
	if w.u[k] == null: w.ph[k] = 0.0; return
	var z := 0.0; var x := 0.0; var a := 0.0; var far := rz+2.6; var close := rz+0.78
	if p < 0.40: a = smoothstep(0.0,0.40,p); z = lerpf(15.0,far,a); x = lerpf(xs,w.rx,smoothstep(0.25,0.9,a))
	elif p < 0.50: z = lerpf(far,close,(p-0.40)/0.10); x = w.rx
	elif p < 0.56: z = close; x = w.rx
	elif p < 0.66: z = lerpf(close,far,(p-0.56)/0.10); x = w.rx
	else: a = smoothstep(0.66,0.98,p); z = lerpf(far,15.0,a); x = lerpf(w.rx,xs,smoothstep(0.1,0.8,a))
	var g: float = Y.fl if z > 12.0 else lerpf(Y.gy(x,9.4)+0.05,Y.fl,(z-9.4)/2.6) if z > 9.4 else Y.gy(x,z)+0.04; var lift: float = w.deck-g+(0.12 if p < 0.51 and w.load or p >= 0.53 and not w.load else -0.02) if p > 0.2 and p < 0.62 else 0.10; var dx: float = x-f.position.x; f.lift(lift,dt*2.2)
	f.move_to(Vector3(x,g,z),clampf(-dx*3.0*signf(f.position.z-z+0.0001),-0.5,0.5),dt)
	if p >= 0.52 and not w.u[k][1]:
		w.u[k][1] = true; var u: Node3D = w.u[k][2]; G.snd("box",0.5)
		if w.load: u.reparent(L); u.rotation = Vector3.ZERO; w.slide.append([u,w.S[w.u[k][0]][0],w.S[w.u[k][0]][1]]); _progress()
		elif u: w.slide = w.slide.filter(func(q): return q[0] != u); f.grab(u)
	if p >= 1.0:
		if not w.load:
			if w.u[k][2]: w.u[k][2].queue_free()
			_progress()
		w.u[k] = null; w.ph[k] = 0.0
func _z1() -> float: return float(P.rig.tl.spec.z1) if P.rig.tl else float(Cargo.space(J().v)[5])
func _roll(dt: float) -> void: # cars and machines climb the ramps by themselves
	var w := wk; var L: Node3D = w.L; if w.done >= w.n: return
	if w.u[0] == null:
		var i: int = w.done if w.load else w.n-1-w.done; var u: Node3D; if w.load: u = unit(i); L.add_child(u)
		else: u = L.get_child(i) if L.get_child(0) != w.pl else L.get_child(i+1)
		w.u[0] = [i,0.0,u]; G.snd("start_car",0.4,1.1)
	var q: Array = w.u[0]; q[1] += dt/5.0; var S: Array = w.S[q[0]]; var z1 := float(P.rig.tl.spec.z1); var inv: Transform3D = L.global_transform.affine_inverse(); var Y: Yard = w.Y; var A: Vector3 = inv*Y.to_global(Vector3(w.x,Y.fl+0.02,15.5)); var far := minf(5.6,14.0-w.rz-1.2); var B: Vector3 = inv*Y.to_global(Vector3(w.x,Y.gy(w.x,w.rz+far)+0.05,w.rz+far)); var C := Vector3(0,S[0].y-(z1-S[0].z)*tan(S[1])*0.0,z1); var D: Vector3 = S[0]
	var a := smoothstep(0.0,1.0,q[1]); if not w.load: a = 1.0-a
	var pts := [A,B,C,D]; var T := 0.0; for k in 3: T += pts[k].distance_to(pts[k+1])
	var d := a*T; var u2: Node3D = q[2]
	for k in 3:
		var l: float = pts[k].distance_to(pts[k+1])
		if d <= l or k == 2: var v: Vector3 = (pts[k+1]-pts[k])/maxf(l,0.01); u2.position = pts[k]+v*minf(d,l); u2.rotation.x = lerp_angle(u2.rotation.x,S[1] if k == 2 and a > 0.97 else atan2(v.y,Vector2(v.x,v.z).length()),0.2); break
		else: d -= l
	var pv := B-C; w.pl.position = C; w.pl.basis = Basis(Vector3.RIGHT,atan2(-pv.y,pv.z)).scaled_local(Vector3(1,1,pv.length()))
	if u2.get_child_count() > 0 and u2.get_child(0) is CarVis: u2.get_child(0).animate(dt,(2.6 if w.load else -2.6)*(1.0 if q[1] < 1.0 else 0.0),0,false)
	if q[1] >= 1.0:
		if w.load: u2.position = S[0]; u2.rotation.x = S[1]
		else: u2.free()
		w.u[0] = null; _progress(); G.snd("thud",0.4)
func _crane(Y: Yard, x: float, rz: float) -> Dictionary: # travelling gantry over two bays
	var N := Node3D.new(); Y.add_child(N); var cz: float = rz-_z1()+wk.S[0][0].z; N.position = Vector3(x+2.6,0,cz); var b := ML.MB.new(); var c := Color(0.95,0.62,0.06); var K := Color(0.08,0.09,0.12)
	for e in [-1,1]: for z in [-3.2,3.2]: var g := Y.gy(x+2.6+e*5.2,cz+z); b.bx(Vector3(e*5.2,g+4.6,z),Vector3(0.42,9.2,0.42),c); b.bx(Vector3(e*5.2,g+0.35,z),Vector3(0.6,0.7,1.2),K)
	for e in [-1,1]: b.bx(Vector3(e*5.2,Y.gy(x+2.6+e*5.2,cz)+1.5,0),Vector3(0.3,0.4,6.4),c)
	for z in [-3.2,3.2]: b.bx(Vector3(0,9.3+Y.gy(x+2.6,cz),z),Vector3(11.2,0.7,0.5),c)
	Y.add(b,ML.std("shop",Color.WHITE,0.7),900,N); var t := Node3D.new(); N.add_child(t); t.position = Vector3(2.6,9.0,0); var d := ML.MB.new(); d.bx(Vector3(0,0.55,0),Vector3(1.8,0.6,6.8),K); Y.add(d,ML.std("shop",Color.WHITE,0.7),900,t)
	var h := Node3D.new(); t.add_child(h); var f := ML.MB.new(); f.bx(Vector3(0,0.12,0),Vector3(2.3,0.24,9.1),Color(0.85,0.2,0.06)); Y.add(f,ML.std("shop",Color.WHITE,0.7),900,h); var ro := MeshInstance3D.new(); var rb := ML.MB.new(); for e in [-0.8,0.8]: for z in [-2.6,2.6]: rb.bx(Vector3(e,0.5,z),Vector3(0.05,1.0,0.05),K)
	ro.mesh = rb.commit(ArrayMesh.new(),ML.std("shop",Color.WHITE,0.7)); t.add_child(ro); return {"n":N,"t":t,"h":h,"r":ro}
func _hoist(dt: float) -> void:
	var w := wk; var C: Dictionary = w.crane; var Y: Yard = w.Y; if w.done >= w.n: return
	if w.u[0] == null: var u: Node3D = unit(0) if w.load else w.L.get_child(0); w.u[0] = [0,0.0,u]; if w.load: C.n.add_child(u); u.position = Vector3(3.2,Y.gy(w.x+5.8,C.n.position.z)+0.05,0)
	var q: Array = w.u[0]; q[1] += dt/13.0; var p: float = q[1]; if not w.load: p = 1.0-p
	var gy := Y.gy(w.x+5.8,C.n.position.z)+0.05; var top := 5.6; var dk: float = w.deck; var x := lerpf(3.2,-2.6+(w.rx-w.x),smoothstep(0.42,0.66,p)); var hy := 0.0
	if p < 0.18: hy = lerpf(top+0.0,gy,smoothstep(0.0,0.16,p))
	elif p < 0.42: hy = lerpf(gy,top,smoothstep(0.20,0.42,p))
	elif p < 0.86: hy = lerpf(top,dk,smoothstep(0.66,0.85,p))
	else: hy = lerpf(dk,top,smoothstep(0.88,1.0,p))
	C.t.position.x = x; C.h.position.y = hy+2.62-C.t.position.y; var rl: float = -C.h.position.y+0.3; C.r.scale.y = maxf(rl,0.1); C.r.position.y = -rl+0.3; var u2: Node3D = q[2]; var held2 := p > 0.18 and p < 0.86
	if held2 and u2.get_parent() != C.n: u2.reparent(C.n)
	if held2: u2.position = Vector3(x,hy,0); u2.rotation = Vector3.ZERO; if not q.has("up"): q.append("up"); G.snd("couple",0.7)
	if w.load and p >= 0.86 and u2.get_parent() != w.L: u2.reparent(w.L); u2.position = w.S[0][0]; u2.rotation = Vector3.ZERO; G.snd("thud",0.8,0.7)
	if q[1] >= 1.0:
		if not w.load: u2.queue_free()
		w.u[0] = null; _progress()
func _hose(Y: Yard, r: Vector3) -> Node3D:
	var b := ML.MB.new(); var a := Vector3(r.x+0.6,Y.gy(r.x,r.z)+0.8,r.z-0.6); var c := Vector3(wk.x+1.0,Y.fl+0.9,12.2); var P0 := []; for k in 15: var u := k/14.0; var m := a.lerp(c,u); m.y = lerpf(a.y,c.y,u)-sin(u*PI)*0.75; m.x += sin(u*TAU)*0.5; var row := PackedVector3Array(); for e in 9: row.append(m+Vector3(cos(TAU*e/8.0)*0.07,sin(TAU*e/8.0)*0.07,0)); if e == 8: P0.append(row)
	b.grid(P0,1.0,Color(0.10,0.12,0.16)); b.grid(P0,-1.0,Color(0.10,0.12,0.16)); b.bx(Vector3(wk.x+1.0,Y.fl+0.7,12.4),Vector3(1.0,1.4,0.6),Color(0.05,0.35,0.65)); return Y.add(b,ML.std("shop",Color.WHITE,0.7),200)
func _clean() -> void:
	for f in wk.fl: f.queue_free()
	for k in ["hose","pl"]: if wk.has(k) and is_instance_valid(wk[k]): wk[k].queue_free()
	if wk.has("crane"): wk.crane.n.queue_free()
	if guide: guide.queue_free(); guide = null
	if P.rig.tl: P.rig.tl.door(false)
	elif P.car.op: P.car.op.shut(6)
	wk = {}
func _abort() -> void: # drove away while people were working
	var ld: bool = wk.load; _clean(); P.toast(G.t("j_abort")); var L := load_node(); if ld and L: for c in L.get_children(): c.free()
	J().st = 0 if ld else 2; P.rig.kg = 0.0 if ld else J().kg; if not ld and L: for c in L.get_children(): c.free()
	if not ld: fill()
func _done() -> void:
	var ld: bool = wk.load; var s: Dictionary = wk.s; _clean(); if ld: J().st = 2; J().el = 0.0; P.rig.kg = J().kg; P.rig.cond = 100.0; J().cond = 100.0; bay = -1; G.save(); G.snd("coin"); P.toast(G.t("j_ready")); P.beacon.visible = true; _aim(); return
	finish(s)
static func settle(j: Dictionary) -> Array: # [money, lines]: the only place where a delivery is paid
	var c: float = clampf(j.cond,0.0,100.0); var p := float(j.pay); var L := [["j_base",p]]; var late: bool = j.lim > 0 and j.el > j.lim; var soft: float = Cargo.GOODS[j.g].soft; var dm := minf(p*0.7,p*(100.0-c)/100.0*0.9*soft); if dm >= 1.0: L.append(["j_damage",-dm])
	if late: L.append(["j_late",-p*0.25])
	if c >= 97.0: L.append(["j_bonus",p*0.10])
	if int(j.ass) == 0: L.append(["j_skill",p*0.05])
	if j.rent != "" and not j.has("fl"): L.append(["j_rent",-p*0.25])
	var t := 0.0; for q in L: t += q[1]
	return [maxi(0,int(t)),L]
func finish(s: Dictionary) -> void:
	var j: Dictionary = J().duplicate(true); if j.is_empty(): return
	var r := settle(j); var xp := int(40+minf(float(j.km),900.0)*0.8); var t := P.rig.tl; if t: P.rig.drop(false); t.livery(""); t.remove_meta("job"); t.set_meta("old",1)
	G.s.job = {}; G.s.jd = int(G.s.jd)+1; var N := await Net.claim(j,r[0]); var S := []; var got := share(N,S); note(j,got); var mine := Company.income(j,got); var L := [[G.t("j_goods"),G.tr3(Cargo.GOODS[j.g].n)],[G.t("j_dist"),"%.1f km"%j.km],[G.t("j_cond"),"%d%%"%int(j.cond)]]; for q in r[1]: L.append([G.t(q[0]),("+" if q[1] >= 0 else "-")+G.money(int(absf(q[1])))])
	if j.rent != "": _give_back(j,s)
	L.append_array(S); P.rig.kg = 0.0; bay = -1; if mine != got: L.append([G.t("c_cash"),G.money(int(G.s.co.cash))])
	P._win(mine,xp,L)
func _give_back(j: Dictionary, s: Dictionary) -> void: # the hired truck stays at the depot
	var h: String = G.s.car; if G.s.own.get(h,{}).has("rent"): G.s.own.erase(h)
	for k in G.s.own.keys(): if G.s.own[k].has("rent"): G.s.own.erase(k)
	var b: String = j.rent if G.s.own.has(j.rent) else G.s.own.keys()[0]; if s.is_empty(): G.s.car = b; P.refresh(); return
	var Y := W.depots.yard(s); swap(b,Y.to_g(Vector3(12.0,0,-8.0)),s.yaw)
func note(j: Dictionary, pay: int) -> void: G.s.jlog.push_front({"d":Time.get_date_string_from_system(),"t":j.t,"g":j.get("g",""),"a":full(j.from),"b":full(j.to),"km":j.km,"pay":pay,"cond":j.get("cond",100.0),"n":j.get("n",0)}); G.s.jlog = G.s.jlog.slice(0,40)
func free_fleet() -> void: for f in G.s.co.get("fleet",[]): f.erase("out")
func drop_job(pay := true) -> int: # leaving a signed contract costs a tenth of its value
	if not on(): return 0
	if not wk.is_empty(): _clean()
	var j: Dictionary = J(); if j.t != "cargo": return bus.cancel(pay)
	var f := mini(int(j.pay*0.1),int(G.s.coins)) if pay else 0; G.s.coins -= f; var t := trailer()
	if t:
		if P.rig.tl == t: P.rig.tl = null
		P.rig.loose.erase(t); t.queue_free()
	elif P.car.body.has_node("cargo"): P.car.body.get_node("cargo").free()
	P.rig.kg = 0.0; G.s.job = {}; free_fleet(); if j.rent != "": _give_back(j,{})
	if P.ms == "cargo": P.clear_mission()
	mark.visible = false; bay = -1; G.save(); return f
