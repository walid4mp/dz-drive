class_name Motorway extends World
# A motorway that closes on itself (about 10 km): three lanes each way through five landscapes, each with its own hour of the day and air.
# Not a real road: the real map of the roads between the wilayas is the world "dz".
const M := 1200; const HW := 17.0; const EL := 25; const RD := 14.0; const SP := 1900.0
const Z := [["DZAYER",["الجزائر","Alger","Algiers"],0.0,0.18],["KABYLIE",["القبائل","Kabylie","Kabylia"],0.22,0.41],["JIJEL",["جيجل","Jijel","Jijel"],0.45,0.58],["WAHRAN",["وهران","Oran","Oran"],0.62,0.77],["SAHARA",["الصحراء","Sahara","Sahara"],0.81,0.97]]
const YK := [[0.0,9.0],[0.18,9.0],[0.25,30.0],[0.33,58.0],[0.40,46.0],[0.47,40.0],[0.57,34.0],[0.625,7.0],[0.77,7.0],[0.86,15.0],[0.93,10.0],[1.0,9.0]]
const HK := [[0.0,10.5],[0.18,11.0],[0.235,16.9],[0.42,17.0],[0.57,17.35],[0.63,22.0],[0.765,22.6],[0.82,31.5],[0.97,33.0],[1.0,34.5]]
const GK := [[0.0,0.0],[0.17,0.0],[0.23,1.0],[0.42,1.0],[0.46,0.8],[0.58,0.8],[0.63,0.0],[0.78,0.0],[0.83,0.55],[0.95,0.5],[1.0,0.0]]
const DK := [[0.0,0.0],[0.78,0.0],[0.83,1.0],[0.95,1.0],[1.0,0.0]]
const WORKS := [[0.196,"police"],[0.345,"works"],[0.603,"police"],[0.885,"works"]]
var S := PackedVector2Array(); var T := PackedVector2Array(); var Y := PackedFloat32Array(); var LN := PackedFloat32Array(); var total := 0.0; var nz := FastNoiseLite.new(); var zone := -1; var life: MwLife; var mb: ShaderMaterial; var nr := 0
signal entered(z: int)
static func key(K: Array, u: float) -> float:
	for k in range(1,K.size()): if u <= K[k][0]: var f: float = (u-K[k-1][0])/(K[k][0]-K[k-1][0]); return lerpf(K[k-1][1],K[k][1],f*f*(3.0-2.0*f))
	return K[-1][1]
func wz(z: int, u: float) -> float: # how much of landscape z there is at u
	var a: float = Z[z][2]; var b: float = Z[z][3]; if z == 0 and u > 0.9: return smoothstep(0.97,1.0,u)
	return (smoothstep(Z[z-1][3],a,u) if z > 0 else 1.0)*(1.0-smoothstep(b,(Z[z+1][2] if z < 4 else 1.0),u))
func loc(x: float, z: float) -> Vector3: # x = place along the road in samples, y = metres to the right of the middle, z = height of the road
	var a := fposmod(-atan2(z,x)/TAU,1.0)*M; var k := a
	for q in 3: var i := int(k)%M; var j := (i+1)%M; var f := k-floorf(k); var c := S[i].lerp(S[j],f); var sg := S[j]-S[i]; k = fposmod(k+(Vector2(x,z)-c).dot(sg)/sg.length_squared()*0.9,M)
	var i := int(k)%M; var j := (i+1)%M; var f := k-floorf(k); var c := S[i].lerp(S[j],f); var t := T[i].lerp(T[j],f).normalized(); return Vector3(k,(Vector2(x,z)-c).dot(Vector2(-t.y,t.x)),lerpf(Y[i],Y[j],f))
func at(k: float, lat: float) -> Vector3: # a point beside the road; far out the rows follow the radius, so they never cross
	k = fposmod(k,M); var i := int(k)%M; var j := (i+1)%M; var f := k-floorf(k); var c := S[i].lerp(S[j],f); var t := T[i].lerp(T[j],f).normalized(); var r := Vector2(-t.y,t.x); var o := c.normalized(); r = r.lerp(o,smoothstep(60,260,absf(lat))); var p := c+r*lat; return Vector3(p.x,side(k/M,lat,p.x,p.y,lerpf(Y[i],Y[j],f)),p.y)
func yaw_at(k: float) -> float: var t := T[int(fposmod(k,M))]; return atan2(-t.x,-t.y)
func side(u: float, lat: float, x: float, z: float, y: float) -> float:
	var a := absf(lat)-HW; if a <= 0: return y
	var n := nz.get_noise_2d(x,z)*0.5+0.5; var n2 := nz.get_noise_2d(x*3.1+900.0,z*3.1); var h := 0.0; var far := smoothstep(300,800,a)*smoothstep(1100,900,a)
	for q in 5:
		var w := wz(q,u); if w <= 0.001: continue
		var v := y+0.14
		match q:
			0: # the bay on the left with two capes that carry a few houses, the town on the right
				if lat < 0: v = lerpf(v-smoothstep(3,16,a)*1.2,-9.0,smoothstep(0,16,a-cape(u)))+smoothstep(560,860,a)*(34.0+50.0*n)
				else: v += smoothstep(60,420,a)*26.0*n+far*50.0
			1: v += smoothstep(3,150,a)*(18.0+62.0*n)+n2*3.0*smoothstep(4,30,a)+far*70.0 if lat < 0 else -smoothstep(3,90,a)*20.0*n+smoothstep(110,420,a)*(30.0+70.0*n)+n2*2.0*smoothstep(4,30,a)+far*60.0
			2:
				if lat < 0: v += smoothstep(1.5,26,a)*(15.0+22.0*n)+smoothstep(25,260,a)*70.0*n+n2*4.0*smoothstep(3,20,a)+far*50.0
				else: v = lerpf(v+n2*1.5*smoothstep(3,12,a),-9.0,smoothstep(4,58,a))
			3: v = v+smoothstep(60,420,a)*30.0*n+far*50.0 if lat < 0 else lerpf(v,-8.0,smoothstep(15,34,a))
			4: v += smoothstep(5,70,a)*(n*15.0-3.0+n2*1.6)+smoothstep(100,600,a)*42.0*n+far*25.0
		h += v*w
	return h
