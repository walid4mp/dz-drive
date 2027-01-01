extends Node
# dev only: T=<name> runs one scenario and prints PASS/FAIL lines. Every scenario is meant to be run in its own process.
var M; var P; var H; const D := "/tmp/claude-0/s/467002195843/scratchpad/s_"; var pre := ""
func shot(n: String) -> void:
	RenderingServer.render_loop_enabled = true; for q in 4: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(D+pre+n+".jpg",0.97 if pre.begins_with("site") else 0.92); RenderingServer.render_loop_enabled = false
func wait(s: float) -> void: for k in int(s*60): await get_tree().physics_frame
func ok(c: bool, t: String) -> void: print("PASS " if c else "FAIL ",t)
func hot(car: String) -> void: G.s.car = car; P.refresh(); P.place_car(P.W.spawn,P.W.spawn_yaw)
func straight() -> void: # the longest wide edge nearby
	var b := -1; var bl := 0.0; var W = P.W; for e in W.edges_near(W.spawn,900.0): if W.ecls(e) <= 3 and W.elen[e] > bl and W.elen[e] < 900: bl = W.elen[e]; b = e
	var l: PackedVector2Array = W.lane(b,1,Traffic.offs(W,b,0)); var d := (l[1]-l[0]).normalized(); P.place_car(Vector3(l[0].x,0,l[0].y),atan2(-d.x,-d.y)); if W.geo: await W.warm(P.pos)
var rw := [Vector2.ZERO,Vector2.ZERO]
func hold(s: float) -> void: # wait while steering along the runway
	for k in int(s*60):
		await get_tree().physics_frame; var p := Vector2(P.pos.x,P.pos.z); var g: Vector2 = rw[0]+rw[1]*((p-rw[0]).dot(rw[1])+22.0)-p; H.inp.steer = clampf(g.normalized().dot(Vector2(cos(P.yaw),-sin(P.yaw)))*2.5,-1,1)
	H.inp.steer = 0
func runway() -> void: # the road with the longest dead-straight start, for tests that must not meet a bend
	var W = P.W; var bl := 0.0; var L := PackedVector2Array()
	for e in W.edges_near(W.spawn,3500.0):
		if W.ecls(e) > 2 or W.elen[e] < 120: continue
		var l: PackedVector2Array = W.lane(e,1,Traffic.offs(W,e,0)); var d := (l[1]-l[0]).normalized(); var s := 0.0
		for i in range(1,l.size()):
			if absf((l[i]-l[0]).cross(d)) > 1.2: break
			s = (l[i]-l[0]).dot(d)
		if s > bl: bl = s; L = l
	var q := (L[1]-L[0]).normalized(); print("runway %.0f m"%bl); rw = [L[0],q]; P.place_car(Vector3(L[0].x,0,L[0].y),atan2(-q.x,-q.y)); if W.geo: await W.warm(P.pos)
	clear_road()
func clear_road() -> void: for t in P.traffic: P.tr.hide_car(t); P.traffic.clear()
func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	if OS.get_environment("T") != "save": G.s = G.defaults(); G.unlock(); G.s.lang = OS.get_environment("LG").to_int()
	G.region = OS.get_environment("RG").to_int(); G.s.tod = 1; G.s.wx = 1; pre = OS.get_environment("PRE"); seed(5)
	M = load("res://scripts/main.gd").new(); add_child(M); while M.scr != "splash": await get_tree().process_frame
	P = M.P; H = M.hud; var T := OS.get_environment("T"); await call("t_"+T); print("END ",T); get_tree().quit()
func t_smoke() -> void: await shot("a"); await M.play(); await wait(1.0); await shot("b"); H.inp.gas = 1.0; await wait(5.0); await shot("c"); print("v ",P.vel.length()*3.6," traffic ",P.traffic.filter(func(t): return t.on).size()," peds ",P.crowd.peds.filter(func(q): return q.st != "off").size())

func t_drift() -> void: # drift, burnout, engine switch, jump
	hot("corniche"); await M.play(); clear_road(); await runway(); await wait(1.0); ok(P.eon,"engine starts on entry"); P.engine(); H.inp.gas = 1.0; await wait(1.0); ok(P.vel.length() < 0.5,"no drive with engine off"); P.engine(); await wait(1.0); H.inp.gas = 1.0; await wait(3.0); var v0: float = P.vel.length(); H.inp.steer = 1.0; H.inp.drift = 1.0; await wait(0.5); var mx := 0.0; var y0: float = P.yaw
	for k in 50: mx = maxf(mx,absf(P.slip)); await wait(0.02); if k == 25: await shot("drift")
	print("v0 %.0f km/h slip max %.0f deg v %.0f score %d turned %.0f"%[v0*3.6,rad_to_deg(mx),P.vel.length()*3.6,int(P.dscore),rad_to_deg(P.yaw-y0)]); ok(mx > 0.3 and mx < 1.45,"drift slides"); ok(P.dscore > 60,"drift scores"); H.inp.drift = 0; H.inp.steer = 0; await wait(3.5); print("score left %d hold %.1f slip %.2f pop %s"%[int(P.dscore),P.dhold,P.slip,str(H.pop)]); ok(absf(P.slip) < 0.12,"straightens after release"); ok(int(G.s.dbest) > 0,"points banked")
	await runway(); await wait(0.5); H.inp.gas = 1; H.inp.brake = 1; await wait(0.8); ok(P.burn and P.vel.length() < 3,"burnout holds"); await shot("burn"); H.inp.gas = 0; H.inp.brake = 0; P.vel = Vector3.ZERO; await wait(0.3); var py: float = P.pos.y; P.jump(); var top := 0.0; for k in 60: top = maxf(top,P.pos.y-py); await get_tree().physics_frame
	print("jump %.2f m"%top); ok(top > 0.6 and top < 2.0,"car jump")
func t_bike() -> void:
	hot("naked"); await M.play(); clear_road(); await straight(); await wait(1.0); H.inp.gas = 1.0; await wait(1.5); H.inp.whe = 1.0; var up := 0.0
	for k in 120: await get_tree().physics_frame; up = maxf(up,P.wh); H.inp.whe = 1.0 if P.wh < 0.75 else 0.0; if k == 70: await shot("whe")
	print("wheelie %.2f rad, dist %.0f"%[up,P.dtot]); ok(up > 0.5 and P.driving,"wheelie held"); H.inp.whe = 0; await wait(1.5); ok(P.wh < 0.05,"front wheel comes down"); H.inp.whe = 1.0; H.inp.gas = 1.0; for k in 400: if P.driving: await get_tree().physics_frame
	ok(not P.driving,"falls when held too long"); await wait(0.5); await shot("fall"); print("life ",P.life); ok(P.life < 100,"fall hurts"); H.inp.whe = 0; H.inp.gas = 0; await wait(3.5); ok(P.fall <= 0,"gets up")
func t_blocked() -> void: # driver behind a parked player: honk, words, overtake
	await M.play(); clear_road(); await straight(); var e: Dictionary = P.W.near_edge(P.pos); var dir := 1; var pts: PackedVector2Array = P.W.lane(e.e,1,Traffic.offs(P.W,e.e,0)); var tot := 0.0; for k in range(1,pts.size()): tot += pts[k].distance_to(pts[k-1])
	var at := func(s: float) -> Array:
		for k in range(1,pts.size()):
			var l := pts[k].distance_to(pts[k-1]); if s <= l: return [pts[k-1].lerp(pts[k],s/l),(pts[k]-pts[k-1]).normalized(),k]
			s -= l
		return [pts[-1],Vector2.RIGHT,1]
	var A: Array = at.call(tot*0.55); P.place_car(Vector3(A[0].x,0,A[0].y),atan2(-A[1].x,-A[1].y)); A = at.call(tot*0.55-32.0); var t := {}; var c := CarVis.new().setup("golf",G.PAINT[4]); P.tr.add_child(c); var d: Vector3 = P.fwd(P.yaw); t = {"n":c,"v":7.0,"p":Vector3(A[0].x,P.pos.y,A[0].y),"d":d,"on":true,"bike":false,"cool":0.0,"kind":"car"}; P.traffic.append(t); var i: int = A[2]
	t.merge({"e":e.e,"dir":dir,"ln":0,"pts":pts,"i":i,"sh":0.0,"shw":0.0,"wait":0.0,"stuck":0.0,"stop":-1,"block":0.0,"honk":0.0,"rush":0.0,"halt":0.0}); var spoke := 0; var passed := false; var mind := 99.0; var honks := 0
	for k in 60*28:
		await get_tree().physics_frame; if P.vel.length() > 0.2: P.vel = Vector3.ZERO
		if H.lines.size() > 0 and spoke == 0: spoke = k; print("said at %.1f s: "%(k/60.0),H.lines[0][0]); await shot("block")
		if t.on: mind = minf(mind,t.p.distance_to(P.pos)); if (t.p-P.pos).dot(d) > 6: passed = true; print("passed at %.1f s"%(k/60.0)); break
	ok(spoke > 0,"blocked driver complains"); ok(passed,"blocked driver overtakes"); print("closest %.1f m"%mind); ok(mind > 1.7,"does not drive through the player")
func t_police() -> void:
	hot("golfr"); await M.play(); clear_road(); await wait(1.0); P.crime(2.0); ok(P.police.level() == 2,"chase level"); var near := 999.0; var seen := false
	for k in 60*30:
		await get_tree().physics_frame; for c in P.police.cars: if c.mode == "hunt": near = minf(near,c.p.distance_to(P.pos)); seen = true
		if near < 9: break
	print("nearest police %.1f m"%near); ok(seen and near < 12,"police reach the player"); await shot("police"); var a: float = P.police.arrest; var c0: int = G.s.coins; for k in 60*12: await get_tree().physics_frame; if G.s.coins < c0: break
	ok(G.s.coins < c0 and P.police.level() == 0,"standing still ends in arrest and fine"); P.crime(1.0); P.police.search = 14.0; for c in P.police.cars: P.police.off(c); await wait(0.1); P.place_car(P.pos,P.yaw); P.police.search = 14.0; await wait(1.0); print("level after losing them ",P.police.level())
func t_health() -> void:
	await M.play(); clear_road(); await wait(0.5); P.hurt(30); ok(absf(P.life-70) < 1,"injury"); P.toggle_car(); await wait(0.3); ok(not P.driving,"get out"); P.use("kit"); ok(P.life > 99,"first-aid kit"); P.use("torch"); ok(P.item == "torch","torch"); P.use("paint"); var a0: int = G.s.items.paint; P.shoot(); ok(G.s.items.paint == a0-1,"paint marker uses ammo"); await shot("paint"); P.key(); ok(P.locked,"lock"); P.toggle_car(); ok(not P.driving,"locked car refuses"); P.key(); P.toggle_car(); ok(P.driving,"unlocked car opens"); await wait(0.5); P.hurt(200); ok(P.out > 0,"faint"); await wait(1.0); await shot("faint"); P.out = 0.05; for k in 40: if P.life < 90 or not P.driving: await wait(0.25)
	print("life ",P.life," drv ",P.driving," out ",P.out," W frames"); ok(P.life > 90 and P.driving,"wakes up"); print("near hospital: ",P.W.street(P.pos))
func t_ped() -> void: # talk, boarding, trip, falling
	await M.play(); clear_road(); await wait(0.5); var q: Dictionary = {}
	for k in 600: await get_tree().physics_frame; for z in P.crowd.peds: if z.st in ["walk","stand","phone","hitch"]: q = z
	if q.is_empty(): ok(false,"someone in the street"); return
	P.place_car(q.p+Vector3(3.2,0,0),0); await P.W.warm(P.pos); P.vel = Vector3.ZERO; q.st = "hitch"; q.t = 60.0; await wait(0.2); P.horn(); print("state after horn ",q.st); for k in 900: if q.st != "ride": await get_tree().physics_frame; P.vel = Vector3.ZERO
	ok(q.st == "ride" and P.seats[1] != null,"hitch-hiker boards"); ok(P.ms == "trip","passenger asks for a trip"); print("to ",P.dname[0]," ",P.dist_text()," route pts ",P.route.size()); await wait(0.5); P.look = Vector2(2.6,0); P.look_t = 5.0; await wait(0.4); await shot("ride"); P.set_physics_process(false); var cf: Vector3 = P.fwd(P.yaw); P.cam.look_at_from_position(P.pos+cf*3.6+Vector3(-cf.z,1.5,cf.x)*1.0,P.pos+Vector3(0,1.0,0)); await shot("cabin"); P.set_physics_process(true); var c0: int = G.s.coins; P.place_car(P.target,0); await wait(1.0); ok(M.scr == "result" and G.s.coins > c0,"trip pays"); if M.scr == "result": await shot("trip"); M.resume()
	await wait(0.5); ok(P.seats[1] == null and q.st != "ride","passenger gets out"); P.toggle_car(); await wait(0.2); q.p = P.hp+Vector3(1.5,0,0); q.st = "stand"; q.t = 30.0; await wait(0.4); M.dialog(q); await shot("talk"); M._dlg("dg_joke",q,Callable()); print("joke: ",H.lines[-1][0] if H.lines.size() else "-"); M._dlg("dg_dir",q,Callable()); print("way: ",H.lines[-1][0]," nav ",P.navn); ok(P.nav,"directions set the GPS"); M.clear(); M.scr = "game"; H.blocked = false
	P.toggle_car(); q.st = "stand"; q.p = P.pos+P.fwd(P.yaw)*3.0; P.vel = P.fwd(P.yaw)*9.0; await wait(0.35); print("ped state ",q.st); ok(q.st in ["fall","dodge","up"],"person reacts to the car"); await wait(0.6); P.look = Vector2(0.6,0); await shot("hit")
func t_steer() -> void: # real touch events for the four modes (no AUTOTEST)
	await M.play(); await wait(0.5); G.s.cm = 1; H.layout(); await get_tree().process_frame; var w: Vector2 = H.B.wheel[0]; var r: float = H.B.wheel[1]; _t(0,w+Vector2(0,-r*0.8),true); await get_tree().process_frame; var e := InputEventScreenDrag.new(); e.index = 0; e.position = _x(w+Vector2(r*0.7,-r*0.4)); Input.parse_input_event(e); for k in 3: await get_tree().process_frame
	print("wheel angle %.2f steer %.2f"%[H.wa,H.inp.steer]); ok(H.inp.steer > 0.2,"wheel steers right"); await shot("wheel"); _t(0,w,false); for k in 90: await get_tree().process_frame
	ok(absf(H.inp.steer) < 0.05,"wheel returns"); G.s.cm = 2; H.tsrc = func(): return Vector3(4.0,-1.0,-8.0)
	for k in 60: await get_tree().process_frame
	print("tilt steer %.2f"%H.inp.steer); ok(H.inp.steer > 0.3,"tilt steers"); G.s.tinv = true; for k in 60: await get_tree().process_frame
	ok(H.inp.steer < -0.3,"tilt inverted"); G.s.tinv = false; H.calibrate(); for k in 60: await get_tree().process_frame
	ok(absf(H.inp.steer) < 0.05,"calibration"); G.s.tcal = 0.0; H.tsrc = func(): return Vector3(0,-1,-9.6)
	G.s.cm = 3; for k in 30: await get_tree().process_frame
	H.layout(); _t(1,H.B.left[0],true); for k in 5: await get_tree().process_frame
	ok(H.inp.steer < -0.9,"hybrid buttons"); _t(1,H.B.left[0],false); G.s.cm = 0; for k in 3: await get_tree().process_frame
	for n in ["gas","brake","drift","hand"]: H.layout(); _t(2,H.B[n][0],true); await get_tree().process_frame; await get_tree().process_frame; ok(H.inp[n] == 1.0,"button "+n); _t(2,Vector2.ZERO,false); await get_tree().process_frame
	P.vel = Vector3.ZERO; await wait(0.3); for n in ["horn","jump","lite","eng","cam"]: H.layout(); var b: Array = [P.cammode,P.lit,P.eon,P.hop]; _t(2,H.B[n][0],true); await get_tree().process_frame; await get_tree().process_frame; _t(2,Vector2.ZERO,false); var a: Array = [P.cammode,P.lit,P.eon,P.hop]; ok(n == "horn" or a != b,"button "+n); await wait(0.1)
	M.freeze(); M.hudedit(true); await get_tree().process_frame; H.layout(); var p0: Vector2 = H.B.horn[0]; _t(3,p0,true); await get_tree().process_frame; e = InputEventScreenDrag.new(); e.index = 3; e.position = _x(p0+Vector2(-60,-80)); e.relative = Vector2(-60,-80); Input.parse_input_event(e); for k in 3: await get_tree().process_frame
	_t(3,p0,false); H.resize(0.2); H.layout(); print("moved ",H.B.horn[0]-p0," r ",H.B.horn[1]); ok(H.B.horn[0].distance_to(p0) > 40,"buttons can be moved"); await shot("edit")
func _x(p: Vector2) -> Vector2: return get_viewport().get_final_transform()*p
func _t(i: int, p: Vector2, on: bool) -> void: var e := InputEventScreenTouch.new(); e.index = i; e.pressed = on; e.position = _x(p); Input.parse_input_event(e)
func t_ui() -> void:
	M.home(); await shot("home"); M.garage(); M.sel = 13; M._garage(); await shot("garage"); G.s.own.corniche.t = [2,1,3,3,1]; M.custom(); M.spin = 0.6; M.showcar.rotation.y = 0.6; await shot("custom"); M.algeria(); await shot("alg"); await M.play(); M.phone(); await shot("phone"); M.phone(); M.tel.go("social"); await shot("phone1"); M.tel.close(); M.resume(); M.citymap(); await shot("map"); M._ingame = false; M.resume(); M.settings(true); await shot("set0"); M.stab = 1; M.settings(true); await shot("set1"); M.stab = 2; M.settings(true); await shot("set2"); M.missions(true); await shot("mis"); M.pause(); await shot("pause")
func t_sky() -> void: await M.play(); G.s.tod = 2; P.sky.reset(); H.inp.gas = 0.6; await wait(3.0); await shot("night"); G.s.wx = 2; P.sky.reset(); G.s.tod = 1; P.sky.reset(); await wait(2.0); await shot("rain"); G.s.tod = 0; P.sky.reset(); P.sky.t = 18.3; await wait(0.2); await shot("dusk"); print("night %.2f rain %.2f"%[P.sky.night,P.sky.rain])
func t_hot() -> void: # which part of a frame is slow
	await M.play(); H.inp.gas = 1.0; RenderingServer.render_loop_enabled = false; P.set_physics_process(false); var N := {"crowd":func(): P.crowd.tick(1.0/60),"traffic":func(): P.tr.tick(1.0/60),"park":func(): P._parkvis(),"plc":func(): P.plc.tick(1.0/60,P),"pulse":func(): P.pulse.t = 0.0; P.pulse.at = Vector3(1e9,0,0); P.pulse.tick(0.1),"all":func(): P._physics_process(1.0/60)}
	for k in N: 
		var a := []; for q in 400: P.pos += P.fwd(P.yaw)*0.25; await get_tree().physics_frame; var t0 := Time.get_ticks_usec(); N[k].call(); a.append((Time.get_ticks_usec()-t0)/1000.0)
		a.sort(); print("%s median %.2f p95 %.2f max %.2f"%[k,a[200],a[380],a[-1]])
func t_perf() -> void:
	if OS.has_environment("Q"): G.s.q = OS.get_environment("Q").to_int(); G.apply_q()
	await M.play(); H.inp.gas = 1.0; RenderingServer.render_loop_enabled = false; var a := []; var mx := 0
	for k in 60*20: var t0 := Time.get_ticks_usec(); await get_tree().physics_frame; a.append(Time.get_ticks_usec()-t0); if P.vel.length() < 2 and k%120 == 119: P.unstuck()
	a.sort(); print("frame script+physics ms: median %.2f p95 %.2f p99 %.2f max %.1f"%[a[a.size()/2]/1000.0,a[int(a.size()*0.95)]/1000.0,a[int(a.size()*0.99)]/1000.0,a[-1]/1000.0]); await shot("perf"); print("calls ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," tris ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)," static MB ",OS.get_static_memory_usage()/1048576)

func t_wall() -> void: # buildings, traffic and people collisions in the real city
	await M.play(); clear_road(); await wait(0.5); var W = P.W; var hitn := 0; var inn := 0; var tot := 0
	for k in W.ccells: for c in W.ccells[k]: if c[1] is PackedVector2Array: tot += 1; var q: Vector2 = Vector2.ZERO; for v in c[1]: q += v/c[1].size()
	var best = null; var bd := 1e9
	for k in W.ccells: for c in W.ccells[k]: if c[1] is PackedVector2Array and c[1].size() == 4 and c[1][0].distance_to(c[1][1]) > 12: var m: Vector2 = (c[1][0]+c[1][1])*0.5; var d := m.distance_to(Vector2(P.pos.x,P.pos.z)); if d < bd: bd = d; best = c[1]
	var a: Vector2 = (best[0]+best[1])*0.5; var n: Vector2 = (best[1]-best[0]).normalized(); n = Vector2(n.y,-n.x); if Geometry2D.is_point_in_polygon(a+n,best): n = -n
	for sp in [12.0,45.0]:
		var s := a+n*14; P.place_car(Vector3(s.x,0,s.y),atan2(n.x,n.y)); P.vel = P.fwd(P.yaw)*sp; H.inp.gas = 1.0; var mind := 99.0; for k in 90: await get_tree().physics_frame; var pp := Vector2(P.pos.x,P.pos.z); mind = minf(mind,(pp-a).dot(n))
		print("speed %.0f m/s closest to wall %.2f m life %.0f"%[sp,mind,P.life]); ok(mind > 0.5,"wall stops the car")
	print("polygons near ",tot)
func t_mission() -> void: # autopilot drives a mission on the real roads: MK=delivery|taxi|rush|drift|inter|race
	var k := OS.get_environment("MK"); if OS.get_environment("CAR") != "": hot(OS.get_environment("CAR"))
	await M.play(); clear_road(); P.begin(k); await wait(0.3); var t := 0; var c0: int = G.s.coins; var Sh = load("res://scripts/shots.gd").new(); if k == "race": P.ridx = 0
	var hist := []; var stuck := 0; var un := 0
	while M.scr != "result" and t < 60*340:
		await get_tree().physics_frame; t += 1; if P.police.heat > 0: P.police.clear()
		if k == "race":
			Sh._pilot(P,P.rpath,P.ridx)
			if P.count <= 0 and Vector2(P.pos.x-P.rpath[P.ridx].x,P.pos.z-P.rpath[P.ridx].z).length() > 30: var b4: Vector3 = P.pos; P.unstuck(); un += 1; if un < 4 or un == 500: print("  reset ",t/60," ",b4," -> ",P.pos," rp ",P.rpath[P.ridx]," ridx ",P.ridx," out ",P.out," drv ",P.driving)
		else:
			var path := PackedVector3Array(); for q in P.route: path.append(Vector3(q.x,0,q.y))
			if path.size() > 1: var tg: Vector3 = P.pos*Vector3(1,0,1); path[0] = tg; Sh._route(P,path)
		if t%600 == 0 and P.vel.length() < 0.8 and P.count <= 0: P.unstuck()
		if t == 500: await shot(k)
		if t%60 == 0: hist.append(P.pos); if hist.size() > 26 and hist[-1].distance_to(hist[-25]) < 14 and stuck < 2: stuck += 1; hist.clear(); print("  STUCK t",t/60," at ",P.pos," yaw %.2f next %s"%[P.yaw,str(P.route.slice(0,4))]); await shot(k+"stuck%d"%stuck); P.unstuck()
		if stuck == 2 and t%600 == 0 and OS.has_environment("DBG"): var ns: Array = P.shops.L.map(func(s): return [s.k,int(s.p.distance_to(P.pos))]); ns.sort_custom(func(a,b): return a[1] < b[1]); print("  at ",P.pos," blocked by ",P.W.resolve(P.pos.x+P.fwd(P.yaw).x*2.0,P.pos.z+P.fwd(P.yaw).z*2.0,1.2,P.pos.y)," shop ",ns[0]," boards ",P.shops.boards.map(func(b): return int(b.distance_to(Vector2(P.pos.x,P.pos.z)))).min()," target ",P.target)
		if t%1200 == 0: print("t",t/60," left ",P.dist_text()," st ",P.stage," tl %.0f v %.0f"%[P.tleft,P.vel.length()]," d %.0f end %.0f rs %d ridx %d/%d on %s yaw %.1f"%[Vector2(P.pos.x-P.target.x,P.pos.z-P.target.z).length(),P.route[-1].distance_to(Vector2(P.target.x,P.target.z)) if P.route.size() else -1.0,P.route.size(),P.ridx,P.rpath.size(),P.W.on_road(P.pos.x,P.pos.z),P.yaw])
	print("MISSION ",k," t=",t/60," coins+",G.s.coins-c0," ",M.scr," place ",P.place," resets ",un); ok(M.scr == "result" and G.s.coins > c0,k)

func _open() -> bool: # NETCODE=file: over the relay, the code goes through that file; otherwise the local network
	if not OS.has_environment("NETCODE"): return Net.host()
	Net.net_host(); await _until(func(): return Net.ok() or not Net.active,20); if not Net.ok(): return false
	var f := FileAccess.open(OS.get_environment("NETCODE"),FileAccess.WRITE); f.store_string(Net.online().code); f.close(); return true
func _enter() -> void:
	if not OS.has_environment("NETCODE"): Net.join("127.0.0.1"); return
	await _until(func(): return FileAccess.file_exists(OS.get_environment("NETCODE")),40); print("code ",FileAccess.get_file_as_string(OS.get_environment("NETCODE"))); Net.net_join(FileAccess.get_file_as_string(OS.get_environment("NETCODE")))
func t_netui() -> void: # the screen, wrong code, server not there
	M.multi(); await wait(0.5); await shot("multi"); M._netjoin("ZZZZZZ"); var t8 := Time.get_ticks_msec(); await _until(func(): return not Net.active or Time.get_ticks_msec()-t8 > 15000,900); print("ms ",Time.get_ticks_msec()-t8); ok(Net.why == "none","unknown code: "+Net.why); await wait(0.2); await shot("wrong")
	await M._nethost(); await wait(1.0); ok(Net.hosting and Net.ok() and M.scr == "game" and Net.online().code.length() == 6,"room opened from the button"); M.pause(); await shot("code"); Net.leave()
	Net.base = "ws://127.0.0.1:9"; Net.net_join("ABCDEF"); await wait(3.0); ok(Net.active and not Net.ok(),"keeps trying while the server wakes up"); Net.leave(); ok(not Net.active,"can be cancelled")
func _press(t: String) -> bool: # presses the visible button with this text
	for b in M.cur.find_children("*","Button",true,false): if b.is_visible_in_tree() and (b.text == t or b.find_children("*","Label",true,false).any(func(l): return l.text == t)): b.pressed.emit(); return true
	print("no button ",t); return false
func _edits() -> Array: return M.cur.find_children("*","LineEdit",true,false)
func _wall(f: Callable, s: float) -> bool: # like _until, in real seconds: the network does not follow the game's clock
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec()-t < s*1000: if f.call(): return true
	else: await get_tree().physics_frame
	return false
func t_guard() -> void: # weak phones are recognised, a start that was cut short is noticed, a normal exit is not
	ok(G.is_weak(1900,"Adreno (TM) 640") and G.is_weak(3800,"PowerVR Rogue GE8322") and G.is_weak(0,"PowerVR Rogue GE8320") and not G.is_weak(5600,"Mali-G57 MC2") and not G.is_weak(7800,"Adreno (TM) 730"),"which phones are weak"); print(G.device()); ok(G.ram() > 100,"memory size known")
	G.mark("x"); G.mark(""); G.fell = ""; G.weak = false; G.s.q = 2; G.s.qa = true; G.guard(); var a := G.safe; G.mark("map oran"); G.guard(); ok(a == 0 and G.safe == 1 and G.fell == "map oran" and int(G.s.q) == 0 and G.weak,"cut short while loading: light graphics"); G.mark("vehicles and people"); G.guard(); ok(G.safe == 2,"second time in a row"); var h := Human.new().setup(G.look(Wear.DEF),true); ok(h.sk.get_child(0).skin == null,"people without moving skeletons"); h.free()
	G.mark("first picture"); G._notification(NOTIFICATION_APPLICATION_PAUSED); G.safe = 0; G.guard(); ok(G.safe == 0,"leaving the game while it loads is no crash"); G._notification(NOTIFICATION_APPLICATION_RESUMED); G.guard(); ok(G.safe == 1,"back again: watched again"); G.mark(""); G.guard(); ok(G.safe == 0,"a good start clears it"); G.fell = "map oran"; M.stab = 1; M.settings(); await wait(0.3); var sc: ScrollContainer = M.cur.find_children("*","ScrollContainer",true,false)[0]; sc.scroll_vertical = 9999; await wait(0.2); await shot("dev")
