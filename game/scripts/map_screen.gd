class_name MapScreen extends RefCounted
# The map of the phone and of the map button: search, kinds, discovered and favourite places, a card for the chosen place,
# drive there with the GPS or travel at once, and invite friends to the spot.
var M: Node; var V: MapView; var root: Control; var card: Control; var list: VBoxContainer; var tab := 0; var q := ""; var kind := ""; var foot := false; var chips := {}; var tabs := []; var frees := 0
func _init(m: Node) -> void: M = m
static func A(a: String, f: String, e: String) -> String: return [a,f,e][int(G.s.lang)]
static func kmt(d: float) -> String: return "%d %s"%[int(d),G.t("m")] if d < 1000 else "%.1f %s"%[d/1000.0,A("كم","km","km")]
func close() -> void: M._ingame = false; M.resume()
func open() -> void:
	M.freeze(); M._ingame = true; M.scr = "citymap"; var P: Play = M.P; var W: World = M.W
	var c: Control = M.frame(G.t("map")+" · "+G.tr3(G.REG[G.region].n),"pin",close,0.72); var h := Control.new(); h.layout_direction = Control.LAYOUT_DIRECTION_LTR; h.mouse_filter = Control.MOUSE_FILTER_IGNORE; UI.put(c,h,[0,0,1,1],[0,0,0,0]); root = h
	V = MapView.new(P,pick); V.pois = P.plc.L; UI.put(h,V,[0,0,1,1],[24,88,-392,-20])
	var z := UI.vb(8); for e in [["plus",func(): V.zoom(1.6)],["minus",func(): V.zoom(0.625)],["aim",func(): V.fly(P.me_pos(),maxf(V.z,0.5))],["car",func(): V.fly(P.pos,maxf(V.z,0.5))]]: z.add_child(UI.btn("",Color(0.05,0.10,0.20,0.92),e[1],e[0],Vector2(54,50),20,0.0))
	UI.put(h,z,[1,0,1,0],[-456,100,-402,340])
	var v := UI.vb(7); v.layout_direction = M.dirn(); UI.put(h,v,[1,0,1,1],[-378,88,-20,-20])
	var sb := LineEdit.new(); sb.placeholder_text = A("ابحث عن حي أو شارع أو معلم","Quartier, rue, lieu…","District, street, place…"); sb.custom_minimum_size = Vector2(356,48); sb.add_theme_font_size_override("font_size",18); sb.add_theme_stylebox_override("normal",UI.box(Color(1,1,1,0.12),10)); sb.text = q; sb.clear_button_enabled = true; v.add_child(sb); sb.text_changed.connect(func(t): q = t; fill())
	var th := UI.hb(6); v.add_child(th); tabs = []
	for k in 4: var b := UI.btn([A("الأماكن","Lieux","Places"),A("المكتشفة","Découverts","Found"),A("المفضلة","Favoris","Saved"),A("المدن","Villes","Cities")][k],UI.SLT,func(): tab = k; _tabs(); fill(),"",Vector2(84.5,42),14,0.0); th.add_child(b); tabs.append(b)
	var g := GridContainer.new(); g.columns = 8; g.add_theme_constant_override("h_separation",5); g.add_theme_constant_override("v_separation",5); v.add_child(g); chips = {}
	for k in Places.KIND: var b := UI.btn("",Places.KIND[k][4],func(): kind = "" if kind == k else k; _tabs(); fill(),Places.KIND[k][3],Vector2(40,38),16,0.0); b.tooltip_text = Places.KIND[k][int(G.s.lang)]; g.add_child(b); chips[k] = b
	var sc := ScrollContainer.new(); sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; sc.size_flags_vertical = Control.SIZE_EXPAND_FILL; v.add_child(sc); list = UI.vb(5); list.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sc.add_child(list)
	var b3 := UI.hb(6); v.add_child(b3); b3.add_child(UI.btn(G.t("algmap"),UI.GRN,func(): M.algeria(M.citymap),"road",Vector2(175,44),14,0.0)); b3.add_child(UI.btn(A("مكاني السابق","Retour","Last place"),Color(0.45,0.26,0.02) if G.s.back.size() == 7 else UI.SLT,back,"reset",Vector2(175,44),14,0.0))
	_tabs(); fill()
func back() -> void:
	if G.s.back.size() != 7: M.toast(A("لا يوجد مكان سابق بعد","Aucun lieu précédent","No earlier place yet")); return
	pick(Places.unpack(G.s.back))
func _tabs() -> void:
	for k in 4: tabs[k].modulate = Color(1.7,1.4,0.5) if k == tab else Color.WHITE
	for k in chips: chips[k].modulate = Color.WHITE if kind == "" or kind == k else Color(1,1,1,0.35)
	V.only = kind; V.queue_redraw()
