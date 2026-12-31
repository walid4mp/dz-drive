class_name MapView extends Control
# The city map: pan with one finger, zoom with two (or the wheel), tap a place or any street to select it.
var P: Play; var W: World; var cb: Callable; var c := Vector2.ZERO; var z := 0.3; var moved := 0.0; var tc := {}; var F := {}; var pd := 0.0
var sel := {}; var pois := []; var only := ""; var prev := PackedVector2Array(); var shown := []; var vec := {}; var made := 0; var goal := Vector2.INF; var goz := 0.0
const RC := [Color(0.95,0.55,0.18),Color(0.97,0.70,0.25),Color(0.99,0.83,0.40),Color(1.0,0.92,0.62),Color.WHITE,Color.WHITE,Color(0.93,0.93,0.92),Color(0.80,0.74,0.64),Color(0.80,0.74,0.64),Color(0.90,0.45,0.15)]
func _init(p: Play, f: Callable) -> void: P = p; W = p.W; cb = f; clip_contents = true; mouse_filter = MOUSE_FILTER_STOP; var m := P.me_pos(); c = Vector2(m.x,m.z); z = 0.36 if W.geo else 0.33; texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
func w2s(p: Vector2) -> Vector2: return size/2+(p-c)*z
func s2w(p: Vector2) -> Vector2: return c+(p-size/2)/z
func zmax() -> float: return 3.2 if W.geo and W.scale_km == 1 else 1.6
func fly(p: Vector3, zz := 0.0, up := 0.0) -> void: goz = zz if zz > 0 else z; goal = Vector2(p.x,p.z+up/goz)
func _process(dt: float) -> void:
	if goal != Vector2.INF:
		var k := 1.0-exp(-9.0*dt); c = c.lerp(goal,k); z = lerpf(z,goz,k); queue_redraw(); if c.distance_to(goal)*z < 1.0 and absf(z-goz) < 0.004: goal = Vector2.INF
	made = 0
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]: zoom(1.2 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 0.83,e.position)
	elif e is InputEventScreenTouch:
		goal = Vector2.INF
		if e.pressed:
			F[e.index] = e.position; pd = 0.0; if F.size() == 1: moved = 0.0
		else:
			if F.size() == 1 and moved < 14: _pick(e.position)
			F.erase(e.index); pd = 0.0
	elif e is InputEventScreenDrag and F.has(e.index):
		F[e.index] = e.position; moved += e.relative.length()
		if F.size() == 1: c -= e.relative/z; queue_redraw()
		elif F.size() == 2: var v := F.values(); var d: float = v[0].distance_to(v[1]); if pd > 0: zoom(d/pd,(v[0]+v[1])*0.5)
		if F.size() == 2: var v := F.values(); pd = v[0].distance_to(v[1])
func zoom(f: float, at := Vector2.INF) -> void:
	if at == Vector2.INF: at = size/2
	goal = Vector2.INF; var w := s2w(at); z = clampf(z*f,0.012 if W.geo else 0.2,zmax()); c = w-(at-size/2)/z; queue_redraw()
func _pick(p: Vector2) -> void:
	var b := {}; var bd := 30.0; for s in shown: var d: float = s[0].distance_to(p); if d < bd: bd = d; b = s[1]
	if b.is_empty(): var w := s2w(p); var q := W.inside(Vector3(w.x,0,w.y)); b = P.plc.at_point(q)
	G.snd("click"); select(b); cb.call(b)
