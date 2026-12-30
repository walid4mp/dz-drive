extends Node
# dev only: walks through the UI and saves screenshots
var M; var stk := 0; var rev := 0; const D := "/tmp/claude-0/s/467002195843/scratchpad/s_"
func shot(n: String) -> void:
	RenderingServer.render_loop_enabled = true; for q in 4: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(D+n+".jpg",0.92); RenderingServer.render_loop_enabled = false
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func _ready() -> void:
	RenderingServer.render_loop_enabled = false; G.s = G.defaults(); G.s.lang = OS.get_environment("LG").to_int(); G.region = OS.get_environment("RG").to_int(); var cr := OS.get_environment("CAR"); if cr != "": G.s.own[cr] = {"c":G.car(cr).col,"w":1,"s":0,"p":0}; G.s.car = cr
	M = load("res://scripts/main.gd").new(); add_child(M); while M.scr != "splash": await get_tree().process_frame
	var w := OS.get_environment("SET")
	if w == "ui":
		await shot("splash"); M.home(); await shot("home"); M.garage(); await shot("garage"); M.sel = 6; M._garage(); await shot("garage2"); G.s.coins = 99999; M._buy(); M.custom(); await shot("custom"); M.character(); await shot("char"); M.algeria(); await shot("alg"); M.missions(false); await shot("mis"); M.daily(); await shot("daily"); M.profile(); await shot("profile"); M.settings(); await shot("settings"); M.multi(); await wait(0.6); await shot("multi")
	if w == "gar":
		M.garage(); for k in OS.get_environment("IDS").split(","): M.sel = int(k); M._garage(); M.showcar.rotation.y = 2.5; M.spin = 2.5; await shot("gar"+k)
	if w == "bike":
		var P = M.P; M.home(); await shot(G.s.car+"_h"); M.play(); await wait(0.6); await shot(G.s.car+"0"); P.hud.inp.gas = 1.0; var lg := []; var gm := 0; var t0 := 0.0
		for q in 9: await wait(0.5); lg.append("%d/%d/%d"%[P.vel.length()*3.6,P.eng.rpm,P.eng.gear]); gm = maxi(gm,P.eng.gear)
		print(G.s.car," km/h/rpm/gear ",lg); P.hud.inp.gas = 0.5; P.hud.inp.steer = 0.5; await wait(0.45); print("lean %.2f"%P.car.body.rotation.z); await shot(G.s.car+"1"); P.hud.inp.steer = 0; P.hud.inp.gas = 0; P.cammode = 2; await wait(0.2); await shot(G.s.car+"2"); P.cammode = 0; P.hud.inp.brake = 1; for q in 80: if P.vel.length() > 0.5: await wait(0.05)
		P.hud.inp.brake = 0; P.vel = Vector3.ZERO; P.toggle_car(); await wait(0.6); print("off ",not P.driving," rider ",P.car.rider != null and P.car.rider.visible); P.look = Vector2(P.yaw+0.8,0.15); await wait(0.2); await shot(G.s.car+"3"); P.toggle_car(); await wait(0.3); print("on ",P.driving," near ",P.near.filter(func(n): return n.playing).size())
	if w == "face": M.character(); M.P.cam.look_at_from_position(M.stage.position+Vector3(0.5,1.75,1.3),M.stage.position+Vector3(-0.35,1.6,0)); await shot("face")
	if w == "play":
		var P = M.P; var out := []; M.play(); await wait(1.0); await shot("p0"); P.hud.inp.gas = 1.0; await wait(6.0); await shot("p1"); out.append("v=%.1f km/h"%(P.vel.length()*3.6)); P.hud.inp.gas = 0; P.hud.inp.brake = 1; await wait(4.0); P.hud.inp.brake = 0; out.append("stopped v=%.2f"%P.vel.length())
		P.vel = Vector3.ZERO; P.toggle_car(); await wait(0.5); await shot("walk"); P.look = Vector2(2.2,0.1); P.hud.inp.jy = -1; await wait(2.0); await shot("walk2"); P.hud.inp.jy = 0; P.driving = true; P.me.visible = false
		P.begin("delivery"); await wait(0.6); await shot("deliv"); P.place_car(P.target,0); await wait(0.5); out.append("stage=%d tleft=%.0f"%[P.stage,P.tleft]); P.place_car(P.target,0); await wait(0.4); await shot("res"); out.append("coins=%d scr=%s"%[G.s.coins,M.scr]); M.resume(); M.citymap(); await shot("city"); M._ingame = false; M.resume(); M.pause(); await shot("pause"); M.resume()
		P.begin("race"); await wait(2.0); await shot("race0"); await wait(8.0); await shot("race1"); out.append("race ridx=%d place=%d rival s=%.0f"%[P.ridx,P.place,P.rivals[1].s]); print("\n".join(out))
	if w == "race":
		var P = M.P; if OS.get_environment("MK") == "": G.s.own["corniche"] = {"c":4,"w":0,"s":0,"p":0}; G.s.car = "corniche"; P.refresh()
		M.play(); P.begin("race"); print("rivals top ",int(P.rivals[4].top*minf(56,P.spec.v/3.6*0.95)*3.6)); M.play(); P.begin("race"); var t := 0; var low := 0; var shots := {60:"r1",260:"r2",420:"r3"}
		while M.scr != "result" and t < 60*260:
			await get_tree().physics_frame; t += 1; _pilot(P,P.rpath,P.ridx)
			if P.count <= 0 and P.vel.length() < 1.0:
				low += 1; if low%200 == 1: print("SLOW at ",P.pos.round()," idx ",P.ridx," yaw %.1f"%P.yaw," next ",P.rpath[P.ridx+4].round())
			if t%1200 == 0: print("AT ",t/60," idx ",P.ridx," gaps ",P.rivals.map(func(v): return int(v.s-P.ridx))," v ",int(P.vel.length()*3.6))
			for k in shots.keys(): if P.ridx > k: var n: String = shots[k]; shots.erase(k); await shot(n)
		print("gaps ",P.rivals.map(func(v): return int(v.s-P.ridx))) ; print("RACE place=",P.place," done=",M.scr," t=",t/60," lowspeed=",low/60.0," ridx=",P.ridx," wins=",G.s.wins," coins=",G.s.coins," vmax=",int(G.s.vmax))
	if w == "mis":
		var P = M.P; M.play()
		for k in [OS.get_environment("MK")]:
			P.place_car(P.W.spawn,PI); P.begin(k); await wait(0.2); var t := 0; var c0: float = G.s.coins
			while M.scr != "result" and t < 60*300:
				await get_tree().physics_frame; t += 1; var path := PackedVector3Array(); for q in P.route: path.append(Vector3(q.x,0,q.y))
				if path.size() > 1: _route(P,path)
				if t%900 == 0 and t < 9000: print(k," t",t/60," pos ",P.pos.round()," yaw %.1f"%P.yaw," v %.1f"%P.vel.length()," tgt ",P.target.round()," st ",P.stage," next ",path[1].round())
				if t%600 == 0 and P.vel.length() < 0.8: P.unstuck()
				if k == "taxi" and t == 60: await shot("taxi")
			print("MISSION ",k," t=",t/60," coins+",G.s.coins-c0," scr=",M.scr); if M.scr == "result": M.resume()
	if w == "reg":
		var P = M.P; M.play(); await wait(20.0); var bad := 0; for t in P.traffic: if not t.on: bad += 1
		print("REGION ",G.region," traffic off=",bad," parks=",P.parks.size()); P.place_car(P.W.loop[P.W.loop.size()/3],0); P.unstuck(); P.hud.inp.gas = 1; await wait(3.0); await shot("g%d"%G.region); var worst := 0.0; for r in P.W.roads: for k in range(1,r.size()): worst = maxf(worst,absf(P.W.ground(r[k].x,r[k].z)-P.W.ground(r[k-1].x,r[k-1].z))/maxf(1.0,r[k].distance_to(r[k-1])))
		print("max road slope %.2f"%worst); await wait(2); var n := 0; for a in P.W.graph.get_point_ids(): if P.W.graph.get_id_path(0,a).is_empty(): n += 1
		print("unreachable nodes ",n)
	if w == "touch":
		var P = M.P; var h = M.hud; M.home(); await wait(0.3); await _tap(Vector2(get_viewport().get_visible_rect().size.x-215,130)); await wait(0.5); print("after tap play scr=",M.scr)
		h.layout(); _t(0,h.B.gas[0],true); await wait(3.0); var y0: float = P.yaw; _t(1,h.B.right[0],true); await wait(0.5); print("gas ",h.inp.gas," steer ",h.inp.steer," v ",int(P.vel.length()*3.6)," dyaw %.2f"%(P.yaw-y0)); await shot("tall"); _t(1,h.B.right[0],false); _t(0,h.B.gas[0],false); await wait(0.1); print("released gas ",h.inp.gas," steer ",h.inp.steer)
		_t(0,h.B.brake[0],true); await wait(2.6); _t(0,h.B.brake[0],false); P.vel = Vector3.ZERO; await wait(0.3); h.layout(); _t(0,h.B.door[0],true); _t(0,h.B.door[0],false); await wait(0.4); print("driving ",P.driving); var p0: Vector3 = P.hp; h.layout(); _t(0,h.B.stick[0]+Vector2(0,-90),true); await wait(1.5); print("walked %.1f m"%p0.distance_to(P.hp)); _t(0,Vector2.ZERO,false); _t(0,h.B.pause[0],true); _t(0,h.B.pause[0],false); await wait(0.3); print("pause scr=",M.scr)
	if w == "host": print("host ",Net.host()); M.play(); await wait(26.0); print("HOST peers=",Net.peers.size()," remotes=",M.P.remotes.size()," st=",Net.peers.values()[0].st if Net.peers.size() else "none"); print("msgs ",M.hud.msgs.size())
	if w == "join": await wait(3.0); Net.join("127.0.0.1"); await wait(5.0); M.P.place_car(Vector3(3.6,0,-190),PI); Net.say(1); await wait(2.0); print("rem ",M.P.remotes.size()); M.P.place_car(Vector3(-6.4,0,-212),PI); await wait(1.0); await shot("net"); print("JOIN region=",G.region," peers=",Net.peers.size()," scr=",M.scr)
	get_tree().quit()
