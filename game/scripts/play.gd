class_name Play extends Node3D
var W: World; var hud: Hud; var cam: Camera3D; var rng := RandomNumberGenerator.new()
var car: CarVis; var me: Human; var spec: Dictionary; var driving := true; var active := false
var pos := Vector3.ZERO; var vel := Vector3.ZERO; var yaw := 0.0; var st := 0.0; var up := Vector3.UP; var vy := 0.0; var cy := 0.0; var bump := 0.0
var hp := Vector3.ZERO; var hyaw := 0.0; var hspd := 0.0; var emote := 0; var emo_t := 0.0
var look := Vector2.ZERO; var look_t := 0.0; var camd := 6.6; var cammode := 0; var cpos := Vector3.ZERO; var caim := Vector3.ZERO; var shake := 0.0
var traffic := []; var netR := 0; var remotes := {}; var parks := []; var tr: Traffic; var plc: Places; var meet := {}; var crowd: Crowd; var police: Police; var fx: Fx; var sky: Weather; var pulse: Pulse
var eng: EngineSnd; var plk := {}; var yr := 0.0; var near := []; var nearT := 0.0; var skid: AudioStreamPlayer; var netT := 0.0; var saveT := 0.0
# mission
var ms := ""; var stage := 0; var target := Vector3.ZERO; var tleft := 0.0; var telap := 0.0; var cps := []; var beacon: MeshInstance3D; var route := PackedVector2Array(); var rtT := 0.0; var fare: Human; var dname := []
var rpath: PackedVector3Array; var rivals := []; var ridx := 0; var count := 0.0; var place := 6; var wrong := 0.0
# driving extras
var zz := Zigzag.new(); var eon := false; var eT := 0.0; var drift := 0.0; var slip := 0.0; var dscore := 0.0; var dtot := 0.0; var dhold := 0.0; var burn := false; var wh := 0.0; var hop := 0.0; var locked := false; var lit := 2; var flash := 0.0; var head: SpotLight3D; var tune := [0,0,0,0]; var dsum := 0.0
# seats: index 0 is the driver. Entries: {"k":"npc","q":ped,"h":Human} or {"k":"peer","id":int}
var seats := [null,null,null,null]; var seat := -1; var ride_id := 0; var asked := {}; var chatT := 0.0; var drv: Human
# health and equipment
var life := 100.0; var out := 0.0; var limp := 0.0; var hurtT := 0.0; var item := ""; var torch: SpotLight3D; var fall := 0.0
var clando: Clando; var nav := false; var navn := ""; var gems := []; var disc := 0.0; var bubbles := []; var sp3 := []; var gear: Gear; var rig: Rig; var jobs: Jobs; var shops: Shops; var tank := 100.0; var fuelT := 0.0; var stp := 0.0; var man := false; var shopat := {}; var pumpat := false
signal finished(ok: bool, title: String, lines: Array, coins: int); signal note(t: String); signal gone(id: int, r: int); var go_reg := 0; signal ask(kind: String, from: int, text: String); signal talkto(q: Dictionary); signal gate(r: int); signal shop(k: String)
func gear_text() -> String: return "N" if not eon else "R" if vel.dot(fwd(yaw)) < -0.4 else "P" if rig.park else str(eng.gear)
func scr_off() -> bool: return not active
func me_pos() -> Vector3: return pos if driving else hp
func toast(t: String) -> void: note.emit(t)
func setup(w: World) -> void:
	W = w; plc = Places.new().build(w); rng.randomize(); cam = Camera3D.new(); cam.near = 0.3 if W.geo else 0.25; cam.far = 30000 if W.geo else 3200; cam.fov = 64; add_child(cam); cam.current = true
	car = CarVis.new(); add_child(car); me = Human.new(); add_child(me); eng = EngineSnd.new(); add_child(eng); rig = Rig.new(); add_child(rig); rig.setup(self); refresh(); skid = _loop("skid")
	head = SpotLight3D.new(); head.spot_range = 75; head.spot_angle = 34; head.light_energy = 0.0; head.light_color = Color(1,0.95,0.84); add_child(head); torch = SpotLight3D.new(); torch.spot_range = 22; torch.spot_angle = 24; torch.light_energy = 0.0; add_child(torch)
	beacon = MeshInstance3D.new(); var b := ML.MB.new(); b.loft(Transform3D(),[[0,3,3],[14,3,3]],28,Color.WHITE,[Color(1,0.78,0.1,0.75),Color(1,0.78,0.1,0.0)]); b.loft(Transform3D(),[[0.15,3.2,3.2],[0.15,2.6,2.6]],28,Color(1,0.8,0.1,0.95)); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.vertex_color_use_as_albedo = true; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.disable_fog = true; beacon.mesh = b.commit(ArrayMesh.new(),m); beacon.visible = false; add_child(beacon)
	place_car(W.spawn,W.spawn_yaw); fx = Fx.new(); add_child(fx); fx.setup(self); police = Police.new(); add_child(police); police.setup(self); pulse = Pulse.new(); pulse.setup(self); crowd = Crowd.new(); add_child(crowd); crowd.setup(self); clando = Clando.new(); clando.setup(self); tr = Traffic.new(); add_child(tr); tr.setup(self); sky = Weather.new(); add_child(sky); sky.setup(self); gear = Gear.new(); add_child(gear); gear.setup(self); shops = W.shops; jobs = Jobs.new(); add_child(jobs); jobs.setup(self)
	var r2 := RandomNumberGenerator.new(); r2.seed = 11
	if W is Motorway: W.entered.connect(func(q: int): hud.ttl = [Motorway.Z[q][0],G.tr3(Motorway.Z[q][1]),4.0]; G.snd("ding",0.5))
	if W is GeoWorld: W.streamed.connect(_streamed); for k in W.chunks: _streamed(k,W.chunks[k].park)
	for p in W.parked:
		if r2.randf() < 0.62: continue
		_park(p,r2,null); W.add_circ(p[0].x,p[0].z-1.1,0.95); W.add_circ(p[0].x,p[0].z+1.1,0.95)
	var r3 := RandomNumberGenerator.new(); r3.seed = hash(W.id)+5
	for k in 20: var p := W.road_point(r3,W.spawn,60,2600 if W.geo else 700); gems.append([Vector3(p.x+r3.randf_range(-2,2),W.ground(p.x,p.z)+1.1,p.z),null])
func _park(p: Array, r: RandomNumberGenerator, key) -> void: var q: String = ["nour","atlas","golf","djurdjura","symbol","wahrani","logan","scooter","clio","p208","p301","ibiza","accent","hilux","picanto","doblo","cclass","f500","vespa","symbol","logan","clio4","golf7","fiesta","qashqai","ranger","liberty","cb","golf2","pksedan","pkhatch","pkcompact","pkwagon","pkoff","pkvan","pksuv"][r.randi()%36]; parks.append([p,q,G.PAINT[r.randi()%8],null,key])
func _streamed(k: Vector2i, park: Array) -> void:
	for i in range(parks.size()-1,-1,-1):
		var q = parks[i][4]; if q == null or q == k or not W.chunks.has(q): if parks[i][3] != null: _unpark(parks[i])
		if q == null or q == k or not W.chunks.has(q): parks.remove_at(i)
	var r := RandomNumberGenerator.new(); r.seed = hash(k); for p in park: _park(p,r,k)