static func cape(u: float) -> float: return 17.0+52.0*(smoothstep(0.050,0.058,u)*smoothstep(0.076,0.068,u)+smoothstep(0.118,0.126,u)*smoothstep(0.150,0.142,u))
func build(rid: String) -> void:
	id = rid; P = {"sea":false,"sky":"day","g":0.8,"mt":Color(0.4,0.5,0.5)}; rng.seed = 77; nz.seed = 9; nz.frequency = 0.0042; nz.fractal_octaves = 3; _env(); env.fog_density = 0.00065; env.sky_rotation.y = 0.6; progress.emit(0.05); await get_tree().process_frame
	for k in M: var a := -TAU*k/M; var r := 1500.0+190.0*sin(3.0*a+0.6)+75.0*sin(5.0*a+1.0); S.append(Vector2(cos(a),sin(a))*r); Y.append(key(YK,float(k)/M))
	for k in M: T.append((S[(k+1)%M]-S[(k-1+M)%M]).normalized()); LN.append(total); total += S[k].distance_to(S[(k+1)%M])
	_net(); spawn = at(M*0.035,7.7); spawn_yaw = yaw_at(M*0.035); progress.emit(0.12); await get_tree().process_frame
	for c in 24: _land(c); if c%4 == 3: progress.emit(0.12+0.012*c); await get_tree().process_frame
	for c in 24: _road(c)
	var sea := PlaneMesh.new(); sea.size = Vector2(9000,9000); var sm := _mi(sea,false); var mt := ShaderMaterial.new(); mt.shader = load("res://shaders/sea.gdshader"); sm.material_override = mt
	progress.emit(0.45); await get_tree().process_frame; _city(); progress.emit(0.6); await get_tree().process_frame; _green(); progress.emit(0.78); await get_tree().process_frame; _extras(); progress.emit(0.9); await get_tree().process_frame
	_map(); shops = Shops.new(); add_child(shops); life = MwLife.new(); add_child(life); life.setup(self); progress.emit(1.0)
# ------------------------------------------------------------ road network
func _net() -> void:
	var E := M/EL; eof = PackedInt32Array([0]); names = []; for q in Z: names.append("%s|%s"%[q[1][0],q[1][1]])
	for e in E:
		nodes.append(S[e*EL].x); nodes.append(S[e*EL].y); eab.append_array([e,(e+1)%E]); eat.append_array([0,int(RD*2*5),0,1]); enm.append(zone_at((e+0.5)/E))
		for k in EL+1: var p := S[(e*EL+k)%M]; ept.append(p.x); ept.append(p.y)
		eof.append(ept.size()/2)
	sig.resize(E); net_ready()
func zone_at(u: float) -> int:
	var b := 0; for q in 5: if wz(q,u) > wz(b,u): b = q
	return b
func lane(e: int, dir: int, off: float) -> PackedVector2Array:
	var o := PackedVector2Array(); for q in range(0,EL,2):
		var k := e*EL+(q if dir > 0 else EL-q); var i := (k+M)%M; var f := off
		if off > 10.5: for w in WORKS: var d: float = (float(i)/M-w[0])*total; if dir > 0: f = lerpf(f,8.4,smoothstep(-150.0,-85.0,d)*smoothstep(70.0,35.0,d)) # the right lane is closed there
		var r := Vector2(-T[i].y,T[i].x)*dir; o.append(S[i]+r*f)
	return o
func edges_near(p: Vector3, rad: float) -> PackedInt32Array:
	var o := PackedInt32Array(); var E := M/EL; var c := loc(p.x,p.z).x/EL; var n := ceili(rad/(total/E)); for q in range(-n,n+1): var e := posmod(int(c)+q,E); if not o.has(e): o.append(e)
	return o
func near_edge(p: Vector3, _rad := 40.0) -> Dictionary: var l := loc(p.x,p.z); var i := int(l.x)%M; var c := S[i].lerp(S[(i+1)%M],l.x-floorf(l.x)); var s := 1.0 if l.y >= 0 else -1.0; return {"e":i/EL,"d":maxf(0.0,absf(l.y)-HW),"p":c,"dir":T[i]*s,"hw":RD}
func on_road(x: float, z: float) -> bool: return absf(loc(x,z).y) < HW
func in_city(_x: float, _z: float) -> bool: return false
func terr(x: float, z: float) -> float: return ground(x,z)
func ground(x: float, z: float, _y := 999.0) -> float: var l := loc(x,z); return l.z if absf(l.y) <= HW else side(l.x/M,l.y,x,z,l.z)
func gap(k: int) -> bool: return k%120 in [60,61,62,63] # openings in the middle to turn round
func resolve(x: float, z: float, r: float, _y := -9999.0) -> Vector2:
	var l := loc(x,z); var a := absf(l.y); var s := 1.0 if l.y >= 0 else -1.0; var b := a if gap(int(l.x)) else maxf(a,0.62+r); b = minf(b,HW-0.35-r)
	if life:
		for q in life.solid:
			var dv := Vector2(x-q.x,z-q.z); var dl := dv.length(); if dl < q.y+r and dl > 0.01: return dv/dl*(q.y+r-dl)
	if absf(b-a) < 0.0001: return Vector2.ZERO
	var t := T[int(l.x)%M]; return Vector2(-t.y,t.x)*(b-a)*s
func inside(p: Vector3) -> Vector3: return p
func road_point(r: RandomNumberGenerator, from: Vector3, lo: float, hi: float) -> Vector3: var l := loc(from.x,from.z); return at(l.x+r.randf_range(lo,hi)/total*M*(1.0 if l.y >= 0 else -1.0),(3.5+4.2*(r.randi()%3))*(1.0 if l.y >= 0 else -1.0))
func route(a: Vector3, b: Vector3, _face := Vector2.ZERO) -> PackedVector2Array: # along the side the player drives on
	var la := loc(a.x,a.z); var lb := loc(b.x,b.z); var s := 1.0 if la.y >= 0 else -1.0; var n := int(fposmod((lb.x-la.x)*s,M)); var o := PackedVector2Array(); for q in range(2,n,2): var p := at(la.x+q*s,s*7.7); o.append(Vector2(p.x,p.z))
	o.append(Vector2(b.x,b.z)); return o
func race_path() -> PackedVector3Array:
	var r := PackedVector3Array(); for k in M/2: r.append(at(M*0.035+k,7.7))
	return r
func map_span() -> float: return SP*2
func m2p(x: float, z: float) -> Vector2: return Vector2((x+SP)/(SP*2),(z+SP)/(SP*2))
func street(p: Vector3) -> String: return G.tr3(Z[zone_at(loc(p.x,p.z).x/M)][1])
func dests() -> Array:
	if _ds.is_empty(): for q in Z: _ds.append([q[1],at((q[2]+q[3])*0.5*M,11.0)])
	return _ds
