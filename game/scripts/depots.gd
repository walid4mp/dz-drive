class_name Depots extends Node3D
# Freight yards and bus stations. Land is searched beside the roads near real places; no real building is removed.
const HX := 24.0; const HZ := 21.0; const BX := 18.0; const BZ := 15.0
# world: [key, kind, Arabic, French, English, lon, lat, radius]
const AT := {
"oran":[["o_port","port","ميناء وهران","Port d'Oran","Port of Oran",-0.6319,35.7093,2600],["o_senia","cargo","السانية","Es Sénia","Es Senia",-0.5826,35.6172,2600],["o_est","cargo","شرق وهران","Oran Est","East Oran",-0.5743,35.6951,2600],["o_aero","parcel","مطار وهران","Aéroport d'Oran","Oran airport",-0.6193,35.6221,2600],["o_bahia","bus","محطة الباهية","Gare El Bahia","El Bahia station",-0.6123,35.6795,1600],["o_morchid","bus","محطة المرشد","Gare de Morchid","Morchid station",-0.5941,35.7073,1600],["o_colonel","bus","حي العقيد لطفي","Cité Colonel Lotfi","Colonel Lotfi",-0.5903,35.7262,1800]],
"algiers":[["a_port","port","ميناء الجزائر","Port d'Alger","Port of Algiers",3.0654,36.760,2600],["a_oued","cargo","وادي السمار","Oued Smar","Oued Smar",3.1956,36.7010,2600],["a_badr","parcel","حي البدر","Hai El Badr","Hai El Badr",3.1018,36.7247,2600],["a_khar","bus","محطة الخروبة","Gare du Kharouba","Kharouba station",3.1177,36.7341,1800],["a_ben","bus","بن عكنون","Ben Aknoun","Ben Aknoun",3.0057,36.7527,1800],["a_boum","bus","بومعطي","Boumaati","Boumaati",3.1413,36.7140,1800]],
"annaba":[["n_port","port","ميناء عنابة","Port d'Annaba","Port of Annaba",7.7660,36.8930,2600],["n_hadjar","cargo","مركب الحجار","Complexe d'El Hadjar","El Hadjar steelworks",7.7130,36.7990,2800],["n_zone","cargo","المنطقة الصناعية بون بوشي","Zone industrielle Pont Bouchet","Pont Bouchet industrial area",7.7485,36.8156,2600],["n_aero","parcel","مطار عنابة","Aéroport d'Annaba","Annaba airport",7.8094,36.8240,2600],["n_sogral","bus","المحطة البرية عنابة","Gare routière Sandid","Sandid bus station",7.7115,36.8605,2000],["n_hattab","bus","محطة الحطاب","Gare routière El Hattab","El Hattab station",7.7537,36.8997,1600],["n_bouni","bus","البوني","El Bouni","El Bouni",7.7414,36.8548,1800]],
"guelma":[["g_fedj","cargo","المنطقة الصناعية الفجوج","Zone industrielle El Fedjoudj","El Fedjoudj industrial area",7.4164,36.4899,2800],["g_zone","cargo","المنطقة الصناعية قالمة","Zone industrielle de Guelma","Guelma industrial area",7.4500,36.4646,2600],["g_belk","parcel","بلخير","Belkheir","Belkheir",7.4764,36.4634,2600],["g_gare","bus","المحطة البرية قالمة","Gare routière de Guelma","Guelma bus station",7.4337,36.4715,1800],["g_helio","bus","هيليوبوليس","Héliopolis","Heliopolis",7.4423,36.5058,1800],["g_debagh","bus","حمام دباغ","Hammam Debagh","Hammam Debagh",7.2677,36.4603,1800],["g_bouma","bus","بومهرة أحمد","Boumahra Ahmed","Boumahra Ahmed",7.5143,36.4604,1800]],
"constantine":[["c_ali","cargo","علي منجلي","Ali Mendjeli","Ali Mendjeli",6.5737,36.2502,2800],["c_zou","cargo","زواغي","Zouaghi","Zouaghi",6.5890,36.3472,2800],["c_est","bus","المحطة الشرقية","Gare routière Est","East station",6.6225,36.3519,2200],["c_ouest","bus","المحطة الغربية","Gare routière Ouest","West station",6.5848,36.3288,2200]]}
const KN := {"cargo":["مستودع شحن","Dépôt de fret","Freight depot"],"port":["محطة حاويات","Terminal conteneurs","Container terminal"],"parcel":["مركز الطرود","Centre de colis","Parcel centre"],"bus":["محطة حافلات","Gare routière","Bus station"],"rest":["استراحة وموقف شاحنات","Aire de repos et parking poids lourds","Rest area and truck park"]}
var W: World; var L := []; var ms := 0.0
func build(w: World) -> void:
	W = w; var t0 := Time.get_ticks_msec(); if not W.geo: return
	if W.scale_km == 1: for q in AT.get(W.id,[]): _place(q[0],q[1],[q[2],q[3],q[4]],Landmarks.at(q[5],q[6]),q[7])
	else:
		for q in W.places: if q[2] in ["city","town"]: for k in ["cargo","bus"]: _place(k[0]+"_"+str(q[1]),k,[q[0],q[1],q[1]],Vector3(q[3],0,q[4]),1500.0)
		var i := 0; if FileAccess.file_exists("res://dz/rest.json"): for q in JSON.parse_string(FileAccess.get_file_as_string("res://dz/rest.json")): i += 1; var k: int = Jobs.KM.n.find(q[2]); _place("r_%d"%i,"rest",[Jobs.KM.ar[k],q[2],q[2]],Vector3(q[0],0,q[1]),900.0)
	ms = Time.get_ticks_msec()-t0
