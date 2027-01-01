class_name GeoWorld extends World
# Streamed world built from real map data (dz-tools/geo). "oran": 1:1 Oran. "dz": inter-wilaya highways, distances 1:10.
const DIR := {"oran":"res://oran/","algiers":"res://alger/","constantine":"res://constantine/","annaba":"res://annaba/","guelma":"res://guelma/","dz":"res://dz/"}
var M: Dictionary; var HB: PackedByteArray; var CV: PackedByteArray; var X0 := 0.0; var Z0 := 0.0; var CE := 16.0; var NX := 0; var NZ := 0; var NCX := 0; var NCZ := 0; var CH := 256.0; var HI := 0.01
var BB: PackedByteArray; var bo := 0; var pofs: PackedInt32Array; var pcs: PackedInt32Array
var chunks := {}; var jobs := {}; var ccells := {}; var segs := {}; var R := 3; var cc := Vector2i(9999,9999); var far: MeshInstance3D; var farb: MultiMeshInstance3D; var farc := Vector2(1e9,1e9); var farjob := -1; var fres := []; var sea: MeshInstance3D
var clr := {}; var trees_at := {}; var places := []; var signs := {}; var cn := []; var tiles: PackedByteArray; var tix: PackedInt32Array; var tnx := 0; var tnz := 0; var tmpx := 2048.0; var local: Image; var lo := Vector2i(-9,-9); var over: Texture2D; var skipb := []
var mdeck: StandardMaterial3D; var mroad: ShaderMaterial; var mbld: ShaderMaterial; var mland: ShaderMaterial; var pal: ArrayMesh; var tre: ArrayMesh; var cyp: ArrayMesh; var lam: ArrayMesh; var tnk: ArrayMesh; var rbr: ArrayMesh; var dsh: ArrayMesh; var ltm: Mesh; var mtx := Mutex.new(); var done := []
static func rd(p: String) -> PackedByteArray: return FileAccess.get_file_as_bytes(p)
static func unz(b: PackedByteArray, n: int) -> PackedByteArray: return b.decompress(n,FileAccess.COMPRESSION_DEFLATE)
func hv(i: int, j: int) -> float: return HB.decode_u16(2*(clampi(j,0,NZ-1)*NX+clampi(i,0,NX-1)))*HI-50.0
func terr(x: float, z: float) -> float:
	var fx := clampf((x-X0)/CE,0,NX-1.001); var fz := clampf((z-Z0)/CE,0,NZ-1.001); var a := int(fx); var b := int(fz); fx -= a; fz -= b; var k := 2*(b*NX+a); var h10 := HB.decode_u16(k+2)*HI; var h01 := HB.decode_u16(k+2*NX)*HI
	if fx+fz <= 1.0: var h00 := HB.decode_u16(k)*HI; return h00+(h10-h00)*fx+(h01-h00)*fz-50.0
	var h11 := HB.decode_u16(k+2*NX+2)*HI; return h11+(h01-h11)*(1-fx)+(h10-h11)*(1-fz)-50.0
var dks := Decks.new()
func ground(x: float, z: float, y := 9999.0) -> float: # the highest surface not above y: a bridge deck or the ground under it
	var h := maxf(terr(x,z),-3.0); return h+dks.at(x,z,y-h+Decks.STEP_UP)+0.03
func eground(e: int, x: float, z: float) -> float: return maxf(terr(x,z),-3.0)+dks.on_edge(e,Vector2(x,z))+0.03 # surface of road e
func _circ4(out: Dictionary, x: float, z: float, r: float, top: float) -> void: # a pillar: only blocks what is below its top
	var q := Vector2i(floori(x/24),floori(z/24)); if not out.cells.has(q): out.cells[q] = []
	out.cells[q].append(Vector4(x,z,r,top))
func cover(x: float, z: float) -> int: return CV[clampi(roundi((z-Z0)/CE),0,NZ-1)*NX+clampi(roundi((x-X0)/CE),0,NX-1)]
func in_city(x: float, z: float) -> bool: return cover(x,z) in [1,7,12]
func inside(p: Vector3) -> Vector3: return Vector3(clampf(p.x,X0+80,X0+(NX-1)*CE-80),p.y,clampf(p.z,Z0+80,Z0+(NZ-1)*CE-80))
func ck(x: float, z: float) -> Vector2i: return Vector2i(floori((x-X0)/CH),floori((z-Z0)/CH))
# ---------------------------------------------------------------- loading
func build(rid: String) -> void:
	id = rid; geo = true; P = CFG["oran"].duplicate(); P.g = 0.75; P.sky = "day"; var D: String = DIR[rid]; M = JSON.parse_string(FileAccess.get_file_as_string(D+"meta.json")); lcv = LC.duplicate(); if id in ["annaba","algiers","guelma"]: lcv[0] = Color(0.37,0.40,0.26,0.20); lcv[10] = Color(0.33,0.39,0.23,0.28) # the humid coast is greener
	X0 = M.x0; pw = M.has("pw"); Z0 = M.z0; CE = M.cell; NX = int(M.nx); NZ = int(M.nz); NCX = int(M.ncx); NCZ = int(M.ncz); CH = CE*16; HI = 1.0/M.hs; scale_km = M.scale
	R = ([2,3,3,4] if M.scale == 1 else [1,1,1,1])[int(G.s.q)]; _env(); env.fog_density = 0.00016; if id == "algiers": air.az = 91.0 # light from behind when one drives in along the bay
	progress.emit(0.03); await get_tree().process_frame
	HB = unz(rd(D+"h.bin"),NX*NZ*2); CV = unz(rd(D+"cover.bin"),NX*NZ); progress.emit(0.12); await get_tree().process_frame
	var b := rd(D+"bld.bin"); BB = unz(b.slice(4),b.decode_s32(0)); bo = (NCX*NCZ+1)*4; b = rd(D+"roads.bin"); var raw := unz(b.slice(40),b.decode_s32(0)); var s := []; var o := 0
	for k in 9: var n := b.decode_s32(4+k*4); s.append(raw.slice(o,o+n)); o += n
	nodes = s[0].to_float32_array(); eab = s[1].to_int32_array(); eat = s[2]; enm = s[3].to_int32_array(); eof = s[4].to_int32_array(); ept = s[5].to_float32_array(); pofs = s[6].to_int32_array(); pcs = s[7].to_int32_array(); sig = s[8]; names = JSON.parse_string(FileAccess.get_file_as_string(D+"names.json")); progress.emit(0.2); await get_tree().process_frame
	net_ready(); dks.load_from(self,D+"deck.bin"); progress.emit(0.34); await get_tree().process_frame
	var J: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(D+"places.json")); cn = J.get("cn",[]); J_line = J.get("line",[])
	for p in J.p:
		if p[2] == "tree": var k := ck(p[3],p[4]); if not trees_at.has(k): trees_at[k] = []
		if p[2] == "tree": trees_at[ck(p[3],p[4])].append(Vector2(p[3],p[4]))
		else: places.append(p)
		if p[2] == "bus_stop": for e in 25: clr[_c4(p[3]+(e%5-2)*3.0,p[4]+(e/5-2)*3.0)] = 1
	for q in J.get("sign",[]): var k := ck(q[0],q[1]); if not signs.has(k): signs[k] = []
	for q in J.get("sign",[]): signs[ck(q[0],q[1])].append(q)
	if FileAccess.file_exists(D+"signs.json"): # nothing grows between a driver and a road sign
		for q in JSON.parse_string(FileAccess.get_file_as_string(D+"signs.json")):
			if q[0] in ["toll","police"]: continue
			for d in 7: for e in ([-2.0,0.0,2.0] if q[0] in ["dir","in","out"] else [0.0]): clr[_c4(q[1]+sin(q[3])*d*4.0+cos(q[3])*e,q[2]+cos(q[3])*d*4.0-sin(q[3])*e)] = 1
	_load_walls(D); tiles = rd(D+"tiles.bin"); tnx = tiles.decode_s32(0); tnz = tiles.decode_s32(4); tix = tiles.slice(8,8+tnx*tnz*8).to_int32_array(); tmpx = 2048.0 if M.scale == 1 else 8192.0; over = load(D+"map.webp"); local = Image.create(1024,1024,false,Image.FORMAT_RGB8); map_tex = ImageTexture.create_from_image(local); progress.emit(0.42); await get_tree().process_frame
	_mats(); _spawnpt(); progress.emit(0.48); await get_tree().process_frame
	sea = _mi(PlaneMesh.new(),false); sea.mesh.size = Vector2(60000,60000); sea.mesh.subdivide_depth = 8; sea.mesh.subdivide_width = 8; var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/sea2.gdshader"); sea.material_override = sm; sea.position = Vector3(0,0,0)
	if M.get("dry",0): var lm := StandardMaterial3D.new(); lm.albedo_color = Color(0.52,0.53,0.38); lm.roughness = 1.0; sea.material_override = lm; sea.position.y = 40.0; P.sea = false # inland: hazy land at the horizon
	far = MeshInstance3D.new(); far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(far); farb = MultiMeshInstance3D.new(); farb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(farb)
	Landmarks.build(self); shops = Shops.new(); add_child(shops); shops.build(self); depots = Depots.new(); add_child(depots); depots.build(self); await warm(spawn); progress.emit(1.0)
func warm(p: Vector3) -> void: # finish everything around a point before showing it
	tick(p); var n := maxi(1,jobs.size())
	while jobs.size() > 0 or done.size() > 0 or farjob >= 0: progress.emit(0.5+0.48*(1.0-float(jobs.size())/n)); tick(p,8); await get_tree().process_frame
func _spawnpt() -> void:
	var p := Vector3(990,0,-280) if id == "oran" else Landmarks.at2(M,3.06118,36.77494) if id == "algiers" else Landmarks.at2(M,6.6100,36.3640) if id == "constantine" else Landmarks.at2(M,7.7612,36.8986) if id == "annaba" else Landmarks.at2(M,7.4314,36.4655) if id == "guelma" else Vector3.ZERO
	if id == "dz":
		for q in places: if q[2] == "gate" and int(q[5]) == G.from: p = Vector3(q[3],0,q[4])
	if scale_km == 1 and G.from == 7: for q in gates(): p = q[0]; break
	var e := near_edge(p,400.0); spawn = p; if e.is_empty(): return
	var d: Vector2 = e.dir; var w: float = ew(e.e); var r := Vector2(-d.y,d.x)*(w*0.25 if eone(e.e) == 0 else 0.0); spawn = Vector3(e.p.x+r.x,0,e.p.y+r.y); spawn.y = ground(spawn.x,spawn.z); spawn_yaw = atan2(-d.x,-d.y); hill = Vector3(-1450,0,-400) if id == "oran" else Vector3(970,0,3000) if id == "algiers" else Vector3(-900,0,2300) if id == "guelma" else Vector3(-90,0,-1130)
