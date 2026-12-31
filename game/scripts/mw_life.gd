class_name MwLife extends Node3D
# Road works and police checks of the motorway: cones, plastic barriers and signs that fly away when a car runs into them, an officer who jumps aside
var W: Motorway; var L := []; var P: Play; var knocked := 0; var jumped := 0; var solid := []
const G0 := 9.8
func setup(w: Motorway) -> void:
	W = w; for q in Motorway.WORKS: L.append({"u":q[0],"k":q[1],"on":false,"it":[],"o":null,"st":0.0,"car":null})
static func meshes() -> Array:
	if ML.mats.has("mwl"): return ML.mats["mwl"]
	var o := []; var st := ML.std("shop",Color.WHITE,0.7); var or_ := Color(0.95,0.25,0.04); var wh := Color(0.93,0.93,0.92); var b := ML.MB.new(); b.bx(Vector3(0,0.03,0),Vector3(0.46,0.06,0.46),Color(0.03,0.03,0.035),true);
	for q in [[0.06,0.28,or_],[0.28,0.40,wh],[0.40,0.54,or_],[0.54,0.64,wh],[0.64,0.78,or_]]: var r0 := lerpf(0.175,0.035,(q[0]-0.06)/0.72); var r1 := lerpf(0.175,0.035,(q[1]-0.06)/0.72); b.loft(Transform3D(),[[q[0],r0,r0],[q[1],r1,r1]],14,q[2])
	o.append(b.commit(ArrayMesh.new(),st)); for c in [Color(0.80,0.05,0.05),wh]: b = ML.MB.new(); b.bx(Vector3(0,0.12,0),Vector3(1.7,0.24,0.62),c); b.bx(Vector3(0,0.52,0),Vector3(1.7,0.60,0.34),c); b.bx(Vector3(0,0.86,0),Vector3(1.7,0.10,0.42),c*0.94); o.append(b.commit(ArrayMesh.new(),st))
	b = ML.MB.new(); for s in [-1,1]: b.bx(Vector3(s*0.8,0.5,0),Vector3(0.08,1.0,0.08),Color(0.25,0.25,0.26)); b.bx(Vector3(s*0.8,0.04,0),Vector3(0.5,0.08,0.5),Color(0.05,0.05,0.05))
	for q in 9: b.bx(Vector3(-0.88+q*0.22,1.0,0),Vector3(0.22,0.26,0.05),Color(0.80,0.05,0.05) if q%2 else wh,true)
	o.append(b.commit(ArrayMesh.new(),st)); ML.mats["mwl"] = o; return o
func _spawn(q: Dictionary) -> void:
	q.on = true; q.it = []; var K: float = q.u*W.M; var ds: float = W.total/W.M; var A := []
	for k in 11: A.append([0,-60.0+k*6.0,lerpf(15.6,10.2,k/10.0)]) # a line of cones closes the right lane
	for k in 7: A.append([0,6.0+k*6.0,10.2])
	for k in 4: A.append([1+k%2,2.0,11.2+k*1.55]); 
	A.append([3,-8.0,12.6]); A.append([3,44.0,12.2])
	for e in A:
		var n := MeshInstance3D.new(); n.mesh = meshes()[e[0]]; add_child(n); n.position = W.at(K+e[1]/ds,e[2]); n.rotation.y = W.yaw_at(K+e[1]/ds)+(randf()-0.5)*0.2; q.it.append({"n":n,"v":Vector3.ZERO,"w":Vector3.ZERO,"up":true,"r":[0.3,0.95,0.95,1.0][e[0]],"m":[1.0,0.72,0.72,0.85][e[0]]})
	if q.k == "police":
		var c := CarVis.new().setup("golf7",Color(0.95,0.95,0.97),0,0,2); add_child(c); c.light(); P.police._bar(c,false); c.mat.set_shader_parameter("stripe_on",1.0); c.mat.set_shader_parameter("stripe",Color(0.02,0.16,0.55)); P.police._word(c,false); c.position = W.at(K+20.0/ds,15.2); c.rotation.y = W.yaw_at(K+20.0/ds); q.car = c; for s in [-1.1,1.1]: var sp: Vector3 = c.position+c.global_basis.z*s; solid.append(Vector3(sp.x,0.95,sp.z))
		var h := Human.new().setup(G.look({"f":0,"skin":1,"face":1,"hair":0,"hc":0,"top":2,"tc":10,"bot":1,"pants":1,"shoe":0}),true); add_child(h); h.position = W.at(K-14.0/ds,13.0); h.rotation.y = W.yaw_at(K)+PI; q.o = h; q.st = 0.0; q.ov = Vector3.ZERO