func _loop(n: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new(); var s: AudioStreamWAV = load("res://snd/%s.wav"%n).duplicate(); s.loop_mode = AudioStreamWAV.LOOP_FORWARD; s.loop_end = int(s.get_length()*s.mix_rate); p.stream = s; p.volume_db = -80; add_child(p); p.play(); return p
func refresh() -> void:
	var o: Dictionary = G.s.own[G.s.car]; tune = o.get("t",[0,0,0,0,0]); spec = G.car(G.s.car).duplicate(); spec.v = spec.v*(1.0+0.04*tune[0]); spec.a = spec.a*(1.0+0.10*tune[0]); spec.b = spec.b*(1.0+0.12*tune[1]); spec.g = spec.g*(1.0+0.05*tune[2])*[1.0,1.05,1.11,0.99][int(tune[4]) if tune.size() > 4 else 0]; man = bool(G.s.man) and spec.eng != "sc"; eng.man = man; tank = float(G.s.fuel.get(G.s.car,100.0)); car.setup(G.s.car,G.PAINT[int(o.c)],int(o.w),int(o.s),int(o.p)); car.tune(tune); car.cabin(); plk = G.look(G.s.look); me.setup(plk); if gear: gear.held = "?"; gear.show_held()
	eng.setup(spec.eng,spec.v,float(spec.get("ep",1.0))); drv = null; seats.resize(nseats())
	for s in seats: if s != null and s.k == "npc": s.h = null
	car.mat.set_shader_parameter("dirt",float(G.s.own[G.s.car].get("dt",0.0))); rig.refresh(); Net.push_info()
func place_car(p: Vector3, y: float) -> void:
	pos = p; pos.y = W.ground(p.x,p.z); yaw = y; vel = Vector3.ZERO; vy = 0; st = 0; cy = pos.y; wh = 0; slip = 0; dscore = 0; cpos = pos+Vector3(sin(y),0.35,cos(y))*7; _apply_car(0.0); rig.moved(); me.visible = not driving
func fwd(y: float) -> Vector3: return Vector3(-sin(y),0,-cos(y))
# ------------------------------------------------------------ menu poses
func pose_menu() -> void:
	active = false; hud.visible = false; eng.mute(); skid.volume_db = -80; driving = true; leave_ride(); var p := Vector3(-3.6,0.02,-52); if W.P.get("small",false): p = Vector3(-3.6,0.02,-110)
	if W.geo or W is Motorway: p = W.spawn
	for t in traffic: t.n.visible = false
	for c in police.cars: c.n.visible = false
	for q in crowd.peds: q.n.visible = false
	var y0 := 0.0 if not W.geo and not W is Motorway else W.spawn_yaw+PI; place_car(p,0.75+y0); car.set_rider(null); for q in near: q.volume_db = -80
	var B := Basis(Vector3.UP,y0); me.visible = true; hp = p+B*Vector3(1.75,0,-1.0); me.position = Vector3(hp.x,W.ground(hp.x,hp.z),hp.z); me.rotation = Vector3(0,0.12+y0,0); look_menu(B*Vector3(1.5,1.35,-8.2),B*Vector3(0.0,1.75,0)); beacon.visible = false
func look_menu(off: Vector3, aim: Vector3) -> void: var o := pos; cam.fov = 50; cam.look_at_from_position(o+off,o+aim)
func start() -> void:
	active = true; driving = true; seat = -1; out = 0; fall = 0; me.visible = false; hud.visible = true; police.clear(); place_car(W.spawn,W.spawn_yaw); _ignite(); for t in traffic: t.n.visible = t.on
	_parkvis(true)
	if W.id != "dz" and not G.s.cities.has(W.id): G.s.cities.append(W.id); G.save()
	if not G.s.drv.has(G.s.car): G.s.drv.append(G.s.car)
	if not G.s.dc.has(W.id): G.s.dc.append(W.id)
	jobs.restore()
func _ignite() -> void: eon = false; eT = 0.75 if not car.heavy else 1.1; G.snd("start_bike" if car.bike else "start_car",0.7,1.0 if not car.heavy else 0.62)
func engine() -> void:
	if eon: eon = false; eng.mute(); G.snd("click" if car.bike else "stop_car",0.8,0.5 if car.bike else 1.0)
	else: _ignite()
func unstuck() -> void:
	if seat >= 0: return
	if ms == "race" and rpath.size() > 2: driving = true; me.visible = false; fall = 0; var i := mini(ridx,rpath.size()-3); var v := rpath[i+2]-rpath[i]; place_car(rpath[i],atan2(-v.x,-v.z)); G.snd("click"); return
	var p := me_pos(); var e := W.near_edge(p,300.0); driving = true; me.visible = false; fall = 0; if e.is_empty(): place_car(W.spawn,W.spawn_yaw); G.snd("click"); return
	var d: Vector2 = e.dir; var r: Vector2 = Vector2(-d.y,d.x)*(e.hw*0.45 if e.e < 0 or not W.eone(e.e) or W.edual(e.e) else 0.0); place_car(Vector3(e.p.x+r.x,0,e.p.y+r.y),atan2(-d.x,-d.y)); if not eon: _ignite()
	G.snd("click")
# ------------------------------------------------------------ frame
func _physics_process(dt: float) -> void:
	W.tick(me_pos())
	if not active:
		me.animate(dt,0,0); sky.tick(dt); return
	dt = minf(dt,0.05); var frozen := count > 0.0
	car.set_rider(plk if driving else null); _nearsnd(dt); _status(dt)
	if driving and car.op and car.op.on and vel.length() > 1.5 and not car.heavy: car.op.shut_all()
	rig.tick(dt); if out > 0: _camera(dt)
	elif seat >= 0: _passenger(dt)
	elif driving: _drive(dt,frozen)
	else: _walk(dt)
	gear.tick(dt); zz.tick(self,dt); if W is Motorway: W.life.tick(self,dt)
	if shops: shops.tick(self)
	if W.depots: W.depots.tick(self,dt)
	tr.tick(dt); clando.tick(dt); crowd.tick(dt); police.tick(dt); fx.tick(dt); sky.tick(dt); _seatvis(); if out <= 0: _mission(dt); jobs.tick(dt); _camera(dt)
	_remote(dt); _parkvis(); _world(dt); _bubbles(); plc.tick(dt,self)
	netT += dt; if netT > 0.066: netT = 0; Net.send_state([pos if driving else hp,yaw if driving else hyaw,driving,vel.dot(fwd(yaw)) if driving else hspd,6 if out > 0 or fall > 0 else emote,pos,yaw,ride_id if seat >= 0 else 0,maxi(seat,0),(1 if lights() else 0)|(2 if burn or absf(slip) > 0.25 else 0)|(4 if police.heat > 0.0 else 0),wh,0 if item == "" or driving or seat >= 0 else Gear.ids().find(item)+1,G.region,rig.tl.yaw if rig.tl else yaw,RigNet.flags(self) if driving else 16]); netR -= 1; if netR <= 0 and Net.active: netR = 8; Net.push_rig(RigNet.mine(self))
	saveT += dt; if saveT > 15: saveT = 0; G.save()
func lights() -> bool: return lit == 1 or lit == 2 and sky.night > 0.35
func _status(dt: float) -> void:
	if eT > 0: eT -= dt; if eT <= 0: eon = true
	limp = maxf(0,limp-dt); hurtT = maxf(0,hurtT-dt); hop = maxf(0,hop-dt); flash = maxf(0,flash-dt); if life < 100 and life > 0 and hurtT <= 0: life = minf(100,life+dt*1.2)
	var on := lights() and (driving and eon) or flash > 0 and fmod(flash,0.3) > 0.15; car.lamp.set_shader_parameter("lights",1.0 if on or sky.night < 0.35 and lit == 2 else 0.0); head.light_energy = 75.0*sky.night if on and driving else 0.0; torch.light_energy = 9.0 if item == "torch" and not driving else 0.0
	if out > 0:
		out -= dt; me.visible = true; me.position = hp; me.animate(dt,0,6)
		if out <= 0: respawn()
	if fall > 0:
		fall -= dt; if fall <= 0: me.rotation = Vector3(0,hyaw,0)
	head.global_transform = car.global_transform*Transform3D(Basis(Vector3.RIGHT,-0.09),Vector3(0,1.0,-1.6)); torch.global_transform = me.global_transform*Transform3D(Basis(Vector3.RIGHT,-0.05),Vector3(0.2,1.3,-0.35)); chatT -= dt; if driving and car.op and car.op.on and vel.length() > 1.5 and not car.heavy: car.op.shut_all()
	if chatT < 0:
		chatT = rng.randf_range(11,19); var c := seats.filter(func(s): return s != null and s.k == "npc"); if c.size() > 0 and driving: var s: Dictionary = c[rng.randi()%c.size()]; say({"seat":s,"p":pos},"chat",2.3)
func hurt(a: float) -> void: # races are never lost by fainting
	if out > 0 or a <= 0: return
	if item == "shield" and not driving: a *= 0.35; G.snd("thud",0.6,1.7)
	life = maxf(0.0 if ms != "race" else 10.0,life-a*(1.0 if ms != "race" else 0.4)); hurtT = 6.0; hud.flash = minf(1.0,a/30.0); if a > 12: limp = 8.0
	if life <= 0:
		out = 12.0; G.snd("thud",0.8); police.clear(); clear_mission(); if driving: driving = false; var f := fwd(yaw); hp = pos+Vector3(f.z,0,-f.x)*1.8; hp.y = W.ground(hp.x,hp.z,pos.y+0.5); vel = Vector3.ZERO; eon = false; eng.mute()
		me.visible = true; me.position = hp; me.animate(0.016,0,6); toast(G.t("fainted")); look = Vector2(yaw,0.2)
func revive() -> void: if out > 0: out = 0; life = 45; me.rotation.x = 0; toast(G.t("revived"))
func respawn() -> void:
	life = 100; out = 0; var b := W.spawn; var bd := 1e12; if W is GeoWorld: for q in W.places: if q[2] == "hosp": var d := Vector2(q[3]-hp.x,q[4]-hp.z).length(); if d < bd and d < 6000: bd = d; b = Vector3(q[3],0,q[4])
	hp = b; hud.black = 1.0; if W is GeoWorld: await W.warm(b)
	unstuck(); toast(G.t("hospital"))
func arrested(l: int) -> void:
	var fine := mini(300*l,int(G.s.coins)); G.s.coins -= fine; police.clear(); clear_mission(); hud.black = 1.0; toast(G.t("arrested")+"  -"+G.money(fine)); unstuck()
func heal(a: float) -> void: life = minf(100,life+a); limp = 0; G.snd("coin",0.6,1.3)
func crime(a: float) -> void: police.crime(a)
func use(k: String) -> void: gear.use(k)
func safe() -> bool: return W is GeoWorld and W.places.any(func(q): return q[2] in ["hosp","mosque","police"] and absf(q[3]-hp.x) < 60 and absf(q[4]-hp.z) < 60)
func shoot() -> void:
	if item != "paint" or driving or seat >= 0 or hurtT > 5.8 and false: return
	if safe(): toast(G.t("safezone")); return
	if int(G.s.items.paint) <= 0: toast(G.t("noammo")); return
	G.s.items.paint -= 1; G.snd("pop",0.6,1.6); var f := -cam.global_basis.z; hyaw = atan2(-f.x,-f.z); var from := hp+Vector3(0,1.4,0); var q := crowd.shot(from,f); fx.paint(from,f,q); gear.share("splat",[from.x,from.y,from.z,f.x,f.y,f.z])
	if not q.is_empty(): q.st = "flee"; q.t = 7.0; q.f = Vector3(f.x,0,f.z).normalized(); say(q,"horn_ped",1.95); crime(0.5)
func _drive(dt: float, frozen: bool) -> void:
	var i := hud.inp; var thr: float = i.gas; var brk: float = i.brake; if G.s.auto and brk < 0.1 and i.drift < 0.5: thr = maxf(thr,1.0)
	if frozen: thr = 0; brk = 0; vel = Vector3.ZERO
	if not eon: thr = 0.0
	var big := car.heavy; if rig.park or big and car.op and car.spec.kind == "bus" and car.op.any_open(): if thr > 0.3 and rig.pushed <= 0: rig.pushed = 1.2; G.snd("buzz",0.4); toast(G.t("parkon" if rig.park else "doorson"))
	if rig.park or big and car.op and car.spec.kind == "bus" and car.op.any_open(): thr = 0.0; brk = maxf(brk,1.0) if vel.dot(fwd(yaw)) > 0.3 else 0.0; if vel.length() < 0.4: vel = Vector3.ZERO
	var mode := int(G.s.cm); var sens: float = G.s.sens; if mode == 0 or absf(i.steer) in [0.0,1.0]: st = move_toward(st,i.steer,dt*(4.2 if absf(i.steer) > 0.05 else 6.5)*sens*(0.55 if big else 1.0))
	else: st = lerpf(st,i.steer,1.0-exp(-14.0*dt))
	var f := fwd(yaw); var r := Vector3(-f.z,0,f.x); var vf := vel.dot(f); var vl := vel.dot(r); var vm: float = spec.v/3.6; var h := W.ground(pos.x,pos.z,pos.y); var air := pos.y > h+0.25; var off := not W.on_road(pos.x,pos.z) and not W.in_city(pos.x,pos.z); var rough := (0.85 if G.s.car in G.ROUGH else 0.5) if off else 1.0; var kg: float = spec.get("kg",1200); var pax := 0; for q in seats: if q != null: pax += 1
	var ty := int(tune[4]) if tune.size() > 4 else 0; var load := kg/(kg+75.0*pax)*eng.pull(vf)*rig.k_acc(); var hv := pow(1250.0/clampf(kg if not car.bike else 1250.0,700,2600),0.35); if tank <= 0.0 and G.s.fuelon: vm = minf(vm,11.0)
	var bike := car.bike
	var hb: bool = i.hand > 0.5; var db: bool = i.drift > 0.5 and not bike and not big; var dr: String = spec.get("dr","fwd"); burn = false; var wet: float = sky.rain*[1.0,1.1,1.7,0.35][ty]
	_nitro(dt,i.nos > 0.5 and not frozen,thr,vf,air); var na := 1.0; if nos_on: vm *= 1.13; na = 1.75
	if not air:
		if thr > 0.3 and (brk > 0.3 or db and hb) and absf(vf) < 5.0 and not bike and not big and not frozen: burn = true; vf = move_toward(vf,0.0,5*dt); yaw -= st*(1.7 if dr != "fwd" else 0.7)*dt
		else:
			if thr > 0.05: vf += spec.a*na*load*thr*maxf(0.0,1.0-pow(maxf(vf,0)/(vm*rough),2.2))*dt*(1.0 if vf >= 0 else 2.2)*(0.80 if absf(slip) > 0.3 else 1.0)
			if brk > 0.05: vf = maxf(vf-spec.b*rig.k_brk()*(1.0-0.3*wet)*brk*dt,0.0) if vf > (0.6 if not big else 0.15) else maxf(vf-(5.5 if not big else 1.8)*brk*dt,-10.0 if not big else -4.0) if not rig.park else 0.0
		if thr < 0.05 and brk < 0.05: vf = move_toward(vf,0.0,(1.6+absf(vf)*0.03)*dt*(1.0 if not big else 0.42))
		if vf > vm*rough: vf = move_toward(vf,vm*rough,14*dt)
		var hf := W.ground(pos.x+f.x*2,pos.z+f.z*2,pos.y); vf -= clampf((hf-h)/2.0,-0.6,0.6)*(4.5 if not big else 5.5)*dt if not (big and absf(vf) < 0.3 and thr < 0.05) else 0.0
		var sp := absf(vf); var ld := (hb or db) and sp > 4.0 and not big; if not ld and absf(slip) > 0.22 and thr > 0.5 and dr != "fwd" and absf(st) > 0.25 and not big: ld = true
		drift = move_toward(drift,1.0 if ld else 0.0,dt*(6.0 if ld else 2.2)); var g: float = spec.g*(1.0 if not off else 0.75)*(1.0-0.28*wet); var rate := vf/(2.65 if not big else rig.wb())*tan(st*(lerpf(0.58,0.16,clampf(sp/38.0,0,1)) if not big else lerpf(0.80,0.10,sqrt(clampf(sp/27.0,0,1))))); var cap := (g*1.55+2.0)/maxf(sp,2.5)
		var spin := st*clampf(sp/9.0,0,1)*(1.15 if db else 0.75)*signf(vf); if G.s.assist and absf(slip) > 0.55 and signf(slip) != signf(st): spin *= clampf(1.9-absf(slip)*1.6,0.0,1.0)
		var want := clampf(rate,-cap,cap)+spin*drift*(0.72 if bike else 1.0); if G.s.assist and signf(slip) != signf(want) and absf(slip) > 0.5: want *= clampf(1.0-(absf(slip)-0.5)*2.0,0.0,1.0)
		yr = lerpf(yr,want,1.0-exp(-(16.0-9.0*drift)*hv*dt)); if big: var piv: float = car.spec.zr; pos -= fwd(yaw)*piv; pos += fwd(yaw-yr*dt)*piv
		yaw -= yr*dt; if hb: vf = move_toward(vf,0,(3.2 if not bike else 5.0)*dt)
		vel = f*vf+r*vl; f = fwd(yaw); r = Vector3(-f.z,0,f.x); vf = vel.dot(f); vl = vel.dot(r); var lost := g*(1.75+absf(vl)*0.12)*dt*lerpf(1.0,0.26 if db else 0.33,drift); var nl := move_toward(vl,0,lost); if drift > 0.3 and thr > 0.3: vf += absf(vl-nl)*0.62*signf(vf)
		vl = nl; vel = f*vf+r*vl
	slip = atan2(vl,maxf(absf(vf),3.0)) if absf(vf)+absf(vl) > 4 else 0.0; _score(dt,air)
	if bike: _wheelie(dt,i.whe > 0.5,thr,brk,vf,air); if not driving: return
	_burn(dt,thr,vf)
	var o := pos; pos += vel*dt
	# obstacles: two circles + moving cars
	var CR := 0.48 if car.bike else 0.95 if not big else 1.2; var OF := [car.spec.L*0.5-CR,-car.spec.L*0.5+CR] if not big else rig.offs(); var push := Vector2.ZERO; var hl: float = car.spec.L*0.5-CR; var hitc = null
	for s in OF: var q: Vector3 = pos+f*s; push += W.resolve(q.x,q.z,CR,pos.y)
	for c in _others(): 
		for s in OF:
			for s2 in [1.0,-1.0]:
				var q: Vector3 = pos+f*s; var a: Vector3 = c[0]+c[1]*1.25*s2; var d := Vector2(q.x-a.x,q.z-a.z); var l := d.length()
				if l < 0.95+CR and absf(c[0].y-pos.y) < 3 and l > 0.01: push += d/l*(0.95+CR-l)*0.5; hitc = c[2] if c.size() > 2 else null
	if push.length() > 0.0005:
		pos.x += push.x; pos.z += push.y; var n := Vector3(push.x,0,push.y).normalized(); var into := vel.dot(n)
		if into < 0:
			vel -= n*into*1.25; vel *= 1.0-minf(0.35,-into*0.03)*clampf(1300.0/kg,0.6,1.5)
			if into < -3.5 and bump <= 0:
				G.snd("crash",minf(1,-into/16)); bump = 0.4; shake = minf(0.5,-into*0.03); dscore = 0; if into < -12: Input.vibrate_handheld(60)
				rig.hit(-into); if into < -9: hurt((-into-9)*(2.2 if not bike else 4.5))
				if bike and into < -8 and out <= 0: tumble()
				if hitc is Dictionary: if hitc.get("kind","") == "police": crime(1.0)
				if hitc is Dictionary: if hitc.get("kind","") == "car": tr.bumped(hitc,-into); crime((0.12 if into > -8 else 0.45)*(0.3 if W is Motorway else 1.0))
	if not driving: return
	rig.drive(dt,vf,yr,thr,brk); bump -= dt; pos = W.inside(pos); h = W.ground(pos.x,pos.z,pos.y); var pr := pos.y+vy*dt-9*dt*dt
	if pr > h+0.03 and pos.y > o.y-9: pos.y = pr; vy -= 18*dt
	else: if vy < -7: shake = 0.25; G.snd("crash",0.3,0.7); if vy < -13: hurt((-vy-13)*3.0)
	if pos.y <= h or pr <= h+0.03: vy = clampf((h-o.y)/dt,-10,9) if absf(h-o.y) > 0.1601 or not W.in_city(pos.x,pos.z) else 0.0; pos.y = h
	if W.P.sea and pos.y < (-0.9 if W.geo else -1.9) or pos.y < -30: unstuck(); return
	if car.position.distance_to(pos) < 20: G.s.km += pos.distance_to(o)/1000.0*W.scale_km; G.s.dk += pos.distance_to(o)/1000.0; _dirt(pos.distance_to(o))
	G.s.vmax = maxf(G.s.vmax,absf(vf)*3.6); _apply_car(dt); car.animate(dt,vf if not burn else 22.0 if dr != "fwd" else 0.0,-st*(0.5 if not big else 0.72),brk > 0.1 or rig.park)
	if eon: eng.update(dt,vf if not burn else 14.0,hud.inp.gas if frozen else thr,not air)
	else: eng.mute()
	var sl := clampf((absf(vl)-2.2)/6,0,1)*(0.0 if air else 1.0); if burn: sl = 0.8
	if hb and absf(vf) > 6: sl = maxf(sl,0.35)
	skid.volume_db = linear_to_db(maxf(0.0001,G.s.sfx*sl*0.5))
# nitrous oxide: a bottle of about five seconds. It fills by itself slowly, faster in a drift or a clean overtake, and at the pump
var nos := 1.0; var nos_on := false; var nosp: AudioStreamPlayer
func _tell(k: String, v) -> void: for id in Net.peers: Net.send(id,k,v)
func can_nos() -> bool: return car != null and not car.heavy and spec.get("eng","") != "sc"
func _nitro(dt: float, want: bool, thr: float, vf: float, air: bool) -> void:
	var was := nos_on; nos_on = want and can_nos() and eon and thr > 0.3 and vf > 3.0 and not air and nos > (0.0 if was else 0.08)
	if nos_on: nos = maxf(0.0,nos-dt/5.0); tank = maxf(0.0,tank-dt*0.06)
	else: nos = minf(1.0,nos+dt*(1.0/50.0+(absf(slip)*0.14 if absf(slip) > 0.2 and absf(vf) > 6.5 else 0.0)))
	if nos_on != was: car.jet(nos_on); _tell("nit",1 if nos_on else 0); if nos_on: G.snd("swish",0.8,0.7); shake = maxf(shake,0.12)
	if nosp == null: nosp = AudioStreamPlayer.new(); nosp.stream = EngineSnd.loop("nos"); nosp.volume_db = -80; add_child(nosp)
	if nos_on and not nosp.playing: nosp.play()
	elif not nos_on and nosp.playing: nosp.stop()
	nosp.volume_db = linear_to_db(maxf(0.0001,G.s.sfx*0.55))
func _score(dt: float, air: bool) -> void:
	var v := vel.length()
	if absf(slip) > 0.2 and v > 6.5 and not air: dscore += absf(slip)*v*dt*14.0; dhold = 1.1
	else: dhold -= dt; if dhold <= 0 and dscore > 0: _bank()
func _bank() -> void:
	if dscore >= 60: var p := int(dscore); dsum += p; G.s.dbest = maxi(int(G.s.dbest),p); if ms == "": G.earn(p/20,p/60)
	if dscore >= 60: hud.pop = [G.t("driftpts")+"  +%d"%int(dscore),1.8]
	dscore = 0
func _burn(dt: float, thr: float, vf: float) -> void: # fuel: a full tank lasts about 90 km of game road, less with a big engine
	if not G.s.fuelon or not eon: return
	var was := tank; tank = maxf(0.0,tank-dt*(0.006+absf(vf)*minf(W.scale_km,3.0)*(0.35+thr*0.9)*sqrt(float(spec.get("hp",100))/110.0)/900.0/(1.0 if not car.heavy else 2.4)*(1.0+rig.load_t()/40000.0))); if was > 12.0 and tank <= 12.0 or was > 0.0 and tank <= 0.0: toast(G.t("lowfuel"))
	fuelT += dt; if fuelT > 3.0: fuelT = 0.0; G.s.fuel[G.s.car] = tank
func at_pump() -> bool:
	if vel.length() > 3.0 or tank > 96.0 or not driving: return false
	for q in W.pumps(): if Vector2(q.x-pos.x,q.z-pos.z).length() < (17.0 if not car.heavy else 24.0): return true
	return false
func refuel(depot := false) -> void:
	if not at_pump() and not depot or not G.pay(int((100.0-tank)*0.9)): return
	tank = 100.0; nos = 1.0; G.s.fuel[G.s.car] = 100.0; G.snd("gas",0.9); toast(G.t("filled")); G.save()
func _wheelie(dt: float, hold: bool, thr: float, brk: float, vf: float, air: bool) -> void:
	if wh < 0.0 or hold and brk > 0.3 and vf > 5.0 and wh < 0.15: _stoppie(dt,hold and brk > 0.3,vf,air); return
	if hold and vf > 2.5 and thr > 0.2: wh += dt*(1.5+thr*0.9)*clampf(1.35-wh*0.75,0.25,1.2)
	else: wh = move_toward(wh,0.0,dt*(1.5+brk*2.5)*(0.6+wh))
	if wh > 0.35: dtot += dt*vf; hud.whel = dtot
	elif dtot > 0: if dtot > 25: G.earn(int(dtot/4),int(dtot/12)); hud.pop = [G.t("wheelie")+"  %d "%int(dtot)+G.t("m"),1.8]
	if wh <= 0.35: dtot = 0.0
	if wh > 1.22 and not air: tumble(); hurt(12)
func _stoppie(dt: float, hold: bool, vf: float, air: bool) -> void: # front brake and body weight forward: the back wheel leaves the ground
	if hold and vf > 1.5: wh = minf(wh,0.0)-dt*(0.95+wh*0.35)
	else: wh = move_toward(wh,0.0,dt*(1.2+absf(wh)))
	if wh < -0.18: stp += dt*maxf(vf,0); hud.whel = stp
	elif stp > 0 and wh > -0.05: if stp > 6: G.earn(int(stp*2),int(stp/2)); hud.pop = [G.t("stoppie")+"  %d "%int(stp)+G.t("m"),1.8]
	if wh > -0.05 and not hold: stp = 0.0; wh = 0.0
	if wh < -1.0 and not air: tumble(); hurt(14)
func tumble() -> void: # thrown off the bike
	driving = false; var f := fwd(yaw); hp = pos+f*1.6+Vector3(f.z,0,-f.x)*0.7; hp.y = W.ground(hp.x,hp.z,pos.y+0.5); hyaw = yaw; hspd = 0; fall = 2.6; wh = 0; vel = Vector3.ZERO; me.visible = true; look = Vector2(yaw,0.1); G.snd("thud",1.0); emote = 0; for k in range(1,seats.size()): if seats[k] != null: unboard(k)
func jump() -> void:
	if driving and hop <= 0 and pos.y <= W.ground(pos.x,pos.z,pos.y)+0.1: hop = 1.6; vy = 6.2; pos.y += 0.06; G.snd("shift",0.6,0.7)
func _apply_car(dt: float) -> void:
	var f := fwd(yaw); var r := Vector3(-f.z,0,f.x); var e := 1.4 if not car.heavy else minf(rig.wb()*0.5,3.0); var a := W.ground(pos.x+f.x*e,pos.z+f.z*e,pos.y); var b := W.ground(pos.x-f.x*e,pos.z-f.z*e,pos.y); var c := W.ground(pos.x+r.x*0.8,pos.z+r.z*0.8,pos.y); var d := W.ground(pos.x-r.x*0.8,pos.z-r.z*0.8,pos.y); var n := ((r*1.6+Vector3.UP*(c-d)).cross(f*e*2.0+Vector3.UP*(a-b))).normalized(); if n.y < 0.35 or pos.y > W.ground(pos.x,pos.z,pos.y)+0.3: n = up
	up = up.lerp(n,1.0-exp(-10*dt) if dt > 0 else 1.0).normalized(); cy = lerpf(cy,pos.y,1.0-exp(-22*dt)) if dt > 0 and absf(cy-pos.y) < 0.5 else pos.y; if car.heavy and absf((a+b)*0.5-pos.y) < 1.2: cy = lerpf(cy,(a+b)*0.5,1.0-exp(-22*dt) if dt > 0 else 1.0)
	var z := -(f-up*f.dot(up)).normalized(); var vl := vel.dot(r); car.transform = Transform3D(Basis(up.cross(z),up,z),Vector3(pos.x,cy,pos.z))
	if car.bike: car.body.rotation.z = lerpf(car.body.rotation.z,clampf(-atan(vel.dot(f)*yr/9.8),-0.68,0.68) if driving and active else 0.14,1-exp(-7*dt) if dt > 0 else 1.0)
	elif car.heavy: car.body.rotation.z = lerpf(car.body.rotation.z,clampf(-rig.ay*0.0085*(1.0+minf(rig.kg/16000.0,1.2)),-0.09,0.09),0.10)
	else: var tl: float = car.spec.H/1.45; tl *= tl; car.body.rotation.z = lerpf(car.body.rotation.z,clampf(-st*absf(vel.length())*0.0016*tl-vl*0.004*tl,-0.10,0.10),0.15)
	if car.bike: var pv := Vector3(0,car.spec.R2,car.spec.zr) if wh >= 0 else Vector3(0,car.spec.R,car.spec.zf); car.body.rotation.x = wh; car.body.position = pv-Basis(Vector3.RIGHT,wh)*pv
	else: car.body.position.y = car.lower; var ac := clampf((vel.dot(f)-get_meta("lv",0.0))/maxf(dt,0.001)/60.0,-0.35,0.25) if dt > 0 else 0.0; set_meta("lv",vel.dot(f)); car.body.rotation.x = lerpf(car.body.rotation.x,ac*(0.12 if not car.heavy else 0.06),0.12)
func _dirt(m: float) -> void: # dust off the road, mud in the rain; washed at the depots
	var d: float = float(G.s.own[G.s.car].get("dt",0.0)); d = minf(1.0,d+m/9000.0*(1.0+2.0*sky.rain if sky else 1.0)*(1.0 if W.on_road(pos.x,pos.z) else 5.0)); G.s.own[G.s.car].dt = d; car.mat.set_shader_parameter("dirt",d)
func wash() -> void: G.s.own[G.s.car].dt = 0.0; car.mat.set_shader_parameter("dirt",0.0); G.snd("gas",0.8,1.6); toast(tr3x("المركبة نظيفة","Véhicule propre","Clean vehicle"))
func _others() -> Array:
	var o := []; var rr := 100.0 if not car.heavy else 625.0; for t in traffic: if t.on and t.p.distance_squared_to(pos) < maxf(rr,400.0):
		if t.n.heavy or t.has("tl"): for q in tr.body(t): o.append([q,t.d,t])
		else: o.append([t.p,t.d,t])
	for c in police.cars: if c.on and c.p.distance_squared_to(pos) < rr: o.append([c.p,c.d,c])
	for v in rivals: if v.p.distance_squared_to(pos) < rr: o.append([v.p,v.d])
	for k in remotes: var q: Dictionary = remotes[k]; if q.car.visible: for e in RigNet.solid(q): if e.distance_squared_to(pos) < rr: o.append([e,-q.car.basis.z])
	return o.filter(func(q): return absf(q[0].y-pos.y) < 3.0)
func _walk(dt: float) -> void:
	eng.mute(); skid.volume_db = -80; car.animate(dt,0,0,false); if car.bike: car.body.position = Vector3.ZERO; car.body.rotation = Vector3(0,0,0.14 if fall <= 0 else 1.35)
	if fall > 0: me.position = hp; me.rotation = Vector3(0,hyaw,0); me.animate(dt,0,6 if fall > 0.8 else 9); return
	var i := hud.inp; var mv := Vector2(i.jx,i.jy); var run: bool = i.run > 0.5 and limp <= 0
	if emo_t > 0: emo_t -= dt; if emo_t <= 0 and emote == 2: emote = 0
	if emote >= 20 and me.clip != "" and me.ct >= Human.mlen(me.clip)-0.001 and int(Human.MV.c[me.clip].l) == 0 and emo_t <= 0: end_move()
	if mv.length() > 0.15:
		emote = 0; var ca := look.x; var want := Vector3(mv.x*cos(ca)+mv.y*sin(ca),0,-mv.x*sin(ca)+mv.y*cos(ca)); hyaw = lerp_angle(hyaw,atan2(-want.x,-want.z),1-exp(-11*dt)); hspd = move_toward(hspd,(5.6 if run else (2.0 if limp <= 0 else 1.2))*clampf(mv.length(),0.4,1),dt*12)
	else: hspd = move_toward(hspd,0,dt*14)
	hp += fwd(hyaw)*hspd*dt; var p := W.resolve(hp.x,hp.z,0.34,hp.y); hp.x += p.x; hp.z += p.y; var cf := fwd(yaw)
	if not car.heavy: for s in [-1.2,0.0,1.2]: var q: Vector3 = pos+cf*s; var d := Vector2(hp.x-q.x,hp.z-q.z); if d.length() < 1.2 and d.length() > 0.01: d = d.normalized()*(1.2-d.length()); hp.x += d.x; hp.z += d.y
	for b in rig.boxes(): var l: Vector3 = b[0].affine_inverse()*hp; if absf(l.x) < b[1] and l.z > b[2] and l.z < b[3]: l.x = b[1]*signf(l.x) if b[1]-absf(l.x) < minf(l.z-b[2],b[3]-l.z) else l.x; l.z = l.z if absf(l.x) >= b[1] else b[2] if l.z-b[2] < b[3]-l.z else b[3]; var g: Vector3 = b[0]*l; hp.x = g.x; hp.z = g.z
	for t in traffic: if t.on and t.p.distance_squared_to(hp) < 9: var d: Vector3 = hp-t.p; d.y = 0; if d.length() < 1.5 and t.v > 3 and hurtT < 5: hurt(t.v*3.0); hp += t.d*1.5+d.normalized(); fall = 2.0 if item != "shield" or t.v > 9 else 0.0; t.halt = 4.0; G.snd("thud",1.0)
	var h := W.ground(hp.x,hp.z,hp.y); if shops: h = shops.floor_at(hp,h)
	if hp.y-h > 4.5 and hp.y-h < 40: hurt((hp.y-h-4.0)*9.0)
	hp.y = lerpf(hp.y,h,1-exp(-16*dt)) if absf(h-hp.y) < 1.5 else h
	if W.P.sea and h < (-0.9 if W.geo else -1.9) or h < -40: hp = pos+Vector3(1.8,0,0)
	me.position = hp; me.rotation = Vector3(0,hyaw,0); me.animate(dt,hspd,emote if emote > 0 else me.hold_mode)
# ------------------------------------------------------------ getting in and out, seats
func door_at() -> Vector3: # beside the driver's door
	if not car.heavy: return pos
	var d: Array = car.spec.drs[0]; var x: float = -car.spec.W*0.5-0.75 if car.spec.kind != "bus" else car.spec.W*0.5+0.9; return pos-fwd(yaw)*(d[1]+0.5)+Vector3(cos(yaw),0,-sin(yaw))*x
func can_enter() -> bool: return seat < 0 and not driving and fall <= 0 and hp.distance_to(door_at()) < (4.2 if not car.heavy else 3.2)
func toggle_car() -> void:
	if out > 0 or fall > 0: return
	if seat >= 0: leave_ride(); return
	if driving:
		if vel.length() > 3: return
		if ms == "race": return
		driving = false; vel = Vector3.ZERO; var f := fwd(yaw); hp = pos+Vector3(f.z,0,-f.x)*(1.05 if car.bike else 1.75) if not car.heavy else door_at(); var p := W.resolve(hp.x,hp.z,0.34,hp.y); hp.x += p.x; hp.z += p.y; hp.y = W.ground(hp.x,hp.z,hp.y); hyaw = yaw; hspd = 0; me.visible = true; emote = 0; look = Vector2(yaw,0.0); eon = false; G.snd("door",0.9); _door(0)
	elif can_enter():
		if locked: G.snd("alarm",0.8); flash = 1.2; toast(G.t("carlocked")); return
		driving = true; me.visible = false; look = Vector2.ZERO; G.snd("door",0.9); _door(0); if G.s.autoeng: _ignite()
func _door(k: int) -> void: # the door of seat k opens and closes behind the person
	if car.op: car.op.swing([1,2,3,4][k] if car.op.has([1,2,3,4][k]) else [1,2,1,2][k],0.75)
func lid() -> int: # bonnet or boot within reach on foot: 5, 6 or 0
	if driving or seat >= 0 or car.op == null or out > 0 or fall > 0: return 0
	var l: Vector3 = car.body.global_transform.affine_inverse()*hp; var hl: float = car.spec.L*0.5
	if absf(l.x) > 1.6 or absf(l.z) < hl-0.9 or absf(l.z) > hl+1.5: return 0
	var k := 5 if l.z < 0 else 6; return k if car.op.has(k) else 0
func use_lid() -> void:
	var k := lid(); if k == 0: return
	if locked: G.snd("alarm",0.8); flash = 1.2; toast(G.t("carlocked")); return
	if car.op.is_open(k): car.op.shut(k); G.snd("thud",0.7,1.2)
	else: car.op.swing(k); G.snd("trunk",0.9)
func key() -> void: # remote control: works within 30 m
	if hp.distance_to(pos) > 30: toast(G.t("keyfar")); return
	locked = not locked; flash = 0.6 if locked else 1.2; G.snd("chirp",0.8,1.0 if locked else 1.25); toast(G.t("locked" if locked else "unlocked"))
func nseats() -> int: return car.nseats()
func free_seat() -> int:
	for k in range(1,nseats()): if seats[k] == null: return k
	return -1
func spos(c: CarVis, k: int) -> Vector3:
	if c.bike: return Vector3(0,c.spec.seat[0]-0.42,c.spec.seat[1]+0.36)
	return c.seat_at(k)
func sit(c: CarVis, k: int, lk: Dictionary) -> Human:
	var h := Human.new().setup(lk,true); c.body.add_child(h); h.position = spos(c,k); h.animate(0.0,0.0,7 if c.bike else 1)
	if c.bike: h.ride(true)
	return h
func board(q: Dictionary) -> void: # an NPC takes a seat
	var k := free_seat(); if k < 0: q.st = "walk"; q.t = 20.0; return
	q.st = "ride"; q.n.visible = false; seats[k] = {"k":"npc","q":q,"h":null}; G.snd("door",0.9); _door(k); trip(q); say({"seat":seats[k],"p":pos},"greet",2.3)
func unboard(k: int) -> void:
	var s = seats[k]; if s == null: return
	seats[k] = null; if s.k == "peer": Net.send(s.id,"off",0); return
	if s.h: s.h.queue_free()
	var f := fwd(yaw); var q: Dictionary = s.q; clando.left(q); q.p = pos+Vector3(-f.z,0,f.x)*2.2; q.p.y = W.ground(q.p.x,q.p.z,pos.y+0.5); q.st = "stand"; q.t = 5.0; q.f = Vector3(-f.z,0,f.x); q.n.visible = true; var e := W.near_edge(q.p,60.0); if not e.is_empty() and e.e >= 0: q.e = e.e; q.dir = 1; q.pts = W.lane(e.e,1,crowd.so(e.e)); q.i = 0
	say(q,"bye",1.95); G.snd("door",0.9); _door(k)
func _seatvis() -> void:
	for k in range(1,seats.size()): var s = seats[k]; if s != null and s.k == "npc" and s.h == null: s.h = sit(car,k,G.look(s.q.lk))
	if driving and not car.bike and drv == null: drv = sit(car,0,plk)
	if drv: drv.visible = driving; drv.at_wheel(car,cammode == 2,get_physics_process_delta_time())
func leave_ride() -> void:
	if seat < 0: return
	if remotes.has(ride_id): var c: CarVis = remotes[ride_id].car; hp = c.position+c.basis.x*2.0
	Net.send(ride_id,"left",0); seat = -1; ride_id = 0; hp.y = W.ground(hp.x,hp.z,pos.y+0.5); me.visible = true; look = Vector2(hyaw,0); G.snd("door",0.9)
func _passenger(_dt: float) -> void:
	eng.mute(); skid.volume_db = -80; if not remotes.has(ride_id) or not remotes[ride_id].car.visible: leave_ride(); return
	var c: CarVis = remotes[ride_id].car; hp = c.position; hyaw = c.rotation.y; me.visible = false
func near_friend() -> int: # closest friend's car with me on foot
	var b := 0; var bd := 6.0; if driving or seat >= 0: return 0
	for id in remotes: if remotes[id].car.visible: var d: float = remotes[id].car.position.distance_to(hp); if d < bd: bd = d; b = id
	return b
func near_down() -> int:
	for id in remotes: var s: Array = Net.peers[id].st if Net.peers.has(id) else []; if s.size() > 4 and int(s[4]) == 6 and s[0].distance_to(me_pos()) < 4: return id
	return 0
func on_net(id: int, k: String, v) -> void: # events between friends; the owner of the car decides
	var nm: String = Net.peers[id].info[0] if Net.peers.has(id) and Net.peers[id].has("info") else "?"
	match k:
		"ask": if driving and free_seat() >= 0: ask.emit("ride",id,nm+"  "+G.t("wantsride"))
		"inv": if not driving and seat < 0: asked[id] = Time.get_ticks_msec(); ask.emit("inv",id,nm+"  "+G.t("invites"))
		"want": if asked.has(id) and Time.get_ticks_msec()-asked[id] < 60000 and driving: accept(id)
		"seat": if asked.has(id) and not driving and v is int and v > 0 and v < 60: asked.erase(id); ride_id = id; seat = v; clear_mission(); G.snd("door",0.9); toast(G.t("inride")+" "+nm)
		"no": toast(nm+"  "+G.t("refused"))
		"left": for q in seats.size(): if seats[q] != null and seats[q].k == "peer" and seats[q].id == id: seats[q] = null; toast(nm+"  "+G.t("gotout"))
		"off": if ride_id == id: leave_ride()
		"help": revive()
		"smoke": if v is Array and v.size() == 4 and Vector3(v[0],v[1],v[2]).distance_to(me_pos()) < 400: gear.smoke(Vector3(v[0],v[1],v[2]),int(v[3]))
		"ball": if v is Array and v.size() == 6 and Vector3(v[0],v[1],v[2]).distance_to(me_pos()) < 160: gear.on_ball(v)
		"nit": if v is int and remotes.has(id) and is_instance_valid(remotes[id].car): remotes[id].car.jet(v == 1)
		"shot": if v is Array and v.size() == 4 and G.s.gear and remotes.has(id) and remotes[id].hum.visible and Vector3(v[0],v[1],v[2]).distance_to(remotes[id].hum.position) < 310: gear.on_shot(remotes[id].hum,v)
		"splat": if v is Array and v.size() == 6 and G.s.gear: fx.paint(Vector3(v[0],v[1],v[2]),Vector3(v[3],v[4],v[5]).normalized(),{})
		"conv": ask.emit("conv",id,nm+"  "+tr3x("يدعوك إلى قافلته","vous invite dans son convoi","invites you to a convoy"))
		"cyes": toast(nm+"  "+tr3x("انضم إلى القافلة","a rejoint le convoi","joined the convoy"))
		"hire": ask.emit("hire",id,nm+"  "+tr3x("يعرض عليك العمل في شركة ","vous propose un poste chez ","offers you a job at ")+str(Net.peers[id].info[9][1]))
		"hyes": Company.member(str(Net.peers[id].info[9][0]),nm); toast(nm+"  "+tr3x("أصبح سائقاً في شركتك","est devenu votre chauffeur","is now your driver"))
		"go":
			if not v is int or v < 0 or v >= G.REG.size() or v == G.region: return
			if ride_id == id: gone.emit(id,v)
			elif Net.cv != 0 and int(Net.peers[id].get("cv",0)) == Net.cv: go_reg = v; ask.emit("go",id,nm+"  "+tr3x("انتقل مع القافلة إلى ","part avec le convoi vers ","leaves with the convoy for ")+G.tr3(G.REG[v].n))
		"back": if driving and Net.pas.has(id) and not seats.any(func(q): return q != null and q.k == "peer" and q.id == id): accept(id)
		"meet":
			if not v is Array or v.size() != 3 or v[0] < 0 or v[0] >= G.REG.size(): return
			var r := int(v[0]); var q := Vector3(v[1],0,v[2]); if not Claims.inside(r,q): return
			var e: Dictionary = plc.at_point(q) if r == G.region else Places.make(r,G.REG[r].n,"point",q); if r == G.region: for x in plc.L: if x.p.distance_to(q) < 30.0: e = x; break
			meet[id] = e; ask.emit("meet",id,nm+"  "+tr3x("يدعوك إلى ","vous invite à ","invites you to ")+G.tr3(e.n))
		"dest": if v is Vector3 and v.is_finite(): go_to(v,nm)
static func tr3x(a: String, f: String, e: String) -> String: return [a,f,e][int(G.s.lang)]
func accept(id: int) -> void: var k := free_seat(); if k > 0 and driving: seats[k] = {"k":"peer","id":id}; Net.send(id,"seat",k)
func end_move() -> void: # a flip or a cartwheel ends further on: the player stays where it landed
	var n: String = Human.MOVES[clampi(emote-20,0,Human.MOVES.size()-1)]; var o := Human.moff(n,99.0).rotated(Vector3.UP,hyaw)*me.sk.scale; emote = 0; var a := hp; hp += Vector3(o.x,0,o.z); var w := W.resolve(hp.x,hp.z,0.34,hp.y); hp.x += w.x; hp.z += w.y
	if absf(W.ground(hp.x,hp.z,hp.y+0.5)-a.y) > 1.2: hp = a
	me.position = hp; me._oldp = Vector3(0,me.py,0); me._was = 0
func dance(n: String) -> void: # one of Human.MOVES; loops go on until the player walks
	if driving or seat >= 0 or out > 0 or fall > 0: return
	item = ""; var k := 20+Human.MOVES.find(n); emote = 0 if emote == k else k; hspd = 0; emo_t = Human.mlen(n) if int(Human.moves()[n].l) == 0 else 0.0
func do_emote(k: int) -> void: emote = 0 if emote == k else k; emo_t = 2.6; hspd = 0
func drag(d: Vector2) -> void:
	look_t = 1.6; if gear and gear.zoom: d *= 0.25
	look.x -= d.x*0.006; look.y = clampf(look.y+d.y*0.004,-0.25,0.7)
func _camera(dt: float) -> void:
	shake = move_toward(shake,0,dt*1.2); var jit := Vector3(rng.randf()-0.5,rng.randf()-0.5,0)*shake
	if seat >= 0 and remotes.has(ride_id):
		var c: CarVis = remotes[ride_id].car; var y := c.rotation.y+look.x
		if cammode == 2: cam.global_transform = Transform3D(c.global_basis*Basis(Vector3.UP,look.x),c.global_transform*(spos(c,seat)+Vector3(0,1.28 if not c.bike else 1.35,-0.1))); cam.fov = 74; return
		cam.look_at_from_position(c.position-fwd(y)*7.5+Vector3.UP*(2.8+look.y*4),c.position+Vector3.UP*1.2); cam.fov = 62; return
	if car.op: car.op.inner(driving and cammode == 2)
	if driving:
		look_t -= dt; if look_t < 0 and cammode != 5: look = look.lerp(Vector2.ZERO,1-exp(-4*dt))
		look.x = clampf(look.x,-PI,PI) if cammode != 5 else wrapf(look.x,-PI,PI)
		var v := vel.length(); var f := fwd(yaw); var H: float = 1.42 if car.bike else car.spec.H; var big := car.heavy; if big and eon: jit += Vector3(rng.randf()-0.5,rng.randf()-0.5,0)*(0.0015+v*0.00035)*(2.2 if not W.on_road(pos.x,pos.z) else 1.0)
		if cammode == 2: var b := car.global_transform; cam.global_transform = Transform3D(b.basis*Basis(Vector3.UP,look.x)*Basis(Vector3.RIGHT,-look.y*0.7-(0.24 if big else 0.0)),(car.body.global_transform*Vector3(0,car.spec.seat[0]+0.78,car.spec.seat[1]-0.42-car.spec.lean*0.32) if car.bike else b*(spos(car,0)+Vector3(0,1.27,-0.12)))+jit*0.3); cam.fov = 74; car.body.visible = true; return
		if cammode == 3: var b := car.global_transform; cam.global_transform = b*Transform3D(Basis(Vector3.UP,look.x),Vector3(0,H*0.62 if big else 0.95,-car.spec.L*0.5-0.12)); cam.global_position += jit*0.3; cam.fov = 70; return
		var ln: float = car.spec.L if big else 4.6; if rig.tl: ln += 11.0
		if cammode == 4: var sd := Vector3(-f.z,0,f.x).rotated(Vector3.UP,look.x); var o: Vector3 = pos-f*(ln*0.5-car.spec.L*0.5 if big else 0.0); var w2: Vector3 = o+sd*(5.6+ln*0.62)+Vector3.UP*(1.6+H*0.35+look.y*4); w2.y = maxf(w2.y,W.ground(w2.x,w2.z,w2.y)+0.6); cam.look_at_from_position(w2+jit,o+Vector3.UP*H*0.5); cam.fov = 60; return
		var dir := f; if v > 4 and vel.dot(f) > 0: dir = (f*0.62+vel.normalized()*0.38).normalized()
		if rig.tl and look_t < 0: dir = (dir*0.45+fwd(rig.tl.yaw)*0.55).normalized()
		var ex := 0.0 if not big else (ln-4.6)*0.62+1.6; var ang := atan2(-dir.x,-dir.z)+look.x if cammode != 5 else look.x; var rate := 9.0+v*0.12; var dist := ((6.5 if cammode == 0 else 8.6)-(1.7 if car.bike else 0.0))+v*0.010-(v/rate if not big else v/rate*0.5)+ex*(1.0 if cammode == 0 else 1.25); var hh := H+(0.44 if cammode == 0 else 1.9)+look.y*(4.0+ex)+(ex*0.12 if big else 0.0); var ctr := Vector3(pos.x,cy,pos.z); if rig.tl: ctr -= f*3.0
		var want := ctr-fwd(ang)*dist+Vector3.UP*hh
		cpos = cpos.lerp(want,1-exp(-rate*dt)) if cpos.distance_to(want) < 30 else want; want = cpos; want.y = maxf(want.y,W.ground(want.x,want.z,want.y)+0.6); var aim := ctr+Vector3.UP*(H*(0.80 if not big else 0.55)+0.25)+fwd(ang)*3.2*(1.0 if cammode != 5 else 0.0); cam.look_at_from_position(want+jit,aim); cam.fov = lerpf(cam.fov,56+minf(v*0.20,16)+(9.0 if nos_on else 0.0),1-exp(-4*dt))
	elif gear.zoom: # binoculars
		var e := hp+Vector3(0,1.62,0); var a := Vector3(-sin(look.x)*cos(look.y),-sin(look.y),-cos(look.x)*cos(look.y)); cam.look_at_from_position(e+a*0.4,e+a*5.0); cam.fov = 13.0; me.visible = false
	else:
		if out <= 0: me.visible = true
		var p := hp+Vector3(0,1.5,0); var dv := Vector3(sin(look.x)*cos(look.y),sin(look.y)+0.12,cos(look.x)*cos(look.y)).normalized(); var d := 3.6; for k in 8: var q := p+dv*(0.6+k*0.43); if W.resolve(q.x,q.z,0.2).length() > 0.01 : d = 0.4+k*0.43; break
		var want := p+dv*d+Vector3(cos(look.x),0,-sin(look.x))*0.42; want.y = maxf(want.y,W.ground(want.x,want.z,want.y)+0.35); cpos = want; cam.look_at_from_position(want,p+Vector3(cos(look.x),0,-sin(look.x))*0.42); cam.fov = lerpf(cam.fov,62,0.2)
func _parkvis(force := false) -> void:
	if not force and Engine.get_physics_frames()%20: return
	var c := me_pos(); var made := 0; var live := 0; var top: int = [7,11,16,22][int(G.s.q)]; for k in parks: if k[3] != null: live += 1
	for k in parks:
		var d: float = k[0][0].distance_to(c)
		if d < 95 and k[3] == null and made < (99 if force else 1) and (live+made < top or d < 40 and live+made < top+6):
			made += 1; var n: CarVis = pool.pop_back() if pool.size() > 0 else _pcar(k[1],k[2]); n.position = k[0][0]; n.rotation.y = k[0][1]; n.visible = true; k[3] = n
		elif d > 125 and k[3] != null: _unpark(k)
	while force and W.geo and live+made+pool.size() < top+6: var m: Array = parks[randi()%parks.size()] if parks.size() > 0 else [null,"symbol",G.PAINT[0]]; pool.append(_pcar(m[1],m[2])); pool[-1].visible = false # built while loading: making one takes longer than a frame
var pool := [] # parked cars out of sight, used again further on
func _pcar(id: String, c: Color) -> CarVis: var n := CarVis.new().setup(id,c,[0,5,3,1,2,5][randi()%6],0,randi()%8); add_child(n); return n
func _unpark(k: Array) -> void: k[3].visible = false; pool.insert(randi()%(pool.size()+1),k[3]); k[3] = null
# ------------------------------------------------------------ remote players
func _remote(dt: float) -> void:
	for id in remotes.keys():
		if not Net.peers.has(id):
			if remotes[id].has("tl") and is_instance_valid(remotes[id].tl): remotes[id].tl.queue_free()
			remotes[id].car.queue_free(); remotes[id].hum.queue_free(); remotes[id].tag.queue_free(); remotes.erase(id); if ride_id == id: leave_ride()
			for q in seats.size(): if seats[q] != null and seats[q].k == "peer" and seats[q].id == id: seats[q] = null
	for id in Net.peers:
		var e: Dictionary = Net.peers[id]; if not e.has("info"): continue
		if not remotes.has(id): var l := Label3D.new(); l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.font_size = 64; l.outline_size = 18; l.pixel_size = 0.006; l.font = UI.font(); l.no_depth_test = true; add_child(l); var c := CarVis.new(); add_child(c); var h := Human.new(); add_child(h); remotes[id] = {"car":c,"hum":h,"tag":l,"at":0}; e.dirty = true
		var R: Dictionary = remotes[id]; if e.get("dirty",false): e.dirty = false; var f: Array = e.info; R.car.setup(f[1],G.PAINT[f[2]],f[3],f[4],f[5]); R.car.tune(f[7]); R.car.cabin(); R.hum.setup(G.look(f[6])); R.tag.text = f[0]; R.at = 0; R.erase("sit"); e.rdirty = true
		if e.get("rdirty",false) and R.car.body: e.rdirty = false; R.erase("df"); RigNet.dress(self,R,e.get("rig",[]))
		var s: Array = e.st; var on: bool = s.size() == 15 and int(s[12]) == G.region; if not on and R.has("tl"): R.tl.visible = false
		R.car.visible = on; R.hum.visible = on and not s[2]; R.tag.visible = on; if not on: continue
		var who := int(s[7]); var host: CarVis = null; if who == multiplayer.get_unique_id(): host = car
		elif remotes.has(who): host = remotes[who].car
		var wasin: int = R.at; if wasin != who and R.has("sit"): if is_instance_valid(R.sit): R.sit.queue_free()
		if wasin != who: R.erase("sit"); R.at = who
		if who != 0 and host != null and host.body != null:
			R.hum.visible = false; if not R.has("sit") or not is_instance_valid(R.sit): R.sit = sit(host,clampi(int(s[8]),1,host.nseats()-1),G.look(e.info[6]))
			R.car.position = s[5]; R.car.rotation.y = s[6]; if R.has("tl"): R.tl.visible = false
			R.tag.position = host.position+Vector3(0.5,2.3,0); continue
		var lag := minf((Time.get_ticks_msec()-e.t)/1000.0,0.25); var tg: Vector3 = s[0]+fwd(s[1])*float(s[3])*lag; var n: Node3D = R.car if s[2] else R.hum; n.position = n.position.lerp(tg,1-exp(-12*dt)) if n.position.distance_to(tg) < 25 else tg; n.rotation = Vector3(0,lerp_angle(n.rotation.y,s[1],1-exp(-12*dt)),0)
		if s[2] and W.geo: var fw := n.position+fwd(n.rotation.y)*2.0; n.rotation.x = atan2(W.ground(fw.x,fw.z)-W.ground(n.position.x,n.position.z),2.0)
		R.car.set_rider(G.look(e.info[6]) if s[2] else null); R.car.lamp.set_shader_parameter("lights",1.0 if int(s[9])&1 else 0.3)
		if s[2] and R.car.bike: var dy := wrapf(n.rotation.y-R.get("ry",n.rotation.y),-PI,PI)/maxf(dt,0.001); R.ry = n.rotation.y; R.car.body.rotation.z = lerpf(R.car.body.rotation.z,clampf(atan(float(s[3])*dy/9.8),-0.8,0.8),0.12); R.car.body.rotation.x = s[10]
		if s[2]:
			R.car.animate(dt,s[3],0,false); if int(s[9])&2: fx.puff(R.car.position-fwd(R.car.rotation.y)*1.3)
		else:
			var hi := clampi(int(s[11]),0,Gear.ITEMS.size()); var hn: String = "" if hi == 0 else Gear.ids()[hi-1]; if R.hum.hid != hn: R.hum.hold(hn,Wear.COL[e.info[8][hi-1]] if hi > 0 else Color.WHITE)
			R.hum.animate(dt,s[3],int(s[4]) if int(s[4]) > 0 else R.hum.hold_mode); R.car.position = s[5]; R.car.rotation.y = s[6]
		RigNet.show(self,R,s,dt); R.tag.position = n.position+Vector3(0,2.3 if not (s[2] and R.car.heavy) else float(R.car.spec.H)+0.6,0)
# ------------------------------------------------------------ GPS and missions
func set_target(p: Vector3) -> void: target = p; beacon.visible = true; beacon.position = Vector3(p.x,W.ground(p.x,p.z)+0.05,p.z); rtT = 0; route = PackedVector2Array()
func go_to(p: Vector3, n: String) -> void: clear_mission(); nav = true; navn = n; var e := W.near_edge(p,400.0); set_target(p if e.is_empty() or e.d < 25 else Vector3(e.p.x,0,e.p.y)); toast(G.t("gpsset")+"  "+n)
func _gps(dt: float) -> void:
	var p := me_pos(); var q := Vector2(p.x,p.z); rtT -= dt; if rtT > 0 and route.size() > 0: _cut(q); return
	rtT = 1.0; var bad := route.size() < 2
	if not bad: _cut(q); bad = Geometry2D.get_closest_point_to_segment(q,route[0],route[1]).distance_to(q) > 20 or q.distance_to(route[1]) > 60 and route.size() > 2 and q.distance_to(route[0]) > 40
	if bad: var hd := Vector2(-sin(yaw),-cos(yaw)) if driving else Vector2.ZERO; route = W.route(p,target,hd); route.insert(0,q)
func _cut(q: Vector2) -> void:
	if route.size() < 2: return
	var bd := 1e9; var bi := 1
	for k in range(1,mini(route.size(),14)): var d := q.distance_to(Geometry2D.get_closest_point_to_segment(q,route[k-1],route[k])); if d < bd-0.01: bd = d; bi = k
	if bd < 20: route = route.slice(bi-1); route[0] = Geometry2D.get_closest_point_to_segment(q,route[0],route[1]); if route[0].distance_to(route[1]) < 1.0 and route.size() > 2: route.remove_at(0)
func turn_hint() -> Array: # [angle, metres] of the next real bend
	var s := 0.0; for k in range(1,mini(route.size()-1,40)):
		s += route[k].distance_to(route[k-1]); if s > 400: break
		var q := k; var l := 0.0; while q < route.size()-1 and l < 14: q += 1; l += route[q].distance_to(route[q-1])
		var j := k-1; l = 0.0; while j > 0 and l < 10: l += route[j].distance_to(route[j-1]); j -= 1
		var a := (route[k]-route[j]).angle_to(route[q]-route[k]); if absf(a) > 0.6: return [a,s]
	return []
var fee := 0 # agreed price of a clandestine ride
func clear_mission() -> void:
	ms = ""; fee = 0; nav = false; beacon.visible = false; route = PackedVector2Array(); cps = []; count = 0; dname = []
	for v in rivals: v.n.queue_free()
	rivals = []; if fare: fare.queue_free(); fare = null
func trip(q: Dictionary) -> void: # the passenger names a real place
	if ms != "" and ms != "trip": return
	if q.has("dest"): var D: Array = q.dest; clear_mission(); ms = "trip"; stage = 1; telap = 0; tleft = 9999; dname = D[0]; fee = q.fee; set_target(D[1]); cps = [float(q.len)]; toast(G.t("takeme")+"  "+G.tr3(D[0])); return
	var L := W.dests().filter(func(d): return d[1].distance_to(pos) > 500); var c := pos; L.sort_custom(func(a,b): return a[1].distance_to(c) < b[1].distance_to(c)); if L.is_empty(): return
	var d: Array = L[rng.randi()%mini(L.size(),6)]; clear_mission(); ms = "trip"; stage = 1; telap = 0; tleft = 9999; dname = d[0]; set_target(d[1]); cps = [_rl(pos,target)]; toast(G.t("takeme")+"  "+G.tr3(d[0]))
func begin(k: String) -> void:
	clear_mission(); ms = k; stage = 0; telap = 0; var c := pos; dsum = 0
	match k:
		"delivery","taxi":
			set_target(W.road_point(rng,c,90,330 if W.scale_km == 1 else 1200)); tleft = 0
			if k == "taxi": fare = Human.new().setup(G.look(G.rand_look(rng))); add_child(fare); fare.position = target+Vector3(0,0,3.6); fare.position.y = W.ground(fare.position.x,fare.position.z)
		"rush":
			cps = []; var p := c; for q in 7: p = W.road_point(rng,p,140,340 if W.scale_km == 1 else 900); cps.append(p)
			set_target(cps[0]); tleft = 14.0; stage = 0; tleft += _rl(c,cps[0])/9.0
		"drift": tleft = 90.0; target = c; beacon.visible = false
		"inter": # drive to another wilaya
			var L := W.dests().filter(func(d): return d[1].distance_to(c) > 1500 and d[1].distance_to(c) < 14000); if L.is_empty(): L = W.dests()
			var d: Array = L[rng.randi()%L.size()]; dname = d[0]; set_target(d[1]); cps = [_rl(c,target)]; stage = 1; tleft = 9999
		"race":
			rpath = W.race_path(); driving = true; me.visible = false; ridx = 0; count = 3.99; place = 6; var d0 := (rpath[2]-rpath[0]).normalized(); var r0 := Vector3(-d0.z,0,d0.x)
			if W.geo: place_car(rpath[0]-r0*1.6,atan2(-d0.x,-d0.z))
			else: place_car(Vector3(-92,0,-248),-PI/2)
			var ids := ["wahrani","golfgti","golfr","corniche","golfr"]; eon = true
			for q in 5: var n := CarVis.new().setup(ids[q],G.PAINT[[5,7,2,8,6][q]],q%5,[0,2,0,1,0][q],q+1); add_child(n); var s := -5.0*q+(-1.0); if W.geo: s = q*1.4+1.6
			for q in 5: var n: CarVis = get_child(get_child_count()-5+q); var s := q*1.4+1.6 if W.geo else -5.0*q-2.0; rivals.append({"n":n,"s":s,"v":0.0,"lat":(1.8 if q%2 else -1.8),"top":0.66+0.07*q,"p":rpath[0]+d0*s*6,"d":d0})
			set_target(rpath[rpath.size()-1]); telap = 0
func _rl(a: Vector3, b: Vector3) -> float:
	var r := W.route(a,b); var d := 0.0
	for k in range(1,r.size()): d += r[k].distance_to(r[k-1])
	return d
func _win(coins: int, xp: int, lines: Array) -> void:
	G.s.mdone += 1; G.s.dm += 1; G.earn(coins,xp); G.snd("coin"); var t := G.t("done"); clear_mission(); finished.emit(true,t,lines,coins)
func _lose() -> void: clear_mission(); finished.emit(false,G.t("fail"),[],0)
func fmt(t: float) -> String: return "%02d:%05.2f"%[int(t)/60,fmod(t,60)]
func _mission(dt: float) -> void:
	if ms == "":
		if nav: _gps(dt); if me_pos().distance_to(target) < 16: clear_mission(); toast(G.t("arrived")); G.snd("coin",0.7)
		return
	var p := me_pos(); if ms not in ["race","drift"]: _gps(dt)
	if ms == "race": _race(dt); return
	if ms in ["cargo","bus"]: return
	telap += dt; var d := Vector2(p.x-target.x,p.z-target.z).length()
	if ms == "drift":
		tleft -= dt; if tleft <= 0: _bank(); if dsum >= 1500: _win(400+mini(int(dsum/8),1500),80,[[G.t("driftpts"),str(int(dsum))]])
		if tleft <= 0 and ms == "drift": _lose()
		return
	if ms == "rush" or stage == 1:
		tleft -= dt; if tleft <= 0: _lose(); return
	if d > (8.0 if ms != "rush" else 10.0): return
	if ms != "rush" and vel.length() > 5: return
	match ms:
		"trip","inter":
			var L: float = cps[0]; var c := fee if fee > 0 else int(200+L*0.7)/10*10; var w := ms == "trip"; var nm: Array = dname; if w: for k in range(1,seats.size()): if seats[k] != null and seats[k].k == "npc": unboard(k)
			_win(mini(c,9000),int(30+L*0.03),[[G.t("goto_dest") if w else G.t("arrived"),G.tr3(nm)],[G.t("dist"),"%.1f km"%(L*W.scale_km/1000)]])
		"delivery","taxi":
			if stage == 0: 
				stage = 1; G.snd("coin",0.7); if fare: fare.visible = false
				var dst := W.road_point(rng,p,260,900); var L := _rl(p,dst); tleft = 22+L/11.0; cps = [L]; set_target(dst)
			else: var L: float = cps[0]; var c := int(250+L*0.9+tleft*6); c = c/10*10; _win(c,int(40+L*0.05),[[G.t("time"),fmt(telap)],[G.t("dist"),"%.1f km"%(L/1000)]])
		"rush":
			stage += 1; G.snd("coin",0.7,1.1); if stage >= cps.size(): _win(1200+mini(int(tleft)*10,600),110,[[G.t("time"),fmt(telap)]])
			else: tleft += 4+_rl(p,cps[stage])/9.0; set_target(cps[stage])
func _race(dt: float) -> void:
	if count > 0: var o := int(count); count -= dt; if int(count) != o or count <= 0: G.snd("click" if count > 0 else "horn",1,1 if count > 0 else 1.4)
	var N := rpath.size()
	if count <= 0:
		telap += dt; var bd := 1e9; var bi := ridx
		for k in range(maxi(0,ridx-3),mini(N,ridx+16)): var d := Vector2(rpath[k].x-pos.x,rpath[k].z-pos.z).length(); if d < bd: bd = d; bi = k
		if bd < 26: ridx = bi
	route = PackedVector2Array(); for k in range(ridx,mini(N,ridx+70),2): route.append(Vector2(rpath[k].x,rpath[k].z))
	var pl := 1
	for v in rivals:
		var i := clampi(int(v.s),0,N-2); var L := maxf(0.5,rpath[i].distance_to(rpath[i+1]))
		if count <= 0:
			var a := clampi(i+3,0,N-1); var b := clampi(i+7,0,N-1); var e: Vector3 = (rpath[a]-rpath[i]).normalized(); var g: Vector3 = (rpath[b]-rpath[a]).normalized() if b > a else e; var bend := e.angle_to(g)/maxf(8.0,rpath[a].distance_to(rpath[b])); var want: float = minf(minf(56.0,spec.v/3.6*0.92)*v.top,sqrt(12.0/maxf(bend,0.0012))); var gap: float = v.s-ridx; want *= clampf(1.0-gap*0.010,0.70,1.08); v.v = move_toward(v.v,want,dt*(8.5 if want > v.v else 16.0)); v.s += v.v*dt/L
		var s: float = clampf(v.s,-60,N-1.01); i = clampi(int(s),0,N-2); var q: Vector3 = rpath[i].lerp(rpath[i+1],s-i) if s >= 0 else rpath[0]+Vector3(s*6,0,0); var dr: Vector3 = (rpath[mini(i+2,N-1)]-rpath[maxi(i-1,0)]); dr.y = 0; dr = dr.normalized(); q += Vector3(-dr.z,0,dr.x)*v.lat; q.y = W.ground(q.x,q.z,q.y); if v.s >= N-1.02: q.y = -500; v.n.visible = false
		var pt: Vector3 = q-v.p; v.p = q; v.d = v.d.lerp(dr,0.15).normalized(); v.n.position = q; v.n.rotation = Vector3(clampf(atan2(pt.y,maxf(0.05,Vector2(pt.x,pt.z).length())),-0.4,0.4)*0.8 if v.v > 3 and absf(pt.y) < 3 else 0.0,atan2(-v.d.x,-v.d.z),0); v.n.animate(dt,v.v,0,false); if v.s > ridx: pl += 1
	place = pl if count <= 0 else 6; beacon.visible = ridx > N-60
	if ridx >= N-3:
		G.s.races += 1; var c: int = [2500,1600,1000,600,400,300][place-1]; if place == 1: G.s.wins += 1
		_win(c,[200,140,100,70,50,40][place-1],[[G.t("pos"),"%d / 6"%place],[G.t("time"),fmt(telap)]])
func mission_text() -> String:
	match ms:
		"cargo","bus": return jobs.text()
		"delivery": return G.t("goto_pick" if stage == 0 else "goto_drop")
		"taxi": return G.t("goto_pass" if stage == 0 else "goto_dest")
		"rush": return G.t("goto_cp")+"  %d/%d"%[stage+1,cps.size()]
		"trip","inter": return G.t("goto_dest" if ms == "trip" else "goto_city")+"  "+G.tr3(dname)
		"drift": return G.t("driftpts")+"  %d / 1500"%int(dsum+dscore)
		"race": return G.t("pos")+"  %d/6"%place
	return ""
func dist_text() -> String:
	var d := Vector2(me_pos().x-target.x,me_pos().z-target.z).length()*W.scale_km
	if route.size() > 1:
		d = 0; for k in range(1,route.size()): d += route[k].distance_to(route[k-1])*W.scale_km
	return ("%d "%int(d))+G.t("m") if d < 1000 else "%.1f km"%(d/1000)
# ------------------------------------------------------------ hidden items, discoveries, healing points, speech
func _world(dt: float) -> void:
	disc -= dt; var c := me_pos()
	for k in gems.size():
		var g: Array = gems[k]; var id := "%s%d"%[W.id,k]; var d: float = g[0].distance_to(c)
		if d > 160 or G.s.found.has(id):
			if g[1]: g[1].queue_free(); g[1] = null
		elif g[1] == null: var m := MeshInstance3D.new(); var b := ML.MB.new(); b.loft(Transform3D(),[[-0.55,0.02,0.02],[0,0.4,0.4],[0.35,0.28,0.28],[0.36,0.02,0.02]],6,Color(1,0.76,0.12)); var mt := StandardMaterial3D.new(); mt.albedo_color = Color(1,0.76,0.12); mt.metallic = 0.6; mt.roughness = 0.2; mt.emission_enabled = true; mt.emission = Color(0.9,0.5,0.05); m.mesh = b.commit(ArrayMesh.new(),mt); m.position = g[0]; add_child(m); g[1] = m
		if g[1] and not G.s.found.has(id): g[1].rotation.y += dt*2.0; if d < 2.6: G.s.found.append(id); G.earn(200,15); G.snd("coin"); toast(G.t("gem")+"  %d / 20"%G.s.found.filter(func(x): return x.begins_with(W.id)).size())
	if disc < 0:
		disc = 1.0
		for d in W.dests(): if d[1].distance_to(c) < 130 and not G.s.lm.has(d[0][2]): G.s.lm.append(d[0][2]); G.earn(250,25); G.snd("coin",0.8,0.9); if not W is Motorway: toast(G.t("found")+"  "+G.tr3(d[0])); break
		if life < 100 and not driving and W is GeoWorld: for q in W.places: if q[2] in ["pharm","hosp"] and absf(q[3]-c.x) < 22 and absf(q[4]-c.z) < 22: heal(25); toast(G.t("healed")); break
func at_gate() -> Array:
	for g in W.gates(): if Vector2(g[0].x-me_pos().x,g[0].z-me_pos().z).length() < 26: return g
	return []
func horn() -> void: G.snd("horn" if not car.heavy else "horn_truck",1.0,1.45 if car.bike else 1.0); tr.horn(pos,fwd(yaw)); crowd.horn(pos)
func city() -> String:
	if W.id != "dz": return {"algiers":"alger","tlemcen":"tlemcen","sahara":"ghardaia","guelma":"annaba"}.get(W.id,W.id)
	var p := me_pos(); return "ghardaia" if p.z > 2000 else "tlemcen" if p.x < -31500 else "oran" if p.x < -11000 else "alger" if p.x < 20000 else "constantine" if p.x < 43000 else "annaba"
func say(who: Dictionary, key: String, h: float) -> void: speak(who,Dialect.pick(city(),key),h)
func speak(who: Dictionary, t: String, h: float) -> void:
	if t == "": return
	for b in bubbles: if is_same(b[1],who): b[0].queue_free(); bubbles.erase(b); break
	if bubbles.size() > 6: bubbles[0][0].queue_free(); bubbles.pop_front()
	var l := Label3D.new(); l.text = t; l.font = UI.font(); l.font_size = 44; l.outline_size = 16; l.outline_modulate = Color(0.02,0.05,0.12,0.95); l.pixel_size = 0.0065; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.no_depth_test = true; l.width = 700; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; add_child(l); bubbles.append([l,who,h,Time.get_ticks_msec()+3800]); hud.lines.append([t,Time.get_ticks_msec()])
func _bubbles() -> void:
	for k in range(bubbles.size()-1,-1,-1):
		var b: Array = bubbles[k]; if Time.get_ticks_msec() > b[3]: b[0].queue_free(); bubbles.remove_at(k); continue
		b[0].position = (pos if b[1].has("seat") else b[1].p)+Vector3(0,b[2]+0.35,0)
func snd3(n: String, p: Vector3, pitch := 1.0) -> void:
	if sp3.is_empty(): for k in 5: var q := AudioStreamPlayer3D.new(); q.unit_size = 7; q.max_distance = 120; add_child(q); sp3.append(q)
	for q in sp3: if not q.playing: q.stream = load("res://snd/%s.wav"%n); q.position = p+Vector3.UP; q.pitch_scale = pitch; q.volume_db = linear_to_db(maxf(0.0001,G.s.sfx)); q.play(); return
# nearest three moving vehicles can be heard passing by
func _nearsnd(dt: float) -> void:
	if near.is_empty():
		for k in 3: var p := AudioStreamPlayer3D.new(); p.unit_size = 5.0; p.max_distance = 60.0; p.volume_db = -80; add_child(p); near.append(p); p.set_meta("n",0)
	nearT -= dt; var c := pos if driving else hp
	if nearT < 0:
		nearT = 0.4; var a := []
		for t in traffic: if t.on: a.append([t.p.distance_squared_to(c),t.n,t])
		for v in rivals: a.append([v.p.distance_squared_to(c),v.n,v])
		a.sort_custom(func(x,y): return x[0] < y[0])
		var want := []; for k in mini(3,a.size()): if a[k][0] < 3600: want.append(a[k])
		for p in near: if not want.any(func(w): return is_same(w[1],p.get_meta("n"))): p.set_meta("n",0); p.stop()
		for w in want:
			if near.any(func(p): return is_same(p.get_meta("n"),w[1])): continue
			for p in near: if p.get_meta("n") is int: p.set_meta("n",w[1]); p.set_meta("v",w[2]); var e: String = G.car(w[1].id).eng; p.set_meta("e",e); p.stream = _estr(e); p.play(); break
	for p in near:
		if p.get_meta("n") is int or not is_instance_valid(p.get_meta("n")): continue
		var v: Dictionary = p.get_meta("v"); var T: Array = EngineSnd.T[p.get_meta("e")]; p.position = v.p+Vector3(0,0.6,0); var x := fmod(float(v.v)/11.0,1.0)*0.5+0.45 if v.v > 11 else 0.40+float(v.v)*0.045; p.pitch_scale = lerpf(p.pitch_scale,clampf(T[1]*x*0.72/T[4],0.4,2.2),0.1); p.volume_db = linear_to_db(maxf(0.0001,G.s.sfx*0.55))
static var ES := {}
func _estr(e: String) -> AudioStreamWAV:
	if not ES.has(e): ES[e] = EngineSnd.loop("e_%s_1"%e)
	return ES[e]