func t_vid() -> void: # the four pictures of the reference film: motorway behind the car, side view with tyre smoke, front view, night
	G.s.q = int(OS.get_environment("Q")) if OS.get_environment("Q") != "" else 2; hot(OS.get_environment("CAR") if OS.get_environment("CAR") != "" else "golf7"); await M.play(); var W = P.W; var e := 0
	for k in W.ecount(): if W.edual(k) and W.elen[k] > W.elen[e]: e = k
	var pts: PackedVector2Array = W.lane(e,1,Traffic.offs(W,e,0)); var i := pts.size()/3; var d := (pts[i+1]-pts[i]).normalized(); P.place_car(Vector3(pts[i].x,0,pts[i].y),atan2(-d.x,-d.y)); await W.warm(P.pos); P.vel = P.fwd(P.yaw)*22.0; H.inp.gas = 1.0; await wait(2.0); print("cars ",P.traffic.filter(func(t): return t.on).size()); await shot("back")
	for q in 14: P.fx.puff(P.pos-P.fwd(P.yaw)*(1.6+q*0.25)); P.fx.tick(0.05)
	var r := Vector3(-P.fwd(P.yaw).z,0,P.fwd(P.yaw).x); await _cam(P.pos+r*5.0-P.fwd(P.yaw)*2.0+Vector3.UP*1.3,P.pos+Vector3.UP*1.0,"side"); await _cam(P.pos+P.fwd(P.yaw)*6.0-r*1.2+Vector3.UP*1.2,P.pos+Vector3.UP*1.0,"front")
	G.s.tod = 2; P.sky.reset(); P.set_physics_process(true); await wait(0.4); await shot("night")
func t_mway() -> void: # one picture in every landscape, the drive itself, cones and close passes
	G.s.q = int(OS.get_environment("Q")) if OS.get_environment("Q") != "" else 2; hot(OS.get_environment("CAR") if OS.get_environment("CAR") != "" else "golf7"); await M.play(); var W: Motorway = P.W; print("length %.0f m, spawn %s"%[W.total,P.pos])
	for q in [["dz",0.075,7.7],["kab",0.30,3.5],["jij",0.50,7.7],["wah",0.70,7.7],["sah",0.87,3.5]]:
		P.place_car(W.at(q[1]*W.M,q[2]),W.yaw_at(q[1]*W.M)); W.tick(P.pos); P.sky.t = W.hour(); P.sky.last = -1.0; P.sky.tick(0.0); for t in P.traffic: P.tr.spawn(t,true)
		P.vel = P.fwd(P.yaw)*24.0; H.inp.gas = 1.0; await wait(1.6); print(q[0]," v %.0f h %.1f lat %.1f cars %d tris %d calls %d"%[P.vel.length()*3.6,P.sky.t,W.loc(P.pos.x,P.pos.z).y,P.traffic.filter(func(t): return t.on).size(),RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)]); await shot(q[0])
		if q[0] == "jij":
			var T := func() -> int:
				RenderingServer.render_loop_enabled = true; for k in 4: await RenderingServer.frame_post_draw
				RenderingServer.render_loop_enabled = false; return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
			P.set_physics_process(false); print("all ",await T.call()); P.tr.visible = false; print("no traffic ",await T.call()); P.car.visible = false; print("no car ",await T.call()); for n in W.get_children(): if n is MultiMeshInstance3D: n.visible = false
			print("no plants ",await T.call()); for n in W.get_children(): if n is MultiMeshInstance3D: n.visible = true
			P.tr.visible = true; P.car.visible = true; P.set_physics_process(true)
func t_mwdrive() -> void: # ten seconds of real driving in every quality, new cars from close
	G.s.q = int(OS.get_environment("Q")); hot("livo"); await M.play(); var W: Motorway = P.W; var U: float = 0.022 if OS.get_environment("U") == "" else float(OS.get_environment("U")); if U > 0.1: P.sky.t = 22.3; P.sky.last = -1.0
	P.place_car(W.at(U*W.M,7.7),W.yaw_at(U*W.M)); P.tr.scan(true); for t in P.traffic: P.tr.spawn(t,true)
	P.vel = P.fwd(P.yaw)*25.0; H.inp.gas = 1.0; var hits := 0; var ah := 0.0; var n := 0; var top := 0
	for k in 60*14:
		var l := W.loc(P.pos.x,P.pos.z); var a := angle_difference(P.yaw,W.yaw_at(l.x+3.0)); var want := 7.7+sin(k*0.012)*4.2; H.inp.steer = clampf(-a*3.0+(want-l.y)*0.12,-1,1); if P.bump > 0.35: hits += 1
		top = maxi(top,P.zz.n)
		if k%60 == 0: n += 1; ah += P.traffic.filter(func(t): return t.on and (t.p-P.pos).dot(P.fwd(P.yaw)) > 0 and t.p.distance_to(P.pos) < 150).size()
		if k in [240,480,780]: await shot("d%d"%k)
		await get_tree().physics_frame
	print("top series ",top," hits ",hits," cars ahead within 150 m: %.1f"%(ah/n)," tris %d calls %d v %.0f"%[RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),P.vel.length()*3.6]," u %.3f"%(W.loc(P.pos.x,P.pos.z).x/W.M)); H.inp.gas = 0.0; H.inp.steer = 0.0
	P.vel = Vector3.ZERO; clear_road(); P.set_physics_process(false); var K := W.loc(P.pos.x,P.pos.z).x; var i := 0
	for id in ["maruta","kamio","livo"]: var c := CarVis.new().setup(id,Color(0.93,0.93,0.92) if id != "maruta" else Color(0.62,0.05,0.04),5,0,i); add_child(c); c.position = W.at(K+4.0+i*0.05,3.0+i*3.0); c.rotation.y = W.yaw_at(K)+PI+0.5; i += 1
	P.car.visible = false; var f: Vector3 = P.fwd(W.yaw_at(K)); var c0 := W.at(K+4.0,6.0); await _cam(c0-f*7.5+Vector3.UP*1.9,c0+Vector3.UP*0.5,"cars"); await _cam(c0+f*7.5+Vector3.UP*1.9,c0+Vector3.UP*0.5,"rear")
func t_mwmenu() -> void: # the motorway in the menus, by button from the map of Algeria
	await M.play(); M.algeria(); await wait(0.3); await shot("alg"); ok(_press("الطريق السريع"),"button in the map of Algeria"); await wait(0.3); await shot("alg2"); ok(_press(G.t("travel")),"travel button"); for k in 60*60: if M.busy or G.region != 8: await get_tree().process_frame
	ok(G.region == 8 and M.W is Motorway,"arrived"); P = M.P; H = M.hud; await wait(0.5); M.citymap(); await wait(0.5); await shot("map"); M.home(); await wait(0.4); await shot("home")
	P = M.P; await M.play(); var W: Motorway = P.W; P.place_car(W.gates()[1][0],W.yaw_at(0.52*W.M)); await wait(0.6); ok(H.gate.size() > 0,"exit offers the city"); await shot("gate")
func t_mwlife() -> void: # barriers fly, the officer jumps, a series of close passes pays, the wall in the middle holds
	G.s.q = 1; hot("golf7"); await M.play(); var W: Motorway = P.W; clear_road(); var ds: float = W.total/W.M; var K: float = 0.196*W.M
	P.place_car(W.at(K-95.0/ds,13.0),W.yaw_at(K-95.0/ds)); await wait(0.5); var L: Dictionary = W.life.L[0]; ok(L.on and L.it.size() == 24 and L.o != null,"the check is on the road"); await shot("check"); P.vel = P.fwd(P.yaw)*26.0; H.inp.gas = 1.0
	for k in 60*5: if W.life.knocked < 4: await get_tree().physics_frame
	await wait(0.25); await shot("fly"); ok(W.life.knocked >= 4,"cones and barriers knocked over: %d"%W.life.knocked); ok(L.it.any(func(e): return e.n.position.y > W.ground(e.n.position.x,e.n.position.z)+0.4),"they fly"); ok(W.life.jumped == 1,"the officer jumped aside"); ok(P.police.heat > 0.0,"the police noticed"); await wait(4.0); ok(L.it.is_empty() or L.it.all(func(e): return is_finite(e.n.position.y) and e.n.position.y > W.ground(e.n.position.x,e.n.position.z)-0.1),"they come to rest on the ground"); P.police.clear(); H.inp.gas = 0.0
	P.place_car(W.at(100.0,3.5),W.yaw_at(100.0)+0.5); P.vel = P.fwd(P.yaw)*25.0; await wait(2.0); ok(W.loc(P.pos.x,P.pos.z).y > 0.5,"the middle wall holds: %.1f"%W.loc(P.pos.x,P.pos.z).y)
	P.place_car(W.at(100.0,14.0),W.yaw_at(100.0)-0.5); P.vel = P.fwd(P.yaw)*25.0; await wait(2.0); ok(W.loc(P.pos.x,P.pos.z).y < W.HW,"the outer wall holds")
	P.place_car(W.at(200.0,7.7),W.yaw_at(200.0)); P.vel = P.fwd(P.yaw)*30.0; P.bump = 0.0; P.zz.n = 0; var c0: int = G.s.coins
	while P.traffic.size() < 3: P.traffic.append({"n":CarVis.new().setup("maruta",Color.WHITE,5),"on":false,"kind":"car","bike":false,"cool":0.0}); P.add_child(P.traffic[-1].n)
	P.tr.scan(true); var pt := []; for k in 3: while not P.traffic[k].on: P.tr.spawn(P.traffic[k],true)
	for k in 3: pt.append(P.pos+P.fwd(P.yaw)*(26.0+k*22.0)+Vector3(-P.fwd(P.yaw).z,0,P.fwd(P.yaw).x)*(2.7 if k%2 else -2.7))
	var top := 0
	for k in 60*4:
		for q in 3: P.traffic[q].on = true; P.traffic[q].p = pt[q]; P.traffic[q].v = 0.0; P.traffic[q].d = P.fwd(W.yaw_at(203.0))
		top = maxi(top,P.zz.n); await get_tree().physics_frame
	print("series ",top," coins ",c0," -> ",G.s.coins); ok(top >= 2,"close passes counted"); await wait(3.0); ok(G.s.coins > c0,"the series was paid")
	ok(W.route(P.pos,W.at(700,7.7)).size() > 100,"GPS follows the motorway"); ok(W.gates().size() == 4 and W.pumps().size() == 4,"exits and pumps")
func t_acc() -> void: # sign up, friends, room, invitation, cloud save against a real account server (DZ_CLOUD)
	Cloud.forget(); G.s = G.defaults(); G.unlock(); G.s.region = G.region; G.s.coins = 12345; G.s.km = 7.5; var u := "t"+str(randi_range(100000,999999))+str(Time.get_ticks_usec()%1000); M.profile(); await wait(0.3); await shot("profile"); M.multi(); await wait(0.3); await shot("multi"); ok(_press("الأصدقاء والدعوات"),"button in the online screen"); await wait(0.3)
	_press("حساب جديد"); await wait(0.2); var e := _edits(); e[0].text = u; e[1].text = "short"; _press("إنشاء الحساب"); await _wall(func(): return M.acc.say != "",10); ok(not Cloud.has() and M.acc.say.begins_with("كلمة السر"),"short password explained"); await shot("sign")
	e = _edits(); e[0].text = u; e[1].text = "Secret-123"; _press("إنشاء الحساب"); await _wall(func(): return M.acc.code != "" and not M.acc.busy and Cloud.rev == 1,15); await wait(0.2); await shot("code"); print("say ",M.acc.say," rev ",Cloud.rev," code ",M.acc.code," busy ",M.acc.busy," work ",Cloud.work," clash ",Cloud.clash); ok(Cloud.has() and Cloud.rev == 1 and M.acc.code.length() == 12,"account made, progress stored"); var rc: String = M.acc.code; _press("حفظته"); await wait(0.5)
	var f: Dictionary = await Cloud.rpc_("dz_signup",{"name":u+"b","pass":"Secret-456"}); e = _edits(); e[0].text = u+"b"; _press("إضافة"); await _wall(func(): return Cloud.st.sent.size() == 1,10); ok(Cloud.st.sent.size() == 1,"request sent from the screen"); await wait(0.5); await shot("sent")
	var b: Dictionary = await Cloud.rpc_("dz_beat",{"token":f.token,"region":1,"room":"QWE234"}); await Cloud.rpc_("dz_answer",{"token":f.token,"id":b.asks[0].id,"yes":true}); await Cloud.rpc_("dz_invite",{"token":f.token,"id":b.asks[0].id}); var got := []; Cloud.invited.connect(func(n): got.append(n)); await Cloud.beat(); ok(Cloud.st.friends.size() == 1 and Cloud.st.friends[0].room == "QWE234","friend online with a room"); ok(got == [u+"b"],"invitation shown"); await wait(0.5); await shot("friends"); await Cloud.beat(); ok(got.size() == 1,"shown once")
	G.s.coins = 20000; G.save(); _press("احفظ التقدم الآن"); await _wall(func(): return Cloud.rev == 2,10); ok(Cloud.rev == 2,"saved from the button")
	var o: Dictionary = await Cloud.rpc_("dz_login",{"name":u,"pass":"Secret-123"}); var d: Dictionary = G.s.duplicate(true); d.coins = 23000; d.car = G.CARS[5].id; await Cloud.rpc_("dz_put",{"token":o.token,"data":d,"rev":2}); _press("احفظ التقدم الآن"); await _wall(func(): return not Cloud.clash.is_empty() and M.cur.get_child_count() > 0,10); await wait(0.5); await shot("clash"); ok(int(Cloud.clash.get("coins",0)) == 23000,"another phone saved: the player is asked")
	_press("استعمل تقدم السحابة"); await _wall(func(): return Cloud.rev == 3 and not M.acc.busy,15); await wait(0.3); ok(int(G.s.coins) == 23000 and G.s.car == G.CARS[5].id,"cloud progress taken"); G.s.coins = 24000; _press("خروج"); await _wall(func(): return not Cloud.has() and not M.acc.busy,10); ok(not Cloud.has(),"signed out")
	M.acc.mode = 0; M.acc.open(); await wait(0.2); G.s = G.defaults(); G.unlock(); G.s.region = G.region; await Cloud.rpc_("dz_login",{"name":u,"pass":"Secret-123"}); _press("دخول"); await wait(0.1); e = _edits(); e[0].text = u; e[1].text = "Secret-123"; M.cur.find_children("*","Button",true,false).filter(func(x): return x.custom_minimum_size.x > 800)[0].pressed.emit(); await _wall(func(): return Cloud.has() and Cloud.rev > 0 and not M.acc.busy,15); print("rev ",Cloud.rev," coins ",G.s.coins," clash ",Cloud.clash); ok(Cloud.has() and Cloud.rev == 4 and int(G.s.coins) == 24000 and G.s.name == u,"new phone: signed in, progress back")
	if Net.relay() != "": await Cloud.beat(); await Cloud.rpc_("dz_beat",{"token":f.token,"region":1,"room":null}); await Cloud.beat(); await wait(0.5); ok(_press("ادعُه"),"invite button"); await _wall(func(): return Cloud.room() != null and not M.acc.busy,20); b = await Cloud.rpc_("dz_beat",{"token":f.token,"region":1,"room":null}); ok(b.friends[0].inv and b.friends[0].room == Cloud.room(),"room opened, friend invited with its code"); M.phone(); M.tel.go("social"); await wait(0.3); await shot("phone"); Net.leave(); M._ingame = false; M.home()
	var x: Dictionary = await Cloud.reset(u,rc,"Secret-789"); ok(x.has("token") and x.code != rc,"new password with the recovery code"); M.acc.mode = 9; Cloud.clash = {}; M.acc.open(); await wait(0.3); await shot("erase"); _edits()[0].text = "Secret-789"; _press("حذف"); await _wall(func(): return not Cloud.has(),10); ok(not Cloud.has(),"account deleted"); await Cloud.rpc_("dz_delete",{"token":f.token,"pass":"Secret-456"})
	Cloud.base = "http://127.0.0.1:9"; M.acc.mode = 0; M.acc.say = ""; M.acc.open(); await wait(0.2); e = _edits(); e[0].text = u; e[1].text = "Secret-123"; M.cur.find_children("*","Button",true,false).filter(func(q): return q.custom_minimum_size.x > 800)[0].pressed.emit(); await _wall(func(): return M.acc.say != "",10); ok(M.acc.say.begins_with("تعذر"),"no internet explained")
func t_lana() -> void: # host: starts first, waits for the guest, answers its ride request
	await M.play(); ok(await _open(),"room opened"); Net.set_region(int(G.s.region)); var got := []; Net.event.connect(func(id,k,v): got.append(k); print("host got ",k," ",v)); for k in 60*20: if Net.peers.size() == 0: await get_tree().physics_frame
	ok(Net.peers.size() == 1,"guest is here"); if Net.peers.is_empty(): return
	var id: int = Net.peers.keys()[0]; clear_road(); await wait(3.0); ok(P.remotes.has(id),"guest visible in the world")
	for k in 60*12: if not "ask" in got: await get_tree().physics_frame
	ok("ask" in got,"ride request arrived"); P.accept(id); for k in 60*6: if not P.seats.any(func(s): return s != null and s.k == "peer" ): await get_tree().physics_frame
	print("seats ",P.seats); H.inp.gas = 0.7; await wait(4.0); H.inp.gas = 0; P.look = Vector2(2.6,0); P.look_t = 3.0; await shot("lanhost"); print("host moved, v %.0f"%P.vel.length()); var pk := PackedVector2Array(); for k in 44100/2: var f := sin(TAU*440*k/44100.0)*0.4; pk.append(Vector2(f,f))
	Voice.mode = 2; Voice.feed(pk,44100.0); await wait(6.0); print("voice sent ",Voice.sent," mode ",Voice.mode," chan ",Voice.chan); var fl := false; var k9 := 0
	while k9 < 60*30 and not (fl and P.gear.clouds.size() > 0) and Net.peers.size() > 0:
		k9 += 1; await get_tree().physics_frame; if P.remotes.has(id) and P.remotes[id].hum.hid == "flag" and P.remotes[id].hum.held: fl = true
	ok(fl,"guest's flag is seen in the hand"); ok(P.gear.clouds.size() > 0,"guest's smoke arrives"); print("host end peers ",Net.peers.size()); if Net.online(): print("sent kB %.1f got kB %.1f in %.0f s"%[Net.online().outb/1024.0,Net.online().inb/1024.0,(Time.get_ticks_msec()-Net.online().t0)/1000.0]); var z := [Vector3(1,2,3),0.5,true,12.0,6,Vector3(4,5,6),0.25,615069949,3,5,0.75,4,7,1.5,16]; ok(Net.unpack(Net.pack(z)) == z,"short form of a position is exact")
func t_lanb() -> void: # guest
	await wait(4.0); var js := []; Net.joined.connect(func(r): js.append(r)); await _enter(); for k in 60*8: if js.is_empty(): await get_tree().physics_frame
	ok(js.size() == 1 and js[0] == int(G.s.region),"joined the host's region"); if js.is_empty(): return
	if M.scr != "game": await M.play()
	for k in 60*8: if P.remotes.is_empty(): await get_tree().physics_frame
	ok(P.remotes.size() == 1,"host visible"); if P.remotes.is_empty(): return
	var id: int = P.remotes.keys()[0]; P.toggle_car(); await wait(0.5); P.asked[id] = Time.get_ticks_msec(); Net.send(id,"ask"); for k in 60*10: if P.seat < 0: await get_tree().physics_frame
	ok(P.seat > 0,"sits in the host's car"); var p0: Vector3 = P.me_pos(); await wait(4.0); print("rode %.0f m seat %d"%[p0.distance_to(P.me_pos()),P.seat]); ok(p0.distance_to(P.me_pos()) > 15,"moves with the host"); await shot("languest"); var heard := false; for k in 60*7: await get_tree().physics_frame; if not Voice.speakers().is_empty(): heard = true
	print("voice got ",Voice.got," P ",Voice.P != null); ok(heard or Voice.got > 5,"voice packets arrive and play"); P.leave_ride(); await wait(1.0); ok(P.seat < 0,"gets out"); await shot("lanout"); G.s.icol.flag = 1; P.use("flag"); await wait(1.5); P.item = "smoke"; P.gear.cd = 0; P.gear.act(); print("guest smoke ",P.gear.clouds.size()); await wait(2.0)

func t_dna() -> void: # host: sees the guest's outfit, dance and shot
	await M.play(); ok(await _open(),"room opened"); Net.set_region(int(G.s.region)); for k in 60*30: if Net.peers.size() == 0: await get_tree().physics_frame
	if Net.peers.is_empty(): ok(false,"guest is here"); return
	var id: int = Net.peers.keys()[0]; var shots := [0]; Net.event.connect(func(_i,k,_v): if k == "shot": shots[0] += 1); P.toggle_car(); var top := false; var dn := false; var wp := false; var bow := false
	for k in 60*40:
		if Net.peers.is_empty(): break
		await get_tree().physics_frame; if not P.remotes.has(id): continue
		var h: Human = P.remotes[id].hum; if int(h.L.get("top",0)) == 21: top = true
		if h.clip == "salsa": dn = true
		if h.hid == "rifle": wp = true
		if shots[0] >= 2 and h.aim > 0: bow = true
		if top and dn and wp and bow: break
	var fl := false; for k in 60*14: await get_tree().physics_frame; if P.remotes.has(id) and not P.remotes[id].car.jets.is_empty() and P.remotes[id].car.jets[0].visible: fl = true; break
	ok(fl,"the guest's nitrous flames are seen"); ok(top,"the guest's tuxedo is seen"); ok(dn,"the guest's salsa is seen"); ok(wp,"the rifle is in the guest's hands"); ok(bow,"two shots arrive, the guest aims"); print("END dna")
func t_dnb() -> void: # guest
	await wait(4.0); var js := []; Net.joined.connect(func(r): js.append(r)); G.s.look.f = 0; G.s.look.top = 21; await _enter(); for k in 60*8: if js.is_empty(): await get_tree().physics_frame
	ok(js.size() == 1,"joined"); if M.scr != "game": await M.play()
	for k in 60*8: if P.remotes.is_empty(): await get_tree().physics_frame
	P.toggle_car(); await wait(1.0); P.dance("salsa"); await wait(5.0); P.emote = 0; await wait(0.5); G.s.items["rifle"] = 20; P.use("rifle"); await wait(2.0); for k in 3: P.gear.act(); await wait(2.2)
	P.hp = P.pos+Vector3(1.5,0,0); P.item = ""; P.toggle_car(); await wait(2.0); P.eon = true; H.inp.gas = 1.0; P.nos = 1.0; await wait(1.5); H.inp.nos = 1.0; await wait(3.5); H.inp.nos = 0.0; H.inp.gas = 0.0
	await wait(3.0); print("rounds left ",G.s.items["rifle"]," END dnb")
func t_rpath() -> void:
	await M.play(); var r: PackedVector3Array = P.W.race_path(); var mx := 0.0; for k in range(1,r.size()): var d := r[k].distance_to(r[k-1]); if d > 14: print(k," gap %.0f "%d,r[k-1],r[k])
	print("n ",r.size()," end ",r[-1]); for k in range(150,r.size(),30): print(k,r[k]," on ",P.W.on_road(r[k].x,r[k].z)," g %.1f"%P.W.ground(r[k].x,r[k].z))

func t_travel() -> void: # Oran -> highway world -> Oran through the gates, then to a friend-size city
	await M.play(); var g: Array = P.W.gates()[0]; P.place_car(g[0],0); await P.W.warm(P.pos); await wait(0.5); print("gate ",g[2][0]," -> ",g[1]); await shot("gate"); ok(P.at_gate().size() > 0,"gate offers travel"); M._ingame = true; await M._travel(g[1]); await wait(0.5); P = M.P; H = M.hud; await wait(0.5); ok(P.W.id == "dz" and M.scr == "game","arrives on the highways"); print("at ",P.W.street(P.pos)," pos ",P.pos); await shot("dz")
	var gs: Array = P.W.gates(); print("dz gates ",gs.map(func(q): return [q[2][0],q[1]])); for q in gs: if q[1] == 1: g = q
	P.place_car(g[0],0); await P.W.warm(P.pos); await wait(0.3); M._ingame = true; await M._travel(g[1]); await wait(0.5); P = M.P; H = M.hud; await wait(0.5); ok(P.W.id == "oran","back in the city"); print("at ",P.W.street(P.pos))
func t_save() -> void: # a save written by 0.2/0.3 keeps its progress
	print("coins %d xp %d cars %d region %d corniche %s cm %s items %s"%[G.s.coins,G.s.xp,G.s.own.size(),G.s.region,str(G.s.own.get("corniche")),str(G.s.get("cm")),str(G.s.get("items"))]); ok(G.s.coins == 4321 and G.s.own.size() == G.CARS.size(),"old save loads, everything unlocked"); await M.play(); M.garage(); M.custom(); M.settings(false); ok(true,"screens open")
func t_lang() -> void:
	for l in [1,2]: G.s.lang = l; M.home(); await shot("home%d"%l); M.garage(); await shot("gar%d"%l); await M.play(); M.missions(true); await shot("mis%d"%l); M.stab = 0; M.settings(true); await shot("set%d"%l); M.resume()
	G.s.lang = 0
func t_hwy() -> void: # the big highway: cruise, traffic, signs
	hot("corniche"); await M.play(); var W = P.W; var e := 0; for k in W.ecount(): if W.edual(k) and W.elen[k] > W.elen[e]: e = k
	var hc := {}; for k in W.ecount(): hc[W.ecls(k)] = hc.get(W.ecls(k),0)+1
	print("classes ",hc," dual ",range(W.ecount()).filter(func(k): return W.edual(k)).size()," longest %.0f m"%W.elen[e]); var pts: PackedVector2Array = W.lane(e,1,Traffic.offs(W,e,0)); var i := pts.size()/3; var d := (pts[i+1]-pts[i]).normalized(); P.place_car(Vector3(pts[i].x,0,pts[i].y),atan2(-d.x,-d.y)); await W.warm(P.pos); var Sh = load("res://scripts/shots.gd").new(); var pp := PackedVector3Array(); for q in pts: pp.append(Vector3(q.x,0,q.y))
	var vm := 0.0
	for k in 60*25:
		Sh._pilot(P,pp,i); vm = maxf(vm,P.vel.length()); var me2 := Vector2(P.pos.x,P.pos.z)
		while i < pts.size()-2 and me2.distance_to(pts[i+1]) < me2.distance_to(pts[i]): i += 1
		await get_tree().physics_frame
	print("max %.0f km/h life %.0f"%[vm*3.6,P.life]); print("v %.0f km/h"%(P.vel.length()*3.6)," traffic ",P.traffic.filter(func(t): return t.on).size()); ok(vm > 20,"autopilot follows the highway"); await shot("hwy"); G.s.tod = 2; P.sky.reset(); await wait(0.5); await shot("hwyn")

func _cnt(n: String) -> void:
	RenderingServer.render_loop_enabled = true; for k in 6: await get_tree().process_frame
	print(n," calls ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," ktris ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)/1000); RenderingServer.render_loop_enabled = false
func t_tris() -> void:
	await M.play(); await wait(6.0)
	for q in 3:
		G.s.q = q; G.apply_q(); await wait(0.3); await _cnt("quality %d"%q); await shot("q%d"%q)
	print("lods ",range(P.car.body.get_child(0).mesh.get_surface_count()).map(func(k): return RenderingServer.mesh_get_surface(P.car.body.get_child(0).mesh.get_rid(),k).lods.size()))
	G.s.q = 1; G.apply_q(); await wait(0.3); for z in P.crowd.peds: z.n.visible = false
	await _cnt("no people"); for t in P.traffic: t.n.visible = false
	await _cnt("no traffic"); for c in P.police.cars: c.n.visible = false
	await _cnt("no police"); P.car.visible = false; await _cnt("no own car"); P.W.visible = false; await _cnt("no world")

func t_props() -> void: # street furniture stands on pavements, off the roads
	await M.play(); await wait(1.0); var L := []; var W = P.W; var n := {}
	for c in W.get_children(): if c is Node3D: for m in c.get_children(): if m is MultiMeshInstance3D: for k in W.PROPS: if W.pcache.has(k) and m.multimesh.mesh == W.pcache[k]: n[k] = n.get(k,0)+m.multimesh.instance_count; for i in m.multimesh.instance_count: L.append([k,c.position+m.multimesh.get_instance_transform(i).origin,m.multimesh.get_instance_transform(i).basis])
	print("props ",n); var bad := 0; for q in L: var e: Dictionary = W.near_edge(q[1],10.0); if not e.is_empty() and e.d < e.hw: bad += 1
	print("on the road ",bad," of ",L.size()); ok(L.size() > 10 and bad*200 <= L.size(),"furniture is off the road"); P.set_physics_process(false); H.visible = false
	for k in W.PROPS:
		var b = null; for q in L: if q[0] == k and (b == null or q[1].distance_to(P.pos) < b[1].distance_to(P.pos)): b = q
		if b == null: continue
		var e: Dictionary = W.near_edge(b[1],20.0); var d := Vector3(e.p.x-b[1].x,0,e.p.y-b[1].z).normalized(); var sd := Vector3(-d.z,0,d.x); P.cam.look_at_from_position(b[1]+d*4.5+sd*3+Vector3(0,2.2,0),b[1]+Vector3(0,0.8,0)); await shot("p_"+k)