func gates() -> Array: return [[at(M*0.10,15.5),0,["مخرج الجزائر العاصمة","Sortie Alger","Exit to Algiers"]],[at(M*0.52,15.5),2,["مخرج قسنطينة","Sortie Constantine","Exit to Constantine"]],[at(M*0.70,15.5),1,["مخرج وهران","Sortie Oran","Exit to Oran"]],[at(M*0.90,15.5),6,["مخرج تمنراست","Sortie Tamanrasset","Exit to Tamanrasset"]]]
func hour() -> float: return fposmod(key(HK,here),24.0)
var here := 0.035
func tick(p: Vector3, _n := 1) -> void: # az: beside the bay the sun stands behind the driver
	here = loc(p.x,p.z).x/M; air.gold = key(GK,here); air.dust = key(DK,here); air.clear = wz(0,here); air.az = wz(0,here)*wrapf(rad_to_deg(yaw_at(M*0.07))-38.0-152.0,-180.0,180.0); for q in 5: if wz(q,here) > 0.6 and q != zone: zone = q; entered.emit(q)
func fleet() -> Array: return ["p208","kamio","golf7","maruta","doblo","symbol","logan","livo","maruta","actros","clio","picanto","hilux","golf","taxi","clio4","boxer","accent","maruta","duke","qashqai","cclass","symbol","ibiza","doblo","isuzu","p301","livo","golf7","rs3","hino","logan","picanto","crafter","clio","hilux","pkhatch","pksedan","pkvan","golf2","pkwagon","pksuv","pkcoupe","pkcompact","pkpick","pkoff"].map(func(q): return q if CarVis.SPEC.has(q) else "picanto")
func tone(r: RandomNumberGenerator) -> Color: return [Color(0.93,0.93,0.92),Color(0.93,0.93,0.92),Color(0.90,0.91,0.92),Color(0.93,0.93,0.92),Color(0.62,0.65,0.68),Color(0.05,0.05,0.06),Color(0.62,0.05,0.04),Color(0.05,0.16,0.48),Color(0.20,0.22,0.25),Color(0.90,0.52,0.04),Color(0.05,0.33,0.33),Color(0.05,0.14,0.27),Color(0.05,0.14,0.27),Color(0.92,0.66,0.06),Color(0.30,0.02,0.05)][r.randi()%15]
# ------------------------------------------------------------ ground and road
const LAT := [17.0,19.5,23.0,28.0,35.0,45.0,60.0,82.0,115.0,165.0,235.0,330.0,460.0,640.0,860.0,1150.0]
func _tint(u: float, lat: float, h: float, ny: float) -> Color:
	var c := Color(0,0,0,0); var a := absf(lat); for q in 5:
		var w := wz(q,u); if w <= 0.001: continue
		var k: Color = [Color(0.36,0.35,0.24,0.22),Color(0.37,0.35,0.17,0.26),Color(0.30,0.33,0.17,0.30),Color(0.42,0.38,0.29,0.10),Color(0.60,0.33,0.17,0.0)][q]
		if q == 0 and lat < 0: k = Color(0.34,0.37,0.20,0.26) if h > 7.0 else Color(0.56,0.50,0.38,0.0)
		elif q == 0 and a < 40: k = Color(0.40,0.41,0.27,0.24)
		if q == 3 and lat > 0: k = Color(0.44,0.41,0.37,1.0) if a < HW+15 else Color(0.62,0.52,0.36,0.0)
		if q in [1,2] and ny < 0.80: k = k.lerp(Color(0.44,0.35,0.25,0.62),smoothstep(0.80,0.62,ny))
		if h < 1.5 and q == 2: k = Color(0.36,0.31,0.24,0.66)
		c += k*w
	return c
func _land(c: int) -> void:
	var mat := ML.mats.get("mwland") as ShaderMaterial
	if mat == null: mat = ShaderMaterial.new(); mat.shader = load("res://shaders/land.gdshader"); for k in ["grass","sand","rock"]: mat.set_shader_parameter(k,load("res://tex/ph_%s.jpg"%k)); mat.set_shader_parameter("pav",load("res://tex/ph_paver.jpg")); ML.mats["mwland"] = mat
	var n := M/24; var st := 2
	for sd in [-1.0,1.0]:
		var v := PackedVector3Array(); var nn := PackedVector3Array(); var col := PackedColorArray(); var ix := PackedInt32Array(); var C := LAT.size() if sd > 0 else LAT.size()-1; var R := n/st+1
		for r in R: for q in C: v.append(at(c*n+r*st,sd*LAT[q]))
		for r in R: for q in C:
			var k0 := c*n+r*st; var a := at(k0+st,sd*LAT[q])-at(k0-st,sd*LAT[q]); var b := at(k0,sd*(LAT[mini(q+1,C-1)]))-at(k0,sd*LAT[maxi(q-1,0)]); var m: Vector3 = a.cross(b)*sd; m = (m if m.y > 0 else -m).normalized(); nn.append(m); col.append(_tint(fposmod(float(k0)/M,1.0),sd*LAT[q],v[r*C+q].y,m.y))
		for r in R-1: for q in C-1: var a := r*C+q; ix.append_array([a,a+C,a+1,a+1,a+C,a+C+1] if sd > 0 else [a,a+1,a+C,a+1,a+C+1,a+C])
		var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[0] = v; arr[1] = nn; arr[Mesh.ARRAY_COLOR] = col; arr[Mesh.ARRAY_INDEX] = ix; var me := ArrayMesh.new(); me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr); me.surface_set_material(0,mat); _mi(me,false)
