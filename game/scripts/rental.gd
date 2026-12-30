class_name Rental extends RefCounted
# The hire office. A player takes a vehicle for some minutes of real time; a company hires vehicles by the day for its depot.
# G.s.hire = {id, till, back, had}: had = the player owns the same model already, so nothing is removed at the end
const MIN := [15,30,60]; const DAYS := [1,3,7]
var M; var tab := 0; var pick := "symbol"; var kind := -1; var s := {}
func _init(m) -> void: M = m
func A(a: String, b: String, c: String) -> String: return [a,b,c][int(G.s.lang)]
static func now() -> float: return Time.get_unix_time_from_system()
static func rate(id: String, mins: int) -> int: return int(maxf(40.0,snappedf(float(G.car(id).price)*0.0006*mins*(1.0 if mins < 30 else 0.85 if mins < 60 else 0.7),10.0)))
static func daily(id: String, days: int) -> int: return int(snappedf(float(Company.price(id))*0.03*days*(1.0 if days < 3 else 0.9 if days < 7 else 0.75),50.0))
static func on() -> bool: return G.s.get("hire",{}) is Dictionary and not G.s.get("hire",{}).is_empty()
static func left() -> float: return maxf(0.0,float(G.s.hire.till)-now()) if on() else 0.0
static func hire(id: String, mins: int) -> bool: # pays and hands over the keys; the caller puts the vehicle on the road
	if on() or G.s.own.has(id) and G.s.own[id].has("rent") or not G.pay(rate(id,mins)): return false
	var had: bool = G.s.own.has(id); G.s.hire = {"id":id,"till":now()+mins*60.0,"back":G.s.car if G.s.car != id else "","had":1 if had else 0}
	if not had: G.s.own[id] = {"c":int(G.car(id).col),"w":int(G.car(id).get("w",0)),"s":0,"p":0,"t":[0,0,0,0,0,0,0,0,0,0],"hire":1}
	G.s.own[id].dt = 0.0; G.s.fuel[id] = 100.0; G.s.car = id; G.save(); return true
static func over() -> String: # gives the vehicle back; returns the car the player has now
	var h: Dictionary = G.s.hire; G.s.hire = {}; if int(h.had) == 0: G.s.own.erase(h.id)
	if G.s.car == h.id: G.s.car = h.back if G.s.own.has(h.back) else G.s.own.keys()[0]
	G.save(); return G.s.car
static func tick(P: Play) -> void: # every second: the time of the hire is up
	if not on() or left() > 0: return
	if G.s.car == G.s.hire.id and (P.vel.length() > 1.0 or P.jobs and P.jobs.on() or P.ms != "" and P.ms != "free" or P.police.heat > 0.0 or P.seat >= 0): # not in the middle of a drive, a job or a chase: it costs a little more instead
		G.s.hire.till = now()+60.0; var f := rate(G.s.hire.id,15)/10; if G.FREE or int(G.s.coins) >= f: G.pay(f); P.toast(G.tr3(["انتهت مدة الكراء، توقف لإعادة المركبة","Location terminée, arrêtez-vous","Hire time is over, stop to return it"]))
		return
	var same: bool = G.s.car == G.s.hire.id; over(); if same: P.rig.clear(); P.refresh(); if P.driving: P.place_car(P.pos,P.yaw)
	P.toast(G.tr3(["أعيدت المركبة إلى مكتب الكراء","Véhicule rendu à l'agence","The vehicle went back to the hire office"]))
static func fleet(id: String, days: int) -> int: # company: 0 done, 1 depot full, 2 not enough cash
	if G.s.co.fleet.size() >= Company.slots(): return 1
	if not Company.spend(["كراء مركبة","Location véhicule","Vehicle hired"],daily(id,days)): return 2
	G.s.co.fleet.append({"id":id,"col":int(G.car(id).col),"km":0.0,"job":{},"till":now()+days*86400.0}); G.save(); return 0