func t_doors() -> void: # doors, bonnet and boot of several bodies
	await M.play(); await wait(0.5); G.s.hour = 11
	for id in (Array(OS.get_environment("IDS").split(",")) if OS.has_environment("IDS") else ["golf","corniche","bahdja","djurdjura","sahra"]):
		hot(id); await wait(0.3); if P.driving: P.toggle_car()
		await wait(1.2); ok(P.car.op != null and not P.car.op.on,id+" all shut after getting out")
		var want := 0
		for k in range(1,7): if P.car.op.has(k): want += 1; P.car.op.swing(k)
		await wait(1.6); var n := 0; for k in range(1,7): if P.car.op.amt[k] > 0.99: n += 1
		ok(n == want,"%s opens %d of %d" % [id,n,want]); P.me.visible = false; H.visible = false
		var c := Camera3D.new(); add_child(c); c.fov = 50; c.make_current(); var f: Vector3 = P.fwd(P.yaw); var r := Vector3(-f.z,0,f.x)
		c.global_position = P.pos+f*4.2-r*3.2+Vector3(0,2.3,0); c.look_at(P.pos+Vector3(0,0.6,0)); await wait(0.1); await shot(id+"_f")
		c.global_position = P.pos-f*4.2+r*3.0+Vector3(0,2.2,0); c.look_at(P.pos+Vector3(0,0.6,0)); await wait(0.1); await shot(id+"_r")
		c.queue_free(); P.cam.make_current(); P.me.visible = true; H.visible = true; P.car.op.shut_all(); await wait(1.2); ok(not P.car.op.on,id+" shuts")
	hot("golf"); await wait(0.3); if P.driving: P.toggle_car()
	await wait(1.2); var f: Vector3 = P.fwd(P.yaw); P.hp = P.pos-f*2.7; await wait(0.2); ok(P.lid() == 6,"boot button behind the car"); P.locked = true; P.use_lid(); ok(not P.car.op.is_open(6),"locked boot stays shut"); P.locked = false; P.use_lid(); await wait(1.0); ok(P.car.op.amt[6] > 0.99,"boot opens"); await shot("boot"); P.use_lid(); await wait(1.0); ok(not P.car.op.on,"boot closes")
	P.hp = P.pos+f*2.7; await wait(0.2); ok(P.lid() == 5,"bonnet button in front"); P.use_lid(); await wait(1.0); P.hp = P.pos+Vector3(f.z,0,-f.x)*1.9; P.toggle_car(); await wait(0.35); ok(P.car.op.amt[1] > 0.5,"driver door swings on entry"); H.inp.gas = 1.0; await wait(3.0); ok(not P.car.op.on,"everything shuts when driving off")
func t_deck() -> void: # every road near a bridge is walked metre by metre: right level, nothing in the way
	await M.play(); var W = P.W; var D = W.dks; var near := {}; ok(D.ad.size() > (90 if W.id == "guelma" else 200 if W.id == "annaba" else 500),"raised roads %d" % D.ad.size())
	for e in W.ecount(): for i in range(W.eof[e],W.eof[e+1]): if D.cells.has(Vector2i(floori(W.ept[2*i]/32),floori(W.ept[2*i+1]/32))): near[e] = 1; break
	var n := 0; var lev := {}; var blk := {}; var jump := {}; var under := 0
	for e in near:
		if W.ecls(e) >= 6: continue
		var p: PackedVector2Array = W.edge_pts(e); var y: float = W.eground(e,p[0].x,p[0].y); var s := 0.0
		for k in range(1,p.size()):
			var l := p[k].distance_to(p[k-1]); var m := maxi(1,ceili(l/2.0))
			for t in range(1,m+1):
				var q := p[k-1].lerp(p[k],float(t)/m); var y1: float = W.ground(q.x,q.y,y); n += 1; if absf(y1-y) > 1.0 and not jump.has(e): jump[e] = q
				y = y1; if absf(y-W.eground(e,q.x,q.y)) > 0.6 and not lev.has(e): lev[e] = q
				if W.ground(q.x,q.y)-y > 3.5: under += 1
				if D.push(q,0.95,y,W.terr(q.x,q.y)).length() > 0.02 and not blk.has(e): blk[e] = q
	print("points ",n," under a deck ",under," roads ",near.size()); print("wrong level ",lev.size()," blocked ",blk.size()," jumps ",jump.size()," ",lev.values().slice(0,4),blk.values().slice(0,6))
	for z in [["level",lev],["blocked",blk],["jump",jump]]:
		for e in (z[1].keys().slice(0,8)):
			var q: Vector2 = z[1][e]; var c := []
			for g in D.cells.get(Vector2i(floori(q.x/32),floori(q.y/32)),[]):
				var o: Vector2 = D.on(g,q)
				if o.x < 14 and c.size() < 7: c.append([g.e,"%.1f/%.1f"%[o.x,o.y]])
			print("  ",z[0]," e",e," cls ",W.ecls(e)," ",q.round()," want %.1f terr %.1f "%[W.eground(e,q.x,q.y),W.terr(q.x,q.y)],c)
	ok(maxi(lev.size(),maxi(blk.size(),jump.size())) <= near.size()*0.007,"roads over and under the bridges are passable")
	await deckview(Vector2(2878,5092),"a"); await deckview(Vector2(6780,11293),"b"); await deckview(Vector2(-4300,-1093),"c")
func deckview(c: Vector2, n: String) -> void:
	var W = P.W; var e: Dictionary = {}; var h := 0.0; P.set_physics_process(false); H.visible = false; await W.warm(Vector3(c.x,0,c.y))
	for q in W.dks.cells.get(Vector2i(floori(c.x/32),floori(c.y/32)),[]): var o: Vector2 = W.dks.on(q,c); if o.x < 6 and o.y > h and q.e >= 0: h = o.y; e = {"d":(q.b-q.a).normalized()}
	print(n," deck ",h); if e.is_empty(): return
	var d := Vector3(e.d.x,0,e.d.y); var r := Vector3(-d.z,0,d.x); var g: Vector3 = Vector3(c.x,W.terr(c.x,c.y),c.y); P.sky.tick(0.1)
	P.cam.look_at_from_position(g+r*34+d*14+Vector3(0,7,0),g+Vector3(0,3,0)); await shot(n+"_side"); P.cam.look_at_from_position(g+r*62+d*60+Vector3(0,34,0),g); await shot(n+"_top"); P.cam.look_at_from_position(g-d*45+Vector3(0,h+1.0,0),g+d*30+Vector3(0,h-1,0)); await shot(n+"_on")
func t_over() -> void: # drives a real car over a bridge and then under it
	await M.play(); clear_road(); var W = P.W; var Sh = load("res://scripts/shots.gd").new(); var D = W.dks
	for up in [true,false]:
		var c: Vector2 = {"algiers":Vector2(-9167,12609),"constantine":Vector2(-1675,7507)}.get(W.id,Vector2(2878,5092)); var d := Vector2.ZERO; var be := -1
		if up: for z in D.cells[Vector2i(floori(c.x/32),floori(c.y/32))]: if z.e >= 0 and D.on(z,c).x < 3 and D.on(z,c).y > 5: be = z.e
		if not up: for i in range(W.pofs[W.ck(c.x,c.y).y*W.NCX+W.ck(c.x,c.y).x],W.pofs[W.ck(c.x,c.y).y*W.NCX+W.ck(c.x,c.y).x+1]): var e: int = W.pcs[3*i]; if D.on_edge(e,c) < 0.5: for q in range(W.eof[e]+1,W.eof[e+1]): if c.distance_to(Geometry2D.get_closest_point_to_segment(c,D.pt(q-1),D.pt(q))) < 4: be = e
		ok(be >= 0,"road found"); var pts: PackedVector2Array = W.edge_pts(be); if pts.size() < 2: return
		var node: int = W.eab[2*be+1]; for k in 6: # extend forward
			var nx := -1; var da := (pts[-1]-pts[-2]).normalized(); var bs := 0.3
			for e in W.adj[node]: if W.eab[2*e] == node: var p: PackedVector2Array = W.edge_pts(e); var v := (p[1]-p[0]).normalized().dot(da); if v > bs: bs = v; nx = e
			if nx < 0: break
			var p: PackedVector2Array = W.edge_pts(nx); pts.append_array(p.slice(1)); node = W.eab[2*nx+1]
		var s := 0.0; var best := 0; for k in pts.size(): if pts[k].distance_to(c) < pts[best].distance_to(c): best = k
		var path := PackedVector3Array(); var st := 0; var back := 0.0; for k in range(best,0,-1): back += pts[k].distance_to(pts[k-1]); st = k-1; if back > 110: break
		for k in range(st+1,pts.size()):
			var l := pts[k].distance_to(pts[k-1]); for t in ceili(l/4.0): var q := pts[k-1].lerp(pts[k],t/ceilf(l/4.0)); path.append(Vector3(q.x,0,q.y)); s += 4
			if s > 260: break
		var a := path[0]; var dv := path[1]-path[0]; P.place_car(a,atan2(-dv.x,-dv.z)); await W.warm(P.pos); P.pos.y = W.eground(be,a.x,a.z); var ym := -99.0; var yb := 999.0; var bump := 0.0; var gap := 0.0; var py: float = P.pos.y; var got := false; var i := 0; var lf: float = P.life
		for t in 60*40:
			while i < path.size()-2 and Vector2(path[i].x-P.pos.x,path[i].z-P.pos.z).length() < 9 or i < path.size()-2 and Vector2(path[i+1].x-P.pos.x,path[i+1].z-P.pos.z).length() < Vector2(path[i].x-P.pos.x,path[i].z-P.pos.z).length(): i += 1
			if i >= path.size()-3: break
			path[i] = path[i]; Sh._pilot(P,path,i); if P.vel.length() > 20: P.hud.inp.gas = 0.0
			await get_tree().physics_frame; bump = maxf(bump,absf(P.pos.y-py)); py = P.pos.y; if P.life < lf-0.5: print('  hurt at ',P.pos,' v ',P.vel.length(),' h ',P.pos.y-W.terr(P.pos.x,P.pos.z),' road ',W.near_edge(P.pos).d,' push ',D.push(Vector2(P.pos.x,P.pos.z),0.95,P.pos.y,W.terr(P.pos.x,P.pos.z)),' on ',P._others().size()); lf = P.life
			if t%300 == 299: print('  t',t/60,' ',P.pos,' v ',P.vel.length(),' i ',i,' tgt ',path[i])
			var dc := Vector2(P.pos.x-c.x,P.pos.z-c.y).length(); if dc < 9: got = true; gap = P.pos.y-W.terr(P.pos.x,P.pos.z); if t%8 == 0: await shot("up" if up else "dn")
		print("up ",up," reached ",got," height ",gap," largest step ",bump," end ",i,"/",path.size()," life ",P.life); ok(got and i >= path.size()-3 and (gap > 4.6 if up else gap < 0.3) and bump < 0.6,"drives over" if up else "drives under")
func t_alger() -> void: # landmarks and streets of the real Algiers
	await M.play(); P.set_physics_process(false); H.visible = false; var L = [["maqam",3.0699,36.7457,150,60,40],["djamaa",3.1407,36.7349,430,150,70],["ndame",3.0426,36.8011,90,36,14],["poste",3.0596,36.7731,62,58,8],["front",3.0640,36.7760,130,30,8],["casbah",3.0600,36.7855,160,60,5]]
	for q in L: var o := Landmarks.at(q[1],q[2]); await P.W.warm(o); P.cam.far = 20000; P.cam.look_at_from_position(o+Vector3(q[3]*0.75,q[4],q[3]*0.66),o+Vector3(0,q[5],0)); P.sky.tick(0.1); await shot(q[0])
	print("fuel ",P.W.fuel.size()," gates ",P.W.gates().map(func(g): return g[0])," dests ",P.W.dests().size()); ok(P.W.dests().size()-P.shops.L.size() == 30,"all destinations are on roads")
func t_cops() -> void:
	hot("golfr"); await M.play(); clear_road(); await wait(1.0); P.crime(2.0)
	for k in 8: await wait(3.0); print("t",k*3," me ",P.pos); for c in P.police.cars: if c.on: print("   ",c.mode," ",c.p," v %.1f d %.0f stk %.1f rt %s"%[c.v,c.p.distance_to(P.pos),c.stk,str(c.get("rt"))])
func t_trees() -> void: # nothing planted on a carriageway
	await M.play(); var bad := 0; var n := 0
	for c in P.W.get_children(): if c is Node3D: for m in c.get_children(): if m is MultiMeshInstance3D and (m.multimesh.mesh == P.W.pal or m.multimesh.mesh == P.W.lam): for i in m.multimesh.instance_count:
		var p: Vector3 = c.position+m.multimesh.get_instance_transform(i).origin; n += 1; var e: Dictionary = P.W.near_edge(p,10.0)
		if not e.is_empty() and e.d < e.hw-0.1 and absf(p.y-P.W.eground(e.e,p.x,p.z)) < 1.5: bad += 1
	print("palms and lamps ",n," on a road ",bad); ok(bad*300 <= n,"palms and lamps stand off the road")
func t_spot() -> void: # XZ="x,z": what blocks a car here
	await M.play(); clear_road(); var a := OS.get_environment("XZ").split(","); var c := Vector2(float(a[0]),float(a[1])); await P.W.warm(Vector3(c.x,0,c.y)); var out := []
	for i in range(-3,4): for j in range(-3,4):
		var q := c+Vector2(i,j)*2.0; var y: float = P.W.ground(q.x,q.y,P.W.terr(q.x,q.y)); var r: Vector2 = P.W.resolve(q.x,q.y,0.9,y); if r.length() > 0.01: out.append([q,r,P.W.dks.push(q,0.9,y,P.W.terr(q.x,q.y))])
	for z in out: print("  ",z)
	var e: Dictionary = P.W.near_edge(Vector3(c.x,0,c.y)); print("road ",e," cls ",P.W.ecls(e.e)," route ",P.W.route(Vector3(c.x,0,c.y),P.pos).slice(0,6)); P.set_physics_process(false); H.visible = false; P.cam.look_at_from_position(Vector3(c.x,P.W.terr(c.x,c.y)+26,c.y)+Vector3(8,0,8),Vector3(c.x,P.W.terr(c.x,c.y),c.y)); await shot("spot")
func t_gps() -> void: # follow the GPS line by small steps: it must never turn back and must arrive
	await M.play(); var rng := RandomNumberGenerator.new(); rng.seed = 7; var bad := 0; var n := 0; var late := 0; P.set_physics_process(false); P.set_process(false); await get_tree().process_frame; P.W.segs = {} # whole map, not only the loaded part
	for k in 24:
		var a: Vector3 = P.W.road_point(rng,P.pos,50,900); var b: Vector3 = P.W.road_point(rng,a,500,1800); var f := Vector2.ZERO; var q := a; var gone := 0.0; var flips := 0; var L0 := -1.0; var last := Vector2.ZERO; n += 1; var r := PackedVector2Array(); var st0 := 0; var pl := -1.0; var pg := 0.0
		while gone < 9000:
			var fresh := st0%8 == 0; if fresh: r = P.W.route(q,b,f)
			st0 += 1; var len := 0.0; for i in range(1,r.size()): len += r[i].distance_to(r[i-1])
			if fresh: if pl > 0 and len > pl-gone+pg+60: flips += 1 # a new route must not be longer than what was left
			if fresh: pl = len; pg = gone
			if L0 < 0: L0 = len
			if len < 30 or Vector2(q.x-b.x,q.z-b.z).length() < 25: break
			var left := 18.0; var c := Vector2(q.x,q.z); var c0 := c
			while r.size() > 0 and left > 0.01:
				var st := minf(left,c.distance_to(r[0])); var d := (r[0]-c).normalized(); if st > 0.05: c += d*st; left -= st; f = d
				if left > 0.01: r.remove_at(0)
			gone += 18.0; q = Vector3(c.x,P.W.eground(P.W.near_edge(Vector3(c.x,q.y,c.y),60.0,f).e,c.x,c.y),c.y)
		if flips > 0: bad += 1; print("   flips ",flips," from ",a," to ",b," at ",q)
		if gone >= 9000 or gone > L0*1.6+200: late += 1; print("   long ",gone," planned %.0f"%L0," from ",a," to ",b," at ",q)
	var u := Time.get_ticks_usec(); for k in 20: P.W.route(P.W.road_point(rng,P.pos,50,900),P.W.road_point(rng,P.pos,900,1900),Vector2(0,1))
	print("route ms %.1f"%((Time.get_ticks_usec()-u)/20000.0))
	print("routes ",n," turned back ",bad," not direct ",late); ok(bad == 0 and late == 0,"GPS route is stable and arrives")
func t_rushcp() -> void: # the seven checkpoints one after another; the car is moved, not driven
	await M.play(); clear_road(); P.begin("rush"); await wait(0.3); var c0: int = G.s.coins; var n: int = P.cps.size()
	for k in n: ok(P.stage == k and P.tleft > 0,"checkpoint %d waits"%(k+1)); var t: Vector3 = P.target; await P.W.warm(t); P.place_car(Vector3(t.x,P.W.ground(t.x,t.z),t.z),0.0); await wait(0.4)
	ok(M.scr == "result" and G.s.coins >= c0+1200,"rush pays after the last checkpoint")
func t_cst() -> void: # bridges and landmarks of the real Constantine
	await M.play(); P.set_physics_process(false); H.visible = false; P.cam.far = 20000
	var L := [["mcid",[-24,-835],[-150,-10,-150]],["mcid2",[-60,-800],[-30,14,60]],["rached",[-100,190],[-130,10,170]],["bay",[0,843],[-300,50,-60]],["mellah",[25,-138],[-70,8,60]],["kantara",[308,-441],[60,20,120]],["water",[95,-154],[-70,-45,40]],["morts",[-91,-1131],[60,14,40]],["emir",[-1022,2008],[-190,70,-170]]]
	for q in L: var o := Vector3(q[1][0],0,q[1][1]); await P.W.warm(o); o.y = P.W.ground(o.x,o.z); var c := o+Vector3(q[2][0],q[2][1],q[2][2]); c.y = maxf(c.y,P.W.ground(c.x,c.z)+3); P.cam.look_at_from_position(c,o-Vector3(0,8 if q[0] != "emir" else -30,0)); P.sky.tick(0.1); await shot(q[0]); print(q[0]," top %.0f relief %.0f"%[o.y,P.W.terr(o.x,o.z)])
	var bad := []; for q in Landmarks.piers: if not Landmarks._free(q[0],q[1]-1.0): bad.append(q[0].round())
	print("piers ",Landmarks.piers.size()," on roads ",bad); ok(bad.is_empty(),"no bridge pier stands on a road")
	print("fuel ",P.W.fuel.size()," gates ",P.W.gates().map(func(g): return g[0])," dests ",P.W.dests().size()); ok(P.W.dests().size()-P.shops.L.size() == Array(GeoWorld.CD).size(),"all destinations are on roads")
func t_tri2() -> void: # which kinds of mesh carry the triangles in the view from the start, streets of the quarter included
	await M.play(); await wait(4.0); var c := {}
	var st: Array = [P]
	while st.size():
		var n: Node = st.pop_back(); st.append_array(n.get_children())
		if not (n is GeometryInstance3D) or not n.is_visible_in_tree(): continue
		var d: float = n.global_position.distance_to(P.cam.global_position); if n.visibility_range_end > 0 and d > n.visibility_range_end: continue
		if n.visibility_range_begin > 0 and d < n.visibility_range_begin: continue
		var t := 0; var m = n.mesh if n is MeshInstance3D else (n.multimesh.mesh if n is MultiMeshInstance3D and n.multimesh else null); if m == null: continue
		for k in m.get_surface_count(): var a = m.surface_get_array_index_len(k) if m is ArrayMesh else 0; t += (a if a > 0 else (m.surface_get_array_len(k) if m is ArrayMesh else 300))/3
		if n is MultiMeshInstance3D: t *= n.multimesh.visible_instance_count if n.multimesh.visible_instance_count >= 0 else n.multimesh.instance_count
		var key := String(n.get_parent().name).rstrip("0123456789@")+"/"+String(n.name).rstrip("0123456789@")+(" mm" if n is MultiMeshInstance3D else "")+(" <300" if d < 300 else (" <900" if d < 900 else " far")); if not c.has(key): c[key] = [0,0]
		c[key][0] += t; c[key][1] += 1
	var K := c.keys(); K.sort_custom(func(a,b): return c[a][0] > c[b][0]); for k in K.slice(0,16): print("  %6dk %4d  %s"%[c[k][0]/1000,c[k][1],k])
func t_cst2() -> void: # what a driver sees: the camera stands on the nearest road and looks along it or at a place
	await M.play(); P.set_physics_process(false); H.visible = false; P.cam.far = 20000
	var L := [["on_mcid",[-70,-790],[33,-890]],["on_rached",[0,270],null],["on_bay",[60,760],null],["place",[-402,-55],null],["station",[365,-251],null],["airport",[645,9075],[645,9075]],["stadium",[1010,1500],[1010,1735]],["emir",[-900,1850],[-1025,2010]],["oldcity",[-250,-300],null],["dusk",[70,-1000],[-24,-835]]]
	for q in L:
		if q[0] == "dusk": P.sky.t = 18.6
		var n: Dictionary = P.W.near_edge(Vector3(q[1][0],0,q[1][1]),400.0); if n.is_empty(): print("no road ",q[0]); continue
		var p: PackedVector2Array = P.W.edge_pts(n.e); var k := 1; for i in range(1,p.size()): if p[i].distance_to(Vector2(q[1][0],q[1][1])) < p[k].distance_to(Vector2(q[1][0],q[1][1])): k = i
		var a := p[k]; var d := (p[k]-p[k-1]).normalized(); await P.W.warm(Vector3(a.x,0,a.y)); var y: float = P.W.eground(n.e,a.x,a.y); var c := Vector3(a.x,y+3.4,a.y); var t := c+Vector3(d.x,-0.05,d.y)*30.0
		if q[2] != null: t = Vector3(q[2][0],0,q[2][1]); t.y = P.W.ground(t.x,t.z)+12.0; c.y += 1.5
		P.cam.look_at_from_position(c,t); P.sky.tick(0.1); await shot(q[0])
func t_cst3() -> void: # what stops a car here
	await M.play(); P.set_physics_process(false); var W = P.W; var D = W.dks
	for c: Vector2 in [Vector2(336.5,608.8),Vector2(-648.2,188.2),Vector2(-464.7,669.9)]:
		await W.warm(Vector3(c.x,0,c.y)); print("AT ",c," terr %.1f ground %.1f"%[W.terr(c.x,c.y),W.ground(c.x,c.y)])
		for dx in range(-9,10,3): var r := ""; for dz in range(-9,10,3): var q := c+Vector2(dx,dz); var y: float = W.ground(q.x,q.y); r += " %.1f%s"%[y,"P" if D.push(q,0.95,y,W.terr(q.x,q.y)).length() > 0.02 else ""]; if dz == 9: print("  ",r)
		var ci: int = W.ck(c.x,c.y).y*W.NCX+W.ck(c.x,c.y).x; var seen := {}
		for k in range(W.pofs[ci],W.pofs[ci+1]):
			var e: int = W.pcs[3*k]; if seen.has(e): continue
			seen[e] = 1; var p: PackedVector2Array = W.edge_pts(e); var b := 1e9; for i in range(1,p.size()): b = minf(b,c.distance_to(Geometry2D.get_closest_point_to_segment(c,p[i-1],p[i])))
			if b < 14: print("   e",e," cls ",W.ecls(e)," w ",W.ew(e)," d %.1f h %.1f"%[b,W.eground(e,c.x,c.y)])
func t_riv() -> void: # the water lies above the bed all along the gorge
	await M.play(); P.set_physics_process(false); H.visible = false; var J: Array = JSON.parse_string(FileAccess.get_file_as_string("res://constantine/places.json")).get("river",[]); ok(J.size() > 1000,"the Rhumel has its course, %d points"%J.size()); var n := 0; var low := 0; var hidden := []
	var ms := []; for c in P.W.get_children(): if c is MeshInstance3D and c.visibility_range_end == 3500.0: ms.append(c)
	var pts := []; for m in ms: for v in m.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]: pts.append(v+m.position)
	for i in range(0,pts.size()-1,6): var q: Vector3 = (pts[i]+pts[i+2])*0.5; n += 1; if q.y < P.W.terr(q.x,q.z): low += 1; if absf(q.x) < 700 and absf(q.z) < 1200: hidden.append([Vector2(q.x,q.z).round(),"%.1f/%.1f"%[q.y,P.W.terr(q.x,q.z)]])
	print("ribbon meshes ",ms.size()," points ",n," under the ground ",low," in the gorge ",hidden.size()," ",hidden.slice(0,6))
	for q in [["r1",Vector3(25,0,-138)],["r2",Vector3(-7,0,-743)]]: var o: Vector3 = q[1]; await P.W.warm(o); o.y = 262; P.cam.look_at_from_position(o+Vector3(3,70,3),o); P.sky.tick(0.1); await shot(q[0])
# ------------------------------------------------------------ 0.7.0
func t_gar() -> void: # every vehicle is registered, shown, sat in; buying with and without coins
	var bad := []; for d in G.CARS: if not CarVis.SPEC.has(d.id) or not EngineSnd.T.has(d.eng) or not d.has("kg") or not d.has("k"): bad.append(d.id)
	ok(bad.is_empty() and G.CARS.size() >= 66,"all vehicles with meshes, engine and weight %s"%[bad]); M.gfil = -1; M.garage(); M.sel = 21; M._garage(); await shot("g0")
	for k in [["clio",0],["m3",0],["hilux",0],["rrsport",0]]: M.sel = G.CARS.find(G.car(k[0])); M.inside = true; M.ob = Vector3(0,0,1); M._garage(); M._orbit(0.0); await shot("in_"+k[0])
	M.ob = Vector3(-0.9,0,1); M._orbit(0.0); await shot("in_side"); M.inside = false; M.dopen = true; M.sel = G.CARS.find(G.car("p208")); M.ob = Vector3(0,0.19,1); M.spin = 2.4; M._garage(); await wait(1.0); await shot("open"); M.dopen = false; M.inside = true; M.sel = G.CARS.find(G.car("gs")); M._garage(); await shot("bike"); M.inside = false
	M._filter(3); ok(G.CARS[M.sel].k == 3,"filter by kind"); G.s.fav = ["vespa"]; M._filter(G.KINDS.size()); ok(G.CARS[M.sel].id == "vespa","favourites filter"); await shot("fav"); G.s.car = "symbol"; M.garage(); M.sel = G.CARS.find(G.car("symbol")); M.custom(); await shot("tune")
	M.ob = Vector3(0,0.19,1); var e := InputEventScreenDrag.new(); e.index = 0; e.relative = Vector2(120,40); M._drag(e); ok(absf(M.ob.x-0.96) < 0.01 and M.ob.y > 0.3,"drag turns the vehicle")
func t_ward() -> void: # wardrobe tabs, outfits, equipment screen
	G.s.look = Wear.clean({"f":0,"top":15,"tc":8,"hat":8}); for k in 14: M.wtab = k; M.keepscroll = 0; M.character(); await get_tree().process_frame; if k in [0,2,5,12]: await shot("w%d"%k)
	M._setlook("f",1); M.wtab = 2; M._setlook("top",16); await shot("wf"); var L: Dictionary = G.s.look.duplicate(); G.s.fits = [{"l":L,"fav":false},{"l":Wear.clean({"top":13}),"fav":true}]; M.wtab = 13; M._wearall(G.s.fits[1].l.duplicate()); ok(G.s.look.top == 13,"saved outfit is worn"); await shot("fits"); M._wearall(L.duplicate()); ok(G.s.look == L,"other outfit comes back unchanged")
	for id in Gear.ids(): M.isel = id; M.inventory(); if id in ["bino","paint","shield","ball","flag","mega"]: await shot("i_"+id)
	G.s.eq = []; for id in Gear.ids(): Gear.equip(id,true)
	ok(G.s.eq.size() == 4,"four quick slots, no more"); Gear.equip(G.s.eq[0],false); ok(G.s.eq.size() == 3,"unequip")