func gates() -> Array: # [position, region index, name]
	if id == "dz": return places.filter(func(q): return q[2] == "gate").map(func(q): return [Vector3(q[3],terr(q[3],q[4]),q[4]),int(q[5]),[q[0],q[1],q[1]]])
	if gt.is_empty():
		for t in ([[Vector2(6500,11200)],[Vector2(-9000,11000)],[Vector2(12400,0)]] if id == "oran" else [[Vector2(18200,7600)],[Vector2(-10300,9500)],[Vector2(-10300,1500)]] if id == "algiers" else [[Vector2(-8717,6984)],[Vector2(10312,13558)],[Vector2(-5181,13731)]] if id == "annaba" else [[Vector2(3181,-7952)],[Vector2(8078,589)],[Vector2(-13583,5476)]] if id == "guelma" else [[Vector2(-9800,9300)],[Vector2(4300,-5900)],[Vector2(8900,11600)]]):
			var best := -1; var bd := 1e12
			for e in ecount(): if ecls(e) <= (2 if id == "guelma" else 1): var i := eof[e]; var d := Vector2(ept[2*i],ept[2*i+1]).distance_squared_to(t[0]); if d < bd: bd = d; best = i
			gt.append([Vector3(ept[2*best],terr(ept[2*best],ept[2*best+1]),ept[2*best+1]),7,["الطريق السريع نحو الولايات","Autoroute vers les wilayas","Highway to the wilayas"]])
	return gt
var keep := []; var gt := []; var J_line := []; var rlast := {}; var fuel := []
func pumps() -> Array: return fuel
func _mats() -> void:
	mdeck = StandardMaterial3D.new(); mdeck.vertex_color_use_as_albedo = true; mdeck.vertex_color_is_srgb = true; mdeck.roughness = 0.9; mdeck.disable_receive_shadows = true; mdeck.cull_mode = BaseMaterial3D.CULL_DISABLED
	mroad = ShaderMaterial.new(); mroad.shader = load("res://shaders/road2.gdshader"); mroad.set_shader_parameter("tex",load("res://tex/ph_asphalt.jpg")); mroad.set_shader_parameter("wear",load("res://tex/wear.png")); mroad.set_shader_parameter("pav",load("res://tex/ph_paver.jpg"))
	var im: Array[Image] = []
	for k in 18:
		var i: Image = load("res://tex/fac_%d.png"%k).get_image(); if i.is_compressed(): i.decompress()
		i.convert(Image.FORMAT_RGBA8); if int(G.s.q) == 0: i.resize(256,256)
		i.generate_mipmaps(); im.append(i)
	var ta := Texture2DArray.new(); ta.create_from_images(im); mbld = ShaderMaterial.new(); mbld.shader = load("res://shaders/bld.gdshader"); mbld.set_shader_parameter("fac",ta); mbld.set_shader_parameter("white",0.55 if id == "algiers" else 0.0)
	mland = ShaderMaterial.new(); mland.shader = load("res://shaders/land.gdshader"); for k in ["grass","sand","rock"]: mland.set_shader_parameter(k,load("res://tex/ph_%s.jpg"%k))
	mland.set_shader_parameter("pav",load("res://tex/ph_paver.jpg")); pal = date_mesh(); tre = tree_mesh(); cyp = tree_mesh(true); lam = lamp_mesh(); var b := ML.MB.new(); b.loft(Transform3D(),[[0,0.7,0.7],[1.3,0.7,0.7],[1.45,0.1,0.1]],8,Color.WHITE); tnk = b.commit(ArrayMesh.new(),ML.std("trim2",Color.WHITE,0.9))
	b = ML.MB.new(); b.bx(Vector3(0,0.35,0),Vector3(0.32,0.7,0.32),Color(0.60,0.58,0.54)); for x in [-0.1,0.1]: for z in [-0.1,0.1]: b.bx(Vector3(x,1.15,z),Vector3(0.035,0.95,0.035),Color(0.36,0.20,0.13))
	rbr = b.commit(ArrayMesh.new(),ML.std("trim2",Color.WHITE,0.9)); b = ML.MB.new(); b.bx(Vector3(0,0.5,0),Vector3(0.06,1.0,0.06),Color(0.4,0.4,0.42)); b.loft(Transform3D(Basis(Vector3.RIGHT,-0.95),Vector3(0,1.15,0)),[[0.0,0.05,0.05],[0.05,0.3,0.3],[0.16,0.52,0.52],[0.15,0.50,0.50],[0.02,0.05,0.05]],12,Color(0.80,0.80,0.77)); dsh = b.commit(ArrayMesh.new(),ML.std("trim2",Color.WHITE,0.9))
# ---------------------------------------------------------------- streaming
func tick(p: Vector3, maxn := 1) -> void:
	sea.position.x = snappedf(p.x,500); sea.position.z = snappedf(p.z,500); var c := ck(p.x,p.z)
	if c != cc:
		cc = c; for k in chunks.keys(): if maxi(absi(k.x-c.x),absi(k.y-c.y)) > R+1: _drop(k)
		var want := []
		for a in range(-R,R+1): for b in range(-R,R+1): want.append(Vector2i(a,b))
		want.sort_custom(func(x,y): return x.length_squared() < y.length_squared())
		for w in want:
			var k: Vector2i = c+w; if k.x < 0 or k.y < 0 or k.x >= NCX or k.y >= NCZ or chunks.has(k) or jobs.has(k): continue
			jobs[k] = WorkerThreadPool.add_task(_work.bind(k))
	for q in maxn:
		mtx.lock(); var r = done.pop_front() if done.size() > 0 else null; mtx.unlock(); if r == null: break
		if r.has("far"): WorkerThreadPool.wait_for_task_completion(farjob); farjob = -1; _farset(r); continue
		WorkerThreadPool.wait_for_task_completion(jobs[r.k]); jobs.erase(r.k); if maxi(absi(r.k.x-cc.x),absi(r.k.y-cc.y)) <= R+1: _attach(r)
	if farjob < 0 and Vector2(p.x,p.z).distance_to(farc) > CH*(1.25 if scale_km == 1 else 2.5): farc = Vector2(p.x,p.z); farjob = WorkerThreadPool.add_task(_farwork.bind(farc))
	var h := Vector2i(roundi((p.x-X0)/tmpx),roundi((p.z-Z0)/tmpx))
	if h != lo: lo = h; for a in 2: for b in 2: _tile(h.x-1+a,h.y-1+b,a,b)
	if h == lo and dirty: dirty = false; map_tex.update(local)
var dirty := false
func tile_img(i: int, j: int) -> Image:
	if i < 0 or j < 0 or i >= tnx or j >= tnz: return null
	var k := 2*(j*tnx+i); if tix[k+1] == 0: return null
	var o := 8+tnx*tnz*8+tix[k]; var im := Image.new(); im.load_webp_from_buffer(tiles.slice(o,o+tix[k+1])); im.convert(Image.FORMAT_RGB8); return im
func _tile(i: int, j: int, a: int, b: int) -> void:
	var im := tile_img(i,j); if im: local.blit_rect(im,Rect2i(0,0,512,512),Vector2i(a*512,b*512))
	else: local.fill_rect(Rect2i(a*512,b*512,512,512),Color8(122,178,214))
	dirty = true
func m2p(x: float, z: float) -> Vector2: return Vector2((x-X0-(lo.x-1)*tmpx)/(2*tmpx),(z-Z0-(lo.y-1)*tmpx)/(2*tmpx))
func map_span() -> float: return 2*tmpx
func _drop(k: Vector2i) -> void:
	var c: Dictionary = chunks[k]; c.n.queue_free(); chunks.erase(k)
	for q in c.ck: if ccells.has(q): ccells[q] = ccells[q].filter(func(e): return e[0] != k); if ccells[q].is_empty(): ccells.erase(q)
	for q in c.sk: if segs.has(q): segs[q] = segs[q].filter(func(e): return e[0] != k); if segs[q].is_empty(): segs.erase(q)
func _exit_tree() -> void:
	for k in jobs: WorkerThreadPool.wait_for_task_completion(jobs[k])
	if farjob >= 0: WorkerThreadPool.wait_for_task_completion(farjob)
func _arrmesh(b, mat: Material) -> ArrayMesh:
	var a := []; a.resize(Mesh.ARRAY_MAX); a[0] = b.v; a[1] = b.n; a[Mesh.ARRAY_COLOR] = b.c; a[Mesh.ARRAY_INDEX] = b.i
	if "u" in b and b.u.size() > 0: a[Mesh.ARRAY_TEX_UV] = b.u; a[Mesh.ARRAY_TEX_UV2] = b.u2
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a); m.surface_set_material(0,mat); return m
func _attach(r: Dictionary) -> void:
	var n := Node3D.new(); n.position = r.o; add_child(n)
	for e in [[r.land,mland,false],[r.road,mroad,false],[r.bld,mbld,true],[r.deck,mdeck,true]]:
		if e[0].v.is_empty(): continue
		var m := MeshInstance3D.new(); m.mesh = _arrmesh(e[0],e[1]); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if e[2] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(m)
	var vis: float = [150.0,260.0,420.0,700.0][int(G.s.q)]
	for q in PROPS:
		if r[q].is_empty(): continue
		var pm := MultiMesh.new(); pm.transform_format = MultiMesh.TRANSFORM_3D; pm.mesh = prop(q); pm.instance_count = r[q].size(); for k in r[q].size(): pm.set_instance_transform(k,r[q][k])
		var pi := MultiMeshInstance3D.new(); pi.multimesh = pm; pi.visibility_range_end = [70.0,110.0,160.0,260.0][int(G.s.q)]+CH*0.7; pi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if q == "cafe" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(pi)
	for e in [[r.palm,pal,vis],[r.tree,tre,vis*1.7],[r.cyp,cyp,vis*1.7],[r.lamp,lam,vis],[r.tank,tnk,vis],[r.rebar,rbr,vis*0.8],[r.dish,dsh,vis*0.7]]:
		if e[0].is_empty(): continue
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = e[1]; mm.instance_count = e[0].size(); for k in e[0].size(): mm.set_instance_transform(k,e[0][k])
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.visibility_range_end = e[2]+CH*0.7; if e[1] != tre and e[1] != pal: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(mi)
	if r.has("occ") and r.occ[1].size() > 0 and scale_km == 1: var oc := ArrayOccluder3D.new(); oc.set_arrays(r.occ[0],r.occ[1]); var oin := OccluderInstance3D.new(); oin.occluder = oc; n.add_child(oin) # long walls hide what stands behind them
	for q in r.mosque: n.add_child(Landmarks.minaret(q))
	for q in signs.get(r.k,[]): n.add_child(_sign(q,r.o))
	for q in wgate.get(r.k,[]): n.add_child(_gate(q,r.o))
	for q in r.sigs: n.add_child(_light(q,r.o))
	var ks := []; for k in r.cells: ks.append(k); if not ccells.has(k): ccells[k] = []
	for k in r.cells: for q in r.cells[k]: ccells[k].append([r.k,q])
	for k in r.segs: if not segs.has(k): segs[k] = []
	for k in r.segs: for q in r.segs[k]: segs[k].append([r.k,q])
	chunks[r.k] = {"n":n,"ck":ks,"sk":r.segs.keys(),"park":r.park}; streamed.emit(r.k,r.park)
