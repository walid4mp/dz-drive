class_name RoadLife extends Node3D
# What makes the road alive for a professional driver: signs planned from the real network, toll plazas, checkpoints, fatigue and rest
var jb: Jobs; var P: Play; var W: World; var G2 := {}; var on := {}; var t := 0.0; var gates := []; var tired := 0.0; var warn := 0.0; var fee := 0.0; static var MA: StandardMaterial3D; static var QM := {}
const PLATE := {"stop":0.86,"yield":0.95,"walk":0.95,"ring":0.95,"bendL":1.0,"bendR":1.0,"nopass":0.9,"fuel":0.95,"bus":0.95,"rest":1.05,"freight":0.95,"tollw":1.4,"policew":1.2}
func setup(j: Jobs) -> void:
	jb = j; P = j.P; W = j.W; tired = float(G.s.get("tired",0.0)); if not W.geo: return
	var f := str(GeoWorld.DIR[W.id])+"signs.json"; if not FileAccess.file_exists(f): return
	for q in JSON.parse_string(FileAccess.get_file_as_string(f)):
		if q[0] in ["toll","police"]: gates.append({"k":q[0],"p":Vector3(q[1],0,q[2]),"yaw":float(q[3]),"w":float(q[4]),"n":null,"paid":0.0,"arm":[0.0,0.0],"arms":[],"in":false}); continue
		var c := Vector2i(floori(q[1]/128.0),floori(q[2]/128.0)); if not G2.has(c): G2[c] = []
		G2[c].append(q)
static func plate(k: String) -> Mesh: # a pole and a picture from the atlas
	if QM.has(k): return QM[k]
	var i := SignArt.K.find(k); var s: float = PLATE.get(k,0.92); var h := 2.55; var m := ArrayMesh.new(); var b := ML.MB.new(); b.bx(Vector3(0,h*0.5,-0.05),Vector3(0.07,h+0.5,0.07),Color(0.55,0.56,0.58)); m = b.commit(m,ML.std("trim2",Color.WHITE,0.9))
	for e in [[1,MA],[-1,ML.std("signback",Color(0.45,0.46,0.48),0.7)]]:
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var u0 := Vector2(i%SignArt.NX,i/SignArt.NX)/Vector2(SignArt.NX,SignArt.NY); var du := Vector2(1.0/SignArt.NX,1.0/SignArt.NY); var r := s*0.5
		for q in [[-1,1],[1,1],[1,-1],[-1,1],[1,-1],[-1,-1]]: var x: float = q[0]*e[0]; st.set_normal(Vector3(0,0,e[0])); st.set_uv(u0+du*Vector2((q[0]*0.5+0.5) if e[0] > 0 else 0.5,(0.5-q[1]*0.5) if e[0] > 0 else 0.5)); st.set_color(Color.WHITE); st.add_vertex(Vector3(x*r*(1.0 if e[0] > 0 else 0.55),h+q[1]*r*(1.0 if e[0] > 0 else 0.55),0.0 if e[0] > 0 else -0.02))
		st.commit(m); m.surface_set_material(m.get_surface_count()-1,e[1])
	QM[k] = m; return m
func _make(q: Array) -> Node3D:
	if MA == null: MA = StandardMaterial3D.new(); MA.albedo_texture = load("res://tex/signs.png"); MA.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; MA.alpha_scissor_threshold = 0.5; MA.roughness = 0.5; MA.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC; MA.emission_enabled = true; MA.emission_texture = MA.albedo_texture; MA.emission_energy_multiplier = 0.10
	var n := MeshInstance3D.new(); n.position = Vector3(q[1],W.terr(q[1],q[2]),q[2]); n.rotation.y = q[3]; n.visibility_range_end = 260; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var k: String = q[0]
	match k:
		"dir": var L: Array = q[4]; var h := 0.86*L.size()+0.2; n.mesh = panel(4.3,h,2.0,Color(0.03,0.28,0.66),Color.WHITE,L.size()); for i in L.size(): var y := 2.0+h-0.1-0.86*i-0.24; _t(n,str(L[i][0]),Vector3(1.95,y,0.06),34,HORIZONTAL_ALIGNMENT_RIGHT); _t(n,str(L[i][1]),Vector3(-1.95,y-0.38,0.06),27,HORIZONTAL_ALIGNMENT_LEFT,Color.WHITE,2.9); _t(n,"%d"%int(L[i][2]),Vector3(1.95,y-0.38,0.06),30,HORIZONTAL_ALIGNMENT_RIGHT,Color(1,0.85,0.25))
		"in","out": n.mesh = panel(2.7,1.25,1.5,Color(0.96,0.96,0.96),Color(0.78,0.05,0.08),1,k == "out"); _t(n,str(q[4][0]),Vector3(0,2.42,0.06),36,HORIZONTAL_ALIGNMENT_CENTER,Color(0.05,0.05,0.07),2.4); _t(n,str(q[4][1]),Vector3(0,1.88,0.06),32,HORIZONTAL_ALIGNMENT_CENTER,Color(0.05,0.05,0.07),2.4)
		"rn": n.mesh = panel(1.0,0.5,1.6,Color(0.80,0.06,0.09) if not str(q[4]).begins_with("A") else Color(0.03,0.28,0.66),Color.WHITE,1); _t(n,str(q[4]),Vector3(0,1.85,0.06),30,HORIZONTAL_ALIGNMENT_CENTER)
		"lim": n.mesh = plate("lim%d"%int(q[4]))
		_: n.mesh = plate(k)
	return n
