class_name World extends Node3D
const N := 225; const CELL := 8.0; const EXT := 896.0
var H := PackedFloat32Array(); var RM := PackedByteArray()
var xs := []; var zs := []; var rx := 0.0; var rz0 := 0.0; var rz1 := 0.0
var loop: PackedVector3Array = []   # closed race circuit samples
var roads := []                      # polylines for the map
var cells := {}                      # collision hash: Vector2i -> [Rect2 or Vector3(x,z,r)]
var graph := AStar2D.new(); var map_tex: ImageTexture; var spawn := Vector3.ZERO; var spawn_yaw := PI
var id := ""; var rng := RandomNumberGenerator.new(); var P: Dictionary; var env: Environment; var sun: DirectionalLight3D
var bridge := Rect2(); var parked := []; var walk_spots := []; var hill := Vector3(0,55,480)
signal progress(f: float)
# ---------------------------------------------------------------- road network shared by every world (traffic, people, GPS)
var shops: Shops; var depots: Depots; var pmp := []
func pumps() -> Array: return pmp
var geo := false; var scale_km := 1.0; var nodes := PackedFloat32Array(); var eab := PackedInt32Array(); var eat := PackedByteArray(); var enm := PackedInt32Array(); var eof := PackedInt32Array(); var ept := PackedFloat32Array(); var sig := PackedByteArray(); var names := [""]
var adj := []; var deg := PackedInt32Array(); var jr := PackedFloat32Array(); var elen := PackedFloat32Array(); var eby := {}
func ecount() -> int: return enm.size()
func ecls(e: int) -> int: return eat[4*e]&15
func eone(e: int) -> int: return eat[4*e]>>4
func ew(e: int) -> float: return eat[4*e+1]*(0.2 if eat[4*e+3]&1 else 0.1)
func eside(e: int) -> float: return eat[4*e+2]*0.1
func edual(e: int) -> bool: return eat[4*e+3]&1 == 1
func edge_pts(e: int) -> PackedVector2Array:
	var o := PackedVector2Array(); for i in range(eof[e],eof[e+1]): o.append(Vector2(ept[2*i],ept[2*i+1]))
	return o
func net_ready() -> void:
	var n := nodes.size()/2; adj.resize(n); deg.resize(n); deg.fill(0); jr.resize(n); jr.fill(2.0); elen.resize(ecount()); var best := PackedFloat32Array(); best.resize(n); best.fill(9.0); for k in n: adj[k] = PackedInt32Array()
	for e in ecount():
		var a := eab[2*e]; var b := eab[2*e+1]; adj[a].append(e); adj[b].append(e); var w := ew(e)*0.5; var c := float(ecls(e)); if c == 9: c = 0.0
		for q in [a,b]: deg[q] += 1; jr[q] = maxf(jr[q],w); best[q] = minf(best[q],c)
		var L := 0.0; for i in range(eof[e],eof[e+1]-1): L += Vector2(ept[2*i],ept[2*i+1]).distance_to(Vector2(ept[2*i+2],ept[2*i+3]))
		elen[e] = L; eby[a*1000003+b] = e; if not eone(e): eby[b*1000003+a] = e
	if geo:
		graph.reserve_space(n+8); for k in n: graph.add_point(k,Vector2(nodes[2*k],nodes[2*k+1]),1.0+best[k]*0.13 if best[k] < 6 else best[k]*0.45)
		for e in ecount(): if ecls(e) != 8: graph.connect_points(eab[2*e],eab[2*e+1],eone(e) == 0) # no cars through pedestrian streets
func lane(e: int, dir: int, off: float) -> PackedVector2Array: # the line a car or walker follows, right of the centre, shortened at junctions
	var p := edge_pts(e); var a := eab[2*e]; var b := eab[2*e+1]
	if dir < 0: p.reverse(); var t := a; a = b; b = t
	var L := elen[e]; var c0 := minf(jr[a]+1.5,L*0.35) if deg[a] > 1 else 0.0; var c1 := minf(jr[b]+1.5,L*0.35) if deg[b] > 1 else 0.0; var o := PackedVector2Array(); var s := 0.0; var n := p.size()
	for i in n:
		var d := (p[mini(i+1,n-1)]-p[maxi(i-1,0)]).normalized(); var r := Vector2(-d.y,d.x)*off
		if i > 0:
			var q := p[i-1].distance_to(p[i]); var dd := (p[i]-p[i-1])/maxf(q,0.001); var r2 := Vector2(-dd.y,dd.x)*off
			if s < c0 and s+q >= c0: o.append(p[i-1]+dd*(c0-s)+r2)
			if s < L-c1 and s+q >= L-c1: o.append(p[i-1]+dd*(L-c1-s)+r2)
			s += q
		if s >= c0+0.5 and s <= L-c1-0.5 or (i == 0 and c0 == 0) : o.append(p[i]+r)
	if o.size() < 2: var d := (p[-1]-p[0]).normalized(); var r := Vector2(-d.y,d.x)*off; o = PackedVector2Array([p[0].lerp(p[-1],0.3)+r,p[0].lerp(p[-1],0.7)+r])
	return o
func edges_near(p: Vector3, rad: float) -> PackedInt32Array:
	var o := PackedInt32Array(); for e in ecount(): var i := eof[e]; var c := Geometry2D.get_closest_point_to_segment(Vector2(p.x,p.z),Vector2(ept[2*i],ept[2*i+1]),Vector2(ept[2*i+2],ept[2*i+3])); if c.distance_to(Vector2(p.x,p.z)) < rad: o.append(e)
	return o
func near_edge(p: Vector3, _rad := 40.0) -> Dictionary:
	var q := Vector2(p.x,p.z); var best := {}; var bd := 1e9
	for e in ecount(): var i := eof[e]; var A := Vector2(ept[2*i],ept[2*i+1]); var B := Vector2(ept[2*i+2],ept[2*i+3]); var c := Geometry2D.get_closest_point_to_segment(q,A,B); var d := q.distance_to(c); if d < bd: bd = d; best = {"e":e,"d":d,"p":c,"dir":(B-A).normalized(),"hw":ew(e)*0.5}
	for r in roads:
		for k in range(1,r.size()): var A := Vector2(r[k-1].x,r[k-1].z); var B := Vector2(r[k].x,r[k].z); var c := Geometry2D.get_closest_point_to_segment(q,A,B); var d := q.distance_to(c); if d < bd: bd = d; best = {"e":-1,"d":d,"p":c,"dir":(B-A).normalized(),"hw":5.5}
	return best
func _net_grid() -> void:
	var nx := xs.size(); eof = PackedInt32Array([0]); var ad := func(a: int, b: int, w: float, cl: int):
		eab.append_array([a,b]); eat.append_array([cl,int(w*10),25,0]); enm.append(0); for q in [a,b]: ept.append(nodes[2*q]); ept.append(nodes[2*q+1])
		eof.append(ept.size()/2)
	for z in zs: for x in xs: nodes.append(x); nodes.append(z)
	for j in zs.size(): for i in nx-1: ad.call(j*nx+i,j*nx+i+1,13.0,3)
	for j in zs.size()-1: for i in nx: ad.call(j*nx+i,(j+1)*nx+i,half_w(xs[i])*2,1 if xs[i] == 0 else 3)
	sig.resize(nodes.size()/2); net_ready()
func street(p: Vector3) -> String:
	if not geo: return ""
	var e := near_edge(p,3.0); if e.is_empty() or e.d > 25: return ""
	var s: String = names[enm[e.e]]; if s == "" or s == "|": return ""
	var a := s.split("|"); return a[0] if (int(G.s.lang) == 0 or a[1] == "") and a[0] != "" else a[1]
func inside(p: Vector3) -> Vector3: return Vector3(clampf(p.x,-884,884),p.y,clampf(p.z,-884,884))
func tick(_p: Vector3, _n := 1) -> void: pass
func map_span() -> float: return 1800.0
var _ds := []
func dests() -> Array:
	if _ds.is_empty():
		var g: Array = G.REG.filter(func(r): return r.id == id); var c: Array = g[0].n; _ds.append([["وسط %s"%c[0],"Centre de %s"%c[1],"%s centre"%c[2]],Vector3(0,0,0)]); _ds.append([["الساحة الكبرى","Grande place","Main square"],Vector3(xs[1],0,zs[1])]); _ds.append([["المدخل الشرقي","Entrée est","East entrance"],loop[8]]); _ds.append([["الطريق الجبلي","Route de montagne","Mountain road"],loop[loop.size()/2]]); _ds.append([["المدخل الغربي","Entrée ouest","West entrance"],loop[loop.size()-9]]); _ds.append([["الحي الجنوبي","Quartier sud","South quarter"],Vector3(xs[-1],0,zs[-1])])
	return _ds
func gates() -> Array: var p: Vector3 = loop[loop.size()/2]; return [[p,7,["الطريق السريع نحو الولايات","Autoroute vers les wilayas","Highway to the wilayas"]]]
func race_path() -> PackedVector3Array:
	var X: float = xs[-1]; var r := PackedVector3Array(); var x := -44.0; while x < X: r.append(Vector3(x,0,-250)); x += 6
	r.append_array(loop); x = -X+6; while x < -50: r.append(Vector3(x,0,-250)); x += 6
	return r
const CFG := {
 "algiers":{"sea":true,"amp":34,"hill":58,"g":1.0,"tint":[Color(1,1,1),Color(0.98,0.96,0.92),Color(1,0.95,0.86)],"sky":"day","houses":330,"htint":Color(1,1,1),"mt":Color(0.36,0.50,0.62)},
 "oran":{"sea":true,"amp":26,"hill":135,"g":0.75,"tint":[Color(1,0.93,0.80),Color(1,0.98,0.93),Color(0.96,0.84,0.70)],"sky":"day","houses":110,"htint":Color(1,0.96,0.9),"mt":Color(0.45,0.50,0.55)},
 "constantine":{"sea":false,"gorge":true,"amp":44,"hill":70,"g":0.8,"tint":[Color(0.97,0.88,0.74),Color(1,0.94,0.84),Color(0.90,0.80,0.68)],"sky":"day","houses":170,"htint":Color(1,0.9,0.78),"mt":Color(0.40,0.50,0.56)},
 "annaba":{"sea":true,"beach":true,"amp":46,"hill":52,"g":1.1,"tint":[Color(1,1,1),Color(1,0.95,0.88),Color(0.92,0.96,1)],"sky":"day","houses":120,"htint":Color(1,1,0.97),"mt":Color(0.26,0.46,0.46)},
 "tlemcen":{"sea":false,"amp":52,"hill":30,"g":1.15,"tint":[Color(1,0.94,0.82),Color(0.98,0.90,0.76),Color(1,1,0.96)],"sky":"gold","houses":110,"htint":Color(1,0.94,0.84),"mt":Color(0.34,0.46,0.46)},
 "ghardaia":{"sea":false,"small":true,"amp":26,"hill":62,"g":0.0,"tint":[Color(1,0.84,0.62),Color(0.98,0.92,0.80),Color(0.86,0.80,0.70)],"sky":"gold","houses":560,"htint":Color(1,0.86,0.66),"mt":Color(0.66,0.52,0.42)},
 "sahara":{"sea":false,"small":true,"dunes":true,"amp":30,"hill":92,"g":0.0,"tint":[Color(0.93,0.66,0.44),Color(0.98,0.80,0.58),Color(0.86,0.58,0.40)],"sky":"gold","houses":0,"htint":Color(1,0.75,0.5),"mt":Color(0.62,0.44,0.36)}}
