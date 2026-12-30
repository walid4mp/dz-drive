class_name Work extends RefCounted
# Screens of professional driving: contracts and lines at a site, the job in progress, places, trip log, company
var M; var tab := 0; var ctab := 0; var pick := 0; var ing := false; var cl := 0; var cc := 0; var cn := "DZ TRANS"; var lk := false
func _init(m) -> void: M = m
func A(a: String, b: String, c: String) -> String: return [a,b,c][int(G.s.lang)]
func P() -> Play: return M.P
func J() -> Jobs: return M.P.jobs
const KD := {"urb":["خط حضري","Ligne urbaine","City line"],"shift":["نقل الطلاب والعمال","Navette étudiants","Student and staff shuttle"],"int":["خط بين الولايات","Ligne interurbaine","Intercity line"],"tour":["رحلة سياحية","Circuit touristique","Tourist trip"],"vip":["رحلة VIP","Navette VIP","VIP shuttle"]}
func back() -> void: M._ingame = false; M.resume()
func vname(v: String) -> String: return G.tr3(Trailer.SPEC[v].n) if Trailer.SPEC.has(v) else G.cname(G.car(v))
func title(c: Dictionary) -> String: return G.tr3(Cargo.GOODS[c.g].n) if c.t == "cargo" else G.tr3(KD[c.k])
func dest(c: Dictionary) -> String: return G.tr3(c.to.n) if c.to.has("n") else J().full(c.to)
func txt(par: Control, s: String, z := 18, b := false, col := Color(0.82,0.9,1)) -> Label: var l := UI.label(s,z,b,col); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; par.add_child(l); return l
func kv(par: Control, a: String, b: String, col := Color.WHITE) -> void: var h := UI.hb(8); h.add_child(UI.label(a,18,false,Color(0.75,0.84,1))); h.add_child(UI.spacer()); h.add_child(UI.label(b,20,true,col)); par.add_child(h)
func scroll(c: Control, a: Array, m: Array, sep := 8) -> VBoxContainer: var s := ScrollContainer.new(); s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; UI.put(c,s,a,m); var v := UI.vb(sep); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; s.add_child(v); return v
func row(par: Control, ic: String, a: String, b: String, r: String, sel: bool, cb: Callable) -> void: # one tappable line of a list
	var q := Button.new(); q.focus_mode = Control.FOCUS_NONE; q.custom_minimum_size = Vector2(0,70); q.size_flags_horizontal = Control.SIZE_EXPAND_FILL; for k in ["normal","hover","pressed"]: q.add_theme_stylebox_override(k,UI.box(UI.BLU if sel else Color(0.05,0.11,0.22,0.95),10,0,UI.YEL if sel else Color(0.35,0.55,0.9,0.3),2))
	q.pressed.connect(func(): G.snd("click"); cb.call()); var h := UI.hb(12); h.set_anchors_preset(Control.PRESET_FULL_RECT); h.offset_left = 14; h.offset_right = -14; h.mouse_filter = Control.MOUSE_FILTER_IGNORE; var i := UI.Ico.new(ic,34,UI.YEL); i.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(i); var v := UI.vb(-4); v.mouse_filter = Control.MOUSE_FILTER_IGNORE; v.alignment = BoxContainer.ALIGNMENT_CENTER; v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for e in [[a,20,true,Color.WHITE],[b,16,false,Color(0.78,0.87,1)]]: var l := UI.label(e[0],e[1],e[2],e[3]); l.clip_text = true; l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS; v.add_child(l)
	h.add_child(v); h.add_child(UI.label(r,20,true,UI.YEL)); q.add_child(h); par.add_child(q)
class TripMap extends Control: # towns of the country and the trip, from the same coordinates as the road world
	var a := -1; var b := -1; var dots := []
	func _init(x: int, y: int) -> void: a = x; b = y; mouse_filter = MOUSE_FILTER_IGNORE; clip_contents = true
	func at(i: int) -> Vector2: var p: Array = Jobs.KM.p[i]; return Vector2((float(p[0])+40000)/92000.0*size.x,(float(p[1])+43500)/46000.0*size.y)
	func _draw() -> void:
		draw_style_box(UI.box(Color(0.04,0.16,0.30),10),Rect2(Vector2.ZERO,size)); var f := UI.font(); for i in Jobs.KM.n.size(): var p := at(i); if Rect2(Vector2.ZERO,size).has_point(p): draw_circle(p,2.2,Color(0.6,0.75,0.95,0.7))
		if a >= 0 and b >= 0: draw_line(at(a),at(b),UI.YEL,3.0,true)
		for e in [[a,UI.GRN],[b,UI.RED]]: if e[0] >= 0:
			var p := at(e[0]); draw_circle(p,7,e[1]); var t: String = Jobs.KM.ar[e[0]] if G.rtl() else Jobs.KM.n[e[0]]; var w := f.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x; draw_string(f,Vector2(clampf(p.x-w/2,4,size.x-w-4),p.y-12 if p.y > 26 else p.y+24),t,HORIZONTAL_ALIGNMENT_LEFT,-1,17)
		for d in dots: draw_circle(at(d[0]).lerp(at(d[1]),d[2]),6,UI.YEL); draw_circle(at(d[0]).lerp(at(d[1]),d[2]),3,Color(0.1,0.1,0.15))