func _t(n: Node3D, s: String, p: Vector3, z: int, al: int, c := Color.WHITE, wmax := 4.0) -> void:
	var l := Label3D.new(); l.text = s; l.font = UI.font(); l.font_size = z*2; l.pixel_size = 0.0052; l.outline_size = 0; l.position = p; l.horizontal_alignment = al as HorizontalAlignment; l.modulate = c; l.visibility_range_end = 200; var w := UI.font().get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,z*2).x*0.0052; if w > wmax: l.pixel_size *= wmax/w
	n.add_child(l)
static func panel(w: float, h: float, y0: float, c: Color, edge: Color, rows: int, slash := false) -> Mesh:
	var k := "%s"%[[w,h,c,rows,slash]]; if QM.has(k): return QM[k]
	var b := ML.MB.new(); var y := y0+h*0.5; b.bx(Vector3(0,y,0),Vector3(w,h,0.05),edge); b.bx(Vector3(0,y,0.012),Vector3(w-0.10,h-0.10,0.045),c); for i in range(1,rows): b.bx(Vector3(0,y0+h-0.1-0.86*i,0.016),Vector3(w-0.1,0.03,0.045),edge)
	for e in [-1,1]: b.bx(Vector3(e*w*0.36,(y0+h)*0.5-0.1,-0.06),Vector3(0.09,y0+h,0.07),Color(0.5,0.5,0.52))
	if slash: b.box(Transform3D(Basis(Vector3(0,0,1),atan2(h,w)),Vector3(0,y,0.03)),Vector3(sqrt(w*w+h*h)*0.92,0.11,0.03),Color(0.80,0.05,0.08))
	QM[k] = b.commit(ArrayMesh.new(),ML.std("trim2",Color.WHITE,0.9)); return QM[k]