func h_at(x: int, z: int) -> float: return H[clampi(z,0,N-1)*N+clampi(x,0,N-1)]
func terr(x: float, z: float) -> float:
	var fx := clampf((x+EXT)/CELL,0,N-1.001); var fz := clampf((z+EXT)/CELL,0,N-1.001); var a := int(fx); var b := int(fz); fx -= a; fz -= b
	var k := b*N+a; var h00 := H[k]; var h10 := H[k+1]; var h01 := H[k+N]; var h11 := H[k+N+1]
	return h00+(h10-h00)*fx+(h01-h00)*fz if fx+fz <= 1.0 else h11+(h01-h11)*(1-fx)+(h10-h11)*(1-fz)
func in_city(x: float, z: float) -> bool: return absf(x) <= rx and z >= rz0 and z <= rz1
func on_road(x: float, z: float) -> bool:
	if in_city(x,z): return city_road(x,z)
	if bridge.has_point(Vector2(x,z)): return true
	return RM[clampi(roundi((z+EXT)/CELL),0,N-1)*N+clampi(roundi((x+EXT)/CELL),0,N-1)] > 0
func half_w(x: float) -> float: return 11.0 if x == 0.0 else 6.5
func city_road(x: float, z: float) -> bool:
	for a in xs: if absf(x-a) <= half_w(a): return not (a == 0.0 and absf(x) < 1.1 and _mid(z))
	for a in zs: if absf(z-a) <= 6.5: return true
	return false
func _mid(z: float) -> bool:
	for a in zs: if absf(z-a) < 12: return false
	return true
func ground(x: float, z: float, y := 999.0) -> float:
	if bridge.has_point(Vector2(x,z)) and y > -4.0: return 0.06
	if in_city(x,z): return 0.02 if city_road(x,z) else 0.17
	var h := terr(x,z); return h+0.15 if on_road(x,z) else h
func add_rect(r: Rect2) -> void:
	for a in range(floori(r.position.x/24),floori(r.end.x/24)+1):
		for b in range(floori(r.position.y/24),floori(r.end.y/24)+1):
			var k := Vector2i(a,b); if not cells.has(k): cells[k] = []
			cells[k].append(r)
func add_circ(x: float, z: float, r: float) -> void:
	for a in range(floori((x-r)/24),floori((x+r)/24)+1):
		for b in range(floori((z-r)/24),floori((z+r)/24)+1):
			var k := Vector2i(a,b); if not cells.has(k): cells[k] = []
			cells[k].append(Vector3(x,z,r))
# push a circle out of obstacles; returns the push vector (xz)
func eground(_e: int, x: float, z: float) -> float: return ground(x,z)
func resolve(x: float, z: float, r: float, _y := -9999.0) -> Vector2:
	var p := Vector2(x,z); var o := p; var seen := []
	for a in range(floori((x-r)/24),floori((x+r)/24)+1):
		for b in range(floori((z-r)/24),floori((z+r)/24)+1):
			for c in cells.get(Vector2i(a,b),[]):
				if c is Rect2:
					var q := Vector2(clampf(p.x,c.position.x,c.end.x),clampf(p.y,c.position.y,c.end.y)); var d := p-q; var l := d.length()
					if l < 1e-4:
						var e := [p.x-c.position.x,c.end.x-p.x,p.y-c.position.y,c.end.y-p.y]; var m: float = e.min(); var w := e.find(m); p += [Vector2(-m-r,0),Vector2(m+r,0),Vector2(0,-m-r),Vector2(0,m+r)][w]
					elif l < r: p += d/l*(r-l)
				else:
					var d := p-Vector2(c.x,c.y); var l := d.length(); if l < r+c.z: p += (d/l if l > 1e-4 else Vector2.RIGHT)*(r+c.z-l)
	if bridge.has_point(o): p.x = clampf(p.x,bridge.position.x+r+0.4,bridge.end.x-r-0.4)
	return p-o

func build(rid: String) -> void:
	id = rid; P = CFG[rid]; rng.seed = hash(rid)
	if P.get("small",false): xs = [-120.0,0.0,120.0]; zs = [-250.0,-150.0,-50.0,50.0]
	else: xs = [-360.0,-240.0,-120.0,0.0,120.0,240.0,360.0]; zs = [-250.0,-150.0,-50.0,50.0,150.0,250.0]
	rx = xs[-1]+7.5; rz0 = zs[0]-7.5; rz1 = zs[-1]+7.5; hill = Vector3(0,P.hill,480)
	if P.get("gorge",false): bridge = Rect2(-7,-440,14,190.0-8)
	_env(); progress.emit(0.05); await get_tree().process_frame
	_loop_path(); _heights(); progress.emit(0.2); await get_tree().process_frame
	_terrain_mesh(); progress.emit(0.35); await get_tree().process_frame
	_roads(); progress.emit(0.45); await get_tree().process_frame
	await _city(); progress.emit(0.8); await get_tree().process_frame
	_landmark(); _nature(); progress.emit(0.92); await get_tree().process_frame
	_map(); _graph(); _net_grid()
	spawn = Vector3(-3.6,0.1,zs[0]+48); spawn_yaw = PI; shops = Shops.new(); add_child(shops); shops.build(self); progress.emit(1.0)
var skm: ShaderMaterial; var air := {"gold":0.0,"dust":0.0,"clear":0.0} # what the sky and the light look like here; the motorway changes it on the way
func _env() -> void:
	var we := WorldEnvironment.new(); env = Environment.new(); var gold: bool = P.sky == "gold"; air = {"gold":1.0 if gold else 0.0,"dust":0.45 if id == "sahara" else 0.0,"clear":0.0 if id == "mway" else 0.35 if gold else 1.0}; env.background_mode = Environment.BG_SKY; var sk := Sky.new(); skm = ShaderMaterial.new(); skm.shader = load("res://shaders/sky2.gdshader"); skm.set_shader_parameter("clouds",load("res://tex/clouds.png")); skm.set_shader_parameter("wisps",load("res://tex/wisps.png")); for k in air: skm.set_shader_parameter(k,air[k])
	sk.sky_material = skm; sk.radiance_size = Sky.RADIANCE_SIZE_32; sk.process_mode = Sky.PROCESS_MODE_INCREMENTAL; env.sky = sk; env.sky_rotation = Vector3(0,PI*0.95,0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = AMB[int(gold)]; env.ambient_light_energy = 0.46; env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.fog_enabled = true; env.fog_light_color = FOGC[int(gold)]; env.fog_density = 0.00042; env.fog_sky_affect = 0.0
	env.adjustment_enabled = true; env.adjustment_saturation = 1.10; env.adjustment_contrast = 1.03
	if int(G.s.q) >= 2: env.glow_enabled = true; env.glow_intensity = 0.55; env.glow_bloom = 0.0; env.glow_hdr_threshold = 0.92; env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	we.environment = env; add_child(we); sun = DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-46 if not gold else -27,152 if not gold else 142,0); sun.light_color = SUNC[int(gold)]; sun.light_energy = 1.0
	sun.shadow_enabled = int(G.s.q) > 0; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; sun.directional_shadow_max_distance = 110.0 if int(G.s.q) < 3 else 190.0; sun.shadow_bias = 0.06; sun.shadow_normal_bias = 1.4; add_child(sun)
const AMB := [Color(0.80,0.84,0.93),Color(0.80,0.74,0.76)]; const FOGC := [Color(0.72,0.84,0.93),Color(0.94,0.84,0.64)]; const SUNC := [Color(1,0.945,0.84),Color(1,0.83,0.58)]
func _loop_path() -> void:
	var X: float = xs[-1]; var pts := [Vector2(X,-250),Vector2(maxf(X+60,480),-250),Vector2(610,-190),Vector2(680,-60),Vector2(690,90),Vector2(640,290),Vector2(500,470),Vector2(290,600),Vector2(0,650)]
	var full := pts.duplicate(); for k in range(pts.size()-2,-1,-1): full.append(Vector2(-pts[k].x,pts[k].y))
	var o := PackedVector3Array()
	for k in full.size()-1:
		var p0: Vector2 = full[maxi(k-1,0)]; var p1: Vector2 = full[k]; var p2: Vector2 = full[k+1]; var p3: Vector2 = full[mini(k+2,full.size()-1)]; var n := int(ceil(p1.distance_to(p2)/6.0))
		for q in n: var p := p1.cubic_interpolate(p2,p0,p3,float(q)/n); o.append(Vector3(p.x,0,p.y))
	o.append(Vector3(-X,0,-250)); loop = o