func city(e: Dictionary) -> int: return Jobs.KM.n.find(Jobs.city_of(e.w,e.id)[1])
# ------------------------------------------------------------ contracts of one place
func site() -> void:
	var s := J().at_site(); if s.is_empty(): return
	M.freeze(); M._ingame = true; ing = true; pick = 0; _list(s,G.s.tasks.filter(func(q): return q.from.w == M.W.id and q.from.id == s.id)+J().offers(s) if s.k != "bus" else J().bus.offers(s))
func _list(s: Dictionary, L: Array) -> void:
	M.scr = "contracts"; var bus: bool = s.k == "bus"; var c: Control = M.frame((A("خطوط الحافلات","Lignes de bus","Bus lines") if bus else A("عقود الشحن","Contrats de fret","Freight contracts"))+" · "+G.tr3(s.n),"bus" if bus else "truck",back,0.72); var v := scroll(c,[0,0,0.55,1],[36,88,-8,-20])
	var sv := UI.hb(8); v.add_child(sv); var dm: float = P().rig.dmg; var n := int(dm*(18 if P().rig.heavy() else 8)) # yard services: workshop, wash, fuel
	sv.add_child(UI.btn(A("إصلاح","Réparer","Repair")+(" %d"%n if n > 0 else ""),UI.BLU if dm >= 1.0 else UI.SLT,func(): _serve("fix",s,L),"gear",Vector2(204,46),17))
	sv.add_child(UI.btn(A("غسيل","Laver","Wash")+" 150",UI.BLU if float(G.s.own[G.s.car].get("dt",0.0)) > 0.05 else UI.SLT,func(): _serve("wash",s,L),"drop",Vector2(204,46),17))
	sv.add_child(UI.btn(A("وقود","Carburant","Fuel")+" %d%%"%int(P().tank),UI.BLU if P().tank < 95 else UI.SLT,func(): _serve("fuel",s,L),"fuel",Vector2(204,46),17))
	if bus: v.add_child(UI.btn(A("لوحة المغادرات","Tableau des départs","Departure board"),UI.PUR,func(): _board(s,L),"clock",Vector2(420,46),19))
	for i in L.size(): var q: Dictionary = L[i]; row(v,"box" if q.t == "cargo" else "bus",(A("خط ","Ligne ","Line ")+str(q.no)+"  ·  " if q.has("no") else "")+title(q)+("  ·  "+A("عاجل","Urgent","Urgent") if q.get("lim",0.0) > 0 else "")+("  ·  "+A("من ","de ","from ")+str(q.bn) if q.has("tid") else ""),"> "+dest(q)+"  ·  "+("%.1f"%q.km if q.km < 20 else str(int(q.km)))+" km"+("\u200F  ·  \u200F"+"  ".join(Timetable.next(q,3).map(func(u): return Timetable.hm(u))) if q.t == "bus" else ""),G.money(q.pay),i == pick,func(): pick = i; dt = 0; _list(s,L))
	if L.is_empty(): txt(v,A("لا توجد عقود الآن","Aucun contrat","No contracts now"),22)
	else: _detail(c,s,L[pick],L)
var dt := 0 # which of the next departures is chosen
func _board(s: Dictionary, L: Array) -> void: # all departures of the station by time, tap one to choose it
	M.scr = "board"; var c: Control = M.frame(A("لوحة المغادرات","Tableau des départs","Departure board")+" · "+G.tr3(s.n)+"  "+Timetable.hm(Timetable.now()),"clock",func(): _list(s,L),0.72); var v := scroll(c,[0,0,1,1],[36,88,-36,-20],5)
	for e in Timetable.board(L.filter(func(q): return q.t == "bus"),18): var q: Dictionary = e[1]; var w: float = e[0]-Timetable.now(); row(v,"bus",Timetable.hm(e[0])+"   "+A("خط ","Ligne ","Line ")+str(q.no)+"   "+dest(q),title(q)+"  ·  "+A("رصيف ","Quai ","Platform ")+str(e[2])+"  ·  "+A("الوصول ","Arrivée ","Arrives ")+Timetable.hm(e[0]+Timetable.total(q)),A("يصعد الركاب","Embarquement","Boarding") if w < 90.0 else "%d "%int(w/60.0)+A("د","min","min"),false,func(): pick = L.find(q); dt = maxi(0,Timetable.next(q,4).find(e[0])); _list(s,L))