# ------------------------------------------------------------ toll plazas and checkpoints
func _gate(g: Dictionary) -> void:
	var n := Node3D.new(); g.p.y = W.ground(g.p.x,g.p.z); n.position = g.p; n.rotation.y = g.yaw; add_child(n); g.n = n; var b := ML.MB.new(); var hw: float = g.w*0.5; var gy := func(x: float, z: float) -> float: var q: Vector3 = g.p+Vector3(x,0,z).rotated(Vector3.UP,g.yaw); return W.ground(q.x,q.z)-g.p.y
	if g.k == "toll":
		var X := hw+3.4; for x in [-X,0.0,X]: # islands with a booth each
			var y: float = gy.call(x,0); b.bx(Vector3(x,y+0.1,0),Vector3(1.5 if x != 0.0 else 0.9,0.4,9.0),Color(0.75,0.75,0.72)); b.bx(Vector3(x,y+3.0,2.6),Vector3(0.35,6.0,0.35),Color(0.9,0.9,0.92)); b.bx(Vector3(x,y+3.0,-2.6),Vector3(0.35,6.0,0.35),Color(0.9,0.9,0.92))
			if x != 0.0: b.bx(Vector3(x,y+0.75,0),Vector3(1.3,1.1,2.2),Yard.NAVY); b.bx(Vector3(x,y+1.75,0),Vector3(1.25,0.95,2.1),Color(0.12,0.20,0.28)); b.bx(Vector3(x,y+2.35,0),Vector3(1.6,0.2,2.6),Yard.GOLD); for z in [-3.6,-1.8,0.0,1.8,3.6]: Landmarks.circ(g.p+Vector3(x,0,z).rotated(Vector3.UP,g.yaw),0.75)
		b.bx(Vector3(0,6.3,0),Vector3(X*2+2.2,0.9,7.0),Color(0.93,0.94,0.96),true); b.bx(Vector3(0,6.0,3.55),Vector3(X*2+2.2,0.35,0.1),Yard.GOLD); b.bx(Vector3(0,6.0,-3.55),Vector3(X*2+2.2,0.35,0.1),Yard.GOLD)
		for e in [1,-1]: # one arm per direction, right-hand side seen by the driver; +z faces drivers who travel along -z
			var a := Node3D.new(); a.position = Vector3(e*(hw+2.4),gy.call(e*hw,0)+1.0,e*1.0); n.add_child(a); g.arms.append(a); var ab := ML.MB.new(); var L := hw+0.4; for q in 10: ab.bx(Vector3(-e*(q+0.5)*L/10.0,0,0),Vector3(L/10.0,0.12,0.06),Color(0.85,0.07,0.09) if q%2 == 0 else Color(0.96,0.96,0.96)); if q == 9: var mi := MeshInstance3D.new(); mi.mesh = ab.commit(ArrayMesh.new(),ML.std("trim2",Color.WHITE,0.9)); a.add_child(mi)
			for x in [e*hw*0.5]: var l := Node3D.new(); l.position = Vector3(x,6.42,e*3.62); l.rotation.y = 0.0 if e > 0 else PI; n.add_child(l); _t(l,"محطة الدفع  ·  PÉAGE",Vector3(0,0,0.06),64,HORIZONTAL_ALIGNMENT_CENTER,Yard.NAVY,hw*1.6)
	else:
		for e in [1,-1]: # cones narrow the lane, two officers per side
			for q in 7: var x: float = e*(hw+0.3-maxf(0.0,1.0-absf(q-3)*0.3)*0.9); var z: float = e*(q-3)*3.2; var y: float = gy.call(x,z); b.loft(Transform3D(Basis(),Vector3(x,y,z)),[[0,0.20,0.20],[0.05,0.17,0.17],[0.62,0.04,0.04]],8,Color(0.95,0.32,0.05)); b.bx(Vector3(x,y+0.03,z),Vector3(0.44,0.05,0.44),Color(0.1,0.1,0.1))
			var o := Human.new().setup(G.look({"f":0,"skin":1,"face":1,"hair":0,"hc":0,"top":2,"tc":10,"bot":1,"pants":1,"shoe":0}),true); n.add_child(o); var ox: float = e*(hw+1.5); o.position = Vector3(ox,gy.call(ox,0),0); o.rotation.y = PI if e > 0 else 0.0; g["o%d"%e] = o
			var cb := ML.MB.new(); cb.bx(Vector3(e*(hw+2.0),gy.call(e*(hw+2),-e*7.0)+0.5,-e*7.0),Vector3(0.5,1.0,1.8),Color(0.80,0.06,0.09)); cb.bx(Vector3(e*(hw+2.0),gy.call(e*(hw+2),-e*7.0)+0.75,-e*7.0),Vector3(0.52,0.2,1.82),Color(0.96,0.96,0.96)); var mi := MeshInstance3D.new(); mi.mesh = cb.commit(ArrayMesh.new(),ML.std("trim2",Color.WHITE,0.9)); n.add_child(mi)
			var c := CarVis.new().setup("logan",Color(0.95,0.95,0.97),0,0,2); n.add_child(c); c.light(); P.police._bar(c,false); c.mat.set_shader_parameter("stripe_on",1.0); c.mat.set_shader_parameter("stripe",Color(0.02,0.16,0.55)); P.police._word(c,false); var cx: float = e*(hw+4.6); c.position = Vector3(cx,gy.call(cx,-e*3.0)+0.02,-e*3.0); c.rotation.y = 0.3; Landmarks.circ(g.p+Vector3(cx,0,-e*3.0).rotated(Vector3.UP,g.yaw),1.6)
	var mi2 := MeshInstance3D.new(); mi2.mesh = b.commit(ArrayMesh.new(),ML.std("shop",Color.WHITE,0.7)); n.add_child(mi2)
func price() -> int: return 20 if not P.car.heavy else (60 if P.rig.tl else 45)
func _pay(n: int, why: Array) -> void: # tolls and fines: the company pays on its own trips
	if jb.on() and int(jb.J().get("own",0)) == 1 and Company.has(): Company.book(why,-n)
	else: G.s.coins = maxi(0,int(G.s.coins)-n)