func _heights() -> void:
	var nz := FastNoiseLite.new(); nz.seed = hash(id)%10000; nz.frequency = 0.0032; nz.fractal_octaves = 4; H.resize(N*N); RM.resize(N*N); RM.fill(0); var amp: float = P.amp; var sea: bool = P.sea; var dunes: bool = P.get("dunes",false); var gorge: bool = P.get("gorge",false); var beach: bool = P.get("beach",false)
	for b in N:
		var z := b*CELL-EXT
		for a in N:
			var x := a*CELL-EXT; var dx := maxf(absf(x)-rx,0); var dz := maxf(maxf(rz0-z,z-rz1),0); var d := sqrt(dx*dx+dz*dz); var m := smoothstep(6,190,d); var v := nz.get_noise_2d(x,z)
			var h := maxf(0.0,(v+0.32))*amp*2.0*m
			if dunes: var u := x*0.021+z*0.012+v*5.0; var saw := fposmod(u,TAU)/TAU; h = (h*0.5+(saw/0.72 if saw < 0.72 else (1-saw)/0.28)*11.0*(0.5+v))*m if m > 0 else 0.0
			h += pow(smoothstep(640,896,maxf(absf(x),z)),1.5)*amp*2.2*(0.6+v)
			var dh := Vector2(x-hill.x,(z-hill.z)*1.25).length(); var hh := hill.y*(1.0-smoothstep(38.0,185.0,dh)); h = maxf(h,lerpf(h,hh+v*6*smoothstep(40,90,dh),1-smoothstep(60,215,dh))) if dh < 215 else h
			if sea: h = lerpf(h,(-(-z-286)*0.05 if beach else -9.0),smoothstep(-282,-296 if not beach else -300,z)) if z < -282 else h*smoothstep(-282,-150,z)
			if beach and z < -286: h = maxf(-9,0.4-(-z-286)*0.055)
			if gorge:
				if z < -262: h *= smoothstep(-430,-560,z)
				var gz := -345.0+sin(x*0.011)*16.0; h = lerpf(h,-92.0,1-smoothstep(26,47,absf(z-gz)))
			H[b*N+a] = h
	# road profile
	var n := loop.size(); var ys := PackedFloat32Array(); for p in loop: ys.append(maxf(terr(p.x,p.z),0.0))
	for it in 60:
		var c := ys.duplicate(); for k in range(1,n-1): ys[k] = (c[k-1]+c[k]*2+c[k+1])*0.25
		ys[0] = 0; ys[n-1] = 0
	for k in n: var e := minf(minf(k,n-1-k)/16.0,1.0); loop[k].y = ys[k]*e
	roads = [loop]
	if xs.size() > 3:
		for s in [-1.0,1.0]:
			var best := 0; for k in n: if absf(loop[k].z-50) < 4 and signf(loop[k].x) == s: best = k
			var pl := PackedVector3Array(); var x0: float = s*xs[-1]; var c := int(absf(loop[best].x-x0)/6)
			for k in c+1: var f := float(k)/c; pl.append(Vector3(lerpf(x0,loop[best].x,f),lerpf(0,loop[best].y,smoothstep(0,1,f)),lerpf(50,loop[best].z,f)))
			roads.append(pl)
	if bridge.size.x > 0:
		var pl := PackedVector3Array(); for k in 25: var a := TAU*k/24+PI/2; pl.append(Vector3(cos(a)*38,0,-478+sin(a)*38))
		roads.append(pl)
	var D := PackedFloat32Array(); D.resize(N*N); D.fill(1e9); var Y := PackedFloat32Array(); Y.resize(N*N)
	for r in roads:
		for p in r:
			var ca := roundi((p.x+EXT)/CELL); var cb := roundi((p.z+EXT)/CELL)
			for b in range(maxi(cb-6,0),mini(cb+7,N)):
				for a in range(maxi(ca-6,0),mini(ca+7,N)):
					var d := Vector2(a*CELL-EXT-p.x,b*CELL-EXT-p.z).length(); if d < D[b*N+a]: D[b*N+a] = d; Y[b*N+a] = p.y
	for k in N*N:
		if D[k] < 46:
			var z := (k/N)*CELL-EXT
			if sea and z < -284 : continue
			H[k] = lerpf(Y[k],H[k],smoothstep(15,46,D[k])); if D[k] < 7.6: RM[k] = 1
	for b in N:
		for a in N: var x := a*CELL-EXT; var z := b*CELL-EXT; if absf(x) < rx-1 and z > rz0+1 and z < rz1-1: H[b*N+a] = -0.4
func _terrain_mesh() -> void:
	var sh := ShaderMaterial.new(); sh.shader = load("res://shaders/terrain.gdshader"); for k in ["grass","sand","rock"]: sh.set_shader_parameter(k,load("res://tex/%s.png"%k))
	if id == "sahara": sh.set_shader_parameter("tint",Color(1,0.90,0.80))
	var C := 56; var g: float = P.g
	for cb in 4:
		for ca in 4:
			var v := PackedVector3Array(); var n := PackedVector3Array(); var c := PackedColorArray(); var i := PackedInt32Array()
			for b in C+1:
				for a in C+1:
					var x := ca*C+a; var z := cb*C+b; var h := h_at(x,z); v.append(Vector3(x*CELL-EXT,h,z*CELL-EXT)); var nn := Vector3(h_at(x-1,z)-h_at(x+1,z),2*CELL,h_at(x,z-1)-h_at(x,z+1)).normalized(); n.append(nn)
					var rk := smoothstep(0.86,0.70,nn.y); if P.has("dunes"): rk = smoothstep(0.75,0.55,nn.y)
					if id == "sahara" and Vector2(v[-1].x,v[-1].z-480).length() < 200: rk = maxf(rk,smoothstep(8,22,h))
					var gr := clampf(g,0,1)*(1.0 if h > 1.2 or not P.sea else smoothstep(-0.5,1.2,h) if P.get("beach",false) else 1.0); if P.get("beach",false) and v[-1].z < -284: gr = 0.0
					if P.g > 0 and P.g < 1: gr *= 0.55+0.45*sin(x*0.21)*cos(z*0.17)
					c.append(Color(rk,gr,0))
			for b in C:
				for a in C: var k := b*(C+1)+a; i.append_array([k,k+1,k+C+1,k+1,k+C+2,k+C+1])
			var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[0] = v; arr[1] = n; arr[Mesh.ARRAY_COLOR] = c; arr[Mesh.ARRAY_INDEX] = i; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr); m.surface_set_material(0,sh); _mi(m,false)
	if P.sea:
		var pl := PlaneMesh.new(); pl.size = Vector2(7000,3400); var mi := _mi(pl,false); mi.position = Vector3(0,-1.3,-284-1700); var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/sea.gdshader"); mi.material_override = sm
	if P.get("gorge",false):
		var pl := PlaneMesh.new(); pl.size = Vector2(1800,60); var mi := _mi(pl,false); mi.position = Vector3(0,-90,-345); mi.material_override = ML.std("river",Color(0.10,0.32,0.30),0.1,0.2,"",false)
	# far mountains
	var b := ML.MB.new(); var nz := FastNoiseLite.new(); nz.seed = 5; nz.frequency = 0.012; var R := []; var col: Color = P.mt; var fogc := env.fog_light_color
	for q in 3:
		var row := PackedVector3Array()
		for k in 121:
			var a := -0.12*PI+1.24*PI*k/120.0 if P.sea else TAU*k/120.0; var rr := 1500.0+q*220; var hh: float = (0.0 if q == 0 else [0,0.55,1.0][q]*(120+230*absf(nz.get_noise_2d(k*7.0 if k < 120 or P.sea else 0.0,q*30.0))))*(sin(PI*k/120.0) if P.sea else 1.0); row.append(Vector3(cos(a)*rr,hh-30,sin(a)*rr))
		R.append(row)
	b.grid(R,1.0,Color.WHITE,[],[col.lerp(fogc,0.55),col.lerp(fogc,0.32),col.lerp(fogc,0.22)]); var m := b.commit(ArrayMesh.new(),null); var mm := StandardMaterial3D.new(); mm.vertex_color_use_as_albedo = true; mm.vertex_color_is_srgb = true; mm.roughness = 1; mm.cull_mode = BaseMaterial3D.CULL_DISABLED; mm.disable_fog = true; m.surface_set_material(0,mm); _mi(m,false)
func _mi(m: Mesh, shadow := true, vis := 0.0) -> MeshInstance3D:
	var n := MeshInstance3D.new(); n.mesh = m; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.visibility_range_end = vis; add_child(n); return n
func _multi(m: Mesh, xf: Array, cols := [], vis := 0.0, shadow := true) -> void:
	# split into spatial chunks so culling works
	var ch := {}
	for k in xf.size(): var o: Vector3 = xf[k].origin; var key := Vector2i(floori(o.x/240),floori(o.z/240)); if not ch.has(key): ch[key] = []
	for k in xf.size(): var o: Vector3 = xf[k].origin; ch[Vector2i(floori(o.x/240),floori(o.z/240))].append(k)
	for key in ch:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = cols.size() > 0; mm.mesh = m; mm.instance_count = ch[key].size(); var c := Vector3(key.x*240+120,0,key.y*240+120)
		for q in ch[key].size(): var k: int = ch[key][q]; var t: Transform3D = xf[k]; t.origin -= c; mm.set_instance_transform(q,t); if cols: mm.set_instance_color(q,cols[k])
		var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.position = c; n.visibility_range_end = vis; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n)
# ---------------------------------------------------------------- roads
class RB:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedVector2Array(); var u2 := PackedVector2Array(); var c := PackedColorArray(); var i := PackedInt32Array()
	func strip(rows: Array, hw: float, len0: float, step: float, col: Color) -> void:
		var C: int = rows[0].size(); var k0 := v.size()
		for r in rows.size():
			for q in C: v.append(rows[r][q]); n.append(Vector3.UP); u.append(Vector2(lerpf(-hw,hw,float(q)/(C-1)),len0+r*step)); u2.append(Vector2(hw,0)); c.append(col)
		for r in rows.size()-1:
			for q in C-1: var a := k0+r*C+q; i.append_array([a,a+C,a+1,a+1,a+C,a+C+1])
	func commit(mat: Material) -> ArrayMesh:
		var a := []; a.resize(Mesh.ARRAY_MAX); a[0]=v; a[1]=n; a[Mesh.ARRAY_TEX_UV]=u; a[Mesh.ARRAY_TEX_UV2]=u2; a[Mesh.ARRAY_COLOR]=c; a[Mesh.ARRAY_INDEX]=i; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a); m.surface_set_material(0,mat); return m
func _flat(b: RB, x0: float, z0: float, x1: float, z1: float, hw: float, col: Color, along_x: bool, y := 0.02) -> void:
	# road runs along x or z; left edge first so the winding faces up
	if along_x: b.strip([PackedVector3Array([Vector3(x0,y,z0),Vector3(x0,y,z1)]),PackedVector3Array([Vector3(x1,y,z0),Vector3(x1,y,z1)])],hw,0,x1-x0,col)
	else: b.strip([PackedVector3Array([Vector3(x1,y,z0),Vector3(x0,y,z0)]),PackedVector3Array([Vector3(x1,y,z1),Vector3(x0,y,z1)])],hw,0,z1-z0,col)
