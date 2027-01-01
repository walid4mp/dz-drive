class_name Gear extends Node3D
# Equipment. The weapons (cat 4) are for targets and things: nobody is hurt or killed, people run away and the police come. Each piece does something in the world, can be equipped, coloured and seen by friends.
# cat 0 tools, 1 non-lethal, 2 protection, 3 sport. n0/max: consumable. act: has an action button. play: switched off by the "play gear" setting and inside safe zones
const CATS := [["أدوات المهمات","Outils","Mission tools"],["غير قاتلة","Non létal","Non-lethal"],["حماية","Protection","Protection"],["رياضة ومنافسة","Sport","Sport"],["أسلحة ورماية","Armes et tir","Weapons and shooting"]]
const ITEMS := {
 "kit":{"n":["علبة الإسعاف","Trousse de soins","First-aid kit"],"d":["تعيد 60 من صحتك","Rend 60 points de santé","Restores 60 health"],"cat":0,"ic":"cross","price":150,"n0":3,"max":6,"col":2},
 "torch":{"n":["المصباح","Lampe torche","Torch"],"d":["يضيء الطريق ليلاً","Éclaire la nuit","Lights your way at night"],"cat":0,"ic":"light","price":300,"col":7},
 "bino":{"n":["المنظار","Jumelles","Binoculars"],"d":["يقرّب المشهد 5 مرات","Rapproche 5 fois","Brings the view 5 times closer"],"cat":0,"ic":"cam","price":900,"act":true,"col":0},
 "mega":{"n":["مكبر الصوت","Mégaphone","Megaphone"],"d":["يبتعد المارة والسيارات من أمامك","Les gens et les voitures s'écartent","People and cars make way"],"cat":0,"ic":"horn","price":750,"act":true,"col":6},
 "paint":{"n":["مسدس الطلاء","Pistolet à peinture","Paint marker"],"d":["كرات طلاء ملونة لا تؤذي أحداً","Billes de couleur, sans danger","Colour balls that hurt nobody"],"cat":1,"ic":"aim","price":1200,"n0":60,"max":120,"act":true,"play":true,"col":14},
 "smoke":{"n":["علبة دخان ملون","Fumigène coloré","Colour smoke"],"d":["سحابة تحجب عنك رؤية الشرطة","Un nuage qui cache de la police","A cloud that hides you from the police"],"cat":1,"ic":"cloud","price":400,"n0":5,"max":10,"act":true,"play":true,"col":3},
 "shield":{"n":["الدرع الواقي","Bouclier","Shield"],"d":["يخفض الأذى إلى الثلث ويمنع السقوط","Divise les dégâts par trois","Cuts damage to a third, keeps you standing"],"cat":2,"ic":"lock","price":1800,"play":true,"col":4},
 "ball":{"n":["كرة القدم","Ballon","Football"],"d":["اركلها، راوغ بها، والعب مع أصدقائك","Tirez, dribblez, jouez à plusieurs","Kick it, dribble it, play with friends"],"cat":3,"ic":"ball","price":250,"act":true,"col":1},
 "cone":{"n":["أقماع التدريب","Plots d'entraînement","Training cones"],"d":["ارسم حلبة دريفت خاصة بك","Tracez votre circuit de drift","Lay out your own drift course"],"cat":3,"ic":"flag","price":350,"n0":8,"max":8,"act":true,"col":14},
 "flag":{"n":["علم الجزائر","Drapeau algérien","Algerian flag"],"d":["لوّح به في كل ولاية تزورها","À brandir dans chaque wilaya","Wave it in every wilaya"],"cat":3,"ic":"star","price":200,"act":true,"col":1},
 "pistol":{"n":["مسدس","Pistolet","Pistol"],"d":["تصويب دقيق على لوحات الرماية. إطلاقه قرب الناس يجلب الشرطة","Précis sur les cibles. Près des gens, la police arrive","Accurate on targets. Near people, the police come"],"cat":4,"ic":"gun","price":6000,"n0":60,"max":120,"act":true,"play":true,"fix":true,"col":0},
 "rifle":{"n":["بندقية قنص","Fusil à lunette","Scoped rifle"],"d":["منظار مقرّب ومدى 300 متر","Lunette et portée de 300 m","Scope and 300 m range"],"cat":4,"ic":"rifle","price":14000,"n0":20,"max":40,"act":true,"play":true,"fix":true,"col":0},
 "bat":{"n":["مضرب بيسبول","Batte de baseball","Baseball bat"],"d":["يقذف الكرة والأقماع بعيداً","Envoie loin le ballon et les plots","Sends the ball and cones flying"],"cat":4,"ic":"bat","price":900,"act":true,"play":true,"fix":true,"col":0},
 "katana":{"n":["كاتانا","Katana","Katana"],"d":["سيف ياباني عتيق","Sabre japonais ancien","Antique Japanese sword"],"cat":4,"ic":"blade","price":7500,"act":true,"play":true,"fix":true,"col":0},
 "axe":{"n":["فأس","Hachette","Hatchet"],"d":["فأس يد من الفولاذ","Hachette en acier","Steel hand axe"],"cat":4,"ic":"bat","price":1100,"act":true,"play":true,"fix":true,"col":0},
 "crowbar":{"n":["عتلة","Pied-de-biche","Crowbar"],"d":["عتلة حديدية ثقيلة","Pied-de-biche en fer","Heavy iron crowbar"],"cat":4,"ic":"bat","price":800,"act":true,"play":true,"fix":true,"col":0},
 "machete":{"n":["ساطور","Machette","Machete"],"d":["نصل عريض بمقبض خشبي","Lame large, manche en bois","Wide blade, wooden handle"],"cat":4,"ic":"blade","price":1500,"act":true,"play":true,"fix":true,"col":0},
 "target":{"n":["لوحة رماية","Cible de tir","Shooting target"],"d":["انصبها أمامك وابتعد، وكل إصابة تُحسب من 1 إلى 10","Posez-la, reculez : chaque tir vaut de 1 à 10","Put it up, step back: each hit scores 1 to 10"],"cat":4,"ic":"aim","price":300,"n0":3,"max":3,"act":true,"fix":true,"col":0}}