func times(v: Control, q: Dictionary, dep: float, done: Array) -> void: # the line stop by stop
	var g := scroll_in(v,150); var N := [[dep,J().full(q.from),""]]; for i in q.stops.size(): N.append([dep+Timetable.at(q,i),G.tr3(q.stops[i].n),i])
	if q.k != "shift": N.append([dep+Timetable.total(q),dest(q),""])
	for e in N: var h := UI.hb(10); g.add_child(h); var l := UI.label(e[1],17,false,Color.WHITE); l.clip_text = true; l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(UI.label(Timetable.hm(e[0]),18,true,UI.YEL)); h.add_child(l); if e[2] is int and e[2] < done.size(): var d := int(done[e[2]]); h.add_child(UI.label("+%d "%(d/60)+A("د","min","min") if d > 60 else A("في الموعد","à l'heure","on time"),16,true,UI.RED if d > 60 else UI.GRN))
func scroll_in(v: Control, y: int) -> VBoxContainer: var s := ScrollContainer.new(); s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; s.custom_minimum_size = Vector2(0,y); s.size_flags_vertical = Control.SIZE_EXPAND_FILL; v.add_child(s); var b := UI.vb(2); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; s.add_child(b); return b
func _serve(k: String, s: Dictionary, L: Array) -> void:
	match k:
		"fix": if P().rig.repair(): M.toast(G.t("repaired"))
		"wash": if float(G.s.own[G.s.car].get("dt",0.0)) > 0.05 and G.pay(150): P().wash()
		"fuel": if P().tank < 99: P().refuel(true)
	_list(s,L)
func _detail(c: Control, s: Dictionary, q: Dictionary, _L: Array) -> void:
	var p := UI.panel(); UI.put(c,p,[0.55,0,1,1],[8,88,-36,-20]); var v := UI.vb(7); p.add_child(v); v.add_child(UI.label(title(q),26,true,UI.YEL)); txt(v,J().full(q.from)+"  >  "+dest(q),19,true,Color.WHITE)
	var a := city(q.from); var b := city(q.to); if a != b: var m := TripMap.new(a,b); m.custom_minimum_size = Vector2(0,170 if q.t == "cargo" else 110); v.add_child(m)
	kv(v,G.t("j_dist"),"%.1f km"%q.km); var have := ""; var fleet := false
	if q.t == "cargo":
		kv(v,A("الوزن","Poids","Weight"),"%.1f t"%(q.kg/1000.0)); kv(v,A("المركبة","Véhicule","Vehicle"),vname(q.v)); if q.lim > 0: kv(v,A("مهلة التوصيل","Délai","Time limit"),P().fmt(q.lim).left(5))
		have = J().owned(q.v); fleet = Company.idle(q.v) >= 0
	else:
		kv(v,A("المركبات","Véhicules","Vehicles")," / ".join(q.v.map(func(x): return vname(x)))); kv(v,A("التذكرة","Billet","Ticket"),G.money(BusLine.price(q.k,q.km))); var D := Timetable.next(q,4); dt = clampi(dt,0,3); q.dep = D[dt]; var hh := UI.hb(6); v.add_child(hh); for k in 4: hh.add_child(UI.btn(Timetable.hm(D[k]),UI.YEL if k == dt else Color(0.10,0.16,0.29),func(): dt = k; _list(s,_L),"",Vector2(116,40),18))
		times(v,q,D[dt],[]); have = J().bus.owned(q.v); fleet = q.v.any(func(x): return Company.idle(x) >= 0)
	kv(v,G.t("reward"),G.money(q.pay),UI.YEL); if q.has("tid") or not G.s.emp.is_empty() and not (Company.has() and G.s.owner): txt(v,A("يذهب ربع الأجر إلى ","Un quart va à ","A quarter goes to ")+str(q.get("bn",G.s.emp.get("name","")))+A(" إن كان في الغرفة"," s'il est dans la partie"," when they are in the room"),16)
	if Company.has(): var h := UI.hb(8); v.add_child(h); for k in 2: h.add_child(UI.btn([A("موظف سائق","Chauffeur salarié","Employee"),str(G.s.co.name)][k],UI.YEL if int(G.s.owner) == k else Color(0.10,0.16,0.29),func(): G.s.owner = k == 1; _list(s,_L),["person",Company.LOGOS[int(G.s.co.logo)]][k],Vector2(238,44),17))
	var own: bool = Company.has() and G.s.owner; var ren := have == "" and not (own and fleet); txt(v,A("ستقود: ","Vous conduirez : ","You will drive: ")+(G.cname(G.car(have)) if have != "" else A("مركبة الشركة","véhicule de la société","company vehicle") if not ren else A("مركبة مستأجرة (تخصم 25%)","véhicule loué (-25 %)","hired vehicle (-25%)")),17); if q.t == "cargo": v.add_child(UI.spacer())
	v.add_child(UI.btn(A("توقيع العقد","Signer le contrat","Sign the contract") if not J().on() else A("استبدال العقد الحالي","Remplacer le contrat","Replace the current contract"),UI.GRN,func(): _sign(q,s),"check",Vector2(480,56),23))
	if Net.active and Net.peers.size() > 0 and q.t == "cargo": v.add_child(UI.btn(A("إسناده إلى صديق","Confier à un ami","Give it to a friend"),UI.PUR,func(): _friend(q),"users",Vector2(480,46),19))