signal streamed(k: Vector2i, park: Array)
# ---------------------------------------------------------------- worker: one chunk
class RB2:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedVector2Array(); var u2 := PackedVector2Array(); var c := PackedColorArray(); var i := PackedInt32Array()
	func q4(a: Vector3, b: Vector3, cc: Vector3, d: Vector3, nn: Vector3, col: Color, ua: Vector2, ub: Vector2, l: float, sd: float) -> void: # a b bottom, cc d top
		var k := v.size(); v.append(a); v.append(b); v.append(cc); v.append(d); for q in 4: n.append(nn); c.append(col); u2.append(Vector2(l,sd))
		u.append(ua); u.append(Vector2(ub.x,ua.y)); u.append(ub); u.append(Vector2(ua.x,ub.y)); i.append_array([k,k+2,k+1,k,k+3,k+2])
var lcv := []
const LC := [Color(0.40,0.37,0.31,0.03),Color(0.37,0.355,0.33,0.0),Color(0.31,0.36,0.23,0.33),Color(0.47,0.47,0.34,0.22),Color(0.60,0.55,0.44,0.0),Color(0.37,0.42,0.28,0.28),Color(0.50,0.45,0.38,0.66),Color(0.42,0.42,0.41,0.97),Color(0.62,0.62,0.60,0.02),Color(0.36,0.44,0.25,0.29),Color(0.46,0.47,0.30,0.22),Color(0.53,0.49,0.38,0.0),Color(0.41,0.40,0.385,0.93)]
const TINT := [[Color(1,0.98,0.94),Color(1,0.93,0.82),Color(0.98,0.88,0.80),Color(0.92,0.94,0.96),Color(1,0.96,0.84),Color(0.96,0.86,0.72)],[Color(1,1,0.98),Color(1,0.96,0.86),Color(0.98,0.92,0.80),Color(1,0.98,0.92)],[Color(1,0.98,0.95),Color(0.98,0.92,0.84),Color(0.92,0.95,0.98),Color(1,0.90,0.80)],[Color(1,1,1),Color(0.94,0.96,1),Color(1,0.97,0.92)],[Color(1,1,1),Color(0.86,0.92,1),Color(1,0.92,0.82)],[Color(1,1,1)],[Color(1,1,1),Color(1,0.94,0.86)],[Color(1,1,1),Color(1,0.95,0.9)],[Color(1,1,1)],[Color(0.95,0.95,0.95)],[Color(1,1,1),Color(0.92,0.90,0.88),Color(1,0.94,0.88)],[Color(1,1,1),Color(0.90,0.96,1),Color(1,0.90,0.84),Color(0.94,1,0.90),Color(1,1,0.90),Color(0.92,0.90,0.90)],[Color(1,1,1),Color(0.98,0.95,0.90)],[Color(0.88,0.87,0.85),Color(0.88,0.84,0.77),Color(0.83,0.86,0.88)]]
const LAY := [0,1,2,3,4,5,6,7,7,7,12,13,14,15]
func _h(x: float, z: float) -> float: var q := sin(x*12.9898+z*78.233)*43758.5453; return q-floorf(q)
func _work(k: Vector2i) -> void:
	var r := _chunk(k); mtx.lock(); done.append(r); mtx.unlock()
func _chunk(k: Vector2i) -> Dictionary:
	var o := Vector3(X0+(k.x+0.5)*CH,0,Z0+(k.y+0.5)*CH); var land := RB2.new(); var i0 := k.x*16; var j0 := k.y*16
	for j in 17:
		for i in 17:
			var h := hv(i0+i,j0+j); land.v.append(Vector3(X0+(i0+i)*CE-o.x,h,Z0+(j0+j)*CE-o.z)); land.n.append(Vector3(hv(i0+i-1,j0+j)-hv(i0+i+1,j0+j),2*CE,hv(i0+i,j0+j-1)-hv(i0+i,j0+j+1)).normalized()); land.c.append(lcv[CV[clampi(j0+j,0,NZ-1)*NX+clampi(i0+i,0,NX-1)]])
	for j in 16: for i in 16: var a := j*17+i; land.i.append_array([a,a+1,a+17,a+1,a+18,a+17])
	var out := {"k":k,"o":o,"land":land,"palm":[],"tree":[],"cyp":[],"lamp":[],"tank":[],"rebar":[],"dish":[],"mosque":[],"sigs":[],"cells":{},"segs":{},"park":[],"cand":[],"cafe":[],"bench":[],"bin":[],"trash":[],"planter":[],"works":[]}; _rds(k,o,out); _blds(k,o,out); _walls(k,o,out); _green(k,o,out)
	for q in out.cand: _prop(out,o,q[0],q[1],q[2],q[3])
	return out
func _circ(out: Dictionary, x: float, z: float, r: float) -> void:
	var q := Vector2i(floori(x/24),floori(z/24)); if not out.cells.has(q): out.cells[q] = []
	out.cells[q].append(Vector3(x,z,r))
func _fit(P2: PackedVector2Array, hw: float) -> PackedVector2Array: # extra rows only where the relief bends under the road
	var out := PackedVector2Array(); if P2.is_empty(): return out
	for q in P2.size()-1:
		var a := P2[q]; var z := P2[q+1]; var d := z-a; var l := d.length(); var r := Vector2(-d.y,d.x)/maxf(l,0.01)*hw; var m := 1; var bad := l > 2.5
		while bad and l/m > 1.8:
			bad = false
			for i in m:
				for e in [-1.0,0.0,1.0]:
					var u: Vector2 = a+d*(float(i)/m)+r*e; var w: Vector2 = a+d*(float(i+1)/m)+r*e; var h0 := terr(u.x,u.y); var h1 := terr(w.x,w.y)
					for t in [0.33,0.67]: var c: Vector2 = u.lerp(w,t); if absf(terr(c.x,c.y)-lerpf(h0,h1,t)) > 0.06: bad = true
				if bad: break
			if bad: m += 1
		for i in m: out.append(a+d*(float(i)/m))
	out.append(P2[P2.size()-1]); return out
func _strip(b: RB2, o: Vector3, P2: PackedVector2Array, hw: float, col: Color, y: float, m0: float, m1: float, L: float, l0 := 0.0, de := -1) -> void: # de: raised road, its heights are added
	P2 = _fit(P2,hw); var s := l0; var n := P2.size(); var k0 := b.v.size(); var st := 5 if hw > 6 else 3 if hw > 2.6 else 2
	for q in n:
		var d := (P2[mini(q+1,n-1)]-P2[maxi(q-1,0)]).normalized(); var w := hw
		if q > 0 and q < n-1: var d1 := (P2[q]-P2[q-1]).normalized(); w = hw/maxf(0.6,absf(d.dot(d1)))
		var rr := Vector2(-d.y,d.x); if q > 0: s += P2[q].distance_to(P2[q-1])
		var mk := clampf(minf((s-m0)/3.0 if m0 > 0 else 1.0,(L-m1-s)/3.0 if m1 > 0 else 1.0),0,1)
		for e in st: var f := lerpf(1.0,-1.0,float(e)/(st-1)); var p := P2[q]+rr*w*f; b.v.append(Vector3(p.x-o.x,terr(p.x,p.y)+y+(dks.off(de,s,p) if de >= 0 else 0.0),p.y-o.z)); b.n.append(Vector3.UP); b.u.append(Vector2(hw*f,fmod(s,4000.0))); b.u2.append(Vector2(hw,0)); b.c.append(Color(col.r*mk,col.g,col.b))
	for q in n-1: for e in st-1: var a := k0+q*st+e; b.i.append_array([a,a+1,a+st,a+1,a+st+1,a+st])
func _disc(b: RB2, o: Vector3, p: Vector2, r: float, col: Color, y: float, ab := 0.0) -> void: # ab: real altitude of a bridge
	var k := b.v.size(); b.v.append(Vector3(p.x-o.x,(ab if ab > 0.0 else terr(p.x,p.y))+y,p.y-o.z)); b.u.append(Vector2.ZERO)
	for q in 12: var a := TAU*q/12.0; var c := p+Vector2(cos(a),sin(a))*r; b.v.append(Vector3(c.x-o.x,(maxf(ab,terr(c.x,c.y)) if ab > 0.0 else terr(c.x,c.y))+y,c.y-o.z)); b.u.append(Vector2(cos(a),sin(a))*r)
	for q in 13: b.n.append(Vector3.UP); b.u2.append(Vector2(99,0)); b.c.append(col)
	for q in 12: b.i.append_array([k,k+1+q,k+1+(q+1)%12])
