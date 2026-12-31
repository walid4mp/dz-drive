class_name Places extends RefCounted
# Every named place of the loaded world in one list, sorted by kind; discovered and favourite places are kept in the save file.
# An entry: {id, n:[ar,fr,en], k:kind, s:detail, r:region, p:position}
const KIND := {"hood":["أحياء","Quartiers","Districts","home",Color(0.98,0.72,0.12)],"sight":["معالم","Lieux connus","Sights","star",Color(0.95,0.45,0.10)],"fuel":["وقود","Carburant","Fuel","fuel",Color(0.86,0.16,0.16)],
	"health":["صحة","Santé","Health","plus",Color(0.10,0.62,0.36)],"work":["ورشات","Garages","Workshops","tools",Color(0.45,0.50,0.58)],"food":["مطاعم ومقاهٍ","Restaurants, cafés","Food, cafés","food",Color(0.90,0.50,0.14)],
	"bus":["محطات النقل","Arrêts, gares","Stops, stations","bus",Color(0.13,0.42,0.86)],"trans":["شحن ونقل","Fret, transport","Freight, transport","truck",Color(0.42,0.24,0.72)],"air":["مطار وميناء","Aéroport, port","Airport, port","plane",Color(0.10,0.55,0.75)],
	"school":["تعليم","Enseignement","Education","school",Color(0.60,0.38,0.16)],"mosque":["مساجد","Mosquées","Mosques","mosque",Color(0.06,0.50,0.30)],"shop":["متاجر","Magasins","Shops","cart",Color(0.80,0.20,0.52)],
	"hotel":["فنادق","Hôtels","Hotels","bed",Color(0.30,0.36,0.72)],"sport":["رياضة وحدائق","Sport, parcs","Sport, parks","ball",Color(0.28,0.62,0.18)],"gov":["إدارة وشرطة","Services publics","Public services","shield",Color(0.20,0.28,0.48)],"park":["مواقف","Parkings","Car parks","parkb",Color(0.20,0.40,0.75)]}
const SUB := {"hood":["hood",["حي","Quartier","District"]],"old":["sight",["معلم تاريخي","Site historique","Historic site"]],"viewpoint":["sight",["معلم","Site à voir","Sight"]],"beach":["sight",["شاطئ","Plage","Beach"]],"artwork":["sight",["نصب","Monument","Monument"]],"fuel":["fuel",["محطة وقود","Station-service","Fuel station"]],
	"hosp":["health",["مستشفى أو عيادة","Hôpital, clinique","Hospital, clinic"]],"pharm":["health",["صيدلية","Pharmacie","Pharmacy"]],"garage":["work",["ورشة سيارات","Garage auto","Car workshop"]],"cars":["work",["معرض سيارات","Vente de voitures","Car dealer"]],"food":["food",["مطعم","Restaurant","Restaurant"]],"cafe":["food",["مقهى","Café","Café"]],
	"bus_stop":["bus",["موقف حافلات","Arrêt de bus","Bus stop"]],"tram":["bus",["محطة ترامواي","Station de tramway","Tram stop"]],"train":["bus",["محطة قطار","Gare","Railway station"]],"ferry_terminal":["air",["محطة بحرية","Gare maritime","Ferry terminal"]],"air":["air",["مطار","Aéroport","Airport"]],"port":["air",["ميناء","Port","Port"]],
	"school":["school",["مدرسة","École","School"]],"uni":["school",["جامعة أو معهد","Université, institut","University, institute"]],"mosque":["mosque",["مسجد","Mosquée","Mosque"]],"mall":["shop",["مركز تجاري","Centre commercial","Shopping centre"]],"whsto":["shop",["متجر WHSTO","Magasin WHSTO","WHSTO shop"]],"books":["shop",["مكتبة","Librairie","Bookshop"]],"hotel":["hotel",["فندق","Hôtel","Hotel"]],
	"stadium":["sport",["ملعب","Stade","Stadium"]],"sport":["sport",["قاعة رياضة","Salle de sport","Sports hall"]],"park":["sport",["حديقة","Parc","Park"]],"police":["gov",["شرطة","Police","Police"]],"gov":["gov",["إدارة","Administration","Public office"]],"cem":["gov",["مقبرة","Cimetière","Cemetery"]],"parking":["park",["موقف سيارات","Parking","Car park"]],
	"depot":["trans",["نقل مهني","Transport professionnel","Professional transport"]],"city":["hood",["مدينة","Ville","City"]],"town":["hood",["مدينة","Ville","Town"]],"gate":["sight",["مدخل مدينة","Entrée de ville","City gate"]],"point":["sight",["نقطة على الخريطة","Point sur la carte","Point on the map"]]}