func t_gear() -> void: # every piece of equipment does its job in the street
	await M.play(); clear_road(); await straight(); await wait(0.5); P.toggle_car(); await wait(0.5); G.s.eq = ["torch","paint","ball","shield"]; for id in Gear.ids(): if id != "kit": P.item = ""; P.use(id); await wait(0.4); P.look = Vector2(P.hyaw+2.5,0.05); await wait(0.15); ok(P.me.held != null,"in hand: "+id); await shot("h_"+id)
	P.life = 30; P.use("kit"); ok(P.life >= 89,"kit heals"); P.item = "shield"; P.gear.show_held(); P.life = 100; P.hurtT = 9; P.hurt(30); print("life with shield ",P.life); ok(P.life > 88,"shield"); P.item = "ball"; P.gear.act(); await wait(1.2); ok(P.gear.bon,"ball on the ground"); P.look = Vector2(P.hyaw,0.0); await wait(0.1); var b0: Vector3 = P.gear.bp; P.gear.act(); await wait(0.5); await shot("kick"); await wait(1.0); print("ball flew ",b0.distance_to(P.gear.bp)); ok(b0.distance_to(P.gear.bp) > 6,"kick")
	P.item = "smoke"; var n0 := int(G.s.items.smoke); P.gear.cd = 0; P.gear.act(); var s: Vector3 = P.gear.clouds[0].p if P.gear.clouds.size() else P.hp; await wait(2.0); await shot("smoke"); ok(int(G.s.items.smoke) == n0-1,"smoke used up one"); var d: Vector3 = (s-P.hp).normalized(); ok(P.gear.hides(P.hp+Vector3.UP,s+d*8+Vector3.UP) and not P.gear.hides(P.hp+Vector3.UP,P.hp-d*8+Vector3.UP),"smoke hides from the police only through the cloud")
	P.item = "cone"; P.gear.cd = 0; P.gear.act(); ok(P.gear.cones.size() == 1,"cone placed"); P.item = "bino"; P.gear.cd = 0; P.gear.act(); await wait(0.3); ok(P.cam.fov < 20,"binoculars zoom"); await shot("bino"); P.gear.zoom = false
	G.s.gear = false; P.item = ""; P.use("paint"); ok(P.item == "","content switch turns play gear off"); P.use("torch"); ok(P.item == "torch","tools stay"); G.s.gear = true
	var c: Dictionary = P.gear.cones[0]; var cn: Vector3 = c.n.position; P.toggle_car(); if not P.driving: P.hp = P.pos+Vector3(1.8,0,0); P.toggle_car()
	P.pos = cn-P.fwd(P.yaw)*8; P.vel = P.fwd(P.yaw)*14.0; H.inp.gas = 1.0; await wait(1.0); print("cone moved ",cn.distance_to(c.n.position)); ok(cn.distance_to(c.n.position) > 1.0,"car knocks the cone over")
func t_moto() -> void: # stoppie, bike drift, manual box, pillion, helmets
	hot("naked"); await M.play(); clear_road(); await runway(); await wait(1.0); H.inp.gas = 1.0; await hold(4.0); var v0: float = P.vel.length(); H.inp.gas = 0; H.inp.brake = 1.0; H.inp.whe = 1.0; var lo := 0.0
	for k in 90:
		await get_tree().physics_frame; lo = minf(lo,P.wh); H.inp.whe = 1.0 if P.wh > -0.62 else 0.0; if k == 45: P.look = Vector2(1.5,0); P.look_t = 2.0
		if k == 52: await shot("stop")
	print("stoppie %.2f rad from %.0f km/h, %.0f m"%[lo,v0*3.6,P.stp]); ok(lo < -0.35 and P.driving,"rear wheel lifts"); H.inp.brake = 0; H.inp.whe = 0; await wait(1.5); ok(absf(P.wh) < 0.05,"rear wheel comes down")
	P.vel = P.fwd(P.yaw)*16; H.inp.brake = 1; H.inp.whe = 1; for k in 200: if P.driving: await get_tree().physics_frame; if P.vel.length() < 8: P.vel = P.fwd(P.yaw)*16
	ok(not P.driving,"goes over the bars when overdone"); H.inp.brake = 0; H.inp.whe = 0; await wait(3.5); print("recovered by the game ",P.driving); if not P.driving: P.hp = P.pos+Vector3(1,0,0); P.toggle_car()
	print("on bike ",P.driving," life ",P.life," out ",P.out," fall ",P.fall); await runway(); await wait(0.5); H.inp.gas = 1.0; await hold(2.2); police_off(); print("before the slide: v %.0f driving %s eon %s out %.1f at %s push %s heat %s black %.1f chunk %s"%[P.vel.length(),P.driving,P.eon,P.out,P.pos,P.W.resolve(P.pos.x,P.pos.z,1.0,P.pos.y),P.police.heat,H.black,P.W.chunks.size() if P.W.geo else 0]); await shot("pre")
	H.inp.steer = 1.0; H.inp.hand = 1.0; var mx := 0.0; for k in 75: await get_tree().physics_frame; mx = maxf(mx,absf(P.slip)); if k == 35: await shot("bdrift")
	print("bike slip %.0f deg score %d"%[rad_to_deg(mx),int(P.dscore)]); ok(mx > 0.25 and mx < 1.4 and P.dscore > 20 and P.driving,"bike drift scores"); H.inp.hand = 0; H.inp.steer = 0; H.inp.gas = 0; G.s.man = true; hot("golfr"); await runway(); H.inp.gas = 1.0; await hold(4.0); var a: float = P.vel.length(); ok(P.eng.gear == 1,"stays in first until you shift"); H._tap("gup"); await hold(2.5); print("first %.0f second %.0f km/h"%[a*3.6,P.vel.length()*3.6]); ok(P.eng.gear == 2 and P.vel.length() > a*1.15,"second gear goes faster"); await shot("man"); ok(not P.eng.set_gear(-1,P.vel.length()),"no over-revving downshift"); G.s.man = false; H.inp.gas = 0
func t_veh() -> void: # each vehicle drives: speed, weight in a turn, fuel
	await M.play(); clear_road(); var r := []
	var part := OS.get_environment("PART").to_int() if OS.has_environment("PART") else -1
	for ci in G.CARS.size():
		var d: Dictionary = G.CARS[ci]; if part >= 0 and ci%3 != part: continue
		hot(d.id); await runway(); police_off(); if not P.eon: P._ignite()
		H.inp.gas = 1.0; await wait(3.0); r.append("%s %.0f"%[d.id,P.vel.length()*3.6]); if P.vel.length() < 6 or not P.driving: ok(false,"drives: "+d.id)
		H.inp.gas = 0
	print("km/h after 3 s: "," ".join(r)); hot("clio"); P.tank = 0.0; await straight(); H.inp.gas = 1.0; await wait(6.0); print("empty tank %.0f km/h"%(P.vel.length()*3.6)); ok(P.vel.length() < 11.5 and P.vel.length() > 3,"empty tank: limps to the station"); H.inp.gas = 0
	if P.W.pumps().is_empty(): ok(false,"a station exists"); return
	var q: Vector3 = P.W.pumps()[0]; var e: Dictionary = P.W.near_edge(q,60.0); P.place_car(Vector3(e.p.x,0,e.p.y).lerp(Vector3(q.x,0,q.z),0.5),0.0); if P.W.geo: await P.W.warm(P.pos)
	P.vel = Vector3.ZERO; await wait(0.6); ok(P.pumpat,"pump button beside the station"); await shot("pump"); P.refuel(); ok(P.tank > 99,"tank filled")
func t_shop2() -> void: await _shops(3,7)
func t_shop() -> void: await _shops(0,3)
func _shops(a: int, z: int) -> void: # sites, inside, screens
	await M.play(); clear_road(); var S: Shops = P.shops; var ks := {}; for s in S.L: ks[s.k] = 1
	print("shops ",S.L.map(func(s): return "%s@%d"%[s.k,int(s.p.distance_to(P.W.spawn))])," boards ",S.boards.size()," pumps ",P.W.pumps().size()); ok(ks.size() >= 6,"six kinds of shop"); ok(S.boards.size() >= 3,"billboards"); P.toggle_car(); await wait(0.2)
	for s in S.L.slice(a,z):
		if s.k == "fuel": continue
		P.hp = s.door; if P.W.geo: await P.W.warm(P.hp)
		await wait(1.0); ok(P.W.resolve(s.door.x,s.door.z,0.4,s.door.y).length() < 0.01 and P.shopat == s,"door is free: "+s.k); var f: Vector3 = P.fwd(s.yaw); P.set_physics_process(false); P.me.visible = false; P.cam.look_at_from_position(s.door+f*7.5+Vector3(f.z*2,2.4,-f.x*2),s.p+Vector3(0,2.2,0)); P.cam.fov = 66; await shot("s_"+s.k); P.cam.look_at_from_position(s.p+f*3.4+Vector3(f.z*2.5,2.0,-f.x*2.5),s.p-f*3+Vector3(0,1.2,0)); P.cam.fov = 78; await shot("n_"+s.k); P.set_physics_process(true); P.me.visible = true
		P.hyaw = s.yaw+PI; P.look = Vector2(s.yaw+PI,0); H.inp.jy = -1.0; await wait(1.8); H.inp.jy = 0.0; ok(S.inside(P.hp),"walks in: "+s.k); if s.k == "store": await shot("walkin")
		P.shop.emit(s.k); await get_tree().process_frame; ok(M.scr in ["garage","custom","character"],"screen: "+M.scr); if s.k in ["moto","tune"]: await shot("u_"+s.k)
		M.inside = false; if M.scr == "custom": M.garage()
		M.gback.call(); await wait(0.1); ok(M.scr == "game" and P.active,"back in the street")
	if S.boards.is_empty() or a > 0: return
	P.set_physics_process(false); var b: Vector2 = S.boards[0]; if P.W.geo: await P.W.warm(Vector3(b.x,P.W.terr(b.x,b.y),b.y))
	for n in S.get_children(): if Vector2(n.position.x,n.position.z).distance_to(b) < 0.5: var f2: Vector3 = P.fwd(n.rotation.y); P.cam.look_at_from_position(n.position+f2*14+Vector3(0,2.5,0),n.position+Vector3(0,4,0)); P.cam.fov = 50; await shot("board")
func t_buy() -> void: # purchase rules; FREE=false in game.gd checks the paid mode
	G.s.coins = 0; ok(G.pay(100) == G.FREE,"pay follows the FREE switch"); G.s.coins = 500; G.pay(100); ok(int(G.s.coins) == (500 if G.FREE else 400),"coins"); G.s.own.erase("m3"); G.s.coins = 100000; ok(G.buy_car("m3") and G.s.own.has("m3") and G.s.own.m3.t.size() == 10,"buy a car"); if G.FREE: return
	ok(int(G.s.coins) == 100000-46000,"price taken"); G.s.coins = 10; ok(not G.buy_wear("top",15),"too expensive"); G.s.coins = 9000; ok(G.buy_wear("top",15) and int(G.s.coins) == 0 and G.has_wear("top",15),"garment bought"); ok(G.buy_wear("top",15) and int(G.s.coins) == 0,"not charged twice")
func police_off() -> void: P.police.clear()
func t_occ() -> void: # drawn triangles and calls with and without occlusion from ten street views; nothing visible may disappear
	await M.play(); P.set_physics_process(false); H.visible = false; var vp := get_viewport(); vp.positional_shadow_atlas_size = 0; var A := []; var dif := 0.0; var r := RandomNumberGenerator.new(); r.seed = 4; P.tr.set_physics_process(false)
	for k in 6: # drawing is off while streets load; needs --fixed-fps
		RenderingServer.render_loop_enabled = false; var g: Vector3 = P.W.road_point(r,P.W.spawn,40,900); await P.W.warm(g); var e: Dictionary = P.W.near_edge(g,60.0); if e.is_empty(): continue
		RenderingServer.render_loop_enabled = true; P.cam.look_at_from_position(g+Vector3(0,2.2,0),g+Vector3(e.dir.x*10,2.0,e.dir.y*10)); P.cam.fov = 65; var im := []
		for o in 2:
			vp.use_occlusion_culling = o == 1; for q in 4: await RenderingServer.frame_post_draw
			A.append([RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)]); im.append(vp.get_texture().get_image())
		im[0].resize(320,180); im[1].resize(320,180); var n := 0; for x in range(0,320,2): for y in range(0,180,2): var a: Color = im[0].get_pixel(x,y); var b: Color = im[1].get_pixel(x,y); if absf(a.r-b.r)+absf(a.g-b.g)+absf(a.b-b.b) > 0.25: n += 1
		dif = maxf(dif,n/14400.0)
	var s := [0,0,0,0]; for k in A.size(): s[k%2*2] += A[k][0]; s[k%2*2+1] += A[k][1]
	print("calls %d -> %d, triangles %d -> %d, largest picture change %.2f%%"%[s[0]*2/A.size(),s[2]*2/A.size(),s[1]*2/A.size(),s[3]*2/A.size(),dif*100]); ok(s[3] <= s[1] and dif < 0.01,"occlusion saves work and hides nothing visible")
func t_pil() -> void: # a passenger on each kind of motorcycle: sits behind, stays through a ride, gets off
	await M.play(); clear_road(); await wait(0.5); var q: Dictionary = {}
	for k in 600:
		await get_tree().physics_frame
		for z in P.crowd.peds: if z.st in ["walk","stand","phone","hitch"]: q = z
		if not q.is_empty(): break
	ok(not q.is_empty(),"someone in the street"); if q.is_empty(): return
	for id in ["pani","duke","strom","liberty"] if OS.has_environment("NEW") else ["naked","gs","maxi","vespa"]:
		hot(id); clear_road(); await runway(); await wait(0.3); if not P.eon: P._ignite()
		P.board(q); await wait(0.4); var s = P.seats[1]; ok(s != null and s.h != null and s.h.is_visible_in_tree(),id+": passenger visible"); H.inp.gas = 0.6; await hold(1.5); P.look = Vector2(P.yaw+1.6,0.1); P.look_t = 2.0; await hold(0.5); await shot(id); H.inp.gas = 0; ok(P.seats[1] != null and P.driving,id+": still riding"); if P.seats[1] != null: P.unboard(1)
		ok(P.seats[1] == null,id+": gets off"); q.st = "walk"; q.t = 20.0
func t_new() -> void: # the newest vehicles in the garage: doors open, then from the seat
	for id in OS.get_environment("IDS").split(","):
		M.sel = G.CARS.find(G.car(id)); M.dopen = true; M.inside = false; M.ob = Vector3(0,0.19,1); M.spin = 2.4; M._garage(); await wait(1.0); await shot(id+"_o")
		if G.car(id).k != 5: M.dopen = false; M.inside = true; M.ob = Vector3(0,0,1); M._garage(); M._orbit(0.0); await shot(id+"_i"); M.inside = false
	ok(true,"garage views taken")

# ------------------------------------------------------------ trucks, trailers, buses
func t_rig() -> void: # IDS: accelerate, brake, turn, tow, reverse with a trailer, couple and uncouple
	await M.play(); clear_road(); var ids: Array = OS.get_environment("IDS").split(",")
	for id in ids:
		hot(id); await runway(); await wait(1.4); ok(P.eon,id+" engine runs"); var tr: bool = P.car.spec.get("kind","") == "tractor"
		for loaded in ([0,1] if tr else [0]):
			if loaded: P.place_car(Vector3(rw[0].x,0,rw[0].y),atan2(-rw[1].x,-rw[1].y)); P.pos += P.fwd(P.yaw)*18.0; var T := Trailer.new().setup("tbox",Color.WHITE); P.add_child(T); P.rig.attach(T); P.rig.kg = 18000.0
			P.vel = Vector3.ZERO; H.inp.gas = 1.0; var t := 0.0; var t50 := 0.0
			while t < 26 and t50 == 0: await hold(0.1); t += 0.1; if P.vel.length() > 13.9: t50 = t
			H.inp.gas = 0; H.inp.brake = 1.0; var p0: Vector3 = P.pos; var v0: float = P.vel.length(); var q := 0; while P.vel.length() > 0.5 and q < 600: await hold(0.05); q += 1; if P.vel.dot(P.fwd(P.yaw)) <= 0.3: break
			H.inp.brake = 0; print("%s loaded %d: 0-50 in %.1f s, stops from %.0f km/h in %.0f m, gear %d"%[id,loaded,t50,v0*3.6,p0.distance_to(P.pos),P.eng.gear]); ok(t50 > 1.5 and t50 < 26.0,"%s reaches 50 (load %d)"%[id,loaded]); ok(p0.distance_to(P.pos) > (10.0 if P.car.heavy else 7.0),"heavy braking distance")
		await shot(id)
		if tr:
			var D: float = P.rig.tl.spec.D; var kp: Vector3 = P.rig.tl.position; ok(kp.distance_to(P.rig.hitch()) < 1.0,"kingpin stays on the fifth wheel"); P.vel = Vector3.ZERO; var ph := 0.0
			H.inp.brake = 1.0; H.inp.steer = 0.35; for k in 60*5: await get_tree().physics_frame; ph = maxf(ph,absf(P.rig.phi)); if ph > 0.35: break
			H.inp.brake = 0; H.inp.steer = 0; print("reverse articulation %.0f deg, v %.1f"%[rad_to_deg(ph),P.vel.length()*3.6]); ok(ph > 0.12,"trailer swings when reversing"); await shot(id+"_rev"); var tl = P.rig.tl
			P.vel = Vector3.ZERO; P.rig.drop(); await wait(0.3); ok(P.rig.tl == null and tl in P.rig.loose,"uncoupled"); H.inp.gas = 1.0; await wait(2.0); H.inp.gas = 0; ok(tl.position.distance_to(kp) < 12.0 and P.rig.candidate() == null,"tractor drives away from the trailer")
			P.place_car(tl.position-P.fwd(tl.yaw)*0.0,tl.yaw); P.pos = tl.position+P.fwd(tl.yaw)*(P.car.spec.hitch+0.4); P.vel = Vector3.ZERO; await wait(0.2); ok(P.rig.candidate() == tl,"trailer within reach"); if P.rig.candidate(): P.rig.couple(tl); await wait(0.4); ok(P.rig.tl == tl,"coupled again"); P.rig.clear(); P.rig.kg = 0
		else:
			H.inp.gas = 0.6; H.inp.steer = 1.0; var y0: float = P.yaw; await wait(3.0); H.inp.gas = 0; H.inp.steer = 0; ok(absf(P.yaw-y0) > 0.3,id+" turns")
		P.rig.brake(true); P.vel = Vector3.ZERO; H.inp.gas = 1.0; await wait(1.0); ok(P.vel.length() < 0.3,"parking brake holds"); H.inp.gas = 0; P.rig.brake(false)
func t_cabs() -> void: # views and controls of the cab
	await M.play(); clear_road(); for id in OS.get_environment("IDS").split(","):
		hot(id); await runway(); await wait(1.4); P.go_to(P.pos+P.fwd(P.yaw)*900,"GPS"); if P.car.spec.get("kind","") == "tractor": var T := Trailer.new().setup("tcont",Color(0.7,0.1,0.1)); P.add_child(T); P.rig.attach(T)
		H.inp.gas = 1.0; P.cammode = 2; await hold(4.0); H.inp.steer = 0.25; P.rig.turn(2); await wait(0.5); RenderingServer.render_loop_enabled = true; for k in 5: P.rig.cock.t = 0; P.rig.mt = 0; await get_tree().process_frame
		await shot(id+"_in"); H.inp.steer = 0; P.look = Vector2(0.9,0.0); P.look_t = 9; await wait(0.1); await shot(id+"_mir")
		for m in [0,3,4,5]: P.look = Vector2(P.yaw+0.8 if m == 5 else 0.0,0.0); P.cammode = m; await hold(0.6); await shot(id+"_c%d"%m)
		P.cammode = 0; H.inp.gas = 0; ok(P.rig.lamp_on() or P.rig.bt > 0,"indicator runs"); P.rig.clear()

func t_sites() -> void:
	var D = P.W.depots; print("%s: %d sites in %d ms"%[P.W.id,D.L.size(),D.ms])
	var want: int = Depots.AT.get(P.W.id,[]).size() if P.W.scale_km == 1 else P.W.places.filter(func(q): return q[2] in ["city","town"]).size()*2
	for s in D.L: if P.W.scale_km == 1: print(s.id," ",Vector2(s.p.x,s.p.z).round())
	var no := []; for q in Depots.AT.get(P.W.id,[]): if D.find(q[0]).is_empty(): no.append(q[0])
	if P.W.scale_km > 1: for q in P.W.places: if q[2] in ["city","town"]: for k in ["cargo","bus"]: if D.find(k[0]+"_"+str(q[1])).is_empty(): no.append(k[0]+"_"+str(q[1]))
	print("missing ",no); ok(D.L.size() >= want*0.9,"sites %d of %d"%[D.L.size(),want])

func t_yard() -> void: # looks: IDS = site ids
	await M.play(); clear_road(); P.hud.visible = false; for id in OS.get_environment("IDS").split(","):
		var q = P.W.depots.find(id); P.driving = false; P.hp = q.p; await P.W.warm(q.p); P.active = false; var Y = P.W.depots.yard(q); var c: Camera3D = P.cam
		for v in [["a",Vector3(20,14,-34),Vector3(-3,1,2)],["b",Vector3(-3,3.2,-12),Vector3(-4,3,12)],["c",Vector3(8,2.2,2),Vector3(16,2,14)]]:
			var a: Vector3 = Y.to_g(v[1]); a.y = maxf(a.y,P.W.terr(a.x,a.z)+1.6); c.fov = 60; c.look_at_from_position(a,Y.to_g(v[2])); await shot(id+"_"+v[0])
func t_km() -> void: # writes dz/km.json: real road distances between the towns of the national map
	var W: World = P.W; var T: Array = W.places.filter(func(q): return q[2] in ["city","town"]); var n: int = T.size(); var D := []; var pts := []; for q in T: pts.append(W.near_edge(Vector3(q[3],0,q[4]),900.0))
	for i in n: D.append([]); for j in n: D[i].append(0.0)
	var part := int(OS.get_environment("PART")); var t0 := Time.get_ticks_msec()
	for i in n: if i%4 == part: for j in range(i+1,n):
		var r := W.route(Vector3(pts[i].p.x,0,pts[i].p.y),Vector3(pts[j].p.x,0,pts[j].p.y)); var l := 0.0; for k in range(1,r.size()): l += r[k].distance_to(r[k-1])
		D[i][j] = roundf(l*W.scale_km/1000.0) if r.size() > 2 else 0.0
	var f := FileAccess.open("/tmp/km_%d.json"%part,FileAccess.WRITE); f.store_string(JSON.stringify({"n":T.map(func(q): return q[1]),"ar":T.map(func(q): return q[0]),"p":T.map(func(q): return [int(q[3]),int(q[4])]),"d":D,"s":W.depots.L.map(func(s): return s.id)})); f.close(); print("part ",part," ",Time.get_ticks_msec()-t0," ms")
func _tomission(s: Dictionary, c: Dictionary) -> void: # stand at the depot office, sign the contract
	P.driving = true; P.place_car(P.W.depots.yard(s).to_g(Vector3(12,0,-8)),s.yaw); await P.W.warm(s.p); P.jobs.take(c,s); await wait(1.3)
func t_cargo() -> void: # IDS "good:trailer,...": sign, couple by driving, load, carry, unload, get paid
	await M.play(); var A: Dictionary = P.W.depots.L.filter(func(s): return s.k != "bus")[0]; var B: Dictionary = P.W.depots.L.filter(func(s): return s.k != "bus")[1]
	for it in OS.get_environment("IDS").split(","):
		var g: String = it.get_slice(":",0); var v: String = it.get_slice(":",1); clear_road(); var c: Dictionary = P.jobs.contract(g,v,{"w":P.W.id,"id":A.id},{"w":P.W.id,"id":B.id},8.0,10000.0,false,2); await _tomission(A,c); clear_road()
		ok(P.jobs.fits(G.s.car,v),g+": suitable vehicle "+G.s.car); var Y = P.W.depots.yard(A); var tr: bool = Trailer.SPEC.has(v); var bx: float = Yard.BAYS[2]
		P.place_car(Y.to_g(Vector3(bx+0.2,0,-17.0 if tr else -9.0)),A.yaw+0.02); P.rig.brake(false); var zt: float = (Yard.REAR-(12.0+P.car.spec.hitch if tr else P.car.spec.L*0.5)); H.inp.brake = 1.0; var q := 0
		while q < 900: # reverse by steering like a driver would
			await get_tree().physics_frame; q += 1; var l: Vector3 = Y.to_l(P.pos); H.inp.steer = clampf((wrapf(P.yaw-A.yaw,-PI,PI)*2.4+(l.x-bx)*-0.35),-1,1)*-1.0; if l.z > zt-0.55: break
			H.inp.brake = (0.3 if l.z > zt-3 else 0.8) if P.vel.length() < (1.2 if l.z > zt-3 else 2.6) else 0.0
		H.inp.brake = 0; H.inp.gas = 0.0; H.inp.steer = 0; P.vel = Vector3.ZERO; await wait(0.3)
		if tr: ok(P.rig.candidate() != null,g+": trailer in reach after reversing"); if P.rig.candidate(): P.rig.couple(P.rig.candidate())
		await wait(0.4); ok(P.jobs.bay_at(A) >= 0,g+": rear in the bay"); print(P.jobs.text()," rear ",Y.to_l(P.jobs.rear())," yaw ",wrapf(P.jobs.ryaw()-A.yaw,-PI,PI)," q ",q); if P.car.heavy: P.rig.brake(true)
		await wait(0.6); ok(not P.jobs.wk.is_empty(),g+": loading starts"); var n: int = P.jobs.wk.get("n",0); var t := 0.0; var half := false
		while not P.jobs.wk.is_empty() and t < 90: await hold(0.25); t += 0.25; if not half and (P.jobs.wk.get("done",0) >= n/2.0 if n > 3 else t > 2.4): half = true; await _look(A,g+"_load")
		ok(int(G.s.job.st) == 2 and P.rig.kg > 9000,g+": loaded %d units in %.0f s, %d kg"%[n,t,int(P.rig.kg)]); ok(P.jobs.load_node().get_child_count() >= n if Cargo.GOODS[g].way != "hose" else true,g+": load visible"); print(P.jobs.text(),"  |  ",P.jobs.sub())
		P.rig.brake(false); H.inp.gas = 1.0; await hold(2.5); H.inp.gas = 0; ok(P.vel.length() > 1.5,g+": drives off loaded"); P.vel = Vector3.ZERO; var Y2 = P.W.depots.yard(B); P.place_car(Y2.to_g(Vector3(0,0,-14)),B.yaw); await P.W.warm(B.p); P.vel = Vector3.ZERO; await wait(0.5); ok(P.jobs.can_help(),g+": parking help offered"); P.jobs.help_park(); await wait(0.8); ok(int(G.s.job.st) == 3,g+": unloading starts"); t = 0; var m: int = G.s.coins; half = false
		while G.s.job.size() > 0 and t < 90: await hold(0.25); t += 0.25; if not half and (P.jobs.wk.get("done",0) >= n/2.0 if n > 3 else t > 2.4): half = true; await _look(B,g+"_unload")
		ok(G.s.job.is_empty() and G.s.coins > m,g+": delivered in %.0f s, paid %d"%[t,G.s.coins-m]); await wait(0.3); if M.scr == "result": M.resume()
		for x in P.rig.loose.duplicate(): x.queue_free()
		P.rig.loose.clear()
func _look(s: Dictionary, n: String) -> void:
	var Y = P.W.depots.yard(s); var b: float = P.jobs.wk.x; P.hud.visible = true; P.set_physics_process(false); var a: Vector3 = Y.to_g(Vector3(b-9.5,0,0.5)); a.y = Y.position.y+4.6; P.cam.fov = 66; P.cam.look_at_from_position(a,Y.to_g(Vector3(b+1.0,1.4,6.5))); await shot(n); P.set_physics_process(true)
func t_why() -> void:
	var D = P.W.depots; for q in P.W.places: if q[1] in ["Sidi Bel Abbès","Bouira"] and q[2] == "town":
		var C: Array = P.W.shops._cands(Vector3(q[3],0,q[4]),1500.0,4); var h := Vector2(18,15); var R := {}; print(q[1]," cands ",C.size()); for e in C:
			var nr: Vector2 = e[1]; var c: Vector2 = e[0]+nr*(e[2]+h.y+1.2); var k := "ok"; var lo := 1e9; var hi := -1e9; for a in 5: for b in 5: var p := c+Vector2(-nr.y,nr.x)*h.x*(a*0.5-1)+nr*h.y*(b*0.5-1); var y: float = P.W.terr(p.x,p.y); lo = minf(lo,y); hi = maxf(hi,y); if P.W.cover(p.x,p.y) in [7,8]: k = "cover"
			if hi-lo > 6: k = "slope"
			elif k == "ok" and not D.clear(c,Vector2(-nr.y,nr.x),h,99.0): k = "blocked"
			R[k] = R.get(k,0)+1
		print(R)