const GUNS := ["pistol","rifle"]; const MELEE := ["bat","katana","axe","crowbar","machete"]
static func _model(id: String) -> MeshInstance3D: # Poly Haven models (CC0), see credits
	var n: Node = load("res://wpn/w_%s.glb"%id).instantiate(); var q: MeshInstance3D = n.find_children("*","MeshInstance3D",true,false)[0]; var m := MeshInstance3D.new(); m.mesh = q.mesh; n.free(); return m
static func ids() -> Array: return ITEMS.keys()
static func col(id: String) -> Color: return Wear.COL[clampi(int(G.s.icol.get(id,ITEMS[id].col)),0,15)]
static func full(id: String) -> bool: return not ITEMS[id].has("n0") or int(G.s.items.get(id,0)) >= int(ITEMS[id].max)
static func refill(id: String) -> bool:
	if full(id) or not G.pay(int(ITEMS[id].price)): return false
	G.s.items[id] = int(ITEMS[id].max); G.save(); return true
static func equip(id: String, on: bool) -> bool:
	var e: Array = G.s.eq
	if not on: e.erase(id); return true
	if e.has(id): return true
	if e.size() >= 4: return false
	e.append(id); return true
static func _target() -> MeshInstance3D: # board of 1 m on two legs, rings drawn in the texture; the centre is 1.25 m up
	var b := ML.MB.new(); var wd := Color(0.42,0.28,0.16); for s in [-1,1]: b.bx(Vector3(s*0.36,0.62,0.05),Vector3(0.05,1.24,0.05),wd); b.bx(Vector3(s*0.36,0.03,0.05),Vector3(0.06,0.06,0.62),wd)
	b.bx(Vector3(0,1.25,0.02),Vector3(1.04,1.04,0.03),wd*1.2); var m := MeshInstance3D.new(); m.mesh = b.commit(ArrayMesh.new(),ML.std("gear80",Color.WHITE,0.8)); var q := QuadMesh.new(); q.size = Vector2.ONE; var f := MeshInstance3D.new(); f.mesh = q; f.position = Vector3(0,1.25,-0.001); f.rotation.y = PI
	var t := StandardMaterial3D.new(); t.albedo_texture = load("res://wpn/target.png"); t.roughness = 0.9; f.material_override = t; m.add_child(f); return m