func _road(c: int) -> void:
	var mat := ML.mats.get("mway") as ShaderMaterial
	if mat == null: mat = ShaderMaterial.new(); mat.shader = load("res://shaders/mway.gdshader"); mat.set_shader_parameter("tex",load("res://tex/ph_asphalt.jpg")); mat.set_shader_parameter("wear",load("res://tex/wear.png")); ML.mats["mway"] = mat
	var n := M/24; var v := PackedVector3Array(); var nn := PackedVector3Array(); var u := PackedVector2Array(); var u2 := PackedVector2Array(); var ix := PackedInt32Array()
	for r in n+1:
		var k := c*n+r; var i := k%M; var l := LN[i] if k < M else total; var w := float(i)/M; var up := (at(k+1,0)-at(k-1,0)).cross(Vector3(-T[i].y,0,T[i].x)); up = up if up.y > 0 else -up
		for q in [-HW,0.0,HW]: v.append(at(k,q)+(Vector3(0,0.02,0) if q == 0 else Vector3.ZERO)); nn.append(up.normalized()); u.append(Vector2(q,l)); u2.append(Vector2(wz(4,w)*0.9,1.0-wz(4,w)-wz(2,w)*0.0))
	for r in n: for q in 2: var a := r*3+q; ix.append_array([a,a+3,a+1,a+1,a+3,a+4])
	var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[0] = v; arr[1] = nn; arr[Mesh.ARRAY_TEX_UV] = u; arr[Mesh.ARRAY_TEX_UV2] = u2; arr[Mesh.ARRAY_INDEX] = ix; var me := ArrayMesh.new(); me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr); me.surface_set_material(0,mat); _mi(me,false)
	# the wall in the middle and what stands along both edges
	var b := ML.MB.new(); var conc := Color(0.66,0.63,0.57)
	for r in n:
		var k := c*n+r; var w := fposmod(float(k)/M,1.0); var z := zone_at(w); var t0 := T[k%M]; var t1 := T[(k+1)%M]; var p0 := at(k,0); var p1 := at(k+1,0); var r0 := Vector3(-t0.y,0,t0.x); var r1 := Vector3(-t1.y,0,t1.x)
		if not gap(k%M): _ext(b,p0,p1,r0,r1,[[-0.42,0.0],[-0.30,0.22],[-0.14,0.36],[-0.10,0.92],[0.10,0.92],[0.14,0.36],[0.30,0.22],[0.42,0.0]],conc*(0.96+0.04*(k%2)))
		for sd in [-1.0,1.0]:
			var e0: Vector3 = p0+r0*sd*(HW-0.1); var e1: Vector3 = p1+r1*sd*(HW-0.1); var cl := conc.lerp(Color(0.72,0.62,0.46),0.45 if z in [1,2] else 0.0)
			if z == 3: for q in 4: _ext(b,e0.lerp(e1,q/4.0),e0.lerp(e1,(q+1)/4.0),r0*sd,r1*sd,[[-0.16,0.0],[-0.14,0.26],[0.22,0.26],[0.24,0.0]],Color(0.70,0.10,0.08) if (k*4+q)%2 else Color(0.90,0.90,0.88))
			elif z in [0,4] or z == 2 and sd > 0: _ext(b,e0,e1,r0*sd,r1*sd,[[-0.06,0.42],[-0.12,0.52],[-0.05,0.62],[-0.12,0.72],[-0.06,0.82],[0.0,0.82],[0.0,0.42]],Color(0.64,0.66,0.68)); b.bx(e0+r0*sd*0.08+Vector3(0,0.35,0),Vector3(0.12,0.9,0.12),Color(0.45,0.46,0.48))
			else: _ext(b,e0,e1,r0*sd,r1*sd,[[-0.22,0.0],[-0.14,0.30],[-0.10,0.86],[0.14,0.86],[0.16,0.0]],cl)
			if z == 0 and sd > 0 and k%2 == 0: # garden wall: cream pillars, pale panels, blue railing on top
				var w0 := at(k,HW+5.2); var w1 := at(k+2,HW+5.2); var wd := w1-w0; var W0 := Transform3D(Basis.looking_at(wd.normalized()),w0+wd*0.5); b.box(W0*Transform3D(Basis(),Vector3(0,0.55,0)),Vector3(0.22,1.5,wd.length()),Color(0.74,0.70,0.60)); for q in 3: b.box(W0*Transform3D(Basis(),Vector3(0,0.95,wd.length()*(q/3.0-0.5))),Vector3(0.42,2.3,0.42),Color(0.82,0.78,0.68))
				for q in 2: b.box(W0*Transform3D(Basis(),Vector3(0,1.62+q*0.48,0)),Vector3(0.07,0.07,wd.length()),Color(0.10,0.34,0.55))
				for q in 8: b.box(W0*Transform3D(Basis(),Vector3(0,1.72,wd.length()*((q+0.5)/8.0-0.5))),Vector3(0.05,0.85,0.05),Color(0.10,0.34,0.55))
	_mi(b.commit(ArrayMesh.new(),ML.std("mwall",Color.WHITE,0.9)),false,900.0)
func _ext(b: ML.MB, p0: Vector3, p1: Vector3, r0: Vector3, r1: Vector3, prof: Array, c: Color) -> void: # a profile (right, up) drawn along the road, seen from both sides
	var m := (p1-p0).cross(r0); var fl := m.y < 0; for q in prof.size()-1:
		var a: Vector3 = p0+r0*prof[q][0]+Vector3.UP*prof[q][1]; var d: Vector3 = p0+r0*prof[q+1][0]+Vector3.UP*prof[q+1][1]; var a1: Vector3 = p1+r1*prof[q][0]+Vector3.UP*prof[q][1]; var d1: Vector3 = p1+r1*prof[q+1][0]+Vector3.UP*prof[q+1][1]; var cc := c*(0.86 if prof[q][1] < 0.3 else 1.0); cc.a = 1
		if fl: b.quad(a,a1,d1,d,cc)
		else: b.quad(a,d,d1,a1,cc)
# ------------------------------------------------------------ houses
class BB:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedVector2Array(); var u2 := PackedVector2Array(); var c := PackedColorArray(); var i := PackedInt32Array()
	func face(a: Vector3, b: Vector3, cc: Vector3, d: Vector3, uv: Vector2, lay: float, sd: float, col: Color) -> void:
		var k := v.size(); var nn := (b-a).cross(d-a).normalized(); v.append_array([a,b,cc,d]); for q in 4: n.append(nn); u2.append(Vector2(lay,sd)); c.append(col)
		u.append_array([Vector2(0,uv.y),uv,Vector2(uv.x,0),Vector2(0,0)]); i.append_array([k,k+2,k+1,k,k+3,k+2])
	func box(t: Transform3D, w: float, h: float, d: float, y0: float, lay: float, sd: float, col: Color, cell := Vector2(8.0,6.0)) -> void: # w along the road
		var x := w*0.5; var z := d*0.5; var q := [Vector3(-x,y0,z),Vector3(x,y0,z),Vector3(x,y0,-z),Vector3(-x,y0,-z)]; for e in 4: var a: Vector3 = q[e]; var b: Vector3 = q[(e+1)%4]; var U := Vector3(0,h,0); face(t*a,t*b,t*(b+U),t*(a+U),Vector2(maxf(0.5,roundf(a.distance_to(b)/cell.x*2)*0.5),roundf(h/cell.y*2)*0.5),lay,sd,col)
	func top(t: Transform3D, w: float, d: float, y: float, col: Color) -> void: var x := w*0.5; var z := d*0.5; face(t*Vector3(-x,y,z),t*Vector3(x,y,z),t*Vector3(x,y,-z),t*Vector3(-x,y,-z),Vector2(w/8,d/8),17.0,0.0,col)
	func commit(mat: Material) -> ArrayMesh: var a := []; a.resize(Mesh.ARRAY_MAX); a[0] = v; a[1] = n; a[Mesh.ARRAY_TEX_UV] = u; a[Mesh.ARRAY_TEX_UV2] = u2; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_INDEX] = i; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a); m.surface_set_material(0,mat); return m