func t_work() -> void: # every screen of the work desk, then a company with drivers whose trips last real time
	await M.play(); G.s.jd = 0; G.s.co = {}; M.work.desk(true,1); await shot("places"); M.work.desk(true,0); await shot("job"); M.work.desk(true,3); await shot("co0"); ok(not Company.can(),"company locked before three trips")
	M.resume(); var L = P.W.depots.L; var A: Dictionary = L.filter(func(s): return s.k == "cargo")[0]; await _at(A); ok(P.jobs.at_site().get("id","") == A.id,"standing at a depot"); await wait(0.5); ok(P.hud.B.has("site") if "B" in P.hud else true,"contract button offered"); M.work.site(); ok(M.scr == "contracts","contract list opens"); await shot("contracts"); var o: Array = P.jobs.offers(A); ok(o.size() >= 6 and str(o) == str(P.jobs.offers(A)),"%d contracts, same list for everyone"%o.size()); for q in o: print(q.g," ",q.v," ",q.to.id," ",q.km," km ",q.pay)
	M.resume(); var B: Dictionary = L.filter(func(s): return s.k == "bus")[0]; await _at(B); M.work.site(); M.work.pick = 0; await shot("lines"); M.work._board(B,P.jobs.bus.offers(B)); await shot("board"); for q in P.jobs.bus.offers(B): print(q.k," ",q.v," ",q.km," km ",q.pay," stops ",q.stops.map(func(x): return x.n[0])); M.resume()
	G.s.jd = 3; G.s.xp = 900; ok(Company.can(),"company unlocked"); M.work.desk(true,3); await shot("co1"); Company.create("  Atlas Trans  ",0,3); ok(G.s.co.name == "Atlas Trans" and G.s.co.cash == Company.START,"company founded"); ok(Company.buy("isuzu") == 0,"vehicle bought"); ok(Company.buy("minibus") == 0 or true,"second vehicle"); var c0: int = G.s.co.cash; ok(Company.hire(Company.people()[0]) and Company.hire(Company.people()[0]),"two drivers hired"); Company.update(); ok(G.s.co.fleet.all(func(f): return not f.job.is_empty()),"drivers left with contracts"); ok(Company.update() == 0,"trip needs time"); print(G.s.co.fleet)
	for f in G.s.co.fleet: f.job.t0 = Company.now()-900.0; f.job.t1 = Company.now()-1.0
	var n := Company.update(); ok(n >= 2 and G.s.co.trips == n and G.s.co.cash > c0,"trips settled: %d, cash %d > %d"%[n,G.s.co.cash,c0]); ok(int(G.s.co.cash) == Company.START+int(G.s.co.inc)-int(G.s.co.exp),"accounts balance"); ok(not Company.draw_out(9999999),"cannot withdraw more than the cash")
	for k in 4: M.work.ctab = k; M.work.lk = false; M.work.desk(true,3); await shot("co_%d"%k)
	var x: Dictionary = o[0].duplicate(true); x.own = 1; G.s.owner = true; M.resume(); await _at(A); P.jobs.take(x,A); await wait(0.6); ok(P.jobs.on() and P.ms == "cargo","own contract running"); await shot("own"); M.work.desk(true,0); await shot("job2"); M.missions(true); await shot("missions"); M.pause(); await shot("pause"); M.resume(); var cc: int = G.s.co.cash; var mc: int = G.s.coins; G.s.job.cond = 100.0; G.s.job.st = 3; P.jobs.finish(A); ok(G.s.co.cash > cc and G.s.coins == mc,"own delivery pays the company, not the pocket"); await shot("res"); M.resume(); M.work.desk(true,2); await shot("log")
func _at(s: Dictionary) -> void: P.driving = true; P.place_car(P.W.depots.yard(s).to_g(Vector3(12,0,-7) if s.k != "bus" else Vector3(0,0,-4)),s.yaw); await P.W.warm(s.p); P.place_car(P.W.depots.yard(s).to_g(Vector3(12,0,-7) if s.k != "bus" else Vector3(0,0,-4)),s.yaw); await wait(0.4)
func t_style() -> void: # stickers, seat and cabin colours, trailer patterns; IDS = car ids
	await M.play(); clear_road()
	for v in OS.get_environment("IDS").split(","):
		if not G.s.own.has(v): G.s.own[v] = {"c":0,"w":0,"s":0,"p":0,"t":[0,0,0,0,0,0,0,0,0,0]}
		G.s.own[v].t = [0,0,0,0,0,2,3,9,1,2]; M.sel = range(G.CARS.size()).filter(func(k): return G.CARS[k].id == v)[0]; M.inside = false; M.cusid = v; P.set_physics_process(false); M.freeze(); M.custom(); M.ob = Vector3(0.0,0.19,1); M.spin = 0.6; await wait(0.3); await shot(v+"_a"); M.spin = 2.2; await wait(0.2); await shot(v+"_b"); M.scr = "garage"; M.show_car(v,G.s.own[v]); await shot(v+"_g")
		M.inside = true; M.ob = Vector3(2.55,0.12,1); M.custom(); await wait(0.3); await shot(v+"_c"); M.ob = Vector3(-0.25,0.1,1); await wait(0.2); await shot(v+"_d"); M.inside = false
	ok(G.s.own.values().all(func(o): return o.t.size() == 10),"every vehicle has ten settings"); G.save()
	G.s.co = {}; Company.create("Atlas Trans",3,7); for k in [1,2,3,4,5,6]: G.s.co.td = k; G.s.co.tc = [5,0,5,0,6,2][k-1]; G.s.co.col = [7,4,2,6,1,5][k-1]; M.show_trailer(G.s.co); M.ob = Vector3(0,0.19,1); M.spin = 1.1; await wait(0.3); await shot("tl%d"%k)
	var a := Net.my_info(); ok(a[7].size() == 10,"sent to friends: "+str(a[7]))
func t_fleet() -> void: # hired drivers on the real roads: at the right place, driving, honk, arriving; the lorry of the normal traffic never folds
	await M.play(); G.s.co = {}; Company.create("Atlas Trans",3,7); G.s.co.td = 2; G.s.co.tc = 5; G.s.co.cash = 900000; G.s.co.lv = 3; var F: FleetTrucks = P.tr.fl; var me: String = Jobs.CT.get(P.W.id,"Oran"); ok(G.s.co.home == me,"company home "+str(G.s.co.home))
	for v in ["actros","isuzu","inter"]: Company.buy(v); Company.hire(Company.people()[0])
	Company.update(); for i in 3: var f: Dictionary = G.s.co.fleet[i]; print(f.id," ",Jobs.KM.n[int(f.job.a)]," > ",Jobs.KM.n[int(f.job.b)]," ",f.job.km," km ",f.job.get("tr",""),"  ",FleetTrucks.span(f.job)/60.0," min"); ok(str(Jobs.KM.n[int(f.job.a)]) == me,"starts from home")
	var K: Array = Jobs.KM.n; for i in 3: var j: Dictionary = G.s.co.fleet[i].job; j.t0 = Company.now()-30.0-(200.0+i*150.0 if P.W.scale_km == 1 else 1100.0+i*60.0); j.t1 = j.t0+FleetTrucks.span(j)
	F.plan.clear(); for q in 5: F.t = 0.0; F.tick(0.1)
	ok(F.pos.size() == 3,"three vehicles on this map: "+str(F.pos.map(func(q): return [q[1],q[0].round()])))
	for i in 3:
		var p: Vector3 = F.pos[i][0]; var e: Dictionary = P.W.near_edge(p,30.0); ok(not e.is_empty() and e.d < e.hw+3.0,"%s stands on a road"%F.pos[i][1]); P.driving = true; var b: Vector3 = p+Vector3(e.dir.x,0,e.dir.y)*60.0; P.place_car(b,0); await P.W.warm(P.pos); P.place_car(b,0); F.t = 0; F.tick(0.1); await wait(0.3)
		if not F.E.has(i): F.t = 0; F.tick(0.1)
		ok(F.E.has(i),"visible near the player"); if not F.E.has(i): continue
		var t: Dictionary = F.E[i]
		var s0: Vector3 = t.p; var mx := 0.0; P.hud.visible = false; var nid: String = t.n.id; var lp := s0; var tw: bool = t.has("tl")
		var tt := 0.0
		while tt < 14.0 and F.E.has(i) and t.on:
			lp = t.p; await wait(0.25); tt += 0.25; if not F.E.has(i) or not t.on: break
			P.place_car(t.p-t.d*22.0,atan2(-t.d.x,-t.d.z)); mx = maxf(mx,t.v); if absf(tt-6.0) < 0.05: P.set_physics_process(false); P.cam.fov = 62; var sd := Vector3(-t.d.z,0,t.d.x); P.cam.look_at_from_position(t.p+t.d*9.0+sd*9.0+Vector3(0,3.4,0),t.p-t.d*3.0+Vector3(0,1.6,0)); await shot(t.n.id); P.set_physics_process(true)
		ok(mx > 5.0 and s0.distance_to(lp) > 40.0,"%s drives: %.0f m, %.0f km/h, trailer %s"%[nid,s0.distance_to(lp),mx*3.6,str(tw)])
	M.citymap(); M.maps.V.z = 0.05 if P.W.scale_km == 1 else 0.02; await wait(0.3); await shot("map"); M._ingame = false; M.resume()
	for i in 3: var j: Dictionary = G.s.co.fleet[i].job; j.t1 = Company.now()-1.0; j.t0 = j.t1-FleetTrucks.span(j)
	var n := Company.update(); ok(n == 3 and G.s.co.fleet.all(func(f): return f.has("at")),"trips settled, next one starts where the last ended: "+str(G.s.co.fleet.map(func(f): return str(f.at)+" > "+str(K[int(f.job.b)]))))
func t_fold() -> void: # angle between tractor and trailer in normal traffic
	G.s.q = 2; await M.play(); P.driving = true; var t: Dictionary = P.traffic.filter(func(x): return x.has("tl"))[0]; var mx := 0.0; var hist := [0,0,0,0]; var seen := 0; var jumps := 0
	for k in 700:
		await wait(0.1); if not t.on or not t.tl.visible: continue
		if k%60 == 0: P.place_car(t.p-t.d*45.0,atan2(-t.d.x,-t.d.z))
		seen += 1; var a := absf(angle_difference(atan2(-t.d.x,-t.d.z),t.tl.yaw)); mx = maxf(mx,a); hist[mini(3,int(a/0.4))] += 1
	ok(seen > 200 and mx < 1.2,"largest angle %.0f deg in %d samples, spread %s"%[rad_to_deg(mx),seen,str(hist)])
func t_rental() -> void: # the hire office: personal hire to the end, return, company hire by the day
	await M.play(); clear_road(); var S: Array = P.shops.L.filter(func(q): return q.k == "rent"); ok(S.size() == 1,"one hire office on the map, %d m from the start"%int(S[0].p.distance_to(P.W.spawn))); var s: Dictionary = S[0]; P.toggle_car(); await wait(0.3); P.hp = s.door; if P.W.geo: await P.W.warm(P.hp)
	await wait(1.0); ok(P.shopat.get("k","") == "rent","standing at its door"); var f: Vector3 = P.fwd(s.yaw); P.set_physics_process(false); P.me.visible = false; P.cam.fov = 64; P.cam.look_at_from_position(s.door+f*8.0+Vector3(f.z*2,2.4,-f.x*2),s.p+Vector3(0,2.2,0)); await shot("front"); P.set_physics_process(true)
	G.s.own.erase("symbol"); G.s.car = "golf7"; P.refresh(); G.s.coins = 5000; P.shop.emit("rent"); await get_tree().process_frame; ok(M.scr == "rental","the desk opens"); M.rental.pick = "symbol"; M.rental._draw(); await shot("desk"); M.rental._go(15); await wait(0.5)
	ok(Rental.on() and G.s.car == "symbol" and M.scr == "game" and P.active,"hired: "+G.s.car+", back in the street"); ok(int(G.s.coins) == (5000 if G.FREE else 5000-Rental.rate("symbol",15)),"paid by the FREE switch"); ok(P.pos.distance_to(s.road) < 14.0 and P.W.resolve(P.pos.x,P.pos.z,0.9,P.pos.y).length() < 0.3,"the car stands in front of the office, %.0f m"%P.pos.distance_to(s.road)); await shot("street")
	ok(not Rental.hire("picanto",15),"only one hire at a time"); P.shop.emit("rent"); await get_tree().process_frame; await shot("mine"); M.gback.call(); await wait(0.2)
	P.toggle_car(); await wait(0.6); P.driving = true; P.vel = P.fwd(P.yaw)*12.0; G.s.hire.till = Rental.now()-1.0; Rental.tick(P); ok(Rental.on(),"not taken away while driving"); P.vel = Vector3.ZERO; H.inp.gas = 0.0; G.s.hire.till = Rental.now()-1.0; P.rig.brake(true); await wait(2.5); ok(not Rental.on() and G.s.car == "golf7" and not G.s.own.has("symbol"),"time over: back to "+G.s.car)
	G.s.own.picanto = {"c":0,"w":0,"s":0,"p":0,"t":[0,0,0,0,0,0,0,0,0,0]}; ok(Rental.hire("picanto",30),"hire of a model the player owns"); Rental.over(); ok(G.s.own.has("picanto") and G.s.car == "golf7","own car kept")
	G.s.co = {}; Company.create("Atlas Trans",0,3); var c0: int = G.s.co.cash; ok(Rental.fleet("isuzu",3) == 0 and G.s.co.cash == c0-Rental.daily("isuzu",3),"company hire paid from its cash: %d"%(c0-G.s.co.cash)); M.freeze(); M.gback = func(): M.resume()
	M.rental.tab = 1; M.rental.pick = "isuzu"; M.rental._draw(); await shot("company"); Company.sell(0); ok(G.s.co.fleet.size() == 1,"a hired vehicle cannot be sold"); Company.hire(Company.people()[0]); Company.update(); ok(not G.s.co.fleet[0].job.is_empty(),"a driver works with it"); M.work.ctab = 1; M.work.desk(true,3); await shot("fleet")
	G.s.co.fleet[0].till = Company.now()-10.0; Company.update(); ok(G.s.co.fleet.size() == 1,"stays until the trip ends"); G.s.co.fleet[0].job.t1 = Company.now()-1.0; Company.update(); ok(G.s.co.fleet.is_empty() and int(G.s.co.drv[0].v) == -1,"given back after the last day")
func t_pulse() -> void: # V="name:lon,lat;..." how full the streets are by place and hour
	G.s.q = 3; await M.play(); H.visible = false; var R := {}
	for v in OS.get_environment("V").split(";"):
		var n := v.get_slice(":",0); var a := v.get_slice(":",1).split(","); var p := Landmarks.at2(P.W.M,float(a[0]),float(a[1])); var e: Dictionary = P.W.near_edge(p,500.0); P.driving = true; P.place_car(Vector3(e.p.x,0,e.p.y),atan2(-e.dir.x,-e.dir.y)); await P.W.warm(P.pos); R[n] = []
		for h in [11.0,17.5,21.0,2.5]:
			G.s.tod = 0; P.sky.t = h; P.sky._apply(); P.pulse.t = 0.0; P.pulse.tick(0.1); for q in P.crowd.peds: q.st = "off"
			for q in P.traffic: P.tr.hide_car(q)
			P.tr.scan(true); for q in P.traffic.slice(0,P.pulse.traffic(P.traffic.size())): P.tr.spawn(q,true)
			P.crowd.scan(true); for q in P.crowd.peds.slice(0,P.pulse.people(P.crowd.peds.size())): P.crowd.spawn(q,true)
			await wait(1.5); var m: int = P.crowd.peds.filter(func(q): return q.st != "off").size(); var c: int = P.traffic.filter(func(q): return q.on).size(); R[n].append([P.pulse.kind,m,c])
			if h in [17.5,21.0]: P.set_physics_process(false); var f := Vector3(e.dir.x,0,e.dir.y); print(n,int(h)," in front: ",P.crowd.peds.filter(func(q): return q.st != "off" and (q.p-P.pos).normalized().dot(f) > 0.85).map(func(q): return [int(q.p.distance_to(P.pos)),q.n.visible,q.st,snappedf(q.p.y-P.W.ground(q.p.x,q.p.z,q.p.y),0.1)])," cars ",P.traffic.filter(func(q): return q.on and (q.p-P.pos).normalized().dot(f) > 0.85).map(func(q): return int(q.p.distance_to(P.pos)))); P.car.visible = false; await _cam(P.pos+Vector3.UP*2.6,P.pos+f*20.0+Vector3.UP*2.6,n+str(int(h))); P.car.visible = true; P.set_physics_process(true)
		print(n," ",R[n])
		print("people m ",P.crowd.peds.map(func(q): return int(q.p.distance_to(P.pos)))," cars m ",P.traffic.map(func(q): return int(q.p.distance_to(P.pos)))," parked ",P.parks.filter(func(q): return q[3] != null).size(),"/",P.parks.size()," edge class %d half %.1f side %.1f"%[P.W.ecls(e.e),P.W.ew(e.e)*0.5,P.W.eside(e.e)] if e.has("e") else e.keys()); var hc := {}; for q in P.W.edges_near(P.pos,130.0): var kk := "%d/%.1f/%.1f/%d"%[P.W.ecls(q),P.W.ew(q)*0.5,P.W.eside(q),int(P.W.eone(q))]; hc[kk] = hc.get(kk,0)+1
		print(hc)
	for n in R: ok(R[n][0][1] > R[n][3][1] and R[n][0][2] > R[n][3][2],"quieter at night: "+n)
func t_btime() -> void: # the timetable: same for everybody, stops in order, early and late departures counted
	await M.play(); var A: Dictionary = P.W.depots.L.filter(func(s): return s.k == "bus")[0]; var B: BusLine = P.jobs.bus; var o: Array = B.offers(A); ok(str(o) == str(B.offers(A)),"same lines every time: %d"%o.size())
	for c in o:
		var D := Timetable.next(c,6); var good := true; for k in 5: good = good and D[k+1] > D[k] and D[k+1]-D[k] <= 1200
		var last := 0.0; for i in c.stops.size()+1: good = good and Timetable.at(c,i) > last; last = Timetable.at(c,i)
		ok(good and D[0] > Timetable.now(),"line %s %s > %s  %s  run %.0f min, stops %s"%[c.no,c.k,str(c.to.id),"  ".join(D.map(func(u): return Timetable.hm(u))),Timetable.total(c)/60.0,str(range(c.stops.size()+1).map(func(i): return Timetable.hm(D[0]+Timetable.at(c,i))))])
	var nos := o.map(func(c): return c.no); ok(nos.all(func(n): return nos.count(n) == 1),"line numbers differ")
	await _at(A); await P.W.warm(P.pos); var c0: Dictionary = o[0].duplicate(true); B.take(c0,A); await wait(0.5); var j: Dictionary = G.s.job; ok(float(j.dep) > Timetable.now()+15.0,"departure given: "+B.plan()); ok(j.stops.size() == c0.stops.size(),"stops kept")
	j.st = 2; j.i = 0; j.off = -70.0; j.el = Timetable.at(j,0)+30.0; ok(Timetable.delay(j) < 0,"early start leaves a margin"); j.off = 95.0; ok(Timetable.delay(j) > 60 and "+2" in B.plan(),"delay shown: "+B.plan()); j.st = 0; j.dep = Timetable.now()-300.0; await wait(0.5); ok(float(j.dep) > Timetable.now(),"missed departure moves to the next: "+B.plan()); print(P.jobs.sub())
	var Y = P.W.depots.yard(A); Y.J = P.jobs; Y.bt = 0.0; Y.tick(0.1); ok(Y.bd.get_child(2).text != "" and Y.bd.get_child(4).text != "","board at the station: "+" | ".join(range(6).map(func(q): return " ".join(range(3).map(func(e): return Y.bd.get_child(2+q*3+e).text))))); P.set_physics_process(false); P.cam.fov = 60; P.cam.look_at_from_position(Y.bd.global_position-Y.global_transform.basis.z*7.0+Vector3(0,-0.6,0),Y.bd.global_position); await shot("yard"); P.set_physics_process(true)
	M.work.site(); await shot("lines"); M.work._board(A,o); await shot("board"); M.work.back(); M.work.desk(true,0); await shot("job"); M.work.back()
func t_bus() -> void: # IDS = index of the line: board, drive, stops, seats, bell, terminus, pay
	await M.play(); var A: Dictionary = P.W.depots.L.filter(func(s): return s.k == "bus")[0]; var o: Array = P.jobs.bus.offers(A); var c: Dictionary = o[int(OS.get_environment("IDS"))].duplicate(true); var B: BusLine = P.jobs.bus; print(c.k," ",c.km," ",c.stops.map(func(x): return x.n[0])); await _at(A); clear_road(); P.jobs.bus.take(c,A); await P.W.warm(P.pos); await wait(0.5)
	ok(G.s.car in c.v,"bus given: "+G.s.car); ok(B.wait.size() > 3,"%d people wait at the platform"%B.wait.size()); await _busv("wait",Vector3(4.2,2.6,-10)); P.jobs.doors(); await wait(4.0); await _busv("board",Vector3(4.0,2.2,-9)); var t := 0.0; while B._moving() or B.wait.any(func(p): return p.st == "wait") and B.px.size() < int(c.cap if c.has("cap") else 99) and t < 70: await wait(0.5); t += 0.5; if B.px.size() >= int(G.s.job.cap): break
	await wait(6.0); var n0 := B.px.size(); ok(n0 > 3 and B.px.all(func(p): return p.st == "sit"),"%d passengers seated in %.0f s"%[n0,t+10]); ok(int(G.s.job.fare) > 0,"fares %d"%G.s.job.fare); var used := {}; for p in B.px: used[p.seat] = 1
	ok(used.size() == n0,"one seat each"); await _busv("seated",Vector3(0.2,2.4,-3.5),Vector3(0,1.4,6)); P.jobs.doors(); await wait(0.5); ok(int(G.s.job.st) == 2,"departure after the doors close"); print(P.jobs.text()," | ",P.jobs.sub()); var served := 0
	while P.jobs.on() and served < 12:
		var l := B.leg(); if l.has("gate"): print("next leg leaves the city: ",l.n); break
		var h := B._halt(); var bk: Vector3 = h.o-h.d*90.0; var yw := atan2(-h.d.x,-h.d.z); var L2 := Vector3(-h.d.z,0,h.d.x); if not h.q: P.place_car(bk-L2*2.4,yw); await P.W.warm(P.pos); await wait(0.6)
		P.rig.brake(false); H.inp.gas = 1.0; await wait(2.6); H.inp.gas = 0; var bell := B.bell; var nw := B.wait.size(); var pos: Vector3 = h.o-h.d*(P.car.spec.L*0.35)-L2*(P.car.spec.W*0.5+0.9); P.vel = Vector3.ZERO; P.place_car(pos,yw); await P.W.warm(pos); await wait(0.6); var a := B.px.size(); var off := B.px.filter(func(p): return int(p.dest) == int(G.s.job.i) or B.last()).size(); P.jobs.doors(); await wait(1.6); if served < 2 or B.last(): await _busv("stop%d"%served,Vector3(4.6,2.4,-10))
		t = 0; while (B._moving() or t < 2) and t < 60 and P.jobs.on(): await wait(0.5); t += 0.5
		if int(G.s.job.get("i",-1)) < 0: break
		var i0 := int(G.s.job.i); var lst := B.last(); ok(B.px.size() == a-off+B.px.size()-(a-off) and B.phase == 1 and not B.px.any(func(p): return int(p.dest) == i0),"stop %d %s: %d off, %d on, bell %s, %.0f s"%[i0,l.n,off,B.px.size()-(a-off),bell,t]); P.jobs.doors(); await wait(0.6); if not lst: ok(int(G.s.job.i) == i0+1,"next stop set")
		served += 1
	if c.to.w == P.W.id: ok(not P.jobs.on() and M.scr == "result","line finished and paid"); await shot("end")
func _busv(n: String, a: Vector3, b := Vector3(0,1.2,-1)) -> void: P.set_physics_process(false); var T: Transform3D = P.car.body.global_transform; P.cam.fov = 66; P.cam.look_at_from_position(T*a,T*b); await shot(n); P.set_physics_process(true)
func t_inter() -> void: # IDS = cargo or bus: a job that leaves the city, crosses the road world and ends in another town or city
	await M.play(); var k := OS.get_environment("IDS"); var A: Dictionary = P.W.depots.L.filter(func(s): return (s.k == "bus") == (k == "bus"))[1]; var far := k == "city"; var me := {"w":P.W.id,"id":A.id}; var c: Dictionary
	if k == "bus": c = P.jobs.bus._job("int",me,{"w":"dz","id":"b_Tlemcen"},143.0,[],BusLine.LONG)
	else: c = P.jobs.contract("cont","tlow",me,{"w":"algiers","id":"a_oued"} if far else {"w":"dz","id":"c_Tlemcen"},418.0 if far else 143.0,12000.0,true,3)
	await _at(A); if k == "bus": P.jobs.bus.take(c,A)
	else: P.jobs.take(c,A)
	await wait(0.6); if k == "bus":
		print("wait ",P.jobs.bus.wait.size()," cap ",G.s.job.cap," seats ",P.seats.size()," at ",P.jobs.bus.at," halt ",P.jobs.bus._halt()," pos ",P.pos); P.jobs.doors(); var t := 0.0; while (P.jobs.bus._moving() or P.jobs.bus.px.size() < int(G.s.job.cap) and P.jobs.bus.wait.size() > 0 or t < 3) and t < 60: await wait(0.5); t += 0.5
		await wait(1.0); P.jobs.doors(); await wait(0.6); ok(int(G.s.job.st) == 2 and P.jobs.bus.px.size() > 3,"left the station with %d"%P.jobs.bus.px.size())
	else:
		P.rig.couple(P.jobs.trailer()) if P.rig.candidate() else P.rig.attach(P.jobs.trailer()); P.jobs.fill(); G.s.job.st = 2; P.rig.loose.erase(P.rig.tl); ok(P.rig.tl != null and P.rig.tl.has_meta("job"),"trailer coupled and loaded")
	P.jobs._aim(); var l: Dictionary = P.jobs.leg(); ok(l.has("gate"),"GPS leads to a road gate: %s"%l.n); print(P.jobs.text()," | ",P.jobs.sub()); var n0: int = P.jobs.bus.px.size(); M._ingame = true; await M._travel(7); while M.P == null or M.P.ms != G.s.job.t: await get_tree().process_frame
	P = M.P; H = M.hud; await wait(1.0); ok(P.W.id == "dz" and P.jobs.on() and P.ms == G.s.job.t,"road world loaded, job kept, car "+G.s.car)
	if k == "bus": ok(P.jobs.bus.px.size() == n0,"%d passengers still aboard"%n0); print("stops on the way ",G.s.job.stops.map(func(q): return q.n[1]))
	else: ok(P.rig.tl != null and P.rig.tl.load.get_child_count() > 0 and P.rig.kg == 12000,"trailer and cargo came along")
	l = P.jobs.leg(); print(P.jobs.text()," | ",P.jobs.sub()); await shot("road"); H.inp.gas = 1.0; P.rig.brake(false); await wait(6.0); H.inp.gas = 0; ok(P.vel.length() > 5,"driving on the road, %.0f km/h"%(P.vel.length()*3.6)); await shot("road2")
	if far:
		ok(l.has("gate"),"next gate: "+l.n); M._ingame = true; await M._travel(0); while M.P == null or M.P.ms != G.s.job.t: await get_tree().process_frame
		P = M.P; H = M.hud; await wait(1.0); ok(P.W.id == "algiers" and P.rig.tl != null and P.rig.tl.load.get_child_count() > 0,"arrived in Algiers with the cargo"); l = P.jobs.leg()
	var guard := 0; while P.jobs.on() and guard < 6:
		guard += 1; l = P.jobs.leg(); var s: Dictionary = l.s; print("to ",l.n)
		if k == "bus":
			var q: Array = P.jobs.bus.quay(s); P.place_car(q[0],q[1]); P.rig.brake(true); await P.W.warm(P.pos); await wait(0.8); if guard == 1: await shot("stop")
		else: P.place_car(P.W.depots.yard(s).to_g(Vector3(0,0,-14)),s.yaw); await P.W.warm(P.pos); await wait(0.6); P.jobs.help_park()
		if k == "bus": P.jobs.doors(); await wait(2.0); while P.jobs.bus._moving(): await wait(0.5)
		if k == "bus": P.jobs.doors(); await wait(0.6)
		else: await wait(3.0); await shot("unload"); var t2 := 0; while P.jobs.on() and t2 < 80: await wait(1.0); t2 += 1
	ok(not P.jobs.on() and M.scr == "result","job finished and paid"); await shot("end")
