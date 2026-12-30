class_name Cargo
# What is carried: goods, the trailers that suit them, weight, pay and how a load looks
# way: fork = pallets by forklift, roll = drives up by itself, crane = lowered by the gantry, hose = pumped
const GOODS := {
"food":{"n":["مواد غذائية","Produits alimentaires","Groceries"],"u":"crates","way":"fork","veh":["tbox","hino","isuzu","crafter"],"t":0.55,"pay":1.0,"soft":1.0},
"furn":{"n":["أثاث وأجهزة منزلية","Meubles et électroménager","Furniture and appliances"],"u":"furn","way":"fork","veh":["tbox","hino","isuzu"],"t":0.30,"pay":1.15,"soft":1.5},
"parcel":{"n":["طرود وملابس","Colis et vêtements","Parcels and clothing"],"u":"boxes","way":"fork","veh":["boxer","crafter","isuzu","tbox"],"t":0.35,"pay":1.1,"soft":1.1},
"build":{"n":["مواد بناء","Matériaux de construction","Building materials"],"u":"cement","way":"fork","veh":["tbuild"],"t":1.0,"pay":1.1,"soft":0.6},
"cars":{"n":["سيارات","Voitures","Cars"],"u":"car","way":"roll","veh":["tcars"],"t":0.6,"pay":1.5,"soft":1.6},
"bikes":{"n":["دراجات نارية","Motos","Motorcycles"],"u":"bike","way":"fork","veh":["hino","tbox"],"t":0.25,"pay":1.4,"soft":1.6},
"cont":{"n":["حاوية ميناء","Conteneur maritime","Port container"],"u":"container","way":"crane","veh":["tlow"],"t":0.6,"pay":1.35,"soft":0.7},
"goods":{"n":["بضائع حاويات مشتركة","Groupage en conteneur","Mixed container goods"],"u":"boxes","way":"fork","veh":["tcont"],"t":0.75,"pay":1.15,"soft":1.0},
"cold":{"n":["مواد مبردة","Produits frais","Chilled goods"],"u":"crates","way":"fork","veh":["treefer"],"t":0.7,"pay":1.35,"soft":1.2},
"agri":{"n":["محاصيل زراعية","Produits agricoles","Farm produce"],"u":"sacks","way":"fork","veh":["tbuild","hino","isuzu"],"t":0.8,"pay":1.05,"soft":0.9},
"timber":{"n":["أخشاب","Bois","Timber"],"u":"logs","way":"fork","veh":["ttimber"],"t":0.8,"pay":1.15,"soft":0.6},
"heavy":{"n":["آلة أشغال","Engin de chantier","Construction machine"],"u":"loader","way":"roll","veh":["tlow"],"t":0.7,"pay":1.7,"soft":1.0},
"fluid":{"n":["مياه وحليب","Eau et lait","Water and milk"],"u":"","way":"hose","veh":["ttank"],"t":0.85,"pay":1.2,"soft":0.5}}
const VAN := {"boxer":[-0.62,0.62,0.66,2.1,0.35,2.55],"crafter":[-0.66,0.66,0.70,2.2,0.40,2.75]}
static var MM := {}
static func space(v: String) -> Array: # the loading room of a trailer, truck or van: x0 x1 floor top z0 z1
	if VAN.has(v): return VAN[v]
	var q = Trailer.SPEC[v].cargo if Trailer.SPEC.has(v) else CarVis.SPEC[v].get("cargo"); return q if q else []
static func cap(v: String) -> float: return float(Trailer.SPEC[v].cap) if Trailer.SPEC.has(v) else float({"boxer":1200,"crafter":1400}.get(v,G.car(v).get("cap",1500)))
static func slots(g: String, v: String) -> Array: # [position, tilt] of each load, front first
	var d: Dictionary = GOODS[g]; if d.way == "hose": return []
	if d.u == "car": return Trailer.SPEC[v].slots.map(func(q): return [Vector3(q[0],q[1],q[2]),q[3]])
	var s := space(v); if d.u in ["container","loader"]: return [[Vector3(0,s[2],(s[4]+s[5])*0.5+(0.0 if d.u == "container" else 0.3)),0.0]]
	var st := {"logs":4.2,"bike":2.3}.get(d.u,1.22) as float; var n := int((s[5]-s[4]-0.1)/st); return range(n).map(func(k): return [Vector3(0,s[2],s[4]+st*(k+0.5)+0.05),0.0])
static func fit(v: String) -> float: var s := space(v); return minf(1.0,(s[1]-s[0])/2.34) if s.size() > 0 else 1.0
static func _mm(k: String, m: Mesh, T: Array) -> MultiMeshInstance3D:
	if not MM.has(k):
		var q := MultiMesh.new(); q.transform_format = MultiMesh.TRANSFORM_3D; q.mesh = m; q.instance_count = T.size(); for i in T.size(): q.set_instance_transform(i,T[i])
		MM[k] = q
	var n := MultiMeshInstance3D.new(); n.multimesh = MM[k]; n.visibility_range_end = 150; return n
