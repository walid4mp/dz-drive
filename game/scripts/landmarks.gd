class_name Landmarks
# Stylised landmarks of Oran at their real coordinates (own models)
static var W: GeoWorld
static func hgt(x: float, z: float) -> float: return W.terr(x,z) if W else 0.0
static func at2(m: Dictionary, lon: float, lat: float) -> Vector3: return Vector3((lon-m.lon)*111320*cos(deg_to_rad(m.lat)),0,(lat-m.lat)*-110950.0)
static func at(lon: float, lat: float) -> Vector3: var p := at2(W.M,lon,lat); p.y = hgt(p.x,p.z); return p
static func put(b: ML.MB, p: Vector3, yaw := 0.0, vis := 5000.0) -> void:
	var m := MeshInstance3D.new(); m.mesh = b.commit(ArrayMesh.new(),ML.std("trim2",Color.WHITE,0.9)); m.position = p; m.rotation.y = yaw; m.visibility_range_end = vis; W.add_child(m)
static func circ(p: Vector3, r: float) -> void:
	for a in range(floori((p.x-r)/24),floori((p.x+r)/24)+1): for b in range(floori((p.z-r)/24),floori((p.z+r)/24)+1): var k := Vector2i(a,b); if not W.ccells.has(k): W.ccells[k] = []
	for a in range(floori((p.x-r)/24),floori((p.x+r)/24)+1): for b in range(floori((p.z-r)/24),floori((p.z+r)/24)+1): W.ccells[Vector2i(a,b)].append([null,Vector3(p.x,p.z,r)])
static func name3(p: Vector3, t: String, h: float) -> void: pass
static func great_minaret(b: ML.MB, t: Transform3D) -> void: # Djamaa El Djazair, 265 m: cream shaft with open-work panels between blue storeys, glass lantern
	var cr := Color(0.90,0.87,0.79); var bl := Color(0.10,0.24,0.38); var br := Color(0.47,0.33,0.20); var dk := Color(0.20,0.15,0.11); b.box(t*Transform3D(Basis(),Vector3(0,114,0)),Vector3(25,228,25),cr)
	for f in 4:
		var F := t*Transform3D(Basis(Vector3.UP,f*PI*0.5),Vector3.ZERO); b.box(F*Transform3D(Basis(),Vector3(0,118,12.55)),Vector3(9.4,214,0.4),dk)
		for g in 5:
			var y0 := 12.0+g*43.0; b.box(F*Transform3D(Basis(),Vector3(0,y0+37.2,12.8)),Vector3(9.4,8.4,0.5),bl); for x in [-2.4,0.0,2.4]: b.box(F*Transform3D(Basis(),Vector3(x,y0+37.2,13.08)),Vector3(0.28,8.4,0.1),cr)
			for r in 4: # a rosette in every square: ring, star and heart
				var c := Vector3(0,y0+4.2+r*8.4,12.85); for q in [[7.9,br,0.0,0.0],[7.9,br*1.18,PI*0.25,0.0]]: b.box(F*Transform3D(Basis(Vector3.BACK,q[2]),c+Vector3(0,0,0.05 if q[2] > 0 else 0.0)),Vector3(7.7,7.7,0.3)*(1.0 if q[2] == 0 else 0.68),q[1])
				b.box(F*Transform3D(Basis(Vector3.BACK,PI*0.25),c+Vector3(0,0,0.28)),Vector3(3.7,3.7,0.2),dk); b.box(F*Transform3D(Basis(),c+Vector3(0,0,0.36)),Vector3(2.0,2.0,0.2),br*1.35)
	b.box(t*Transform3D(Basis(),Vector3(0,228.6,0)),Vector3(26,1.6,26),cr); b.box(t*Transform3D(Basis(),Vector3(0,242,0)),Vector3(20,26,20),bl)
	for f in 4:
		var F := t*Transform3D(Basis(Vector3.UP,f*PI*0.5),Vector3.ZERO); for x in 5: b.box(F*Transform3D(Basis(),Vector3(-10.0+x*5.0,242,10.1)),Vector3(0.7,26,0.5),cr*0.92)
		for y in 4: b.box(F*Transform3D(Basis(),Vector3(0,233.0+y*7.2,10.15)),Vector3(20,0.5,0.4),cr*0.92)
	b.box(t*Transform3D(Basis(),Vector3(0,255.6,0)),Vector3(21.5,1.4,21.5),cr); b.loft(t*Transform3D(Basis(),Vector3(0,256,0)),[[0,1.6,1.6],[7,0.3,0.3],[9,0.9,0.9],[10,0.1,0.1]],8,Color(0.80,0.66,0.38))
static func minaret(q: Array) -> Node3D: # dome on the hall and a square Maghrebi minaret beside it
	var b := ML.MB.new(); var w := Color(0.96,0.95,0.90); var g := Color(0.10,0.42,0.32); var r := clampf(q[1]*0.22,1.6,7.0); var c: Vector3 = q[0]; b.loft(Transform3D(Basis(),c),[[0,r,r],[r*0.35,r*1.02,r*1.02],[r*0.8,r*0.72,r*0.72],[r*1.12,r*0.3,r*0.3],[r*1.25,0.05,0.05]],18,g); b.loft(Transform3D(Basis(),c+Vector3(0,r*1.2,0)),[[0,0.12,0.12],[1.4,0.05,0.05]],6,Color(0.85,0.68,0.2))
	var m: Vector3 = q[2]; var h := 15.0+r*2.4; b.bx(m+Vector3(0,h/2-1,0),Vector3(3,h+2,3),w); b.bx(m+Vector3(0,h*0.72,0),Vector3(3.12,2.2,3.12),g); b.bx(m+Vector3(0,h,0),Vector3(3.8,0.5,3.8),w*0.92); b.bx(m+Vector3(0,h+1.9,0),Vector3(1.7,3.6,1.7),w); b.loft(Transform3D(Basis(),m+Vector3(0,h+3.7,0)),[[0,1.0,1.0],[0.7,0.8,0.8],[1.3,0.1,0.1]],10,g)
	var n := MeshInstance3D.new(); n.mesh = b.commit(ArrayMesh.new(),ML.std("trim2",Color.WHITE,0.9)); return n