func entries() -> Array:
	var P: Play = M.P; var me := P.me_pos(); var L := []
	if q.strip_edges().length() >= 2: return P.plc.find(q,me).filter(func(e): return kind == "" or e.k == kind).slice(0,60)
	match tab:
		0: L = P.plc.L.filter(func(e): return (e.k == kind) if kind != "" else (e.has("top") or e.k in ["hood","sight","air"]))
		1: L = G.s.disc.values().map(func(a): return Places.unpack(a)).filter(func(e): return kind == "" or e.k == kind)
		2: L = G.s.favp.values().map(func(a): return Places.unpack(a)).filter(func(e): return kind == "" or e.k == kind)
	var r := G.region; L.sort_custom(func(a,b): return (0.0 if a.r == r else 1e9*(1+a.r))+a.p.distance_to(me)-(4000.0 if a.has("top") else 0.0) < (0.0 if b.r == r else 1e9*(1+b.r))+b.p.distance_to(me)-(4000.0 if b.has("top") else 0.0)); return L.slice(0,70)
func fill() -> void:
	for n in list.get_children(): n.queue_free()
	var me: Vector3 = M.P.me_pos()
	if tab == 3 and q.strip_edges().length() < 2:
		for k in [8,1,0,2,3,9,4,5,6,7]: list.add_child(UI.btn(G.tr3(G.REG[k].n),UI.GRN if k == G.region else Color(0.08,0.15,0.28),func(): _city(k),"road" if k in [7,8] else "pin",Vector2(346,46),17,0.0))
		return
	var L := entries()
	if L.is_empty(): var l := UI.label(A("لا توجد نتائج","Aucun résultat","Nothing here") if tab == 0 or q != "" else A("زر الأحياء والمعالم لتظهر هنا","Visitez des lieux pour les voir ici","Visit places to see them here") if tab == 1 else A("اضغط النجمة في بطاقة أي مكان لحفظه","Touchez l'étoile d'un lieu pour le garder","Tap the star on a place to keep it"),16,false,Color(0.8,0.88,1)); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = 340; list.add_child(l)
	for e in L:
		var K: Array = Places.KIND[e.k]; var t := G.tr3(e.n).left(26); var d: String = kmt(e.p.distance_to(me)*M.W.scale_km) if e.r == G.region else G.tr3(G.REG[e.r].n).split(" ")[0]; var b := UI.btn("",Color(0.08,0.15,0.28),pick.bind(e),"",Vector2(346,44),16,0.0); var h := UI.hb(8); h.set_anchors_preset(Control.PRESET_FULL_RECT); h.offset_left = 10; h.offset_right = -10; h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(UI.Ico.new(K[3],22,K[4].lightened(0.35))); h.add_child(UI.label(t,16,true)); h.add_child(UI.spacer()); h.add_child(UI.label(d,14,false,Color(0.7,0.82,1))); b.add_child(h); list.add_child(b)
func _city(r: int) -> void:
	if r == G.region: return
	pick({"id":"c%d"%r,"n":G.REG[r].n,"k":"hood","s":"city","r":r,"p":Vector3.INF})