static func mesh(id: String, c: Color) -> MeshInstance3D: # held in front of the hand: -Z forward, Y up, origin in the palm
	if id in GUNS or id in MELEE: return _model(id)
	if id == "target": return _target()
	var b := ML.MB.new(); var k := Color(0.035,0.035,0.04); var w := Color(0.92,0.92,0.92); var X := Basis(Vector3.RIGHT,-PI*0.5); var r := 0.55; var mt := 0.0
	match id:
		"kit": b.bx(Vector3(0,-0.13,0),Vector3(0.10,0.20,0.28),c); b.bx(Vector3(0,-0.01,0),Vector3(0.03,0.02,0.12),k); for s in [-1,1]: b.bx(Vector3(s*0.052,-0.13,0),Vector3(0.004,0.11,0.035),w); b.bx(Vector3(s*0.052,-0.13,0),Vector3(0.004,0.035,0.11),w)
		"torch": b.loft(Transform3D(X,Vector3(0,0,0.09)),[[0,0.001,0.001],[0,0.019,0.019],[0.17,0.019,0.019],[0.20,0.032,0.032],[0.235,0.034,0.034],[0.235,0.028,0.028]],16,c); b.loft(Transform3D(X,Vector3(0,0,-0.142)),[[0,0.028,0.028],[0.001,0.001,0.001]],16,Color(1,0.96,0.80)); r = 0.35
		"bino":
			for s in [-1,1]: b.loft(Transform3D(X,Vector3(s*0.036,0.03,0.07)),[[0,0.001,0.001],[0,0.020,0.020],[0.05,0.022,0.022],[0.09,0.033,0.033],[0.16,0.036,0.036],[0.16,0.029,0.029]],16,c); b.loft(Transform3D(X,Vector3(s*0.036,0.03,-0.085)),[[0,0.029,0.029],[0.001,0.001,0.001]],16,Color(0.10,0.22,0.42))
			b.bx(Vector3(0,0.03,0.0),Vector3(0.05,0.03,0.07),k); r = 0.4
		"mega": b.loft(Transform3D(X,Vector3(0,0.07,0.12)),[[0,0.001,0.001],[0,0.045,0.045],[0.09,0.045,0.045],[0.13,0.050,0.050],[0.30,0.115,0.115],[0.31,0.125,0.125],[0.305,0.11,0.11],[0.16,0.04,0.04]],20,c,[k,k,k,c,c,w,w*0.5,k]); b.bx(Vector3(0,0.0,0.05),Vector3(0.026,0.11,0.035),k)
		"paint": b.bx(Vector3(0,0.045,-0.05),Vector3(0.032,0.045,0.24),c); b.loft(Transform3D(X,Vector3(0,0.052,-0.16)),[[0,0.012,0.012],[0.16,0.012,0.012],[0.16,0.007,0.007]],12,k); b.bx(Vector3(0,-0.025,0.03),Vector3(0.028,0.11,0.042),k); b.loft(Transform3D(Basis(),Vector3(0,0.066,-0.03)),[[0,0.014,0.014],[0.03,0.018,0.018],[0.05,0.045,0.060],[0.10,0.050,0.066],[0.125,0.03,0.04],[0.128,0.001,0.001]],16,Color(0.75,0.85,0.95)); b.loft(Transform3D(Basis(Vector3.RIGHT,PI*0.5-0.35),Vector3(0,-0.075,0.04)),[[0,0.02,0.02],[0.16,0.024,0.024],[0.18,0.001,0.001]],14,Color(1,0.45,0.05)); r = 0.35
		"smoke": b.loft(Transform3D(Basis(),Vector3(0,-0.07,0)),[[0,0.001,0.001],[0,0.032,0.032],[0.13,0.032,0.032],[0.14,0.026,0.026],[0.155,0.026,0.026],[0.155,0.001,0.001]],18,c,[k,w*0.8,w*0.8,k,k,k]); b.loft(Transform3D(Basis(),Vector3(0,-0.04,0)),[[0,0.0335,0.0335],[0.06,0.0335,0.0335]],18,c)
		"shield":
			var R := []; for y in 9:
				var row := PackedVector3Array(); for x in 9: var u := (x-4)/4.0; var v := (y-4)/4.0; row.append(Vector3(u*0.29,v*0.46-0.05,-0.20+0.10*u*u))
				R.append(row)
			b.grid(R,-1.0,c); var R2 := []; for q in R: var row := PackedVector3Array(); for z in q: row.append(z+Vector3(0,0,0.012)); 
			b.bx(Vector3(0,-0.05,-0.185),Vector3(0.05,0.80,0.012),c.lightened(0.25)); b.bx(Vector3(0,0.0,-0.10),Vector3(0.03,0.03,0.16),k); b.bx(Vector3(0,0.22,-0.196),Vector3(0.34,0.10,0.014),Color(0.70,0.88,1.0)); r = 0.3
		"ball": return _ball(c)
		"cone": _cone(b,c,Vector3(0,-0.30,-0.05))
		"flag":
			b.loft(Transform3D(Basis(),Vector3(0,-0.35,0)),[[0,0.012,0.012],[1.55,0.012,0.012],[1.56,0.022,0.022],[1.60,0.001,0.001]],10,Color(0.55,0.38,0.18)); var i0 := MeshInstance3D.new(); i0.mesh = b.commit(ArrayMesh.new(),ML.std("gear",Color.WHITE,0.7)); var f := MeshInstance3D.new(); var q := PlaneMesh.new(); q.size = Vector2(0.96,0.64); q.subdivide_width = 14; q.orientation = PlaneMesh.FACE_Z; f.mesh = q; f.position = Vector3(0.49,0.86,0); var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/flag.gdshader"); sm.set_shader_parameter("tex",load("res://tex/flag_dz.png")); f.material_override = sm; i0.add_child(f); i0.rotation.y = PI*0.5; return i0
	var m := MeshInstance3D.new(); m.mesh = b.commit(ArrayMesh.new(),ML.std("gear%d"%int(r*100),Color.WHITE,r)); if id == "shield": var s2: StandardMaterial3D = ML.std("gearsh",Color.WHITE,0.3); s2.cull_mode = BaseMaterial3D.CULL_DISABLED; m.material_override = s2
	if id == "shield": var g := Shops.logo(0.36); g.position = Vector3(0,-0.12,-0.212); m.add_child(g)
	return m