func _rds(k: Vector2i, o: Vector3, out: Dictionary) -> void:
	var b := RB2.new(); out.road = b; out.deck = RB2.new(); var ci := k.y*NCX+k.x; var seen := {}; var row := []; var stp := maxf(7.0,CE*0.4)
	for c in range(pofs[ci],pofs[ci+1]):
		var e := pcs[3*c]; var a := eof[e]+pcs[3*c+1]; var z := eof[e]+pcs[3*c+2]; var cl := ecls(e); var hw := ew(e)*0.5; var sd := eat[4*e+2]*0.1; var one := eone(e); var P2 := PackedVector2Array(); var l0 := 0.0; for q in range(eof[e],a): l0 += Vector2(ept[2*q],ept[2*q+1]).distance_to(Vector2(ept[2*q+2],ept[2*q+3]))
		for q in range(a,z):
			var p := Vector2(ept[2*q],ept[2*q+1]); var p1 := Vector2(ept[2*q+2],ept[2*q+3]); var n := maxi(1,ceili(p.distance_to(p1)/stp)); for t in n: P2.append(p.lerp(p1,float(t)/n))
			var x0 := floori((minf(p.x,p1.x)-hw-2)/32); var x1 := floori((maxf(p.x,p1.x)+hw+2)/32); var z0 := floori((minf(p.y,p1.y)-hw-2)/32); var z1 := floori((maxf(p.y,p1.y)+hw+2)/32)
			for u in range(x0,x1+1):
				for w in range(z0,z1+1):
					var kk := Vector2i(u,w); var ce2 := Vector2(u*32+16,w*32+16); if ce2.distance_to(Geometry2D.get_closest_point_to_segment(ce2,p,p1)) > hw+26: continue
					if not out.segs.has(kk): out.segs[kk] = []
					out.segs[kk].append([p,p1,hw,e])
		P2.append(Vector2(ept[2*z],ept[2*z+1])); var L := elen[e]; var A := eab[2*e]; var B := eab[2*e+1]; var j0 := jr[A]*0.0+(jr[A]+1.5 if deg[A] > 2 else 0.0); var j1 := jr[B]+1.5 if deg[B] > 2 else 0.0; var ty := 1.0 if cl == 7 else 0.5 if edual(e) else 0.25 if one else 0.0; var mk := 1.0 if cl < 5 or cl == 9 else 0.0; var rank := 0.9 if cl == 9 else 0.8-cl*0.07
		var de := e if dks.ad.has(e) else -1
		if sd > 0.7: _strip(b,o,P2,hw+sd,Color(0,0.75,0.0),0.02,0,0,L,l0,de)
		_strip(b,o,P2,hw,Color(mk,ty,rank),0.03+rank*0.03,j0,j1,L,l0,de)
		for q in [A,B]:
			if seen.has(q): continue
			var p := Vector2(nodes[2*q],nodes[2*q+1]); if ck(p.x,p.y) != k: continue
			var ab: float = dks.nh.get(q,0.0); var dn: float = dks.nd[q] if dks.nd.size() and ab <= 0.0 else 0.0
			seen[q] = 1; if deg[q] > 1 and cl != 7: _disc(b,o,p,jr[q],Color(0,0,0.95),0.062+dn,ab); if sd > 0.7: _disc(b,o,p,jr[q]+sd,Color(0,0.75,0.0),0.02+dn,ab)
			if sig[q] == 1: out.sigs.append(q)
		# zebra near junctions, lamps, palms, parked cars
		var town := cl >= 1 and cl <= 5 and sd > 0.7; var s := l0
		for q in P2.size()-1:
			var p := P2[q]; var d := P2[q+1]-p; var dl := d.length(); if dl < 0.01: continue
			d /= dl; var rr := Vector2(-d.y,d.x); var m := s+dl; var du := dks.off(e,s,p) if de >= 0 else 0.0
			if town and cl <= 4 and s <= j0+1.0 and m > j0+1.0 and j0 > 0 and L > 40: var c0 := p+d*(j0+1.0-s); var kk := b.v.size(); _strip(b,o,PackedVector2Array([c0,c0+d*2.6]),hw,Color(1,0,1.0),0.066,0,0,L,j0+1.0,de); for t in range(kk,b.v.size()): b.u2[t].y = 1.0
			if s > j0+4 and s < L-j1-6:
				var pitch := 32.0 if cl <= 3 else 60.0 if cl == 9 else 46.0
				if (cl <= 3 or cl == 9 or town and (cl == 4 or hw > 2.4)) and floori(s/pitch) != floori(m/pitch):
					var sgs := [1.0,-1.0] if hw > 5.5 or cl == 9 else [1.0 if floori(m/pitch)%2 else -1.0]
					for sg in sgs: var c0: Vector2 = p+rr*(hw+minf(maxf(sd-0.4,0.6),1.4))*sg; var ax: Vector2 = -rr*sg; var dl0 := dks.off(e,s,c0) if de >= 0 else 0.0; if dks.at(c0.x,c0.y,9999.0) < dl0+0.8: row.append(["lamp",Transform3D(Basis(Vector3.UP,atan2(ax.x,ax.y)),Vector3(c0.x-o.x,terr(c0.x,c0.y)+dl0,c0.y-o.z)),c0,0.18 if du < 0.5 else 0.0,e])
				elif du < 0.3 and town and cl <= 4 and floori((s+14)/18.0) != floori((m+14)/18.0) and _h(p.x,p.y) < (0.75 if cl < 4 else 0.35):
					for sg in ([1.0,-1.0] if sd >= 1.6 else []): var c0: Vector2 = p+rr*(hw+sd-0.5)*sg; if dks.at(c0.x,c0.y,9999.0) < 0.3: row.append(["palm" if cl < 4 else "tree",Transform3D(Basis(Vector3.UP,p.x).scaled(Vector3.ONE*(0.75+0.3*_h(p.y,p.x))),Vector3(c0.x-o.x,terr(c0.x,c0.y),c0.y-o.z)),c0,0.3,e])
				if du < 0.3 and town and cl <= 5 and sd >= 1.2 and floori((s+5)/23.0) != floori((m+5)/23.0): out.cand.append([p+rr*(hw+sd-0.75)*(1.0 if _h(p.y*1.7,p.x) < 0.5 else -1.0),atan2(d.x,d.y)+PI*0.5,_h(p.x*1.3,p.y*0.7),cl])
				if du < 0.3 and cl >= 4 and cl <= 5 and hw > 2.9 and one == 0 and floori(s/9.0) != floori(m/9.0) and _h(p.y,p.x) < (0.26 if sd >= 1.6 else 0.08): var c0 := p+rr*(hw+0.4 if sd >= 1.6 else hw-1.0); out.park.append([Vector3(c0.x,terr(c0.x,c0.y)+0.03,c0.y),atan2(-d.x,-d.y)])
			s = m
	_rails(k,o,out,ci)
	for q in row:
		if q[0] != "lamp" and clr.has(_c4(q[2].x,q[2].y)): continue
		if _onroad(q[2],q[4],out,0.4): continue
		out[q[0]].append(q[1]); if q[3] > 0: _circ(out,q[2].x,q[2].y,q[3])
	if dks.cells.is_empty(): return
	var near := []
	for c in range(pofs[ci],pofs[ci+1]): var e := pcs[3*c]; for q in range(eof[e]+pcs[3*c+1],eof[e]+pcs[3*c+2]): near.append([Vector2(ept[2*q],ept[2*q+1]),Vector2(ept[2*q+2],ept[2*q+3]),ew(e)*0.5,e])
	for c in range(pofs[ci],pofs[ci+1]):
		var e := pcs[3*c]; if not dks.ad.has(e): continue
		var a := eof[e]+pcs[3*c+1]; var z := eof[e]+pcs[3*c+2]; var P2 := PackedVector2Array(); for q in range(a,z+1): P2.append(Vector2(ept[2*q],ept[2*q+1]))
		dks.build(out.deck,out,o,e,_fit(P2,dks.wid(e)),dks.ad[e][0][a-eof[e]],near)
func _rails(k: Vector2i, o: Vector3, out: Dictionary, ci: int) -> void: # steel rails along both sides of a motorway, open wherever another road joins or comes close
	var b: RB2 = out.deck; var c := Color(0.74,0.76,0.78)
	for cc in range(pofs[ci],pofs[ci+1]):
		var e := pcs[3*cc]; if ecls(e) != 0 or ew(e) < 7.5 or dks.ad.has(e): continue
		var a := eof[e]+pcs[3*cc+1]; var z := eof[e]+pcs[3*cc+2]; var s := 0.0; for q in range(eof[e],a): s += Vector2(ept[2*q],ept[2*q+1]).distance_to(Vector2(ept[2*q+2],ept[2*q+3]))
		var hw := ew(e)*0.5+0.9; var pts := PackedVector2Array()
		for q in range(a,z): var p := Vector2(ept[2*q],ept[2*q+1]); var p1 := Vector2(ept[2*q+2],ept[2*q+3]); var n := maxi(1,ceili(p.distance_to(p1)/8.0)); for t in n: pts.append(p.lerp(p1,float(t)/n))
		pts.append(Vector2(ept[2*z],ept[2*z+1])); var nq := pts.size(); var nr := PackedVector2Array(); for q in nq: var d := (pts[mini(q+1,nq-1)]-pts[maxi(q-1,0)]).normalized(); nr.append(Vector2(-d.y,d.x))
		for q in nq-1:
			var l := pts[q].distance_to(pts[q+1]); var mid := s+l*0.5; s += l; if mid < 26.0 or mid > elen[e]-26.0: continue
			for sg in [1.0,-1.0]:
				var A: Vector2 = pts[q]+nr[q]*hw*sg; var B: Vector2 = pts[q+1]+nr[q+1]*hw*sg; if _onroad(A,e,out,1.6) or _onroad(B,e,out,1.6) or clr.has(_c4(A.x,A.y)) or clr.has(_c4(B.x,B.y)) or dks.at(A.x,A.y,9999.0) > 0.3: continue
				var P0 := Vector3(A.x-o.x,terr(A.x,A.y),A.y-o.z); var P1 := Vector3(B.x-o.x,terr(B.x,B.y),B.y-o.z); var nn := Vector3(-nr[q].x*sg,0.25,-nr[q].y*sg).normalized()
				for h in [[0.44,0.58,0.92],[0.60,0.76,1.0]]: b.q4(P0+Vector3.UP*h[0],P1+Vector3.UP*h[0],P1+Vector3.UP*h[1],P0+Vector3.UP*h[1],nn,Color(c.r*h[2],c.g*h[2],c.b*h[2]),Vector2.ZERO,Vector2.ONE,0,0)
				for t in [0.0,0.5]: var x := P0.lerp(P1,t); var dr := (P1-P0).normalized()*0.06; b.q4(x-dr-Vector3.UP*0.3,x+dr-Vector3.UP*0.3,x+dr+Vector3.UP*0.72,x-dr+Vector3.UP*0.72,nn,Color(0.46,0.47,0.49),Vector2.ZERO,Vector2.ONE,0,0)
				var w := wall_poly([A,B]); var gs := {}; for x in [A,B,(A+B)*0.5]: gs[Vector2i(floori(x.x/24),floori(x.y/24))] = 1
				for g in gs: if not out.cells.has(g): out.cells[g] = []
				for g in gs: out.cells[g].append(w)
func _onroad(p: Vector2, me: int, out: Dictionary, m: float) -> bool: # another carriageway runs here, also one of the next chunk
	for s in out.segs.get(Vector2i(floori(p.x/32),floori(p.y/32)),[]): if s[3] != me and p.distance_to(Geometry2D.get_closest_point_to_segment(p,s[0],s[1])) < s[2]+m: return true
	var k: Vector2i = out.k; var seen := {k:1}
	for d in [Vector2(14,14),Vector2(-14,14),Vector2(14,-14),Vector2(-14,-14)]:
		var c := ck(p.x+d.x,p.y+d.y); if seen.has(c) or c.x < 0 or c.y < 0 or c.x >= NCX or c.y >= NCZ: continue
		seen[c] = 1; var ci := c.y*NCX+c.x
		for q in range(pofs[ci],pofs[ci+1]):
			var e := pcs[3*q]; if e == me: continue
			for i in range(eof[e]+pcs[3*q+1],eof[e]+pcs[3*q+2]): if p.distance_to(Geometry2D.get_closest_point_to_segment(p,Vector2(ept[2*i],ept[2*i+1]),Vector2(ept[2*i+2],ept[2*i+3]))) < ew(e)*0.5+m: return true
	return false
