class_name Rig extends Node3D
# Everything a heavy vehicle adds to driving: articulated trailer, load, air brakes, indicators, mirrors, wear and damage
var P: Play; var tl: Trailer; var T := Vector2.ZERO; var loose := []; var kg := 0.0; var cond := 100.0; var blink := 0; var bt := 0.0; var park := false; var temp := 40.0; var dmg := 0.0; var air := 0.0; var beepT := 0.0; var pushed := 0.0; var ay := 0.0; var phi := 0.0; var lastb := 0.0; var smT := 0.0; var tickd := false; var auto := 0; var legT := 0.0
var cock: Cockpit; var mvp := []; var mcam := []; var mk := 0; var mt := 0.0; var bound: CarVis; var mq := []; var rt := 0.0
func setup(p: Play) -> void: P = p; cock = Cockpit.make(p)
func heavy() -> bool: return P.car.heavy
func own() -> float: return float(P.spec.get("kg",1200))
func load_t() -> float: return kg+(float(tl.spec.kg) if tl else 0.0) # what the engine has to pull on top of the vehicle itself
func k_acc() -> float: return pow(own()/(own()+load_t()),0.62)*(1.0-dmg*0.0045)
func k_brk() -> float: return pow(own()/(own()+load_t()),0.30)*(1.0-dmg*0.002)
func wb() -> float: return (P.car.spec.zr-P.car.spec.zf) if heavy() else 2.65
func refresh() -> void:
	dmg = float(G.s.own[G.s.car].get("dm",0.0)); kg = 0.0; bound = null; mq.clear(); temp = 40.0; park = false; blink = 0
	if tl and P.car.spec.get("kind","") != "tractor": drop(false)
	if P.jobs: P.jobs.on_vehicle()
# ---------------------------------------------------------------- trailer
func hitch() -> Vector3: return P.pos-P.fwd(P.yaw)*float(P.car.spec.get("hitch",0.0))
func couple(t: Trailer) -> void:
	tl = t; loose.erase(t); var h := hitch(); T = Vector2(t.position.x+sin(t.yaw)*t.spec.D,t.position.z+cos(t.yaw)*t.spec.D); var u := (Vector2(h.x,h.z)-T).normalized(); T = Vector2(h.x,h.z)-u*float(t.spec.D); G.snd("couple",0.9); G.snd("air",0.6); P.shake = 0.12; legT = 1.0; P.toast(G.t("coupled")+"  "+G.tr3(t.spec.n))
func attach(t: Trailer) -> void: # straight behind the tractor
	var h := hitch(); t.yaw = P.yaw; t.position = h; var f := P.fwd(P.yaw); tl = t; T = Vector2(h.x,h.z)-Vector2(f.x,f.z)*float(t.spec.D); _pose(0.0)
func drop(say := true) -> void:
	if tl == null: return
	loose.append(tl); tl = null; legT = 0.0; if say: G.snd("air",0.8); G.snd("couple",0.6,0.8); P.toast(G.t("uncoupled"))
func clear() -> void: if tl: tl.queue_free(); tl = null
func candidate() -> Trailer: # a parked trailer whose kingpin sits over the fifth wheel
	if tl or P.car.spec.get("kind","") != "tractor" or P.vel.length() > 1.5: return null
	var h := hitch(); for t in loose: if Vector2(t.position.x-h.x,t.position.z-h.z).length() < 1.35 and absf(wrapf(t.yaw-P.yaw,-PI,PI)) < 0.75: return t
	return null
func offs() -> Array: # collision circles along the vehicle
	var hl: float = P.car.spec.L*0.5-1.2; if not heavy(): return [hl+0.25,-hl-0.25]
	var n := maxi(2,int(ceil(hl*2.0/2.2))+1); var r := []; for k in n: r.append(hl-2.0*hl*k/(n-1))
	return r
func circles(t: Trailer) -> Array: # [z from the kingpin]
	var r := []; var z: float = t.spec.z0+1.2; while z < t.spec.z1-0.2: r.append(minf(z,t.spec.z1-1.2)); z += 2.2
	return r
func points() -> Array: # body points of tractor and trailer, for traffic and pedestrians
	var r := []; if heavy(): var f := P.fwd(P.yaw); for q in offs(): r.append([P.pos+f*q,f,1.9,true])
	if tl: var f := P.fwd(tl.yaw); for q in circles(tl): r.append([tl.position-f*q,f,1.9,true])
	for t in loose: if t.position.distance_squared_to(P.pos) < 90000: var f := P.fwd(t.yaw); for q in circles(t): r.append([t.position-f*q,f,1.9,false])
	return r