func _roads() -> void:
	var mat := ShaderMaterial.new(); mat.shader = load("res://shaders/road.gdshader"); mat.set_shader_parameter("tex",load("res://tex/asphalt.png")); mat.set_shader_parameter("wear",load("res://tex/wear.png")); var b := RB.new()
	for r in roads:
		var rows := []; var n: int = r.size(); var closed: bool = r[0].distance_to(r[n-1]) < 1.0
		for k in n:
			var d: Vector3 = (r[(k+1)%(n-1)] if closed and k == n-1 else r[mini(k+1,n-1)])-(r[n-2] if closed and k == 0 else r[maxi(k-1,0)]); d.y = 0; d = d.normalized(); var s := Vector3(-d.z,0,d.x); var row := PackedVector3Array()
			for q in 7: var p: Vector3 = r[k]+s*lerpf(-6.5,6.5,q/6.0); row.append(Vector3(p.x,(terr(p.x,p.z) if not in_city(p.x,p.z) else 0.0)+0.15,p.z))
			rows.append(row)
			if k < n-1: # mid row keeps the ribbon on the terrain
				var e: Vector3 = r[k+1]-r[k]; e.y = 0; if e.length() > 1: var row2 := PackedVector3Array(); var s2 := Vector3(-e.z,0,e.x).normalized(); var c: Vector3 = (r[k]+r[k+1])*0.5
				var ee := Vector3(-e.z,0,e.x).normalized(); var rw := PackedVector3Array(); for q in 7: var p: Vector3 = (r[k]+r[k+1])*0.5+ee*lerpf(-6.5,6.5,q/6.0); rw.append(Vector3(p.x,(terr(p.x,p.z) if not in_city(p.x,p.z) else 0.0)+0.15,p.z))
				rows.append(rw)
		b.strip(rows,6.5,0,3.0,Color(0,0,0))
	var pl := PackedVector3Array(); for x in xs: # streets
		var hw := half_w(x); var g := Color(0,1,0) if x == 0 else Color(0,0,0)
		for k in zs.size()-1: _flat(b,x-hw,zs[k]+10.5,x+hw,zs[k+1]-10.5,hw,g,false); _flat(b,x-hw,zs[k]+7.0,x+hw,zs[k]+10.0,hw,Color(1,0,0),false); _flat(b,x-hw,zs[k+1]-10.0,x+hw,zs[k+1]-7.0,hw,Color(1,0,0),false)
	for z in zs:
		for k in xs.size()-1:
			var a: float = xs[k]+half_w(xs[k])+0.5; var c: float = xs[k+1]-half_w(xs[k+1])-0.5; _flat(b,a+3.5,z-6.5,c-3.5,z+6.5,6.5,Color(0,0,0),true); _flat(b,a,z-6.5,a+3,z+6.5,6.5,Color(1,0,0),true); _flat(b,c-3,z-6.5,c,z+6.5,6.5,Color(1,0,0),true)
	if bridge.size.x > 0: _flat(b,-6.5,bridge.position.y,6.5,rz0,6.5,Color(0,0,0),false,0.06)
	_mi(b.commit(mat),false)
	var q := ML.MB.new(); q.quad(Vector3(-rx,0,rz1),Vector3(rx,0,rz1),Vector3(rx,0,rz0),Vector3(-rx,0,rz0),Color.WHITE,Vector2(0,0),Vector2(rx/3,(rz1-rz0)/6)); _mi(q.commit(ArrayMesh.new(),ML.std("cityasph",Color(1,1,1),0.85,0,"asphalt.png",false)),false)
	# guard rail along the outer (sea/valley) side of the circuit
	var gr := ML.MB.new(); var rail := PackedVector3Array()
	for k in range(2,loop.size()-2,1):
		var d := (loop[k+1]-loop[k-1]); d.y = 0; d = d.normalized(); var s := Vector3(-d.z,0,d.x); var p := loop[k]-s*7.6; if p.distance_to(Vector3(0,0,0)) < loop[k].distance_to(Vector3(0,0,0)): p = loop[k]+s*7.6
		p.y = terr(p.x,p.z); rail.append(p)
	for k in rail.size()-1:
		var a := rail[k]; var c := rail[k+1]; var up := Vector3.UP; var skip := false
		for r in roads: if r != loop and (r[r.size()-1].distance_to(a) < 14): skip = true
		if a.distance_to(c) > 14 or skip: continue
		for f in [1,-1]: var e0: Vector3 = a if f > 0 else c; var e1: Vector3 = c if f > 0 else a; gr.quad(e0+up*0.45,e1+up*0.45,e1+up*0.82,e0+up*0.82,Color(0.78,0.80,0.82))
		gr.bx(a+up*0.3,Vector3(0.12,0.9,0.12),Color(0.45,0.46,0.48)); if k%2 == 0: add_circ(a.x,a.z,0.35); add_circ((a.x+c.x)/2,(a.z+c.z)/2,0.35)
	_mi(gr.commit(ArrayMesh.new(),ML.std("rail",Color.WHITE,0.4,0.5)),false)
# ---------------------------------------------------------------- city
var trees := []; var palms := []; var lamps := []
func _city() -> void:
	var pav := ML.std("paver",Color.WHITE,0.9,0,"paver.png"); var tot: int = (xs.size()-1)*(zs.size()-1); var done := 0; var small: bool = P.get("small",false); var pstyle := 0
	for i in xs.size()-1:
		for j in zs.size()-1:
			var x0: float = xs[i]+half_w(xs[i]); var x1: float = xs[i+1]-half_w(xs[i+1]); var z0: float = zs[j]+6.5; var z1: float = zs[j+1]-6.5; var s := ML.MB.new(); var kc := Color(0.82,0.80,0.76)
			s.quad(Vector3(x0,0.17,z1),Vector3(x1,0.17,z1),Vector3(x1,0.17,z0),Vector3(x0,0.17,z0),Color.WHITE,Vector2(0,0),Vector2((x1-x0)/4,(z1-z0)/4))
			for e in [[x0,z1,x1,z1],[x1,z1,x1,z0],[x1,z0,x0,z0],[x0,z0,x0,z1]]: s.quad(Vector3(e[0],0,e[1]),Vector3(e[2],0,e[3]),Vector3(e[2],0.17,e[3]),Vector3(e[0],0.17,e[1]),kc,Vector2.ZERO,Vector2(0.02,0.02))
			_mi(s.commit(ArrayMesh.new(),pav),false)
			var plaza := (i == xs.size()/2 and j == 1); var garden := (i+j*2)%7 == 5 and not small
			if plaza: _plaza((x0+x1)/2,(z0+z1)/2)
			elif garden: _garden(x0,z0,x1,z1)
			else: _block(x0+4,z0+4,x1-4,z1-4)
			for x in range(int(x0)+12,int(x1)-8,18):
				for z in [z0+1.2,z1-1.2]: 
						if ((x-int(x0)-12)/18)%2 == 0: (palms if small or ((x-int(x0)-12)/18)%4 == 0 else trees).append(Vector3(x,0.17,z))
						else: lamps.append([Vector3(x,0.17,z),0.0 if z > z0+5 else PI])
			for z in range(int(z0)+14,int(z1)-10,22):
				for x in [x0+1.2,x1-1.2]: (palms if absf(x) < 14 or small else trees).append(Vector3(x,0.17,z))
				if rng.randf() < 0.55: parked.append([Vector3(x0-1.35,0.02,z+8),PI if xs[i] != 0 else PI])
				if rng.randf() < 0.55: parked.append([Vector3(x1+1.35,0.02,z+8),0.0])
			for c in [[x0+2,z0+2],[x1-2,z0+2],[x1-2,z1-2],[x0+2,z1-2]]: walk_spots.append(Vector3(c[0],0.17,c[1]))
			done += 1; if done%3 == 0: progress.emit(0.45+0.33*done/tot); await get_tree().process_frame
	# boulevard median
	var md := ML.MB.new()
	for j in zs.size()-1:
		var z0: float = zs[j]+12; var z1: float = zs[j+1]-12; md.bx(Vector3(0,0.09,(z0+z1)/2),Vector3(2.2,0.18,z1-z0),Color(0.86,0.84,0.80)); md.bx(Vector3(0,0.13,(z0+z1)/2),Vector3(1.7,0.16,z1-z0-0.5),Color(0.24,0.40,0.14))
		for z in range(int(z0)+6,int(z1)-3,15): palms.append(Vector3(0,0.2,z))
	_mi(md.commit(ArrayMesh.new(),ML.std("trim2",Color.WHITE,0.9)),false)
	# promenade on the north side
	var pr := ML.MB.new(); var zN := -282.0; pr.quad(Vector3(-rx,0.1,rz0),Vector3(rx,0.1,rz0),Vector3(rx,0.1,zN),Vector3(-rx,0.1,zN),Color.WHITE,Vector2.ZERO,Vector2(rx/2,(rz0-zN)/4))
	if not small:
		_mi(pr.commit(ArrayMesh.new(),pav),false); var bl := ML.MB.new(); var X := -rx
		while X < rx:
			if not (bridge.size.x > 0 and absf(X+2) < 9): bl.bx(Vector3(X+2,0.95,zN),Vector3(4,0.14,0.34),Color(0.94,0.93,0.90)); bl.bx(Vector3(X+2,0.2,zN),Vector3(4,0.25,0.34),Color(0.90,0.89,0.86)); bl.bx(Vector3(X,0.55,zN),Vector3(0.36,1.1,0.40),Color(0.94,0.93,0.90)); for q in 6: bl.bx(Vector3(X+0.65+q*0.58,0.6,zN),Vector3(0.13,0.6,0.13),Color(0.94,0.93,0.90))
			X += 4.0
		_mi(bl.commit(ArrayMesh.new(),ML.std("trim2",Color.WHITE,0.9)),false)
		for x in range(-int(rx)+8,int(rx),16): if absf(x) > 12 : palms.append(Vector3(x,0.1,-277)); lamps.append([Vector3(x+8,0.1,-263),PI])
		if bridge.size.x > 0: add_rect(Rect2(-rx,zN-0.6,rx-8,1.0)); add_rect(Rect2(8,zN-0.6,rx-8,1.0))
		else: add_rect(Rect2(-rx,zN-0.6,rx*2,1.0))
func _block(x0: float, z0: float, x1: float, z1: float) -> void:
	var B := {"fa":ML.MB.new(),"fb":ML.MB.new(),"fc":ML.MB.new(),"shop":ML.MB.new(),"plain":ML.MB.new(),"det":ML.MB.new()}; var dep := 14.0; var small: bool = P.get("small",false)
	var row := func(a: float, b: float, horiz: bool, near: float, far: float):
		var p := a
		while p < b-6:
			var w := rng.randf_range(13,21); if b-(p+w) < 9: w = b-p
			var R := Rect2(p,near,w,far-near) if horiz else Rect2(near,p,far-near,w); _building(B,R,rng.randi_range(1,2) if small else rng.randi_range(3,7)); p += w
	row.call(x0,x1,true,z0,z0+dep); row.call(x0,x1,true,z1-dep,z1); row.call(z0+dep,z1-dep,false,x0,x0+dep); row.call(z0+dep,z1-dep,false,x1-dep,x1)
	var m := ArrayMesh.new(); B.fa.commit(m,ML.std("fa",Color.WHITE,0.88,0,"facade_a.png")); B.fb.commit(m,ML.std("fb",Color.WHITE,0.88,0,"facade_b.png")); B.fc.commit(m,ML.std("fc",Color.WHITE,0.88,0,"facade_c.png")); B.shop.commit(m,ML.std("shop",Color.WHITE,0.6,0,"shops.png")); B.plain.commit(m,ML.std("trim2",Color.WHITE,0.9)); _mi(m)
	var o := Vector3((x0+x1)/2,0,(z0+z1)/2); var dt: ML.MB = B.det
	for k in dt.v.size(): dt.v[k] -= o
	var dn := _mi(dt.commit(ArrayMesh.new(),ML.std("trim2",Color.WHITE,0.9)),false,[95.0,135.0,220.0,340.0][int(G.s.q)]); dn.position = o
	for q in 3: trees.append(Vector3(rng.randf_range(x0+20,x1-20),0.17,rng.randf_range(z0+18,z1-18)))