func select(e: Dictionary) -> void: sel = e; prev = PackedVector2Array(); queue_redraw()
func _tx(t: String, p: Vector2, fs: int, col := Color.WHITE) -> void: var f := UI.font(); draw_string_outline(f,p-Vector2(130,0),t,HORIZONTAL_ALIGNMENT_CENTER,260,fs,6,Color(0.02,0.05,0.12,0.9)); draw_string(f,p-Vector2(130,0),t,HORIZONTAL_ALIGNMENT_CENTER,260,fs,col)
static func _quad(v: PackedVector2Array, cl: PackedColorArray, ix: PackedInt32Array, a: Vector2, b: Vector2, h: float, col: Color) -> void:
	var d := (b-a).normalized()*h; var r := Vector2(-d.y,d.x); a -= d*0.8; b += d*0.8; var k := v.size(); v.append(a+r); v.append(b+r); v.append(b-r); v.append(a-r); for q in 4: cl.append(col)
	ix.append_array([k,k+1,k+2,k,k+2,k+3])
func _vec(k: Vector2i) -> ArrayMesh: # one map square drawn from the real streets and footprints: sharp at every zoom
	if vec.has(k): return vec[k]
	if made >= 2: queue_redraw(); return null
	made += 1; var g: GeoWorld = W; var v := PackedVector2Array(); var cl := PackedColorArray(); var ix := PackedInt32Array(); vec[k] = null
	if k.x >= 0 and k.y >= 0 and k.x < g.NCX and k.y < g.NCZ:
		for q in g.shops._polys(k):
			var t := Geometry2D.triangulate_polygon(q[1]); var n := v.size(); var col := Color(0.74,0.67,0.60) if q[0].get_area() > 9 else Color(0.62,0.58,0.54); for p in q[1]: v.append(p); cl.append(col)
			for i in t: ix.append(n+i)
		var ci := k.y*g.NCX+k.x; var S := []
		for i in range(g.pofs[ci],g.pofs[ci+1]):
			var e := g.pcs[3*i]; for q in range(g.eof[e]+g.pcs[3*i+1],g.eof[e]+g.pcs[3*i+2]): S.append([g.ecls(e),Vector2(g.ept[2*q],g.ept[2*q+1]),Vector2(g.ept[2*q+2],g.ept[2*q+3]),g.ew(e)*0.5])
		S.sort_custom(func(a,b): return a[0] > b[0]); for s in S: _quad(v,cl,ix,s[1],s[2],s[3]+0.9,Color(0.62,0.60,0.58))
		for s in S: _quad(v,cl,ix,s[1],s[2],s[3],RC[s[0]])
	if ix.is_empty(): return null
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_COLOR] = cl; a[Mesh.ARRAY_INDEX] = ix; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a); vec[k] = m; queue_redraw(); return m
func _streets() -> void: # names lie along their street
	var g: GeoWorld = W; var used := {}; var a := g.ck(s2w(Vector2.ZERO).x,s2w(Vector2.ZERO).y); var b := g.ck(s2w(size).x,s2w(size).y); var f := UI.font(false); var ar := int(G.s.lang) == 0; var cell := {}
	for y in range(maxi(0,a.y),mini(g.NCZ-1,b.y)+1): for x in range(maxi(0,a.x),mini(g.NCX-1,b.x)+1):
		var ci := y*g.NCX+x
		for i in range(g.pofs[ci],g.pofs[ci+1]):
			var e := g.pcs[3*i]; var id := g.enm[e]; if used.has(id) and used[id] > 2: continue
			var s := str(g.names[id]).split("|"); var t := s[0] if (ar or s[-1] == "") and s[0] != "" else s[-1]; if t == "": continue
			var m := g.eof[e]+(g.pcs[3*i+1]+g.pcs[3*i+2])/2; if m+1 >= g.eof[e+1]: m -= 1
			var p := Vector2(g.ept[2*m],g.ept[2*m+1]); var q := Vector2(g.ept[2*m+2],g.ept[2*m+3]); var o := w2s((p+q)*0.5); if not Rect2(Vector2(40,30),size-Vector2(80,60)).has_point(o): continue
			var kc := Vector2i(o/Vector2(150,46)); if cell.has(kc): continue
			cell[kc] = 1; used[id] = int(used.get(id,0))+1; var an := (q-p).angle(); if an > PI/2: an -= PI
			if an < -PI/2: an += PI
			draw_set_transform(o,an); draw_string_outline(f,Vector2(-110,5),t,HORIZONTAL_ALIGNMENT_CENTER,220,15,5,Color(1,1,1,0.9)); draw_string(f,Vector2(-110,5),t,HORIZONTAL_ALIGNMENT_CENTER,220,15,Color(0.16,0.18,0.26)); draw_set_transform(Vector2.ZERO)
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color(0.10,0.30,0.42) if not W is GeoWorld or not W.M.get("dry",0) else Color(0.80,0.77,0.68)); var full := W is GeoWorld and W.scale_km == 1
	if W is GeoWorld:
		var g: GeoWorld = W; var o: Vector2 = w2s(Vector2(g.X0,g.Z0)); draw_texture_rect(g.over,Rect2(o,Vector2((g.NX-1)*g.CE,(g.NZ-1)*g.CE)*z),false)
		if z > 0.07:
			var a := (s2w(Vector2.ZERO)-Vector2(g.X0,g.Z0))/g.tmpx; var b := (s2w(size)-Vector2(g.X0,g.Z0))/g.tmpx
			for i in range(maxi(0,floori(a.x)),mini(g.tnx-1,floori(b.x))+1): for j in range(maxi(0,floori(a.y)),mini(g.tnz-1,floori(b.y))+1):
				var k := Vector2i(i,j); if not tc.has(k): var im := g.tile_img(i,j); if im: im.generate_mipmaps(); tc[k] = ImageTexture.create_from_image(im)
				if tc.has(k): draw_texture_rect(tc[k],Rect2(o+Vector2(i,j)*g.tmpx*z,Vector2.ONE*(g.tmpx*z+0.5)),false)
		if full and z > 0.62:
			var a := g.ck(s2w(Vector2.ZERO).x,s2w(Vector2.ZERO).y); var b := g.ck(s2w(size).x,s2w(size).y)
			for y in range(a.y,b.y+1): for x in range(a.x,b.x+1): var m := _vec(Vector2i(x,y)); if m: draw_mesh(m,null,Transform2D(Vector2(z,0),Vector2(0,z),w2s(Vector2.ZERO)))
			if z > 0.8: _streets()
	else: draw_texture_rect(W.map_tex,Rect2(w2s(Vector2(-900,-900)),Vector2.ONE*1800*z),false)
	for R in [[P.route,Color(0.10,0.45,1)],[prev,Color(0.55,0.25,0.95)]]:
		if R[0].size() < 2: continue
		var r := PackedVector2Array(); var lq := Vector2.INF; for q in R[0]: var s := w2s(q); if s.distance_to(lq) > 2.0 or lq == Vector2.INF: r.append(s); lq = s
		if r.size() > 1: draw_polyline(r,Color(1,1,1,0.8),10,true); draw_polyline(r,R[1],6,true)
	for g in W.gates(): UI.ico(self,"road",w2s(Vector2(g[0].x,g[0].z)),12,UI.GRN.lightened(0.3))
	_pois(full)
	if P.tr and P.tr.fl: for q in P.tr.fl.pos: var fp := w2s(Vector2(q[0].x,q[0].z)); draw_circle(fp,12,Color(0.02,0.05,0.12)); UI.ico(self,"bus" if int(G.car(q[1]).k) == 7 else "truck",fp,9,UI.YEL); if z > 0.05: _tx(q[2],fp+Vector2(0,27),14,UI.YEL)
	if P.beacon.visible: UI.ico(self,"pin",w2s(Vector2(P.target.x,P.target.z))+Vector2(0,-14),17,UI.RED)
	for id in P.remotes: if P.remotes[id].tag.visible: var t: Vector3 = P.remotes[id].tag.position; draw_circle(w2s(Vector2(t.x,t.z)),7,Color(0.75,0.45,1)); _tx(P.remotes[id].tag.text,w2s(Vector2(t.x,t.z))+Vector2(0,24),14)
	if not P.driving: var cp := w2s(Vector2(P.pos.x,P.pos.z)); draw_circle(cp,14,Color.WHITE); draw_circle(cp,12.5,UI.BLU); UI.ico(self,"moto" if P.car.bike else "car",cp,9,Color.WHITE)
	var m := P.me_pos(); var pp := w2s(Vector2(m.x,m.z)); var f := P.fwd(P.yaw if P.driving else P.hyaw); var a2 := Vector2(f.x,f.z); var s := Vector2(-a2.y,a2.x); draw_circle(pp,15,Color(0,0,0,0.5)); draw_colored_polygon(PackedVector2Array([pp+a2*14,pp-a2*9+s*9,pp-a2*4,pp-a2*9-s*9]),Color(0.2,1,0.45)); draw_rect(Rect2(Vector2.ZERO,size),UI.YEL,false,3)
	if not sel.is_empty() and sel.r == G.region: UI.ico(self,"pin",w2s(Vector2(sel.p.x,sel.p.z))+Vector2(0,-16),20,UI.PUR.lightened(0.2))
	if W.geo: draw_string_outline(UI.font(),Vector2(12,18),"© OpenStreetMap contributors · Overture Maps Foundation · Google Open Buildings",HORIZONTAL_ALIGNMENT_LEFT,-1,12,4,Color(1,1,1,0.6)); draw_string(UI.font(),Vector2(12,18),"© OpenStreetMap contributors · Overture Maps Foundation · Google Open Buildings",HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color(0.05,0.08,0.15))
	var km := W.scale_km; for d in [50.0,100.0,200.0,500.0,1000.0,2000.0,5000.0,10000.0,50000.0,100000.0]: # scale bar
		var w: float = d/km*z; if w > 60 or d == 100000.0: var y := size.y-14; draw_rect(Rect2(Vector2(size.x-w-20,y-5),Vector2(w,5)),Color(0.03,0.06,0.14)); _tx("%d m"%int(d) if d < 1000 else "%d km"%int(d/1000),Vector2(size.x-w/2-20,y-10),14); break