func _sign(q: Dictionary, s: Dictionary) -> void:
	q = q.duplicate(true); q.own = 1 if Company.has() and G.s.owner else 0; M._ingame = false; M.resume(); if J().on(): J().drop_job(true)
	if q.t == "cargo": J().take(q,s)
	else: J().bus.take(q,s)
func _friend(q: Dictionary) -> void:
	var c: Control = M.frame(A("إسناد العقد","Confier le contrat","Assign the contract"),"users",func(): site(),0.72); var v := scroll(c,[0.5,0,0.5,1],[-300,100,300,-20]); for id in Net.peers: row(v,"person",str(Net.peers[id].info[0]) if Net.peers[id].has("info") else "?",title(q)+"  >  "+dest(q),G.money(q.pay),false,func(): Net.offer(id,q); M.toast(A("أرسل العقد","Contrat envoyé","Contract sent")); back())
var asked := {}
func task(id: int, c: Dictionary) -> void: # a friend offers a contract
	if G.s.tasks.size() >= 6 or not Net.peers.has(id) or M.P == null: return
	asked[id] = c; M.ask("ctr",id,str(Net.peers[id].info[0])+"  "+A("يعرض عليك عقد ","vous propose ","offers you a contract: ")+G.tr3(Cargo.GOODS[c.g].n)+"  "+G.money(c.pay))
func accept_task(id: int) -> void:
	if not asked.has(id) or not Net.peers.has(id): return
	var k: Dictionary = asked[id]; asked.erase(id); var c: Dictionary = J().contract(k.g,k.v,k.from,k.to,k.km,k.kg,k.urg == 1,randi()%8); var i: Array = Net.peers[id].info; c.boss = i[9][0]; c.bn = i[9][1] if i[9][1] != "" else i[0]; if i[9][1] != "": c.bl = i[9][2]
	c.tid = str(randi()); G.s.tasks.append(c); G.save(); var s: Dictionary = M.W.depots.find(c.from.id) if M.W.id == c.from.w and M.W.depots else {}; if not s.is_empty() and not J().on(): P().go_to(s.road,G.tr3(s.n))
	M.toast(A("وقّع العقد في ","Signez le contrat à ","Sign the contract at ")+J().full(c.from))
# ------------------------------------------------------------ the work desk: current job, places, log, company
func desk(i: bool, t := -1) -> void:
	if t >= 0: tab = t
	ing = i; if ing: M.freeze(); M._ingame = true
	M.scr = "work"; Company.update(); var c: Control = M.frame(A("النقل المهني","Transport professionnel","Professional transport"),"truck",back if ing else M.home,0.72); var h := UI.hb(10); UI.put(c,h,[0,0,1,0],[36,86,-36,132])
	for k in 4: h.add_child(UI.btn([A("العقد الحالي","Contrat en cours","Current job"),A("الشركات والمحطات","Dépôts et gares","Depots and stations"),A("سجل الرحلات","Journal","Trip log"),A("شركتي","Ma société","My company")][k],UI.YEL if tab == k else Color(0.10,0.16,0.29),func(): desk(ing,k),["flag","pin","clock","star"][k],Vector2(290,46),19))
	match tab:
		0: _job(c)
		1: _places(c)
		2: _log(c)
		3: _company(c)
func go(p: Vector3, n: String) -> void:
	if ing: back()
	else: await M.play()
	P().go_to(p,n)
