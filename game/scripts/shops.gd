class_name Shops extends Node3D
# WHSTO shops, billboards and fuel signs. Sites are searched on free land beside the roads: no real building is removed for them.
const KIND := {"official":["WHSTO Official","ملابس","Mode","Clothes"],"store":["WHSTO STORE","كل المنتجات","Tous les produits","Everything"],"show":["WHSTO AUTO","معرض السيارات","Showroom","Car showroom"],"acc":["WHSTO ACCESS","إكسسوارات","Accessoires","Accessories"],"moto":["WHSTO MOTO","دراجات نارية","Motos","Motorcycles"],"tune":["WHSTO TUNING","ورشة تعديل","Atelier","Tuning workshop"],"rent":["WHSTO RENT","كراء المركبات","Location de véhicules","Vehicle hire"],"kawn":["مكتبة كون","رنا ومليسا","Rana et Melissa","Rana & Melissa"],"fuel":["WHSTO FUEL","محطة وقود","Station-service","Fuel station"]}
static func title(k: String) -> Array: var q: Array = KIND[k]; return [q[0]+" · "+q[1],("Librairie Kawn" if k == "kawn" else q[0])+" · "+q[2],("Kawn library" if k == "kawn" else q[0])+" · "+q[3]]
const KAWN := Color(0.07,0.13,0.40); const NAVY := Color(0.02,0.045,0.11); const GOLD := Color(1.0,0.72,0.08)
var W: World; var L := []; var boards := []; var pc := {}; var t := 0.0
func build(w: World) -> void:
	W = w; var need: Array = ["official","store","show","acc","moto","tune","rent"]; if not W.geo: need.append("fuel")
	if W.id == "guelma": _site(Landmarks.at(7.4314,36.4653),"kawn",700.0) # an invented shop of the game, on free land in the centre
	for k in need: _site(W.spawn,k,1100.0)
	if W.geo and W.scale_km == 1: var n := 0; for d in W.dests().duplicate(): if n < 3 and d[1].distance_to(W.spawn) > 900: if _site(d[1],"store",420.0): n += 1
	var n := 0; for q in [W.spawn]+L.map(func(s): return s.p): if n < 9 and _board(q): n += 1
	for q in W.pumps(): _totem(q)
	for s in L: W.dests().append([title(s.k),s.road])
func _polys(k: Vector2i) -> Array: # footprints of one map square, straight from the city file
	if pc.has(k): return pc[k]
	var r := []; pc[k] = r; if k.x < 0 or k.y < 0 or k.x >= W.NCX or k.y >= W.NCZ: return r
	var ox: float = W.X0+(k.x+0.5)*W.CH; var oz: float = W.Z0+(k.y+0.5)*W.CH; var ci: int = k.y*W.NCX+k.x; var at: int = W.bo+W.BB.decode_s32(4*ci); var en: int = W.bo+W.BB.decode_s32(4*ci+4)
	while at < en:
		var n: int = W.BB[at+1]; at += 4; var q := PackedVector2Array(); var bb := Rect2()
		for i in n: var p := Vector2(W.BB.decode_s16(at)*0.1+ox,W.BB.decode_s16(at+2)*0.1+oz); at += 4; q.append(p); bb = Rect2(p,Vector2.ZERO) if i == 0 else bb.expand(p)
		r.append([bb,q])
	if W is GeoWorld: for w in W.walls.get(k,[]): var q := GeoWorld.wall_poly(w); var bb := Rect2(q[0],Vector2.ZERO).expand(q[1]).expand(q[2]).expand(q[3]); r.append([bb,q])
	return r
