class_name Company
# The player's own transport company. It keeps its own cash, so the free test period of the shops does not hide the economy.
# G.s.co = {name,logo,col,cash,lv,mk,tr,fleet:[{id,col,km,job}],drv:[{n,sk,wage,v,auto}],inc,exp,trips,log,id}
const LOGOS := ["truck","bus","star","road","flag","box","pin","trophy","cloud","gear","clock","light"]; const NEED := 3; const START := 40000; const DEPOT := [3,6,10,16]; const TRIP := 4.0 # seconds of real time per kilometre
const FN := ["كمال","نبيل","سمير","رشيد","ياسين","مراد","حكيم","فريد","جمال","لطفي","سفيان","عادل","نادية","سميرة","ليندة","حياة"]; const LN := ["بن علي","مزيان","بوزيد","حداد","زروقي","عمراني","بلقاسم","شريف","قاسي","مرابط"]
const FF := ["Kamel","Nabil","Samir","Rachid","Yacine","Mourad","Hakim","Farid","Djamel","Lotfi","Sofiane","Adel","Nadia","Samira","Linda","Hayat"]; const LF := ["Benali","Meziane","Bouzid","Haddad","Zerrouki","Amrani","Belkacem","Cherif","Kaci","Merabet"]
static func has() -> bool: return not G.s.co.is_empty()
static func can() -> bool: return int(G.s.jd) >= NEED and G.level() >= 2
static func now() -> float: return Time.get_unix_time_from_system()
static func create(n: String, logo: int, col: int) -> void:
	G.s.co = {"name":clean(n),"logo":logo,"col":col,"cash":START,"lv":0,"mk":0,"tr":0,"fleet":[],"drv":[],"inc":0,"exp":0,"trips":0,"log":[],"id":randi()%900000+100000,"home":Jobs.CT.get(G.REG[G.region].id,"Oran"),"td":0,"tc":0}; G.s.owner = true; G.save()
static func clean(n: String) -> String: n = n.strip_edges().left(18); return n if n != "" else "DZ TRANS"
static func book(t: Array, v: int) -> void: # every change of the cash goes through here and into the log
	var c: Dictionary = G.s.co; c.cash = int(c.cash)+v; if v >= 0: c.inc = int(c.inc)+v
	else: c.exp = int(c.exp)-v
	c.log.push_front([Time.get_date_string_from_system(),t,v]); c.log = c.log.slice(0,40)
static func spend(t: Array, v: int) -> bool:
	if int(G.s.co.cash) < v: return false
	book(t,-v); return true
# ------------------------------------------------------------ vehicles, drivers, upgrades
static func price(id: String) -> int: return int(G.car(id).price*0.6) # used vehicles for companies
static func slots() -> int: return DEPOT[int(G.s.co.lv)]
static func buy(id: String) -> int: # 0 done, 1 depot full, 2 not enough cash
	if G.s.co.fleet.size() >= slots(): return 1
	if not spend(["شراء مركبة","Achat véhicule","Vehicle bought"],price(id)): return 2
	G.s.co.fleet.append({"id":id,"col":int(G.s.co.col),"km":0.0,"job":{}}); G.save(); return 0
static func sell(i: int) -> void:
	var f: Dictionary = G.s.co.fleet[i]; if not f.job.is_empty() or f.has("till"): return
	book(["بيع مركبة","Vente véhicule","Vehicle sold"],int(price(f.id)*0.6)); _drop(i); G.save()
static func _drop(i: int) -> void:
	for d in G.s.co.drv: if int(d.v) == i: d.v = -1
	for d in G.s.co.drv: if int(d.v) > i: d.v = int(d.v)-1
	G.s.co.fleet.remove_at(i)
static func ended() -> void: # hired vehicles whose days are over go back once they stand still
	for i in range(G.s.co.fleet.size()-1,-1,-1): var f: Dictionary = G.s.co.fleet[i]; if f.has("till") and float(f.till) < now() and f.job.is_empty() and not f.has("out"): _drop(i)