static func bld_mat() -> ShaderMaterial:
	if ML.mats.has("mwbld"): return ML.mats["mwbld"]
	var im: Array[Image] = []; for k in 18:
		var i: Image = load("res://tex/fac_%d.png"%k).get_image(); if i.is_compressed(): i.decompress()
		i.convert(Image.FORMAT_RGBA8); if int(G.s.q) == 0: i.resize(256,256)
		i.generate_mipmaps(); im.append(i)
	var ta := Texture2DArray.new(); ta.create_from_images(im); var m := ShaderMaterial.new(); m.shader = load("res://shaders/bld.gdshader"); m.set_shader_parameter("fac",ta); m.set_shader_parameter("white",0.0); ML.mats["mwbld"] = m; return m
func _city() -> void:
	mb = bld_mat(); var low := int(G.s.q) == 0
	for c in 24:
		var b := BB.new(); var x := ML.MB.new(); var n := M/24; var k := float(c*n)
		for sd in [-1.0,1.0]:
			for row in (1 if low else 2):
				var s := k; while s < k+n:
					var u := fposmod(s/M,1.0); var z := zone_at(u); var w := rng.randf_range(13,25) if row == 0 else rng.randf_range(20,34); var st := (w+rng.randf_range(0.5,9.0 if row == 0 else 26.0))/total*M; var ww := maxf(wz(0,u),wz(3,u))
					if ww < 0.75 or z == 3 and sd > 0 or absf(u-0.085) < 0.019 and sd > 0 or z == 0 or rng.randf() < 0.10: s += st; continue
					var d := rng.randf_range(11,16); var p := at(s+st*0.5,sd*(HW+(17.0 if row == 0 else 70.0)+d*0.5+rng.randf_range(0,3))); p.y -= 0.6; var t := Transform3D(Basis(Vector3.UP,yaw_at(s)+PI*0.5*sd),p); var fl := rng.randi_range(3,6) if row == 0 else rng.randi_range(7,14); if z == 3: fl += 2
					var lay: int = [12,0,2,12,13,0,7][rng.randi()%7] if z == 0 else [3,1,14,15,0,3][rng.randi()%6]; if row == 1: lay = [2,0,14,3][rng.randi()%4]
					var brick := lay == 12; var tint: Color = Color(1,1,1) if brick else [Color(1,0.98,0.94),Color(1,0.92,0.80),Color(0.93,0.95,0.98),Color(1,0.88,0.78),Color(0.90,0.86,0.80)][rng.randi()%5]; var sdv := rng.randf(); var H := fl*3.05
					if row == 0: b.box(t,w,3.7,d,0.0,8.0+rng.randi()%3,sdv,Color.WHITE,Vector2(8.0,7.4)); x.box(t*Transform3D(Basis(),Vector3(0,3.75,0)),Vector3(w+0.5,0.22,d+1.6),Color(0.60,0.57,0.52)); b.box(t,w,H,d,3.7,lay,sdv,tint); H += 3.7
					else: b.box(t,w,H,d,0.0,lay,sdv,tint)
					b.top(t,w,d,H,Color(0.92,0.90,0.86)); var K := Color(0.62,0.60,0.56)
					if brick: # the next floor is always planned: columns with bare steel
						for a in range(0,int(w/4.2)+1): for e in [-1,1]: var o := Vector3(-w*0.5+0.3+a*(w-0.6)/int(w/4.2),H,e*(d*0.5-0.3)); x.box(t*Transform3D(Basis(),o+Vector3(0,0.7,0)),Vector3(0.34,1.4,0.34),K); x.box(t*Transform3D(Basis(),o+Vector3(0.08,1.9,0)),Vector3(0.05,1.1,0.05),Color(0.34,0.17,0.10)); x.box(t*Transform3D(Basis(),o+Vector3(-0.08,1.8,0.06)),Vector3(0.05,0.9,0.05),Color(0.34,0.17,0.10))
					else: for e in [-1,1]: x.box(t*Transform3D(Basis(),Vector3(0,H+0.45,e*(d*0.5-0.1))),Vector3(w,0.9,0.2),K*1.25); x.box(t*Transform3D(Basis(),Vector3(e*(w*0.5-0.1),H+0.45,0)),Vector3(0.2,0.9,d),K*1.25)
					if row == 0: # balconies towards the road, tank and dish on the roof
						if not brick or rng.randf() < 0.5: var bx := rng.randf_range(-w*0.25,w*0.25); for f in range(1,fl): x.box(t*Transform3D(Basis(),Vector3(bx,3.7+f*3.05-0.05,d*0.5+0.55)),Vector3(3.4,0.14,1.1),K*1.2); x.box(t*Transform3D(Basis(),Vector3(bx,3.7+f*3.05+0.5,d*0.5+1.06)),Vector3(3.4,0.95,0.07),(tint*0.86 if not brick else K*1.1))
						x.loft(t*Transform3D(Basis(),Vector3(rng.randf_range(-w*0.3,w*0.3),H,0)),[[0,0.7,0.7],[1.3,0.7,0.7],[1.45,0.1,0.1]],8,Color(0.86,0.88,0.90) if rng.randf() < 0.6 else Color(0.12,0.30,0.62))
					s += st
		if b.v.size() > 0: _mi(b.commit(mb),true,[700.0,1100.0,1600.0,2200.0][int(G.s.q)]); _mi(x.commit(ArrayMesh.new(),ML.std("trim2",Color.WHITE,0.9)),false,[160.0,260.0,420.0,600.0][int(G.s.q)])
	_villas()