func vacant(c: Vector2, ax: Vector2, hx: float, hz: float, slope: float) -> bool: # is this rectangle empty and flat?
	var nz := Vector2(-ax.y,ax.x); var R := PackedVector2Array([c-ax*hx-nz*hz,c+ax*hx-nz*hz,c+ax*hx+nz*hz,c-ax*hx+nz*hz]); var lo := 1e9; var hi := -1e9; var S := []
	for a in 5: for b in 4: S.append(c+ax*hx*(a*0.5-1.0)+nz*hz*(b*2.0/3.0-1.0))
	for q in S:
		var y := W.terr(q.x,q.y); lo = minf(lo,y); hi = maxf(hi,y)
		if W.geo and (W.cover(q.x,q.y) in [7,8] or W.dks.at(q.x,q.y,9999.0) > 0.3): return false
	if hi-lo > slope or lo < 0.4 and W.geo and W.id != "dz": return false
	for s in L: if c.distance_to(Vector2(s.p.x,s.p.z)) < 38.0: return false
	if c.distance_to(Vector2(W.spawn.x,W.spawn.z)) < 16.0: return false
	if W.geo:
		for q in W.pumps(): if c.distance_to(Vector2(q.x,q.z)) < 34: return false
		for q in W.skipb: if c.distance_to(Vector2(q.x,q.y)) < q.z+hx: return false
		for e in W.edges_near(Vector3(c.x,0,c.y),40.0):
			var ps := W.edge_pts(e); var m := W.ew(e)*0.5+W.eside(e)*0.6+0.3; for i in range(1,ps.size()): for q in S: if q.distance_to(Geometry2D.get_closest_point_to_segment(q,ps[i-1],ps[i])) < m: return false
		var bb := Rect2(c-Vector2(hx+hz,hx+hz),Vector2(hx+hz,hx+hz)*2); var k: Vector2i = W.ck(c.x,c.y)
		for a in range(-1,2): for b in range(-1,2): for p in _polys(k+Vector2i(a,b)): if p[0].intersects(bb) and not Geometry2D.intersect_polygons(p[1],R).is_empty(): return false
	else:
		for q in S: if W.on_road(q.x,q.y) or W.resolve(q.x,q.y,1.2).length() > 0.01: return false
	return true
func _cands(o: Vector3, rad: float, mc: int) -> Array: # points beside the roads, nearest first: [point, outward, half width]
	var r := []
	for e in W.edges_near(o,rad):
		if W.ecls(e) > mc or W.geo and W.dks.ad.has(e): continue
		var ps := W.edge_pts(e); var hw := W.ew(e)*0.5+W.eside(e)*0.6
		for i in range(1,ps.size()):
			var l := ps[i].distance_to(ps[i-1]); if l < 9: continue
			var d := (ps[i]-ps[i-1])/l; for q in range(1,maxi(2,int(l/9.0))): var p := ps[i-1]+d*q*9.0; if p.distance_to(Vector2(o.x,o.z)) < rad: for s in [-1.0,1.0]: r.append([p,Vector2(-d.y,d.x)*s,hw])
	var c := Vector2(o.x,o.z); r.sort_custom(func(a,b): return a[0].distance_squared_to(c) < b[0].distance_squared_to(c)); return r
var cc := {}
func _site(o: Vector3, k: String, rad: float) -> bool:
	if not cc.has(o): cc[o] = _cands(o,rad,6)
	for q in cc[o]:
		var n: Vector2 = q[1]; var c: Vector2 = q[0]+n*(q[2]+7.0); if not vacant(c,Vector2(-n.y,n.x),7.4,5.6,1.3): continue
		_shop(k,c,atan2(n.x,n.y),n); L[-1].road = Vector3(q[0].x,W.ground(q[0].x,q[0].y),q[0].y); return true
	return false
func circ(p: Vector3, r: float) -> void:
	if W.geo: Landmarks.circ(p,r)
	else: W.add_circ(p.x,p.z,r)