static func people() -> Array: # five people look for work each day
	var r := RandomNumberGenerator.new(); r.seed = hash(Time.get_date_string_from_system()+str(G.s.co.id)); var o := []; for k in 5: var a := r.randi()%FN.size(); var b := r.randi()%LN.size(); var s := r.randi_range(1,5); o.append({"n":[FN[a]+" "+LN[b],FF[a]+" "+LF[b],FF[a]+" "+LF[b]],"sk":s,"wage":snappedf(3.0+s*0.7,0.1),"v":-1,"auto":true})
	return o.filter(func(d): return not G.s.co.drv.any(func(q): return q.n[1] == d.n[1]))
static func hire(d: Dictionary) -> bool:
	if G.s.co.drv.size() >= slots(): return false
	d = d.duplicate(true); var used: Array = G.s.co.drv.map(func(q): return int(q.v)); for k in G.s.co.fleet.size(): if not k in used: d.v = k; break
	G.s.co.drv.append(d); G.save(); return true
static func fire(i: int) -> bool:
	var v := int(G.s.co.drv[i].v); if v >= 0 and not G.s.co.fleet[v].job.is_empty(): return false
	G.s.co.drv.remove_at(i); G.save(); return true
const UP := {"lv":[12000,30000,70000],"mk":[6000,14000,30000],"tr":[5000,12000,26000]}
static func up_cost(k: String) -> int: var l := int(G.s.co[k]); return UP[k][l] if l < 3 else 0
static func upgrade(k: String) -> bool:
	var c := up_cost(k); if c == 0 or not spend(["تطوير الشركة","Amélioration","Upgrade"],c): return false
	G.s.co[k] = int(G.s.co[k])+1; G.save(); return true
# ------------------------------------------------------------ trips of the hired drivers: they last real time, also while the game is closed
static func trip_offer(f: Dictionary, sd: int) -> Dictionary: # a contract between two real towns
	var r := RandomNumberGenerator.new(); r.seed = sd; var K: Dictionary = Jobs.KM; var home: int = maxi(0,K.n.find(str(G.s.co.get("home","Oran")))); var a: int = K.n.find(str(f.get("at",K.n[home]))); if a < 0: a = home
	var b: int = home if a != home and r.randf() < 0.6 else r.randi()%K.n.size(); var t := 0; while (b == a or K.d[a][b] < 40 or K.d[a][b] > 700 and b != home) and t < 60: b = r.randi()%K.n.size(); t += 1
	var km := float(K.d[a][b]); if km <= 0: return {}
	if int(G.car(f.id).k) == 7: return {"t":"bus","a":a,"b":b,"km":km,"pay":int(BusLine.fee("int",km,0)+km*14)}
	var gs := Cargo.GOODS.keys().filter(func(g): return Cargo.GOODS[g].veh.any(func(v): return v == f.id or Trailer.SPEC.has(v) and CarVis.SPEC[f.id].get("kind","") == "tractor")); if gs.is_empty(): return {}
	var g: String = gs[r.randi()%gs.size()]; var vs: Array = Cargo.GOODS[g].veh.filter(func(v): return v == f.id or Trailer.SPEC.has(v) and CarVis.SPEC[f.id].get("kind","") == "tractor"); var v: String = vs[0]; var kg := Cargo.cap(v)*float(Cargo.GOODS[g].t)*r.randf_range(0.7,1.0); return {"t":"cargo","g":g,"tr":v if Trailer.SPEC.has(v) else "","a":a,"b":b,"km":km,"pay":Jobs.fee(g,v,km,kg,false)}
static func send(i: int, t := -1.0) -> bool: # driver i leaves with the next contract
	var d: Dictionary = G.s.co.drv[i]; if int(d.v) < 0 or int(d.v) >= G.s.co.fleet.size(): return false
	var f: Dictionary = G.s.co.fleet[int(d.v)]; if not f.job.is_empty() or f.has("out"): return false
	if t < 0: t = now()
	var o := trip_offer(f,hash(str(t)+str(i)+f.id)); if o.is_empty(): return false
	o.t0 = t; o.t1 = t+FleetTrucks.span(o); f.job = o; return true