func _villas() -> void: # the suburbs beside the bay: cream villas under red tiles, apartment blocks behind them, a few white houses on the capes
	var low := int(G.s.q) == 0; for c in 24:
		var n := M/24; var b := BB.new(); var x := ML.MB.new(); for row in 4:
			var s := float(c*n); while s < (c+1)*n:
				var u := fposmod(s/M,1.0); var blk: bool = row == 2 or row == 3 and rng.randf() < 0.35; var w := rng.randf_range(16,24) if blk else rng.randf_range(11,16); var st: float = (w+rng.randf_range(4,14)*(2.2 if blk else 1.0))/total*M; var s0 := s; s += st
				if wz(0,u) < 0.75 or row < 3 and absf(u-0.085) < 0.019 or low and row == 1 or rng.randf() < 0.14: continue
				if row == 3 and cape(u) < 60: continue
				var d := rng.randf_range(10,14); var lat: float = [HW+rng.randf_range(22,27),HW+rng.randf_range(46,56),HW+rng.randf_range(84,105),-(HW+rng.randf_range(30,48))][row]; var sd := signf(lat); var p := at(s0+st*0.5,lat); p.y -= 0.8; var t := Transform3D(Basis(Vector3.UP,yaw_at(s0)+PI*0.5*sd+rng.randf_range(-0.12,0.12)),p)
				var fl := rng.randi_range(5,10) if blk else rng.randi_range(1,3); var H := fl*3.05+0.8; var wall: Color = [Color(1,0.93,0.76),Color(1,0.90,0.70),Color(1,0.97,0.90),Color(0.98,0.84,0.66)][rng.randi()%4]; b.box(t,w,H,d,0.0,[2,0,14,3][rng.randi()%4],rng.randf(),wall)
				if blk: b.top(t,w,d,H,Color(0.92,0.90,0.86)); for e in [-1,1]: x.box(t*Transform3D(Basis(),Vector3(0,H+0.4,e*(d*0.5-0.1))),Vector3(w,0.9,0.2),Color(0.86,0.80,0.68)); x.box(t*Transform3D(Basis(),Vector3(e*(w*0.5-0.1),H+0.4,0)),Vector3(0.2,0.9,d),Color(0.86,0.80,0.68))
				if blk: x.box(t*Transform3D(Basis(),Vector3(w*0.2,H+1.5,0)),Vector3(4,3,4),Color(0.84,0.78,0.66)); for f in range(1,fl): for e in [-0.28,0.28]: x.box(t*Transform3D(Basis(),Vector3(w*e,f*3.05+1.0,d*0.5+0.5)),Vector3(3.2,1.0,1.0),Color(0.88,0.80,0.66))
				else: # hipped roof of red tiles with a lighter eave
					var rf := Color(0.55,0.17,0.10)*rng.randf_range(0.9,1.15); rf.a = 1; var a := w*0.5+0.7; var e := d*0.5+0.7; var h1 := H+2.5; var g := a-e*0.75; x.box(t*Transform3D(Basis(),Vector3(0,H+0.05,0)),Vector3(a*2,0.22,e*2),Color(0.80,0.74,0.62)); var L := [Vector3(-a,H+0.14,e),Vector3(a,H+0.14,e),Vector3(a,H+0.14,-e),Vector3(-a,H+0.14,-e),Vector3(-g,h1,0),Vector3(g,h1,0)]
					for f in [[0,1,5,4],[1,2,5,5],[2,3,4,5],[3,0,4,4]]: x.quad(t*L[f[0]],t*L[f[1]],t*L[f[2]],t*L[f[3]],rf)
		if b.v.size() > 0: _mi(b.commit(mb),true,[700.0,1100.0,1600.0,2200.0][int(G.s.q)]); _mi(x.commit(ArrayMesh.new(),ML.std("trim2",Color.WHITE,0.9)),false,[420.0,700.0,1000.0,1500.0][int(G.s.q)])
# ------------------------------------------------------------ trees, lamps
func _green() -> void:
	var q := int(G.s.q); var A := {"palm":[],"tree":[],"date":[],"umb":[],"cyp":[],"olive":[],"pine":[],"bush":[],"grass":[]}; var C := {"bush":[],"tree":[],"pine":[]}; var led := []
	var put := func(n: String, k: float, lat: float, lo: float, hi: float) -> Transform3D:
		var p := at(k,lat); p.y -= 0.12; var t := Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*rng.randf_range(lo,hi)),p)
		if p.y > 0.4: A[n].append(t)
		return t
	for k in M:
		var u := float(k)/M; var z := zone_at(u); for sd in [-1.0,1.0]:
			if z == 3:
				if k%2 == 0: led.append(put.call("palm",k+rng.randf()*0.2,sd*(HW+3.6),0.95,1.25))
			elif z == 0 and sd > 0: # date palms in loose groups, dark hedges behind the wall
				if nz.get_noise_1d(k*260.0) > -0.12 and rng.randf() < 0.62: put.call("date",k+rng.randf()*0.7,HW+rng.randf_range(7.0,11.0),0.85,1.25)
				if rng.randf() < 0.55: put.call(["bush","olive","tree"][rng.randi()%3],k+rng.randf(),HW+rng.randf_range(7,15),0.8,1.3)
				if rng.randf() < 0.45: put.call(["bush","olive","tree","date"][rng.randi()%4],k+rng.randf(),HW+rng.randf_range(20,120),0.8,1.3)
			elif z == 0: # umbrella pines and bushes between the road and the bay
				var cp := cape(u); if nz.get_noise_1d(k*300.0+5000.0) > 0.05 and rng.randf() < 0.45: put.call("umb",k+rng.randf(),-(HW+rng.randf_range(5.0,13.0)),0.85,1.15)
				if rng.randf() < 0.42: put.call("bush",k+rng.randf(),-(HW+rng.randf_range(3.0,13.0)),0.9,1.5)
				if cp > 30 and rng.randf() < 0.6: put.call(["umb","tree","date"][rng.randi()%3],k+rng.randf(),-(HW+rng.randf_range(20.0,cp-4)),0.8,1.1)
			elif z == 1 or z == 2:
				for g in ([3,5,7,8][q] if z == 1 else [2,3,5,6][q]):
					var a := pow(rng.randf(),1.7)*170.0+3.5; if z == 2 and sd > 0: a = rng.randf_range(2.5,34)
					var r := rng.randf(); var n := "tree" if r < 0.34 else "pine" if r < 0.60 else "olive" if r < 0.76 else "cyp" if r < 0.86 else "bush"; if z == 2 and sd > 0 and a < 14: n = "bush"
					if a > 26 or n in ["bush","olive"] or rng.randf() < 0.5: put.call(n,k+rng.randf(),sd*(HW+a),1.0,1.75)
			elif rng.randf() < 0.10: put.call("olive" if rng.randf() < 0.6 else "bush",k+rng.randf(),sd*(HW+rng.randf_range(6,130)),0.8,1.3)
			if q > 0 and z != 3 and z != 4: for g in [0,2,3,4][q]: put.call("grass",k+rng.randf(),sd*(HW+rng.randf_range(0.5,7.0)),0.7,1.5)
	var vis: float = [260.0,420.0,650.0,900.0][q]
	for e in [["palm",palm_mesh(),vis,true],["date",date_mesh(),vis,true],["umb",umbrella_mesh(),vis,true],["tree",plant_mesh(0),vis,true],["cyp",plant_mesh(1),vis,true],["olive",plant_mesh(2),vis*0.8,true],["pine",plant_mesh(3),vis,true],["bush",plant_mesh(4),vis*0.5,false],["grass",plant_mesh(5),[0.0,70.0,100.0,150.0][q],false]]: if A[e[0]]: _multi(e[1],A[e[0]],[],e[2],e[3] and q > 1)
	# lights wrapped around the trunks of the palms
	var b := ML.MB.new(); for k in 78: var y := 1.0+k*0.066; var a := k*0.82; var r := lerpf(0.33,0.25,y/7.6); b.bx(Vector3(cos(a)*r+0.5*pow(y/7.6,2.0),y,sin(a)*r),Vector3(0.07,0.07,0.07)); 
	var lm := ShaderMaterial.new(); lm.shader = load("res://shaders/ledwrap.gdshader"); if led: _multi(b.commit(ArrayMesh.new(),lm),led,[],220.0,false)
	# lamps: two arms over the middle, spacing 40 m
	var lx := []
	for w in int(total/40.0):
		var i := LN.bsearch(w*40.0)%M
		if wz(4,float(i)/M) < 0.5: lx.append(Transform3D(Basis(Vector3.UP,yaw_at(i)),at(i,0)))
	b = ML.MB.new(); var c := Color(0.74,0.76,0.77); b.loft(Transform3D(),[[0,0.17,0.17],[1.2,0.13,0.13],[10.4,0.075,0.075]],8,c); for s in [-1,1]: b.box(Transform3D(Basis(Vector3.BACK,s*0.16),Vector3(s*1.15,10.55,0)),Vector3(2.4,0.09,0.09),c,true); b.box(Transform3D(Basis(Vector3.BACK,s*0.10),Vector3(s*2.6,10.76,0)),Vector3(1.0,0.10,0.34),Color(0.66,0.66,0.60),true)
	_multi(b.commit(ArrayMesh.new(),ML.std("trim2",Color.WHITE,0.9)),lx,[],[260.0,420.0,650.0,900.0][q]); var f := flare([[Vector3(-2.6,10.65,0),1.5,Color(1.0,0.86,0.62)],[Vector3(2.6,10.65,0),1.5,Color(1.0,0.86,0.62)]]); _multi(f,lx,[],700.0,false)