func _shop(k: String, c: Vector2, yaw: float, n: Vector2) -> void:
	var g := -1e9; for a in [-7.0,0.0,7.0]: for b in [-5.0,5.0]: var q := Vector3(a,0,b).rotated(Vector3.UP,yaw); g = maxf(g,W.terr(c.x+q.x,c.y+q.z))
	var y := g+0.06; var o := Vector3(c.x,y,c.y); var N := Node3D.new(); N.position = o; N.rotation.y = yaw; add_child(N); if W.geo: W.keep.append(Vector3(c.x,c.y,10.5))
	var door := o+Vector3(0,0,-6.4).rotated(Vector3.UP,yaw); door.y = W.terr(door.x,door.z); L.append({"k":k,"p":o,"yaw":yaw,"door":door,"n":title(k),"node":N,"in":null})
	var b := ML.MB.new(); var wl := Color(0.90,0.90,0.89); var H := 4.2; var NV := KAWN if k == "kawn" else NAVY
	if k == "fuel":
		b.bx(Vector3(0,-1.5,0),Vector3(14,3.0,10),Color(0.55,0.55,0.54)); b.bx(Vector3(0,4.9,0),Vector3(13,0.7,8),NAVY); b.bx(Vector3(0,4.9,0),Vector3(13.1,0.14,8.1),GOLD)
		for s in [-1,1]: b.bx(Vector3(s*4,2.4,0),Vector3(0.4,4.8,0.4),wl); b.bx(Vector3(s*4,0.85,1.1),Vector3(0.7,1.7,0.9),NAVY); b.bx(Vector3(s*4,1.25,0.64),Vector3(0.5,0.4,0.02),Color(0.5,0.8,1.0)); circ(o+Vector3(s*4,0,0.6).rotated(Vector3.UP,yaw),0.9)
		_mesh(b,N,900); _sign(N,k,Vector3(0,6.0,-3.9),7.0); W.pmp.append(o); return
	b.bx(Vector3(0,-1.5,0),Vector3(14.6,3.0,10.8),Color(0.50,0.50,0.50)); b.bx(Vector3(0,0.012,0.1),Vector3(13.6,0.03,9.4),Color(0.70,0.62,0.52) if k in ["official","acc","kawn"] else Color(0.60,0.61,0.63))
	b.bx(Vector3(0,H*0.5,4.9),Vector3(14,H,0.25),wl); for s in [-1,1]: b.bx(Vector3(s*6.9,H*0.5,0),Vector3(0.25,H,10),wl); b.bx(Vector3(s*4.0,0.25,-4.9),Vector3(5.6,0.5,0.22),NV); b.bx(Vector3(s*1.25,1.6,-4.9),Vector3(0.14,3.2,0.24),NV); b.bx(Vector3(s*4.05,1.6,-4.9),Vector3(0.08,3.2,0.14),NV)
	b.bx(Vector3(0,H+0.1,0),Vector3(14.4,0.3,10.4),Color(0.62,0.63,0.65),true); b.bx(Vector3(0,3.75,-4.95),Vector3(14.1,1.25,0.35),NV); b.bx(Vector3(0,3.10,-5.0),Vector3(14.1,0.07,0.42),GOLD); b.bx(Vector3(0,3.12,-5.9),Vector3(4.2,0.10,1.9),NV)
	_mesh(b,N,1400)
	var gl := ML.MB.new(); for s in [-1,1]: gl.quad(Vector3(s*4.05-2.7,0.5,-4.9),Vector3(s*4.05+2.7,0.5,-4.9),Vector3(s*4.05+2.7,3.15,-4.9),Vector3(s*4.05-2.7,3.15,-4.9))
	var gm := StandardMaterial3D.new(); gm.albedo_color = Color(0.55,0.72,0.85,0.16); gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; gm.cull_mode = BaseMaterial3D.CULL_DISABLED; gm.roughness = 0.05; gm.metallic_specular = 0.9; var gi := MeshInstance3D.new(); gi.mesh = gl.commit(ArrayMesh.new(),gm); gi.visibility_range_end = 220; N.add_child(gi)
	_sign(N,k,Vector3(0,5.05,-4.9),0.0)
	for q in range(-11,12): circ(o+Vector3(q*0.62,0,4.9).rotated(Vector3.UP,yaw),0.34)
	for q in range(-8,9): for s in [-1,1]: circ(o+Vector3(s*6.9,0,q*0.6).rotated(Vector3.UP,yaw),0.34)
	for q in range(3,12): for s in [-1,1]: circ(o+Vector3(s*q*0.62,0,-4.9).rotated(Vector3.UP,yaw),0.30)
func _mesh(b: ML.MB, par: Node3D, vis: float) -> void: var m := MeshInstance3D.new(); m.mesh = b.commit(ArrayMesh.new(),ML.std("shop",Color.WHITE,0.7)); m.visibility_range_end = vis; par.add_child(m)
static var lm: StandardMaterial3D
static func logo(w: float) -> MeshInstance3D:
	if lm == null: lm = StandardMaterial3D.new(); lm.albedo_texture = load("res://tex/whsto.png"); lm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; lm.alpha_scissor_threshold = 0.4; lm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; lm.disable_fog = true
	var m := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(w,w*300.0/512.0); m.mesh = q; m.material_override = lm; m.rotation.y = PI; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; return m