func _pois(full: bool) -> void: # the closer the map, the more it tells; names never pile up
	shown = []; var boxes := []; var cell := {}; var R := Rect2(-20,-20,size.x+40,size.y+40); var L := pois; var kz := 1.0 if full else 0.35
	for lv in 3:
		for e in L:
			if e.r != G.region or only != "" and e.k != only: continue
			var big: bool = e.k == "hood" or e.has("top"); var rank := 0 if e.has("top") or not sel.is_empty() and e.id == sel.id else 1 if big or only != "" else 2; if rank != lv: continue
			if only == "" and (rank == 1 and z < 0.05*kz or rank == 2 and z < (0.45 if e.k in ["fuel","health","air","trans","work"] else 0.8 if e.k != "park" else 1.3)*kz): continue
			var q := w2s(Vector2(e.p.x,e.p.z)); if not R.has_point(q): continue
			var kc := Vector2i(q/Vector2(34,30)); if cell.has(kc): continue
			cell[kc] = 1; shown.append([q,e]); var K: Array = Places.KIND[e.k]; var r := 11.0 if rank < 2 else 9.5
			draw_circle(q,r+2,Color.WHITE); draw_circle(q,r,K[4]); UI.ico(self,"star" if G.s.favp.has(e.id) else K[3],q,r*0.62,Color.WHITE)
			if (z > (0.03 if full else 0.012) or rank == 0) and (rank < 2 or z > 1.0*kz):
				var t := G.tr3(e.n).left(30); var fs := 15 if rank < 2 else 13; var lw := UI.font().get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x; var br := Rect2(q+Vector2(-lw/2-4,14),Vector2(lw+8,19)); if boxes.any(func(b): return b.intersects(br)): continue
				boxes.append(br); _tx(t,q+Vector2(0,28),fs)