var pw := false
func _blds(k: Vector2i, o: Vector3, out: Dictionary) -> void:
	var ov := PackedVector3Array(); var ox := PackedInt32Array(); var b := RB2.new(); out.bld = b; var ci := k.y*NCX+k.x; var at := bo+BB.decode_s32(4*ci); var en := bo+BB.decode_s32(4*ci+4)
	while at < en:
		var st := BB[at]; var n := BB[at+1]; var h := BB.decode_u16(at+2)*0.1; at += 4; var q := PackedVector2Array(); var c := Vector2.ZERO; var g0 := 1e9; var g1 := -1e9; var hid := PackedByteArray()
		for t in n: hid.append(BB[at]&1 if pw else 0); var p := Vector2(BB.decode_s16(at)*0.1+o.x,BB.decode_s16(at+2)*0.1+o.z); at += 4; q.append(p); c += p; var y := terr(p.x,p.y); g0 = minf(g0,y); g1 = maxf(g1,y)
		c /= n; var bad := false; for s in skipb: if c.distance_to(Vector2(s.x,s.y)) < s.z: bad = true
		if bad: continue
		var shop := st >= 128; st &= 127; var sd := _h(c.x,c.y); var tl: Array = TINT[st]; var tc: Color = tl[int(sd*tl.size())]*(0.88+0.12*_h(c.y,c.x)); var top := g1+h; var y0 := g0-1.0; var ba := g1; var la := float(LAY[st]); var lt := 0; var x0 := 1e9; var x1 := -1e9; var z0 := 1e9; var z1 := -1e9
		for t in n:
			var p := q[t]; var p1 := q[(t+1)%n]; var d := p1-p; var L := d.length(); x0 = minf(x0,p.x); x1 = maxf(x1,p.x); z0 = minf(z0,p.y); z1 = maxf(z1,p.y); if L < 0.2: continue
			var nn := Vector3(d.y,0,-d.x)/L; var A := Vector3(p.x-o.x,0,p.y-o.z); var B := Vector3(p1.x-o.x,0,p1.y-o.z); var bays := maxf(1.0,roundf(L/3.4)); if L < 2.2: bays = 0.12
			var u0 := 0.0 if L >= 2.2 else 0.01; var yb := y0; var up := Vector3.UP; var pt := 0.75 if st != 4 else 0.0; var off := 0.7 if shop else 0.0
			if hid[t]: pass
			elif shop and L > 3.2: var ns := maxf(1.0,roundf(L/5.0)); var rw := float(int(sd*977+t)%2)*0.5; var us := float(int(sd*331+t*3)%2)*0.5; b.q4(B+up*y0,A+up*y0,A+up*(ba+3.9),B+up*(ba+3.9),nn,Color.WHITE,Vector2(us,rw+0.5+(ba-y0-0.0)*0.0),Vector2(us+ns*0.5,rw+0.004),8.0+float(int(sd*71+t)%3),sd); yb = ba+3.9; lt = 1
			elif st in [10,11] and L > 3.2 and h > 3.5: var ns := maxf(1.0,roundf(L/4.2)); var rw := float(int(sd*977+t)%2)*0.5; var us := float(int(sd*331+t*3)%2)*0.5; b.q4(B+up*y0,A+up*y0,A+up*(ba+3.2),B+up*(ba+3.2),nn,tc,Vector2(us,rw+0.5),Vector2(us+ns*0.5,rw+0.004),16.0,sd); yb = ba+3.2; lt = 1
			if not hid[t]: b.q4(B+up*yb,A+up*yb,A+up*(top+pt),B+up*(top+pt),nn,tc,Vector2(u0,-(yb-ba-off)/6.4),Vector2(u0+bays*0.5,-(top+pt-ba-off)/6.4),la,sd*40.0)
			if L > 7.0 and h > 7.0 and not hid[t]: var oi := ov.size(); var ins := nn*0.4; ov.append_array([A-ins+up*y0,B-ins+up*y0,B-ins+up*(top-0.5),A-ins+up*(top-0.5)]); ox.append_array([oi,oi+1,oi+2,oi,oi+2,oi+3])
			for u in range(floori(minf(p.x,p1.x)/24),floori(maxf(p.x,p1.x)/24)+1):
				for w in range(floori(minf(p.y,p1.y)/24),floori(maxf(p.y,p1.y)/24)+1):
					var kk := Vector2i(u,w); if not out.cells.has(kk): out.cells[kk] = []
					var cl: Array = out.cells[kk]; if cl.is_empty() or not is_same(cl[-1],q): cl.append(q)
		var ix := Geometry2D.triangulate_polygon(q); var k0 := b.v.size()
		for p in q: b.v.append(Vector3(p.x-o.x,top,p.y-o.z)); b.n.append(Vector3.UP); b.c.append(tc.lerp(Color(0.9,0.82,0.76),0.5) if st in [1,6] else Color(0.90,0.89,0.86).lerp(tc,0.3)); b.u.append(p*0.09); b.u2.append(Vector2(11 if st in [1,6] else 17,0))
		for t in range(0,ix.size(),3): b.i.append_array([k0+ix[t],k0+ix[t+1],k0+ix[t+2]])
		if st == 10 and h > 5.0: # the steel of the next floor stands on the columns
			for t in mini(n,6): var pc2 := q[t].lerp(c,0.10); out.rebar.append(Transform3D(Basis(Vector3.UP,sd*7.0),Vector3(pc2.x-o.x,top,pc2.y-o.z)))
		if st in [2,10,11] and sd < 0.6 and Geometry2D.is_point_in_polygon(c+Vector2(1.5,0.8),q): out.dish.append(Transform3D(Basis(Vector3.UP,2.6+sd*0.6),Vector3(c.x+1.5-o.x,top,c.y+0.8-o.z)))
		if st in [0,1,2,6,10,11] and sd > 0.35 and x1-x0 > 6 and z1-z0 > 6 and Geometry2D.is_point_in_polygon(c,q): out.tank.append(Transform3D(Basis(),Vector3(c.x-o.x,top,c.y-o.z)))
		if st == 5 and Geometry2D.is_point_in_polygon(c,q): out.mosque.append([Vector3(c.x-o.x,top,c.y-o.z),minf(x1-x0,z1-z0),Vector3(q[0].x-o.x,ba,q[0].y-o.z)])
	out.occ = [ov,ox]
var walls := {}; var wgate := {}
const WH := [2.3,2.5,3.2,1.7]
func _load_walls(D: String) -> void: # real enclosures of schools, hospitals, stadiums and cemeteries, in pieces per map square
	if not FileAccess.file_exists(D+"walls.json"): return
	for w in JSON.parse_string(FileAccess.get_file_as_string(D+"walls.json")):
		for l in w[4]:
			for q in range(1,l.size()):
				var a := Vector2(l[q-1][0],l[q-1][1]); var b := Vector2(l[q][0],l[q][1]); var n := maxi(1,ceili(a.distance_to(b)/24.0))
				for t in n: var p := a.lerp(b,float(t)/n); var p1 := a.lerp(b,float(t+1)/n); var k := ck((p.x+p1.x)*0.5,(p.y+p1.y)*0.5); if not walls.has(k): walls[k] = []
				for t in n: var p := a.lerp(b,float(t)/n); var p1 := a.lerp(b,float(t+1)/n); walls[ck((p.x+p1.x)*0.5,(p.y+p1.y)*0.5)].append([p,p1,int(w[0])])
		if w[3].size() == 3 and (w[1] != "" or w[2] != ""): var k := ck(w[3][0],w[3][1]); if not wgate.has(k): wgate[k] = []
		if w[3].size() == 3 and (w[1] != "" or w[2] != ""): wgate[ck(w[3][0],w[3][1])].append(w)
static func wall_poly(w: Array) -> PackedVector2Array: var d: Vector2 = (w[1]-w[0]).normalized(); var r := Vector2(-d.y,d.x)*0.13; return PackedVector2Array([w[0]+r,w[1]+r,w[1]-r,w[0]-r])
func _walls(k: Vector2i, o: Vector3, out: Dictionary) -> void:
	var b: RB2 = out.deck
	for w in walls.get(k,[]):
		var q := wall_poly(w); var h: float = WH[w[2]]; var ga := terr(w[0].x,w[0].y); var gb := terr(w[1].x,w[1].y); var c: Color = [Color(0.93,0.87,0.72),Color(0.90,0.92,0.92),Color(0.86,0.86,0.84),Color(0.92,0.92,0.90)][w[2]]
		for s in [[0,1,ga,gb],[2,3,gb,ga]]:
			var A: Vector2 = q[s[0]]; var B: Vector2 = q[s[1]]; var nn := Vector3(A.y-B.y,0,B.x-A.x).normalized()*(1.0 if s[0] == 0 else 1.0); var P0 := Vector3(A.x-o.x,s[2],A.y-o.z); var P1 := Vector3(B.x-o.x,s[3],B.y-o.z); var up := Vector3.UP
			b.q4(P0-up*0.5,P1-up*0.5,P1+up*0.7,P0+up*0.7,nn,c*Color(0.72,0.62,0.55),Vector2.ZERO,Vector2.ONE,0,0); b.q4(P0+up*0.7,P1+up*0.7,P1+up*h,P0+up*h,nn,c,Vector2.ZERO,Vector2.ONE,0,0)
		b.q4(Vector3(q[0].x-o.x,ga+h,q[0].y-o.z),Vector3(q[1].x-o.x,gb+h,q[1].y-o.z),Vector3(q[2].x-o.x,gb+h,q[2].y-o.z),Vector3(q[3].x-o.x,ga+h,q[3].y-o.z),Vector3.UP,c*0.8,Vector2.ZERO,Vector2.ONE,0,0)
		for u in range(floori(minf(w[0].x,w[1].x)/24),floori(maxf(w[0].x,w[1].x)/24)+1): for v in range(floori(minf(w[0].y,w[1].y)/24),floori(maxf(w[0].y,w[1].y)/24)+1):
			var kk := Vector2i(u,v); if not out.cells.has(kk): out.cells[kk] = []
			out.cells[kk].append(q)
func _gate(w: Array, o: Vector3) -> Node3D: # posts, lintel and the real name of the place
	var n := Node3D.new(); n.position = Vector3(w[3][0]-o.x,terr(w[3][0],w[3][1]),w[3][1]-o.z); n.rotation.y = -float(w[3][2]); var b := ML.MB.new(); var c := Color(0.86,0.80,0.66)
	for s in [-3.7,3.7]: b.bx(Vector3(s,1.9,0),Vector3(0.6,4.4,0.6),c)
	b.bx(Vector3(0,4.0,0),Vector3(8.0,1.1,0.4),[Color(0.02,0.30,0.55),Color(0.06,0.45,0.36),Color(0.05,0.42,0.20),Color(0.30,0.32,0.34)][int(w[0])]); var m := MeshInstance3D.new(); m.mesh = b.commit(ArrayMesh.new(),ML.std("trim2",Color.WHITE,0.9)); m.visibility_range_end = 300; n.add_child(m)
	for s in [0.0,PI]: for t in [[w[1],0.24,40],[w[2],-0.24 if w[1] != "" else 0.0,30]]:
		if t[0] == "": continue
		var l := Label3D.new(); l.text = str(t[0]).left(46); l.font = UI.font(); l.font_size = t[2]; l.pixel_size = minf(0.0125,7.4/(maxf(8.0,l.text.length())*t[2]*0.52)); l.outline_size = 0; l.position = Vector3(0,4.0+t[1],0.21).rotated(Vector3.UP,s); l.rotation.y = s; l.visibility_range_end = 120; n.add_child(l)
	return n