static func build(w: GeoWorld) -> void:
	W = w
	if w.id == "algiers": _alger(); return
	if w.id == "constantine": _cst(); return
	if w.id == "annaba": _ann(); return
	if w.id == "guelma": _glm(); return
	if w.id != "oran": _dz(); return
	var st := Color(0.80,0.66,0.48); var st2 := st*0.88; var wh := Color(0.96,0.95,0.92); var dk := Color(0.24,0.22,0.22); st2.a = 1
	# Fort Santa Cruz
	var o := at(-0.6654,35.7070); var b := ML.MB.new(); W.skipb.append(Vector3(o.x,o.z,60))
	for k in 6:
		var a := TAU*k/6; var a2 := TAU*(k+1)/6; var p := Vector3(cos(a)*40,0,sin(a)*24); var p2 := Vector3(cos(a2)*40,0,sin(a2)*24); var mid := (p+p2)/2; var L := p.distance_to(p2); var B := Basis(Vector3.UP,-atan2((p2-p).z,(p2-p).x)); b.box(Transform3D(B,mid+Vector3(0,2,0)),Vector3(L,22,3),st)
		for q in 8: b.box(Transform3D(B,mid+Vector3(0,13.7,0)+B*Vector3(-L/2+L*(q+0.5)/8,0,0)),Vector3(L/13,1.5,3),st2)
		b.loft(Transform3D(Basis(),p-Vector3(0,9,0)),[[0,6.4,6.4],[23,4.8,4.8],[24,5.5,5.5],[26,5.5,5.5],[26,0.1,0.1]],14,st)
	b.bx(Vector3(0,7,0),Vector3(34,16,20),st2); b.bx(Vector3(8,17,0),Vector3(9,6,8),st); b.loft(Transform3D(Basis(),Vector3(8,20,0)),[[0,0.12,0.12],[9,0.06,0.06]],6,dk); put(b,o,0.35,9000); circ(o,42)
	# Notre-Dame de Santa Cruz chapel with its tower
	o = at(-0.6636,35.7097); b = ML.MB.new(); W.skipb.append(Vector3(o.x,o.z,45)); b.bx(Vector3(0,-3,0),Vector3(44,10,30),Color(0.86,0.82,0.74)); b.bx(Vector3(6,7,0),Vector3(20,11,15),wh); b.loft(Transform3D(Basis(),Vector3(6,12,0)),[[0,7,7],[3,6.4,6.4],[6,3.6,3.6],[7.4,0.1,0.1]],18,Color(0.78,0.72,0.64))
	for q in 7: b.loft(Transform3D(Basis(),Vector3(-18+q*6,2,14)),[[0,0.5,0.5],[5,0.45,0.45]],8,wh)
	b.bx(Vector3(0,7.4,14),Vector3(40,0.9,1.6),wh); b.bx(Vector3(-11,12,0),Vector3(7.5,21,7.5),wh)
	for e in 4: b.box(Transform3D(Basis(Vector3.UP,e*PI/2),Vector3(-11,18,0)+Basis(Vector3.UP,e*PI/2)*Vector3(0,0,3.8)),Vector3(2.6,5,0.2),dk)
	b.bx(Vector3(-11,23,0),Vector3(9,1.2,9),wh); b.loft(Transform3D(Basis(),Vector3(-11,23.4,0)),[[0,3,3],[3,2.6,2.6],[4,0.8,0.8],[6,1.1,1.0],[9,0.7,0.7],[10.4,0.5,0.5],[10.8,0.05,0.05]],12,wh); put(b,o,-0.5,9000); circ(o,22)
	# Place du 1er Novembre: winged victory obelisk
	o = at(-0.6494,35.7033); b = ML.MB.new(); b.bx(Vector3(0,0.4,0),Vector3(7,0.9,7),Color(0.8,0.78,0.72)); b.bx(Vector3(0,1.5,0),Vector3(4,2,4),wh); b.loft(Transform3D(Basis(),Vector3(0,2,0)),[[0,1.3,1.3],[15,0.8,0.8],[15.6,1.2,1.2],[16,0.3,0.3]],4,Color(0.88,0.86,0.80)); b.ball(Vector3(0,18,0),Vector3(0.4,1.2,0.4),Color(0.35,0.42,0.34))
	for s in [-1,1]: b.box(Transform3D(Basis(Vector3.BACK,s*0.6),Vector3(s*0.9,18.6,0)),Vector3(1.8,0.8,0.12),Color(0.35,0.42,0.34))
	put(b,o); circ(o,4.2); W.skipb.append(Vector3(o.x,o.z,8))
	# theatre front
	o = at(-0.6502,35.7034); b = ML.MB.new(); W.skipb.append(Vector3(o.x,o.z,26)); b.bx(Vector3(0,7,0),Vector3(34,16,24),wh); b.bx(Vector3(0,16,0),Vector3(36,1.4,26),Color(0.86,0.80,0.68))
	for s in [-1,1]: b.bx(Vector3(s*14,17,10),Vector3(6,8,6),wh); b.loft(Transform3D(Basis(),Vector3(s*14,21,10)),[[0,3.4,3.4],[2.5,2.8,2.8],[4.2,0.8,0.8],[5.5,0.1,0.1]],14,Color(0.35,0.55,0.52))
	for q in 6: b.loft(Transform3D(Basis(),Vector3(-10+q*4,0,13)),[[0,0.6,0.6],[9,0.5,0.5]],10,Color(0.9,0.86,0.76))
	b.bx(Vector3(0,9.6,13),Vector3(24,1,2.4),wh); put(b,o,PI*0.5); circ(o,17)
	# Ibn Badis great mosque
	o = at(-0.6062,35.6977); b = ML.MB.new(); W.skipb.append(Vector3(o.x,o.z,85)); b.bx(Vector3(0,0.6,0),Vector3(120,1.6,100),Color(0.84,0.80,0.72)); b.bx(Vector3(-8,9,0),Vector3(70,17,70),wh); b.bx(Vector3(-8,14,0),Vector3(70.6,2,70.6),Color(0.12,0.42,0.34))
	b.loft(Transform3D(Basis(),Vector3(-8,17,0)),[[0,19,19],[4,19.4,19.4],[11,15,15],[17,7,7],[19.5,0.3,0.3]],28,Color(0.80,0.70,0.45)); for s in [-1,1]: for t in [-1,1]: b.loft(Transform3D(Basis(),Vector3(-8+s*27,17,t*27)),[[0,5,5],[3,4.6,4.6],[6,1.8,1.8],[7,0.1,0.1]],14,Color(0.12,0.42,0.34))
	b.bx(Vector3(44,38,30),Vector3(11,76,11),wh); for q in 6: b.bx(Vector3(44,12+q*11,30),Vector3(11.3,1.4,11.3),Color(0.12,0.42,0.34))
	b.bx(Vector3(44,77,30),Vector3(14,1.6,14),wh); b.bx(Vector3(44,84,30),Vector3(7,13,7),wh); b.loft(Transform3D(Basis(),Vector3(44,90,30)),[[0,3.8,3.8],[4,3,3],[8,0.6,0.6],[12,0.1,0.1]],12,Color(0.80,0.70,0.45)); put(b,o,0.2,9000); circ(o,38); circ(o+Vector3(44,0,-30).rotated(Vector3.UP,0.2),8)
	# Bahia towers
	o = at(-0.6250,35.7113); W.skipb.append(Vector3(o.x,o.z,42)); b = ML.MB.new(); b.bx(Vector3(0,4,0),Vector3(76,9,34),Color(0.86,0.84,0.80))
	for s in [-1,1]:
		for f in 25: b.bx(Vector3(s*22,9+f*3.6,0),Vector3(21,2.2,24),Color(0.30,0.44,0.54)); b.bx(Vector3(s*22,10.8+f*3.6,0),Vector3(22.4,1.4,25.4),wh)
		b.bx(Vector3(s*22,101,0),Vector3(14,5,16),wh); b.loft(Transform3D(Basis(),Vector3(s*22,103,0)),[[0,0.3,0.3],[14,0.08,0.08]],6,dk)
	put(b,o,0.5,9000); circ(o+Vector3(22,0,0).rotated(Vector3.UP,0.5),17); circ(o-Vector3(22,0,0).rotated(Vector3.UP,0.5),17)
	_stadium(at(-0.5495,35.7285),128,104,27,true); _stadium(at(-0.6365,35.6833),92,68,15,false)
	# station with its minaret-like clock tower
	o = at(-0.6366,35.6964); b = ML.MB.new(); W.skipb.append(Vector3(o.x,o.z,32)); b.bx(Vector3(0,5,0),Vector3(60,12,18),wh); b.bx(Vector3(18,14,6),Vector3(7,30,7),wh); b.bx(Vector3(18,24,6),Vector3(7.3,3,7.3),Color(0.16,0.42,0.40)); b.bx(Vector3(18,31,6),Vector3(4,5,4),wh); b.loft(Transform3D(Basis(),Vector3(18,33,6)),[[0,2.2,2.2],[2,1.8,1.8],[3.4,0.1,0.1]],12,Color(0.16,0.42,0.40)); b.loft(Transform3D(Basis(),Vector3(-6,11,0)),[[0,7,7],[4,6,6],[7,0.2,0.2]],16,Color(0.16,0.42,0.40)); put(b,o,0.4); circ(o,14); circ(o+Vector3(20,0,0).rotated(Vector3.UP,0.4),10); circ(o-Vector3(20,0,0).rotated(Vector3.UP,0.4),10)
	# port cranes and containers
	b = ML.MB.new(); o = at(-0.6365,35.7117); o.y = maxf(o.y,1.5)
	for q in 5:
		var x := -200.0+q*95.0; var c := Color(0.86,0.36,0.08) if q%2 else Color(0.10,0.34,0.62); for s in [-1,1]: for t in [-1,1]: b.bx(Vector3(x+s*7,13,t*8),Vector3(1.1,27,1.1),c)
		b.bx(Vector3(x,27,0),Vector3(16,2,18),c); b.bx(Vector3(x,29,-14),Vector3(2.2,2,64),c); b.box(Transform3D(Basis(Vector3.RIGHT,0.5),Vector3(x,38,-8)),Vector3(0.6,0.6,36),c); b.bx(Vector3(x,34,2),Vector3(1.4,14,1.4),c)
	for q in 60: b.bx(Vector3(-250+(q%15)*28,1.4+(q/15%2)*2.6,24+(q/30)*8),Vector3(12.2,2.6,2.45),[Color(0.65,0.12,0.10),Color(0.10,0.30,0.58),Color(0.86,0.50,0.10),Color(0.14,0.46,0.28),Color(0.80,0.80,0.78)][(q*7)%5])
	put(b,o,-0.12,6000)
	# airport control tower and parked airliners
	o = at(-0.6170,35.6232); b = ML.MB.new(); b.loft(Transform3D(),[[0,3.2,3.2],[30,2.4,2.4],[31,5,5],[35,5.8,5.8],[36,4,4],[37,0.1,0.1]],12,wh); b.loft(Transform3D(),[[31.6,5.4,5.4],[34.4,5.9,5.9]],12,Color(0.16,0.26,0.32)); put(b,o); circ(o,3.6)
	for q in 3: var p := at(-0.6150+q*0.0011,35.6222); b = ML.MB.new(); _plane(b); put(b,p,2.6,2500); circ(p,2.4)
	# Cap Falcon lighthouse
	o = at(-0.7992,35.7689); b = ML.MB.new(); b.loft(Transform3D(),[[-2,3,3],[24,2,2],[24.4,3,3],[25,3,3],[25,1.6,1.6],[28,1.6,1.6],[29.4,0.1,0.1]],14,wh); put(b,o,0,9000); circ(o,3.2)
	_runway()
	for q in W.places: if q[2] == "fuel": _fuel(Vector3(q[3],0,q[4]))