func _building(B: Dictionary, r: Rect2, fl: int) -> void:
	var tint: Color = P.tint[rng.randi()%3]; tint = tint*rng.randf_range(0.90,1.0); tint.a = 1; var st: String = ["fa","fb","fc"][rng.randi()%3]; var F: ML.MB = B[st]; var pl: ML.MB = B.plain; var dt: ML.MB = B.det; var y0 := 4.1; var y1 := y0+fl*3.2; var y00 := 0.1; add_rect(r)
	var a := Vector3(r.position.x,0,r.end.y); var b := Vector3(r.end.x,0,r.end.y); var c := Vector3(r.end.x,0,r.position.y); var d := Vector3(r.position.x,0,r.position.y); var up := Vector3.UP; var so := float(rng.randi()%4)*0.25; var white := Color(0.95,0.94,0.91)
	var aw: Color = [Color(0.72,0.12,0.12),Color(0.10,0.42,0.22),Color(0.12,0.28,0.60),Color(0.86,0.60,0.14)][rng.randi()%4]; var bc := Color(0.10,0.11,0.13)
	for e in [[a,b],[b,c],[c,d],[d,a]]:
		var L: float = e[0].distance_to(e[1]); var bays := maxi(2,roundi(L/3.2)); if bays%2: bays += 1
		B.shop.quad(e[0]+up*y00,e[1]+up*y00,e[1]+up*y0,e[0]+up*y0,Color.WHITE,Vector2(so,1),Vector2(so+maxf(1,roundf(L/5.0))*0.25,0)); F.quad(e[0]+up*y0,e[1]+up*y0,e[1]+up*y1,e[0]+up*y1,tint,Vector2(0,fl*0.5),Vector2(bays*0.5,0))
		var dir: Vector3 = (e[1]-e[0])/L; var out := Vector3(-dir.z,0,dir.x)*-1.0; var mid: Vector3 = (e[0]+e[1])*0.5; var bs := Basis(dir,Vector3.UP,out)
		out = bs.z; if (mid+out).distance_to(Vector3(r.get_center().x,0,r.get_center().y)) < mid.distance_to(Vector3(r.get_center().x,0,r.get_center().y)): out = -out; bs = Basis(-dir,Vector3.UP,out)
		dt.box(Transform3D(bs,mid+up*(y0)+out*0.12),Vector3(L+0.5,0.28,0.5),white,true); pl.box(Transform3D(bs,mid+up*(y1+0.1)+out*0.15),Vector3(L+0.8,0.34,0.8),white,true); pl.box(Transform3D(bs,mid+up*(y1+0.6)-out*0.1),Vector3(L,0.9,0.2),tint)
		# awning
		if L > 11: dt.box(Transform3D(bs*Basis(Vector3.RIGHT,0.38),mid+up*2.78+out*0.75),Vector3(L*0.55,0.05,1.5),aw,true)
		if st == "fa" and L > 11:
			var bw := L/bays
			for f in fl:
				for q in bays:
					if (q+f*(q%2))%2 == 0 or f == 1:
						var cp: Vector3 = e[0]+dir*((q+0.5)*bw)+up*(y0+f*3.2+0.12); dt.box(Transform3D(bs,cp+out*0.45),Vector3(2.3,0.14,0.95),white,true); dt.box(Transform3D(bs,cp+out*0.90+up*0.98),Vector3(2.3,0.06,0.06),bc); dt.box(Transform3D(bs,cp+out*0.90+up*0.30),Vector3(2.3,0.05,0.04),bc)
						for w in 5: dt.box(Transform3D(bs,cp+out*0.90+up*0.53+dir*(-1.1+w*0.55)),Vector3(0.05,0.9,0.05),bc)
	pl.quad(a+up*(y1+0.2),b+up*(y1+0.2),c+up*(y1+0.2),d+up*(y1+0.2),Color(0.66,0.58,0.52)); var ce := Vector3(r.get_center().x,y1,r.get_center().y)
	pl.bx(ce+Vector3(2,1.3,0),Vector3(3.4,2.4,3.0),tint*0.94); pl.loft(Transform3D(Basis(),ce+Vector3(-2.6,0.3,1)),[[0,0.75,0.75],[1.5,0.75,0.75],[1.6,0.1,0.1]],8,[Color(0.18,0.36,0.62),Color(0.85,0.85,0.85)][rng.randi()%2])
	if rng.randf() < 0.6: pl.box(Transform3D(Basis(Vector3.RIGHT,-0.7),ce+Vector3(-1,1.3,-3)),Vector3(1.1,1.1,0.06),Color(0.9,0.9,0.9),true)
func _plaza(cx: float, cz: float) -> void:
	var b := ML.MB.new(); var w := Color(0.93,0.90,0.84); var t := Transform3D(Basis(),Vector3(cx,0.17,cz))
	b.loft(t,[[0,9,9],[0.7,9,9],[0.7,8.3,8.3],[0.35,8.3,8.3]],28,w); b.loft(t,[[0.4,8.4,8.4],[0.42,0.01,0.01]],28,Color(0.12,0.46,0.56)); b.loft(t,[[0.3,1.2,1.2],[2.2,0.5,0.5],[2.6,3.0,3.0],[2.9,3.1,3.1],[2.75,2.7,2.7],[2.75,0.4,0.4],[4.4,0.3,0.3],[4.6,1.4,1.4],[4.8,1.4,1.4],[4.7,0.1,0.1]],20,w); add_circ(cx,cz,9.2)
	for k in 8: var a := TAU*k/8; var o := Vector3(cos(a)*15,0,sin(a)*15); b.box(t*Transform3D(Basis(Vector3.UP,-a),o+Vector3(0,0.45,0)),Vector3(0.5,0.1,2.2),Color(0.45,0.28,0.14)); b.box(t*Transform3D(Basis(Vector3.UP,-a),o*1.02+Vector3(0,0.8,0)),Vector3(0.1,0.6,2.2),Color(0.45,0.28,0.14)); b.box(t*Transform3D(Basis(Vector3.UP,-a),o+Vector3(0,0.2,0)),Vector3(0.4,0.45,1.8),Color(0.2,0.2,0.2))
	# flag pole
	b.loft(Transform3D(Basis(),Vector3(cx+22,0.17,cz)),[[0,0.5,0.5],[0.5,0.5,0.5],[0.5,0.12,0.12],[17,0.07,0.07],[17.1,0.16,0.16],[17.3,0.02,0.02]],10,Color(0.9,0.9,0.92)); add_circ(cx+22,cz,0.6)
	_mi(b.commit(ArrayMesh.new(),ML.std("trim2",Color.WHITE,0.9)))
	var g := ML.MB.new(); var R := []; var U := []
	for q in 2: var row := PackedVector3Array(); var u := PackedVector2Array(); for k in 13: row.append(Vector3(cx+22+k*0.55,13.2+q*3.8,cz+sin(k*0.9)*0.35*k/12.0)); u.append(Vector2(k/12.0,1-q)); 
	for q in 2: var row := PackedVector3Array(); var u := PackedVector2Array(); for k in 13: row.append(Vector3(cx+22+k*0.55,13.2+q*3.8,cz+sin(k*0.9)*0.35*k/12.0)); u.append(Vector2(k/12.0,1-q)); if k == 12: R.append(row); U.append(u)
	g.grid(R,1.0,Color.WHITE,U); var fm := ML.std("flag",Color.WHITE,0.8,0,"flag.png",false); fm.cull_mode = BaseMaterial3D.CULL_DISABLED; _mi(g.commit(ArrayMesh.new(),fm))
	for k in 10: var a := TAU*k/10+0.3; palms.append(Vector3(cx+cos(a)*(30 if absf(cos(a)) > 0.6 else 27),0.17,cz+sin(a)*27))
func _garden(x0: float, z0: float, x1: float, z1: float) -> void:
	var g := ML.MB.new(); var cx := (x0+x1)/2; var cz := (z0+z1)/2
	for s in [-1,1]:
		for q in [-1,1]: var w := (x1-x0)/2-9; var d := (z1-z0)/2-9; var c := Vector3(cx+s*(w/2+3),0.24,cz+q*(d/2+3)); g.quad(c+Vector3(-w/2,0,d/2),c+Vector3(w/2,0,d/2),c+Vector3(w/2,0,-d/2),c+Vector3(-w/2,0,-d/2),Color.WHITE,Vector2.ZERO,Vector2(w/5,d/5)); for k in 7: trees.append(c+Vector3(rng.randf_range(-w/2+2,w/2-2),-0.05,rng.randf_range(-d/2+2,d/2-2)))
	_mi(g.commit(ArrayMesh.new(),ML.std("lawn",Color(0.95,1.05,0.8),0.95,0,"grass.png")),false)