func _drop(q: Dictionary) -> void:
	q.on = false; for e in q.it: e.n.queue_free()
	q.it = []; if q.car: q.car.queue_free(); q.car = null; solid.clear()
	if q.o: q.o.queue_free(); q.o = null
func tick(p: Play, dt: float) -> void:
	P = p; var me := P.me_pos()
	for q in L:
		var c := W.at(q.u*W.M,9.0); var d := c.distance_to(me); if not q.on and d < 330: _spawn(q)
		elif q.on and d > 420: _drop(q)
		if not q.on: continue
		var hit := P.driving and P.vel.length() > 2.0 and d < 110; var iv: Transform3D = P.car.global_transform.affine_inverse(); var f := P.vel; var hw: float = P.car.spec.W*0.5; var hl: float = P.car.spec.L*0.5
		for e in q.it:
			var n: Node3D = e.n
			if hit and e.v.length_squared() < f.length_squared(): 
				var l: Vector3 = iv*n.position; if absf(l.x) < hw+e.r*0.8 and absf(l.z) < hl+0.35 and l.y < 1.6:
					e.v = f*randf_range(0.75,1.15)*e.m+Vector3(randf_range(-2.5,2.5),randf_range(2.5,4.0)+f.length()*0.13,randf_range(-2.5,2.5)); e.w = Vector3(randf_range(-11,11),randf_range(-7,7),randf_range(-11,11)); G.snd("thud",0.55 if e.r < 0.5 else 0.9,1.5 if e.r < 0.5 else 1.0); P.shake = maxf(P.shake,0.05 if e.r < 0.5 else 0.14); if e.r > 0.5: P.vel *= 0.94
					if e.up: e.up = false; knocked += 1; if q.k == "police" and e.r > 0.5: P.crime(0.4)
			if e.v.length_squared() > 0.01:
				e.v.y -= G0*dt; n.position += e.v*dt; if e.w.length() > 0.1: n.rotate(e.w.normalized(),e.w.length()*dt)
				var h := W.ground(n.position.x,n.position.z)+0.12; var u := W.resolve(n.position.x,n.position.z,0.3); if u != Vector2.ZERO and n.position.y < h+1.0: n.position.x += u.x; n.position.z += u.y; e.v.x *= 0.4; e.v.z *= 0.4
				if n.position.y < h: n.position.y = h; e.v = Vector3(e.v.x*0.74,-e.v.y*0.36 if e.v.y < -1.4 else 0.0,e.v.z*0.74); e.w *= 0.72; if e.v.length() < 0.7: e.v = Vector3.ZERO
		if q.o: _officer(q,dt)
func _officer(q: Dictionary, dt: float) -> void: # waves the traffic over, jumps clear of a car that does not slow down
	var o: Human = q.o; var d: Vector3 = o.position-P.pos; d.y = 0; var v := P.vel.length(); var f := P.fwd(P.yaw); var ah := d.dot(f)
	if q.st <= 0.0 and P.driving and v > 6 and ah > 0 and ah < 4.0+v*0.55 and absf(d.dot(Vector3(-f.z,0,f.x))) < 2.6: var r := W.at(W.loc(o.position.x,o.position.z).x,16.0)-o.position; q.st = 5.0; jumped += 1; q.ov = r.normalized()*4.6+Vector3(0,3.4,0); P.speak({"p":o.position},["حبس! وين راك رايح","Hé ! Doucement","Hey! Slow down"][int(G.s.lang)],2.2); P.crime(0.5)
	if q.st > 0.0:
		q.st -= dt; q.ov.y -= G0*dt; o.position += q.ov*dt; var h := W.ground(o.position.x,o.position.z); if o.position.y <= h: o.position.y = h; q.ov = Vector3.ZERO
		o.animate(dt,0.0,6 if q.st > 1.2 else 0)
	else: o.animate(dt,0.0,2 if ah > 0 and ah < 60 else 0)