func find(id: String) -> Dictionary:
	for s in L: if s.id == id: return s
	return {}
func size_of(k: String) -> Vector2: return Vector2(BX,BZ) if k in ["bus","rest"] else Vector2(HX,HZ)
func clear(c: Vector2, ax: Vector2, h: Vector2, slope: float) -> bool:
	var nz := Vector2(-ax.y,ax.x); var lo := 1e9; var hi := -1e9
	for a in 9:
		for b in 8:
			var q := c+ax*h.x*(a/4.0-1.0)+nz*h.y*(b/3.5-1.0); var y := W.terr(q.x,q.y); lo = minf(lo,y); hi = maxf(hi,y)
			if hi-lo > slope or W.cover(q.x,q.y) in [7,8] or W.dks.at(q.x,q.y,9999.0) > 0.3: return false
	if lo < 0.5 and W.id != "dz": return false
	var r := h.length(); for s in W.shops.L: if c.distance_to(Vector2(s.p.x,s.p.z)) < r+12.0: return false
	for s in L: if c.distance_to(Vector2(s.p.x,s.p.z)) < r+size_of(s.k).length(): return false
	if c.distance_to(Vector2(W.spawn.x,W.spawn.z)) < r+8.0: return false
	for q in W.pumps(): if c.distance_to(Vector2(q.x,q.z)) < r+16: return false
	for q in W.skipb: if c.distance_to(Vector2(q.x,q.y)) < q.z+h.x: return false
	for e in W.edges_near(Vector3(c.x,0,c.y),r+14.0):
		var m := W.ew(e)*0.5+W.eside(e)*0.6+0.2; var R := _rect(c,ax,h+Vector2(m,m)); var ps := W.edge_pts(e); if Geometry2D.is_point_in_polygon(ps[0],R) or not Geometry2D.intersect_polyline_with_polygon(ps,R).is_empty(): return false
	var R := _rect(c,ax,h); var bb := Rect2(c-Vector2(r,r),Vector2(r,r)*2); var k: Vector2i = W.ck(c.x,c.y)
	for a in range(-1,2): for b in range(-1,2): for p in W.shops._polys(k+Vector2i(a,b)): if p[0].intersects(bb) and not Geometry2D.intersect_polygons(p[1],R).is_empty(): return false
	return true
func _rect(c: Vector2, ax: Vector2, h: Vector2) -> PackedVector2Array: var nz := Vector2(-ax.y,ax.x); return PackedVector2Array([c-ax*h.x-nz*h.y,c+ax*h.x-nz*h.y,c+ax*h.x+nz*h.y,c-ax*h.x+nz*h.y])
func _place(id: String, k: String, n: Array, o: Vector3, rad: float) -> void:
	if _try(id,k,n,o,rad,6 if W.scale_km == 1 else 4) or W.scale_km == 1: return
	_try(id,k,n,o,rad*1.6,8)
func _try(id: String, k: String, n: Array, o: Vector3, rad: float, w2: int) -> bool:
	var h := size_of(k)
	for ring in ([0.35,1.0] if rad > 1000 else [1.0]):
		for slope in ([2.2,4.0] if W.scale_km == 1 else [2.2,4.0,6.0]):
			var tried := 0
			for q in W.shops._cands(o,rad*ring,w2):
				tried += 1; if tried%2 and ring == 1.0: continue
				var nr: Vector2 = q[1]; var c: Vector2 = q[0]+nr*(q[2]+h.y+1.2); if not clear(c,Vector2(-nr.y,nr.x),h,slope): continue
				var y := W.terr(c.x,c.y); var yaw := atan2(nr.x,nr.y); var s := {"id":id,"k":k,"n":n,"p":Vector3(c.x,y,c.y),"yaw":yaw,"road":Vector3(q[0].x,W.ground(q[0].x,q[0].y),q[0].y),"node":null}; L.append(s); W.keep.append(Vector3(c.x,c.y,h.length()*0.92)); return true
	return false
func full(s: Dictionary) -> Array: var a: Array = KN[s.k]; return range(3).map(func(i): return str(a[i])+" · "+str(s.n[i]))
var near: Yard; var t := 0.0; var yd := {}
func yard(s: Dictionary) -> Yard:
	if not yd.has(s.id): yd[s.id] = Yard.new().build(W,s)
	return yd[s.id]
func at(p: Vector3) -> Dictionary: # the site whose yard holds this point
	for s in L: if absf(s.p.x-p.x)+absf(s.p.z-p.z) < 80: var q: Vector3 = (p-s.p).rotated(Vector3.UP,-s.yaw); var h := size_of(s.k); if absf(q.x) < h.x+1 and q.z > -h.y-3 and q.z < h.y+1: return s
	return {}
func nearest(p: Vector3, k: Array) -> Dictionary:
	var b := {}; var bd := 1e12; for s in L: if s.k in k: var d: float = s.p.distance_squared_to(p); if d < bd: bd = d; b = s
	return b
func tick(P: Play, dt: float) -> void: # yards exist only near the player
	t -= dt; var me := P.me_pos()
	for k in yd: if yd[k].s.p.distance_squared_to(me) < 3600: yd[k].J = P.jobs; yd[k].tick(dt)
	if t > 0: return
	t = 0.5; for s in L:
		var d: float = s.p.distance_to(me); if not yd.has(s.id) and d < 420: yard(s); break
		elif yd.has(s.id) and d > 620: yd[s.id].queue_free(); yd.erase(s.id)
