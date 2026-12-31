class_name Police extends Node3D
# Patrols, five chase levels (0-4), search after losing sight, fines, plus the fictional ambulance
var P: Play; var W: World; var cars := []; var heat := 0.0; var seen := 0.0; var search := 0.0; var arrest := 0.0; var rng := RandomNumberGenerator.new(); var amb: Dictionary; var pt := 0.0; var sir: AudioStreamPlayer3D
func level() -> int: return clampi(ceili(heat-0.001),0,4)
func setup(p: Play) -> void:
	P = p; W = p.W; rng.randomize()
	for k in 5:
		var id: String = ["atlas","djurdjura","atlas","naked","sahra"][k]; if k == 4: id = "sahra"
		var c := CarVis.new().setup(id,Color(0.95,0.96,0.98),0,0,2); add_child(c); c.light(); var bar := _bar(c,k == 4); if c.bike: c.set_rider(G.look({"f":0,"skin":1,"hair":0,"hc":0,"top":2,"tc":10,"pants":1,"glasses":1,"beard":0,"shoe":4,"glove":1}),true)
		if not c.bike: c.mat.set_shader_parameter("stripe_on",1.0); c.mat.set_shader_parameter("stripe",Color(0.02,0.16,0.55) if k < 4 else Color(0.75,0.04,0.05)); _word(c,k == 4)
		var d := {"n":c,"p":Vector3(0,-500,0),"d":Vector3.FORWARD,"yaw":0.0,"v":0.0,"on":false,"bar":bar,"mode":"off","path":PackedVector2Array(),"i":1,"rt":0.0,"stk":0.0,"rev":0.0,"t":0.0,"kind":"police"}; if k == 4: d.kind = "amb"; amb = d
		c.visible = false; if k < 4: cars.append(d)
	cars.append(amb); sir = AudioStreamPlayer3D.new(); sir.stream = EngineSnd.loop("siren"); sir.unit_size = 9; sir.max_distance = 220; add_child(sir)
func _bar(c: CarVis, am: bool) -> Array:
	var o := []; var h: float = c.spec.H; for s in [-1,1]: var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(0.42,0.11,0.2) if not c.bike else Vector3(0.12,0.1,0.1); m.mesh = b; m.position = Vector3(s*(0.28 if not c.bike else 0.14),h+0.05 if not c.bike else 0.95,0.05 if not c.bike else 0.85); var mt := StandardMaterial3D.new(); mt.albedo_color = Color(0.05,0.15,1) if s < 0 else Color(1,0.05,0.05); mt.emission_enabled = true; mt.emission = mt.albedo_color; mt.emission_energy_multiplier = 0.2; m.material_override = mt; c.body.add_child(m); o.append(mt)
	return o
func _word(c: CarVis, am: bool) -> void:
	for s in [-1,1]: var l := Label3D.new(); l.text = "إسعاف  AMBULANCE" if am else "شرطة  POLICE"; l.font = UI.font(); l.font_size = 40; l.pixel_size = 0.0062; l.outline_size = 0; l.modulate = Color(0.75,0.04,0.05) if am else Color(0.02,0.14,0.5); l.position = Vector3(s*(c.spec.W*0.5+0.012),0.62,0.1); l.rotation.y = s*PI/2; l.visibility_range_end = 60; c.body.add_child(l)
func crime(a: float) -> void:
	if P.ms == "race": return
	var l := level(); heat = minf(4.0,heat+a); if level() > l: P.toast(G.t("wanted")+"  "+"★".repeat(level())); search = 0.0
func clear() -> void: heat = 0; arrest = 0; search = 0; for c in cars: off(c)
func off(c: Dictionary) -> void: c.on = false; c.mode = "off"; c.p = Vector3(0,-500,0); c.n.visible = false
func place(c: Dictionary, lo: float, hi: float) -> bool:
	var L := W.edges_near(P.me_pos(),hi); if L.is_empty(): return false
	for k in 30:
		var e := L[rng.randi()%L.size()]; if W.ecls(e) > 5 and W.ecls(e) != 9: continue
		var pts := W.lane(e,1,Traffic.offs(W,e,1)); var i := rng.randi()%(pts.size()-1); var g := pts[i].lerp(pts[i+1],0.5); var p := Vector3(g.x,W.eground(e,g.x,g.y),g.y); var d := p.distance_to(P.me_pos()); if d < lo or d > hi or W.resolve(g.x,g.y,1.2).length() > 0.05: continue
		var dd := (pts[i+1]-pts[i]).normalized(); c.p = p; c.yaw = atan2(-dd.x,-dd.y); c.d = Vector3(dd.x,0,dd.y); c.v = 6.0; c.on = true; c.n.visible = true; c.rt = 0.0; c.stk = 0.0; c.n.position = p; return true
	return false