# ---------------------------------------------------------------- landmarks
func _landmark() -> void:
	var b := ML.MB.new(); var c := Color(0.76,0.74,0.70); var o := hill; o.y = terr(o.x,o.z); var dark := Color(0.30,0.26,0.24)
	match id:
		"algiers":
			b.loft(Transform3D(Basis(),o),[[-3,40,40],[0.6,40,40],[0.6,0.1,0.1]],40,Color(0.80,0.77,0.72)); b.loft(Transform3D(Basis(),o),[[0.6,24,24],[1.6,24,24],[1.6,0.1,0.1]],40,Color(0.86,0.83,0.78))
			for k in 3:
				var B := Basis(Vector3.UP,TAU*k/3.0+PI/6); var R := []; var rows := 30
				for r in rows+1:
					var t := float(r)/rows; var y := 94.0*t; var rad := ML.cv([[0,31],[0.12,23],[0.28,14],[0.45,7.6],[0.6,5.2],[0.8,4.2],[1.0,1.0]],t); var w := ML.cv([[0,12.5],[0.15,9.5],[0.4,5.6],[0.62,6.3],[0.82,4.2],[1.0,0.3]],t); var th := ML.cv([[0,5.0],[0.4,3.0],[1.0,0.5]],t); var row := PackedVector3Array()
					for q in [[-0.5,0.0],[-0.42,0.75],[-0.12,1.0],[0.0,0.62],[0.12,1.0],[0.42,0.75],[0.5,0.0],[0.3,-0.35],[0.0,-0.5],[-0.3,-0.35],[-0.5,0.0]]: row.append(o+B*Vector3(q[0]*w*2,y,rad+q[1]*th))
					R.append(row)
				b.grid(R,-1.0,c)
			b.loft(Transform3D(Basis(),o),[[30,3.2,3.2],[31,5,5],[44,4.4,4.4],[45,5.2,5.2],[46,4.2,4.2],[50,2.6,2.6],[52,0.1,0.1]],20,Color(0.72,0.62,0.50)); add_circ(o.x,o.z,34)
		"oran":
			var f := Color(0.80,0.66,0.48); var f2 := f*0.88
			for k in 8: var a := TAU*k/8; var a2 := TAU*(k+1)/8; var p := o+Vector3(cos(a)*34,0,sin(a)*24); var p2 := o+Vector3(cos(a2)*34,0,sin(a2)*24); var m := (p+p2)/2; var L := p.distance_to(p2); var B := Basis(Vector3.UP,-atan2((p2-p).z,(p2-p).x)); b.box(Transform3D(B,m+Vector3(0,5,0)),Vector3(L,18,3),f); for q in 7: b.box(Transform3D(B,m+Vector3(0,14.8,0)+B*Vector3(-L/2+L*(q+0.5)/7,0,0)),Vector3(L/11,1.8,3),f2)
			for k in range(0,8,2): var a := TAU*k/8; b.loft(Transform3D(Basis(),o+Vector3(cos(a)*34,-6,sin(a)*24)),[[0,6,6],[23,4.8,4.8],[24,5.6,5.6],[26,5.6,5.6],[26,0.1,0.1]],14,f)
			b.bx(o+Vector3(0,9,0),Vector3(26,20,18),f2); add_circ(o.x,o.z,38)
			var q := Vector3(0,0,408); q.y = terr(0,408)-1; var w := Color(0.96,0.95,0.92); b.bx(q+Vector3(0,-9,0),Vector3(46,28,26),Color(0.86,0.82,0.74)); b.bx(q+Vector3(8,11,2),Vector3(18,12,14),w); b.loft(Transform3D(Basis(),q+Vector3(8,17,2)),[[0,6.5,6.5],[3,6,6],[6,3.5,3.5],[7.4,0.1,0.1]],18,Color(0.78,0.72,0.64)); b.bx(q+Vector3(-10,16,2),Vector3(7.5,24,7.5),w); for e in 4: b.box(Transform3D(Basis(Vector3.UP,e*PI/2),q+Vector3(-10,24,2)+Basis(Vector3.UP,e*PI/2)*Vector3(0,0,3.8)),Vector3(2.6,5,0.2),dark)
			b.bx(q+Vector3(-10,29.2,2),Vector3(9,1.2,9),w); b.loft(Transform3D(Basis(),q+Vector3(-10,29,2)),[[0,3,3],[3,2.6,2.6],[4,0.8,0.8],[6,1.1,1.0],[9,0.7,0.7],[10.4,0.5,0.5],[10.8,0.05,0.05]],12,w); add_circ(q.x,q.z,26)
		"constantine":
			var st := Color(0.80,0.72,0.60); var z0 := -300.0; var z1 := -392.0
			b.bx(Vector3(0,-0.75,(bridge.position.y+rz0)/2),Vector3(14.4,1.5,bridge.size.y),Color(0.62,0.62,0.62),true)
			for z in [z0,z1]:
				for s in [-1,1]: b.bx(Vector3(s*8.6,-18,z),Vector3(3.4,84,5),st)
				b.bx(Vector3(0,19.5,z),Vector3(20.6,7,5),st); b.loft(Transform3D(Basis(Vector3.RIGHT,PI/2),Vector3(0,16,z)),[[-2.51,7,3],[2.51,7,3]],16,st); b.bx(Vector3(0,24,z),Vector3(23,1.6,6.4),st*0.92)
			for s in [-1,1]:
				var pr := Vector3.ZERO
				for k in 41:
					var t := k/40.0; var z := lerpf(-270,-422,t); var y := 0.0
					if z > z0: y = lerpf(1.0,22.0,(z+270)/(z0+270))
					elif z < z1: y = lerpf(22.0,1.0,(z-z1)/(-422-z1))
					else: var u := (z-(z0+z1)/2)/((z0-z1)/2); y = 4.0+18.0*u*u
					var p := Vector3(s*7.6,y,z)
					if k > 0: var m := (p+pr)/2; var d := p-pr; b.box(Transform3D(Basis.looking_at(d.normalized()),m),Vector3(0.35,0.35,d.length()+0.1),Color(0.25,0.26,0.28),true)
					if y > 1.2: b.bx(Vector3(p.x,y/2,z),Vector3(0.10,y,0.10),Color(0.35,0.36,0.38))
					pr = p
				b.bx(Vector3(s*6.95,0.6,(bridge.position.y+rz0-24)/2),Vector3(0.15,1.2,bridge.size.y-24),Color(0.75,0.75,0.75))
			var a := Vector3(0,0,-478); b.loft(Transform3D(Basis(),a),[[0,12,12],[1,12,12],[1,8,8],[2,8,8],[2,0.1,0.1]],24,st); for e in 2: b.bx(a+Vector3((e*2-1)*4.5,8,0),Vector3(3,14,4),st)
			b.bx(a+Vector3(0,16.5,0),Vector3(13,4,4.6),st); b.bx(a+Vector3(0,19,0),Vector3(14.5,1.2,6),st*0.92); add_circ(0,-478,12.5); b.loft(Transform3D(Basis(),o),[[-3,30,30],[4,30,30],[4,0.1,0.1]],30,st)
			b.bx(o+Vector3(0,14,0),Vector3(36,20,24),Color(0.82,0.80,0.76)); b.loft(Transform3D(Basis(),o+Vector3(0,24,0)),[[0,10,10],[4,10,10],[10,8.4,8.4],[14,4.5,4.5],[16,0.1,0.1]],24,Color(0.18,0.50,0.36))
			for s in [-1,1]: b.bx(o+Vector3(s*22,30,-8),Vector3(6,60,6),Color(0.82,0.80,0.76)); b.bx(o+Vector3(s*22,60,-8),Vector3(7.6,1.4,7.6),st); b.loft(Transform3D(Basis(),o+Vector3(s*22,60,-8)),[[0,2.4,2.4],[8,2.4,2.4],[11,1.6,1.6],[14,0.1,0.1]],14,Color(0.18,0.50,0.36))
			add_circ(o.x,o.z,31)
		"annaba":
			var w := Color(0.95,0.88,0.76); var r := Color(0.72,0.42,0.30); b.loft(Transform3D(Basis(),o),[[-3,34,34],[1,34,34],[1,0.1,0.1]],32,Color(0.86,0.82,0.74)); b.bx(o+Vector3(0,9,6),Vector3(20,16,40),w); b.bx(o+Vector3(0,9,8),Vector3(36,16,13),w)
			for k in 4: b.bx(o+Vector3(0,4+k*3.4,6),Vector3(20.3,0.7,40.3),r); b.bx(o+Vector3(0,4+k*3.4,8),Vector3(36.3,0.7,13.3),r)
			b.loft(Transform3D(Basis(),o+Vector3(0,17,8)),[[0,8.5,8.5],[7,8.5,8.5],[7.2,9.4,9.4],[8,9.4,9.4],[8,8.6,8.6],[13,7.2,7.2],[17,4.4,4.4],[19,1.2,1.2],[22,0.9,0.9],[23.5,0.05,0.05]],24,w,[w,w,r,r,w,Color(0.85,0.83,0.78),Color(0.85,0.83,0.78),r,w,w])
			for s in [-1,1]: b.bx(o+Vector3(s*8,17,-15),Vector3(7,32,7),w); for k in 5: b.bx(o+Vector3(s*8,8+k*5,-15),Vector3(7.3,0.8,7.3),r); b.bx(o+Vector3(s*8,29.5,-18.6),Vector3(2.4,4,0.2),dark)
			for s in [-1,1]: b.loft(Transform3D(Basis(),o+Vector3(s*8,33,-15)),[[0,3.6,3.6],[2,3.4,3.4],[5,2,2],[6.6,0.05,0.05]],16,r)
			b.bx(o+Vector3(0,6,-18.6),Vector3(4,8,0.3),dark); add_circ(o.x,o.z,32)
		"tlemcen":
			var m := Color(0.84,0.64,0.44); b.bx(o+Vector3(0,20,0),Vector3(13,42,9),m); b.bx(o+Vector3(-3.4,42,0),Vector3(6,6,9),m); b.bx(o+Vector3(-4.8,46,0),Vector3(3,4,9),m*0.95); b.bx(o+Vector3(0,7,-4.6),Vector3(8.4,12,0.5),m*0.86); b.bx(o+Vector3(0,6,-4.9),Vector3(5,10,0.3),dark); b.loft(Transform3D(Basis(Vector3.RIGHT,PI/2),o+Vector3(0,11,-5.1)),[[0,2.5,2.5],[0.3,2.5,2.5],[0.3,0.01,0.01]],18,dark)
			for k in 3: for s in [-1,1]: b.bx(o+Vector3(s*3,18+k*8,-4.65),Vector3(4.2,6.4,0.4),m*0.84); b.bx(o+Vector3(s*3,18+k*8,-4.9),Vector3(1.7,4.4,0.2),dark)
			for k in 9: b.bx(o+Vector3(-34+k*8.5,3.5+rng.randf()*2.5,14),Vector3(8.6,8+rng.randf()*6,2.4),m*rng.randf_range(0.85,1)); b.bx(o+Vector3(-34 if k%2 else 34,3,14-(k-4)*0-k*4+0),Vector3(2.4,7+rng.randf()*5,4.4),m*0.9)
			add_rect(Rect2(o.x-7,o.z-5,14,10))
		"ghardaia":
			var m := Color(0.90,0.76,0.56); b.loft(Transform3D(Basis(Vector3.UP,PI/4),o),[[-2,7.5,7.5,0,0,0.25],[30,4.6,4.6,0,0,0.25],[31,4.9,4.9,0,0,0.25],[31.6,4.2,4.2,0,0,0.25],[31.6,0.1,0.1]],24,m); for s in 4: b.loft(Transform3D(Basis(),o+Basis(Vector3.UP,s*PI/2+PI/4)*Vector3(0,30,4.8)),[[0,0.8,0.8],[4.4,0.1,0.1]],8,m)
			for k in 5: b.bx(o+Vector3(0,8+k*4.5,-6.4+k*0.42),Vector3(0.9,1.6,0.5),dark)
			b.bx(o+Vector3(14,4,4),Vector3(20,10,18),m*1.04); add_circ(o.x,o.z,12)
		"sahara":
			var r := Color(0.92,0.66,0.50)
			for k in 11:
				var a := TAU*k/11; var rr := 0.0 if k == 0 else rng.randf_range(30,120); var p := Vector3(cos(a)*rr,0,480+sin(a)*rr*0.75); p.y = terr(p.x,p.z)-8; var hh := rng.randf_range(40,80)*(1.35 if k == 0 else 1.0); var w := rng.randf_range(15,24); var R := []
				for q in 9: var t := q/8.0; R.append([hh*t,w*ML.cv([[0,1.35],[0.35,0.95],[0.75,0.66],[1,0.4]],t)*rng.randf_range(0.86,1.12),w*ML.cv([[0,1.35],[0.35,0.95],[0.75,0.66],[1,0.4]],t)*rng.randf_range(0.86,1.12),rng.randf_range(-1,1),rng.randf_range(-1,1),0.7])
				R.append([hh+1.0,0.1,0.1]); b.loft(Transform3D(Basis(Vector3.UP,a),p),R,9,r*rng.randf_range(0.85,1.15)); add_circ(p.x,p.z,w*1.2)
			b.loft(Transform3D(Basis(),Vector3(-260,terr(-260,-60)+0.25,-60)),[[0,44,30],[0.1,0.1,0.1]],30,Color(0.10,0.42,0.46))
			for k in 34: var a := rng.randf()*TAU; var p := Vector3(-260+cos(a)*rng.randf_range(47,62),0,-60+sin(a)*rng.randf_range(33,46)); p.y = terr(p.x,p.z); palms.append(p)
	_mi(b.commit(ArrayMesh.new(),ML.std("stone",Color.WHITE,0.9,0,"rock.png" if id == "sahara" else "",true,1.0)))
	# hillside houses
	if P.houses > 0:
		var m := ML.MB.new(); m.quad(Vector3(-0.5,0,0.5),Vector3(0.5,0,0.5),Vector3(0.5,1,0.5),Vector3(-0.5,1,0.5)); m.quad(Vector3(0.5,0,-0.5),Vector3(-0.5,0,-0.5),Vector3(-0.5,1,-0.5),Vector3(0.5,1,-0.5)); m.quad(Vector3(0.5,0,0.5),Vector3(0.5,0,-0.5),Vector3(0.5,1,-0.5),Vector3(0.5,1,0.5)); m.quad(Vector3(-0.5,0,-0.5),Vector3(-0.5,0,0.5),Vector3(-0.5,1,0.5),Vector3(-0.5,1,-0.5)); m.quad(Vector3(-0.5,1,0.5),Vector3(0.5,1,0.5),Vector3(0.5,1,-0.5),Vector3(-0.5,1,-0.5),Color(0.92,0.9,0.86),Vector2(0,0.02),Vector2(0.02,0))
		var mesh := m.commit(ArrayMesh.new(),ML.std("cube",Color.WHITE,0.9,0,"cube.png")); var xf := []; var cl := []; var gh := id == "ghardaia"; var used := {}; var tries := 0; var spots := [[0.0,480.0,46.0 if not gh else 17.0,165.0]] if gh or id == "algiers" else [[0.0,480.0,70.0,190.0]]; spots.append_array([[-300.0,400.0,0.0,120.0],[330.0,390.0,0.0,110.0]])
		while xf.size() < P.houses and tries < 5000:
			tries += 1; var sp: Array = spots[0 if rng.randf() < 0.68 else 1+rng.randi()%2]; var a := rng.randf()*TAU; var rr := lerpf(sp[2],sp[3],sqrt(rng.randf())); var x: float = sp[0]+cos(a)*rr; var z: float = sp[1]+sin(a)*rr*0.85
			if z < rz1+14 and absf(x) < rx+10 or z > 600: continue
			var key := Vector2i(roundi(x/8.5),roundi(z/8.5)); if used.has(key) or near_road(x,z,20): continue
			if id == "oran" and Vector2(x,z-408).length() < 32: continue
			used[key] = 1; x = key.x*8.5; z = key.y*8.5; var y := minf(minf(terr(x-4,z-4),terr(x+4,z-4)),minf(terr(x-4,z+4),terr(x+4,z+4))); var hh := rng.randf_range(6,11); var ww := rng.randf_range(6.5,9.4); xf.append(Transform3D(Basis.from_scale(Vector3(ww,hh,rng.randf_range(6.5,9.4))),Vector3(x,y-0.5,z)))
			var tc: Color = P.htint*rng.randf_range(0.76,0.92); if gh: tc = [Color(0.98,0.82,0.60),Color(0.96,0.90,0.78),Color(0.84,0.88,0.92),Color(0.93,0.72,0.52)][rng.randi()%4]
			tc = tc*(0.86 if gh else 1.0); tc.a = 1; cl.append(tc); add_rect(Rect2(x-ww/2,z-4,ww,8))
		_multi(mesh,xf,cl)