func _pilot(P, path: PackedVector3Array, i: int) -> void:
	var tg: Vector3 = path[mini(i+4+int(P.vel.length()/12),path.size()-1)]; var far: Vector3 = path[mini(i+12+int(P.vel.length()/6),path.size()-1)]; _steer(P,tg); var a: Vector3 = tg-P.pos; var b := far-tg; a.y = 0; b.y = 0; var bend := a.angle_to(b) if b.length() > 1 else 0.0; var vmax := lerpf(48,11,clampf(bend/0.7,0,1)); P.hud.inp.gas = 1.0 if P.vel.length() < vmax else 0.0; P.hud.inp.brake = 1.0 if P.vel.length() > vmax+4 else 0.0; _unstick(P)
func _steer(P, tg: Vector3) -> float: var f: Vector3 = P.fwd(P.yaw); var d: Vector3 = tg-P.pos; d.y = 0; var a := Vector2(f.x,f.z).angle_to(Vector2(d.x,d.z)); P.hud.inp.steer = clampf(a*3.0,-1,1); return a
func _route(P, path: PackedVector3Array) -> void:
	var tg := path[1]; var k := 1
	while k < path.size()-1 and tg.distance_to(P.pos) < 9: k += 1; tg = path[k]
	var a := absf(_steer(P,tg)); var left: float = P.pos.distance_to(path[path.size()-1]); var v := (26.0 if P.ms == "rush" and tg.distance_to(P.pos) > 45 else 17.0) if a < 0.25 else 6.0; v = minf(v,tg.distance_to(P.pos)*0.45+4); if left < 20 : v = minf(v,3.5)
	P.hud.inp.gas = 0.8 if P.vel.length() < v else 0.0; P.hud.inp.brake = 1.0 if P.vel.length() > v+2 else 0.0

	_unstick(P)
func _unstick(P) -> void:
	if P.count > 0: return
	if rev > 0:
		rev -= 1; P.hud.inp.gas = 0.0; P.hud.inp.brake = 1.0; P.hud.inp.steer = -signf(P.hud.inp.steer); return
	stk = stk+1 if P.vel.length() < 0.7 and P.hud.inp.gas > 0 else 0
	if stk > 50: stk = 0; rev = 75

func _t(i: int, p: Vector2, on: bool) -> void: var e := InputEventScreenTouch.new(); e.index = i; e.pressed = on; e.position = get_viewport().get_final_transform()*p; Input.parse_input_event(e)
func _tap(p: Vector2) -> void:
	for on in [true,false]: var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = on; e.position = get_viewport().get_final_transform()*p; e.global_position = e.position; Input.parse_input_event(e); await wait(0.05)