static func _c4(x: float, z: float) -> Vector2i: return Vector2i(roundi(x/3.0),roundi(z/3.0))
func _green(k: Vector2i, o: Vector3, out: Dictionary) -> void:
	for p in trees_at.get(k,[]): if _free(out,p): out["palm" if _h(p.x,p.y) < 0.4 or P.g == 0 else "tree"].append(Transform3D(Basis(Vector3.UP,p.x),Vector3(p.x-o.x,terr(p.x,p.y),p.y-o.z))); _circ(out,p.x,p.y,0.35)
	var n := 11 if scale_km == 1 else 22
	for i in n:
		for j in n:
			var p := Vector2(o.x-CH/2+(i+_h(i+k.x*3.1,j+k.y*1.7))*CH/n,o.z-CH/2+(j+_h(j+k.x*5.3,i+k.y*2.9))*CH/n); var cv := cover(p.x,p.y); var r := _h(p.x*0.37,p.y*0.73); var pr: float = [0.03,0.02,0.85,0.16,0.004,0.30,0.05,0,0,0,0.25,0,0.012][cv]; if r > pr or clr.has(_c4(p.x,p.y)) or not _free(out,p): continue
			var t := Transform3D(Basis(Vector3.UP,p.x).scaled(Vector3.ONE*(1.0+0.9*_h(p.y,p.x))),Vector3(p.x-o.x,terr(p.x,p.y)-0.1,p.y-o.z)); out["cyp" if cv in [2,10] and r < pr*0.45 else "palm" if cv in [1,4,12] else "tree"].append(t); _circ(out,p.x,p.y,0.4)
const PROPS := ["cafe","bench","bin","trash","planter","works"]
var pcache := {}
func prop(n: String) -> Mesh: # street furniture (Kenney, CC0), one mesh per kind
	if not pcache.has(n): var m: ArrayMesh = load("res://props/%s.res"%n); m.surface_set_material(0,ML.std("prop",Color.WHITE,0.85)); pcache[n] = m
	return pcache[n]
func _prop(out: Dictionary, o: Vector3, c: Vector2, yaw: float, h: float, cl: int) -> void:
	if _onroad(c,-1,out,0.35) or _kept(c): return
	for a in range(-1,2):
		for b in range(-1,2):
			for q in out.cells.get(Vector2i(floori(c.x/24)+a,floori(c.y/24)+b),[]):
				if q is PackedVector2Array and Geometry2D.is_point_in_polygon(c,q) or q is Vector3 and c.distance_to(Vector2(q.x,q.y)) < q.z+1.3: return
	var n := "works" if h < 0.05 else "bin" if h < 0.20 else "trash" if h < 0.40 else "bench" if h < 0.62 else "planter" if h < 0.76 else "cafe"
	if cl < 2 and n == "cafe": n = "bench"
	out[n].append(Transform3D(Basis(Vector3.UP,yaw),Vector3(c.x-o.x,terr(c.x,c.y)+0.03,c.y-o.z))); _circ(out,c.x,c.y,0.35 if n in ["trash","planter"] else 0.7)
func _kept(p: Vector2) -> bool: # land taken by a shop or a billboard
	for s in keep: if absf(p.x-s.x) < s.z and absf(p.y-s.y) < s.z: return true
	return false
func _free(out: Dictionary, p: Vector2) -> bool:
	if _kept(p): return false
	for s in out.segs.get(Vector2i(floori(p.x/32),floori(p.y/32)),[]): if p.distance_to(Geometry2D.get_closest_point_to_segment(p,s[0],s[1])) < s[2]+2.2: return false
	for a in range(-1,2): for b in range(-1,2): for q in out.cells.get(Vector2i(floori(p.x/24)+a,floori(p.y/24)+b),[]): if q is PackedVector2Array and Geometry2D.is_point_in_polygon(p,q): return false
	return true
# ---------------------------------------------------------------- distant relief and skyline
func _farwork(c: Vector2) -> void:
	var S := 8; var n := 150 if int(G.s.q) > 0 else 110; var ci := roundi((c.x-X0)/CE/S)-n/2; var cj := roundi((c.y-Z0)/CE/S)-n/2; var b := RB2.new(); var o := Vector3(X0+(ci+n/2)*S*CE,0,Z0+(cj+n/2)*S*CE); var nr := (R-0.35)*CH
	for j in n+1:
		for i in n+1:
			var a := (ci+i)*S; var e := (cj+j)*S; var h := hv(a,e); if a < 0 or e < 0 or a >= NX or e >= NZ: h = -14.0 if h < 1 else h
			var x := X0+a*CE; var z := Z0+e*CE; var d := maxf(absf(x-c.x),absf(z-c.y)); var y := h-2.0 if h > 0 else -16.0; 
			if d < nr: # below everything the near pieces show, also below a gorge
				y = h-25.0-CE; if scale_km == 1: for u in range(-S,S+1,2): for v in range(-S,S+1,2): y = minf(y,hv(a+u,e+v)-6.0)
			b.v.append(Vector3(x-o.x,y,z-o.z)); b.n.append(Vector3(hv(a-S,e)-hv(a+S,e),2*S*CE,hv(a,e-S)-hv(a,e+S)).normalized()); var q: Color = lcv[CV[clampi(e,0,NZ-1)*NX+clampi(a,0,NX-1)]]; b.c.append(q)
	for j in n: for i in n: var a := j*(n+1)+i; b.i.append_array([a,a+1,a+n+1,a+1,a+n+2,a+n+1])
	var xf := []; var cl := []; var k0 := ck(c.x,c.y); var fr := 11 if scale_km == 1 else 5
	for cj2 in range(maxi(0,k0.y-fr),mini(NCZ,k0.y+fr+1)):
		for ci2 in range(maxi(0,k0.x-fr),mini(NCX,k0.x+fr+1)):
			if maxi(absi(ci2-k0.x),absi(cj2-k0.y)) <= R-2: continue
			var ix := cj2*NCX+ci2; var at := bo+BB.decode_s32(4*ix); var en := bo+BB.decode_s32(4*ix+4); var ox := X0+(ci2+0.5)*CH; var oz := Z0+(cj2+0.5)*CH; var cnt := 0; var dd := maxi(absi(ci2-k0.x),absi(cj2-k0.y))
			while at < en:
				var st := BB[at]&127; var m := BB[at+1]; var h := BB.decode_u16(at+2)*0.1; at += 4
				if h < (9.0 if dd < R+4 else 15.0) or cnt > 60: at += 4*m; continue
				var q := PackedVector2Array(); var bl := 0.0; var ax := Vector2.RIGHT; var ar := 0.0
				for t in m: q.append(Vector2(BB.decode_s16(at)*0.1,BB.decode_s16(at+2)*0.1)); at += 4
				for t in m: var e := q[(t+1)%m]-q[t]; ar += q[t].cross(q[(t+1)%m])*0.5; var l := e.length(); if l > bl: bl = l; ax = e/l
				var ay := Vector2(-ax.y,ax.x); var a0 := 1e9; var a1 := -1e9; var b0 := 1e9; var b1 := -1e9
				for t in m: var u := q[t].dot(ax); var v := q[t].dot(ay); a0 = minf(a0,u); a1 = maxf(a1,u); b0 = minf(b0,v); b1 = maxf(b1,v)
				var sx := (a1-a0)*0.9; var sz := (b1-b0)*0.9; if absf(ar) < 0.75*(a1-a0)*(b1-b0): if dd <= R+2: continue
				cnt += 1; var c2 := ax*(a0+a1)*0.5+ay*(b0+b1)*0.5; var px := ox+c2.x; var pz := oz+c2.y; var gy := terr(px,pz); xf.append(Transform3D(Basis(Vector3(ax.x,0,ax.y)*sx,Vector3(0,h+3,0),Vector3(ay.x,0,ay.y)*sz),Vector3(px-o.x,gy-4+(h+3)/2,pz-o.z))); var qc: Color = TINT[st][0]*0.80; qc.a = 1; cl.append(qc)
	mtx.lock(); done.append({"far":b,"o":o,"xf":xf,"cl":cl}); mtx.unlock()
func _farset(r: Dictionary) -> void:
	far.mesh = _arrmesh(r.far,mland); far.position = r.o; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; var bx := BoxMesh.new(); bx.material = ML.std("farb",Color(1,1,1),0.95); mm.mesh = bx; mm.instance_count = r.xf.size(); for k in r.xf.size(): mm.set_instance_transform(k,r.xf[k]); mm.set_instance_color(k,r.cl[k])
	farb.multimesh = mm; farb.position = r.o
# ---------------------------------------------------------------- queries
func on_road(x: float, z: float) -> bool: var e := near_edge(Vector3(x,0,z),1.0); return not e.is_empty() and e.d < e.hw+2.5
func near_edge(p: Vector3, rad := 40.0, face := Vector2.ZERO, skip := []) -> Dictionary: # face: prefer the carriageway that runs this way; nearest drivable road: e, d, p, dir, hw
	var q := Vector2(p.x,p.z); var best := {}; var bd := 1e9; var k := Vector2i(floori(q.x/32),floori(q.y/32)); var L: Array = segs.get(k,[])
	if L.is_empty() and rad > 2.0:
		for a in range(-1,2): for b in range(-1,2): L = L+segs.get(k+Vector2i(a,b),[])
	var lift := p.y-terr(p.x,p.z); var up := not dks.ad.is_empty() # which level p is on: a road on another level counts as far away
	for s in L:
		if s[1][3] in skip: continue
		var c := Geometry2D.get_closest_point_to_segment(q,s[1][0],s[1][1]); var d: float = q.distance_to(c)-s[1][2]*0.3; if up and d < bd and absf((dks.on_edge(s[1][3],q) if dks.ad.has(s[1][3]) else 0.0)-lift) > 2.2: d += 30.0
		if face != Vector2.ZERO and eone(s[1][3]) and (s[1][1]-s[1][0]).normalized().dot(face) < -0.2: d += 9.0
		if ecls(s[1][3]) == 8: d += 15.0
		if d < bd: bd = d; best = {"e":s[1][3],"d":q.distance_to(c),"p":c,"dir":(s[1][1]-s[1][0]).normalized(),"hw":s[1][2]}
	if best.is_empty() and rad > 2.0:
		var c0 := ck(p.x,p.z)
		for rg in [1,3]:
			for a in range(-rg,rg+1):
				for b in range(-rg,rg+1):
					var c1 := c0+Vector2i(a,b); if c1.x < 0 or c1.y < 0 or c1.x >= NCX or c1.y >= NCZ: continue
					var ci := c1.y*NCX+c1.x
					for c in range(pofs[ci],pofs[ci+1]):
						var e := pcs[3*c]; if ecls(e) == 8 or e in skip: continue
						for t in range(eof[e]+pcs[3*c+1],eof[e]+pcs[3*c+2]):
							var A := Vector2(ept[2*t],ept[2*t+1]); var B := Vector2(ept[2*t+2],ept[2*t+3]); var cc2 := Geometry2D.get_closest_point_to_segment(q,A,B); var dq := q.distance_to(cc2); if up and dq < bd and absf((dks.on_edge(e,q) if dks.ad.has(e) else 0.0)-lift) > 2.2: dq += 30.0
							if face != Vector2.ZERO and eone(e) and (B-A).normalized().dot(face) < -0.2: dq += 9.0
							if dq < bd: bd = dq; best = {"e":e,"d":q.distance_to(cc2),"p":cc2,"dir":(B-A).normalized(),"hw":ew(e)*0.5}
			if not best.is_empty(): break
	return best