func near_road(x: float, z: float, d: float) -> bool:
	for r in roads:
		for k in range(0,r.size(),2): if absf(r[k].x-x) < d and absf(r[k].z-z) < d: return true
	return false
# ---------------------------------------------------------------- nature & props
static func leafmat(t: String, cut := 0.42) -> ShaderMaterial:
	var k := "leaf_"+t; if not LM.has(k): var m := ShaderMaterial.new(); m.shader = load("res://shaders/leaf.gdshader"); m.set_shader_parameter("tex",load("res://tex/%s.png"%t)); m.set_shader_parameter("cutoff",cut); LM[k] = m
	return LM[k]
static var LM := {}
# one leaf card: p centre, r and u half axes, uv cell, normal away from the middle of the crown
static func card(b: ML.MB, p: Vector3, r: Vector3, u: Vector3, cell: Rect2, mid: Vector3, col: Color) -> void:
	var k := b.v.size(); for q in [[-1,-1],[1,-1],[1,1],[-1,1]]:
		var x: Vector3 = p+r*q[0]+u*q[1]; b.v.append(x); b.n.append(((x-mid)*Vector3(1,1.25,1)+Vector3(0,0.35,0)).normalized()); b.u.append(cell.position+Vector2((q[0]+1)*0.5,(1-q[1])*0.5)*cell.size); b.c.append(col)
	b.i.append_array([k,k+2,k+1,k,k+3,k+2])
static func palm_mesh() -> ArrayMesh:
	var b := ML.MB.new(); var rings := []; for k in 12: var t := k/11.0; var w := lerpf(0.30,0.19,t)*(1.0+0.14*(k%2))*(1.35 if k == 0 else 1.0); rings.append([7.6*t,w,w,0.5*t*t,0])
	b.loft(Transform3D(),rings,8,Color(0.40,0.32,0.25)); b.ball(Vector3(0.5,7.6,0),Vector3(0.40,0.55,0.40),Color(0.42,0.32,0.17),8,5); var m := b.commit(ArrayMesh.new(),ML.std("bark",Color.WHITE,0.95)); var f := ML.MB.new(); var top := Vector3(0.5,7.9,0); var r := RandomNumberGenerator.new(); r.seed = 3
	for k in 27:
		var a := k*2.399963; var el: float = lerpf(1.25,-0.55,pow(k/26.0,0.8)); var L := r.randf_range(3.0,3.7); var B := Basis(Vector3.UP,a); var col := Color(1.0,1.0,0.92)*lerpf(1.16,0.62,k/26.0); col.a = 1.0; var S := 4; var pt := []
		for q in S+1: var t := float(q)/S; pt.append(top+B*Vector3(L*t*cos(el*0.75)*(1.0-0.10*t),L*(sin(el)*t-0.70*t*t*(1.15-el*0.35)),0))
		for sd in [-1.0,1.0]:
			var k0 := f.v.size(); for q in S+1:
				var t := float(q)/S; var wd := B*Vector3(0,-0.30,sd)*0.66; for e in 2: var x: Vector3 = pt[q]+(wd if e == 1 else Vector3.ZERO); f.v.append(x); f.n.append((x-top+Vector3(0,1.6,0)).normalized()); f.u.append(Vector2(0.5+sd*0.5*e,1.0-t)); var cc := col; cc.a = t*2.2; f.c.append(cc)
			for q in S: var o := k0+q*2; f.i.append_array([o,o+1,o+2,o+1,o+3,o+2])
	return f.commit(m,leafmat("frond",0.35))
static func date_mesh() -> ArrayMesh: # date palm: thick scaly trunk, skirt of old stubs, dark stiff fronds that arch and hang
	var b := ML.MB.new(); var rings := []; for k in 15: var t := k/14.0; var w := (0.44-0.10*t)*(1.0+0.16*(k%2)); rings.append([6.2*t,w,w,0,0])
	b.loft(Transform3D(),rings,8,Color(0.36,0.27,0.18)); b.loft(Transform3D(),[[5.3,0.42,0.42],[6.0,0.72,0.72],[6.5,0.66,0.66],[6.9,0.25,0.25]],9,Color(0.44,0.31,0.16)); var m := b.commit(ArrayMesh.new(),ML.std("bark",Color.WHITE,0.95)); var f := ML.MB.new(); var top := Vector3(0,6.6,0); var r := RandomNumberGenerator.new(); r.seed = 8
	for k in 34:
		var h := k/33.0; var el := lerpf(1.35,-0.35,pow(h,0.85)); var L := r.randf_range(3.5,4.2); var B := Basis(Vector3.UP,k*2.399963+r.randf_range(-0.15,0.15)); var col := Color(0.56,0.66,0.50)*lerpf(1.10,0.55,h); col.a = 1.0; var S := 5; var pt := []
		for q in S+1: var t := float(q)/S; pt.append(top+B*Vector3(L*t*cos(el*0.8)*(1.0-0.14*t*t),L*(sin(el)*t*0.95-0.62*t*t*t*(1.25-el*0.30)),0))
		for sd in [-1.0,1.0]:
			var k0 := f.v.size(); for q in S+1:
				var t := float(q)/S; var wd := B*Vector3(0,0.20-0.55*t,sd)*0.62; for e in 2: var x: Vector3 = pt[q]+(wd if e == 1 else Vector3.ZERO); f.v.append(x); f.n.append((x-top+Vector3(0,1.3,0)).normalized()); f.u.append(Vector2(0.5+sd*0.5*e,1.0-t)); var cc := col; cc.a = t*1.5; f.c.append(cc)
			for q in S: var o := k0+q*2; f.i.append_array([o,o+1,o+2,o+1,o+3,o+2])
	return f.commit(m,leafmat("frond",0.35))
static func umbrella_mesh() -> ArrayMesh: # stone pine: bare trunk that forks under a flat dark crown
	var b := ML.MB.new(); var c := Color(0.30,0.22,0.17); b.loft(Transform3D(),[[0,0.28,0.28],[0.6,0.20,0.20],[4.4,0.15,0.15]],7,c); for k in 5: var a := k*TAU/5; b.loft(Transform3D(Basis(Vector3(cos(a),0,sin(a)),0.85),Vector3(0,4.0,0)),[[0,0.10,0.10],[2.4,0.04,0.04]],5,c)
	var m := b.commit(ArrayMesh.new(),ML.std("bark",Color.WHITE,0.95)); b = ML.MB.new(); var r := RandomNumberGenerator.new(); r.seed = 12
	for k in 44: var q := sqrt((k+0.5)/44.0); var a := k*2.399963; var up := r.randf(); var p := Vector3(cos(a)*q*2.9,5.5+(1.0-q*q)*0.9*up-0.25*q,sin(a)*q*2.9); var n := Vector3(cos(a)*q*0.7,0.9,sin(a)*q*0.7).normalized(); var u := n.cross(Vector3(sin(a*3.1),0.2,cos(a*1.7))).normalized(); var s := r.randf_range(0.85,1.15); var cc := Color(0.66,0.78,0.60)*lerpf(0.60,1.10,up*(1.0-0.3*q)); cc.a = 0.5; card(b,p,n.cross(u)*s,u*s,Rect2(0,0.5,0.5,0.5),Vector3(0,3.5,0),cc)
	return b.commit(m,leafmat("leaves"))