# ------------------------------------------------------------ the office
func open(site: Dictionary) -> void:
	s = site; if not (on() or G.CARS.any(func(c): return c.id == pick)): pick = G.CARS[0].id
	_draw()
func leave() -> void: M.gback.call()
func _draw() -> void:
	M.scr = "rental"; var c: Control = M.frame(A("مكتب كراء المركبات","Agence de location","Vehicle hire office"),"car",leave,0.72); var h := UI.hb(10); UI.put(c,h,[0,0,1,0],[36,86,-36,132])
	for k in 2: h.add_child(UI.btn([A("كراء شخصي","Location personnelle","Personal hire"),A("كراء للشركة","Location société","Company hire")][k],UI.YEL if tab == k else Color(0.10,0.16,0.29),func(): tab = k; kind = -1; _draw(),["person","truck"][k],Vector2(300,46),19))
	if tab == 1 and not Company.has(): var v0 := UI.vb(10); UI.put(c,v0,[0,0,1,1],[60,180,-60,-20]); M.work.txt(v0,A("أسس شركتك أولا من شاشة النقل المهني، ثم استأجر مركبات لأسطولها هنا.","Créez d'abord votre société, puis louez des véhicules ici.","Found your company first, then hire vehicles for it here."),24); return
	var ks := [-1,0,1,2,3,4,5,6,7] if tab == 0 else [6,7]; if not kind in ks: kind = ks[0]
	var fl := UI.hb(6); UI.put(c,fl,[0,0,0.62,0],[36,140,0,182]); for k in ks: fl.add_child(UI.btn(A("الكل","Tous","All") if k < 0 else G.tr3(G.KINDS[k]),UI.BLU if kind == k else Color(0.07,0.13,0.25),func(): kind = k; _draw(),"",Vector2(82 if tab == 0 else 180,40),14))
	var L := G.CARS.filter(func(d): return kind < 0 or int(d.k) == kind); if not L.any(func(d): return d.id == pick): pick = L[0].id
	var v: VBoxContainer = M.work.scroll(c,[0,0,0.62,1],[36,190,-8,-20]); for d in L: M.work.row(v,{5:"moto",6:"truck",7:"bus"}.get(int(d.k),"car"),G.cname(d),G.tr3(d.cls),G.money(rate(d.id,15) if tab == 0 else daily(d.id,1))+(" / 15 "+A("د","min","min") if tab == 0 else " / "+A("يوم","jour","day")),d.id == pick,func(): pick = d.id; _draw())
	var p := UI.panel(); UI.put(c,p,[0.62,0,1,1],[8,140,-36,-20]); var q := UI.vb(9); p.add_child(q); var D := G.car(pick); q.add_child(UI.label(G.cname(D),27,true,UI.YEL)); M.work.kv(q,G.t("speed"),"%d km/h"%int(D.v)); M.work.kv(q,A("الفئة","Catégorie","Class"),G.tr3(D.cls))
	if tab == 0:
		if on(): _mine(q); return
		M.work.txt(q,A("المركبة نظيفة وخزانها ممتلئ. تعود وحدها إلى المكتب عند انتهاء المدة، ويمكنك إرجاعها قبل ذلك.","Véhicule propre, plein fait. Il revient à l'agence à la fin de la durée.","Clean, with a full tank. It goes back to the office when the time is over."),17)
		if G.s.own.has(pick): M.work.txt(q,A("لديك هذا الطراز في مرآبك، وسيبقى لك.","Vous possédez déjà ce modèle.","You already own this model and keep it."),16,false,UI.GRN)
		q.add_child(UI.spacer()); for m in MIN: var r := UI.hb(8); q.add_child(r); r.add_child(UI.btn("%d %s"%[m,A("دقيقة","minutes","minutes")],UI.GRN,func(): _go(m),"clock",Vector2(230,50),20)); r.add_child(M.oldprice(rate(pick,m),false) if G.FREE else UI.label(G.money(rate(pick,m)),20,true,UI.YEL))
	else:
		M.work.kv(q,A("رصيد الشركة","Trésorerie","Company cash"),G.money(int(G.s.co.cash))); M.work.kv(q,A("أماكن المستودع","Places au dépôt","Depot places"),"%d / %d"%[G.s.co.fleet.size(),Company.slots()])
		M.work.txt(q,A("يعمل عليها سائقوك مثل مركبات الشركة. تعود إلى المكتب عند انتهاء الأيام وبعد نهاية الرحلة الجارية.","Vos chauffeurs s'en servent; retour à la fin des jours, après le trajet en cours.","Your drivers use it; it goes back when the days are over, after the running trip."),17); q.add_child(UI.spacer())
		for d in DAYS: var r := UI.hb(8); q.add_child(r); r.add_child(UI.btn("%d %s"%[d,A("يوم" if d == 1 else "أيام","jour(s)","day(s)")],UI.GRN,func(): var e := fleet(pick,d); M.toast([A("انضمت المركبة إلى الأسطول","Véhicule ajouté","Vehicle added"),A("المستودع ممتلئ","Dépôt plein","The depot is full"),A("رصيد الشركة غير كاف","Trésorerie insuffisante","Not enough company cash")][e]); _draw(),"clock",Vector2(230,50),20)); r.add_child(UI.label(G.money(daily(pick,d)),20,true,UI.YEL))