func boxes() -> Array: # [transform, half width, from z, to z]: what a person on foot walks around
	var r := []; if heavy(): r.append([P.car.global_transform,P.car.spec.W*0.5+0.32,-P.car.spec.L*0.5-0.3,P.car.spec.L*0.5+0.3])
	for t in loose+([tl] if tl else []): if t.position.distance_squared_to(P.hp) < 600: r.append([t.global_transform,1.6,t.spec.z0-0.3,t.spec.z1+0.3])
	return r
func drive(dt: float, vf: float, yr: float, thr: float, brk: float) -> void: # after the vehicle has moved
	ay = lerpf(ay,vf*yr,1.0-exp(-5.0*dt)); pushed = maxf(0.0,pushed-dt); legT = maxf(0.0,legT-dt)
	for t in loose: # parked trailers are solid, except under the nose where the tractor backs in
		if t.position.distance_squared_to(P.pos) > 900: continue
		var f := P.fwd(t.yaw); var pf := P.fwd(P.yaw)
		for q in circles(t):
			if q < 4.2 and P.car.spec.get("kind","") == "tractor": continue
			var a: Vector3 = t.position-f*q; for o in offs(): var b: Vector3 = P.pos+pf*o; var d := Vector2(b.x-a.x,b.z-a.z); if d.length() < 2.3 and d.length() > 0.01: _shove(d.normalized()*(2.3-d.length()),1.0)
	if tl == null: return
	var h := hitch(); var H := Vector2(h.x,h.z); var D: float = tl.spec.D; var u := (H-T).normalized(); T = H-u*D; tl.yaw = atan2(-u.x,-u.y); phi = wrapf(tl.yaw-P.yaw,-PI,PI)
	if absf(phi) > 1.38: # jack-knife: the cab touches the trailer
		var lim := 1.38*signf(phi); tl.yaw = P.yaw+lim; var f2 := P.fwd(tl.yaw); T = H-Vector2(f2.x,f2.z)*D; if vf < 0: P.vel = Vector3.ZERO; if pushed <= 0: pushed = 1.5; G.snd("thud",0.6,0.7); P.toast(G.t("jack"))
	var f := P.fwd(tl.yaw); var tot := Vector2.ZERO; var N := 0
	for q in circles(tl):
		var c: Vector3 = h-f*q; if q > 2.5: var p := P.W.resolve(c.x,c.z,1.2,P.pos.y); if p.length() > 0.002: tot += p; N += 1
		if q > 3.0: for o in P._others(): var d := Vector2(c.x-o[0].x,c.z-o[0].z); var l := d.length(); if l < 2.4 and l > 0.01: tot += d/l*(2.4-l)*0.5; N += 1; if o.size() > 2 and o[2] is Dictionary and o[2].get("kind","") == "car" and absf(vf) > 1.0 and o[2].halt <= 0: P.tr.bumped(o[2],absf(vf))
	if N > 0: tot /= N; T += tot; _shove(tot*0.55,1.0); if absf(vf) > 3.0 and pushed <= 0: pushed = 0.6; hit(absf(vf)*0.5); G.snd("crash",0.4,0.7)
	_pose(dt); tl.roll(dt,vf)
func _shove(p: Vector2, _k: float) -> void: # move the tractor and take out the speed that pushes into the obstacle
	P.pos.x += p.x; P.pos.z += p.y; if p.length() < 0.002: return
	var n := Vector3(p.x,0,p.y).normalized(); var i := P.vel.dot(n); if i < 0: P.vel -= n*i*1.05
	if tl == null or absf(phi) > 0.2: return
	var f := P.fwd(P.yaw); if absf(n.dot(f)) > 0.7 and P.vel.dot(f)*n.dot(f) < 0: P.vel = Vector3.ZERO