func _job(c: Control) -> void:
	if not G.s.emp.is_empty(): UI.put(c,UI.btn(A("أنت سائق في ","Chauffeur chez ","Driver at ")+str(G.s.emp.name)+"  ·  "+A("استقالة","Démissionner","Leave"),UI.SLT,func(): G.s.emp = {}; G.save(); desk(ing),Company.LOGOS[int(G.s.emp.logo)],Vector2(420,44),17),[0,1,0,1],[36,-60,456,-16])
	var p := UI.panel(); UI.put(c,p,[0.5,0,0.5,0],[-430,150,430,640]); var v := UI.vb(9); p.add_child(v); if not J().on():
		v.add_child(UI.label(A("لا يوجد عقد الآن","Aucun contrat en cours","No contract in progress"),28,true,UI.YEL)); txt(v,A("اختر شركة نقل أو ميناء أو محطة حافلات، اتبع الخريطة إليها، ثم وقّع العقد في مكتبها.","Choisissez un dépôt, un port ou une gare, suivez le GPS et signez au bureau.","Choose a depot, a port or a bus station, follow the GPS and sign at its office."),22); v.add_child(UI.btn(A("عرض الأماكن القريبة","Voir les lieux proches","Show nearby places"),UI.GRN,func(): desk(ing,1),"pin",Vector2(420,58),22)); return
	var j: Dictionary = J().J(); v.add_child(UI.label(title(j),28,true,UI.YEL)); txt(v,J().full(j.from)+"  >  "+dest(j),21,true,Color.WHITE); var a := city(j.from); var b := city(j.to); if a != b: var m := TripMap.new(a,b); m.custom_minimum_size = Vector2(0,190 if j.t == "cargo" else 90); v.add_child(m)
	kv(v,G.t("j_dist"),"%.1f km"%j.km); kv(v,G.t("reward"),G.money(j.pay),UI.YEL); if j.t == "cargo": kv(v,G.t("j_cond"),"%d%%"%int(j.cond)); kv(v,A("المرحلة","Étape","Stage"),A("الاستلام","Chargement","Pickup") if int(j.st) < 2 else A("التوصيل","Livraison","Delivery"))
	else: kv(v,G.t("b_pax"),str(int(j.n))); kv(v,G.t("b_mood"),"%d%%"%int(j.happy)); if j.has("dep"): times(v,j,float(j.dep),j.get("ar",[]))
	var h := UI.hb(12); h.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(UI.spacer()); v.add_child(h); h.add_child(UI.btn(A("متابعة القيادة","Continuer","Keep driving"),UI.GRN,func(): _cont(),"play",Vector2(330,56),22)); h.add_child(UI.btn(A("إلغاء (غرامة 10%)","Annuler (-10 %)","Cancel (10% penalty)"),UI.RED,func(): var f := J().drop_job(true); M.toast("-"+G.money(f)); desk(ing),"x",Vector2(330,56),20))
func _cont() -> void:
	if ing: back()
	else: await M.play()
	P().nav = false; P().ms = ""; J().resume()
func _places(c: Control) -> void:
	var v := scroll(c,[0,0,1,1],[36,146,-36,-20]); var me := P().me_pos(); var L: Array = M.W.depots.L.duplicate() if M.W.depots else []; L.sort_custom(func(a,b): return a.p.distance_squared_to(me) < b.p.distance_squared_to(me)); if L.is_empty(): txt(v,A("الشحن والحافلات متاحة في وهران والجزائر وقسنطينة وطريق الولايات.","Disponible à Oran, Alger, Constantine et sur les routes du pays.","Available in Oran, Algiers, Constantine and on the national roads."),22)
	for s in L.slice(0,40): row(v,"bus" if s.k == "bus" else "truck",G.tr3(s.n),G.tr3(Depots.KN[s.k]),"%.1f km"%(s.p.distance_to(me)*M.W.scale_km/1000.0),false,func(): go(s.road,G.tr3(s.n)))
func _log(c: Control) -> void:
	var v := scroll(c,[0,0,1,1],[36,146,-36,-20]); var t := 0; var k := 0.0; for q in G.s.jlog: t += int(q.pay); k += float(q.km)
	var h := UI.hb(12); v.add_child(h); h.add_child(M.chip("flag","%s %d"%[A("رحلات","Trajets","Trips"),int(G.s.jd)])); h.add_child(M.chip("coin","%s %s"%[A("آخر 40 رحلة","40 derniers","Last 40"),G.money(t)])); h.add_child(M.chip("road","%d km"%int(k)))
	if G.s.jlog.is_empty(): txt(v,A("ستظهر رحلاتك المنجزة هنا.","Vos trajets terminés apparaîtront ici.","Finished trips appear here."),22)
	for q in G.s.jlog: row(v,"box" if q.t == "cargo" else "bus",(G.tr3(Cargo.GOODS[q.g].n) if q.t == "cargo" else "%s %d"%[G.t("b_pax"),int(q.n)])+"  ·  %.0f km"%q.km,str(q.d)+"  ·  "+str(q.a)+" > "+str(q.b),G.money(int(q.pay)),false,func(): pass)