static func _alger() -> void: # own simplified models at the real coordinates
	var wh := Color(0.96,0.95,0.92); var con := Color(0.80,0.79,0.75); var dk := Color(0.22,0.24,0.26); var gold := Color(0.80,0.68,0.38)
	# Maqam Echahid: three palm leaves of 92 m that meet over a ring
	var o := at(3.0699,36.7457); var b := ML.MB.new(); W.skipb.append(Vector3(o.x,o.z,48)); b.loft(Transform3D(),[[-3,44,44],[0.5,44,44],[0.6,43,43],[0.7,0.1,0.1]],36,Color(0.72,0.69,0.62)); b.loft(Transform3D(),[[0,8,8],[1.2,8,8],[1.3,0.1,0.1]],24,con)
	for k in 3:
		var B := Basis(Vector3.UP,TAU*k/3); var R0 := []; var N := 26
		for i in N+1:
			var t := float(i)/N; var y := 92.0*t; var c := 4.2+20.0*pow(1.0-t,2.3)+(3.0*smoothstep(0.86,1.0,t)); var wd := 7.0*pow(1.0-t,1.4)+3.1-1.2*smoothstep(0.7,1.0,t); var th := 3.0*(1.0-t)+1.5
			var row := PackedVector3Array(); for q in [Vector2(c-th*0.5,-wd),Vector2(c+th*0.7,-wd*0.55),Vector2(c+th,0),Vector2(c+th*0.7,wd*0.55),Vector2(c-th*0.5,wd),Vector2(c-th*0.9,0),Vector2(c-th*0.5,-wd)]: row.append(B*Vector3(q.x,y,q.y))
			R0.append(row)
		b.grid(R0,1.0,con); var f: Vector3 = B*Vector3(29,0,0); b.box(Transform3D(B,f+Vector3(0,4,0)),Vector3(3,7,3),dk); b.loft(Transform3D(Basis(),f+Vector3(0,7.5,0)),[[0,0.9,0.7],[3.2,1.1,0.8],[4.0,0.5,0.5],[4.8,0.1,0.1]],10,Color(0.30,0.32,0.28)); circ(o+B*Vector3(23,0,0),5.5); circ(o+f,2.2)
	b.loft(Transform3D(),[[50,6.5,6.5],[52,9,9],[58,9,9],[60,6.5,6.5]],24,Color(0.55,0.54,0.50)); b.loft(Transform3D(),[[60,5.0,5.0],[63,4.8,4.8],[67,2.5,2.5],[68.4,0.1,0.1]],20,con); var mm := MeshInstance3D.new(); var mt := StandardMaterial3D.new(); mt.vertex_color_use_as_albedo = true; mt.vertex_color_is_srgb = true; mt.cull_mode = BaseMaterial3D.CULL_DISABLED; mt.roughness = 0.9; mm.mesh = b.commit(ArrayMesh.new(),mt); mm.position = o; mm.visibility_range_end = 14000; W.add_child(mm)
	# Djamaa El Djazair: square prayer hall, dome, colonnade and the 265 m minaret
	var ty := 1.179; o = at(3.13799,36.7358)+Vector3(0,0,165).rotated(Vector3.UP,ty); o.y = hgt(o.x,o.z); b = ML.MB.new(); W.skipb.append(Vector3(o.x,o.z,225)); b.bx(Vector3(0,0,0),Vector3(150,3,300),Color(0.84,0.81,0.74)); b.bx(Vector3(0,22,70),Vector3(145,44,145),wh); b.bx(Vector3(0,40,70),Vector3(146,3,146),gold*0.95); b.bx(Vector3(0,46,70),Vector3(90,6,90),wh)
	b.loft(Transform3D(Basis(),Vector3(0,48,70)),[[0,25,25],[7,25.6,25.6],[14,23,23],[22,14,14],[27,4,4],[29,0.8,0.8],[36,0.1,0.1]],36,Color(0.88,0.86,0.80)); for s in [-1,1]: for q in 9: b.bx(Vector3(s*68,8,-10-q*14.5),Vector3(4,16,4),wh)
	for s in [-1,1]: b.bx(Vector3(s*68,17,-68),Vector3(8,2,132),wh)
	b.bx(Vector3(0,4,-142),Vector3(110,8,14),wh); great_minaret(b,Transform3D(Basis(),Vector3(0,0,-165))); put(b,o,ty,16000); circ(o+Vector3(0,0,-165).rotated(Vector3.UP,ty),17); for x in [-45,0,45]: for z in [25,70,115]: circ(o+Vector3(x,0,z).rotated(Vector3.UP,ty),29)
	# Notre-Dame d'Afrique above Bologhine
	o = at(3.0426,36.8011); b = ML.MB.new(); W.skipb.append(Vector3(o.x,o.z,42)); var st := Color(0.86,0.78,0.62); b.bx(Vector3(0,-3,0),Vector3(52,8,40),Color(0.82,0.78,0.70)); b.bx(Vector3(4,8,0),Vector3(30,16,20),st); b.loft(Transform3D(Basis(),Vector3(4,15,0)),[[0,9,9],[7,9,9],[8,9.6,9.6],[13,8.4,8.4],[18,5,5],[21,1,1],[22,1.6,1.6],[25,1.2,1.2],[27,0.1,0.1]],24,Color(0.72,0.74,0.72)); b.bx(Vector3(-15,16,0),Vector3(7.5,34,7.5),st); b.loft(Transform3D(Basis(),Vector3(-15,33,0)),[[0,4,4],[3,3.8,3.8],[7,1.5,1.5],[9,0.1,0.1]],14,Color(0.72,0.74,0.72))
	for s in [-1,1]: for q in 3: b.loft(Transform3D(Basis(),Vector3(-6+q*10,14,s*10)),[[0,3,3],[4,3,3],[7,1.6,1.6],[8.5,0.1,0.1]],12,st*0.96)
	put(b,o,0.6,9000); circ(o,21)
	# Grande Poste: white neo-Moorish hall with two small domes and three arches
	o = at(3.0596,36.7731); b = ML.MB.new(); W.skipb.append(Vector3(o.x,o.z,26)); b.bx(Vector3(0,9,0),Vector3(44,20,30),wh); b.bx(Vector3(0,19.4,0),Vector3(46,1.2,32),Color(0.88,0.82,0.70)); b.bx(Vector3(0,1,17),Vector3(30,2.2,6),Color(0.80,0.77,0.70))
	for q in 3: b.bx(Vector3(-8+q*8,7.5,15.2),Vector3(5,11,0.6),dk); b.loft(Transform3D(Basis(Vector3.RIGHT,PI/2),Vector3(-8+q*8,13,15.5)),[[-0.6,2.5,2.5],[0.1,2.5,2.5],[0.12,0.05,0.05]],16,dk)
	for s in [-1,1]: b.bx(Vector3(s*17,21,10),Vector3(9,8,9),wh); b.loft(Transform3D(Basis(),Vector3(s*17,25,10)),[[0,4,4],[2.4,3.8,3.8],[5,1.6,1.6],[6.2,0.1,0.1]],16,wh*0.98)
	put(b,o,0.5); circ(o,20)
	_stadium(at(2.99486,36.75975),128,100,22,false); _stadium(at(3.1220,36.6939),118,92,26,true)
	# port cranes below the front de mer, control tower and airliners
	b = ML.MB.new(); o = at(3.0720,36.7655); o.y = maxf(o.y,1.6)
	for q in 5: var x := -170.0+q*85.0; var c := Color(0.12,0.36,0.66) if q%2 else Color(0.86,0.36,0.08); for s in [-1,1]: for t in [-1,1]: b.bx(Vector3(x+s*7,13,t*8),Vector3(1.1,27,1.1),c); if s == 1 and t == 1: b.bx(Vector3(x,27,0),Vector3(16,2,18),c); b.bx(Vector3(x,29,-14),Vector3(2.2,2,64),c); b.bx(Vector3(x,34,2),Vector3(1.4,14,1.4),c)
	put(b,o,-0.75,6000); o = at(3.2097,36.6990); W.skipb.append(Vector3(o.x,o.z,14)); b = ML.MB.new(); b.loft(Transform3D(),[[0,3.6,3.6],[48,2.8,2.8],[50,6,6],[55,6.8,6.8],[56,4,4],[57,0.1,0.1]],14,wh); b.loft(Transform3D(),[[50.6,6.3,6.3],[54.4,6.9,6.9]],14,Color(0.16,0.26,0.32)); put(b,o,0,9000); circ(o,4)
	for q in 4: var p := at(3.2120+q*0.0012,36.6975); b = ML.MB.new(); _plane(b); put(b,p,2.9,2500); circ(p,2.4)
	_runway()
	for q in W.places: if q[2] == "fuel": _fuel(Vector3(q[3],0,q[4]))