func _mine(q: Control) -> void: # the running hire
	q.add_child(UI.label(A("لديك مركبة مستأجرة","Location en cours","You have a hired vehicle"),20,true,UI.GRN)); M.work.kv(q,A("المركبة","Véhicule","Vehicle"),G.cname(G.car(G.s.hire.id))); M.work.kv(q,A("الوقت المتبقي","Temps restant","Time left"),M.P.fmt(left()).left(5)); q.add_child(UI.spacer())
	var n := rate(G.s.hire.id,15); var r := UI.hb(8); q.add_child(r); r.add_child(UI.btn(A("تمديد 15 دقيقة","+15 minutes","+15 minutes"),UI.GRN,func(): (func(): if G.pay(n): G.s.hire.till = float(G.s.hire.till)+900.0; G.save()).call(); _draw(),"clock",Vector2(230,50),19)); r.add_child(M.oldprice(n,false) if G.FREE else UI.label(G.money(n),20,true,UI.YEL))
	q.add_child(UI.btn(A("إرجاع المركبة","Rendre le véhicule","Return the vehicle"),UI.RED,func(): over(); _park(); M.toast(A("شكرا لك","Merci","Thank you")); _draw(),"reset",Vector2(300,50),19))
func _park() -> void: # the vehicle waits beside the road in front of the office
	var P: Play = M.P; P.rig.clear(); P.refresh(); if s.is_empty(): return
	var e: Dictionary = P.W.near_edge(s.road,40.0); var d: Vector2 = e.dir if not e.is_empty() else Vector2(0,-1); var r := Vector2(-d.y,d.x); var side: float = signf(r.dot(Vector2(s.p.x-s.road.x,s.p.z-s.road.z))); if side < 0: d = -d; r = -r
	var c: Vector2 = Vector2(s.road.x,s.road.z)+r*maxf(1.0,(float(e.hw)-1.3) if not e.is_empty() else 2.0); P.place_car(Vector3(c.x,P.W.ground(c.x,c.y),c.y),atan2(-d.x,-d.y))
func _go(m: int) -> void:
	if M.P.jobs and M.P.jobs.on(): M.toast(A("أنه عقدك الحالي أولا","Terminez d'abord votre contrat","Finish your contract first")); return
	if not hire(pick,m): M.toast(A("الرصيد غير كاف","Solde insuffisant","Not enough money")); return
	_park(); G.snd("coin"); M.toast(A("المركبة أمام المكتب","Le véhicule est devant l'agence","The vehicle is in front of the office")); leave()