# ------------------------------------------------------------ company
func _company(c: Control) -> void:
	if not Company.has(): _found(c); return
	var h := UI.hb(8); UI.put(c,h,[0,0,1,0],[36,142,-36,186]); for k in 4: h.add_child(UI.btn([A("الحسابات","Comptes","Accounts"),A("الأسطول","Flotte","Fleet"),A("السائقون","Chauffeurs","Drivers"),A("التطوير","Développement","Upgrades")][k],UI.BLU if ctab == k else Color(0.07,0.13,0.25),func(): ctab = k; lk = false; desk(ing),"",Vector2(180,42),18))
	var C: Dictionary = G.s.co
	h.add_child(UI.spacer()); h.add_child(M.chip(Company.LOGOS[int(C.logo)],str(C.name))); h.add_child(M.chip("coin",G.money(int(C.cash)))); var v := scroll(c,[0,0,1,1],[36,198,-36,-20])
	match ctab:
		0:
			var top := UI.hb(14); v.add_child(top); var p := UI.panel(); p.custom_minimum_size = Vector2(420,0); top.add_child(p); var a := UI.vb(6); p.add_child(a); kv(a,A("الإيرادات","Recettes","Income"),G.money(int(C.inc)),Color(0.5,1,0.6)); kv(a,A("المصاريف","Dépenses","Expenses"),G.money(int(C.exp)),Color(1,0.6,0.5)); kv(a,A("الربح","Bénéfice","Profit"),("-" if int(C.inc)-int(C.exp) < 0 else "")+G.money(absi(int(C.inc)-int(C.exp))),UI.YEL); kv(a,A("الرحلات","Trajets","Trips"),str(int(C.trips)))
			var w := UI.hb(8); a.add_child(w); w.add_child(UI.btn(A("سحب 5000","Retirer 5000","Withdraw 5000"),UI.GRN,func(): _say(Company.draw_out(5000)),"",Vector2(188,44),17)); w.add_child(UI.btn(A("إيداع 5000","Déposer 5000","Deposit 5000"),UI.BLU,func(): _say(Company.put_in(5000)),"",Vector2(188,44),17))
			var m := TripMap.new(-1,-1); m.custom_minimum_size = Vector2(420,210); m.size_flags_horizontal = Control.SIZE_EXPAND_FILL; for f in C.fleet: if not f.job.is_empty(): m.dots.append([int(f.job.a),int(f.job.b),_pr(f.job)])
			top.add_child(m); for q in C.log: row(v,"up" if int(q[2]) >= 0 else "down",G.tr3(q[1]),str(q[0]),("-" if int(q[2]) < 0 else "+")+G.money(absi(int(q[2]))),false,func(): pass)
		1:
			txt(v,"%s %d / %d"%[A("أماكن المستودع","Places au dépôt","Depot places"),C.fleet.size(),Company.slots()],19,true)
			for i in C.fleet.size():
				var f: Dictionary = C.fleet[i]; var d: Array = C.drv.filter(func(q): return int(q.v) == i); var hh := UI.hb(8); v.add_child(hh); row(hh,"bus" if int(G.car(f.id).k) == 7 else "truck",G.cname(G.car(f.id)),(G.tr3(d[0].n) if d.size() > 0 else A("متاحة لك","Libre pour vous","Free for you"))+"  ·  %d km"%int(f.km),_st(f),false,func(): pass)
				var sw := UI.btn("",G.PAINT[int(f.col)],func(): f.col = (int(f.col)+1)%G.PAINT.size(); G.save(); desk(ing),"drift",Vector2(70,60),18,0.0); hh.add_child(sw); if f.has("till"): hh.add_child(UI.label(A("كراء: ","Location · ","Hired · ")+("%d "%int((float(f.till)-Company.now())/86400.0+1.0)+A("يوم","j","d")),13,true,UI.YEL))
				else: hh.add_child(UI.btn(A("بيع","Vendre","Sell"),UI.RED,func(): Company.sell(i); desk(ing),"",Vector2(110,60),18,0.0))
			txt(v,A("سوق المركبات المستعملة للشركات","Véhicules d'occasion","Used vehicles for companies"),19,true,UI.YEL); for q in G.CARS: if int(q.k) in [6,7]: row(v,"bus" if int(q.k) == 7 else "truck",G.cname(q),G.tr3(q.cls),G.money(Company.price(q.id)),false,func(): _bought(Company.buy(q.id)))
		2:
			for u in C.get("staff",{}): var q: Dictionary = C.staff[u]; row(v,"users",str(q.n)+"  ·  "+A("لاعب","Joueur","Player"),"%s %d"%[A("رحلات","Trajets","Trips"),int(q.trips)],"+"+G.money(int(q.inc)),false,func(): pass)
			for i in C.drv.size():
				var d: Dictionary = C.drv[i]; var has: bool = int(d.v) >= 0 and int(d.v) < C.fleet.size(); var hh := UI.hb(8); v.add_child(hh); row(hh,"person",G.tr3(d.n)+"  ·  %d/5"%int(d.sk),G.cname(G.car(C.fleet[int(d.v)].id)) if has else A("بلا مركبة","Sans véhicule","No vehicle"),_st(C.fleet[int(d.v)]) if has else "",false,func(): pass)
				hh.add_child(UI.btn(A("تلقائي","Auto","Auto"),UI.GRN if d.auto else UI.SLT,func(): d.auto = not d.auto; Company.update(); desk(ing),"",Vector2(110,60),17,0.0)); hh.add_child(UI.btn(A("المركبة","Véhicule","Vehicle"),UI.BLU,func(): _assign(i),"",Vector2(120,60),17,0.0)); hh.add_child(UI.btn(A("إرسال","Envoyer","Send"),UI.YEL,func(): M.toast(A("انطلق السائق","Départ","On the way") if Company.send(i) else A("المركبة غير متاحة","Véhicule indisponible","Vehicle not available")); desk(ing),"",Vector2(110,60),17,0.0)); hh.add_child(UI.btn("",UI.RED,func(): Company.fire(i); desk(ing),"x",Vector2(60,60),17,0.0))
			txt(v,A("باحثون عن عمل اليوم (الأجر لكل كم)","Candidats du jour (salaire par km)","Looking for work today (wage per km)"),19,true,UI.YEL); for q in Company.people(): row(v,"person",G.tr3(q.n),A("المهارة","Compétence","Skill")+" %d/5"%int(q.sk),"%.1f"%q.wage,false,func(): M.toast(A("تم التوظيف","Embauché","Hired") if Company.hire(q) else A("وسّع المستودع أولا","Agrandissez le dépôt","Enlarge the depot first")); desk(ing))
		3:
			for q in [["lv","box",A("توسيع المستودع","Agrandir le dépôt","Larger depot"),A("أماكن أكثر للمركبات والسائقين","Plus de places","More places for vehicles and drivers")],["mk","star",A("التسويق","Commercial","Marketing"),A("+8% لأجر عقود السائقين","+8 % sur les contrats","+8% pay for drivers' contracts")],["tr","person",A("تدريب السائقين","Formation","Driver training"),A("وقود أقل وأضرار أقل","Moins de carburant et de dégâts","Less fuel and damage")]]:
				var n := Company.up_cost(q[0]); row(v,q[1],q[2]+"  %d/3"%int(C[q[0]]),q[3],G.money(n) if n > 0 else A("مكتمل","Max","Max"),false,func(): _say(Company.upgrade(q[0])))
			txt(v,A("ألوان الشركة وشعارها على المقطورات","Couleur et logo sur les remorques","Company colour and emblem on trailers"),19,true,UI.YEL); _look(v,C); _designs(v,C); v.add_child(UI.btn(A("حفظ الاسم والشعار","Enregistrer","Save"),UI.GRN,func(): C.name = Company.clean(cn); C.logo = cl; C.col = cc; G.save(); desk(ing),"check",Vector2(360,50),20))