static func _ann() -> void: # own simplified models at the real coordinates
	var wh := Color(0.95,0.93,0.87); var st := Color(0.86,0.76,0.60); var gold := Color(0.80,0.68,0.38); var rust := Color(0.42,0.27,0.20); var dk := Color(0.24,0.25,0.27)
	# Saint Augustine: basilica on its hill, two square towers in front, dome over the crossing
	var o := at(7.7447,36.8819); var b := ML.MB.new(); W.skipb.append(Vector3(o.x,o.z,46)); b.bx(Vector3(0,-1,0),Vector3(52,4,78),st*0.86); b.bx(Vector3(0,9,4),Vector3(20,18,58),wh); b.bx(Vector3(0,7,10),Vector3(40,14,16),wh); for s in [-1,1]: b.bx(Vector3(s*13,5,6),Vector3(7,10,52),wh*0.96)
	b.box(Transform3D(Basis(Vector3.BACK,PI/4),Vector3(0,18,4)),Vector3(14.2,14.2,57),Color(0.66,0.36,0.24)); b.loft(Transform3D(Basis(),Vector3(0,20,10)),[[0,8.4,8.4],[8,8.4,8.4],[8.4,9.0,9.0],[13,7.8,7.8],[17,4.6,4.6],[19,1.2,1.2],[23,0.1,0.1]],24,gold*0.92); b.loft(Transform3D(Basis(),Vector3(0,5,34)),[[0,8,8],[8,8,8],[13,4,4],[14,0.1,0.1]],18,wh)
	for s in [-1,1]:
		b.bx(Vector3(s*10,15,-26),Vector3(8,34,8),wh); for y in [12.0,22.0,31.0]: b.bx(Vector3(s*10,y,-26),Vector3(8.6,1.0,8.6),st)
		b.loft(Transform3D(Basis(),Vector3(s*10,32,-26)),[[0,3.6,3.6],[3,3.5,3.5],[6,2.2,2.2],[8,0.6,0.6],[11,0.1,0.1]],14,gold*0.92); for y in [15.0,25.0]: b.bx(Vector3(s*10,y,-30.05),Vector3(2.0,4.4,0.2),dk)
	for q in 3: b.bx(Vector3(-5.4+q*5.4,4.6,-25.2),Vector3(3.2,7.6,0.6),dk*1.2)
	b.loft(Transform3D(Basis(Vector3.RIGHT,PI/2),Vector3(0,14,-25.4)),[[-0.3,3.0,3.0],[0.4,3.0,3.0]],20,Color(0.26,0.40,0.52)); put(b,o,0.5,9000); for q in 4: circ(o+Vector3(0,0,-24+q*16).rotated(Vector3.UP,0.5),14)
	_stadium(at(7.7331,36.8859),124,98,20,false); _stadium(at(7.7575,36.9078),76,52,9,false)
	# lighthouse of Cap de Garde
	o = at(7.7829,36.9661); b = ML.MB.new(); b.bx(Vector3(0,3,0),Vector3(16,8,10),wh); b.loft(Transform3D(),[[-2,3.0,3.0],[17,2.4,2.4],[17.4,3.2,3.2],[18,3.2,3.2],[18,1.8,1.8],[21,1.8,1.8],[22.6,0.1,0.1]],14,wh); put(b,o,0,9000); circ(o,6)
	# steelworks of El Hadjar: two blast furnaces, stoves, chimneys
	o = at(7.7022,36.7948); W.skipb.append(Vector3(o.x,o.z,95)); b = ML.MB.new(); b.bx(Vector3(0,0.2,0),Vector3(180,1,110),Color(0.36,0.33,0.30)); b.bx(Vector3(0,9,38),Vector3(150,18,26),Color(0.48,0.50,0.52))
	for s in [-1,1]:
		var c := Vector3(s*42,0,-8); b.loft(Transform3D(Basis(),c),[[0,9,9],[14,8,8],[22,9.5,9.5],[46,6,6],[52,3,3],[62,2.4,2.4],[63,0.1,0.1]],18,rust); for q in 3: b.loft(Transform3D(Basis(),c+Vector3(s*(16+q*9.5),0,4)),[[0,3.8,3.8],[34,3.8,3.8],[38,1.6,1.6],[39,0.1,0.1]],14,rust*1.25)
		_bar(b,c+Vector3(0,60,0),c+Vector3(s*30,8,22),2.2,dk); b.loft(Transform3D(Basis(),Vector3(s*78,0,-34)),[[0,4.2,4.2],[88,2.2,2.2],[88.4,0.1,0.1]],14,Color(0.72,0.30,0.22)); circ(o+c,11); circ(o+Vector3(s*78,0,-34),5); circ(o+c+Vector3(s*25,0,4),14)
	put(b,o,0.0,9000); for q in 7: circ(o+Vector3(-66+q*22,0,38),14)
	# port cranes, control tower, airliners
	b = ML.MB.new(); o = at(7.7672,36.8925); o.y = maxf(o.y,1.6)
	for q in 3: var x := -90.0+q*85.0; var c := Color(0.12,0.36,0.66) if q%2 else Color(0.86,0.36,0.08); for s in [-1,1]: for t in [-1,1]: b.bx(Vector3(x+s*7,13,t*8),Vector3(1.1,27,1.1),c); if s == 1 and t == 1: b.bx(Vector3(x,27,0),Vector3(16,2,18),c); b.bx(Vector3(x,29,-14),Vector3(2.2,2,64),c); b.bx(Vector3(x,34,2),Vector3(1.4,14,1.4),c)
	put(b,o,1.2,6000); o = at(7.8112,36.8236); W.skipb.append(Vector3(o.x,o.z,10)); b = ML.MB.new(); b.loft(Transform3D(),[[0,3.0,3.0],[24,2.4,2.4],[25,5,5],[29,5.6,5.6],[30,4,4],[31,0.1,0.1]],12,wh); b.loft(Transform3D(),[[25.6,5.2,5.2],[28.4,5.7,5.7]],12,Color(0.16,0.26,0.32)); put(b,o); circ(o,3.6)
	for l in W.J_line: if l[0] == "apron": for q in 2: var c := Vector2.ZERO; for v in l[1]: c += Vector2(v[0],v[1])/l[1].size(); if q == 1: var p := Vector3(c.x,W.terr(c.x,c.y),c.y); b = ML.MB.new(); _plane(b); put(b,p,0.9,2500); circ(p,2.4)
	_runway()
	for q in W.places: if q[2] == "fuel": _fuel(Vector3(q[3],0,q[4]))
static func top(x: float, z: float) -> float: return W.ground(x,z) # surface of the bridge here
static func _show(b: ML.MB, o: Vector3, vis := 9000.0) -> void: # both sides visible
	var mm := MeshInstance3D.new(); var mt := StandardMaterial3D.new(); mt.vertex_color_use_as_albedo = true; mt.vertex_color_is_srgb = true; mt.cull_mode = BaseMaterial3D.CULL_DISABLED; mt.roughness = 0.9; mm.mesh = b.commit(ArrayMesh.new(),mt); mm.position = o; mm.visibility_range_end = vis; W.add_child(mm)
static func _bar(b: ML.MB, p: Vector3, q: Vector3, w: float, c: Color) -> void: # a straight cable or beam
	var d := q-p; var l := d.length(); if l < 0.05: return
	var z := d/l; var x := (Vector3.UP.cross(z) if absf(z.y) < 0.98 else Vector3.RIGHT).normalized(); b.box(Transform3D(Basis(x,z.cross(x),z),(p+q)*0.5),Vector3(w,w,l),c)
static func _hang(A: Vector2, B: Vector2, hw: float, tall: float, tw: float, stone: Color) -> void: # hanging bridge: two portals, main cables, hangers
	var d := (B-A).normalized(); var r := Vector2(-d.y,d.x); var L := A.distance_to(B); var o := Vector3(A.x,0,A.y); var b := ML.MB.new(); var cb := Color(0.30,0.31,0.33); W.dks.bare.append(Vector3((A.x+B.x)/2,(A.y+B.y)/2,L*0.5+4)); var T := []
	for e in [A,B]:
		var y := top(e.x,e.y); T.append(y+tall)
		for s in [-1.0,1.0]: var q: Vector2 = e+r*s*(hw+tw*0.5+0.5); var g := minf(hgt(q.x,q.y),y-6.0); b.box(Transform3D(Basis(Vector3.UP,atan2(-d.y,d.x)),Vector3(q.x,(g+y+tall)*0.5,q.y)-o),Vector3(tw,y+tall-g,tw),stone); circ(Vector3(q.x,0,q.y),tw*0.6)
		b.box(Transform3D(Basis(Vector3.UP,atan2(-d.y,d.x)),Vector3(e.x,y+tall-tw*0.5,e.y)-o),Vector3(tw*0.9,tw,hw*2+tw*2),stone); b.box(Transform3D(Basis(Vector3.UP,atan2(-d.y,d.x)),Vector3(e.x,y+tall+0.3,e.y)-o),Vector3(tw*1.4,0.7,hw*2+tw*2.6),stone*0.9)
	var n := maxi(8,int(L/5.0))
	for s in [-1.0,1.0]:
		var pv := Vector3.ZERO
		for k in n+1:
			var t := float(k)/n; var c: Vector2 = A.lerp(B,t)+r*s*(hw+0.45); var y := top(A.lerp(B,t).x,A.lerp(B,t).y); var sag := lerpf(T[0],T[1],t)-(4.0*t*(1.0-t))*(minf(T[0],T[1])-y-1.6 if tall > 3 else 1.0); var q := Vector3(c.x,maxf(sag,y+1.2),c.y)-o
			if k > 0: _bar(b,pv,q,0.34 if hw > 2.5 else 0.16,cb)
			if k > 0 and k < n: _bar(b,q,Vector3(c.x,y,c.y)-o,0.12 if hw > 2.5 else 0.06,cb)
			pv = q
		for e in [[A,-1.0,T[0]],[B,1.0,T[1]]]: var c: Vector2 = e[0]+r*s*(hw+0.45); var a: Vector2 = c+d*e[1]*tall*1.7; _bar(b,Vector3(c.x,e[2],c.y)-o,Vector3(a.x,hgt(a.x,a.y),a.y)-o,0.34 if hw > 2.5 else 0.16,cb)
	_show(b,o)
static func _line(ps: Array) -> Array: # follow the road between two points: [place, direction, metres]
	var r: PackedVector2Array = W.route(Vector3(ps[0].x,top(ps[0].x,ps[0].y),ps[0].y),Vector3(ps[1].x,top(ps[1].x,ps[1].y),ps[1].y)); var o := []; var s := 0.0
	for k in range(1,r.size()): var l := r[k].distance_to(r[k-1]); var n := maxi(1,ceili(l/3.0)); if l > 0.05: for q in n: o.append([r[k-1].lerp(r[k],float(q)/n),(r[k]-r[k-1])/l,s+l*q/n]); if q == n-1: s += l
	return o
static var piers := [] # feet of the big bridges, checked by the tests
static func _free(p: Vector2, r: float) -> bool: # no lower road passes where this foot stands
	var y := top(p.x,p.y); var c: Vector2i = W.ck(p.x,p.y)
	for a in range(-1,2): for b in range(-1,2):
		var ci: int = (c.y+b)*W.NCX+c.x+a
		for k in range(W.pofs[ci],W.pofs[ci+1]):
			var e: int = W.pcs[3*k]
			for i in range(W.eof[e]+W.pcs[3*k+1],W.eof[e]+W.pcs[3*k+2]):
				if p.distance_to(Geometry2D.get_closest_point_to_segment(p,W.dks.pt(i),W.dks.pt(i+1))) < W.ew(e)*0.5+r and y-W.eground(e,p.x,p.y) > 3.0: return false
	return true