func _txt(par: Node3D, s: String, p: Vector3, px: int, sz: float, c: Color, vis := 160.0) -> void: var l := Label3D.new(); l.text = s; l.font = UI.font(); l.font_size = px; l.pixel_size = sz/px; l.outline_size = 0; l.modulate = c; l.position = p; l.rotation.y = PI; l.visibility_range_end = vis; par.add_child(l)
func _sign(N: Node3D, k: String, p: Vector3, _w: float) -> void: # logo above the roof edge, name and trade on the band
	if k == "kawn": _pic(N,"res://books/kawn.png",p+Vector3(0,0.55,-0.05),Vector2(1.9,1.9),500); _txt(N,"مكتبة كون",Vector3(3.6,3.78,-5.14),64,0.78,Color.WHITE,260); _txt(N,"رنا ومليسا",Vector3(-3.6,3.78,-5.14),64,0.70,GOLD,260); return
	var g := logo(3.0); g.position = p+Vector3(0,0.35,-0.05); g.visibility_range_end = 500; N.add_child(g); var y := 3.78 if k != "fuel" else 4.9; var z := -5.14 if k != "fuel" else -4.07
	_txt(N,KIND[k][0],Vector3(3.3,y,z),64,0.62,Color.WHITE,220); _txt(N,KIND[k][1],Vector3(-3.4,y,z),64,0.62,GOLD,220)
func _pic(par: Node3D, f: String, p: Vector3, sz: Vector2, vis: float, yaw := PI) -> void: # a flat picture that faces the street, or yaw
	var m := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = sz; m.mesh = q; var t := StandardMaterial3D.new(); t.albedo_texture = load(f); t.roughness = 0.8; t.emission_enabled = true; t.emission_texture = t.albedo_texture; t.emission_energy_multiplier = 0.25
	if f.ends_with(".png"): t.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; t.alpha_scissor_threshold = 0.4
	m.material_override = t; m.position = p; m.rotation.y = yaw; m.visibility_range_end = vis; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; par.add_child(m)
func _totem(p: Vector3) -> void:
	var N := Node3D.new(); N.position = p+Vector3(0,7.1,0); add_child(N); var b := ML.MB.new(); b.bx(Vector3(0,-0.9,0),Vector3(0.5,0.9,0.5),NAVY); b.bx(Vector3(0,0.35,0),Vector3(2.6,1.7,2.6),NAVY); _mesh(b,N,900)
	for q in 4: var h := Node3D.new(); h.rotation.y = q*PI/2; N.add_child(h); var g := logo(2.4); g.position = Vector3(0,0.35,-1.32); g.visibility_range_end = 420; h.add_child(g)
func _board(o: Vector3) -> bool:
	for q in _cands(o,420.0,4):
		var n: Vector2 = q[1]; var ax := Vector2(-n.y,n.x); var c: Vector2 = q[0]+n*(q[2]+4.2); var bad := false; for b in boards: if b.distance_to(c) < 150: bad = true
		if bad or c.distance_to(Vector2(o.x,o.z)) < 22 or not vacant(c,ax,1.6,3.3,2.5): continue
		boards.append(c); if W.geo: W.keep.append(Vector3(c.x,c.y,5.0))
		var N := Node3D.new(); N.position = Vector3(c.x,W.terr(c.x,c.y),c.y); N.rotation.y = atan2(ax.x,ax.y); add_child(N); var m := ML.MB.new(); for s in [-1,1]: m.bx(Vector3(s*2.0,1.5,0),Vector3(0.16,5.0,0.16),Color(0.35,0.36,0.38)); circ(N.position+Vector3(s*2.0,0,0).rotated(Vector3.UP,N.rotation.y),0.2)
		m.bx(Vector3(0,4.6,0),Vector3(6.2,3.3,0.22),Color(0.85,0.85,0.85)); m.bx(Vector3(0,4.6,0),Vector3(5.9,3.0,0.26),NAVY); m.bx(Vector3(0,3.32,0),Vector3(5.9,0.12,0.28),GOLD); _mesh(m,N,900)
		for s in 2: var h := Node3D.new(); h.rotation.y = s*PI; N.add_child(h); var g := logo(3.6); g.position = Vector3(0,4.95,-0.15); g.visibility_range_end = 600; h.add_child(g); _txt(h,["WHSTO STORE","كل ما تحتاجه بين يديك"][s],Vector3(0,3.64,-0.15),64,0.46,Color.WHITE,200)
		return true
	return false
func _local(s: Dictionary, p: Vector3) -> Vector3: return (p-s.p).rotated(Vector3.UP,-s.yaw)
func inside(p: Vector3) -> bool: # under the roof of a shop
	for s in L: if s.k != "fuel" and p.distance_squared_to(s.p) < 90: var q := _local(s,p); if absf(q.x) < 6.8 and absf(q.z) < 4.9 and absf(q.y) < 4: return true
	return false