func los(a: Vector3, b: Vector3) -> bool:
	if P.gear and P.gear.hides(a,b): return false # colour smoke
	var n := mini(int(a.distance_to(b)/6.0),24); for k in range(1,n): var q := a.lerp(b,float(k)/n); if W.resolve(q.x,q.z,0.05).length() > 0.001: return false
	return true
func ambulance(q: Dictionary) -> void:
	if amb.mode != "off": return
	if place(amb,60,190): amb.mode = "call"; amb.tg = q; amb.t = 40.0; P.toast(G.t("ambcome"))
func tick(dt: float) -> void:
	var l := level(); var me := P.me_pos(); var vis := false; var i := 0; pt -= dt
	for c in cars:
		if c.kind == "amb": continue
		var hunt := i < l; i += 1
		if hunt:
			if not c.on or c.p.distance_to(me) > 420: if place(c,70,230): c.mode = "hunt"
			if c.on and c.mode != "hunt": c.rt = 0.0
			c.mode = "hunt" if c.on else "off"
		elif c.mode == "hunt": c.mode = "leave"; c.t = 10.0
		elif c.mode == "off" and i == 1 and pt < 0 and P.ms != "race": pt = 20.0; if place(c,90,230): c.mode = "patrol"; c.rt = 0
		if not c.on: continue
		if c.mode in ["patrol","leave"] and c.p.distance_to(me) > 300: off(c); pt = 15.0; continue
		var d: float = c.p.distance_to(me); if d < 130 and (d < 25 or Engine.get_physics_frames()%12 == i): c.see = los(c.p+Vector3.UP,me+Vector3.UP); if c.get("see",false): c.seen = 0.6
		c.seen = c.get("seen",0.0)-dt; if hunt and c.seen > 0: vis = true
		if c.mode == "patrol" and c.seen > 0 and P.driving:
			if P.vel.length()*3.6 > 128 and W.scale_km == 1 and not W is Motorway: crime(1.0)
		_go(c,dt,me)
	if amb.mode != "off":
		amb.t -= dt; if amb.mode == "call" and amb.p.distance_to(amb.tg.p) < 13 : amb.mode = "help"; amb.t = 7.0
		elif amb.mode == "call" and amb.t < 0: off(amb)
		elif amb.mode == "help" and amb.t < 0:
			amb.mode = "leave"; amb.t = 25.0; amb.rt = 0; if amb.tg.st == "fall": amb.tg.t = 0.0
		elif amb.mode == "leave" and (amb.t < 0 or amb.p.distance_to(me) > 200): off(amb)
		if amb.on: _go(amb,dt,amb.tg.p if amb.mode == "call" else me)
	if l > 0:
		if vis: search = 0.0
		else: search += dt; if search > 9.0+4.0*l: heat = maxf(0.0,l-1.0); search = 4.0 if heat > 0 else 0.0; P.toast(G.t("escaped") if heat == 0 else G.t("wanted")+"  "+"★".repeat(level()))
		var close := false; for c in cars: if c.mode == "hunt" and c.p.distance_to(me) < 7.5: close = true
		arrest = arrest+dt if close and (P.vel.length() < 2.0 if P.driving else P.hspd < 3.0) else maxf(0.0,arrest-dt*2)
		if arrest > 3.0: P.arrested(l)
	var b := 1e9; var bc = null; for c in cars: if c.on and c.mode in ["hunt","call"]: var d: float = c.p.distance_to(me); if d < b: b = d; bc = c
	if bc:
		sir.position = bc.p+Vector3.UP*1.6; if not sir.playing: sir.play()
	elif sir.playing: sir.stop()
	sir.volume_db = linear_to_db(maxf(0.0001,G.s.sfx*0.8)); var bl := fmod(Time.get_ticks_msec()/1000.0,0.5) < 0.25
	for c in cars: if c.on: var on: bool = c.mode in ["hunt","call","help"]; c.bar[0].emission_energy_multiplier = 6.0 if on and bl else 0.15; c.bar[1].emission_energy_multiplier = 6.0 if on and not bl else 0.15