static func _cst() -> void: # own simplified models at the real coordinates; levels come from the bridge data
	var st := Color(0.78,0.70,0.56); var con := Color(0.86,0.86,0.84); var wh := Color(0.95,0.94,0.90); W.dks.bare.clear(); piers.clear()
	_hang(Vector2(-78,-783),Vector2(30,-887),4.6,17.0,3.6,st)      # Sidi M'Cid
	_hang(Vector2(-13,-166),Vector2(64,-110),1.9,9.0,2.2,st)       # Mellah Slimane footbridge
	# Salah Bey: white pylons with a fan of stays on the axis edges of the viaduct
	for P0 in [Vector2(150,622),Vector2(-165,1064)]: W.dks.bare.append(Vector3(P0.x,P0.y,0.1))
	var l := _line([Vector2(-165,1064),Vector2(150,622)]); var b := ML.MB.new(); var o := Vector3(0,0,0); var tot: float = l[-1][2] if l.size() else 0.0
	for f in [0.14,0.38,0.62,0.86]:
		var i := clampi(int(f*l.size()),0,l.size()-1)
		for t in range(0,14): var h := clampi(i+(t+1)/2*(1 if t%2 else -1),0,l.size()-1); if _free(l[h][0],5.0): i = h; break
		var c: Vector2 = l[i][0]; piers.append([c,3.6]); var d: Vector2 = l[i][1]; var r := Vector2(-d.y,d.x); var y := top(c.x,c.y); var g := hgt(c.x,c.y); if y-g < 6.0: continue
		W.dks.bare.append(Vector3(c.x,c.y,62)); var B := Basis(Vector3.UP,atan2(-d.y,d.x)); b.box(Transform3D(B,Vector3(c.x,(g+y)*0.5-1.5,c.y)),Vector3(4.2,y-g-1.5,7.0),con); circ(Vector3(c.x,0,c.y),0.1)
		for s in [-1.0,1.0]:
			var q: Vector2 = c+r*s*6.6; _bar(b,Vector3(q.x,y-3.0,q.y),Vector3(q.x,y+34.0,q.y),1.7,con); b.box(Transform3D(B,Vector3(c.x+r.x*s*4.5,y-2.2,c.y+r.y*s*4.5)),Vector3(3.0,1.8,5.6),con)
			for k in 7:
				for e in [-1.0,1.0]: var j := clampi(i+int(e*(3+k*2.6)),0,l.size()-1); var a: Vector2 = l[j][0]+Vector2(-l[j][1].y,l[j][1].x)*s*5.4; _bar(b,Vector3(q.x,y+13.0+k*3.2,q.y),Vector3(a.x,top(l[j][0].x,l[j][0].y),a.y),0.17,Color(0.93,0.93,0.95))
	_show(b,o,14000)
	# Sidi Rached: stone viaduct, one round arch after another
	l = _line([Vector2(69,287),Vector2(-263,99)]); b = ML.MB.new(); var i0 := 0
	W.dks.bare.append(Vector3(-100,190,240))
	while i0 < l.size()-2:
		var c0: Vector2 = l[i0][0]; var big := top(c0.x,c0.y)-hgt(c0.x,c0.y) > 45.0; var step := 11 if big else 5; var i1 := mini(i0+step,l.size()-1)
		if top(l[i1][0].x,l[i1][0].y)-hgt(l[i1][0].x,l[i1][0].y) > 4.0: for t in range(0,13): var h := clampi(i1+(t+1)/2*(1 if t%2 else -1),i0+2,l.size()-1); if _free(l[h][0],4.6): i1 = h; break
		var c1: Vector2 = l[i1][0]; var d := (c1-c0).normalized(); var r := Vector2(-d.y,d.x); var L := c0.distance_to(c1); var y0 := top(c0.x,c0.y)-0.9; var y1 := top(c1.x,c1.y)-0.9; var g := hgt(c0.x,c0.y)
		if y0-g > 1.0: b.box(Transform3D(Basis(Vector3.UP,atan2(-d.y,d.x)),Vector3(c0.x,(g+y0)*0.5-0.5,c0.y)),Vector3(3.4,y0-g+1.0,8.6),st); circ4(c0,2.6,y0); piers.append([c0,4.4])
		var R := (L-3.4)*0.5; var pr := []
		for k in 13:
			var t := float(k)/12; var u := 1.7+t*(L-3.4); var ay := lerpf(y0,y1,u/L); var hh := minf(R,maxf(1.0,ay-hgt(c0.lerp(c1,u/L).x,c0.lerp(c1,u/L).y))); pr.append([c0.lerp(c1,u/L),ay,ay-0.8-hh+hh*sin(PI*t)])
		for k in 12:
			for s in [-1.0,1.0]: var e: Vector2 = r*s*4.2; var p: Array = pr[k]; var q: Array = pr[k+1]; b.quad(Vector3(p[0].x+e.x,p[2],p[0].y+e.y),Vector3(q[0].x+e.x,q[2],q[0].y+e.y),Vector3(q[0].x+e.x,q[1],q[0].y+e.y),Vector3(p[0].x+e.x,p[1],p[0].y+e.y),st)
			var p: Array = pr[k]; var q: Array = pr[k+1]; var e := r*4.2; b.quad(Vector3(p[0].x-e.x,p[2],p[0].y-e.y),Vector3(q[0].x-e.x,q[2],q[0].y-e.y),Vector3(q[0].x+e.x,q[2],q[0].y+e.y),Vector3(p[0].x+e.x,p[2],p[0].y+e.y),st*0.7)
		i0 = i1
	_show(b,Vector3.ZERO,12000)
	# Monument aux morts: Roman arch on the rock above the gorge
	o = at(6.61368,36.37520); b = ML.MB.new(); W.skipb.append(Vector3(o.x,o.z,22)); for s in [-1,1]: b.bx(Vector3(s*6.2,9,0),Vector3(5.2,20,8),st); b.bx(Vector3(s*6.2,0.6,0),Vector3(6.4,2.4,9.2),st*0.9)
	b.bx(Vector3(0,20.5,0),Vector3(17.6,5.0,8.0),st); b.bx(Vector3(0,17.6,0),Vector3(18.6,0.8,9.0),st*1.06); b.bx(Vector3(0,23.2,0),Vector3(19.0,0.8,9.4),st*1.06); b.loft(Transform3D(Basis(),Vector3(0,23.6,0)),[[0,1.1,1.1],[1.0,1.0,1.0],[1.1,0.5,0.4],[3.6,0.7,0.5],[4.6,0.3,0.3],[5.0,0.32,0.32],[5.4,0.1,0.1]],10,Color(0.28,0.40,0.34)); for s in [-1,1]: b.box(Transform3D(Basis(Vector3.FORWARD,s*0.5),Vector3(s*1.2,28.0,0.3)),Vector3(0.5,3.2,0.3),Color(0.28,0.40,0.34))
	put(b,o,1.42,7000); for s in [-1,1]: circ(o+Vector3(s*6.2,0,0).rotated(Vector3.UP,1.42),3.6)
	# Mosque and university Emir Abdelkader: hall, 65 m dome, two minarets of 107 m
	o = at(6.60328,36.34692); b = ML.MB.new(); W.skipb.append(Vector3(o.x,o.z,95)); var gr := Color(0.24,0.50,0.40); b.bx(Vector3(0,-1,0),Vector3(84,6,150),Color(0.84,0.81,0.74)); b.bx(Vector3(0,11,18),Vector3(76,20,88),wh); b.bx(Vector3(0,21.4,18),Vector3(78,1.6,90),Color(0.80,0.70,0.48)); b.bx(Vector3(0,26,18),Vector3(44,10,44),wh); b.loft(Transform3D(Basis(),Vector3(0,30,18)),[[0,19,19],[6,19.6,19.6],[7,20.4,20.4],[14,19,19],[22,14,14],[28,7,7],[31,1.5,1.5],[33,1.0,1.0],[37,0.1,0.1]],32,gr)
	for s in [-1,1]:
		b.bx(Vector3(s*33,41,-34),Vector3(8,86,8),wh); for k in 6: b.bx(Vector3(s*33,16+k*12,-34),Vector3(8.2,1.2,8.2),gr)
		b.bx(Vector3(s*33,85,-34),Vector3(10.4,1.4,10.4),Color(0.80,0.70,0.48)); b.bx(Vector3(s*33,92,-34),Vector3(5,13,5),wh); b.loft(Transform3D(Basis(),Vector3(s*33,98,-34)),[[0,3,3],[2,3.2,3.2],[5,1.8,1.8],[7,0.4,0.4],[10,0.1,0.1]],14,gr); for q in 4: b.bx(Vector3(s*36,5,-44-q*8),Vector3(2.4,10,2.4),wh); circ(o+Vector3(s*33,0,-34).rotated(Vector3.UP,-0.36),6.5)
	put(b,o,-0.36,12000); for x in [-24,0,24]: for z in [-14,10,34,54]: circ(o+Vector3(x,0,z).rotated(Vector3.UP,-0.36),15)
	_stadium(at(6.62595,36.3494),118,92,20,false); _runway(); _river()
	for q in W.places: if q[2] == "fuel": _fuel(Vector3(q[3],0,q[4]))
