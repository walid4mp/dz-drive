class_name Landmarks
# Stylised landmarks of Oran at their real coordinates (own models)
static var W: GeoWorld
static func hgt(x: float, z: float) -> float: return W.terr(x,z) if W else 0.0
static func at(lon: float, lat: float) -> Vector3: var x := (lon+0.6494)*111320*cos(deg_to_rad(35.7033)); var z := (lat-35.7033)*-110950.0; return Vector3(x,hgt(x,z),z)
static func put(b: ML.MB, p: Vector3, yaw := 0.0, vis := 5000.0) -> void:
	var m := MeshInstance3D.new(); m.mesh = b.commit(ArrayMesh.new(),ML.std("trim2",Color.WHITE,0.9)); m.position = p; m.rotation.y = yaw; m.visibility_range_end = vis; W.add_child(m)
static func circ(p: Vector3, r: float) -> void:
	for a in range(floori((p.x-r)/24),floori((p.x+r)/24)+1): for b in range(floori((p.z-r)/24),floori((p.z+r)/24)+1): var k := Vector2i(a,b); if not W.ccells.has(k): W.ccells[k] = []
	for a in range(floori((p.x-r)/24),floori((p.x+r)/24)+1): for b in range(floori((p.z-r)/24),floori((p.z+r)/24)+1): W.ccells[Vector2i(a,b)].append([null,Vector3(p.x,p.z,r)])
static func name3(p: Vector3, t: String, h: float) -> void: pass
static func minaret(q: Array) -> Node3D: # dome on the hall and a square Maghrebi minaret beside it
	var b := ML.MB.new(); var w := Color(0.96,0.95,0.90); var g := Color(0.10,0.42,0.32); var r := clampf(q[1]*0.22,1.6,7.0); var c: Vector3 = q[0]; b.loft(Transform3D(Basis(),c),[[0,r,r],[r*0.35,r*1.02,r*1.02],[r*0.8,r*0.72,r*0.72],[r*1.12,r*0.3,r*0.3],[r*1.25,0.05,0.05]],18,g); b.loft(Transform3D(Basis(),c+Vector3(0,r*1.2,0)),[[0,0.12,0.12],[1.4,0.05,0.05]],6,Color(0.85,0.68,0.2))
	var m: Vector3 = q[2]; var h := 15.0+r*2.4; b.bx(m+Vector3(0,h/2-1,0),Vector3(3,h+2,3),w); b.bx(m+Vector3(0,h*0.72,0),Vector3(3.12,2.2,3.12),g); b.bx(m+Vector3(0,h,0),Vector3(3.8,0.5,3.8),w*0.92); b.bx(m+Vector3(0,h+1.9,0),Vector3(1.7,3.6,1.7),w); b.loft(Transform3D(Basis(),m+Vector3(0,h+3.7,0)),[[0,1.0,1.0],[0.7,0.8,0.8],[1.3,0.1,0.1]],10,g)
	var n := MeshInstance3D.new(); n.mesh = b.commit(ArrayMesh.new(),ML.std("trim2",Color.WHITE,0.9)); return n
static func build(w: GeoWorld) -> void:
	W = w; if w.id != "oran": _dz(); return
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
	var J: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://oran/places.json"))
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