func floor_at(p: Vector3, y: float) -> float: # the slab and its step
	for s in L: if absf(p.x-s.p.x)+absf(p.z-s.p.z) < 13: var q := _local(s,p); if absf(q.x) < 7.3 and absf(q.z) < 5.4: return maxf(y,s.p.y+0.03 if q.z > -4.9 else s.p.y)
	return y
func at(p: Vector3) -> Dictionary:
	for s in L: if s.k != "fuel" and (Vector2(p.x-s.door.x,p.z-s.door.z).length() < 6.0 and absf(p.y-s.p.y) < 5 or p.distance_squared_to(s.p) < 90 and inside(p)): return s
	return {}
func tick(P: Play) -> void: # goods and staff exist only near the player
	t -= get_physics_process_delta_time(); var me := P.me_pos()
	for s in L: if s["in"] and s.has("man"): for h in [s.man]+s.get("men",[]): h.animate(get_physics_process_delta_time(),0,0)
	if t > 0: return
	t = 0.4
	for s in L:
		var d: float = s.p.distance_to(me); if s["in"] == null and d < 60 and s.k != "fuel": _fill(s); break
		elif s["in"] and d > 95: s["in"].queue_free(); s["in"] = null; s.erase("man"); s.erase("men")
func _fill(s: Dictionary) -> void:
	if s.k == "kawn": _library(s); return
	var N := Node3D.new(); s.node.add_child(N); s["in"] = N; var b := ML.MB.new(); var wd := Color(0.42,0.28,0.17); var r := RandomNumberGenerator.new(); r.seed = hash(s.k)
	b.bx(Vector3(4.6,0.55,3.4),Vector3(3.0,1.1,0.7),wd); b.bx(Vector3(4.6,1.12,3.4),Vector3(3.2,0.06,0.9),NAVY); b.bx(Vector3(5.7,1.32,3.4),Vector3(0.45,0.32,0.05),Color(0.03,0.03,0.04)); for q in [-3.0,1.0]: b.bx(Vector3(0,4.02,q),Vector3(9,0.05,0.22),Color(3,3,2.9))
	var m := Human.new().setup(G.look({"f":0 if s.k in ["tune","show"] else 1,"skin":1,"hair":5 if s.k in ["tune","show"] else 3,"hc":0,"top":18 if s.k == "tune" else 2,"tc":10,"bot":1,"pants":1,"shoe":0}),true); m.position = Vector3(4.6,0.03,4.15); N.add_child(m); s.man = m
	var g := logo(3.4); g.position = Vector3(-1.5,2.5,4.74); N.add_child(g)
	if s.k in ["official","store","acc"]:
		for q in 3: # models in the window
			var f := q%2; var tops: Array = {"official":[16,15,13],"store":[8,19,5],"acc":[4,10,7]}[s.k]; var l := {"f":1 if tops[q] == 16 else f,"skin":1,"face":q,"hair":14 if f or tops[q] == 16 else 6,"top":tops[q],"tc":[12,1,8][q],"bot":1,"pants":1,"shoe":3,"hat":[0,8,0][q] if s.k != "acc" else [3,6,5][q],"glasses":2 if s.k == "acc" else 0,"bag":1 if s.k == "acc" else 0,"neck":1}
			var h := Human.new().setup(G.look(l),true); var x: float = [-5.2,-3.2,3.4][q]; h.position = Vector3(x,0.23,-3.6); N.add_child(h); b.bx(Vector3(x,0.11,-3.6),Vector3(1.0,0.2,1.0),Color(0.92,0.92,0.92))
		for q in 3: # clothes rails and shelves
			b.bx(Vector3(-6.2,1.55,-1.6+q*2.2),Vector3(0.05,0.05,1.7),Color(0.5,0.5,0.52)); for e in 9: var c: Color = Wear.COL[r.randi()%16]; b.bx(Vector3(-6.2,1.14,-2.3+q*2.2+e*0.175),Vector3(0.46,0.72,0.07),c); b.bx(Vector3(-6.2,1.50,-2.3+q*2.2+e*0.175),Vector3(0.20,0.05,0.03),Color(0.5,0.5,0.52))
		for y in 4: b.bx(Vector3(-2.6,0.45+y*0.5,4.55),Vector3(4.4,0.04,0.42),wd); for e in 7: var c: Color = Wear.COL[r.randi()%16]; if y < 2: b.bx(Vector3(-4.4+e*0.6,0.45+y*0.5+0.09,4.5),Vector3(0.36,0.14,0.28),c)
	elif s.k == "moto": for q in 4: _veh(N,["pani","strom","liberty","duke"][q],Vector3(-5.0+q*2.7,0.03,-1.6),0.5,[1,0,9,2][q])
	elif s.k == "rent":
		_veh(N,"symbol",Vector3(-4.2,0.03,-0.6),0.35,0); _veh(N,"picanto",Vector3(-0.8,0.03,-1.2),0.35,5); b.bx(Vector3(5.6,1.7,4.72),Vector3(2.4,1.5,0.06),NAVY)
		for q in 12: b.bx(Vector3(4.7+(q%6)*0.36,2.15-(q/6)*0.62,4.66),Vector3(0.05,0.05,0.06),GOLD); b.bx(Vector3(4.7+(q%6)*0.36,1.98-(q/6)*0.62,4.66),Vector3(0.09,0.24,0.03),[Color(0.8,0.1,0.1),Color(0.1,0.4,0.8),Color(0.9,0.9,0.9)][q%3])
	elif s.k == "show": _veh(N,"f8",Vector3(-3.4,0.03,-0.6),0.55,4); _veh(N,"qashqai",Vector3(3.2,0.03,-1.7),-0.5,1)
	else:
		_veh(N,"golfr",Vector3(-2.6,0.62,-0.4),0.0,4); for z in [-1.2,1.2]: b.bx(Vector3(-2.6,0.55,-0.4+z*0.85),Vector3(1.4,0.10,0.5),GOLD); b.bx(Vector3(-2.6,0.27,-0.4+z*0.85),Vector3(0.24,0.5,0.24),Color(0.2,0.2,0.22))
		for q in 3: for y in 4: b.loft(Transform3D(Basis(),Vector3(1.6+q*0.75,0.03+y*0.22,3.9)),[[0,0.20,0.20],[0,0.33,0.33],[0.03,0.345,0.345],[0.18,0.345,0.345],[0.21,0.33,0.33],[0.21,0.20,0.20]],18,Color(0.03,0.03,0.033))
		b.bx(Vector3(6.3,0.5,0.6),Vector3(0.7,1.0,2.4),Color(0.62,0.06,0.06)); for q in 4: b.bx(Vector3(5.94,0.2+q*0.22,0.6),Vector3(0.02,0.02,2.2),Color(0.8,0.8,0.8))
	_mesh(b,N,90)