static func flare(L: Array) -> ArrayMesh: # [place, size, colour, direction]
	var v := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedVector2Array(); var u2 := PackedVector2Array(); var c := PackedColorArray(); var ix := PackedInt32Array()
	for q in L:
		var k := v.size(); ix.append_array([k,k+1,k+2,k,k+2,k+3])
		for e in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]: v.append(q[0]); n.append(q[3] if q.size() > 3 else Vector3.ZERO); u.append(e); u2.append(Vector2(q[1],1.0 if q.size() > 3 else 0.0)); c.append(q[2])
	var a := []; a.resize(Mesh.ARRAY_MAX); a[0] = v; a[1] = n; a[Mesh.ARRAY_TEX_UV] = u; a[Mesh.ARRAY_TEX_UV2] = u2; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_INDEX] = ix; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a); var mt := ShaderMaterial.new(); mt.shader = load("res://shaders/flare.gdshader"); m.surface_set_material(0,mt); m.custom_aabb = AABB(Vector3(-6,-1,-6),Vector3(12,16,12)); return m
# ------------------------------------------------------------ mosque, bridges, signs
func _txt(t: String, x: Transform3D, size: float, col: Color, vis := 260.0) -> void: var l := Label3D.new(); l.text = t; l.font = UI.font(); l.font_size = 96; l.pixel_size = size/96.0; l.modulate = col; l.outline_size = 0; l.transform = x; l.visibility_range_end = vis; l.shaded = false; l.double_sided = false; add_child(l)
func _extras() -> void:
	var st := ML.std("trim2",Color.WHITE,0.9); var wh := Color(0.68,0.64,0.57); var gold := Color(0.80,0.66,0.38)
	# the great mosque of the capital with its 265 m minaret, beside the road as seen from the real motorway
	var p := at(M*0.085,205.0); p.y -= 1.0; var b := ML.MB.new(); b.bx(Vector3(0,-5,0),Vector3(150,15,190),Color(0.84,0.81,0.74)); b.bx(Vector3(0,20,-20),Vector3(118,38,118),wh); b.bx(Vector3(0,37,-20),Vector3(120,3,120),gold); b.bx(Vector3(0,42,-20),Vector3(78,8,78),wh); b.loft(Transform3D(Basis(),Vector3(0,46,-20)),[[0,24,24],[7,24.6,24.6],[14,22,22],[21,14,14],[26,4,4],[28,0.8,0.8],[35,0.1,0.1]],36,Color(0.88,0.86,0.80))
	for q in 24: b.bx(Vector3(-69+q*6.0,8,88),Vector3(2.0,16,2.0),wh)
	b.bx(Vector3(0,17,88),Vector3(150,3,6),wh); for q in 13: b.bx(Vector3(-54+q*9.0,17,39.6),Vector3(4.2,24,0.8),Color(0.52,0.50,0.44))
	var T0 := Vector3(-66,0,64); Landmarks.great_minaret(b,Transform3D(Basis(),T0)); var mi := _mi(b.commit(ArrayMesh.new(),st),true); mi.position = p; mi.rotation.y = yaw_at(M*0.085)-PI*0.5
	var fl := flare([[T0+Vector3(0,252,0),16.0,Color(0.55,0.85,1.0)]]); fl.custom_aabb = AABB(Vector3(40,220,40),Vector3(60,60,60)); var fi := _mi(fl,false); fi.position = p; fi.rotation.y = mi.rotation.y
	# road bridges over the motorway
	for u in [0.055,0.155,0.29,0.655,0.735]:
		var k: float = u*M; b = ML.MB.new(); var c := Color(0.62,0.59,0.54); b.bx(Vector3(0,7.2,0),Vector3(96,1.3,11),c,true); for s in [-1,1]: b.bx(Vector3(0,8.4,s*5.3),Vector3(96,1.0,0.3),c*1.12); b.bx(Vector3(s*30,3.5,0),Vector3(20,7.4,12),c*0.9); b.bx(Vector3(s*19.0,3.3,0),Vector3(1.0,6.7,8.5),c*0.95)
		for q in 24: for s in [-1,1]: b.bx(Vector3(-46+q*4,9.3,s*5.3),Vector3(0.08,1.0,0.08),Color(0.16,0.38,0.56))
		for s in [-1,1]: b.bx(Vector3(0,9.8,s*5.3),Vector3(96,0.08,0.08),Color(0.16,0.38,0.56))
		mi = _mi(b.commit(ArrayMesh.new(),st),true,1200.0); mi.position = at(k,0); mi.rotation.y = yaw_at(k)
	# blue signs over the road before every landscape, yellow road-safety boards, exits
	for q in 5:
		var k: float = (Z[q][2] if q > 0 else 0.985)*M-8; gantry(k,"%s\n%s"%[Z[q][1][0],Z[q][1][1].to_upper()],"%s   %d km"%[Z[(q+1)%5][1][1].to_upper(),roundi(fposmod(Z[(q+1)%5][2]-k/M,1.0)*total/1000.0)])
	var SAFE := [["خفّف السرعة\nعائلتك تنتظرك","LEVEZ LE PIED, ON VOUS ATTEND"],["حزام الأمان\nحياة","LA CEINTURE, C'EST LA VIE"],["لا للهاتف\nأثناء القيادة","PAS DE TÉLÉPHONE AU VOLANT"]]
	for q in 12:
		var k := M*(q+0.42)/12.0; var u := k/M; var pp := at(k,HW+3.0); if zone_at(u) == 2 and q%2: continue
		var y := yaw_at(k); b = ML.MB.new(); b.bx(Vector3(0,3.6,0),Vector3(0.30,7.4,0.30),Color(0.40,0.41,0.43)); b.bx(Vector3(0,8.6,0),Vector3(7.6,3.7,0.30),Color(0.95,0.72,0.06),true); b.bx(Vector3(0,8.6,-0.04),Vector3(7.9,4.0,0.22),Color(0.30,0.30,0.31),true); mi = _mi(b.commit(ArrayMesh.new(),st),true,900.0); mi.position = pp; mi.rotation.y = y-0.12; var X := Transform3D(Basis(Vector3.UP,y-0.12),pp); _txt(SAFE[q%3][0],X*Transform3D(Basis(),Vector3(0,9.15,0.17)),0.92,Color(0.07,0.06,0.05),420.0); _txt(SAFE[q%3][1],X*Transform3D(Basis(),Vector3(0,7.35,0.17)),0.42,Color(0.07,0.06,0.05),260.0)
	# service areas: stop on the hard shoulder beside the pumps
	for u in [0.125,0.375,0.685,0.93]:
		var k: float = u*M; b = ML.MB.new(); var N := Color(0.03,0.16,0.42); var Yl := Color(0.98,0.74,0.05); b.bx(Vector3(0,5.0,0),Vector3(11,0.9,22),Yl,true); b.bx(Vector3(0,5.6,0),Vector3(11.3,0.35,22.3),N,true); for s in [-1,1]: b.bx(Vector3(0,2.3,s*7.5),Vector3(0.6,4.7,0.6),Color(0.85,0.85,0.85)); b.bx(Vector3(0,0.9,s*7.5+1.8),Vector3(0.7,1.8,1.1),N); b.bx(Vector3(-0.37,1.2,s*7.5+1.8),Vector3(0.03,0.5,0.8),Color(0.8,0.9,0.95))
		mi = _mi(b.commit(ArrayMesh.new(),st),true,700.0); mi.position = at(k,HW+8.5); mi.rotation.y = yaw_at(k); _txt("محطة وقود  STATION",Transform3D(Basis(Vector3.UP,yaw_at(k)-PI*0.5),mi.position)*Transform3D(Basis(),Vector3(0,5.0,5.53)),0.75,N,300.0); pmp.append(at(k,14.5))
	# rocks: cliffs of the coast, stones of the desert
	var ro := []; for q in 260: var u := rng.randf_range(0.44,0.585) if q < 150 else rng.randf_range(0.80,0.98); var sd := -1.0 if q < 150 or rng.randf() < 0.5 else 1.0; var a := rng.randf_range(4,30) if q < 150 else rng.randf_range(5,120); var s := rng.randf_range(0.5,2.4) if q < 150 else rng.randf_range(0.3,1.6); ro.append(Transform3D(Basis.from_euler(Vector3(rng.randf(),rng.randf()*6,rng.randf())).scaled(Vector3(s*1.3,s,s)),at(u*M,sd*(HW+a))))
	var rb := ML.MB.new(); var rr := []; for q in 6: var e := PI*q/5-PI/2; rr.append([sin(e),maxf(cos(e),0.01)*rng.randf_range(0.8,1.2),maxf(cos(e),0.01)*rng.randf_range(0.8,1.2)])
	rb.loft(Transform3D(),rr,7,Color(0.47,0.40,0.33)); _multi(rb.commit(ArrayMesh.new(),ML.std("stone",Color.WHITE,0.9)),ro,[],520.0,false)