func pick(e: Dictionary) -> void:
	var P: Play = M.P; V.select(e); if e.r == G.region: V.fly(e.p,maxf(V.z,0.5),120.0); V.prev = _way(e)
	if card and is_instance_valid(card): card.queue_free()
	var near: bool = e.r == G.region; var city: bool = e.p == Vector3.INF; var p := UI.panel(Color(0.03,0.07,0.15,0.97),16,Places.KIND[e.k][4]); card = p; var h := UI.hb(14); p.add_child(h); h.layout_direction = M.dirn()
	h.add_child(picture(e)); var v := UI.vb(4); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(v); var top := UI.hb(8); v.add_child(top); var nm := UI.label(G.tr3(e.n),21,true,UI.YEL); nm.clip_text = true; nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL; top.add_child(nm)
	if not city: var st := UI.btn("",UI.YEL if Places.fav(e) else Color(0.12,0.18,0.30),func(): Places.set_fav(e); pick(e); fill(),"star",Vector2(44,38),16,0.0); top.add_child(st)
	top.add_child(UI.btn("",UI.SLT,func(): card.queue_free(); V.select({}),"x",Vector2(44,38),16,0.0))
	var road := 0.0; for k in range(1,V.prev.size()): road += V.prev[k].distance_to(V.prev[k-1])
	var sub: String = G.tr3(Places.SUB[e.s][1])+"  ·  "+G.tr3(G.REG[e.r].n); var hd: Dictionary = P.plc.nearest_hood(e.p) if near and e.k != "hood" else {}; if not hd.is_empty(): sub = G.tr3(Places.SUB[e.s][1])+"  ·  "+G.tr3(hd.n)
	var sl := UI.label(sub,15,false,Color(0.8,0.88,1)); sl.clip_text = true; v.add_child(sl)
	if near: v.add_child(UI.label(A("مباشرة ","À vol d'oiseau ","Direct ")+kmt(e.p.distance_to(P.me_pos())*M.W.scale_km)+("   ·   "+A("بالطريق ","par la route ","by road ")+kmt(road*M.W.scale_km) if road > 0 else ""),15,true))
	var ih := UI.hb(10); v.add_child(ih); if near and not city: for k in P.plc.info(e).slice(0,6): ih.add_child(UI.Ico.new(Places.KIND[k[0]][3],18,Places.KIND[k[0]][4].lightened(0.4))); ih.add_child(UI.label(str(k[1]),14))
	if city: var ds := UI.label(G.tr3(G.REG[e.r].d),14,false,Color(0.82,0.9,1)); ds.clip_text = true; v.add_child(ds)
	var o := UI.hb(6); v.add_child(o); for k in 2: o.add_child(UI.btn([A("مع مركبتي","Avec mon véhicule","With my vehicle"),A("سيراً على الأقدام","À pied","On foot")][k],UI.GRN if foot == (k == 1) else Color(0.12,0.18,0.30),func(): foot = k == 1; pick(e),["car","person"][k],Vector2(168,36),13,0.0))
	if not P.driving and near: o.add_child(UI.btn(A("إلى مركبتي","À mon véhicule","To my vehicle"),Color(0.12,0.18,0.30),func(): M.to_vehicle(),"key",Vector2(130,36),13,0.0))
	var b := UI.hb(8); v.add_child(b); b.add_child(UI.btn(A("الانتقال إلى المكان","Aller à ce lieu","Travel there"),UI.YEL,func(): M.teleport(e,foot),"play",Vector2(222,50),17,0.0))
	if near: b.add_child(UI.btn("GPS Navigation" if int(G.s.lang) != 0 else "ملاحة GPS",UI.BLU,func(): gps(e),"pin",Vector2(168,50),16,0.0))
	if Net.active and Net.peers.size() > 0 and not city: b.add_child(UI.btn(A("دعوة","Inviter","Invite"),UI.PUR,func(): invite(e),"users",Vector2(110,50),15,0.0))
	UI.put(root,p,[0,1,1,1],[36,-226,-404,-32]); p.grow_vertical = Control.GROW_DIRECTION_BEGIN
func _way(e: Dictionary) -> PackedVector2Array: return M.W.route(M.P.me_pos(),e.p) if M.P.me_pos().distance_to(e.p) > 40 else PackedVector2Array()
func gps(e: Dictionary) -> void:
	if not G.s.job.is_empty() or M.P.ms != "": M.toast(A("لديك مهمة جارية تستعمل الملاحة","Une mission utilise déjà le GPS","A mission is using the GPS")); return
	M.P.go_to(e.p,G.tr3(e.n)); close()
func invite(e: Dictionary) -> void:
	for id in Net.peers: Net.send(id,"meet",[float(e.r),e.p.x,e.p.z])
	M.toast(A("أُرسلت الدعوة إلى الأصدقاء","Invitation envoyée","Invitation sent"))
static func pname(r: int, fr: String) -> String: # plain ascii file name of a preview
	var o := ""; for q in Places.norm(fr): o += q if q in "abcdefghijklmnopqrstuvwxyz0123456789" else "_"
	return "res://prev/%d_%s.jpg"%[r,o]
static func pic(e: Dictionary) -> String: # a picture taken in the game at that very place
	var f := pname(e.r,str(e.n[1])); return f if ResourceLoader.exists(f) else ""
func picture(e: Dictionary) -> Control:
	var t := TextureRect.new(); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; t.custom_minimum_size = Vector2(230,150); t.size_flags_vertical = Control.SIZE_SHRINK_CENTER; t.clip_contents = true; var f := pic(e)
	if e.s == "city": f = pic({"r":e.r,"n":["",{0:"Maqam Echahid",1:"Front de Mer",2:"Pont Sidi M'Cid",3:"Cours de la Révolution",9:"Cascade de Hammam Debagh"}.get(e.r,""),""]})
	if f != "": t.texture = load(f)
	elif e.r == G.region and M.W is GeoWorld: # otherwise the map itself around the place
		var g: GeoWorld = M.W; var i := floori((e.p.x-g.X0)/g.tmpx); var j := floori((e.p.z-g.Z0)/g.tmpx); var im := g.tile_img(i,j)
		if im: var px := int((e.p.x-g.X0)/g.tmpx*512)-i*512; var py := int((e.p.z-g.Z0)/g.tmpx*512)-j*512; t.texture = ImageTexture.create_from_image(im.get_region(Rect2i(clampi(px-92,0,328),clampi(py-64,0,384),184,128)))
	return t
