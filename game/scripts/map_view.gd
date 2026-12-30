class_name MapView extends Control
# pan with one finger, zoom with two (or the wheel), tap to set a GPS destination
var P: Play; var W: World; var cb: Callable; var c := Vector2.ZERO; var z := 0.3; var moved := 0.0; var tc := {}; var F := {}; var pd := 0.0; var sel = null
func _init(p: Play, f: Callable) -> void: P = p; W = p.W; cb = f; clip_contents = true; mouse_filter = MOUSE_FILTER_STOP; var m := P.me_pos(); c = Vector2(m.x,m.z); z = 0.36 if W.geo else 0.33; texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
func w2s(p: Vector2) -> Vector2: return size/2+(p-c)*z
func s2w(p: Vector2) -> Vector2: return c+(p-size/2)/z
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]: _zoom(1.2 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 0.83,e.position)
	elif e is InputEventScreenTouch:
		if e.pressed:
			F[e.index] = e.position; pd = 0.0; if F.size() == 1: moved = 0.0
		else:
			if F.size() == 1 and moved < 14: _pick(e.position)
			F.erase(e.index); pd = 0.0
	elif e is InputEventScreenDrag and F.has(e.index):
		F[e.index] = e.position; moved += e.relative.length()
		if F.size() == 1: c -= e.relative/z; queue_redraw()
		elif F.size() == 2: var v := F.values(); var d: float = v[0].distance_to(v[1]); if pd > 0: _zoom(d/pd,(v[0]+v[1])*0.5)
		if F.size() == 2: var v := F.values(); pd = v[0].distance_to(v[1])
func _zoom(f: float, at: Vector2) -> void: var w := s2w(at); z = clampf(z*f,0.012 if W.geo else 0.2,1.6); c = w-(at-size/2)/z; queue_redraw()
func _pick(p: Vector2) -> void:
	if sel != null and Rect2(size.x/2-150,size.y-70,300,56).has_point(p): cb.call(sel[0],sel[1]); return
	var w := s2w(p); var n := ""; for d in W.dests(): if w2s(Vector2(d[1].x,d[1].z)).distance_to(p) < 26: n = G.tr3(d[0]); w = Vector2(d[1].x,d[1].z); break
	if n == "": n = W.street(Vector3(w.x,0,w.y)); if n == "": n = "%.1f km"%(w.distance_to(Vector2(P.me_pos().x,P.me_pos().z))*W.scale_km/1000)
	G.snd("click"); sel = [Vector3(w.x,0,w.y),n]; queue_redraw()
func _tx(t: String, p: Vector2, fs: int, col := Color.WHITE) -> void: var f := UI.font(); draw_string_outline(f,p-Vector2(120,0),t,HORIZONTAL_ALIGNMENT_CENTER,240,fs,6,Color(0.02,0.05,0.12,0.9)); draw_string(f,p-Vector2(120,0),t,HORIZONTAL_ALIGNMENT_CENTER,240,fs,col)
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color(0.10,0.30,0.42))
	if W is GeoWorld:
		var g: GeoWorld = W; var o: Vector2 = w2s(Vector2(g.X0,g.Z0)); draw_texture_rect(g.over,Rect2(o,Vector2((g.NX-1)*g.CE,(g.NZ-1)*g.CE)*z),false)
		if z > 0.07:
			var a := (s2w(Vector2.ZERO)-Vector2(g.X0,g.Z0))/g.tmpx; var b := (s2w(size)-Vector2(g.X0,g.Z0))/g.tmpx
			for i in range(maxi(0,floori(a.x)),mini(g.tnx-1,floori(b.x))+1): for j in range(maxi(0,floori(a.y)),mini(g.tnz-1,floori(b.y))+1):
				var k := Vector2i(i,j); if not tc.has(k): var im := g.tile_img(i,j); im.generate_mipmaps(); tc[k] = ImageTexture.create_from_image(im)
				draw_texture_rect(tc[k],Rect2(o+Vector2(i,j)*g.tmpx*z,Vector2.ONE*(g.tmpx*z+0.5)),false)
	else: draw_texture_rect(W.map_tex,Rect2(w2s(Vector2(-900,-900)),Vector2.ONE*1800*z),false)
	if P.route.size() > 1: var r := PackedVector2Array(); for q in P.route: r.append(w2s(q)); if r.size() == P.route.size(): draw_polyline(r,Color(0.10,0.45,1),6,true)
	for d in W.dests(): var q := w2s(Vector2(d[1].x,d[1].z)); if Rect2(-60,-30,size.x+120,size.y+60).has_point(q): UI.ico(self,"star" if G.s.lm.has(d[0][2]) else "pin",q+Vector2(0,-8),10,UI.YEL); if z > (0.03 if W.scale_km == 1 else 0.012): _tx(G.tr3(d[0]),q+Vector2(0,18),14)
	for g in W.gates(): UI.ico(self,"road",w2s(Vector2(g[0].x,g[0].z)),12,UI.GRN.lightened(0.3))
	if P.beacon.visible: UI.ico(self,"pin",w2s(Vector2(P.target.x,P.target.z))+Vector2(0,-14),17,UI.RED)
	for id in P.remotes: if P.remotes[id].tag.visible: var t: Vector3 = P.remotes[id].tag.position; draw_circle(w2s(Vector2(t.x,t.z)),7,Color(0.75,0.45,1)); _tx(P.remotes[id].tag.text,w2s(Vector2(t.x,t.z))+Vector2(0,24),14)
	if not P.driving: UI.ico(self,"car",w2s(Vector2(P.pos.x,P.pos.z)),12,UI.BLU)
	var m := P.me_pos(); var pp := w2s(Vector2(m.x,m.z)); var f := P.fwd(P.yaw if P.driving else P.hyaw); var a2 := Vector2(f.x,f.z); var s := Vector2(-a2.y,a2.x); draw_circle(pp,15,Color(0,0,0,0.5)); draw_colored_polygon(PackedVector2Array([pp+a2*14,pp-a2*9+s*9,pp-a2*4,pp-a2*9-s*9]),Color(0.2,1,0.45)); draw_rect(Rect2(Vector2.ZERO,size),UI.YEL,false,3)
	if W.geo: draw_string(UI.font(),Vector2(12,size.y-10),"© OpenStreetMap contributors · Overture Maps Foundation",HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color(0.05,0.08,0.15))
	if sel != null: UI.ico(self,"pin",w2s(Vector2(sel[0].x,sel[0].z))+Vector2(0,-14),18,UI.PUR.lightened(0.2)); draw_style_box(UI.box(UI.GRN,12),Rect2(size.x/2-150,size.y-70,300,56)); draw_string(UI.font(),Vector2(size.x/2-140,size.y-35),"GPS  "+str(sel[1]),HORIZONTAL_ALIGNMENT_CENTER,280,20)