static func circ4(p: Vector2, r: float, y: float) -> void: # blocks only below y, so cars on the bridge are free
	for a in range(floori((p.x-r)/24),floori((p.x+r)/24)+1): for b in range(floori((p.y-r)/24),floori((p.y+r)/24)+1): var k := Vector2i(a,b); if not W.ccells.has(k): W.ccells[k] = []
	for a in range(floori((p.x-r)/24),floori((p.x+r)/24)+1): for b in range(floori((p.y-r)/24),floori((p.y+r)/24)+1): W.ccells[Vector2i(a,b)].append([null,Vector4(p.x,p.y,r,y)])
static func _river() -> void: # the Rhumel along its real course
	var J: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GeoWorld.DIR[W.id]+"places.json")); var R: Array = J.get("river",[]); var mt := StandardMaterial3D.new(); mt.albedo_color = Color(0.30,0.42,0.38); mt.roughness = 0.12; mt.metallic_specular = 0.7; mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	var k0 := 0
	while k0 < R.size()-1:
		var k1 := mini(k0+60,R.size()-1); var b := ML.MB.new(); var o := Vector3(R[k0][0],0,R[k0][1]); var pl := []
		for k in range(k0,k1+1):
			var a: Array = R[maxi(k-1,0)]; var c: Array = R[mini(k+1,R.size()-1)]; var d := Vector2(c[0]-a[0],c[1]-a[1]).normalized(); var r := Vector2(-d.y,d.x)*7.0; var y := float(R[k][2]); for u in [-1.0,-0.5,0.0,0.5,1.0]: for v in [-10.0,0.0,10.0]: y = maxf(y,minf(hgt(R[k][0]+r.x*u+d.x*v,R[k][1]+r.y*u+d.y*v),float(R[k][2])+5.0))
			y += 0.4; pl.append([Vector3(R[k][0]-r.x,y,R[k][1]-r.y)-o,Vector3(R[k][0]+r.x,y,R[k][1]+r.y)-o])
			if k > k0: b.quad(pl[-2][0],pl[-2][1],pl[-1][1],pl[-1][0],Color.WHITE)
		var m := MeshInstance3D.new(); m.mesh = b.commit(ArrayMesh.new(),mt); m.position = o; m.visibility_range_end = 3500; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; W.add_child(m); k0 = k1
static func _plane(b: ML.MB) -> void:
	var w := Color(0.96,0.96,0.97); var g := Color(0.08,0.45,0.24); b.loft(Transform3D(Basis(Vector3.RIGHT,PI/2),Vector3(0,3.6,0)),[[-19,0.2,0.2],[-17,1.2,1.2],[-13,1.95,1.95],[10,1.95,1.95],[17,0.9,1.1],[20,0.2,0.3]],16,w)
	for s in [-1,1]: b.box(Transform3D(Basis(Vector3.UP,s*0.42)*Basis(Vector3.BACK,s*0.07),Vector3(s*8.6,3.2,2.6)),Vector3(17,0.35,4.2),w*0.95); b.box(Transform3D(Basis(Vector3.UP,s*0.4),Vector3(s*3,4.4,17.6)),Vector3(6.4,0.2,2.2),w*0.95); b.loft(Transform3D(Basis(Vector3.RIGHT,PI/2),Vector3(s*5.6,1.9,0.0)),[[-2.4,0.9,0.9],[1.6,0.8,0.8],[2.4,0.4,0.4]],10,Color(0.7,0.7,0.72))
	b.box(Transform3D(Basis(Vector3.RIGHT,-0.5),Vector3(0,8,17.2)),Vector3(0.3,7,3.4),g); for z in [-13,3]: b.bx(Vector3(0,1,z),Vector3(1.2,2,0.8),Color(0.1,0.1,0.1))
static func _stadium(o: Vector3, a: float, c: float, h: float, roof: bool) -> void:
	W.skipb.append(Vector3(o.x,o.z,a*1.15)); var b := ML.MB.new(); var R := []; var rows := [[a*0.62,c*0.60,0.8],[a*0.64,c*0.62,2.0],[a*0.98,c*0.98,h],[a,c,h],[a*1.0,c*1.0,-4.0]]
	for r in rows: var row := PackedVector3Array(); for k in 49: var t := TAU*k/48.0; row.append(Vector3(signf(cos(t))*pow(absf(cos(t)),0.8)*r[0],r[2],signf(sin(t))*pow(absf(sin(t)),0.8)*r[1])); if k == 48: R.append(row)
	b.grid(R,1.0,Color.WHITE,[],[Color(0.7,0.7,0.7),Color(0.16,0.42,0.30),Color(0.80,0.24,0.20),Color(0.9,0.9,0.88),Color(0.82,0.82,0.80)])
	if roof:
		R = []; for r in [[a*0.80,c*0.78,h+9],[a*1.05,c*1.06,h+13],[a*1.09,c*1.1,h+8]]: var row := PackedVector3Array(); for k in 49: var t := TAU*k/48.0; row.append(Vector3(signf(cos(t))*pow(absf(cos(t)),0.8)*r[0],r[2],signf(sin(t))*pow(absf(sin(t)),0.8)*r[1])); if k == 48: R.append(row)
		b.grid(R,1.0,Color(0.95,0.96,0.97)); for k in 24: var t := TAU*k/24.0; b.bx(Vector3(signf(cos(t))*pow(absf(cos(t)),0.8)*a*1.05,h/2+4,signf(sin(t))*pow(absf(sin(t)),0.8)*c*1.06),Vector3(1,h+16,1),Color(0.9,0.9,0.92))
	b.bx(Vector3(0,0.5,0),Vector3(a*1.02,0.6,c*0.98),Color(0.20,0.46,0.16)); var m := MeshInstance3D.new(); var mt := StandardMaterial3D.new(); mt.vertex_color_use_as_albedo = true; mt.vertex_color_is_srgb = true; mt.cull_mode = BaseMaterial3D.CULL_DISABLED; mt.roughness = 0.9; m.mesh = b.commit(ArrayMesh.new(),mt); m.position = o; m.visibility_range_end = 7000; W.add_child(m)
	for k in 26: var t := TAU*k/26.0; circ(o+Vector3(cos(t)*a*0.84,0,sin(t)*c*0.84),minf(a,c)*0.17)
static func _runway() -> void:
	var J: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GeoWorld.DIR[W.id]+"places.json"))
	for l in J.line:
		if l[0] != "runway" and l[0] != "taxiway": continue
		var p := PackedVector2Array(); for q in l[1]: p.append(Vector2(q[0],q[1]))
		if p.size() < 2 or p[0].distance_to(p[-1]) < 20: continue
		var P2 := PackedVector2Array(); for k in p.size()-1: var n := maxi(1,ceili(p[k].distance_to(p[k+1])/12.0)); for t in n: P2.append(p[k].lerp(p[k+1],float(t)/n))
		P2.append(p[-1]); var b := GeoWorld.RB2.new(); var o := Vector3(p[0].x,0,p[0].y); W._strip(b,o,P2,22.0 if l[0] == "runway" else 9.0,Color(1,0.0,0.2),0.05,0,0,1e6); var m := MeshInstance3D.new(); m.mesh = W._arrmesh(b,W.mroad); m.position = o; m.visibility_range_end = 6000; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; W.add_child(m)
static func _fuel(p: Vector3) -> void:
	var e: Dictionary = W.near_edge(p,200.0); if e.is_empty(): return
	var d: Vector2 = e.dir; var r := Vector2(-d.y,d.x); var sg := 1.0 if r.dot(Vector2(p.x,p.z)-e.p) >= 0 else -1.0; r *= sg; var c: Vector2 = e.p+r*(e.hw+13.0); var o := Vector3(c.x,W.terr(c.x,c.y),c.y); var yaw := atan2(-d.x,-d.y); var b := ML.MB.new(); var g := Color(0.05,0.42,0.72); W.skipb.append(Vector3(c.x,c.y,17))
	b.bx(Vector3(0,-0.5,0),Vector3(18,1.16,30),Color(0.55,0.55,0.54)); b.bx(Vector3(0,5.2,0),Vector3(12,0.8,18),Color(0.96,0.96,0.96)); b.bx(Vector3(0,5.2,0),Vector3(12.2,0.3,18.2),g); for z in [-5,5]: b.bx(Vector3(0,2.6,z),Vector3(0.5,5,0.5),Color(0.9,0.9,0.9)); b.bx(Vector3(0,0.9,z+1.4),Vector3(0.7,1.7,1.0),g); b.bx(Vector3(0,0.9,z-1.4),Vector3(0.7,1.7,1.0),Color(0.9,0.75,0.1))
	b.bx(Vector3(sg*7,1.9,11.5),Vector3(4,3.6,6),Color(0.95,0.93,0.88)); put(b,o,yaw,1200); W.fuel.append(o); for z in [-5.0,5.0]: circ(o+Vector3(0,0,z).rotated(Vector3.UP,yaw),0.9)
	circ(o+Vector3(sg*7,0,11.5).rotated(Vector3.UP,yaw),2.8)
static func _dz() -> void:
	for q in W.places:
		if q[2] == "fuel": _fuel(Vector3(q[3],0,q[4]))
		elif q[2] in ["city","town"]: # welcome arch board beside the road
			var l := Label3D.new(); l.text = "%s\n%s"%[q[0],q[1]]; l.font = UI.font(); l.font_size = 150; l.pixel_size = 0.03; l.outline_size = 30; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.position = Vector3(q[3],W.terr(q[3],q[4])+22,q[4]); l.visibility_range_end = 2500; l.modulate = Color(1,0.9,0.5) if q[2] == "city" else Color.WHITE; W.add_child(l)
