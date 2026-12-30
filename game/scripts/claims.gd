class_name Claims extends RefCounted
# The host of a room keeps its own record of every signed contract and of what each player really drove.
# A guest never says how much money a trip is worth: the host works it out again and answers with the amount.
const VMAX := 48.0 # m/s, faster than any truck or bus in the game
static func inside(r: int, p: Vector3) -> bool: # a point of world r, not outside its map
	if r < 0 or r > 7 or not p.is_finite(): return false
	if not G.REG[r].id in GeoWorld.DIR: return absf(p.x) < 890 and absf(p.z) < 890
	var m: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(str(GeoWorld.DIR[G.REG[r].id])+"meta.json")); return p.x > m.x0+60 and p.z > m.z0+60 and p.x < m.x0+(m.nx-1)*m.cell-60 and p.z < m.z0+(m.nz-1)*m.cell-60
static func site_pos(w: String, id: String) -> Array: # [position, tolerance] in the world w, [] when the place does not exist
	for q in Depots.AT.get(w,[]):
		if q[0] == id: var m: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(str(GeoWorld.DIR[w])+"meta.json")); return [Landmarks.at2(m,q[5],q[6]),float(q[7])+250.0]
	if w == "dz" and id.length() > 2 and id[0] in ["c","b"]: var i: int = Jobs.KM.n.find(id.substr(2)); if i >= 0: return [Vector3(Jobs.KM.p[i][0],0,Jobs.KM.p[i][1]),1900.0]
	return []
static func far(a: Dictionary, b: Dictionary) -> bool: return a.w != b.w or a.w == "dz"
static func km_ok(j: Dictionary) -> bool: # the distance in the contract has to be the distance on the map
	if far(j.from,j.to): return absf(float(j.km)-Jobs.city_km(str(Jobs.city_of(j.from.w,j.from.id)[1]),str(Jobs.city_of(j.to.w,j.to.id)[1]))) < 1.5
	var a := site_pos(j.from.w,j.from.id); var b := site_pos(j.to.w,j.to.id); if a.is_empty() or b.is_empty(): return false
	var d: float = a[0].distance_to(b[0])/1000.0; return float(j.km) < d*2.6+6.0 or j.from.id == j.to.id and float(j.km) < 60.0
static func clean(j) -> Dictionary: # only a contract the game itself could have written comes through
	if not j is Dictionary or not j.get("t") in ["cargo","bus"]: return {}
	for k in ["from","to"]: if not j.get(k) is Dictionary or site_pos(str(j[k].get("w","")),str(j[k].get("id",""))).is_empty(): return {}
	for k in ["km","pay"]: if not (j.get(k) is float or j.get(k) is int) or not is_finite(j[k]): return {}
	if float(j.km) <= 0 or float(j.km) > 4000 or not km_ok(j): return {}
	var o := {"t":j.t,"from":{"w":str(j.from.w),"id":str(j.from.id)},"to":{"w":str(j.to.w),"id":str(j.to.id)},"km":float(j.km),"rent":1 if str(j.get("rent","")) != "" and not j.has("fl") else 0,"boss":str(j.get("boss","")).left(24),"own":1 if int(j.get("own",0)) else 0}
	if j.t == "cargo":
		if not Cargo.GOODS.has(j.get("g")) or not Cargo.GOODS[j.g].veh.has(j.get("v")) or not (j.get("kg") is float or j.get("kg") is int) or not is_finite(j.kg): return {}
		o.g = j.g; o.v = j.v; o.kg = clampf(float(j.kg),0.0,Cargo.cap(j.v)*float(Cargo.GOODS[j.g].t)); o.urg = 1 if float(j.get("lim",0.0)) > 0 else 0; o.pay = Jobs.fee(j.g,j.v,o.km,o.kg,o.urg == 1); o.lim = (240.0+o.km*1000.0/(10.0 if far(o.from,o.to) else 1.0)/(15.0 if far(o.from,o.to) else 8.5)) if o.urg else 0.0
	else:
		if not str(j.get("k","")) in ["urb","shift","int","tour","vip"] or not j.get("stops") is Array or j.stops.size() > 40: return {}
		o.k = str(j.k); o.ns = j.stops.size(); o.cap = clampi(int(j.get("cap",0)),0,60); o.pay = BusLine.fee(o.k,o.km,o.ns)
	return o
static func same(a: Dictionary, b: Dictionary) -> bool:
	for k in ["t","km","pay","from","to"]: if str(a[k]) != str(b[k]): return false
	return a.get("g","") == b.get("g","") and a.get("v","") == b.get("v","") and a.get("k","") == b.get("k","")
static func need(j: Dictionary, pos: Vector3, reg: int) -> float: # metres that have to be driven at least from where the contract was registered
	if far(j.from,j.to):
		if reg == 7: var i: int = Jobs.KM.n.find(str(Jobs.city_of(j.to.w,j.to.id)[1])); return maxf(0.0,(Vector2(pos.x-Jobs.KM.p[i][0],pos.z-Jobs.KM.p[i][1]).length()-2500.0)*0.8)
		return 0.0 if reg == RegOf(j.to.w) else float(j.km)*100.0*0.40
	var a := site_pos(j.to.w,j.to.id); return maxf(0.0,(pos.distance_to(a[0])-a[1])*0.8) if j.from.id != j.to.id else float(j.km)*350.0
static func RegOf(w: String) -> int: return int(Jobs.RG.get(w,7)) if w != "dz" else 7
static func judge(r: Dictionary, j, st: Dictionary) -> Array: # r: the host's record. -> [money, reason]
	if r.is_empty(): return [0,"no contract"]
	var c := clean(j); if c.is_empty() or not same(r.j,c): return [0,"other contract"]
	var t := (Time.get_ticks_msec()-int(r.t))/1000.0; if st.odo-float(r.odo) < float(r.need): return [0,"distance"]
	if t < float(r.need)/VMAX: return [0,"time"]
	var e := site_pos(c.to.w,c.to.id); if int(st.reg) != RegOf(c.to.w) or st.pos.distance_to(e[0]*Vector3(1,0,1)+Vector3(0,st.pos.y,0)) > e[1]+400.0: return [0,"place"]
	var f := func(k: String, lo: float, hi: float, d: float) -> float: var x = j.get(k,d); return clampf(float(x),lo,hi) if (x is float or x is int) and is_finite(x) else d
	c.rent = "x" if c.rent else ""; if c.t == "cargo": c.cond = f.call("cond",0.0,100.0,0.0); c.el = maxf(f.call("el",0.0,1e6,1e6),float(r.need)/VMAX); c.ass = int(f.call("ass",0,1,1)); return [Jobs.settle(c)[0],""]
	c.happy = f.call("happy",0.0,100.0,0.0); c.late = int(f.call("late",0,99,99)); c.fare = minf(f.call("fare",0.0,1e7,0.0),float(BusLine.price(c.k,c.km)*c.cap*(int(c.ns)+1)*(1.0 if c.k in ["urb","shift"] else 1.0))); return [BusLine.settle(c)[0],""]