func _pr(j: Dictionary) -> float: return clampf((Company.now()-float(j.t0))/maxf(1.0,float(j.t1)-float(j.t0)),0,1)
func _st(f: Dictionary) -> String:
	if f.has("out"): return A("معك","Avec vous","With you")
	if f.job.is_empty(): return A("متوقفة","À l'arrêt","Idle")
	return "%s  %d%%"%[Jobs.KM.ar[int(f.job.b)] if G.rtl() else Jobs.KM.n[int(f.job.b)],int(_pr(f.job)*100)]
func _say(ok: bool) -> void: M.toast(G.t("done") if ok else A("الرصيد غير كاف","Solde insuffisant","Not enough money")); desk(ing)
func _bought(r: int) -> void: M.toast([A("انضمت المركبة إلى الأسطول","Véhicule ajouté","Vehicle added"),A("المستودع ممتلئ","Dépôt plein","The depot is full"),A("رصيد الشركة غير كاف","Trésorerie insuffisante","Not enough company cash")][r]); desk(ing)
func _assign(i: int) -> void: # next free vehicle
	var C: Dictionary = G.s.co; var d: Dictionary = C.drv[i]; if int(d.v) >= 0 and int(d.v) < C.fleet.size() and not C.fleet[int(d.v)].job.is_empty(): M.toast(A("السائق في رحلة","En trajet","On a trip")); return
	var u: Array = C.drv.map(func(q): return int(q.v)); for k in range(1,C.fleet.size()+1): var v: int = (int(d.v)+k)%C.fleet.size(); if not v in u and not C.fleet[v].has("out"): d.v = v; break
	G.save(); desk(ing)