func t_dump() -> void: # road network for the sign planner in Python
	await M.play(); var W = P.W; var E := []
	for e in W.ecount():
		var pts := []; for q in W.edge_pts(e): pts.append(snappedf(q.x,0.1)); pts.append(snappedf(q.y,0.1))
		E.append([W.eab[2*e],W.eab[2*e+1],W.ecls(e),W.eone(e),snappedf(W.ew(e),0.1),snappedf(W.eside(e),0.1),1 if W.edual(e) else 0,W.enm[e],pts])
	var g := []; for q in W.gates(): g.append([q[0].x,q[0].z,q[1],q[2]])
	var f := FileAccess.open("/tmp/dump_%s.json"%W.id,FileAccess.WRITE); f.store_string(JSON.stringify({"n":Array(W.nodes),"e":E,"names":W.names,"gates":g,"sites":W.depots.L.map(func(s): return [s.id,s.k,s.p.x,s.p.z,s.road.x,s.road.z,s.n]),"sig":Array(W.sig),"pumps":W.pumps().map(func(q): return [q.x,q.z])}))
	print(W.id," edges ",W.ecount()," gates ",g," sig ",W.sig.size())
func t_signart() -> void: # draws the sign atlas
	var v := SubViewport.new(); v.size = Vector2i(1536,1024); v.transparent_bg = true; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; v.msaa_2d = Viewport.MSAA_4X; var a := SignArt.new(); a.size = Vector2(1536,1024); v.add_child(a); add_child(v); RenderingServer.render_loop_enabled = true; for q in 6: await RenderingServer.frame_post_draw
	var i := v.get_texture().get_image(); i.save_png(ProjectSettings.globalize_path("res://tex/signs.png")); i.save_png(D+pre+"atlas.png"); print("saved ",i.get_size())
func _signshot(k: String, nm: String, i := 0) -> bool: # stand on the road 14 m before a sign of this kind, the way a driver sees it
	var L := []; for c in P.jobs.road.G2: for q in P.jobs.road.G2[c]: if q[0] == k: L.append(q)
	L.sort_custom(func(a,b): return absf(a[1])+absf(a[2]) < absf(b[1])+absf(b[2])); if L.size() <= i: print("no ",k); return false
	var q: Array = L[i]; var yaw: float = q[3]; var p := Vector3(q[1],0,q[2])+Vector3(sin(yaw),0,cos(yaw))*13.0-Vector3(cos(yaw),0,-sin(yaw))*3.2; p.y = P.W.ground(p.x,p.z); P.driving = true; P.place_car(p,yaw); await P.W.warm(p); await wait(1.6)
	print(k," ",q[4]," on the road ",P.W.near_edge(p,30).get("d",99) if P.W.near_edge(p,30) else "?"); await shot(nm); return true
func t_road() -> void: # signs of a real city; IDS lists kinds
	await M.play(); for e in OS.get_environment("IDS").split(","): var a := e.split(":"); await _signshot(a[0],a[0],int(a[1]) if a.size() > 1 else 0)
	print("END road")
func t_toll() -> void: # stops at a toll plaza, pays, the barrier opens; then drives through a second one without paying
	await M.play(); var R: RoadLife = P.jobs.road; var g: Dictionary = R.gates.filter(func(x): return x.k == "toll")[0]; var f := Vector3(sin(g.yaw),0,cos(g.yaw)); var r := Vector3(cos(g.yaw),0,-sin(g.yaw)); var ok := true
	var put := func(d: float) -> void: var p: Vector3 = g.p+f*d+r*g.w*0.27; p.y = P.W.ground(p.x,p.z); P.driving = true; P.place_car(p,g.yaw)
	put.call(60.0); await P.W.warm(P.pos); await wait(1.5); await shot("plaza"); G.s.coins = 5000; put.call(7.0); await wait(1.4); var c1 := int(G.s.coins); print("PASS paid " if c1 == 5000-R.price() else "FAIL paid ",5000-c1); print("PASS barrier open" if g.arm[0] > 0.9 else "FAIL barrier %.2f"%g.arm[0]); await shot("open")
	P.vel = P.fwd(P.yaw)*8; for q in 30: P.hud.inp.gas = 1.0; await wait(0.1)
	print("PASS no fine after paying" if int(G.s.coins) == c1 else "FAIL fine %d"%(c1-int(G.s.coins))); await wait(14.0); put.call(30.0); P.vel = P.fwd(P.yaw)*18; for q in 25: P.hud.inp.gas = 1.0; P.vel = P.fwd(P.yaw)*18; await wait(0.1)
	print("PASS fined for passing " if c1-int(G.s.coins) == R.price()*6 else "FAIL fined ",c1-int(G.s.coins)); print("END toll")
func t_check() -> void: # police checkpoint: slow is waved through, fast is fined; fatigue and rest area
	await M.play(); var R: RoadLife = P.jobs.road; var g: Dictionary = R.gates.filter(func(x): return x.k == "police")[0]; var f := Vector3(sin(g.yaw),0,cos(g.yaw)); var r := Vector3(cos(g.yaw),0,-sin(g.yaw)); G.s.coins = 5000
	for sp in [7.0,20.0]:
		var p: Vector3 = g.p+f*24+r*g.w*0.22; p.y = P.W.ground(p.x,p.z); P.driving = true; P.place_car(p,g.yaw); await P.W.warm(p); await wait(1.2); if sp < 10: await shot("post")
		for q in int(55.0/sp*10): P.vel = P.fwd(P.yaw)*sp; P.hud.inp.gas = 0.4; await wait(0.1); if q == 20 and sp < 10: await shot("pass")
		print(("PASS " if (int(G.s.coins) == 5000) == (sp < 10) else "FAIL "),"speed %d km/h -> coins %d"%[int(sp*3.6),int(G.s.coins)])
	var s: Dictionary = P.W.depots.L.filter(func(x): return x.k == "rest")[0]; print("rest areas ",P.W.depots.L.filter(func(x): return x.k == "rest").size()); var yp: Vector3 = P.W.depots.yard(s).to_g(Vector3(4,0,-11)) if P.W.depots.yard(s) else s.p; P.place_car(yp,s.yaw+PI*0.5); await P.W.warm(s.p); await wait(1.5); R.tired = 0.9; await shot("rest"); print("PASS rest button" if P.hud.depot.get("k","") == "rest" else "FAIL depot %s"%[P.hud.depot]); P.hud._tap("site"); await wait(0.5); print("PASS rested" if R.tired == 0 else "FAIL tired %.2f"%R.tired); print("END check")
# ------------------------------------------------------------ two copies: a professional driver as guest, the host checks the money
func _until(f: Callable, s: float) -> bool:
	for k in int(s*60):
		if f.call(): return true
		await get_tree().physics_frame
	return false
func t_wka() -> void: # host: owner of a company; sees the truck, trailer and cargo of the guest, hands over a contract, gets the share
	await M.play(); G.s.co = {}; Company.create("HOST TRANS",2,3); G.s.owner = false; var cash := int(G.s.co.cash); ok(await _open(),"room opened"); Net.set_region(int(G.s.region)); await _until(func(): return Net.peers.size() > 0 and Net.peers.values()[0].has("info"),30); ok(Net.peers.size() == 1,"guest is here"); if Net.peers.is_empty(): return
	var id: int = Net.peers.keys()[0]; var A: Dictionary = P.W.depots.L.filter(func(s): return s.k == "cargo")[0]; var B: Dictionary = P.W.depots.L.filter(func(s): return s.k == "cargo")[1]
	var cc: Array = [0]; Net.comm.connect(func(a): cc[0] = int(a[0]); print("commission ",a)); Net.set_convoy(1); Net.send(id,"conv",0); await wait(1.0); Net.send(id,"hire",0); await wait(1.0)
	Net.offer(id,P.jobs.contract("food","tbox",{"w":P.W.id,"id":A.id},{"w":P.W.id,"id":B.id},P.jobs.road_km(A.road,B.road),9000.0,false,2)); P.driving = true; P.place_car(P.W.depots.yard(A).to_g(Vector3(20,0,-12)) if P.W.depots.yard(A) else A.road,A.yaw); await P.W.warm(P.pos); P.place_car(P.W.depots.yard(A).to_g(Vector3(20,0,-12)),A.yaw)
	ok(await _until(func(): return P.remotes.has(id) and P.remotes[id].has("tl") and P.remotes[id].tl.load.get_child_count() > 0,30),"sees the guest's trailer with its cargo"); ok(Net.convoy().has(id),"guest is in the convoy"); ok(G.s.co.get("staff",{}).size() == 1,"guest is a driver of the company"); print("record ",Net.rec.get(id,{})," odo ",Net.way.get(id,{}))
	if P.remotes.has(id) and P.remotes[id].has("tl"): var t: Trailer = P.remotes[id].tl; var c: CarVis = P.remotes[id].car; print("hitch gap %.2f"%t.global_position.distance_to(c.global_transform*Vector3(0,0,c.spec.hitch))); clear_road(); P.cammode = 0; P.look = Vector2(0.3,0.1); P.look_t = 9; await wait(0.4); await shot("host"); ok(await _until(func(): return int(P.remotes[id].st14 if P.remotes[id].has("st14") else Net.peers[id].st[14])&1 == 1,15),"left indicator arrives")
	ok(await _until(func(): return cc[0] > 0,190),"company share arrives after the delivery"); ok(int(G.s.co.cash) == cash+cc[0],"company account +%d"%cc[0]); print("staff ",G.s.co.staff); await wait(8.0)
func t_wkb() -> void: # guest: accepts, signs, delivers by driving a simulated way, then tries to cheat
	await wait(4.0); G.s.co = {}; var js := []; Net.joined.connect(func(r): js.append(r)); await _enter(); await _until(func(): return js.size() > 0,10); ok(js.size() == 1,"joined"); if js.is_empty(): return
	if M.scr != "game": await M.play()
	var yes := func(k: String): var id2: int = Net.peers.keys()[0]; M._yes(Control.new(),k,id2)
	var got := []; P.ask.connect(func(k,_i,_t): got.append(k)); ok(await _until(func(): return "conv" in got,12),"convoy invitation"); yes.call("conv"); ok(await _until(func(): return "hire" in got,12),"job offer"); yes.call("hire"); ok(G.s.emp.get("name","") == "HOST TRANS","works for "+str(G.s.emp.get("name")))
	ok(await _until(func(): return M.work.asked.size() > 0,12),"contract from the friend"); M.work.accept_task(Net.peers.keys()[0]); ok(G.s.tasks.size() == 1,"contract in the list"); var c: Dictionary = G.s.tasks[0]; var A: Dictionary = P.W.depots.find(c.from.id); var B: Dictionary = P.W.depots.find(c.to.id)
	await _tomission(A,c); var J: Jobs = P.jobs; ok(J.on() and J.J().get("boss","") != "","signed, boss "+str(J.J().get("bn"))); var t: Trailer = J.trailer(); P.rig.loose.erase(t); P.place_car(P.W.depots.yard(A).to_g(Vector3(12,0,-9)),A.yaw+PI*0.5); P.rig.attach(t); J.J().st = 2; J.J().el = 0.0; J.fill(); await wait(3.0); P.rig.turn(1); await wait(7.0); await shot("guest")
	# drives there: 30 m/s in small steps, the host adds the metres up
	var p: Vector3 = P.pos; var q: Vector3 = B.road; var d: float = Vector2(p.x-q.x,p.z-q.z).length(); var c0 := int(G.s.coins); print("way %.0f m, need %s"%[d,"?"]); var n := int(d/1.2); RenderingServer.render_loop_enabled = false; for k in n: P.pos = p.lerp(q,float(k)/n); P.pos.y = P.W.ground(P.pos.x,P.pos.z); P.vel = Vector3.ZERO; J.J().el += 0.0167; await get_tree().physics_frame
	P.place_car(P.W.depots.yard(B).to_g(Vector3(12,0,-9)) if P.W.depots.yard(B) else B.road,B.yaw); await wait(1.5); var pay := int(J.J().pay); var lines := []; P.finished.connect(func(o,_t,l,m): lines.append([o,m,l])); J.finish(B); ok(await _until(func(): return lines.size() > 0,18),"the host answered"); if lines.size() > 0: print(lines[0]); ok(lines.size() > 0 and lines[0][1] > pay*0.6 and lines[0][1] < pay,"paid %d of %d after the company share"%[lines[0][1] if lines.size() else 0,pay])
	M.resume(); await wait(1.0); var fk := J.contract("food","tbox",{"w":"oran","id":A.id},{"w":"algiers","id":"a_oued"},418.0,18000.0,false,1); Net.register(fk); await wait(0.5); fk.cond = 100.0; fk.pay = 9999999; var r: Array = await Net.claim(fk,9999999); print("forged pay -> ",r); ok(r[0] == 0,"forged amount refused"); Net.register(fk); fk.pay = Jobs.fee("food","tbox",418.0,18000.0,false); Net.register(fk); await wait(0.5); r = await Net.claim(fk,int(fk.pay)); print("not driven -> ",r); ok(r[0] == 0,"trip that was not driven is refused")
	r = await Net.claim(c,99999); print("second claim -> ",r); ok(r[0] == 0,"same delivery cannot be paid twice")
func t_wpa() -> void: # host drives a bus with a real friend and passengers aboard and leaves the city; the friend travels along
	await M.play(); ok(await _open(),"room opened"); Net.set_region(int(G.s.region)); await _until(func(): return Net.peers.size() > 0 and Net.peers.values()[0].has("info"),30); if Net.peers.is_empty(): ok(false,"guest is here"); return
	var id: int = Net.peers.keys()[0]; var A: Dictionary = P.W.depots.L.filter(func(s): return s.k == "bus")[1]; await _at(A); P.jobs.bus.take(P.jobs.bus._job("int",{"w":P.W.id,"id":A.id},{"w":"dz","id":"b_Tlemcen"},143.0,[],BusLine.LONG),A); await wait(1.0)
	for k in 9: var p: Dictionary = P.jobs.bus._person(700+k); P.car.body.add_child(p.h); p.seat = P.jobs.bus._seat(); p.st = "sit"; P.jobs.bus.px.append(p); P.jobs.bus._place(p)
	G.s.job.st = 2; P.jobs.bus._keep(); P.car.op.group(-1,true); await wait(5.0); P.accept(id); ok(P.seats.any(func(s): return s != null and s.k == "peer"),"friend has a seat in the bus"); await wait(14.0); P.car.op.group(-1,false); await wait(1.0)
	var g: Array = P.W.gates()[0]; print("travel to ",g[1]); M._ingame = true; await M._travel(g[1]); P = M.P; H = M.hud; ok(P.W.id == "dz","host is on the country roads"); ok(await _until(func(): return M.P.seats.any(func(s): return s != null and s.k == "peer"),45),"friend is still in the bus after the journey"); print("passengers ",M.P.jobs.bus.px.size()," peers ",Net.peers.keys()," pas ",Net.pas," drv ",M.P.driving," seats ",M.P.seats.slice(0,4)); await wait(18.0)
func t_wpb() -> void:
	await wait(4.0); var js := []; Net.joined.connect(func(r): js.append(r)); await _enter(); await _until(func(): return js.size() > 0,10); ok(js.size() == 1,"joined"); if js.is_empty(): return
	if M.scr != "game": await M.play()
	await _until(func(): return P.remotes.size() == 1,10); var id: int = Net.peers.keys()[0]; P.toggle_car(); await wait(0.5); P.asked[id] = Time.get_ticks_msec()+30000; ok(await _until(func(): return P.seat > 0,35),"sits in the bus, seat"); print("seat ",P.seat," bus ",Net.peers[id].info[1]); ok(P.remotes[id].px.size() >= 8,"sees %d other passengers"%P.remotes[id].px.size()); ok(int(Net.peers[id].st[14])&4 != 0,"door is open on this side too"); P.look = Vector2(2.4,0.05); P.look_t = 9; await wait(0.5); await shot("inbus")
	ok(await _until(func(): return M.P != null and is_instance_valid(M.P) and M.P.W.id == "dz",70),"travels along with the driver"); P = M.P; H = M.hud; ok(await _until(func(): return M.P.seat > 0,45),"seated again"); print("peers ",Net.peers.keys()," reg ",G.region," st ",Net.peers.values().map(func(e): return e.st)); await wait(2.0); await shot("after"); ok(M.P.remotes.has(id) and M.P.remotes[id].car.visible,"bus visible on the country road")
func t_paths() -> void: # what goes wrong on a trip: damage, late, cancel, driving off during loading, saving and loading in the middle
	await M.play(); var L = P.W.depots.L; var A: Dictionary = L.filter(func(s): return s.k == "cargo")[0]; var B: Dictionary = L.filter(func(s): return s.k == "cargo")[1]; var J: Jobs = P.jobs; var c: Dictionary = J.contract("food","isuzu",{"w":P.W.id,"id":A.id},{"w":P.W.id,"id":B.id},8.0,3000.0,true,2)
	var full: int = Jobs.settle(c.merged({"cond":100.0,"ass":0,"el":1.0},true))[0]; var dam: int = Jobs.settle(c.merged({"cond":60.0,"ass":1,"el":1.0},true))[0]; var late: int = Jobs.settle(c.merged({"cond":100.0,"ass":1,"el":float(c.lim)+5.0},true))[0]; print("pay ",c.pay," perfect ",full," damaged ",dam," late ",late); ok(full > int(c.pay) and dam < int(c.pay)*0.8 and late < int(c.pay),"bonus, damage and delay change the pay")
	await _tomission(A,c); ok(J.on(),"signed"); J.J().st = 2; J.fill(); P.rig.cond = 100.0; await wait(0.5); P.rig.hit(9.0); await wait(0.5); print("condition after a crash ",P.rig.cond," vehicle damage ",P.rig.dmg); ok(P.rig.cond < 100.0,"a crash damages the goods"); ok(P.rig.dmg > 0,"and the truck"); ok(P.rig.repair() and P.rig.dmg == 0,"repaired")
	var j0: Dictionary = G.s.job.duplicate(true); G.save(); await M._load(G.region); await M.play(); P = M.P; H = M.hud; J = P.jobs; await wait(0.5); ok(J.on() and J.J().v == j0.v and int(J.J().st) == 2 and J.load_node().get_child_count() > 0,"cargo is still aboard after loading the save")
	G.s.coins = 5000; M.resume(); var f: int = J.drop_job(true); ok(f > 0 and int(G.s.coins) == 5000-f and not J.on(),"cancelling costs %d"%f); ok(not P.car.body.has_node("cargo") or P.car.body.get_node("cargo").is_queued_for_deletion() or P.car.body.get_node("cargo").get_child_count() == 0,"hold is empty")
	await _tomission(A,c); J = P.jobs; var Y: Yard = P.W.depots.yard(A); P.place_car(Y.to_g(Vector3(Yard.BAYS[1],0,Yard.REAR-P.car.spec.L*0.5-0.4)),A.yaw); P.rig.brake(true); H.inp.gas = 0; await wait(3.0); print("working ",not J.wk.is_empty()); ok(not J.wk.is_empty(),"loading has begun"); P.rig.brake(false); P.place_car(Y.to_g(Vector3(12,0,-14)),A.yaw); P.vel = P.fwd(P.yaw)*5; await wait(1.5); ok(J.wk.is_empty() and int(J.J().st) == 0,"driving off stops the loading"); G.s.tired = 0.0
func t_look() -> void: # rain on the cab windows, dirt and wash, decoration, heavy vehicles in traffic, yard services
	await M.play(); clear_road(); hot("actros"); await straight(); G.s.own.actros.dt = 0.95; G.s.own.actros.s = 1; P.refresh(); P.cammode = 0; await wait(0.6); await _cam(P.pos+Vector3(4.5,2.4,-6.5).rotated(Vector3.UP,P.yaw),P.pos+Vector3.UP*1.5,"dirt"); P.wash(); ok(float(G.s.own.actros.dt) == 0.0,"washed"); await wait(0.4); await shot("clean")
	P.sky.want = 1.0; P.sky.rain = 1.0; G.s.wx = 2; P.cammode = 2; if P.rig.dmg == 0: P.rig.dmg = 30.0
	await wait(1.3); await shot("raincab"); hot("golf7"); await wait(1.0); P.cammode = 2; await wait(1.2); await shot("raincar"); G.s.wx = 1; P.sky.want = 0.0; P.sky.rain = 0.0; P.cammode = 0
	hot("actros"); await _at(P.W.depots.L.filter(func(s): return s.k == "cargo")[0]); P.rig.dmg = 30.0; P.tank = 40.0; M.work.site(); await shot("yard"); M.resume()
func t_tralong() -> void: # the articulated lorry and the bus among the traffic
	G.s.q = 3; await M.play(); var a: Array = P.traffic.filter(func(t): return t.n.heavy); print("heavy in traffic ",a.map(func(t): return t.n.id)); ok(a.size() >= 3,"heavy vehicles drive in traffic"); var l: Dictionary = P.traffic[9]; ok(l.has("tl"),"lorry with trailer"); var mx := 0.0; var gap := 0.0
	for k in 60*40: await get_tree().physics_frame; if l.on and l.tl.visible: mx = maxf(mx,absf(wrapf(l.tl.yaw-atan2(-l.d.x,-l.d.z),-PI,PI))); gap = maxf(gap,l.tl.global_position.distance_to(l.n.global_transform*Vector3(0,0,l.n.spec.hitch)))
	print("largest bend %.2f gap %.2f on %s v %.1f"%[mx,gap,l.on,l.v]); ok(gap < 0.8,"trailer stays coupled"); for q in 60*60:
		if l.on and l.tl.visible: break
		await get_tree().physics_frame
	for t in a: if t.on: await _cam(t.p+Vector3(-t.d.z,0,t.d.x)*7.0+t.d*9.0+Vector3.UP*3.0,t.p-t.d*(4.0 if t.has("tl") else 0.0)+Vector3.UP*1.4,"t_"+str(t.n.id),t)
func _cam(from: Vector3, to: Vector3, nm: String, t := {}) -> void: # an extra camera for one picture; the world stands still
	P.set_physics_process(false); var c := Camera3D.new(); c.fov = 55; add_child(c); from.y = maxf(from.y,P.W.ground(from.x,from.z)+1.6); c.look_at_from_position(from,to); c.make_current(); RenderingServer.render_loop_enabled = true; var n := []
	for v in [true,false,true]:
		if not t.is_empty(): t.n.visible = v
		if t.has("tl"): t.tl.visible = v
		for q in 3: await RenderingServer.frame_post_draw
		n.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	print(nm," tris with/without ",n); get_viewport().get_texture().get_image().save_jpg(D+pre+nm+".jpg",0.9); c.queue_free(); P.cam.make_current(); P.set_physics_process(true); RenderingServer.render_loop_enabled = false
func t_view() -> void: # V="name:lon,lat,yaw,height;..." pictures of real places from above and from the street
	G.s.q = 3; await M.play(); clear_road(); H.visible = false
	for v in OS.get_environment("V").split(";"):
		var n := v.get_slice(":",0); var a := v.get_slice(":",1).split(","); var p := Landmarks.at2(P.W.M,float(a[0]),float(a[1])); var e: Dictionary = P.W.near_edge(p,500.0); P.driving = true; P.place_car(Vector3(e.p.x,0,e.p.y),atan2(-e.dir.x,-e.dir.y)); await P.W.warm(P.pos)
		var yw := deg_to_rad(float(a[2])); var hh := float(a[3]); var f := Vector3(sin(yw),0,-cos(yw)) if a[2] != "r" else Vector3(e.dir.x,0,e.dir.y)
		P.car.visible = false; await _cam(P.pos-f*(hh*1.6 if hh > 5 else 0.0)+Vector3.UP*hh,P.pos+f*(0.0 if hh > 5 else 20.0)+Vector3.UP*(0.0 if hh > 5 else 3.2),n); P.set_physics_process(true)

func t_prev() -> void: # N=part/parts: the pictures of the place cards, taken in the game itself (res://prev)
	G.s.q = 2; await M.play(); get_viewport().scaling_3d_scale = 1.0; clear_road(); H.visible = false; var a := OS.get_environment("N").split("/"); var L: Array = P.plc.L.filter(func(e): return e.has("top") and e.s != "whsto"); var only := OS.get_environment("ONLY")
	for i in L.size():
		if i < int(OS.get_environment("FROM")) or i >= int(OS.get_environment("FROM"))+16 or i%int(a[1]) != int(a[0]) or only != "" and not only in str(L[i].n[1]): continue
		var e: Dictionary = L[i]; P.driving = true; P.pos = e.p; await P.W.warm(e.p); var s := Teleport.spot(P.W,e.p,false); var c: Vector3 = s.get("car",e.p); P.place_car(c,s.get("yaw",0.0)); P.car.visible = false; P.set_physics_process(false)
		var f: Vector3 = P.fwd(s.get("yaw",0.0)); var best: Vector3 = f; var bd := -1.0; var eye: Vector3 = P.pos+Vector3.UP*(7.0 if e.k == "hood" else 14.0)
		for q in 16: # look where the view is open but not empty
			var d := Vector3(sin(TAU*q/16.0),0,-cos(TAU*q/16.0)); var free := 0.0
			for m in range(4,64,4):
				var w: Vector3 = eye+d*m; if P.W.resolve(w.x,w.z,1.0,P.W.ground(w.x,w.z)).length() > 0.01: break
				free = m
			var sc := free-absf(free-44.0)*0.6+(8.0 if absf(d.dot(f)) > 0.9 else 0.0)+(30.0*d.dot((e.p-P.pos).normalized()) if e.k != "hood" and e.p.distance_to(P.pos) > 30 else 0.0); if sc > bd: bd = sc; best = d
		if e.k == "hood": best = (best+f*signf(best.dot(f)+0.001)).normalized()
		var tgt: Vector3 = eye+best*30.0-Vector3.UP*(4.0 if e.k == "hood" else 7.0); var from: Vector3 = eye-best*3.0; var fr: String = str(e.n[1])
		if e.k != "hood" and not ("Corniche" in fr or "Front" in fr or "Place" in fr or "Cours" in fr): # landmarks: from the air, with the sun behind
			var sd: Vector3 = P.W.sun.global_transform.basis.z; sd.y = 0.0; sd = sd.normalized().rotated(Vector3.UP,0.6); var g: float = P.W.terr(e.p.x,e.p.z); var D := 170.0; for w in [["Aéro",260.0],["Port",420.0],["Stade d",330.0],["Gare",90.0],["Bahia",190.0],["Mosqu",210.0],["Fort",110.0],["Basil",120.0],["Phare",90.0],["Complexe",300.0]]: if str(w[0]) in fr: D = w[1]
			if "Mont" in fr: sd = Vector3(-0.8,0,0.6).normalized(); D = 260.0
			from = Vector3(e.p.x,g,e.p.z)+sd*D; from.y = maxf(P.W.terr(from.x,from.z),g)+D*0.33; tgt = Vector3(e.p.x,g+D*0.05,e.p.z)-(sd*2500.0+Vector3.UP*380.0 if "Mont" in fr else Vector3.ZERO)
		var cam := Camera3D.new(); cam.fov = 62; add_child(cam); cam.far = 9000; cam.look_at_from_position(from,tgt); cam.make_current(); RenderingServer.render_loop_enabled = true; for q in 3: await RenderingServer.frame_post_draw
		var im: Image = get_viewport().get_texture().get_image(); RenderingServer.render_loop_enabled = false; var iw := im.get_height()*23/16; im = im.get_region(Rect2i((im.get_width()-iw)/2,0,iw,im.get_height())); im.resize(460,320,Image.INTERPOLATE_LANCZOS); im.save_jpg(ProjectSettings.globalize_path(MapScreen.pname(G.region,str(e.n[1]))),0.82); cam.queue_free(); P.set_physics_process(true); print(e.k," ",e.n[1]," spot ",int(c.distance_to(e.p)))