static func _cone(b: ML.MB, c: Color, o: Vector3) -> void: b.bx(o+Vector3(0,0.015,0),Vector3(0.30,0.03,0.30),Color(0.04,0.04,0.04)); b.loft(Transform3D(Basis(),o),[[0.03,0.12,0.12],[0.20,0.082,0.082],[0.20,0.082,0.082],[0.32,0.054,0.054],[0.32,0.054,0.054],[0.46,0.022,0.022],[0.47,0.001,0.001]],20,c,[c,c,Color(0.95,0.95,0.95),Color(0.95,0.95,0.95),c,c,c])
static func _ball(c: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = 0.11; s.height = 0.22; s.radial_segments = 28; s.rings = 14; m.mesh = s; var t := ShaderMaterial.new(); t.shader = load("res://shaders/ball.gdshader"); t.set_shader_parameter("col",c); m.material_override = t; return m
# ------------------------------------------------------------ in the world
var P: Play; var clouds := []; var cones := []; var ball: MeshInstance3D; var bp := Vector3.ZERO; var bv := Vector3.ZERO; var bon := false; var cd := 0.0; var zoom := false; var held := ""; var hc := -1; var down := 0; var bl := 0.0
func setup(p: Play) -> void: P = p
func off(id: String) -> bool: return bool(ITEMS[id].get("play",false)) and not G.s.gear
func use(id: String) -> void: # tap on a quick slot
	if off(id): P.toast(G.t("gearoff")); return
	if id == "kit":
		if int(G.s.items.kit) > 0 and P.life < 100: G.s.items.kit = int(G.s.items.kit)-1; P.heal(60); P.toast(G.t("kit")+"  %d"%G.s.items.kit)
		else: P.toast(G.t("nokit"))
		return
	P.item = "" if P.item == id else id; zoom = false; G.snd("click"); show_held()
func show_held() -> void:
	var c := int(G.s.icol.get(P.item,-1)) if P.item != "" else -1
	if P.item == held and c == hc and (held == "" or P.me.held != null): return
	held = P.item; hc = c; P.me.hold(held,col(held) if held != "" else Color.WHITE)
func act() -> void: # the action button
	if P.driving or P.seat >= 0 or P.out > 0 or P.fall > 0 or P.item == "" or cd > 0: return
	var id := P.item; if off(id): P.toast(G.t("gearoff")); return
	if ITEMS[id].get("play",false) and P.safe(): P.toast(G.t("safezone")); return
	var f := -P.cam.global_basis.z; var fl := Vector3(f.x,0,f.z).normalized()
	match id:
		"paint": P.shoot()
		"smoke":
			if int(G.s.items.smoke) <= 0: P.toast(G.t("empty")); return
			G.s.items.smoke = int(G.s.items.smoke)-1; cd = 1.0; var p := P.hp+fl*4.0; p.y = P.W.ground(p.x,p.z,P.hp.y+2); smoke(p,int(G.s.icol.get("smoke",3))); share("smoke",[p.x,p.y,p.z,float(int(G.s.icol.get("smoke",3)))])
		"mega": cd = 3.0; G.snd("horn",0.8,0.8); P.tr.horn(P.hp,fl); var n := 0
		"bino": zoom = not zoom; G.snd("click")
		"ball": cd = 0.35; kick(fl)
		"cone":
			cd = 0.3; for q in cones: if q.n.position.distance_to(P.hp) < 1.6: _pick(q); return
			if int(G.s.items.cone) <= 0: P.toast(G.t("empty")); return
			G.s.items.cone = int(G.s.items.cone)-1; var p := P.hp+P.fwd(P.hyaw)*0.9; put_cone(Vector3(p.x,P.W.ground(p.x,p.z,P.hp.y+1),p.z)); G.snd("click",0.8,0.7)
		"flag": cd = 0.5; P.do_emote(2)
		"pistol","rifle": _gun(id)
		"bat","katana","axe","crowbar","machete": cd = 1.0; P.hyaw = atan2(-fl.x,-fl.z); P.emote = 20+Human.MOVES.find("swing"); P.emo_t = Human.mlen("swing"); P.hspd = 0; swing = 0.42; P.snd3("swish",P.hp,0.9 if id == "bat" else 1.1)
		"target":
			cd = 0.4; for q in targets: if q.n.position.distance_to(P.hp) < 1.8: q.n.queue_free(); targets.erase(q); G.s.items.target = mini(3,int(G.s.items.target)+1); G.snd("click",0.8,1.2); return
			if int(G.s.items.target) <= 0: P.toast(G.t("empty")); return
			G.s.items.target = int(G.s.items.target)-1; var p := P.hp+fl*1.4; p.y = P.W.ground(p.x,p.z,P.hp.y+1); var n := _target(); add_child(n); n.position = p; n.rotation.y = atan2(fl.x,fl.z); n.visibility_range_end = 400; targets.append({"n":n,"k":0.0,"s":0,"c":0}); G.snd("click",0.8,0.7)
	if id == "mega": for q in P.crowd.peds: if q.st in ["walk","stand"] and q.p.distance_to(P.hp) < 28 and (q.p-P.hp).normalized().dot(fl) > 0.2: q.st = "flee"; q.t = 3.0; var sd := signf(fl.cross(q.p-P.hp).y); q.f = Vector3(fl.z,0,-fl.x)*(sd if sd != 0 else 1.0)
# ---- shooting: a straight line from the middle of the screen to the first thing in the way
var targets := []; var swing := 0.0; var total := 0; var flash: OmniLight3D; var fl_t := 0.0; var tracer: MeshInstance3D; var star: MeshInstance3D
func _gun(id: String) -> void:
	if int(G.s.items[id]) <= 0: P.snd3("dry",P.hp); P.toast(G.t("noammo")); cd = 0.4; return
	G.s.items[id] = int(G.s.items[id])-1; var far := 120.0 if id == "pistol" else 300.0; var f := -P.cam.global_basis.z; var o := P.cam.global_position+f*maxf(0.0,(P.hp+Vector3(0,1.5,0)-P.cam.global_position).dot(f)+0.3); P.hyaw = atan2(-f.x,-f.z)
	cd = 0.26 if id == "pistol" else 1.25; P.me.aim = 3.0; P.look.y = clampf(P.look.y-(0.010 if id == "pistol" else 0.022),-1.2,1.2); var end := o+f*far; var what := ""; var hit := {}
	for q in targets: # the board is a plane: where does the line cross it
		var x: Transform3D = (q.n as Node3D).global_transform.affine_inverse(); var a := x*o; var d := x.basis*f; if absf(d.z) < 0.001: continue
		var t := -a.z/d.z; if t <= 0 or t > o.distance_to(end): continue
		var c := a+d*t-Vector3(0,1.25,0); if maxf(absf(c.x),absf(c.y)) < 0.52: end = o+f*t; what = "target"; hit = {"q":q,"r":Vector2(c.x,c.y).length()}
	var l := o.distance_to(end); for t in P.traffic: if t.on: var d: Vector3 = t.p+Vector3(0,0.8,0)-o; var al := d.dot(f); if al > 0 and al < l and (d-f*al).length() < 1.0: l = al-0.6; end = o+f*l; what = "car"; hit = {"t":t}
	var s := 0.5 if id == "pistol" else 1.0; var p := o; for k in int(l/s): p += f*s; if P.W.resolve(p.x,p.z,0.05,p.y).length() > 0.0001 or p.y < P.W.ground(p.x,p.z,p.y+0.5): end = p; what = "wall"; break
	blast(muzzle(),end,id,what); share("shot",[end.x,end.y,end.z,1.0 if id == "rifle" else 0.0])
	if what == "target": var n := clampi(10-int(hit.r/0.05),0,10); hit.q.k = 1.0; hit.q.s += n; hit.q.c += 1; P.toast("%d  •  %d / %d"%[n,hit.q.s,hit.q.c*10]); _mark(hit.q.n,end); return
	if what == "car": hit.t.halt = 3.0; P.crime(0.6)
	scare(P.hp,45.0,1.0)
func muzzle() -> Vector3: return P.cam.global_position-P.cam.global_basis.z*2.0-P.cam.global_basis.y*0.25 if zoom else P.me.held.get_child(0).global_transform*Vector3(0,0.06,-0.2 if held == "pistol" else -0.9) if P.me.held and is_instance_valid(P.me.held) else P.hp+Vector3(0,1.4,0)
func scare(at: Vector3, r: float, a: float) -> void: # everybody near runs; the police hear about it only when somebody was there
	var n := 0; for q in P.crowd.peds: if q.st in ["walk","stand","talk"] and q.p.distance_to(at) < r: q.st = "flee"; q.t = 7.0; var d: Vector3 = q.p-at; d.y = 0; q.f = d.normalized() if d.length() > 0.1 else Vector3.FORWARD; n += 1
	if n > 0: P.crime(a)
func blast(a: Vector3, b: Vector3, id: String, what := "wall") -> void: # flash, sound, trace, dust: the same for friends
	if flash == null:
		flash = OmniLight3D.new(); flash.light_color = Color(1,0.75,0.4); flash.omni_range = 7; add_child(flash); tracer = MeshInstance3D.new(); var m := BoxMesh.new(); m.size = Vector3(0.012,0.012,1); tracer.mesh = m; var t := StandardMaterial3D.new(); t.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; t.albedo_color = Color(1,0.9,0.6,0.55); t.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; t.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; tracer.material_override = t; add_child(tracer)
		star = MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(0.34,0.34); star.mesh = q; var u: StandardMaterial3D = t.duplicate(); u.albedo_color = Color.WHITE; u.albedo_texture = load("res://wpn/flash.png"); u.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; star.material_override = u; add_child(star)
	fl_t = 0.06; flash.global_position = a; flash.light_energy = 3.5; flash.visible = true; star.visible = true; star.global_position = a; star.scale = Vector3.ONE*(1.0 if id == "pistol" else 1.5); var d := b-a; tracer.visible = d.length() > 2; if tracer.visible: tracer.global_transform = Transform3D(Basis.looking_at(d.normalized(),Vector3.UP if absf(d.normalized().y) < 0.99 else Vector3.RIGHT).scaled_local(Vector3(1,1,d.length())),(a+b)*0.5)
	P.snd3("gun_r" if id == "rifle" else "gun_p",a,randf_range(0.96,1.04)); if what != "": for k in 2: P.fx.puff(b,0.5)
func on_shot(h: Human, v: Array) -> void: h.aim = 3.0; var id := "rifle" if v[3] > 0.5 else "pistol"; blast(h.global_position+Vector3(0,1.42,0)-h.global_basis.z*0.7,Vector3(v[0],v[1],v[2]),id)
func _mark(n: Node3D, at: Vector3) -> void: # the hole stays in the board
	var i := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(0.035,0.035); i.mesh = q; i.rotation.y = PI; var m := StandardMaterial3D.new(); m.albedo_color = Color(0.03,0.03,0.03); i.material_override = m; n.add_child(i); i.position = n.to_local(at)*Vector3(1,1,0)+Vector3(0,0,-0.006)
func _strike() -> void: # the blow lands: things fly, people run
	var f := P.fwd(P.hyaw); var at := P.hp+f*1.0; var any := false
	for q in cones: if q.n.position.distance_to(at) < 1.5: q.v = f*9.0+Vector3(0,4.0,0); q.w = Vector3(8,3,6); q.up = false; any = true
	if bon and bp.distance_to(at) < 1.7: bv = f*22.0+Vector3(0,8.0,0); any = true; share("ball",[bp.x,bp.y,bp.z,bv.x,bv.y,bv.z])
	for q in targets: if (q.n as Node3D).position.distance_to(at) < 1.5: q.k = 1.0; any = true
	for t in P.traffic: if t.on and t.p.distance_to(at) < 2.4: any = true; t.halt = 4.0; P.crime(0.4)
	if P.W.resolve(at.x,at.z,0.1,P.hp.y+1).length() > 0.001: any = true
	if any: P.snd3("thud",at,1.3)
	scare(at,4.0,0.5)
func share(k: String, a: Array) -> void: for id in Net.peers: Net.send(id,k,a)
func smoke(p: Vector3, c: int) -> void:
	if clouds.size() > 5: clouds[0].n.queue_free(); clouds.pop_front()
	var i := P.fx.cloud(24); add_child(i); i.global_position = p; var o := []; var r := RandomNumberGenerator.new(); r.seed = hash(p); for k in 24: o.append([Vector3(r.randf_range(-3.2,3.2),r.randf_range(0.6,2.8),r.randf_range(-3.2,3.2)),r.randf_range(0,0.9),r.randf_range(2.6,4.2)])
	clouds.append({"n":i,"t":0.0,"p":p,"o":o,"c":Wear.COL[clampi(c,0,15)].lerp(Color.WHITE,0.25)}); P.snd3("smoke",p)
func hides(a: Vector3, b: Vector3) -> bool: # a cloud between two points
	for c in clouds: if c.t > 0.8 and c.t < 13.0: var q: Vector3 = c.p+Vector3.UP; if Geometry3D.get_closest_point_to_segment(q,a,b).distance_to(q) < 3.6: return true
	return false
func put_cone(p: Vector3) -> void: var b := ML.MB.new(); _cone(b,col("cone"),Vector3.ZERO); var m := MeshInstance3D.new(); m.mesh = b.commit(ArrayMesh.new(),ML.std("gear55",Color.WHITE,0.55)); m.position = p; m.visibility_range_end = 150; add_child(m); cones.append({"n":m,"v":Vector3.ZERO,"w":Vector3.ZERO,"up":true})
func _pick(q: Dictionary) -> void: q.n.queue_free(); cones.erase(q); G.s.items.cone = mini(8,int(G.s.items.cone)+1); G.snd("click",0.8,1.2)
func kick(f: Vector3) -> void:
	if not bon or bp.distance_to(P.hp) > 30: # first tap puts the ball down
		if ball == null: ball = _ball(col("ball")); add_child(ball)
		bon = true; bp = P.hp+P.fwd(P.hyaw)*0.8+Vector3(0,0.3,0); bv = Vector3.ZERO; ball.visible = true
	elif bp.distance_to(P.hp) < 1.9: bv = f*15.5+Vector3(0,5.2,0); G.snd("kick",0.9); share("ball",[bp.x,bp.y,bp.z,bv.x,bv.y,bv.z])
func on_ball(a: Array) -> void: if ball == null: ball = _ball(Color(0.93,0.93,0.92)); add_child(ball); bon = true; bp = Vector3(a[0],a[1],a[2]); bv = Vector3(a[3],a[4],a[5]).limit_length(30)
func tick(dt: float) -> void:
	cd = maxf(0,cd-dt); if P.driving or P.seat >= 0: zoom = false
	if P.item != "" and off(P.item): P.item = ""
	show_held()
	if fl_t > 0: fl_t -= dt; if fl_t <= 0: flash.visible = false; star.visible = false; tracer.visible = false
	if swing > 0: swing -= dt; if swing <= 0: _strike()
	for q in targets: if q.k > 0: q.k = maxf(0.0,q.k-dt*1.6); (q.n as Node3D).rotation.x = sin(q.k*22.0)*0.10*q.k
	for k in range(clouds.size()-1,-1,-1):
		var c: Dictionary = clouds[k]; c.t += dt; if c.t > 15.0: c.n.queue_free(); clouds.remove_at(k); continue
		var m: MultiMesh = c.n.multimesh; for q in 24: var o: Array = c.o[q]; var g := clampf((c.t-o[1])/1.6,0,1); var z: float = o[2]*(0.25+0.75*g)*(1.0+c.t*0.02); m.set_instance_transform(q,Transform3D(Basis().scaled(Vector3.ONE*maxf(0.001,z)),o[0]*(0.2+0.8*g)+Vector3(0,c.t*0.06,0))); var C: Color = c.c; C.a = 0.62*g*clampf((15.0-c.t)/3.0,0,1); m.set_instance_color(q,C)
	if bon: _roll(dt)
	for q in cones:
		var n: Node3D = q.n; if P.driving and P.vel.length() > 1.5: var l: Vector3 = P.car.global_transform.affine_inverse()*n.position; if absf(l.x) < P.car.spec.W*0.5+0.12 and absf(l.z) < P.car.spec.L*0.5+0.12 and q.v.length() < P.vel.length(): q.v = P.vel*0.9+Vector3(randf_range(-1.5,1.5),randf_range(2.0,3.6),randf_range(-1.5,1.5)); q.w = Vector3(randf_range(-9,9),randf_range(-4,4),randf_range(-9,9)); if q.up: q.up = false; down += 1; G.snd("thud",0.5,1.6)
		if q.v.length() > 0.05:
			q.v.y -= 9.8*dt; n.position += q.v*dt; n.rotate_x(q.w.x*dt); n.rotate_z(q.w.z*dt); var h := P.W.ground(n.position.x,n.position.z,n.position.y+1)+0.10; if n.position.y < h: n.position.y = h; q.v = Vector3(q.v.x*0.7,-q.v.y*0.3 if q.v.y < -1.5 else 0.0,q.v.z*0.7); q.w *= 0.6; if q.v.length() < 0.6: q.v = Vector3.ZERO; n.rotation = Vector3(PI*0.5-0.16,n.rotation.y,0)
func _roll(dt: float) -> void:
	bl += dt; bv.y -= 9.8*dt; var o := bp; bp += bv*dt; var h := P.W.ground(bp.x,bp.z,bp.y+0.5)+0.11
	if bp.y <= h: bp.y = h; bv.y = -bv.y*0.62 if bv.y < -1.2 else 0.0; var s := 1.0-minf(1.0,1.1*dt); bv.x *= s; bv.z *= s; if bv.y == 0.0: var gx := P.W.ground(bp.x+0.5,bp.z,bp.y+1)-P.W.ground(bp.x-0.5,bp.z,bp.y+1); var gz := P.W.ground(bp.x,bp.z+0.5,bp.y+1)-P.W.ground(bp.x,bp.z-0.5,bp.y+1); bv.x -= clampf(gx,-0.5,0.5)*7*dt; bv.z -= clampf(gz,-0.5,0.5)*7*dt
	var r := P.W.resolve(bp.x,bp.z,0.12,bp.y); if r.length() > 0.001: bp.x += r.x; bp.z += r.y; var n := Vector3(r.x,0,r.y).normalized(); if bv.dot(n) < 0: bv -= n*bv.dot(n)*1.6
	if not P.driving and P.seat < 0: _touch(P.hp,P.fwd(P.hyaw)*P.hspd,0.45,true)
	elif P.driving: _touch(P.pos,P.vel,1.5,true)
	for q in P.crowd.peds: if q.st in ["walk","stand","flee"]: _touch(q.p,q.f*(1.4 if q.st == "walk" else 0.0),0.4,false)
	for k in P.remotes: var R: Dictionary = P.remotes[k]; if R.hum.visible: _touch(R.hum.position,Vector3.ZERO,0.4,false)
	var mv := bp-o; mv.y = 0; ball.position = bp; if mv.length() > 0.0005: ball.rotate(Vector3(mv.z,0,-mv.x).normalized(),mv.length()/0.11)
	if bp.distance_to(P.me_pos()) > 160 or bp.y < -20: bon = false; ball.visible = false
func _touch(p: Vector3, v: Vector3, r: float, mine: bool) -> void: # dribble: the ball leaves a little faster than the foot
	var d := bp-p; if absf(d.y) > 1.6: return
	d.y = 0; var l := d.length(); if l > r+0.11 or l < 0.001: return
	d /= l; bp.x += d.x*(r+0.11-l); bp.z += d.z*(r+0.11-l); var into := bv.dot(d)-v.dot(d); if into < 0: bv -= d*into*1.45
	if mine and v.length() > 1.0 and bl > 0.5: bl = 0.0; share("ball",[bp.x,bp.y,bp.z,bv.x,bv.y,bv.z])