func _go(c: Dictionary, dt: float, me: Vector3) -> void: # follows the road network, then steers straight at the target
	c.rt -= dt; var p2 := Vector2(c.p.x,c.p.z); var tg := Vector2(me.x,me.z); var d := p2.distance_to(tg); var hunt: bool = c.mode == "hunt" or c.mode == "call"; var direct: bool = hunt and d < 42 and c.get("see",false)
	if c.mode == "help": c.v = move_toward(c.v,0,dt*9)
	elif not direct and (c.rt < 0 or c.i >= c.path.size()):
		if hunt: c.rt = 2.2; c.path = W.route(c.p,me); c.i = 1
		else: c.rt = 60.0; c.path = W.route(c.p,W.road_point(rng,c.p,150,420)); c.i = 1
	var aim := tg
	if not direct and c.path.size() > 0:
		while c.i < c.path.size()-1 and p2.distance_to(c.path[c.i]) < 6.0+c.v*0.25: c.i += 1
		c.i = mini(c.i,c.path.size()-1); aim = c.path[c.i]; var pv: Vector2 = c.path[maxi(c.i-1,0)]; var dd: Vector2 = (aim-pv).normalized(); aim += Vector2(-dd.y,dd.x)*1.9
		if c.mode in ["patrol","leave"] and c.i >= c.path.size()-1 and p2.distance_to(aim) < 8: c.rt = 0
	var f := Vector2(-sin(c.yaw),-cos(c.yaw)); var an := f.angle_to(aim-p2); var top := (12.0 if not hunt else 24.0+level()*3.2) if c.mode != "call" else 20.0; var want := lerpf(top,6.0,clampf(absf(an)/0.9,0,1)); if direct: want = minf(want,P.vel.length()+maxf(2.0,(d-6.0)*0.7)); if direct and d < 6.5: want = 0.0
	if c.mode == "call" and d < 14: want = 0.0
	if c.mode == "patrol": for t in P.traffic: if t.on: var g: Vector3 = t.p-c.p; var ah := g.x*f.x+g.z*f.y; if ah > 0 and ah < 14 and absf(g.x*f.y-g.z*f.x) < 1.8: want = minf(want,maxf(0,ah-7))
	if c.mode != "help": c.v = move_toward(c.v,want,dt*(8.5 if want > c.v else 14.0))
	if c.rev > 0: c.rev -= dt; c.v = -4.5; an = -an
	c.yaw -= clampf(an*3.2,-1.7,1.7)*dt*clampf(absf(c.v)/5.0,0,1); f = Vector2(-sin(c.yaw),-cos(c.yaw)); var q: Vector2 = p2+f*c.v*dt; var pu := Vector2.ZERO; for s in [1.2,-1.2]: pu += W.resolve(q.x+f.x*s,q.y+f.y*s,0.9,c.p.y)
	if pu.length() > 0.001: q += pu; c.v *= 0.9
	for t in P.traffic: if t.on: var g: Vector2 = q-Vector2(t.p.x,t.p.z); var l := g.length(); if l < 2.2 and l > 0.01: q += g/l*(2.2-l)
	for o in cars: if o != c and o.on: var g: Vector2 = q-Vector2(o.p.x,o.p.z); var l := g.length(); if l < 2.6 and l > 0.01: q += g/l*(2.6-l)
	if hunt and (q-p2).length() < 0.6*dt*absf(c.v) or hunt and absf(c.v) < 0.6 and d > 12:
		c.stk += dt; if c.stk > 1.4: c.stk = 0; c.rev = 1.1; c.rt = 0
	else: c.stk = maxf(0,c.stk-dt)
	c.p = Vector3(q.x,W.ground(q.x,q.y,c.p.y),q.y); c.d = Vector3(f.x,0,f.y); var n: CarVis = c.n; n.position = c.p; n.rotation = Vector3(atan2(W.ground(q.x+f.x*2,q.y+f.y*2,c.p.y)-c.p.y,2.0),c.yaw,0); n.animate(dt,c.v,clampf(-an,-0.5,0.5),want < c.v-1)
	if n.bike: n.body.rotation.z = lerpf(n.body.rotation.z,clampf(-an*0.5,-0.5,0.5)*clampf(c.v/8,0,1),0.1)