var W: World; var L := []; var t := 0.0; static var idx := []
static func key(r: int, p: Vector3) -> String: return "%d|%d|%d"%[r,roundi(p.x),roundi(p.z)]
static func make(r: int, n: Array, s: String, p: Vector3) -> Dictionary:
	var a := str(n[0]); var f := str(n[1]) if n.size() > 1 else a; if a == "": a = f
	if f == "": f = a
	return {"id":key(r,p),"n":[a,f,str(n[2]) if n.size() > 2 and str(n[2]) != "" else f],"k":SUB[s][0],"s":s,"r":r,"p":p}
func build(w: World) -> Places:
	W = w; L = []; var r := G.region; var seen := []; var top := W.dests()
	for d in top:
		var f := str(d[0][1]); var s := "viewpoint"
		if f.begins_with("WHSTO"): s = "whsto"
		elif f.begins_with("Librairie"): s = "books"
		elif W.scale_km > 1: s = "town"
		elif f.contains("Aéroport"): s = "air"
		elif f.begins_with("Port ") or f.contains("Port d"): s = "port"
		elif f.contains("Stade"): s = "stadium"
		elif f.begins_with("Hôpital"): s = "hosp"
		elif f.begins_with("Université"): s = "uni"
		elif f.contains("Gare routière"): s = "bus_stop"
		elif f.contains("Mosqu") or f.contains("Djamaa"): s = "mosque"
		elif f == "Gare maritime": s = "ferry_terminal"
		elif f.contains("Gare"): s = "train"
		elif W is GeoWorld and not (f.contains("Fort") or f.contains("Place") or f.contains("Pont") or f.contains("Front") or f.contains("Center") or f.contains("Route") or f.contains("Mont ") or f.contains("Monument") or f.contains("Notre") or f.contains("Maqam") or f.contains("Poste") or f.contains("Jardin") or f.contains("Passerelle") or f.contains("Musée") or f.contains("Palais") or f.contains("Basilique") or f.contains("Phare") or f.contains("Complexe") or f.contains("Cours") or f.contains("Cascade") or f.contains("Théâtre") or f.contains("Siège") or f.contains("Maison de")): s = "hood"
		var e := make(r,d[0],s,d[1]); e.top = 1; L.append(e); seen.append(Vector2(d[1].x,d[1].z))
	if W is GeoWorld:
		for q in W.places:
			if not SUB.has(q[2]) or q[2] in ["city","town"]: continue
			var p := Vector3(q[3],0,q[4]); var nm := [str(q[0]),str(q[1])]
			if nm[0] == "" and nm[1] == "":
				if not q[2] in ["fuel","bus_stop","parking","hosp","police","mosque"]: continue
				nm = SUB[q[2]][1]
			if q[2] == "hood" and seen.any(func(v): return v.distance_to(Vector2(p.x,p.z)) < 420.0) and L.any(func(e): return e.k == "hood" and _same(e.n[1],nm[1])): continue
			if q[2] == "gate": nm = [q[0],q[1],q[1]]
			p.y = W.terr(p.x,p.z); L.append(make(r,nm,q[2],p))
	if W.depots: for s in W.depots.L: L.append(make(r,W.depots.full(s),"depot",s.p))
	for p in W.pumps(): if not L.any(func(e): return e.s == "fuel" and e.p.distance_to(p) < 80.0): L.append(make(r,SUB.fuel[1],"fuel",p))
	return self
static func _same(a: String, b: String) -> bool: return norm(a).contains(norm(b)) or norm(b).contains(norm(a))
static func norm(s: String) -> String: # the same word however it is typed
	s = s.to_lower(); for q in [["é","e"],["è","e"],["ê","e"],["ë","e"],["ï","i"],["î","i"],["à","a"],["â","a"],["ô","o"],["û","u"],["ç","c"],["أ","ا"],["إ","ا"],["آ","ا"],["ة","ه"],["ى","ي"],["گ","ق"],["ڨ","ق"],["’","'"],["-"," "],["chetibo","chteibo"],["chtaibo","chteibo"],["شتيبو","شطيبو"]]: s = s.replace(q[0],q[1])
	for q in ["cite ","hai ","quartier ","حي ","ال"]: s = s.replace(q,"")
	return s.strip_edges()