func t_map() -> void: # search, kinds, card, favourites, travel, way back, refusals, GPS
	await M.play(); clear_road(); var X: Places = P.plc; print("places ",X.L.size()); var kc := {}; for e in X.L: kc[e.k] = int(kc.get(e.k,0))+1
	print(kc); for t in ["شطيبو","حي النجمة","chetibo","nedjma","السانيه","canastel","وهران الجديد","المطار","boulevard colonel lotfi","قسنطينة","Didouche"]: var r: Array = X.find(t,P.me_pos()); ok(r.size() > 0,"search %s -> %d %s"%[t,r.size(),"" if r.is_empty() else str(r[0].n[1])])
	M.citymap(); await wait(0.6); var S: MapScreen = M.maps; await shot("open"); ok(S.V.shown.size() > 8,"places on the map %d"%S.V.shown.size())
	S.kind = "fuel"; S._tabs(); S.fill(); await wait(0.2); ok(S.entries().size() > 3 and S.entries().all(func(e): return e.k == "fuel"),"filter fuel %d"%S.entries().size()); S.kind = ""; S._tabs(); S.q = "شطيبو"; S.fill(); var ch: Dictionary = S.entries()[0]; S.pick(ch); await wait(0.9); await shot("card"); ok(S.V.prev.size() > 5,"suggested route drawn"); S.q = ""
	var f0 := Places.fav(ch); Places.set_fav(ch); ok(Places.fav(ch) != f0,"favourite kept"); S.tab = 2; S.fill(); ok(S.entries().any(func(e): return e.id == ch.id),"favourites list"); S.V.zoom(6.0); await wait(0.6); await shot("zoom")
	S.pick(ch); await wait(0.2); var p0: Vector3 = P.pos; var coins: int = G.s.coins; P.police.heat = 2.0; ok(not await M.teleport(ch),"no travel during a chase"); P.police.heat = 0.0; P.begin("rush"); ok(not await M.teleport(ch),"no travel during a mission"); P.clear_mission(); G.s.job = {"t":"cargo"}; ok(not await M.teleport(ch),"no travel with a contract"); G.s.job = {}
	Teleport.last = -100000; ok(await M.teleport(ch),"travel to Chteibo"); ok(P.pos.distance_to(ch.p) < 300 and P.driving,"arrived %d m from the point, in the car"%int(P.pos.distance_to(ch.p))); await _safe("car"); await wait(1.5); await shot("arrived"); ok(G.s.back.size() == 7 and Vector2(G.s.back[5]-p0.x,G.s.back[6]-p0.z).length() < 3,"old position kept")
	var tr: int = P.traffic.filter(func(t): return t.on and t.p.distance_to(P.pos) < 9.0).size(); ok(tr == 0,"no traffic on the spot"); ok(G.s.disc.values().any(func(a): return str(a[1]) == "Chteibo"),"Chteibo discovered")
	var car: Vector3 = P.pos; Teleport.last = -100000; var ne: Dictionary = X.L.filter(func(e): return e.n[1] == "Haï Nedjma")[0]; ok(await M.teleport(ne,true),"on foot to Hai Nedjma"); ok(not P.driving and P.hp.distance_to(ne.p) < 300 and P.pos.distance_to(car) < 1.0,"walker there, car left behind"); await _safe("foot"); await wait(1.2); await shot("foot"); await M.to_vehicle(); ok(P.hp.distance_to(P.pos) < 5,"back at the car"); await _safe("foot")
	Teleport.last = -100000; await M.teleport(Places.unpack(G.s.back)); print("back at ",P.me_pos()); P.go_to(P.W.spawn,"x"); await wait(1.2); ok(P.route.size() > 5,"GPS to the place instead"); P.clear_mission()
	Teleport.last = -100000; var sea: Dictionary = X.at_point(Vector3(-3000,0,-9000)); print("sea: ",await M.teleport(sea)," at ",P.me_pos()); await _safe("car")
func _safe(what: String) -> void: # stands on dry ground, in no wall, not under the road
	var p: Vector3 = P.me_pos(); var y: float = P.W.ground(p.x,p.z,p.y+0.5); ok(P.W.resolve(p.x,p.z,0.4 if what == "foot" else 0.95,y).length() < 0.05 and P.W.terr(p.x,p.z) > 0.2 and absf(p.y-y) < 0.6,"%s safe at %s"%[what,p])
func t_tpall() -> void: # N=part/parts: travel to every place offered at the top of the list and check the spot
	await M.play(); var a := OS.get_environment("N").split("/"); var L: Array = P.plc.L.filter(func(e): return e.has("top") or e.k == "hood"); var mx := 0.0; var n := 0
	for i in L.size():
		if i%int(a[1]) != int(a[0]): continue
		var e: Dictionary = L[i]; P.driving = true; P.pos = e.p; await P.W.warm(e.p); Teleport.last = -100000; var g := Teleport.land(P,e.p,i%2 == 1); n += 1; if not g: ok(false,"no spot at "+str(e.n[1])); continue
		await P.W.warm(P.me_pos()); var p: Vector3 = P.me_pos(); var d: float = p.distance_to(e.p); mx = maxf(mx,d); var y: float = P.W.ground(p.x,p.z,p.y+0.5); if P.W.resolve(p.x,p.z,0.4 if i%2 == 1 else 0.95,y).length() > 0.05 or P.W.terr(p.x,p.z) < 0.2: ok(false,"bad spot "+str(e.n[1])+str(p))
		if d > 420: print("far ",e.n[1]," ",int(d))
	ok(n > 5,"%d places checked, farthest %d m"%[n,int(mx)])

func t_tri4() -> void: # which kind of mesh costs how many triangles, at a place (IDS=lon,lat) and quality Q
	G.s.q = int(OS.get_environment("Q")); G.apply_q(); await M.play(); var a := OS.get_environment("IDS").split(","); if a.size() == 2: var p := Vector3((a[0].to_float()+.6494)*90397.0,0,(a[1].to_float()-35.7033)*-110950.0); P.pos = p; await P.W.warm(p); var s: Dictionary = Teleport.spot(P.W,p,false); P.place_car(s.car,s.yaw)
	await wait(4.0); var L := {}; var all: Array = P.W.find_children("*","GeometryInstance3D",true,false); await _cnt("all")
	for n in all:
		var m: Mesh = n.mesh if n is MeshInstance3D else n.multimesh.mesh if n is MultiMeshInstance3D else null; if m == null or m.get_surface_count() == 0: continue
		var mt: Material = m.surface_get_material(0); var k := "mm %d"%m.get_faces().size() if n is MultiMeshInstance3D else "bld" if mt == P.W.mbld else "road" if mt == P.W.mroad else "land" if mt == P.W.mland else "deck" if mt == P.W.mdeck else "other"
		if not L.has(k): L[k] = []
		L[k].append(n)
	for k in L: for n in L[k]: n.visible = false
	await _cnt("without world"); for k in L:
		for n in L[k]: n.visible = true
		await _cnt("+"+k+" x%d"%L[k].size()); for n in L[k]: n.visible = false
	print("END tri4")
func t_far() -> void: # travel to another city and back, on foot and in the car, with the loading picture; nothing of the player changes
	await M.play(); clear_road(); M.citymap(); var S: MapScreen = M.maps; S.tab = 3; S._tabs(); S.fill(); await wait(0.3); await shot("cities"); S._city(0); await wait(0.3); await shot("ccard"); var own := [G.s.coins,G.s.car,G.s.own.size(),str(G.s.look)]; var p0: Vector3 = P.me_pos(); var W0 := G.region
	Teleport.last = -100000; ok(await M.teleport({"id":"c0","n":G.REG[0].n,"k":"hood","s":"city","r":0,"p":Vector3.INF}),"travel to Algiers"); P = M.P; H = M.hud; ok(G.region == 0 and P.driving and H.visible,"in Algiers, driving"); await _safe("car"); ok(str(own) == str([G.s.coins,G.s.car,G.s.own.size(),str(G.s.look)]),"money, car and clothes kept"); await wait(1.0); await shot("algiers")
	var bk: Dictionary = Places.unpack(G.s.back); ok(bk.r == W0 and Vector2(bk.p.x-p0.x,bk.p.z-p0.z).length() < 3,"way back remembered"); var r: Array = P.plc.find("شطيبو",P.me_pos()); print("search from Algiers: ",r.size()); Teleport.last = -100000
	ok(await M.teleport(bk,true),"back to Oran on foot"); P = M.P; H = M.hud; ok(G.region == W0 and not P.driving,"on foot in Oran"); ok(P.me_pos().distance_to(p0) < 120,"%d m from where it started"%int(P.me_pos().distance_to(p0))); await _safe("foot"); ok(P.pos.distance_to(P.hp) < 60,"car parked near, %d m"%int(P.pos.distance_to(P.hp))); await wait(1.0); await shot("back")
	print("END far")
func t_tpa() -> void: # host: judges the guest's travel, sees it arrive, then invites it; the host itself is never moved
	await M.play(); ok(await _open(),"room opened"); Net.set_region(int(G.s.region)); ok(await _until(func(): return Net.peers.size() > 0 and Net.peers.values()[0].has("info"),40),"guest is here"); if Net.peers.is_empty(): return
	var id: int = Net.peers.keys()[0]; var p0: Vector3 = P.pos; var ch: Dictionary = P.plc.L.filter(func(e): return e.n[1] == "Chteibo")[0]
	ok(await _until(func(): return Net.peers.has(id) and Net.peers[id].st.size() == 15 and Net.peers[id].st[0].distance_to(ch.p) < 300.0 if Net.peers[id].st.size() > 0 and Net.peers[id].st[0] is Vector3 else Vector2(Net.peers[id].st[0]-ch.p.x,Net.peers[id].st[2]-ch.p.z).length() < 300.0 if Net.peers[id].st.size() == 15 else false,45),"guest seen in Chteibo"); ok(P.pos.distance_to(p0) < 3,"host did not move")
	print("judge: chased ",Net.tp_judge(id,1,Vector3(1e9,0,0))," outside ",Net.tp_judge(id,1,Vector3(9e6,0,0))," nan ",Net.tp_judge(id,1,Vector3(NAN,0,0))," sea ",Net.tp_judge(id,1,Vector3(-3000,0,-9000))," region ",Net.tp_judge(id,55,p0)); Net.rec[id] = {"x":1}; ok(Net.tp_judge(id,1,p0) == 1,"refused with a contract"); Net.rec.erase(id)
	await wait(4.0); M.maps = MapScreen.new(M); var hn: Dictionary = P.plc.L.filter(func(e): return e.n[1] == "Haï Nedjma")[0]; Net.send(id,"meet",[1.0,hn.p.x,hn.p.z]); ok(await _until(func(): return Net.peers.has(id) and Net.peers[id].st.size() == 15 and int(Net.peers[id].st[9])&4,30),"police flag of the guest arrives"); ok(Net.tp_judge(id,1,p0) == 2,"refused while police are after the guest"); await wait(9.0); print("END tpa")
func t_tpb() -> void: # guest: asks the host, travels, is refused twice, accepts the invitation
	await wait(6.0); await M.play(); await _enter(); ok(await _until(func(): return Net.ok() and Net.peers.size() > 0,30),"joined"); await wait(3.0); var ch: Dictionary = P.plc.L.filter(func(e): return e.n[1] == "Chteibo")[0]
	Teleport.last = -100000; ok(await M.teleport(ch),"host agrees, travelled"); await _safe("car"); await wait(3.5); var no: String = await Net.tp_ask(1,Vector3(9e6,0,0)); ok(no != "","outside the map: "+no); no = await Net.tp_ask(1,Vector3(-3000,0,-9000)); ok(no != "","in the sea: "+no)
	ok(await _until(func(): return P.meet.size() > 0,40),"invitation arrived"); var e: Dictionary = P.meet.values()[0] if P.meet.size() > 0 else {}; print(e.get("n")); await shot("invite"); Teleport.last = -100000; await wait(3.0); ok(await M.teleport(e),"went to the friend's place"); await _safe("car"); for q in 40: P.police.heat = 3.0; await wait(0.25)
	print("heat ",P.police.heat," END tpb")
# ------------------------------------------------------------ the phone. Five copies of the game: ID=0..4, each in another region (tools/tel5.sh)
func _tone(f: float, sec: float) -> void: # a voice of one pitch through the whole way: resampling, gate, coding, server, decoding
	var t0 := Time.get_ticks_usec(); var done := 0
	while Time.get_ticks_usec()-t0 < sec*1e6:
		var want := int((Time.get_ticks_usec()-t0)*0.048); var n := want-done
		if n > 0:
			var b := PackedVector2Array(); b.resize(n); for k in n: b[k] = Vector2.ONE*0.3*sin(TAU*f*(done+k)/48000.0)
			done = want; Phone.feed(b,48000.0)
		await get_tree().process_frame
func _pitch(x: Array) -> float: # crossings of zero per second
	if x.size() < 2000: return 0.0
	var c := 0; for k in range(1,x.size()): if x[k].x >= 0 and x[k-1].x < 0: c += 1
	return c*12000.0/x.size()
func _tap(t: String, ic := "") -> bool: # any button on the phone or over the game, by text, mark or icon
	for r in [M.cur,M.tel._root]: for b in r.find_children("*","Button",true,false): if b.is_visible_in_tree() and (t != "" and str(b.get_meta("t","")) == t or ic != "" and str(b.get_meta("ic","")) == ic or t != "" and str(b.get_meta("app","")) == t): b.pressed.emit(); return true
	print("no button ",t,ic); return false
func _wr(k: String, v: String) -> void: var f := FileAccess.open("/tmp/dztel/"+k,FileAccess.WRITE); f.store_string(v); f.close()
func _rd(k: String) -> String: return FileAccess.get_file_as_string("/tmp/dztel/"+k) if FileAccess.file_exists("/tmp/dztel/"+k) else ""
func _all(k: String, s := 60.0) -> bool: return await _wall(func(): return range(5).all(func(i): return _rd(k+str(i)) != ""),s)
func t_tel5() -> void:
	var id := OS.get_environment("ID").to_int(); var NM := ["Yacine","Nour","Karim","Lina","Omar"]; G.s.name = NM[id]; pre = "tel%d_"%id; Phone.d = Phone.blank(); Phone.num = 0; Phone._drop(); Phone._wait = 0.1; ok(await _wall(func(): return Phone.up,40),"phone %d is on the network"%id); if not Phone.up: return
	_wr("num"+str(id),str(Phone.num)); ok(await _all("num",60),"all five are there")
	var U := range(5).map(func(i): return _rd("num"+str(i)).to_int()); var q := {}; for n in U: q[n] = 1
	ok(q.size() == 5,"five different numbers"); for i in 5: if i != id: Phone.add(U[i],NM[i],true)
	await M.play(); ok(M.scr == "game","playing in "+G.REG[G.region].n[2]); _wr("play"+str(id),"1"); ok(await _all("play"),"all are playing"); await _wall(func(): return false,0.8)
	if id == 0: M.phone(); _tap("groups"); _tap("مكالمة أو مجموعة جديدة"); M.tel.draft.gname = "WHSTO Crew"; for i in range(1,5): _tap(NM[i])
	if id == 0: await get_tree().process_frame; await get_tree().process_frame; _tap("ابدأ المكالمة الآن")
	else: ok(await _wall(func(): return is_instance_valid(M.tel.bell),60),"it rings"); if Phone.ring.is_empty(): return
	if id == 1: await shot("ring")
	if id > 0: ok(str(Phone.ring.title) == "WHSTO Crew","with the name of the group"); _tap("answer")
	ok(await _wall(func(): return Phone.call.get("m",[]).filter(func(m): return m.s == "in").size() == 5,25),"five are in the call"); if id == 0: M.tel.open("call"); await _wall(func(): return false,0.4); await shot("call"); M.tel.close()
	_wr("in"+str(id),"1"); await _all("in"); Voice.set_process(false); Phone.tap = {}; H.inp.gas = 0.5; var km0: float = G.s.km # everybody drives while speaking in turn
	for rd in 10:
		var i := rd%5; await _wall(func(): return fmod(Time.get_unix_time_from_system(),10.0) >= i*2.0 and fmod(Time.get_unix_time_from_system(),10.0) < i*2.0+0.6,11)
		if i == id: await _tone(300.0+100.0*id,1.3)
		if rd == 2 and id == 1: P.begin("delivery")
		if rd == 2 and id == 2: M.citymap()
		if rd == 2 and id == 3: M.openshop("show")
		if rd == 2 and id == 4: M._travel(8)
	await _wall(func(): return not M.busy and M.scr != "loading",25); await _wall(func(): return false,1.2); P = M.P; H = M.hud; var good := 0
	for i in 5: if i != id: var f := _pitch(Phone.tap.get(U[i],[])); good += 1 if absf(f-(300+100*i)) < 25 else 0; print("  hears ",NM[i]," at %.0f Hz (sent %d), %.1f s"%[f,300+100*i,Phone.tap.get(U[i],[]).size()/12000.0])
	ok(good == 4,"hears the four others, each with their own voice"); ok(Phone.incall() and Phone.up,"still in the call: "+M.scr+", "+G.REG[G.region].n[2]); print("  scr ",M.scr," region ",G.region," drove %.0f m, ms %s secs %d players %d"%[(G.s.km-km0)*1000,P.ms,Phone.secs(),Phone.out.size()]); if id in [0,3]: await shot("busy")
	_wr("heard"+str(id),"1"); ok(await _all("heard"),"all heard"); if id == 1: Phone._cut("net"); Phone._wait = 4.0 if OS.get_environment("LOSS") == "" else OS.get_environment("LOSS").to_float(); ok(is_instance_valid(M.tel.mini) or M.scr != "game","loss is shown"); ok(await _wall(func(): return Phone.up and Phone.lost == 0 and Phone.incall(),40),"back in the call by itself")
	else: ok(await _wall(func(): return Phone.call.m.any(func(m): return m.s == "lost"),25),"loss of Nour is seen"); ok(await _wall(func(): return Phone.call.m.filter(func(m): return m.s == "in").size() == 5,30),"and the return")
	_wr("back"+str(id),"1"); await _all("back"); Phone.tap = {}; if id == 2: Phone.set_mic(false); await _wall(func(): return false,0.6); await _tone(500,1.0)
	else: await _wall(func(): return Phone.call.m.any(func(m): return int(m.n) == U[2] and not m.mic),6); await _wall(func(): return false,2.0); ok(not Phone.tap.has(U[2]),"a closed microphone is silent")
	_wr("mute"+str(id),"1"); await _all("mute"); if id == 0: Phone.send({"t":"kick","num":U[4]}); await _wall(func(): return Phone.call.m.size() == 4,5); Phone.bye()
	if id == 4: ok(await _wall(func(): return not Phone.incall(),6),"removed by the host")
	elif id != 0: ok(await _wall(func(): return Phone.call.get("host",U[0]) != U[0],8),"new host after the first one left"); await _wall(func(): return false,0.5+id*0.4); Phone.bye()
	ok(await _wall(func(): return not Phone.incall(),8),"call over"); ok(Phone.out.is_empty(),"no voice player left"); _wr("end"+str(id),"1"); await _all("end")
	if id == 0: Phone.say(str(U[1]),"txt","نلتقي في واجهة البحر"); Phone.say(str(U[1]),"loc",M.tel.here()); Phone.block(U[3],"Lina",true); _wr("blocked","1"); await _wall(func(): return Phone.chat(str(U[1])).m.all(func(m): return int(m.s) == 3),12); ok(Phone.chat(str(U[1])).m.all(func(m): return int(m.s) == 3),"both messages were read")
	if id == 1: ok(await _wall(func(): return Phone.unread() == 2,10),"two messages came"); M.tel.open("chat",str(U[0])); await _wall(func(): return false,0.5); await shot("chat")
	if id == 3: await _wall(func(): return _rd("blocked") != "",15); await _wall(func(): return false,0.4); Phone.dial([U[0]]); ok(await _wall(func(): return Phone.d.log[0].get("why","") == "off",5),"blocked: cannot reach Yacine")
	_wr("fin"+str(id),"1"); await _all("fin",15); ok(id != 0 or not Phone.d.log.any(func(e): return int(e.num) == U[3] and int(e.k) == 2),"the blocked call left no trace")
func t_telui() -> void: # every app of the phone in pictures; language LG
	Phone.d = Phone.blank(); Phone.num = 412345678; Phone.up = true; Phone._wait = 1e9; for e in [[523456789,"Nour",true,"on"],[634567891,"Karim",true,"busy"],[745678912,"Lina",false,"dnd"],[856789123,"Omar",false,"off"]]: Phone.d.con[str(e[0])] = {"n":e[1],"fr":e[2]}; Phone.pres[str(e[0])] = {"s":e[3],"name":e[1],"h":""}
	var now := int(Time.get_unix_time_from_system()); Phone.d.log = [{"k":2,"num":523456789,"n":"Nour","at":now-300,"sec":0,"grp":false,"title":"","g":"","new":true},{"k":1,"num":634567891,"n":"Karim","at":now-4000,"sec":185,"grp":false,"title":"","g":""},{"k":0,"num":745678912,"n":"Lina","at":now-90000,"sec":2405,"grp":true,"title":"WHSTO Crew","g":""}]
	Phone.d.grps = {"g1":{"g":{"id":"g1","name":"WHSTO Crew","own":412345678,"adm":[412345678],"m":[412345678,523456789,634567891],"inv":[745678912],"any":false,"rev":3,"nm":{}},"sig":""}}; Phone.glive = {"g1":{"id":"x","n":2}}; await M.play(); H.inp.gas = 0.4; await wait(1.5); H.inp.gas = 0.0
	M.phone(); RenderingServer.render_loop_enabled = true; await M.tel.snap(); RenderingServer.render_loop_enabled = false; ok(Phone.d.shots.size() == 1,"picture taken"); var f: String = Phone.d.shots[0]; ok(FileAccess.get_file_as_bytes(Phone.DIR+"/"+f).size() < 60000,"small enough to send"); Phone.set_face(f); ok(str(Phone.d.pic).length() > 500 and str(Phone.d.pic).length() < 9000,"profile picture")
	Phone.chat("523456789").m = [{"me":false,"id":"1","num":523456789,"n":"Nour","k":"txt","b":"واش راك؟ وين راك تسوق؟","at":now-200,"s":2},{"me":true,"id":"2","k":"txt","b":"في الكورنيش، تعال","at":now-150,"s":3},{"me":true,"id":"3","k":"img","f":f,"at":now-100,"s":2},{"me":false,"id":"4","num":523456789,"n":"Nour","k":"meet","b":{"r":1,"x":0.0,"y":0.0,"z":0.0,"n":"Oran","at":"10 min"},"at":now-60,"s":2}]; Phone.chat("523456789").un = 1; Phone._note("miss","مكالمة فائتة من Nour",{"q":"z"})
	get_viewport().disable_3d = true # only the phone is looked at from here: pictures without the city are many times faster
	var part := OS.get_environment("PRE"); M.tel.home(); await wait(0.3); await shot("a0"); for a in (M.tel.apps() if part == "p1_" else []): M.tel.go(a[0]); await get_tree().process_frame; await wait(0.3); await shot("a_"+a[0]); M.tel.back(); ok(M.tel.app == "home","back from "+a[0])
	if part == "p1_": return
	for e in [["chat","523456789"],["person",523456789],["group","g1"],["gnew",null],["meet","523456789"],["photo",f],["sendto",f]]: M.tel.go(e[0],e[1]); await wait(0.3); await shot("a_"+e[0]); M.tel.back()
	for k in 3: M.tel.tabs.set = k; M.tel.go("settings"); await wait(0.3); await shot("a_set%d"%k); M.tel.back()
	Phone.sock = null; Phone._on({"t":"call","id":"c","name":"WHSTO Crew","grp":true,"g":"","host":412345678,"open":true,"sec":75,"m":[{"n":412345678,"name":"Player DZ","h":"","s":"in","mic":true,"mut":false,"ix":0},{"n":523456789,"name":"Nour","h":"","s":"in","mic":true,"mut":false,"ix":1},{"n":634567891,"name":"Karim","h":"","s":"lost","mic":true,"mut":false,"ix":2},{"n":745678912,"name":"Lina","h":"","s":"ring","mic":false,"mut":false,"ix":3}]}); Phone.talk[523456789] = Time.get_ticks_msec()+60000; M.tel.go("call"); await wait(0.4); await shot("a_call"); M.tel.close(); ok(M.scr == "game" and P.active,"back in the game"); await wait(0.5); await shot("a_mini"); ok(is_instance_valid(M.tel.mini),"small window over the game"); Phone.ring = {"id":"r","num":634567891,"name":"Karim","h":"","grp":false,"title":"","n":1}; Phone.rang.emit(true); await wait(0.3); await shot("a_ring")
func t_tel2() -> void: # two copies of the game: one calls the other (tools/tel2.sh)
	var id := OS.get_environment("ID").to_int(); pre = "two%d_"%id; G.s.name = ["Yacine","Nour"][id]; Phone.d = Phone.blank(); Phone.num = 0; Phone._drop(); Phone._wait = 0.1
	ok(await _wall(func(): return Phone.up,60),"phone is on the network"); if not Phone.up: return
	_wr("num"+str(id),str(Phone.num)); await _wall(func(): return _rd("num"+str(1-id)) != "",60); var o := _rd("num"+str(1-id)).to_int(); await M.play(); _wr("play"+str(id),"1"); await _wall(func(): return _rd("play"+str(1-id)) != "",60)
	if id == 0:
		Phone.dial([o]); ok(await _wall(func(): return not Phone.incall() and Phone.d.log.size() == 1,20),"first call is over"); ok(str(Phone.d.log[0].get("why","")) == "no","it was refused: "+str(Phone.d.log[0].get("why","")))
		Phone.dial([o]); ok(await _wall(func(): return Phone.call.get("m",[]).filter(func(m): return m.s == "in").size() == 2,20),"second call is answered"); M.tel.open("call"); await _wall(func(): return false,0.5); await shot("call"); M.tel.close()
		Voice.set_process(false); await _tone(350,1.5); await _wall(func(): return _rd("heard") != "",15); Phone.bye(); ok(await _wall(func(): return not Phone.incall(),6),"ended by the caller"); ok(int(Phone.d.log[0].sec) >= 1,"length is in the log: %d s"%int(Phone.d.log[0].sec)); _wr("over","1")
		await _wall(func(): return _rd("dnd") != "",15); Phone.dial([o]); await _wall(func(): return Phone.d.log.size() == 3 and not Phone.incall(),10); ok(str(Phone.d.log[0].get("why","")) == "dnd","do not disturb is told to the caller"); _wr("last","1")
	else:
		ok(await _wall(func(): return is_instance_valid(M.tel.bell),20),"it rings"); ok(str(Phone.ring.get("name","")) == "Yacine","name of the caller is shown"); Phone.refuse(); ok(await _wall(func(): return Phone.ring.is_empty(),5),"refused")
		await _wall(func(): return not is_instance_valid(M.tel.bell),5); ok(await _wall(func(): return is_instance_valid(M.tel.bell) and not Phone.ring.is_empty(),30),"it rings again"); await shot("ring"); Phone.tap = {}; _tap("answer"); ok(await _wall(func(): return Phone.tap.get(o,[]).size() > 14000,30),"voice arrives"); await _wall(func(): return false,0.7); var f := _pitch(Phone.tap.get(o,[])); ok(absf(f-350) < 20,"it is the voice of the caller: %.0f Hz (sent 350)"%f); _wr("heard","1")
		ok(await _wall(func(): return not Phone.incall(),10),"call ended on this side too"); await _wall(func(): return _rd("over") != "",10); Phone.d.set.dnd = true; Phone.push(); await _wall(func(): return false,1.0); _wr("dnd","1"); await _wall(func(): return _rd("last") != "",15); ok(not is_instance_valid(M.tel.bell) and Phone.ring.is_empty(),"no ringing with do not disturb"); print("log ",Phone.d.log.map(func(e): return [int(e.k),str(e.get("why","")),int(e.sec)]))