func _look(v: Control, C: Dictionary) -> void:
	if not C.is_empty() and not lk: cn = str(C.name); cl = int(C.logo); cc = int(C.col); lk = true
	var ne := LineEdit.new(); ne.text = cn; ne.max_length = 18; ne.custom_minimum_size = Vector2(420,52); ne.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; ne.add_theme_font_size_override("font_size",24); ne.add_theme_stylebox_override("normal",UI.box(Color(1,1,1,0.10),8)); ne.text_changed.connect(func(t): cn = t); v.add_child(ne)
	var g := UI.hb(8); v.add_child(g); var B := []; for k in Company.LOGOS.size(): var b := UI.btn("",UI.YEL if k == cl else Color(0.10,0.16,0.29),func(): cl = k; for x in B.size(): B[x].self_modulate = Color(1.0,0.8,0.2) if x == k else Color(0.6,0.7,0.9),Company.LOGOS[k],Vector2(62,56),20,0.0); B.append(b); g.add_child(b)
	var sw := UI.vb(0); v.add_child(sw); var ref := {}; ref.f = func(i):
		cc = i; for x in sw.get_children(): x.queue_free()
		M.swatches(sw,G.PAINT,cc,ref.f,14)
	M.swatches(sw,G.PAINT,cc,ref.f,14)
func _designs(v: Control, C: Dictionary) -> void: # pattern along the trailers and its colour
	txt(v,A("تصميم المقطورة","Décor des remorques","Trailer design"),19,true,UI.YEL); var g := UI.hb(8); v.add_child(g); for k in Trailer.DES.size(): g.add_child(UI.btn(G.tr3(Trailer.DES[k]),UI.BLU if k == int(C.get("td",0)) else Color(0.10,0.16,0.29),func(): C.td = k; G.save(); desk(ing),"",Vector2(150,46),17))
	M.swatches(v,G.PAINT,int(C.get("tc",0)),func(i): C.tc = i; G.save(); desk(ing),14); var h := UI.hb(10); v.add_child(h); h.add_child(UI.btn(A("شاهد المقطورة","Voir la remorque","See the trailer"),UI.PUR,func(): M.show_trailer(C),"cam",Vector2(330,48),19))
func _found(c: Control) -> void:
	var p := UI.panel(); UI.put(c,p,[0.5,0,0.5,0],[-470,150,470,640]); var v := UI.vb(12); p.add_child(v); v.add_child(UI.label(A("أسس شركتك للنقل","Créez votre société","Found your company"),28,true,UI.YEL))
	if not Company.can(): txt(v,A("أنجز %d رحلات شحن أو حافلات وبلغ المستوى 2 لتأسيس شركة. أنجزت %d.","Terminez %d trajets et atteignez le niveau 2. Terminés : %d.","Finish %d trips and reach level 2. Finished: %d.")%[Company.NEED,int(G.s.jd)],22); v.add_child(UI.bar(minf(1.0,float(G.s.jd)/Company.NEED),UI.GRN,600,16)); return
	txt(v,A("تبدأ الشركة برأس مال %s. اشتر مركبات ووظف سائقين يعملون حتى وأنت خارج اللعبة.","Capital de départ : %s. Achetez des véhicules et embauchez des chauffeurs.","Starting capital: %s. Buy vehicles and hire drivers who work even while you are away.")%G.money(Company.START),19); _look(v,{}); v.add_child(UI.btn(A("تأسيس الشركة","Créer la société","Found the company"),UI.GRN,func(): Company.create(cn,cl,cc); G.snd("coin"); ctab = 0; desk(ing),"check",Vector2(420,58),23))
