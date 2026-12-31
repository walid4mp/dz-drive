class_name Zigzag extends RefCounted
# Close passes at speed: every car passed within a hand's breadth adds to a series, the series pays when it ends without a crash
var P: Play; var n := 0; var pts := 0.0; var t := 0.0; var seen := {}; var best := 0
func tick(p: Play, dt: float) -> void:
	P = p; if not P.driving or P.seat >= 0: _end(false); return
	var v := P.vel.length(); if P.bump > 0.0 and n > 0: _end(false); P.hud.zpop = [G.tr3(["ضاعت السلسلة","Série perdue","Series lost"]),1.4]
	if n > 0: t -= dt; if t <= 0.0: _end(true)
	if v < 19.0: seen.clear(); return
	var f := P.fwd(P.yaw); var r := Vector3(-f.z,0,f.x); var hw: float = P.car.spec.W*0.5
	for k in P.traffic.size():
		var c: Dictionary = P.traffic[k]; if not c.on: seen.erase(k); continue
		var d: Vector3 = c.p-P.pos; if absf(d.y) > 3.0 or d.length_squared() > 900.0: seen.erase(k); continue
		var ah := d.dot(f); if ah > 2.0: seen[k] = 1; continue
		if ah < -1.0 or not seen.has(k): continue
		seen.erase(k); var gap: float = absf(d.dot(r))-hw-float(c.n.spec.W)*0.5; var rel: float = (P.vel-c.d*c.v).length(); if gap < 0.0 or gap > 1.45 or rel < 5.0: continue
		n += 1; t = 4.0; var a := (18.0+v*0.6)*(1.6 if gap < 0.6 else 1.0)*(1.7 if c.d.dot(f) < -0.3 else 1.0); pts += a*minf(1.0+n*0.25,5.0); P.hud.zpop = ["%s ×%d   +%d"%[G.tr3(["زيڨزاڨ","Zigzag","Zigzag"]),n,int(pts)],1.5]; G.snd("whoosh" if ResourceLoader.exists("res://snd/whoosh.wav") else "click",0.7,1.0+minf(n*0.04,0.6))
func _end(ok: bool) -> void:
	if ok and n > 0 and P.ms == "": best = maxi(best,n); G.earn(int(pts/6.0),int(pts/20.0)); if n >= 3: P.toast("%s ×%d   +%s"%[G.tr3(["زيڨزاڨ","Zigzag","Zigzag"]),n,G.money(int(pts/6.0))])
	n = 0; pts = 0.0; t = 0.0