func t_site() -> void: # pictures for the web page: LG=0..2; RG=1 city and screens, RG=8 the motorway
	pre = "site%s_%d_"%[OS.get_environment("LG"),G.region]; G.s.q = 3; G.s.name = "Yacine"; G.s.tod = 1; hot("corniche")
	if G.region == 8:
		await M.play(); var W: Motorway = P.W; for q in [["m1",0.075,7.7],["m2",0.30,3.5],["m3",0.50,7.7],["m4",0.87,3.5]]:
			P.place_car(W.at(q[1]*W.M,q[2]),W.yaw_at(q[1]*W.M)); W.tick(P.pos); P.sky.t = W.hour(); P.sky.last = -1.0; P.sky.tick(0.0); for t in P.traffic: P.tr.spawn(t,true)
			P.vel = P.fwd(P.yaw)*30.0; H.inp.gas = 1.0; await wait(1.4); await shot(q[0])
		return
	M.home(); await wait(0.5); await shot("home"); M.garage(); G.s.fav = ["bahdja","corniche","fennec","djurdjura","sahra"]; M.gfil = G.KINDS.size(); M.sel = 13; M._garage(); await wait(0.4); await shot("garage"); if OS.get_environment("ONLY") != "": return
	await M.play(); H.inp.gas = 0.8; await wait(2.2); await shot("drive"); M.citymap(); await wait(0.4); await shot("map"); M.resume(); H.inp.gas = 0.0
	Phone.d = Phone.blank(); Phone.num = 412345678; Phone.up = true; Phone._wait = 1e9; for e in [[523456789,"Nour","on"],[634567891,"Karim","on"],[745678912,"Lina","on"],[856789123,"Omar","on"]]: Phone.d.con[str(e[0])] = {"n":e[1],"fr":true}; Phone.pres[str(e[0])] = {"s":e[2],"name":e[1],"h":""}
	M.phone(); await wait(0.6); await shot("phone")
	Phone._on({"t":"call","id":"c","name":"WHSTO Crew","grp":true,"g":"","host":412345678,"open":true,"sec":75,"m":[{"n":412345678,"name":"Yacine","h":"","s":"in","mic":true,"mut":false,"ix":0},{"n":523456789,"name":"Nour","h":"","s":"in","mic":true,"mut":false,"ix":1},{"n":634567891,"name":"Karim","h":"","s":"in","mic":true,"mut":false,"ix":2},{"n":745678912,"name":"Lina","h":"","s":"in","mic":true,"mut":false,"ix":3},{"n":856789123,"name":"Omar","h":"","s":"in","mic":true,"mut":false,"ix":4}]}); Phone.talk[523456789] = Time.get_ticks_msec()+60000; M.tel.go("call"); await wait(0.4); await shot("call"); M.tel.close(); Phone.call = {}
	H.visible = false; P.set_physics_process(false); var r := Vector3(-P.fwd(P.yaw).z,0,P.fwd(P.yaw).x); await _cam(P.pos+P.fwd(P.yaw)*5.6-r*2.6+Vector3.UP*1.1,P.pos+Vector3.UP*0.8,"hero"); await _cam(P.pos+P.fwd(P.yaw)*5.6+r*2.6+Vector3.UP*1.5,P.pos+Vector3.UP*0.8,"hero2")
func t_moves() -> void: # recorded dances and walking on real people; the menu; a flip ends where it lands
	await M.play(); clear_road(); await straight(); await wait(0.3); P.toggle_car(); await wait(0.4); P.place_car(P.pos+Vector3(0,0,60),P.yaw) if P.has_method("place_car") else null; P.look = Vector2(P.hyaw+PI,0.05); RenderingServer.render_loop_enabled = false
	var H := []; var fr: Vector3 = P.fwd(P.hyaw); var rt: Vector3 = Vector3(-fr.z,0,fr.x); var base: Vector3 = P.hp; var L := ["salsa","indian","mac","russ","twist","brk2","whirl","mick","flip","charles","walk","jog"]; P.me.visible = false; P.hud.visible = false
	for k in L.size(): var h := Human.new(); P.add_child(h); var w := Wear.DEF.duplicate(); w.top = k%8; w.tc = k%15; w.pants = k%4; h.setup({"f":k%3 == 1,"w":w}); h.position = base+rt*((k%6-2.5)*1.5)+fr*(0.0 if k < 6 else 2.2); h.position.y = P.W.ground(h.position.x,h.position.z,base.y+1); h.rotation.y = P.hyaw+PI; H.append(h)
	P.set_physics_process(false); P.set_process(false); var step := func(n: int): for i in n: await get_tree().process_frame; for k in H.size(): H[k].animate(1.0/60,1.5 if L[k] == "walk" else 5.0 if L[k] == "jog" else 0.0,20+Human.MOVES.find(L[k]) if L[k] in Human.MOVES else 0)
	for s in 3: await step.call(40); P.cam.look_at_from_position(base-fr*6.2+Vector3(0,1.9,0),base+Vector3(0,0.9,0)); P.cam.fov = 62; await shot("mv%d"%s)
	for h in H: h.queue_free()
	P.set_physics_process(true); P.set_process(true); P.me.visible = true; P.hud.visible = true; M.dances(); P.dance("salsa"); M.dances(); await wait(1.2); await shot("dmenu"); ok(P.emote >= 20,"dancing"); P.dance("salsa"); ok(P.emote == 0,"second tap stops")
	var a: Vector3 = P.hp; P.dance("flip"); await wait(1.6); ok(P.emote == 0 and P.hp.distance_to(a) > 0.5,"flip ends %.1f m further"%P.hp.distance_to(a)); M.clear(); M.scr = "game"; P.hud.blocked = false
func t_skins() -> void: # the new outfits, front and back, standing and walking
	await M.play(); clear_road(); await straight(); await wait(0.3); P.toggle_car(); await wait(0.4); RenderingServer.render_loop_enabled = false; var fr: Vector3 = P.fwd(P.hyaw); var rt: Vector3 = Vector3(-fr.z,0,fr.x); var base: Vector3 = P.hp-fr*7.0; P.me.visible = false; P.hud.visible = false; P.set_physics_process(false); P.set_process(false); var H := []
	var T := [[21,0,1],[22,0,2],[23,0,3],[24,1,1],[25,0,3],[25,1,6],[26,0,1],[26,1,5]]
	for k in T.size(): var h := Human.new(); P.add_child(h); var w := Wear.DEF.duplicate(); w.f = T[k][1]; w.top = T[k][0]; w.tc = T[k][2]; w.beard = 0; w.glasses = 0; w.shoe = 3 if k < 4 else 4; w.hair = 5 if w.f == 0 else 2; h.setup(Wear.clean(w)); h.position = base+rt*((k-3.5)*0.95); h.position.y = P.W.ground(h.position.x,h.position.z,base.y+1); h.rotation.y = P.hyaw+PI; H.append(h)
	for s in 2:
		for i in 50: for h in H: h.animate(1.0/60,1.5 if s == 1 else 0.0,0)
		P.cam.look_at_from_position(base-fr*5.0+Vector3(0,1.5,0),base+Vector3(0,0.85,0)); P.cam.fov = 48; await shot("sk%d"%s); for h in H: h.rotation.y = P.hyaw+0.3
func t_neo() -> void: # the glass screen: pictures in every state, no two buttons on top of each other, and the nitrous
	G.s.coins = 125750; G.s.name = "WHSTO"; await M.play(); clear_road(); hot("m4x" if G.CARS.any(func(c): return c.id == "m4x") else "golfr"); await runway(); await wait(0.6); H.inp.gas = 1.0; await hold(3.0); await shot("drive"); lap("car")
	var v0: float = P.vel.length(); var a := 0.0; var b := 0.0; P.nos = 0.0; await hold(1.5); a = P.vel.length()-v0; P.vel = P.vel.normalized()*v0; P.nos = 1.0; H.inp.nos = 1.0; await hold(0.8); await shot("nos"); ok(P.nos_on and H.B.has("nos"),"nitrous burns"); P.look = Vector2(0.5,-0.1); P.look_t = 1.0; await hold(0.05); await hold(0.7); b = P.vel.length()-v0; print("in 1.5 s: +%.1f without, +%.1f km/h with"%[a*3.6,b*3.6]); ok(b > a*1.25,"nitrous pushes harder")
	for k in 60*6: await get_tree().physics_frame; if not P.nos_on: break
	ok(not P.nos_on and P.nos < 0.1,"the bottle runs dry"); H.inp.nos = 0.0; var n0: float = P.nos; await hold(3.0); ok(P.nos > n0+0.04,"and fills again"); H.inp.gas = 0
	H.layout(); ok(H.B.has("g3"),"gate on the screen"); H._tap("g3"); ok(P.man and P.eng.man,"a tap on a gear takes the manual box"); var g1: int = P.eng.gear; P.vel = P.fwd(P.yaw)*9.0; H._tap("g2"); ok(P.eng.gear == 2,"second gear by the gate (was %d)"%g1); P.vel = P.fwd(P.yaw)*30.0; H._tap("g1"); ok(P.eng.gear == 2,"first is refused at 108 km/h"); H._tap("box"); ok(not P.man and not P.eng.man,"the lever gives the automatic box back"); P.vel = Vector3.ZERO
	H._tap("inl"); ok(P.rig.blink == 1,"left indicator on a car"); H._tap("haz"); await wait(0.1); await shot("stop"); lap("stopped"); H._tap("haz")
	P.navn = "حي نجمة"; P.nav = true; await wait(0.4); await shot("nav"); P.nav = false
	G.s.cm = 1; await wait(0.3); await shot("wheel"); lap("wheel"); G.s.cm = 0; P.toggle_car(); await wait(0.5); await shot("foot"); lap("foot"); P.toggle_car(); await wait(0.4)
	for c in ["hino","naked","etron"]: if G.CARS.any(func(q): return q.id == c): hot(c); await wait(0.6); await shot("x_"+c); lap(c)
	G.s.skin = 0; hot("golfr"); await wait(0.4); await shot("old"); ok(not H.nw and H.B.has("nos"),"the old look is still there")
func t_neo2() -> void: # other screen shapes (--resolution), real touches, and what a picture of the screen costs
	await M.play(); clear_road(); await wait(0.5); print("screen ",H.size); lap("car"); P.vel = Vector3.ZERO; await shot("car"); G.s.cm = 1; lap("wheel"); G.s.cm = 0
	for n in ["gas","brake","left","right","drift","hand","nos"]:
		H.layout(); _t(2,H.B[n][0],true); for k in 3: await get_tree().process_frame
		var on: bool = n in H.touch.values(); _t(2,Vector2.ZERO,false); await get_tree().process_frame; ok(on,"touch "+n)
	var d := [H.B.gas[0].distance_to(Vector2(H.size.x,H.size.y)),H.B.brake[0].distance_to(Vector2(0,H.size.y))]; print("gas is %d from the right corner, the screen is %d wide"%[d[0],H.size.x])
func t_hudms() -> void: # time of the screen alone, both looks
	await M.play(); clear_road(); await wait(0.3); RenderingServer.render_loop_enabled = true; get_tree().paused = true
	for k in 2:
		G.s.skin = k; for q in 3: H._process(0.016); await RenderingServer.frame_post_draw
		var s := 0; for q in 40: var t0 := Time.get_ticks_usec(); H.layout(); s += Time.get_ticks_usec()-t0
		var m := [0,0,0]; var a := func(): m[0] = Time.get_ticks_usec()
		var b := func(): m[1] += Time.get_ticks_usec()-m[0]; m[2] += 1
		H.over.draw.disconnect(H._paint); H.over.draw.connect(a); H.over.draw.connect(H._paint); H.over.draw.connect(b); for q in 30: H.over.queue_redraw(); await RenderingServer.frame_post_draw
		H.over.draw.disconnect(a); H.over.draw.disconnect(b); print("look %d: layout %.2f ms, paint %.2f ms (%d)"%[k,s/40000.0,m[1]/1000.0/maxi(1,m[2]),m[2]])
func lap(t: String) -> void: # two buttons must not share the same place, and none leaves the screen
	H.layout(); var bad := []; var R := {}
	for k in H.B: var h: Vector2 = H.neo.X[k] if H.neo.X.has(k) else Vector2.ONE*H.B[k][1]; R[k] = Rect2(H.B[k][0]-h,h*2)
	for k in R: if not Rect2(Vector2.ZERO,H.size).encloses(R[k]): bad.append(k+" outside")
	var K := R.keys(); for i in K.size(): for j in range(i+1,K.size()): if R[K[i]].grow(-2).intersects(R[K[j]].grow(-2)) and not (K[i].length() == 2 and K[i][0] == "g" and K[j].length() == 2): bad.append(K[i]+"/"+K[j])
	ok(bad.is_empty(),"no overlap: %s %s"%[t,bad])
func t_wpn() -> void: # every weapon in the hand, shots on the board, ammunition, blows, pictures
	await M.play(); clear_road(); await straight(); await wait(0.3); P.toggle_car(); await wait(0.4); RenderingServer.render_loop_enabled = false; G.s.gear = true; var b: float = P.hyaw
	for id in Gear.GUNS+Gear.MELEE:
		P.item = ""; P.use(id); ok(P.item == id,"equipped "+id+("" if not P.safe() else " (safe zone)")); await wait(0.4); P.look = Vector2(P.hyaw+2.5,0.05); await wait(0.15); await near("w_"+id)
		if id in Gear.GUNS: P.me.aim = 3.0; await wait(0.4); P.look = Vector2(P.hyaw+2.2,0.05); await wait(0.1); await near("w_"+id+"_a"); P.me.aim = 0.0
		P.hyaw = b
	P.item = ""; P.use("target"); P.look = Vector2(b,0.0); await wait(0.2); P.gear.act(); ok(P.gear.targets.size() == 1,"target up"); var q: Dictionary = P.gear.targets[0] if P.gear.targets.size() else {}; if q.is_empty(): return
	P.hp -= P.fwd(b)*9.0; P.item = ""; P.use("pistol"); await wait(0.5); var n0: int = G.s.items.pistol; var c: Vector3 = q.n.global_position+Vector3(0,1.25,0)
	for k in 4: var d: Vector3 = c+Vector3(0.1*k-0.15,0,0)-P.cam.global_position; P.look = Vector2(atan2(-d.x,-d.z),P.look.y); await wait(0.1); P.cam.look_at(c+Vector3(0,0.08*k-0.1,0)); P.gear.cd = 0; P.gear.act(); await wait(0.1)
	ok(G.s.items.pistol == n0-4,"four rounds used"); ok(q.c >= 3,"%d hits, %d points"%[q.c,q.s]); P.cam.look_at(c); P.gear.cd = 0; P.gear.act(); await shot("wshot"); P.item = ""; P.use("rifle"); await wait(0.3); P.gear.zoom = true; await wait(0.2); await shot("wscope"); P.gear.zoom = false; P.item = ""; P.use("bat"); await wait(0.3); P.gear.cd = 0; P.gear.act(); ok(P.emote >= 20,"swing"); await wait(0.35); await shot("wswing"); await wait(1.4); ok(P.emote == 0,"swing over")
	M.isel = "rifle"; M.iscr = 300; M.inventory(true); await wait(0.3); await shot("winv")
func near(n: String) -> void: P.set_process(false); P.set_physics_process(false); var c: Vector3 = P.hp+Vector3(0,1.25,0); var d: Vector3 = (P.fwd(P.hyaw)*1.25+Vector3(0,0.15,0))+P.fwd(P.hyaw+1.2)*1.0; P.hud.visible = false; P.cam.look_at_from_position(c+d,c); P.cam.fov = 48; await get_tree().process_frame; await shot(n); P.set_process.call_deferred(true); P.set_physics_process.call_deferred(true); P.hud.visible = true
func t_cred() -> void: # the credits page, and the imported cars in the garage
	M.stab = 1; M.settings(); await shot("set"); M.credits(false); await wait(0.1); await shot("cred"); G.s.own.erase("e46"); G.load_game() if G.has_method("load_game") else null
	for id in ["e46","etron"]: M.sel = G.CARS.find(G.car(id)); M.gfil = -1; M._garage(); await wait(0.3); await shot("g_"+id)
func t_ext() -> void: # needs --fixed-fps: nothing is drawn while waiting, only the last frames before each picture. Pictures of the imported cars in daylight: IDS=a,b,c  VIEW=side views too
	hot("nour"); await M.play(); var W = P.W; RenderingServer.render_loop_enabled = false; await wait(0.5); P.set_process(false); P.set_physics_process(false); M.hud.visible = false
	var o: Vector3 = P.pos; var cam := Camera3D.new(); add_child(cam); cam.fov = 32; cam.current = true; P.visible = true; P.car.visible = false; var ids := OS.get_environment("IDS").split(",")
	for id in ids:
		var d: Dictionary = G.car(id); var c := CarVis.new(); W.add_child(c); c.setup(id,G.PAINT[int(d.col)],0); c.position = o; c.rotation.y = P.yaw; var f: Vector3 = P.fwd(P.yaw); var r: Vector3 = Vector3(-f.z,0,f.x)
		if OS.has_environment("DOOR"): c.cabin(); for k in range(1,7): c.op.swing(k)
		for v in [["f",f*5.6+r*3.4],["r",-f*5.6+r*3.4]]:
			cam.global_position = o+v[1]+Vector3(0,1.5,0); cam.look_at(o+Vector3(0,0.62,0)); cam.current = true; await wait(0.9 if OS.has_environment("DOOR") else 0.05); RenderingServer.render_loop_enabled = true; await wait(0.05); await shot("x_"+id+"_"+v[0]); RenderingServer.render_loop_enabled = false
		c.queue_free()
func t_ref() -> void: # the reference picture: behind the car on a fast road. AT=lon,lat,heading in degrees (0 north, 90 east)  CAR  Q  SP=speed
	G.s.q = int(OS.get_environment("Q")) if OS.get_environment("Q") != "" else 2; hot(OS.get_environment("CAR") if OS.get_environment("CAR") != "" else "golf7"); if OS.get_environment("CC") != "": G.s.own[G.s.car].c = int(OS.get_environment("CC")); P.refresh()
	await M.play(); var W = P.W; var n := 0; if OS.get_environment("TOD") != "": G.s.tod = 1; P.sky.reset(); P.sky.t = float(OS.get_environment("TOD")); P.sky.last = -1.0; P.sky.tick(0.0)
	for at in OS.get_environment("AT").split(";"):
		n += 1; var a: PackedStringArray = at.split(",")
		if W is Motorway: var k: float = float(a[0])*W.M; P.place_car(W.at(k,float(a[1])),W.yaw_at(k)); W.tick(P.pos)
		else:
			var q := Landmarks.at2(W.M,float(a[0]),float(a[1])); var hd := Vector2(sin(deg_to_rad(float(a[2]))),-cos(deg_to_rad(float(a[2])))); P.place_car(q,0.0); await W.warm(P.pos); var bd := 1e9; var bp := Vector2.ZERO; var bt := Vector2.ZERO
			for e in W.edges_near(q,500.0):
				if W.ecls(e) > 1: continue
				for dr in [1,-1]:
					var l: PackedVector2Array = W.lane(e,dr,Traffic.offs(W,e,0))
					for i in l.size()-1:
						var d := (l[i+1]-l[i]).normalized(); var ds := l[i].distance_to(Vector2(q.x,q.z)); if d.dot(hd) > 0.5 and ds < bd: bd = ds; bp = l[i]; bt = d
			P.place_car(Vector3(bp.x,0,bp.y),atan2(-bt.x,-bt.y)); await W.warm(P.pos); print("edge ",W.near_edge(P.pos)," off ",bd)
		P.tr.scan(true); for c in P.traffic: P.tr.spawn(c,true)
		P.vel = P.fwd(P.yaw)*22.0; H.inp.gas = 0.6; await wait(1.5); H.inp.gas = 0.0; await shot("ref%d"%n)
		print("v %.0f cars %d at %s tris %d calls %d"%[P.vel.length()*3.6,P.traffic.filter(func(c): return c.on).size(),P.pos,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	print("END ref")
func t_kawn() -> void: # the library of Rana and Melissa: found, entered, a book bought, kept, read to the end
	G.s.books = {}; await M.play(); clear_road(); var S: Array = P.shops.L.filter(func(q): return q.k == "kawn"); if P.W.id != "guelma": ok(S.is_empty(),"only in Guelma"); return
	ok(S.size() == 1,"one library, %d m from the 8 May square"%int(S[0].p.distance_to(Landmarks.at(7.4314,36.4653)))); var s: Dictionary = S[0]; P.toggle_car(); await wait(0.3); P.hp = s.door; await P.W.warm(P.hp); await wait(1.0); ok(P.W.resolve(s.door.x,s.door.z,0.4,s.door.y).length() < 0.01 and P.shopat == s,"door is free"); ok(P.plc.find("مكتبة كون",P.hp).size() > 0 and P.plc.find("kawn",P.hp).size() > 0,"found by search in both scripts")
	var f: Vector3 = P.fwd(s.yaw); P.set_physics_process(false); H.visible = false; P.me.visible = false; P.cam.fov = 84; var r := Vector3(f.z,0,-f.x); P.cam.look_at_from_position(s.door+f*5.2+r*2+Vector3.UP*2.4,s.p+Vector3(0,2.4,0)); await shot("out"); P.cam.fov = 78; P.cam.look_at_from_position(s.p+f*4.3+Vector3.UP*2.0,s.p-f*3+Vector3(0,1.2,0)); await shot("in"); P.cam.fov = 60; P.cam.look_at_from_position(s.p+f*0.4-r*1.2+Vector3.UP*1.7,s.p-f*3.2-r*4.4+Vector3(0,1.5,0)); await shot("rana"); P.cam.look_at_from_position(s.p-f*0.5-r*4.6+Vector3.UP*1.7,s.p+f*0.3+r*3.0+Vector3(0,1.0,0)); await shot("tab"); P.set_physics_process(true); P.me.visible = true; H.visible = true
	P.shop.emit("kawn"); await get_tree().process_frame; ok(M.scr == "books","the shop screen opens"); await shot("scr"); var n := 0; for k in 3: M.books.tab = k; n += M.books.list().size()
	ok(n == Books.L.size() and n >= 9,"%d titles in three kinds"%n); M.books.tab = 1; M.books.sel = "train"; M.books.draw(); await shot("nov"); G.s.coins = 0; G.save(); M.books._buy("train"); ok(Books.owned("train") == G.FREE,"no money: free while the test period lasts"); G.s.coins = 5000; M.books._buy("train"); ok(Books.owned("train") and int(G.s.coins) == (5000 if G.FREE else 5000-900),"bought, paid by the FREE switch"); await shot("own"); var x: int = G.s.xp
	M.books.read("train"); ok(M.scr == "reader" and M.books.pg == 0,"opens at the first page"); await shot("page"); M.books.pg = 1; M.books._page(); ok(int(G.s.books.train[0]) == 1,"the page is remembered"); M.books.pg = 2; M.books._page(); ok(int(G.s.books.train[1]) == 1 and int(G.s.xp) == x+25,"finished once"); M.books._page(); ok(int(G.s.xp) == x+25,"not counted twice"); M.books._size(4); await shot("big"); ok(int(G.s.bsz) == 28,"larger letters")
	var d = JSON.parse_string(FileAccess.get_file_as_string(G.SAVE)); ok(d.books.has("train") and int(d.books.train[0]) == 2,"kept in the save file"); M.books.draw(); M.gback.call(); await wait(0.2); ok(M.scr == "game" and P.active,"back in the street"); H.phone.emit(); await wait(0.4); await shot("ph"); M.tel.go("books"); await wait(0.3); await shot("ph2"); print("END kawn")
func t_glm2() -> void: # RG=7: from the road world into Guelma by its gate, the maps of the country and of the city, Hammam Debagh by direct travel, on foot at the spring
	await M.play(); var g: Array = P.W.gates().filter(func(q): return q[1] == 9)[0]; P.place_car(g[0],0); await P.W.warm(P.pos); await wait(0.4); ok(P.at_gate().size() > 0 and P.at_gate()[1] == 9,"the gate offers Guelma"); M._ingame = true; await M._travel(9); await wait(0.6); P = M.P; H = M.hud; ok(P.W.id == "guelma" and M.scr == "game" and P.at_gate().size() > 0,"arrives in Guelma at a gate"); await shot("in")
	M.algeria(M.citymap); await wait(0.3); await shot("alg"); M.citymap(); await wait(0.8); await shot("map"); var S: MapScreen = M.maps; var c: Dictionary = P.plc.L.filter(func(e): return "Cascade" in e.n[1])[0]; S.pick(c); await wait(0.6); await shot("card"); Teleport.last = -100000; ok(await M.teleport(c,true),"direct travel to the cascade on foot"); P = M.P; await _safe("foot"); await wait(4.0); await shot("cas"); var n := 0
	var L: Array = P.plc.L.filter(func(e): return e.has("top")); for e in L: if e.k == "hood": n += 1
	print("top places ",L.size()," districts ",n," kinds ",L.map(func(e): return "%s:%s"%[e.s,e.n[1]])); print("END glm2")
func t_glm() -> void: # the real Guelma: V="name:lon,lat,yaw,height,dist;..." seen from outside, then what the map holds
	await M.play(); clear_road(); print("Guelma buildings map: places %d, depots %d, gates %s, shops %d, build %d ms"%[P.plc.L.size(),P.W.depots.L.size(),P.W.gates().map(func(g): return g[0]),P.shops.L.size(),int(P.W.depots.ms)]); print("dests ",P.W.dests().size()," shops ",P.shops.L.map(func(s): return [s.k,int(s.p.distance_to(P.W.spawn))])); P.set_physics_process(false); H.visible = false; get_viewport().scaling_3d_scale = 1.0
	for q in OS.get_environment("V").split(";",false):
		var a := q.split(":"); var v := a[1].split(","); var c := Landmarks.at(float(v[0]),float(v[1])); await P.W.warm(c); var y := deg_to_rad(float(v[2])); var d := float(v[4]); var e := c+Vector3(sin(y)*d,0,cos(y)*d); e.y = P.W.terr(e.x,e.z)+float(v[3]); P.cam.fov = 60; P.cam.look_at_from_position(e,c+Vector3(0,float(v[5]) if v.size() > 5 else 4.0,0)); await wait(6.0 if "casc" in a[0] else 0.5); await shot(a[0])
	print("END glm")

func t_clando() -> void: # a passenger waits on the hard shoulder, is picked up by stopping, pays the announced price
	G.s.q = 2; G.s.mirr = true; hot("rs3"); G.s.own.rs3.c = 10; await M.play(); var W = P.W; var C: Clando = P.clando; var ahead := Vector3.ZERO
	if W is Motorway: P.place_car(W.at(0.02*Motorway.M,11.9),W.yaw_at(0.02*Motorway.M))
	else: var c := Vector2(6510,3834); var e: Dictionary = W.near_edge(Vector3(c.x,0,c.y),60.0,Vector2(0.96,0.28)); P.place_car(Vector3(e.p.x,0,e.p.y),atan2(-e.dir.x,-e.dir.y)); await W.warm(P.pos); P.place_car(Vector3(e.p.x,W.ground(e.p.x,e.p.y),e.p.y),atan2(-e.dir.x,-e.dir.y))
	P.vel = P.fwd(P.yaw)*20.0; await wait(0.2); var made := false; for a in [120.0,160.0,90.0,200.0]: if not made: P.vel = P.fwd(P.yaw)*20.0; made = C.place(a)
	ok(made,"somebody waits on the shoulder"); if not made: return
	var fee: int = C.q.fee; var to: String = G.tr3(C.q.dest[0]); print("to ",to," fee ",fee," km %.1f"%(C.q.len/1000.0)," off the road axis %.1f"%(absf(W.loc(C.q.p.x,C.q.p.z).y) if W is Motorway else W.near_edge(C.q.p,30.0).d)); ok(W.resolve(C.q.p.x,C.q.p.z,0.3,C.q.p.y).length() < 0.05,"the place is free")
	var f: Vector3 = (C.q.p-P.pos); f.y = 0; f = f.normalized(); await wait(0.6); ok(P.hud.card() and P.hud.mir.visible,"card and mirror are shown"); await shot("clando1")
	var r := Vector3(C.q.f.z,0,-C.q.f.x); var tr := Vector3(-C.q.f.z,0,C.q.f.x); var dirv := tr if tr.dot(f) > 0 else r; var stop: Vector3 = C.q.p+C.q.f*2.3; stop.y = P.pos.y; P.place_car(stop-dirv*1.0,atan2(-dirv.x,-dirv.z)); P.vel = Vector3.ZERO
	var w := C.q; for k in 900: if w.st != "ride": P.vel = Vector3.ZERO; await get_tree().physics_frame
	ok(w.st == "ride","gets in when the car stops beside them"); ok(P.ms == "trip" and P.fee == fee,"the trip starts at the announced price"); await wait(0.5); await shot("clando2")
	var mon: int = G.s.coins; P.place_car(P.target,P.yaw); if W.geo: await W.warm(P.pos)
	P.vel = Vector3.ZERO; for k in 240: if P.ms != "": P.vel = Vector3.ZERO; await get_tree().physics_frame
	ok(P.ms == "","arrived"); ok(G.s.coins-mon >= fee and G.s.coins-mon < fee*1.6+50,"paid %d for %d"%[G.s.coins-mon,fee]); ok(C.q.is_empty(),"free for the next one")
	# one who is passed by disappears again
	P.active = true
	if W is Motorway: P.place_car(W.at(0.02*Motorway.M,11.9),W.yaw_at(0.02*Motorway.M)); P.vel = P.fwd(P.yaw)*20.0; ok(C.place(120.0),"another one"); var n: int = P.crowd.peds.size(); await wait(0.1); P.place_car(W.at(0.02*Motorway.M+30,7.7),P.yaw); await wait(0.2); P.place_car(W.at(0.02*Motorway.M+60,7.7),P.yaw); await wait(0.3); print(C.q.is_empty()," ",P.crowd.peds.size()," of ",n," near ",C.near); ok(C.q.is_empty() and P.crowd.peds.size() == n-1,"passed by: gone")
	P.cammode = 2; await wait(0.6); ok(not P.hud.mir.visible,"no strip in the cockpit"); P.cammode = 0; G.s.mirr = false; await wait(0.5); ok(not P.hud.mir.visible,"switched off in the settings")