func _library(s: Dictionary) -> void: # shelves full of books, tables with the covers that are really sold, Rana at the desk and Melissa at the shelves
	var N := Node3D.new(); s.node.add_child(N); s["in"] = N; var b := ML.MB.new(); var wd := Color(0.45,0.28,0.15); var r := RandomNumberGenerator.new(); r.seed = 5; var SP := [Color(0.55,0.10,0.10),Color(0.10,0.22,0.50),Color(0.12,0.38,0.24),Color(0.80,0.58,0.16),Color(0.36,0.16,0.42),Color(0.85,0.82,0.74),Color(0.16,0.16,0.20),Color(0.72,0.34,0.14)]
	var run := func(o: Vector3, L2: float, side: bool) -> void: # one book case: along x at the back wall, along z at the side walls
		var S := func(p: Vector3, z: Vector3, c: Color) -> void: b.bx(o+(Vector3(p.z,p.y,p.x) if side else p),Vector3(z.z,z.y,z.x) if side else z,c)
		var f := -signf(o.x) if side else -1.0; S.call(Vector3(0,1.35,0),Vector3(L2,2.7,0.06),wd*0.6); for e in [-1,1]: S.call(Vector3(e*L2*0.5,1.35,f*0.17),Vector3(0.05,2.7,0.36),wd)
		for y in 7:
			S.call(Vector3(0,0.06+y*0.44,f*0.17),Vector3(L2,0.04,0.36),wd); if y == 6: continue
			var x := -L2*0.5+0.08
			while x < L2*0.5-0.10:
				if r.randf() < 0.07: x += r.randf_range(0.1,0.35); continue
				var w := r.randf_range(0.035,0.075); var h := r.randf_range(0.24,0.36); S.call(Vector3(x+w*0.5,0.08+y*0.44+h*0.5,f*0.16),Vector3(w*0.92,h,0.22),SP[r.randi()%SP.size()]*r.randf_range(0.8,1.1)); x += w
	run.call(Vector3(-2.6,0.03,4.74),3.6,false); run.call(Vector3(1.2,0.03,4.74),3.6,false); for z in [-2.4,0.6,3.0]: run.call(Vector3(-6.72,0.03,z),2.3,true)
	run.call(Vector3(6.72,0.03,-2.6),2.6,true); for q in [-3.0,1.0]: b.bx(Vector3(0,4.02,q),Vector3(9,0.05,0.22),Color(3,2.9,2.7))
	b.bx(Vector3(4.6,0.55,2.4),Vector3(3.0,1.1,0.7),KAWN); b.bx(Vector3(4.6,1.12,2.4),Vector3(3.2,0.06,0.9),wd); b.bx(Vector3(5.7,1.32,2.4),Vector3(0.45,0.32,0.05),Color(0.03,0.03,0.04)); for q in 4: b.bx(Vector3(3.6,1.18+q*0.05,2.4),Vector3(0.24,0.045,0.32),SP[q])
	var B := Books.L; for q in B.size(): # each title stands on the tables and in the window
		var x := -4.0+(q%5)*1.05 if q < 5 else -3.5+(q-5)*1.05; var z := -0.6 if q < 5 else 1.5; var h := Node3D.new(); h.position = Vector3(x,1.14,z); h.rotation.x = 0.35; N.add_child(h); _pic(h,"res://books/%s.webp"%B[q].id,Vector3(0,0,0),Vector2(0.44,0.66),70); b.box(Transform3D(Basis(Vector3.RIGHT,0.35),Vector3(x,1.14,z+0.035)),Vector3(0.45,0.67,0.05),Color(str(B[q].bg)))
		if q < 6: _pic(N,"res://books/%s.webp"%B[q].id,Vector3([-5.9,-4.05,-2.2,2.2,4.05,5.9][q],1.35,-4.55),Vector2(0.80,1.2),90); b.bx(Vector3([-5.9,-4.05,-2.2,2.2,4.05,5.9][q],1.35,-4.51),Vector3(0.84,1.24,0.05),Color(0.95,0.94,0.90)); b.bx(Vector3([-5.9,-4.05,-2.2,2.2,4.05,5.9][q],0.38,-4.45),Vector3(0.9,0.7,0.35),wd)
	for z in [-0.5,1.6]: b.bx(Vector3(-1.9,0.76,z),Vector3(5.6,0.06,0.8),wd); for x in [-4.5,0.7]: for e in [-0.3,0.3]: b.bx(Vector3(x,0.38,z+e),Vector3(0.07,0.74,0.07),wd*0.8)
	_pic(N,"res://books/poster.webp",Vector3(4.6,2.55,4.74),Vector2(2.0,2.0),70); b.bx(Vector3(4.6,2.55,4.77),Vector3(2.12,2.12,0.05),wd); _txt(N,"قصص · كتب · روايات",Vector3(-0.8,3.35,4.72),64,0.42,KAWN,60)
	var W2 := [["رنا",{"f":1,"skin":1,"face":1,"hair":12,"hc":0,"top":4,"tc":4,"bot":1,"pants":1,"shoe":6,"neck":0,"glasses":4},Vector3(4.6,0.03,3.3),0.0],["مليسا",{"f":1,"skin":1,"face":2,"hair":2,"hc":1,"top":6,"tc":12,"bot":5,"pants":3,"shoe":6,"neck":0,"glasses":0},Vector3(1.9,0.03,0.4),0.5]]; var H2 := []
	for q in W2: var m := Human.new().setup(G.look(q[1]),true); m.position = q[2]; m.rotation.y = q[3]; N.add_child(m); H2.append(m); _txt(N,q[0],q[2]+Vector3(0,1.98,0),64,0.17,GOLD.lerp(Color.WHITE,0.35),14); (N.get_child(N.get_child_count()-1) as Label3D).billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.man = H2[0]; s.men = [H2[1]]; _mesh(b,N,90)
func _veh(N: Node3D, id: String, p: Vector3, yaw: float, c: int) -> void: var v := CarVis.new().setup(id,G.PAINT[c],int(G.car(id).get("w",0))); v.position = p; v.rotation.y = yaw; N.add_child(v); v.light(); if v.bike: v.body.rotation.z = 0.10