func _pose(dt: float) -> void:
	var h := hitch(); var f := P.fwd(tl.yaw); var W := P.W; var ax := Vector3(T.x,0,T.y); var r := Vector3(-f.z,0,f.x); var yh: float = (P.car.global_transform*Vector3(0,0,P.car.spec.hitch)).y; var gl := W.ground(ax.x-r.x*0.9,ax.z-r.z*0.9,P.pos.y); var gr := W.ground(ax.x+r.x*0.9,ax.z+r.z*0.9,P.pos.y); var ya := (gl+gr)*0.5; var rt_ := get_meta("ya",ya) as float; if absf(rt_-ya) < 1.0 and dt > 0: ya = lerpf(rt_,ya,1.0-exp(-20*dt))
	set_meta("ya",ya); var z := (Vector3(ax.x,ya,ax.z)-Vector3(h.x,yh,h.z)).normalized(); var x := Vector3.UP.cross(z).normalized(); var B := Basis(x,z.cross(x),z); var lean := clampf(-atan2(gr-gl,1.8)-ay*0.0075*(1.0+minf(kg/16000.0,1.6)),-0.12,0.12); lean = lerpf(float(tl.get_meta("ln",lean)),lean,0.12); tl.set_meta("ln",lean); tl.transform = Transform3D(B*Basis(Vector3.BACK,lean),Vector3(h.x,yh,h.z))
func park_at(t: Trailer, p: Vector3, y: float) -> void: t.position = p; t.yaw = y; t.rotation = Vector3(0,y,0); var b := p-P.fwd(y)*float(t.spec.D); t.position.y = P.W.ground(p.x,p.z); t.rotation.x = -atan2(P.W.ground(b.x,b.z)-t.position.y,float(t.spec.D)); loose.append(t)
func moved() -> void: if tl: attach(tl) # after the vehicle was put somewhere else
# ---------------------------------------------------------------- damage and load
func hit(v: float) -> void: # speed into the obstacle, m/s
	if v < 2.5: return
	if G.s.mdam: dmg = minf(100.0,dmg+(v-2.0)*(0.9 if heavy() else 0.6)); G.s.own[G.s.car].dm = dmg
	if kg > 0: cond = maxf(0.0,cond-(v-2.0)*1.6)
func repair() -> bool:
	if dmg < 1.0 or not G.pay(int(dmg*(18 if heavy() else 8))): return false
	dmg = 0.0; G.s.own[G.s.car].dm = 0.0; G.snd("gas",0.7,1.4); P.toast(G.t("repaired")); G.save(); return true
func lamp_on() -> bool: return blink > 0 and fmod(bt,0.74) < 0.40
func turn(k: int) -> void: blink = 0 if blink == k else k; bt = 0.0; auto = 0
func brake(on: bool) -> void: if on != park: park = on; G.snd("air" if heavy() else "click",0.7,0.9 if on else 1.1)
func tick(dt: float) -> void:
	bt += dt; var on := lamp_on(); if on != tickd: tickd = on; if P.driving and blink > 0: G.snd("tick",0.35,1.0 if on else 0.85)
	var L := 1.0 if on and blink in [1,3] else 0.0; var R := 1.0 if on and blink in [2,3] else 0.0; P.car.lamp.set_shader_parameter("indl",L); P.car.lamp.set_shader_parameter("indr",R)
	if tl: tl.lamp.set_shader_parameter("indl",L); tl.lamp.set_shader_parameter("indr",R); tl.lamp.set_shader_parameter("brake",P.car.lamp.get_shader_parameter("brake")); tl.lamp.set_shader_parameter("lights",P.car.lamp.get_shader_parameter("lights"))
	if not P.driving: return
	var st := P.st; if blink in [1,2]: # the stalk springs back after the bend
		if absf(st) > 0.45 and signf(st) == (-1.0 if blink == 1 else 1.0): auto = 1
		elif auto == 1 and absf(st) < 0.12: blink = 0; auto = 0
	var i := P.hud.inp; var v := P.vel.length(); temp = move_toward(temp,(88.0+(14.0*float(i.gas) if load_t() > 0 and v < 9 else 0.0)+dmg*0.28) if P.eon else 30.0,dt*(1.6 if P.eon else 0.3))
	if heavy():
		var b: float = i.brake; if b < 0.1 and lastb > 0.5 and air > 0.5: G.snd("air",0.45,randf_range(0.95,1.1)); air = 0.0
		air = air+dt if b > 0.5 else air; lastb = b; beepT -= dt; if P.vel.dot(P.fwd(P.yaw)) < -0.4 and beepT <= 0: beepT = 0.9; G.snd("beep",0.5)
		if absf(ay) > 3.3 and kg > 0 and v > 8: cond = maxf(0.0,cond-(absf(ay)-3.3)*dt*2.2)
	smT -= dt; if smT <= 0 and P.eon and (heavy() or dmg > 60): # exhaust smoke follows the throttle; a damaged engine smokes from the front
		smT = lerpf(0.5,0.10,float(i.gas)) if heavy() else 0.25; var e: Array = P.car.spec.get("exh",[0.5,0.3,P.car.spec.L*0.5]) if heavy() else [0,0.8,-P.car.spec.L*0.45]; if dmg > 60 and randf() < 0.5: e = [0,1.0,-P.car.spec.L*0.45]
		if int(G.s.q) >= 1 and v < 22: P.fx.puff(P.car.global_transform*Vector3(e[0],e[1],e[2]),0.35+0.4*float(i.gas))
	_view(dt)