static func _glm() -> void: # own simplified models at the real coordinates; what is not known (exact fronts of the monuments) stays plain
	_calama(at(7.4301,36.4673)); _cascade(at(7.2686,36.4596)); _stadium(at(7.4461,36.4689),96,66,9,false); _stadium(at(7.4374,36.4585),84,58,8,false); _river()
	var wh := Color(0.95,0.94,0.90); var st := Color(0.80,0.74,0.62); var dk := Color(0.12,0.13,0.15)
	# martyrs' monument: a plain white stele on steps
	var o := at(7.4356,36.4732); var b := ML.MB.new(); W.skipb.append(Vector3(o.x,o.z,12)); W.keep.append(Vector3(o.x,o.z,10)); for k in 3: b.bx(Vector3(0,-0.6+k*0.35,0),Vector3(11-k*2.4,1.4,11-k*2.4),st*(1.0-k*0.04))
	b.loft(Transform3D(),[[0.6,1.5,1.5],[13,0.75,0.75],[13.6,0.05,0.05]],4,wh); put(b,o,PI/4,2500); circ(o,4.4)
	# the three clocks: a post at the roadside with a dial on each of its three faces
	o = _island(at(7.4332,36.4625),14.0); b = ML.MB.new(); b.bx(Vector3(0,0.2,0),Vector3(1.5,0.6,1.5),st); b.loft(Transform3D(),[[0.4,0.22,0.22],[4.2,0.14,0.14]],10,dk)
	for k in 3:
		var B := Basis(Vector3.UP,TAU*k/3.0); b.loft(Transform3D(B*Basis(Vector3.RIGHT,PI/2),Vector3(0,4.9,0)+B*Vector3(0,0,0.42)),[[0,0.62,0.62],[0.16,0.62,0.62],[0.16,0.54,0.54],[0.17,0.02,0.02]],22,dk); b.loft(Transform3D(B*Basis(Vector3.RIGHT,PI/2),Vector3(0,4.9,0)+B*Vector3(0,0,0.585)),[[0,0.53,0.53],[0.01,0.02,0.02]],22,Color(1.4,1.38,1.3))
		b.box(Transform3D(B,Vector3(0,4.9,0)+B*Vector3(0,0.17,0.61)),Vector3(0.05,0.36,0.02),dk); b.box(Transform3D(B*Basis(Vector3.BACK,-1.2),Vector3(0,4.9,0)+B*Vector3(0.11,0.05,0.61)),Vector3(0.05,0.26,0.02),dk)
	b.ball(Vector3(0,5.75,0),Vector3(0.18,0.28,0.18),dk); put(b,o,0.4,700); circ(o,0.8)
	# fountain of the 19 March square
	o = _side(at(7.4335,36.4626)); b = ML.MB.new(); b.loft(Transform3D(),[[-0.4,2.7,2.7],[0.55,2.7,2.7],[0.55,2.4,2.4],[0.3,2.35,2.35]],24,st); b.loft(Transform3D(),[[0.3,2.4,2.4],[0.34,0.01,0.01]],24,Color(0.22,0.45,0.52)); b.loft(Transform3D(),[[0.2,0.3,0.3],[1.3,0.2,0.2],[1.4,1.0,1.0],[1.55,1.05,1.05],[1.5,0.1,0.1],[2.1,0.12,0.12]],16,st); put(b,o,0,700); circ(o,2.8)
	for q in W.places: if q[2] == "fuel": _fuel(Vector3(q[3],0,q[4]))
static func _island(p: Vector3, r: float) -> Vector3: # the spot near p that is farthest from every carriageway: the middle of a roundabout
	var o := p; var best := 0.0
	for a in 16:
		for rr in [3.0,6.0,9.0,12.0,r]:
			var q: Vector3 = p+Vector3(cos(TAU*a/16.0),0,sin(TAU*a/16.0))*rr; var m := 1e9; var hit := 0
			for e in W.edges_near(q,40.0): m = minf(m,_off(e,Vector2(q.x,q.z))-W.ew(e)*0.5)
			for d in 8: if not _roadfree(Vector2(q.x+cos(TAU*d/8.0)*16.0,q.z+sin(TAU*d/8.0)*16.0),2.0): hit += 1
			if hit >= 6 and m > best: best = m; o = q
	o.y = hgt(o.x,o.z); W.keep.append(Vector3(o.x,o.z,6)); W.skipb.append(Vector3(o.x,o.z,3)); return o
static func _side(p: Vector3, m := 2.9) -> Vector3: # off the carriageway, on the nearest pavement
	for r in [0.0,3.0,6.0,9.0,12.0,16.0,20.0]: for a in 12:
		var q: Vector3 = p+Vector3(cos(TAU*a/12.0),0,sin(TAU*a/12.0))*r; if _roadfree(Vector2(q.x,q.z),m): q.y = hgt(q.x,q.z); W.skipb.append(Vector3(q.x,q.z,3.4)); W.keep.append(Vector3(q.x,q.z,6)); return q
	return p
static func _roadfree(p: Vector2, m: float) -> bool: # no carriageway within m metres of its edge
	for e in W.edges_near(Vector3(p.x,0,p.y),40.0): if _off(e,p) < W.ew(e)*0.5+m: return false
	return true
static func _off(e: int, p: Vector2) -> float:
	var ps := W.edge_pts(e); var d := 1e9; for i in range(1,ps.size()): d = minf(d,p.distance_to(Geometry2D.get_closest_point_to_segment(p,ps[i-1],ps[i])))
	return d
static func _down(o: Vector3, s: float) -> Vector2: # where the ground falls to
	return Vector2(hgt(o.x-s,o.z)-hgt(o.x+s,o.z),hgt(o.x,o.z-s)-hgt(o.x,o.z+s)).normalized()
static func _calama(o: Vector3) -> void: # Roman theatre: half circle of steps against the slope, stage wall with columns
	var st := Color(0.80,0.70,0.54); var d := _down(o,24.0); var yaw := atan2(d.x,d.y); var b := ML.MB.new(); W.skipb.append(Vector3(o.x,o.z,33)); W.keep.append(Vector3(o.x,o.z,32)); var lo := 1e9; for k in 12: lo = minf(lo,hgt(o.x+cos(TAU*k/12.0)*28,o.z+sin(TAU*k/12.0)*28))
	var g := hgt(o.x,o.z); var prof := [[8.0,0.5]]
	for k in 12: prof.append([9.0+k*1.45,0.5+k*0.62]); prof.append([9.0+k*1.45,0.5+(k+1)*0.62])
	prof.append_array([[27.6,7.94],[27.6,9.6],[29.0,9.6],[29.0,lo-g-2.0]])
	for i in range(1,prof.size()): # flat shading of every step
		for a in 32: var t0 := PI+PI*a/32.0; var t1 := PI+PI*(a+1)/32.0; var p: Array = prof[i-1]; var q: Array = prof[i]; b.quad(Vector3(cos(t0)*p[0],p[1],sin(t0)*p[0]),Vector3(cos(t1)*p[0],p[1],sin(t1)*p[0]),Vector3(cos(t1)*q[0],q[1],sin(t1)*q[0]),Vector3(cos(t0)*q[0],q[1],sin(t0)*q[0]),st*(1.0 if absf(p[1]-q[1]) < 0.01 else 0.80 if a%8 else 0.62)) if i < prof.size()-1 else b.quad(Vector3(cos(t0)*q[0],q[1],sin(t0)*q[0]),Vector3(cos(t1)*q[0],q[1],sin(t1)*q[0]),Vector3(cos(t1)*p[0],p[1],sin(t1)*p[0]),Vector3(cos(t0)*p[0],p[1],sin(t0)*p[0]),st*(0.95 if a%4 else 0.80))
	b.bx(Vector3(0,lo-g,1.0),Vector3(58,2.0*(g-lo)+1.0,17),st*0.86); b.bx(Vector3(0,0.9,6.5),Vector3(36,1.2,5.5),st*0.94); b.bx(Vector3(0,(lo-g)*0.5+4.6,11.6),Vector3(46,10.4-(lo-g),2.6),st*0.92)
	for s in [-1,1]: b.bx(Vector3(s*26.0,(lo-g)*0.5+4.0,4.0),Vector3(6.0,9.0-(lo-g),14),st*0.9)
	for x in [-11.0,0.0,11.0]: b.bx(Vector3(x,3.2,10.2),Vector3(3.4,5.2,0.4),Color(0.16,0.13,0.11)); b.loft(Transform3D(Basis(Vector3.RIGHT,PI/2),Vector3(x,5.8,10.0)),[[0,1.7,1.7],[0.4,1.7,1.7]],18,Color(0.16,0.13,0.11))
	for k in 10: var x := -18.0+k*4.0; b.loft(Transform3D(Basis(),Vector3(x,1.5,8.9)),[[0,0.55,0.55],[0.35,0.42,0.42],[5.0,0.36,0.36],[5.2,0.6,0.6],[5.6,0.6,0.6]],10,Color(0.90,0.86,0.78))
	for k in 9: b.bx(Vector3(-20.0+k*5.0,(lo-g)*0.5+4.2,13.05),Vector3(1.1,9.6-(lo-g),0.6),st*0.78)
	b.bx(Vector3(0,7.5,8.9),Vector3(38,0.8,1.5),Color(0.86,0.80,0.68)); _show(b,o,2600); var N: Node3D = W.get_child(W.get_child_count()-1); N.rotation.y = yaw
	for k in 15: var t := PI+PI*k/14.0; circ(o+Vector3(cos(t)*20.0,0,sin(t)*20.0).rotated(Vector3.UP,yaw),8.6)
	for k in 9: circ(o+Vector3(-24+k*6.0,0,9.5).rotated(Vector3.UP,yaw),4.2)