static func update() -> int: # settles every trip that has ended; returns how many
	if not has(): return 0
	var n := 0; var c: Dictionary = G.s.co; var t := now()
	for i in c.drv.size():
		var d: Dictionary = c.drv[i]; var guard := 0
		while int(d.v) >= 0 and int(d.v) < c.fleet.size() and guard < 30:
			guard += 1; var f: Dictionary = c.fleet[int(d.v)]; if f.job.is_empty():
				if d.auto and not f.has("out") and float(f.get("till",1e12)) > t: send(i)
				break
			var j: Dictionary = f.job; if float(j.t1) > t: break
			f.job = {}; f.at = Jobs.KM.n[int(j.b)]; f.km = float(f.km)+float(j.km); var net := result(j,d); book([Jobs.KM.ar[int(j.a)]+" - "+Jobs.KM.ar[int(j.b)],Jobs.KM.n[int(j.a)]+" - "+Jobs.KM.n[int(j.b)],Jobs.KM.n[int(j.a)]+" - "+Jobs.KM.n[int(j.b)]],net); c.trips = int(c.trips)+1; n += 1
			if d.auto and t-float(j.t1) < 6*3600.0 and float(f.get("till",1e12)) > float(j.t1): send(i,float(j.t1))
	ended(); if n > 0: G.save()
	return n
static func result(j: Dictionary, d: Dictionary) -> int: # pay less wage, fuel and what a careless driver breaks
	var r := RandomNumberGenerator.new(); r.seed = hash(str(j.t0)+d.n[1]); var p := float(j.pay)*(1.0+0.08*int(G.s.co.mk)); var bad := r.randf() < 0.22-0.035*int(d.sk)-0.02*int(G.s.co.tr); return int(p*(0.72 if bad else 1.0)-float(j.km)*(float(d.wage)+5.5-0.5*int(G.s.co.tr)))
static func idle(v: String) -> int: # a free company vehicle that can do the work
	if not has(): return -1
	var u: Array = G.s.co.drv.map(func(q): return int(q.v)); for i in G.s.co.fleet.size():
		var f: Dictionary = G.s.co.fleet[i]; if f.job.is_empty() and not i in u and (CarVis.SPEC[f.id].get("kind","") == "tractor" if Trailer.SPEC.has(v) else f.id == v): return i
	return -1
# ------------------------------------------------------------ the owner's own trips
static func income(j: Dictionary, pay: int) -> int: # returns what goes into the player's pocket
	if not has() or int(j.get("own",0)) == 0: return pay
	var fuel := int(float(j.km)*5.5); book([Jobs.KM_name(j,0),Jobs.KM_name(j,1),Jobs.KM_name(j,1)],pay-fuel); G.s.co.trips = int(G.s.co.trips)+1; for f in G.s.co.fleet: if f.has("out"): f.erase("out"); f.km = float(f.km)+float(j.km)
	return 0
static func member(u: String, n: String) -> void: # a friend joined the company as a driver
	if not has(): return
	if not G.s.co.has("staff"): G.s.co.staff = {}
	if not G.s.co.staff.has(u): G.s.co.staff[u] = {"n":n,"trips":0,"inc":0}
	G.save()
static func commission(a: Array) -> void: # [money, name, uid, place] sent by the host of the room after a checked delivery
	var n := maxi(0,int(a[0])); if not has(): G.earn(n,0); return
	if G.s.co.get("staff",{}).has(a[2]): var m: Dictionary = G.s.co.staff[a[2]]; m.trips = int(m.trips)+1; m.inc = int(m.inc)+n
	book([str(a[1])+" · "+str(a[3]),str(a[1]),str(a[1])],n); G.save()
static func draw_out(n: int) -> bool:
	if not spend(["سحب أرباح","Retrait","Withdrawal"],n): return false
	G.s.coins += n; G.save(); return true
static func put_in(n: int) -> bool:
	if int(G.s.coins) < n: return false
	G.s.coins -= n; book(["إيداع","Dépôt","Deposit"],n); G.save(); return true