# kind 0 broad crown, 1 tall poplar or cypress, 2 olive, 3 pine, 4 bush, 5 dry grass
static func plant_mesh(kind: int) -> ArrayMesh:
	var b := ML.MB.new(); var r := RandomNumberGenerator.new(); r.seed = 4+kind; var cell := Rect2([Vector2(0,0),Vector2(0,0),Vector2(0.5,0),Vector2(0,0.5),Vector2(0,0),Vector2(0.5,0.5)][kind],Vector2(0.5,0.5)); var m := ArrayMesh.new()
	if kind == 5:
		for k in 3: var a := k*PI/3; card(b,Vector3(0,0.42,0),Vector3(cos(a),0,sin(a))*0.62,Vector3(0,0.45,0),cell,Vector3(0,-1.5,0),Color(1,1,1,0.5))
		return b.commit(m,leafmat("leaves"))
	if kind != 4:
		var th: float = [2.7,2.0,2.0,3.4][kind]; b.loft(Transform3D(),[[0,0.26,0.26],[0.5,0.17,0.17],[th*0.6,0.14,0.14],[th+0.6,0.09,0.09,0.15,0]],7,Color(0.31,0.25,0.19)); for k in int([4,0,3,3][kind]): var a: float = k*2.1+0.4; b.loft(Transform3D(Basis(Vector3(cos(a),0,sin(a)),0.75),Vector3(0,th*0.72,0)),[[0,0.08,0.08],[1.3,0.04,0.04]],5,Color(0.31,0.25,0.19))
		m = b.commit(m,ML.std("bark",Color.WHITE,0.95)); b = ML.MB.new()
	var n: int = [46,40,34,38,12][kind]; var mid: Vector3 = [Vector3(0,3.9,0),Vector3(0,4.2,0),Vector3(0,3.1,0),Vector3(0,5.4,0),Vector3(0,0.55,0)][kind]; var rad: Vector3 = [Vector3(1.75,1.35,1.75),Vector3(0.62,3.3,0.62),Vector3(1.55,1.05,1.55),Vector3(1.6,1.7,1.6),Vector3(0.75,0.45,0.75)][kind]; var sz: float = [1.05,0.80,0.95,1.0,0.62][kind]; var tint: Color = [Color(1,1,1),Color(0.62,0.74,0.60),Color(1,1,1),Color(0.94,1.0,0.86),Color(0.86,0.92,0.72)][kind]
	for k in n: # points of a sunflower spiral on the crown, pushed in and out
		var y := 1.0-2.0*(k+0.5)/n; var q := sqrt(maxf(0,1-y*y)); var a := k*2.399963; var sc := r.randf_range(0.72,1.0); if kind == 1: q = pow(maxf(0.0,1.0-pow((y+1.0)*0.5,2.2)),0.6)*(0.75+0.25*minf(1.0,(y+1.0)*3.0)); sc = r.randf_range(0.8,1.0)
		var dir := Vector3(cos(a)*q,y,sin(a)*q); var p := mid+dir*rad*sc; var nn := (dir+Vector3(r.randf_range(-0.7,0.7),r.randf_range(-0.2,0.7),r.randf_range(-0.7,0.7))).normalized(); var u := nn.cross(Vector3(sin(a*3.1),0.4,cos(a*1.7))).normalized(); var s := sz*r.randf_range(0.82,1.18); var up := clampf((p.y-mid.y)/rad.y*0.5+0.5,0,1); var c := tint*lerpf(0.58,1.18,up)*r.randf_range(0.90,1.10); c.a = clampf(0.4+up,0,1.2); card(b,p,nn.cross(u)*s,u*s,cell,mid-Vector3(0,rad.y*0.3,0),c)
	return b.commit(m,leafmat("leaves"))
static func tree_mesh(cyp := false) -> ArrayMesh: return plant_mesh(1 if cyp else 0)
static func lamp_mesh() -> ArrayMesh:
	var b := ML.MB.new(); var c := Color(0.70,0.72,0.73); b.loft(Transform3D(),[[0,0.15,0.15],[0.9,0.12,0.12],[7.6,0.06,0.06]],7,c); b.box(Transform3D(Basis(Vector3.RIGHT,-0.14),Vector3(0,7.72,0.85)),Vector3(0.08,0.08,1.8),c,true); b.box(Transform3D(Basis(Vector3.RIGHT,-0.08),Vector3(0,7.87,1.9)),Vector3(0.30,0.09,0.8),Color(0.64,0.64,0.58),true); return b.commit(ArrayMesh.new(),ML.std("trim2",Color.WHITE,0.9))
func _nature() -> void:
	var g: float = P.g; var wild := []; var rocks := []; var cyp := []; var n := int(420*g)+(40 if g == 0 else 0); var tr := 0
	while wild.size()+cyp.size() < n and tr < 4000:
		tr += 1; var x := rng.randf_range(-800,800); var z := rng.randf_range(-240 if P.sea else -800,800); if in_city(x,z) or absf(x) < rx+14 and z > rz0-34 and z < rz1+14 or near_road(x,z,13) or absf(x) < 45 and absf(z-480) < 42: continue
		if P.has("gorge") and z < -280 and z > -420: continue
		if resolve(x,z,2.0) != Vector2.ZERO: continue
		(cyp if rng.randf() < 0.3 else wild).append(Vector3(x,terr(x,z)-0.1,z))
	if g == 0: for p in wild+cyp: if id == "ghardaia" or rng.randf() < 0.3: palms.append(p)
	if g == 0: wild = []; cyp = []
	for k in (170 if P.has("small") else 90):
		var x := rng.randf_range(-820,820); var z := rng.randf_range(-250 if P.sea else -800,820); if in_city(x,z) or near_road(x,z,14) or absf(x) < rx+20 and z > rz0-34 and z < rz1+20: continue
		var s := rng.randf_range(0.6,2.6); rocks.append(Transform3D(Basis.from_euler(Vector3(rng.randf(),rng.randf()*6,rng.randf())).scaled(Vector3(s,s*0.7,s)),Vector3(x,terr(x,z),z))); if s > 1.1: add_circ(x,z,s*0.9)
	var X := func(a: Array, lo: float, hi: float, rad: float) -> Array:
		var o := []; for p in a: o.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*rng.randf_range(lo,hi)),p)); add_circ(p.x,p.z,rad)
		return o
	var vis: float = [140.0,230.0,420.0,600.0][int(G.s.q)]
	if palms: _multi(palm_mesh(),X.call(palms,0.85,1.2,0.35),[],vis)
	if trees: _multi(tree_mesh(),X.call(trees,0.85,1.15,0.3),[],vis)
	if wild: _multi(tree_mesh(),X.call(wild,1.0,1.9,0.4),[],vis*2.0,false)
	if cyp: _multi(tree_mesh(true),X.call(cyp,0.9,1.6,0.4),[],vis*2.0,false)
	var lx := []; for l in lamps: lx.append(Transform3D(Basis(Vector3.UP,l[1]),l[0])); add_circ(l[0].x,l[0].z,0.18)
	if lx: _multi(lamp_mesh(),lx,[],200.0)
	var rb := ML.MB.new(); var rr := []; for q in 6: var e := PI*q/5-PI/2; rr.append([sin(e),maxf(cos(e),0.01)*rng.randf_range(0.85,1.15),maxf(cos(e),0.01)*rng.randf_range(0.85,1.15)])
	rb.loft(Transform3D(),rr,7,Color(0.62,0.52,0.42) if g > 0 else Color(0.66,0.44,0.30)); if rocks: _multi(rb.commit(ArrayMesh.new(),ML.std("stone",Color.WHITE,0.9)),rocks,[],380.0,false)
# ---------------------------------------------------------------- map & routing
func m2p(x: float, z: float) -> Vector2: return Vector2((x+900)/1800.0,(z+900)/1800.0)
func _map() -> void:
	var S := 600; var im := Image.create(S,S,false,Image.FORMAT_RGB8); var g: float = P.g; var land := Color(0.27,0.40,0.24) if g >= 0.8 else Color(0.62,0.52,0.36) if g > 0 else Color(0.78,0.60,0.40); var k := S/1800.0
	for b in range(0,S,4):
		for a in range(0,S,4):
			var x := a/k-900; var z := b/k-900; var h := terr(x,z); var c := land*(0.86+clampf(h/120.0,0,0.5)); if h < -1.2: c = Color(0.10,0.36,0.60) if P.sea else Color(0.20,0.24,0.22)
			c.a = 1; im.fill_rect(Rect2i(a,b,4,4),c)
	var R := func(x0: float, z0: float, x1: float, z1: float, c: Color): im.fill_rect(Rect2i(int((x0+900)*k),int((z0+900)*k),maxi(1,int((x1-x0)*k)),maxi(1,int((z1-z0)*k))),c)
	R.call(-rx,rz0,rx,rz1,Color(0.80,0.77,0.70)); var rc := Color(0.98,0.98,0.98)
	for x in xs: R.call(x-half_w(x),rz0,x+half_w(x),rz1,rc if x != 0 else Color(1,0.86,0.45))
	for z in zs: R.call(-rx,z-6.5,rx,z+6.5,rc)
	for r in roads: for p in r: R.call(p.x-7,p.z-7,p.x+7,p.z+7,Color(1,0.80,0.35))
	if bridge.size.x > 0: R.call(-7,bridge.position.y,7,rz0,rc)
	im.generate_mipmaps(); map_tex = ImageTexture.create_from_image(im)
func _graph() -> void:
	var nx := xs.size(); for j in zs.size(): for i in nx: graph.add_point(j*nx+i,Vector2(xs[i],zs[j])); if i > 0: graph.connect_points(j*nx+i,j*nx+i-1)
	for j in range(1,zs.size()): for i in nx: graph.connect_points(j*nx+i,(j-1)*nx+i)
	var id0 := 1000; var ends := []
	for r in roads:
		var first := id0
		for k in range(0,r.size(),4):
			graph.add_point(id0,Vector2(r[k].x,r[k].z)); id0 += 1
		ends.append([first,id0-1])
	# (re)link chains and join their ends to the nearest other node
	for e in ends:
		for k in range(e[0]+1,e[1]+1): graph.connect_points(k,k-1)
		for q in e:
			var best := -1; var bd := 1e9
			for p in graph.get_point_ids(): if p < e[0] or p > e[1]: var d := graph.get_point_position(p).distance_to(graph.get_point_position(q)); if d < bd: bd = d; best = p
			if bd < 60: graph.connect_points(q,best)
	if bridge.size.x > 0: var a := graph.get_closest_point(Vector2(0,-440)); graph.connect_points(a,xs.size()/2)
func route(a: Vector3, b: Vector3, _face := Vector2.ZERO) -> PackedVector2Array:
	var p := graph.get_point_path(graph.get_closest_point(Vector2(a.x,a.z)),graph.get_closest_point(Vector2(b.x,b.z))); p.append(Vector2(b.x,b.z)); return p
func road_point(r: RandomNumberGenerator, from: Vector3, lo: float, hi: float) -> Vector3:
	for t in 60:
		var p := Vector3.ZERO
		if r.randf() < 0.6: var i := r.randi()%(xs.size()-1); var z: float = zs[r.randi()%zs.size()]; p = Vector3((xs[i]+xs[i+1])/2.0+r.randf_range(-30,30),0.02,z+3.2)
		else: p = loop[r.randi_range(20,loop.size()-20)]
		var d := p.distance_to(from); if d > lo and d < hi: return p
	return Vector3(xs[0],0.02,zs[1])