func gantry(k: float, t1: String, t2: String) -> void:
	var b := ML.MB.new(); var c := Color(0.52,0.54,0.56); for s in [0.0,17.4]: b.bx(Vector3(s,3.7,0),Vector3(0.32,7.6,0.32),c)
	b.bx(Vector3(8.7,7.3,0),Vector3(17.6,0.5,0.5),c,true); b.bx(Vector3(5.0,7.7,0.35),Vector3(6.6,3.0,0.14),Color(0.02,0.16,0.50),true); b.bx(Vector3(12.4,7.7,0.35),Vector3(6.6,3.0,0.14),Color(0.02,0.16,0.50),true); var m := _mi(b.commit(ArrayMesh.new(),ML.std("trim2",Color.WHITE,0.9)),true,900.0); m.position = at(k,0); m.rotation.y = yaw_at(k); var X := Transform3D(Basis(Vector3.UP,yaw_at(k)),m.position); _txt(t1,X*Transform3D(Basis(),Vector3(5.0,7.7,0.44)),0.95,Color.WHITE,420.0); _txt(t2,X*Transform3D(Basis(),Vector3(12.4,7.7,0.44)),0.72,Color.WHITE,420.0)
func _map() -> void:
	var R := 600; var im := Image.create(R,R,false,Image.FORMAT_RGB8); var K := [Color(0.50,0.52,0.40),Color(0.27,0.42,0.22),Color(0.24,0.40,0.24),Color(0.58,0.52,0.40),Color(0.80,0.55,0.34)]; var sea := Color(0.10,0.36,0.60); var cc := []
	for e in 121:
		var c := Color(0,0,0); for q in 5: c += K[q]*wz(q,minf(e/120.0,0.9999))
		cc.append(c)
	for y in range(0,R,4): for x in range(0,R,4):
		var wx := (x+2.0)/R*SP*2-SP; var wy := (y+2.0)/R*SP*2-SP; var a := fposmod(-atan2(wy,wx)/TAU,1.0); var r := Vector2(wx,wy).length(); var c: Color = cc[int(a*120)]; var i := int(a*M)%M; if r > S[i].length()+45 and wz(2,a)+wz(3,a) > 0.5: c = sea
		if r < S[i].length()-50 and r > S[i].length()-720 and wz(0,a) > 0.5: c = sea
		c.a = 1; im.fill_rect(Rect2i(x,y,4,4),c)
	for k in M: var p := m2p(S[k].x,S[k].y)*R; im.fill_rect(Rect2i(int(p.x)-3,int(p.y)-3,7,7),Color(1,0.80,0.35))
	map_tex = ImageTexture.create_from_image(im); var ro := []; for k in range(0,M+1,8): ro.append(Vector3(S[k%M].x,0,S[k%M].y))
	roads = [ro]