static func other() -> Array: # names of the other cities, for the search box
	if idx.is_empty() and FileAccess.file_exists("res://dz/index.json"): for q in JSON.parse_string(FileAccess.get_file_as_string("res://dz/index.json")): idx.append(make(int(q[0]),[q[1],q[2]],q[3],Vector3(q[4],0,q[5])))
	return idx
func find(q: String, here: Vector3) -> Array:
	var k := norm(q); if k.length() < 2: return []
	var o := []; var r := G.region
	for e in L+other().filter(func(e): return e.r != r):
		var a := norm(e.n[0]); var b := norm(e.n[1]); var c := -1.0
		if a == k or b == k: c = 0
		elif a.begins_with(k) or b.begins_with(k): c = 1
		elif a.contains(k) or b.contains(k): c = 2
		if c >= 0: o.append([c+(0.0 if e.r == r else 3.0)-(0.6 if e.has("top") else 0.0)+minf(e.p.distance_to(here)/60000.0,0.5),e])
	if W is GeoWorld and W.scale_km == 1: # streets by name
		var hit := {}; for i in W.names.size(): var s := str(W.names[i]); if s != "" and norm(s).contains(k) and hit.size() < 25: hit[i] = null
		if hit.size() > 0:
			for e in W.ecount(): if hit.has(W.enm[e]): var i: int = (W.eof[e]+W.eof[e+1])/2; var p := Vector3(W.ept[2*i],0,W.ept[2*i+1]); if hit[W.enm[e]] == null or p.distance_to(here) < hit[W.enm[e]].distance_to(here): hit[W.enm[e]] = p
			for i in hit: if hit[i] != null: var s := str(W.names[i]).split("|"); var e := make(r,[s[0],s[s.size()-1]],"point",hit[i]); e.st = 1; o.append([2.2+minf(hit[i].distance_to(here)/60000.0,0.5),e])
	o.sort_custom(func(a,b): return a[0] < b[0]); return o.map(func(a): return a[1])
func info(e: Dictionary) -> Array: # what really stands around: counts from the map data
	var c := {}; for q in L: if q.p.distance_to(e.p) < 900.0 and q.id != e.id: c[q.k] = int(c.get(q.k,0))+1
	var o := []; for k in ["school","health","mosque","food","bus","fuel","sport","shop","hotel"]: if c.has(k): o.append([k,c[k]])
	return o
func nearest_hood(p: Vector3) -> Dictionary:
	var b := {}; var d := 1500.0; for e in L: if e.k == "hood" and e.p.distance_to(p) < d: d = e.p.distance_to(p); b = e
	return b
func at_point(p: Vector3) -> Dictionary: # any tapped point becomes a place with an honest name
	var s := W.street(p).split("|"); var h := nearest_hood(p); var n := ["نقطة على الخريطة","Point sur la carte","Point on the map"]; if s[0] != "": n = [s[0],s[s.size()-1],s[s.size()-1]]
	elif not h.is_empty(): n = ["قرب "+h.n[0],"Près de "+h.n[1],"Near "+h.n[2]]
	return make(G.region,n,"point",p)
# ------------------------------------------------------------ kept in the save file
static func pack(e: Dictionary) -> Array: return [e.n[0],e.n[1],e.n[2],e.s,e.r,roundi(e.p.x),roundi(e.p.z)]
static func unpack(a: Array) -> Dictionary: return make(int(a[4]),[a[0],a[1],a[2]],str(a[3]) if SUB.has(str(a[3])) else "point",Vector3(a[5],0,a[6]))
static func fav(e: Dictionary) -> bool: return G.s.favp.has(e.id)
static func set_fav(e: Dictionary) -> bool:
	if G.s.favp.has(e.id): G.s.favp.erase(e.id)
	elif G.s.favp.size() < 200: G.s.favp[e.id] = pack(e)
	G.save(); return fav(e)
func tick(dt: float, P: Play) -> void: # districts and sights become known by going there
	t -= dt; if t > 0: return
	t = 1.0; var p := P.me_pos()
	for e in L:
		if not e.k in ["hood","sight","air","trans","sport"] or absf(e.p.x-p.x) > 260 or absf(e.p.z-p.z) > 260 or G.s.disc.has(e.id) or e.p.distance_to(p) > (260.0 if e.k == "hood" else 110.0): continue
		G.s.disc[e.id] = pack(e); if not W is Motorway: P.toast(G.t("discovered")+"  "+G.tr3(e.n))
		G.earn(0,20); return