func edges_near(p: Vector3, rad: float) -> PackedInt32Array:
	var o := PackedInt32Array(); var a := ck(p.x-rad,p.z-rad); var b := ck(p.x+rad,p.z+rad)
	for z in range(maxi(a.y,0),mini(b.y,NCZ-1)+1): for x in range(maxi(a.x,0),mini(b.x,NCX-1)+1): var ci := z*NCX+x; for c in range(pofs[ci],pofs[ci+1]): o.append(pcs[3*c])
	return o
func resolve(x: float, z: float, r: float, y := -9999.0) -> Vector2: # y: height of the thing, needed for bridges
	var p := Vector2(x,z); var o := p; var seen := []
	if y > -9000.0: p += dks.push(p,r,y,terr(x,z))
	for a in range(floori((x-r)/24),floori((x+r)/24)+1):
		for b in range(floori((z-r)/24),floori((z+r)/24)+1):
			for e in ccells.get(Vector2i(a,b),[]):
				var c = e[1]
				if c is Vector4:
					var d := p-Vector2(c.x,c.y); var l := d.length(); if l < r+c.z and y < c.w-1.0 and y > -9000.0: p += (d/l if l > 1e-4 else Vector2.RIGHT)*(r+c.z-l)
				elif c is Vector3:
					var d := p-Vector2(c.x,c.y); var l := d.length(); if l < r+c.z: p += (d/l if l > 1e-4 else Vector2.RIGHT)*(r+c.z-l)
				elif c is PackedVector2Array:
					var skip := false; for s in seen: if is_same(s,c): skip = true
					if skip: continue
					seen.append(c); var bd := 1e9; var bp := Vector2.ZERO; var n: int = c.size(); var ins := false; var w: Vector2 = c[n-1]
					for t in n:
						var v: Vector2 = c[t]; var q := Geometry2D.get_closest_point_to_segment(p,w,v); var dq := p.distance_squared_to(q); if dq < bd: bd = dq; bp = q
						if (v.y > p.y) != (w.y > p.y) and p.x < (w.x-v.x)*(p.y-v.y)/(w.y-v.y)+v.x: ins = not ins
						w = v
					bd = sqrt(bd)
					if ins: p = bp+(bp-p).normalized()*r if bd > 1e-4 else p
					elif bd < r: p += (p-bp)/maxf(bd,1e-4)*(r-bd)
	return p-o
var esy := {}
func _easy(e: int) -> bool: # a place to stop: no bridge, no road above, no very steep ramp
	if esy.has(e): return esy[e]
	var ps := edge_pts(e); var g := not dks.ad.has(e); var pv := ps[0]
	for i in range(1,ps.size()):
		var l := ps[i-1].distance_to(ps[i]); var n := maxi(1,int(l/8.0))
		for q in range(1,n+1):
			var p := ps[i-1].lerp(ps[i],float(q)/n); var d := p.distance_to(pv); if d < 4: continue
			if absf(terr(p.x,p.y)-terr(pv.x,pv.y))/d > 0.20 or dks.at(p.x,p.y,9999.0) > 2.0: g = false
			pv = p
	esy[e] = g; return g
func road_point(r: RandomNumberGenerator, from: Vector3, lo2: float, hi: float) -> Vector3:
	var L := edges_near(from,hi); if L.is_empty(): return spawn
	for t in 200:
		var e := L[r.randi()%L.size()]; if ecls(e) > 5 and ecls(e) != 9 or t < 120 and (ecls(e) == 0) or t < 180 and not _easy(e): continue
		var i := r.randi_range(eof[e],eof[e+1]-2); var a := Vector2(ept[2*i],ept[2*i+1]); var b := Vector2(ept[2*i+2],ept[2*i+3]); var p := a.lerp(b,r.randf()); var q := Vector3(p.x,terr(p.x,p.y),p.y); var d := q.distance_to(from); if d > lo2 and d < hi: return q
	return spawn
# ---------------------------------------------------------------- signs and lights
func _sign(q: Array, o: Vector3) -> Node3D:
	var n := Node3D.new(); n.position = Vector3(q[0]-o.x,terr(q[0],q[1]),q[1]-o.z); n.rotation.y = q[2]; var b := ML.MB.new(); b.bx(Vector3(0,3.4,0),Vector3(4.6,2.0,0.08),Color(0.02,0.22,0.55)); b.bx(Vector3(0,3.4,0.045),Vector3(4.4,1.8,0.01),Color(0.03,0.28,0.66)); for s in [-1.7,1.7]: b.bx(Vector3(s,1.2,-0.05),Vector3(0.12,2.6,0.12),Color(0.5,0.5,0.52))
	var m := MeshInstance3D.new(); m.mesh = b.commit(ArrayMesh.new(),ML.std("trim2",Color.WHITE,0.9)); m.visibility_range_end = 500; n.add_child(m); var y := 3.95
	for t in q[3]:
		var c: Array = cn[int(t[0])]; for w in [[c[0],-0.0,34],[c[1]+"   %d km"%t[1],-0.42,28]]: var l := Label3D.new(); l.text = w[0]; l.font = UI.font(); l.font_size = w[2]; l.pixel_size = 0.0105; l.position = Vector3(0,y+w[1],0.07); l.outline_size = 0; l.visibility_range_end = 220; n.add_child(l)
		y -= 0.88
	return n
func _light(q: int, o: Vector3) -> Node3D:
	var n := SignalPost.new(); n.setup(self,q,o); return n
func route(a: Vector3, b: Vector3, face := Vector2.ZERO) -> PackedVector2Array: # face: heading of the car, avoids needless U-turns
	var ea := near_edge(a,60.0,face); var eb := near_edge(b,60.0); if ea.is_empty() or eb.is_empty(): return PackedVector2Array([Vector2(a.x,a.z),Vector2(b.x,b.z)])
	if ea.e == eb.e: return PackedVector2Array([ea.p,Vector2(b.x,b.z)])
	var best := PackedInt64Array(); var bl := 1e12; var A := Vector2(a.x,a.z); var cand := [ea]; var ids0 := [ea.e]
	for q in 2: # near a junction the closest road may be a side street, so weigh its neighbours too
		if face == Vector2.ZERO: break
		var x := near_edge(a,60.0,face,ids0); if x.is_empty() or x.d > maxf(ea.d+4.0,7.0): break
		if x.e == eb.e and (not eone(x.e) or (Vector2(b.x,b.z)-A).dot(x.dir) > 0): return PackedVector2Array([x.p,Vector2(b.x,b.z)])
		cand.append(x); ids0.append(x.e)
	var goal: int = eab[2*eb.e]; if not eone(eb.e) and eb.p.distance_to(Vector2(nodes[2*goal],nodes[2*goal+1])) > eb.p.distance_to(Vector2(nodes[2*eab[2*eb.e+1]],nodes[2*eab[2*eb.e+1]+1])): goal = eab[2*eb.e+1]
	for ca in cand:
		var full := edge_pts(ca.e); var whole := 0.01; for k in range(1,full.size()): whole += full[k].distance_to(full[k-1])
		for s in ([eab[2*ca.e+1]] if eone(ca.e) else [eab[2*ca.e],eab[2*ca.e+1]]):
			var g := _part(ca.e,ca.p,s); var rest := 0.0; for k in range(1,g.size()): rest += g[k].distance_to(g[k-1])
			var L: float = full[0].distance_to(full[-1])*rest/whole+ca.d*3.0 # the same straight measure as the graph, so the choice does not swing on winding roads
			if g.size() > 1 and face != Vector2.ZERO and (g[1]-g[0]).normalized().dot(face) < -0.3: L += 260.0
			if L >= bl: continue
			var ids := graph.get_id_path(s,goal,true); if ids.is_empty(): continue
			for k in range(1,ids.size()): L += graph.get_point_position(ids[k]).distance_to(graph.get_point_position(ids[k-1]))*graph.get_point_weight_scale(ids[k])
			if L < bl: bl = L; best = ids; ea = ca
	rlast = {"ids":best} if best.size() > 1 else {}; var o := PackedVector2Array(); if best.is_empty(): return PackedVector2Array([A,Vector2(b.x,b.z)])
	o.append_array(_part(ea.e,ea.p,best[0]))
	for k in range(1,best.size()):
		var e: int = eby.get(best[k-1]*1000003+best[k],-1); if e < 0: continue
		if e == eb.e: break
		var p := edge_pts(e); if eab[2*e] != best[k-1]: p.reverse()
		for q in range(1,p.size()): o.append(p[q])
	var t := _part(eb.e,eb.p,eab[2*eb.e] if o[-1].distance_squared_to(Vector2(nodes[2*eab[2*eb.e]],nodes[2*eab[2*eb.e]+1])) < o[-1].distance_squared_to(Vector2(nodes[2*eab[2*eb.e+1]],nodes[2*eab[2*eb.e+1]+1])) else eab[2*eb.e+1]); t.reverse(); o.append_array(t); o.append(Vector2(b.x,b.z)); return o
func _part(e: int, p: Vector2, n: int) -> PackedVector2Array: # edge geometry from a point on it towards node n
	var q := edge_pts(e); if eab[2*e+1] != n: q.reverse()
	var bi := 1; var bd := 1e12; for k in range(1,q.size()): var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p,q[k-1],q[k])); if d < bd: bd = d; bi = k
	var o := PackedVector2Array([p]); o.append_array(q.slice(bi)); return o
func race_path() -> PackedVector3Array:
	var r := RandomNumberGenerator.new(); r.seed = 77 if G.race_seed == 0 else G.race_seed; var best := PackedVector2Array(); var e0 := near_edge(spawn)
	for t in 14:
		var L := edges_near(spawn,3200.0 if scale_km == 1 else 5000.0); var e := L[r.randi()%L.size()]; if ecls(e) > 4 and ecls(e) != 9: continue
		var i := eof[e]; var b := Vector3(ept[2*i],0,ept[2*i+1]); if b.distance_to(spawn) < 1400: continue
		var p := route(spawn,b); var l := 0.0; for k in range(1,p.size()): l += p[k].distance_to(p[k-1])
		if l > 1800 and l < 6500: best = p; break
	if best.size() < 2: best = route(spawn,road_point(r,spawn,700,2000))
	var o := PackedVector3Array(); var acc := 0.0
	for k in range(1,best.size()):
		var a := best[k-1]; var b := best[k]; var l := a.distance_to(b); var s := 6.0-acc
		while s <= l: var q := a.lerp(b,s/l); o.append(Vector3(q.x,0,q.y)); s += 6.0
		acc = l-(s-6.0)
	for it in 4: for k in range(1,o.size()-1): o[k] = (o[k-1]+o[k]*2+o[k+1])*0.25
	for k in o.size(): o[k].y = ground(o[k].x,o[k].z,o[k-1].y+0.6 if k > 0 else 9999.0)
	return o