static func _pal(x: float, b: ML.MB) -> void: # wooden pallet 1.2 x 1.0
	var c := Color(0.58,0.43,0.27); for q in 5: b.bx(Vector3(x,0.125,-0.44+q*0.22),Vector3(1.12,0.025,0.15),c*(0.9+0.05*(q%3)))
	for q in 3: b.bx(Vector3(x-0.5+q*0.5,0.06,0),Vector3(0.10,0.10,1.0),c*0.75)
static func mesh(k: String, f: Callable, vis := 160.0) -> MeshInstance3D:
	if not MM.has(k): var b := ML.MB.new(); f.call(b); MM[k] = b.commit(ArrayMesh.new(),ML.std("shop",Color.WHITE,0.7))
	var i := MeshInstance3D.new(); i.mesh = MM[k]; i.visibility_range_end = vis; return i
static func container(c: Color, L: float) -> Node3D:
	var k := "cont%s%d"%[c.to_html(),int(L)]; if not MM.has(k):
		var b := ML.MB.new(); var h := 2.59; var w := 1.22; var l := L*0.5; var n := roundf(L/1.6)
		b.quad(Vector3(w,0.1,l),Vector3(w,0.1,-l),Vector3(w,h,-l),Vector3(w,h,l),c,Vector2(0,1),Vector2(n,0)); b.quad(Vector3(-w,0.1,-l),Vector3(-w,0.1,l),Vector3(-w,h,l),Vector3(-w,h,-l),c,Vector2(0,1),Vector2(n,0)); b.quad(Vector3(-w,0.1,l),Vector3(w,0.1,l),Vector3(w,h,l),Vector3(-w,h,l),c*0.95,Vector2(0,1),Vector2(1.5,0)); b.quad(Vector3(w,0.1,-l),Vector3(-w,0.1,-l),Vector3(-w,h,-l),Vector3(w,h,-l),c*0.95,Vector2(0,1),Vector2(1.5,0)); b.quad(Vector3(-w,h,l),Vector3(w,h,l),Vector3(w,h,-l),Vector3(-w,h,-l),c*0.9,Vector2(0,n),Vector2(1,0)); MM[k] = b.commit(ArrayMesh.new(),Yard.mat("ph_cont"))
	var N := Node3D.new(); var i := MeshInstance3D.new(); i.mesh = MM[k]; i.visibility_range_end = 900; N.add_child(i); N.add_child(mesh("cfr"+k,func(b: ML.MB):
		for x in [-1.2,1.2]: b.bx(Vector3(x,0.08,0),Vector3(0.12,0.16,L),c*0.6); b.bx(Vector3(x,2.55,0),Vector3(0.10,0.12,L),c*0.7); for z in [-1,1]: b.bx(Vector3(x,1.32,z*(L*0.5-0.05)),Vector3(0.14,2.6,0.14),c*0.7)
		for x in [-0.7,-0.25,0.25,0.7]: b.bx(Vector3(x,1.3,L*0.5+0.04),Vector3(0.04,2.3,0.04),Color(0.7,0.7,0.72)),500)); return N