static func stand(w: World, to: Vector3) -> Array: # [spot, yaw]: on foot in the meadow, in front of the fall
	if w.id != "guelma": return []
	var c := at(7.2686,36.4596); return [c+Vector3(13,0,-58),PI-0.24] if Vector2(to.x-c.x,to.z-c.z).length() < 130.0 else []
static func _cascade(c: Vector3) -> void: # Hammam Debagh: white and rust travertine wall, sheets of hot water, steam, the petrified cones in the meadow
	var o := Vector3(c.x,0,c.z-10.0); var top0 := hgt(c.x,c.z+100.0)-0.6; W.skipb.append(Vector3(o.x,o.z+16.0,46)); W.keep.append(Vector3(o.x,o.z+20.0,44)); var b := ML.MB.new(); var wt := ML.MB.new(); var U := 112; var hw := 38.0; var r := RandomNumberGenerator.new(); r.seed = 7
	var nz := FastNoiseLite.new(); nz.seed = 3; nz.frequency = 0.09; var nc := FastNoiseLite.new(); nc.seed = 9; nc.frequency = 0.16
	var P: Array = []; var F := [[0.0,0.0],[0.7,0.10],[1.0,0.26],[1.9,0.30],[2.3,0.52],[2.9,0.56],[3.3,0.80],[4.2,0.84],[4.6,0.97],[5.6,1.0]] # depth in metres, share of the height: ledges
	var F2 := []; for k in F.size()-1: F2.append(F[k]); F2.append([lerpf(F[k][0],F[k+1][0],0.5),lerpf(F[k][1],F[k+1][1],0.5)])
	F2.append(F[-1]); F = F2
	for f in F.size():
		var row := []
		for i in U+1:
			var u: float = lerpf(-hw,hw,float(i)/U); var s := 1.0-pow(absf(u)/hw,5.0); var x: float = o.x+u; var bend := 7.0*pow(absf(u)/hw,2.0); var z: float = o.z+bend+F[f][0]*(1.4+nz.get_noise_2d(u,F[f][1]*40.0)*1.5)+nz.get_noise_1d(u*2.0)*2.2; var g := hgt(x,z); row.append(Vector3(x,g-0.8+(top0+nz.get_noise_2d(u*0.6,90.0)*1.2-g+0.8)*F[f][1]*s,z))
		P.append(row)
	for back in [22.0,48.0,78.0,112.0]:
		var row := []
		for i in U+1: var u: float = lerpf(-hw,hw,float(i)/U)*(1.0+back*0.006); var s := 1.0-pow(minf(1.0,absf(u)/(hw*(1.0+back*0.006))),5.0); var x: float = o.x+u; var z: float = o.z+back; var g := hgt(x,z)-0.5; row.append(Vector3(x,g+maxf(0.0,top0-0.02*back-g)*s*(1.0-smoothstep(70.0,112.0,back)),z))
		P.append(row)
	var G2 := []; for f in P.size(): var row := PackedVector3Array(); for i in U+1: row.append(P[f][i]-o); if i == U: G2.append(row)
	b.grid(G2,1.0)
	for f in P.size(): # rust, moss and fresh white lime run down in streaks
		for i in U+1:
			var u: float = P[f][i].x-o.x; var k := nc.get_noise_2d(u*3.4,f*0.55)+0.45*nc.get_noise_2d(u*9.0,f*0.9+50.0); var col := Color(0.74,0.71,0.64).lerp(Color(0.52,0.30,0.13),clampf(k*2.6-0.05,0.0,0.85)).lerp(Color(0.27,0.31,0.17),clampf(-k*2.6-0.15,0.0,0.8))
			if f >= F.size(): col = Color(0.50,0.46,0.31).lerp(Color(0.74,0.71,0.64),0.5 if f == F.size() else 0.12)
			b.c[f*(U+1)+i] = col
	_show(b,o,5000)
	for f in range(1,F.size()):
		for i in range(8,U-8):
			var e := Vector3(0,0.06,-0.16); var y0: float = top0-P[f-1][i].y; var y1: float = top0-P[f][i].y; var x := float(i)*2.0*hw/U; wt.quad(P[f-1][i]-o+e,P[f-1][i+1]-o+e,P[f][i+1]-o+e,P[f][i]-o+e,Color.WHITE,Vector2(x,y0),Vector2(x+2.0*hw/U,y1))
	var wm := ShaderMaterial.new(); wm.shader = load("res://shaders/fall.gdshader"); var m := MeshInstance3D.new(); m.mesh = wt.commit(ArrayMesh.new(),wm); m.position = o; m.visibility_range_end = 900; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; W.add_child(m)
	for i in range(2,U,6): for f in [4,12,18]: var q: Vector3 = P[f][i]; if q.y-hgt(q.x,q.z) > 1.0: circ(q,3.0)
	for i in range(6,U-4,10): for z in [18.0,30.0,42.0,54.0]: var q := Vector3(P[18][i].x,0,o.z+z); if top0-hgt(q.x,q.z) > 1.2: circ(q,6.0)
	# basin at the foot and the brook that leaves it, downhill as far as the first road
	var pm := StandardMaterial3D.new(); pm.albedo_color = Color(0.16,0.30,0.29); pm.roughness = 0.08; pm.metallic_specular = 0.7; pm.cull_mode = BaseMaterial3D.CULL_DISABLED; var pb := ML.MB.new(); var py := -1e9; for u in [-16.0,-8.0,0.0,8.0,16.0]: py = maxf(py,hgt(o.x+u,o.z-5.0)); pb.loft(Transform3D(Basis(),Vector3(0,hgt(o.x,o.z-5.0)+0.28,-5.0)),[[0,17.0,5.0],[0.02,0.01,0.01]],30,Color.WHITE)
	var p := Vector2(o.x,o.z-9.0); var pr := []; var dir := Vector2(0,-1)
	for k in 46:
		var g := _down(Vector3(p.x,0,p.y),14.0); dir = (dir*2.0+g).normalized(); if k > 1 and not _roadfree(p,2.5): break
		var n := Vector2(-dir.y,dir.x)*(1.3+0.4*sin(k*0.9)); var y := maxf(maxf(hgt(p.x+n.x,p.y+n.y),hgt(p.x-n.x,p.y-n.y)),hgt(p.x,p.y))+0.07; pr.append([Vector3(p.x-n.x,y,p.y-n.y)-o,Vector3(p.x+n.x,y,p.y+n.y)-o]); if k > 0: pb.quad(pr[-2][0],pr[-2][1],pr[-1][1],pr[-1][0],Color.WHITE)
		p += dir*4.0
	m = MeshInstance3D.new(); m.mesh = pb.commit(ArrayMesh.new(),pm); m.position = o; m.visibility_range_end = 1500; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; W.add_child(m)
	# the cones that the legend calls a wedding turned to stone
	var cb := ML.MB.new(); var n := 0
	for k in 90:
		if n >= 16: break
		var a := r.randf()*TAU; var q := Vector3(o.x-52.0+cos(a)*r.randf_range(2,26),0,o.z-6.0+sin(a)*r.randf_range(2,22)); if not _roadfree(Vector2(q.x,q.z),4.5) or W.skipb.any(func(s): return s.z < 5.0 and Vector2(s.x-q.x,s.y-q.z).length() < 4.2): continue
		var h := r.randf_range(1.8,5.4); var w := h*r.randf_range(0.36,0.52); q.y = hgt(q.x,q.z); cb.loft(Transform3D(Basis(Vector3.UP,a),q-o-Vector3(0,0.5,0)),[[0,w*1.1,w],[h*0.4,w*0.72,w*0.66],[h*0.75,w*0.42,w*0.36],[h*0.95,w*0.2,w*0.2],[h,0.02,0.02]],11,Color(0.74,0.69,0.58)*r.randf_range(0.85,1.05)); circ(q,w*0.8); W.skipb.append(Vector3(q.x,q.z,4.0)); n += 1
	put(cb,o,0,1500)
	for v in [[Vector3(o.x,top0+0.4,o.z+9.0),Vector3(30,0.3,4)],[Vector3(o.x,hgt(o.x,o.z-4.0)+0.5,o.z-4.0),Vector3(17,0.3,3)]]: # steam
		var s := CPUParticles3D.new(); s.amount = [8,16,26,34][int(G.s.q)]; s.lifetime = 5.0; s.preprocess = 5.0; s.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; s.emission_box_extents = v[1]; s.direction = Vector3(0.25,1,-0.15); s.spread = 14; s.gravity = Vector3(0.12,0.18,0); s.initial_velocity_min = 0.7; s.initial_velocity_max = 1.6; s.scale_amount_min = 3.0; s.scale_amount_max = 6.5; s.position = v[0]
		var gr := Gradient.new(); gr.set_color(0,Color(1,1,1,0)); gr.set_color(1,Color(1,1,1,0)); gr.add_point(0.25,Color(1,1,1,0.55)); s.color_ramp = gr; var qm := QuadMesh.new(); var sm := StandardMaterial3D.new(); sm.albedo_texture = load("res://tex/smoke.png"); sm.vertex_color_use_as_albedo = true; sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; sm.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX; sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; sm.billboard_keep_scale = true; qm.material = sm; s.mesh = qm; s.visibility_range_end = 420; s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; W.add_child(s)