const OD := [["شطيبو","Chteibo",-0.5821,35.6419],["حي النجمة","Haï Nedjma",-0.5707,35.6472],["حي الصباح","Haï Essabah",-0.5703,35.6956],["ميناء وهران","Port d'Oran",-0.6387,35.7109],["طريق الكورنيش","Route de la Corniche",-0.7034,35.7360],["جبل مرجاجو","Mont Murdjadjo",-0.6674,35.7089],["قلعة سانتا كروز","Fort Santa Cruz",-0.6654,35.7070],["ساحة أول نوفمبر","Place du 1er Novembre",-0.6494,35.7033],["واجهة البحر","Front de Mer",-0.6384,35.7058],["أبراج الباهية","Bahia Center",-0.6250,35.7113],["مسجد عبد الحميد بن باديس","Mosquée Ibn Badis",-0.6062,35.6977],["محطة القطار","Gare d'Oran",-0.6366,35.6964],["ملعب وهران الجديد","Stade d'Oran",-0.5495,35.7285],["ملعب أحمد زبانة","Stade Zabana",-0.6365,35.6833],["مطار أحمد بن بلة","Aéroport Ahmed Ben Bella",-0.6060,35.6208],["المرسى الكبير","Mers El Kébir",-0.7085,35.7277],["عين الترك","Aïn El Turk",-0.7539,35.7400],["كاب فالكون","Cap Falcon",-0.7992,35.7689],["الأندلسيات","Les Andalouses",-0.8969,35.7051],["بوسفر","Bousfer",-0.8104,35.7012],["المدينة الجديدة","Medina Jdida",-0.6473,35.6955],["السانية","Es Sénia",-0.6242,35.6501],["بئر الجير","Bir El Djir",-0.5675,35.7199],["العقيد لطفي","Akid Lotfi",-0.5898,35.7238],["الياسمين","El Yasmine",-0.5634,35.6989],["بلقايد","Belgaïd",-0.5382,35.7560],["كناستال","Canastel",-0.5598,35.7433],["مارافال","Maraval",-0.6528,35.6731],["الحمري","El Hamri",-0.6375,35.6877],["المدينة القديمة · سيدي الهواري","Vieille ville · Sidi El Houari",-0.6535,35.7038]]
const AD := [["مقام الشهيد","Maqam Echahid",3.0699,36.7457],["البريد المركزي","Grande Poste",3.0596,36.7731],["جامع الجزائر","Djamaa El Djazaïr",3.1407,36.7349],["كنيسة السيدة الإفريقية","Notre-Dame d'Afrique",3.0426,36.8011],["ساحة الشهداء","Place des Martyrs",3.0623,36.7847],["القصبة","La Casbah",3.0600,36.7855],["حديقة التجارب الحامة","Jardin d'Essai du Hamma",3.0757,36.7482],["محطة الجزائر","Gare d'Alger",3.0618,36.7792],["مطار هواري بومدين","Aéroport Houari Boumediene",3.2068,36.6989],["ملعب 5 جويلية","Stade du 5 Juillet",2.9950,36.7598],["ملعب نيلسون مانديلا","Stade Nelson Mandela",3.1220,36.6939],["باب الوادي","Bab El Oued",3.0535,36.7918],["بولوغين","Bologhine",3.0360,36.8031],["الرايس حميدو","Raïs Hamidou",3.0046,36.8070],["بوزريعة","Bouzaréah",3.0173,36.7903],["الأبيار","El Biar",3.0301,36.7672],["حيدرة","Hydra",3.0402,36.7474],["بن عكنون","Ben Aknoun",3.0118,36.7572],["دالي إبراهيم","Dely Brahim",2.9826,36.7516],["الشراقة","Chéraga",2.9603,36.7669],["بئر مراد رايس","Bir Mourad Raïs",3.0501,36.7394],["بئر خادم","Birkhadem",3.0467,36.7140],["القبة","Kouba",3.0875,36.7324],["حسين داي","Hussein Dey",3.0943,36.7428],["الحراش","El Harrach",3.1374,36.7208],["المحمدية","Mohammadia",3.1538,36.7348],["باب الزوار","Bab Ezzouar",3.1856,36.7220],["برج الكيفان","Bordj El Kiffan",3.1909,36.7473],["الدار البيضاء","Dar El Beïda",3.2266,36.7030],["براقي","Baraki",3.0961,36.6680]]
const ND := [["ساحة الثورة · الكور","Cours de la Révolution",7.7604,36.8995],["ساحة السلاح · المدينة القديمة","Place d'Armes",7.7624,36.8995],["كنيسة القديس أوغستين","Basilique Saint-Augustin",7.7447,36.8819],["محطة قطار عنابة","Gare d'Annaba",7.7591,36.8955],["ميناء عنابة","Port d'Annaba",7.7690,36.8940],["المحطة البحرية","Gare maritime",7.7634,36.8972],["ملعب 19 ماي 1956","Stade du 19-Mai-1956",7.7331,36.8859],["ملعب العقيد شابو","Stade Colonel-Chabou",7.7575,36.9078],["مطار رابح بيطاط","Aéroport Rabah Bitat",7.8094,36.8222],["منارة رأس الحمراء","Phare du Cap de Garde",7.7829,36.9661],["الكورنيش","Route de la Corniche",7.7636,36.9339],["مركب الحديد والصلب الحجار","Complexe d'El Hadjar",7.7022,36.7948],["سرايدي","Seraïdi",7.6753,36.9115],["البوني","El Bouni",7.7414,36.8548],["سيدي عمار","Sidi Amar",7.7206,36.8214],["الحجار","El Hadjar",7.7371,36.8040],["سيدي سالم","Sidi Salem",7.7803,36.8605],["سيدي عاشور","Sidi Achour",7.7150,36.8791],["بوخضرة","Boukhadra",7.7348,36.8714],["حي 8 مارس","Cité 8 Mars",7.7308,36.8899],["حي الصنوبر","Haï Essanaoubar",7.7544,36.9228],["خرازة","Kharaza",7.6680,36.8420],["الشط","Echatt",7.8728,36.8303]]
const CD := [["جسر سيدي مسيد","Pont Sidi M'Cid",6.6162,36.3718],["جسر سيدي راشد","Pont Sidi Rached",6.6125,36.3628],["جسر صالح باي","Pont Salah Bey",6.6138,36.3560],["جسر باب القنطرة","Pont El Kantara",6.6181,36.3690],["جسر ملاح سليمان","Passerelle Mellah Slimane",6.6140,36.3663],["نصب الأموات","Monument aux morts",6.6134,36.3750],["ساحة أول نوفمبر","Place du 1er Novembre",6.6102,36.3655],["قصر أحمد باي","Palais Ahmed Bey",6.6117,36.3677],["القصبة","La Casbah",6.6106,36.3700],["متحف سيرتا","Musée Cirta",6.6071,36.3629],["جامع الأمير عبد القادر","Mosquée Emir Abdelkader",6.6033,36.3469],["محطة قسنطينة","Gare de Constantine",6.6187,36.3673],["ملعب الشهيد حملاوي","Stade Hamlaoui",6.6260,36.3494],["مطار محمد بوضياف","Aéroport Mohamed Boudiaf",6.6219,36.2834],["سيدي مبروك","Sidi Mabrouk",6.6306,36.3577],["المنظر الجميل","Belle Vue",6.6043,36.3540],["بوصوف","Boussouf",6.5759,36.3336],["علي منجلي","Ali Mendjeli",6.5759,36.2539],["عين سمارة","Aïn Smara",6.4990,36.2665],["الخروب","El Khroub",6.6970,36.2604],["حامة بوزيان","Hamma Bouziane",6.6009,36.4180]]
const GD := [["ساحة 8 ماي 1945","Place du 8 Mai 1945",7.4314,36.4653],["ساحة أول نوفمبر","Place du 1er Novembre",7.4298,36.4652],["المسرح الروماني كالاما","Théâtre romain de Calama",7.4301,36.4673],["ثلاث ساعات","Place des Trois Horloges",7.4332,36.4625],["ساحة 19 مارس","Place du 19 Mars",7.4335,36.4626],["حديقة مصطفى سريدي","Jardin Mustapha Seridi",7.4308,36.4640],["المسرح البلدي","Théâtre municipal",7.4319,36.4646],["شلال حمام دباغ","Cascade de Hammam Debagh",7.26914,36.46042],["المركب المعدني الشلالة","Complexe thermal Chellala",7.2678,36.4528],["مقام الشهيد","Maqam du Chahid",7.4356,36.4732],["محطة قالمة القديمة","Ancienne gare de Guelma",7.4371,36.4677],["المحطة البرية","Gare routière de Guelma",7.4337,36.4715],["ملعب سويداني بوجمعة","Stade Souidani Boudjemaa",7.4461,36.4689],["ملعب علي عبدة","Stade Ali Abda",7.4374,36.4585],["جامعة 8 ماي 1945","Université 8 Mai 1945",7.4196,36.4508],["مستشفى ابن زهر","Hôpital Ibn Zohr",7.4285,36.4633],["مستشفى الحكيم عقبي","Hôpital El Hakim Okbi",7.4355,36.4558],["مقر الولاية","Siège de la wilaya",7.4349,36.4612],["دار الثقافة","Maison de la culture",7.4239,36.4588],["باب السوق","Bab Souk",7.4253,36.4635],["بورجيبة","Bourdjiba",7.4209,36.4628],["المدينة الجديدة","Nouvelle ville",7.4339,36.4434],["هيليوبوليس","Héliopolis",7.4423,36.5058],["بلخير","Belkheir",7.4764,36.4634],["الفجوج","El Fedjoudj",7.4014,36.5042],["بن جراح","Bendjarah",7.3662,36.4301],["بومهرة أحمد","Boumahra Ahmed",7.5143,36.4604],["مجاز عمار","Medjez Amar",7.3127,36.4455],["هواري بومدين","Houari Boumediène",7.2871,36.4155],["حمام دباغ","Hammam Debagh",7.2677,36.4603]]
func dests() -> Array: # real places, moved onto the nearest road
	if _ds.is_empty():
		var L := []; if scale_km == 1: for q in {"oran":OD,"algiers":AD,"annaba":ND,"guelma":GD}.get(id,CD): L.append([[q[0],q[1],q[1]],Landmarks.at(q[2],q[3])])
		else: for q in places: if q[2] in ["city","town"]: L.append([[q[0],q[1],q[1]],Vector3(q[3],0,q[4])])
		for d in L: var e := near_edge(d[1],500.0); if not e.is_empty(): _ds.append([d[0],Vector3(e.p.x,terr(e.p.x,e.p.y),e.p.y)])
	return _ds