static func unit(k: String, sd := 0, f := 1.0) -> Node3D: # one forklift load: two pallets side by side
	var N := Node3D.new(); match k:
		"container": return container([Color(0.10,0.30,0.55),Color(0.62,0.13,0.10),Color(0.12,0.42,0.28),Color(0.80,0.45,0.08)][sd%4],9.12)
		"loader": N.add_child(mesh("loader",_loader,400)); return N
		"car": var c := CarVis.new().setup(["clio4","symbol","picanto","golf7","qashqai","accent"][sd%6],G.PAINT[(sd*3+1)%8],0); c.light(); N.add_child(c); return N
	N.add_child(mesh("pal2",func(b: ML.MB): for x in [-0.59,0.59]: _pal(x,b)) if not k in ["logs"] else Node3D.new())
	match k:
		"boxes","crates","cement","sacks":
			var T := []; var q: Array = {"boxes":["cardboard_box_01",3,2,3,0.37,0.50,0.34,Vector3(0.95,1,0.95)],"crates":["plastic_crate_02",2,2,5,0.53,0.45,0.255,Vector3.ONE],"cement":["cement_bag",2,1,6,0.55,0.0,0.165,Vector3(1.12,1,1.3)],"sacks":["cement_bag",2,1,8,0.55,0.0,0.17,Vector3(1.1,1.1,1.3)]}[k]; var r := RandomNumberGenerator.new(); r.seed = 7+sd%3
			for x in [-0.59,0.59]: for a in q[1]: for b in q[2]: for y in q[3]-(1 if sd%3 == 1 and x > 0 else 0): T.append(Transform3D(Basis(Vector3.UP,r.randf_range(-0.05,0.05)).scaled(q[7]),Vector3(x+(a-(q[1]-1)*0.5)*q[4],0.14+y*q[6],(b-(q[2]-1)*0.5)*q[5])))
			N.add_child(_mm(k+str(sd%3),Yard.goods(q[0]),T))
		"furn":
			if sd%3 == 0: N.add_child(_mm("sofa",Yard.goods("sofa_02"),[Transform3D(Basis(),Vector3(0,0.14,0)),Transform3D(Basis(Vector3.UP,PI),Vector3(0,0.86,0))]))
			elif sd%3 == 1: N.add_child(mesh("fridge",func(b: ML.MB): for x in [-0.85,-0.2,0.45,1.0]: b.bx(Vector3(x*0.95,0.14+0.88,0),Vector3(0.56 if x < 0.9 else 0.3,1.75,0.62),Color(0.90,0.91,0.92)); b.bx(Vector3(x*0.95,1.35,0.315),Vector3(0.54 if x < 0.9 else 0.28,0.02,0.01),Color(0.4,0.4,0.42)); b.bx(Vector3(x*0.95-0.2 if x < 0.9 else x*0.95-0.1,1.1,0.33),Vector3(0.025,0.4,0.03),Color(0.5,0.5,0.52))))
			else:
				var T := []; for x in [-0.85,-0.4,0.4,0.85]: for y in 3: T.append(Transform3D(Basis().scaled(Vector3(1.0,1.2,1.7)),Vector3(x,0.14+y*0.41,0)))
				N.add_child(_mm("bigbox",Yard.goods("cardboard_box_01"),T))
		"bike": for x in [-0.62,0.0,0.62]: var c := CarVis.new().setup(["liberty","vespa","cb"][(sd+int(x*2+2))%3],G.PAINT[(sd+int(x*3+4))%8],0); c.light(); c.position = Vector3(x,0.14,0); N.add_child(c)
		"logs": N.add_child(mesh("logs",func(b: ML.MB): var r := RandomNumberGenerator.new(); r.seed = 3; for y in 5: for x in (6 if y%2 == 0 else 5): var R := r.randf_range(0.155,0.18); var L := 4.05; b.loft(Transform3D(Basis(Vector3.RIGHT,PI*0.5),Vector3((x-(2.5 if y%2 == 0 else 2.0))*0.355,0.18+y*0.31,-L*0.5)),[[0,0.001,0.001],[0,R,R],[L,R*0.94,R*0.94],[L,0.001,0.001]],10,Color(0.42,0.29,0.18),[Color(0.78,0.62,0.42),Color(0.42,0.29,0.18)*r.randf_range(0.8,1.15),Color(0.40,0.28,0.17),Color(0.78,0.62,0.42)])))
	if f != 1.0: N.scale = Vector3(f,1,1)
	return N
static func _loader(b: ML.MB) -> void: # wheel loader, own geometry, front towards -z
	var Y := Color(0.95,0.66,0.06); var K := Color(0.07,0.07,0.08); b.loft(Transform3D(Basis(Vector3.RIGHT,PI*0.5),Vector3(0,1.55,0.6)),[[0,0.62,0.62,0,0,0.35],[2.0,0.60,0.55,0,0,0.4],[2.5,0.45,0.42,0,0,0.5],[2.5,0.01,0.01]],20,Y); b.bx(Vector3(0,1.05,0.3),Vector3(0.9,0.5,4.2),K); b.bx(Vector3(0,1.25,-1.5),Vector3(0.8,0.8,1.6),Y)
	b.bx(Vector3(0,1.75,0.1),Vector3(1.35,0.5,1.4),Y); b.bx(Vector3(0,2.55,0.1),Vector3(1.28,1.15,1.3),Color(0.10,0.16,0.22)); for x in [-0.66,0.66]: for z in [-0.55,0.75]: b.bx(Vector3(x,2.55,z),Vector3(0.08,1.2,0.08),Y)
	b.bx(Vector3(0,3.18,0.1),Vector3(1.45,0.12,1.5),Y); for x in [-0.88,0.88]: for z in [-1.45,1.75]: b.loft(Transform3D(Basis(Vector3.BACK,PI*0.5),Vector3(x+0.26,0.72,z)),[[0,0.05,0.05],[0,0.62,0.62],[0.06,0.72,0.72],[0.46,0.72,0.72],[0.52,0.62,0.62],[0.52,0.05,0.05]],22,K); b.loft(Transform3D(Basis(Vector3.BACK,PI*0.5),Vector3(x+0.28,0.72,z)),[[0,0.32,0.32],[0.56,0.32,0.32],[0.56,0.01,0.01]],16,Y)
	for x in [-0.5,0.5]: b.box(Transform3D(Basis(Vector3.RIGHT,-0.35),Vector3(x,1.2,-2.5)),Vector3(0.16,0.32,2.0),Y)
	b.box(Transform3D(Basis(Vector3.RIGHT,0.15),Vector3(0,0.75,-3.35)),Vector3(2.35,1.0,0.12),Y*0.8); b.bx(Vector3(0,0.28,-3.7),Vector3(2.35,0.10,0.9),Y*0.8,true); for x in [-1.15,1.15]: b.bx(Vector3(x,0.7,-3.6),Vector3(0.06,0.8,0.7),Y*0.8)