# ---------------------------------------------------------------- live screens and mirrors
func _view(dt: float) -> void:
	if bound != P.car or P.car.dials.is_empty() or P.car.dials.size() > 0 and P.car.dials[0].material_override.albedo_texture != cock.vp.get_texture(): if P.car.dials.size() > 0: bound = P.car; cock.bind(P.car); _mirrors()
	if not P.car.bike: cock.tick(dt)
	var on: bool = P.cammode == 2 and int(G.s.q) >= 1 and not P.car.bike and G.s.mirr; for q in mq: q.visible = on
	hud_on = P.driving and not P.scr_off() and P.cammode in [0,1,3] and int(G.s.q) >= 1 and not P.car.bike and not heavy() and G.s.mirr and not mvp.is_empty()
	if not (on or hud_on) or mvp.is_empty(): return
	mt -= dt; if mt > 0: return
	mt = [0.2,0.10,0.066,0.033][int(G.s.q)]; mk = (mk+1)%mq.size(); var m: Array = _mspec()[mk]; var c: Camera3D = mcam[mk]; var B := P.car.global_transform; c.global_transform = B*Transform3D(Basis(Vector3.UP,PI+(0.0 if m[5] == 0 else m[5]*0.10))*Basis(Vector3.RIGHT,-0.05),Vector3(m[0],m[1],m[2]+(0.4 if m[5] != 0 else P.car.spec.L*0.5-m[2]+0.1))); mvp[mk].render_target_update_mode = SubViewport.UPDATE_ONCE
var hud_on := false
func mirror() -> Texture2D: return mvp[0].get_texture() if hud_on and mvp.size() > 0 else null # the picture behind the car, for the strip over the road
func _mspec() -> Array: # [x, y, z, width, height, side]
	var s: Dictionary = P.car.spec; if heavy(): return [[s.mir[0][0],s.mir[0][1],s.mir[0][2],s.mir[0][3]*0.86,s.mir[0][4]*0.9,-1],[s.mir[1][0],s.mir[1][1],s.mir[1][2],s.mir[1][3]*0.86,s.mir[1][4]*0.9,1]]
	return [[0.02,s.H-0.235,s.d1+0.02,0.25,0.075,0]]
func _mirrors() -> void:
	for q in mvp: q.queue_free()
	mvp.clear(); mcam.clear(); mq.clear()
	for m in _mspec():
		var v := SubViewport.new(); v.size = Vector2i(200,int(200*m[4]/m[3])) if m[5] != 0 else Vector2i(384,112); v.render_target_update_mode = SubViewport.UPDATE_DISABLED; v.mesh_lod_threshold = 8.0; v.positional_shadow_atlas_size = 0; add_child(v); var c := Camera3D.new(); c.fov = 30 if m[5] != 0 else 20; c.near = 0.3; c.far = 260; v.add_child(c); mvp.append(v); mcam.append(c)
		var i := MeshInstance3D.new(); var g := QuadMesh.new(); g.size = Vector2(m[3],m[4]); i.mesh = g; var mt_ := StandardMaterial3D.new(); mt_.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt_.albedo_texture = v.get_texture(); mt_.uv1_scale = Vector3(-1,1,1); mt_.uv1_offset = Vector3(1,0,0); mt_.disable_fog = true; i.material_override = mt_; i.position = Vector3(m[0],m[1],m[2]+0.012); i.rotation.y = -m[5]*0.22; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; P.car.body.add_child(i); mq.append(i)
		if m[5] == 0: var f := MeshInstance3D.new(); var fb := BoxMesh.new(); fb.size = Vector3(m[3]+0.02,m[4]+0.02,0.02); f.mesh = fb; f.material_override = ML.std("cabin",Color(0.05,0.05,0.05),0.8); f.position = Vector3(0,0,-0.012); i.add_child(f)