func _pass(g: Dictionary, dt: float) -> void:
	var l: Vector3 = (P.pos-g.p).rotated(Vector3.UP,-g.yaw); var fw := P.fwd(P.yaw).rotated(Vector3.UP,-g.yaw).z; var e := 1.0 if fw < 0 else -1.0; var front: float = l.z*e-(P.car.spec.L*0.5 if P.car.heavy else 2.0); var inside: bool = absf(l.x) < g.w*0.5+3.0; var v := P.vel.length()
	if g.k == "toll":
		g.paid = maxf(0.0,g.paid-dt); if P.driving and inside and front > 0.5 and front < 16.0 and v < 2.2 and g.paid <= 0: g.paid = 14.0; _pay(price(),["رسوم الطريق","Péage","Toll"]); G.snd("coin",0.8); P.toast(["تم الدفع ","Péage payé ","Toll paid "][int(G.s.lang)]+"-"+G.money(price()))
		for i in 2:
			var s := 1.0 if i == 0 else -1.0; var open: bool = g.paid > 0 and s == e; for t2 in P.traffic: if t2.on and t2.p.distance_squared_to(g.p) < 500: var q: Vector3 = (t2.p-g.p).rotated(Vector3.UP,-g.yaw); if q.x*s > 0 and q.z*s > -5 and q.z*s < 17: open = true
			g.arm[i] = move_toward(g.arm[i],1.0 if open else 0.0,dt*1.6); g.arms[i].rotation.z = -s*g.arm[i]*1.45
		if P.driving and inside and g.get("pz",99.0) > 0 and front <= 0 and absf(front) < 6 and g.paid <= 0: _pay(price()*6,["مخالفة طريق سيار","Amende péage","Toll fine"]); G.snd("buzz",0.7); g.paid = 6.0; P.toast(["عبرت دون دفع، غرامة ","Passage sans payer, amende ","Passed without paying, fine "][int(G.s.lang)]+"-"+G.money(price()*6))
	else:
		for q in [1,-1]: var o: Human = g["o%d"%q]; o.animate(dt,0.0,2 if q*e > 0 and front > 0 and front < 26 and v < 12 else 0)
		if P.driving and inside and g.get("pz",99.0) > 0 and front <= 0 and absf(front) < 6:
			if v > 12.5: _pay(200,["مخالفة سرعة","Excès de vitesse","Speeding fine"]); G.snd("buzz",0.8); P.toast(["تجاوزت السرعة عند الحاجز، غرامة ","Trop vite au barrage, amende ","Too fast at the checkpoint, fine "][int(G.s.lang)]+"-"+G.money(200))
			else: P.speak({"p":g.n.global_transform*Vector3(e*(g.w*0.5+1.5),0,0)},["رافقتكم السلامة","Bonne route","Drive safely"][int(G.s.lang)],2.1)
	g.pz = front if inside else 99.0
# ------------------------------------------------------------ fatigue
func rest() -> void: tired = 0.0; G.s.tired = 0.0; P.hud.black = 1.6; P.heal(20); if int(G.s.tod) == 0: P.sky.t = fmod(P.sky.t+2.0,24.0)
func _tire(dt: float) -> void: # about twenty-five minutes of professional driving without a break
	if P.driving and jb.on() and P.vel.length() > 4: tired = minf(1.0,tired+dt/1500.0); G.s.tired = tired
	if tired < 0.75: return
	warn -= dt; if warn < 0: warn = 45.0; P.toast(["أنت متعب، توقف في أقرب استراحة","Vous êtes fatigué : prenez une pause","You are tired: stop at a rest area"][int(G.s.lang)])
	if tired >= 1.0 and P.vel.length() > 6 and fmod(Time.get_ticks_msec()/1000.0,14.0) < dt: P.hud.black = 0.75 # the eyes close for a moment
func tick(dt: float) -> void:
	_tire(dt); var me := P.me_pos(); for g in gates: if g.n: _pass(g,dt)
	t -= dt; if t > 0: return
	t = 0.3; for g in gates:
		var d := Vector2(g.p.x-me.x,g.p.z-me.z).length(); if g.n == null and d < 520: _gate(g); return
		elif g.n and d > 640: g.n.queue_free(); g.n = null; g.arms = []; g.arm = [0.0,0.0]
	if G2.is_empty(): return
	var c := Vector2i(floori(me.x/128.0),floori(me.z/128.0)); var n := 0
	for k in on.keys(): if maxi(absi(k.x-c.x),absi(k.y-c.y)) > 3:
		for x in on[k]: x.queue_free()
		on.erase(k)
	for r in 3: for a in range(-r,r+1): for b in range(-r,r+1): var k := c+Vector2i(a,b); if maxi(absi(a),absi(b)) == r and G2.has(k) and not on.has(k):
		on[k] = []; for q in G2[k]: var s := _make(q); add_child(s); on[k].append(s); n += 1
		if n > 10: return
