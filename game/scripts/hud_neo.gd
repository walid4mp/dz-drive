class_name HudNeo extends RefCounted
# The glass look of the driving screen: places the same buttons as Hud in another way and paints them. The old look stays in the settings (G.s.skin)
var H: Hud; var P: Play; var X := {}; var cx := 640.0; var face: Control; var fk := ""; var gk := 1.0 # X: half sizes of the rectangular buttons; cx: middle of the console
const INK := Color(0.055,0.068,0.105,0.80); const RIM := Color(0.62,0.72,0.88,0.55); const NB := Color(0.22,0.62,1.0); const NP := Color(0.66,0.28,1.0); const NR := Color(1.0,0.16,0.18); const NG := Color(0.25,0.95,0.30)
static var SB := {}
func _init(h: Hud) -> void: H = h; P = h.play
static func glass(k: String, r: int, rim: Color, bw: int, bg := INK, glow := 0) -> StyleBoxFlat: # made once, then reused
	if not SB.has(k): var s := UI.box(bg,r,0.0,rim,bw); s.shadow_size = glow; s.shadow_color = Color(rim,0.42) if glow > 0 else Color(0,0,0,0); s.corner_detail = 6; SB[k] = s
	return SB[k]
func _b(k: String, x: float, y: float, w: float, h: float, ic := "") -> void: H.B[k] = [Vector2(x,y),h,ic if ic != "" or not H.B.has(k) else H.B[k][2]]; X[k] = Vector2(w,h)
func _m(k: String, x: float, y: float) -> void: if H.B.has(k): H.B[k][0] = Vector2(x,y)
func mode() -> int: # what the console shows: 0 no gears, 1 an H gate, 2 up and down
	var n := int(EngineSnd.T[P.eng.ty][2]) if EngineSnd.T.has(P.eng.ty) else 0; return 0 if P.eng.ty in ["sc","ev"] or n < 2 else 1 if n <= 7 and not P.car.bike and not P.car.heavy else 2
func gpos(g: int) -> Vector2: # 0 is reverse; odd gears above, even ones below
	var n := int(EngineSnd.T[P.eng.ty][2]); var c := int(ceil(n/2.0))+1; var s := minf(44.0,158.0/c); return Vector2(cx+((0 if g == 0 else (g+1)/2)-(c-1)*0.5)*s,H.size.y-82+(-24 if g%2 == 1 or g == 0 else 27))
func place() -> void:
	var s := H.size; var B := H.B; X = {}; cx = s.x*0.5+clampf((s.x-1280.0)*0.6,0.0,200.0); var cm := int(G.s.cm); var R := s.x-14.0
	B.map = [Vector2(110,106),92.0,""]; _b("pause",R-30,40,30,28,"pause"); _b("setup",R-98,40,30,28,"gear"); _b("mis",R-140,113,140,40,"trophy"); _b("phone",R-208,286,64,42,"call"); _b("chat",R-64,286,64,42,"chat"); _b("cam",62,246,46,33,"cam"); _b("pin",62,320,46,33,"pin")
	for k in 4: if B.has("q%d"%k): B["q%d"%k][0] = Vector2(R-440,262+k*50)
	_m("ptt",250,246); _m("gate",250,330)
	if P.out > 0 or P.seat >= 0 or not P.driving: return
	var big := P.car.heavy; var bike := P.car.bike
	if cm in [0,3]: _b("left",92,s.y-84,78,60); _b("right",262,s.y-84,78,60)
	_b("brake",cx-172,s.y-82,62,50,"disc"); _b("gas",cx+172,s.y-82,62,50,"chev")
	_b("park" if big else "hand",62,394,46,33)
	_b("inl",R-98,386,30,28,"left"); _b("inr",R-30,386,30,28,"right"); _b("haz",R-64,450,64,28,"haz")
	var k := "whe" if bike else "drift" if not big else "bdoor" if B.has("bdoor") else "hook" if B.has("hook") else ""
	if k != "": _b(k,R-74,s.y-82,74,60)
	if big and B.has("bdoor") and B.has("hook"): _m("hook",R-190,s.y-82)
	if B.has("nos") and cm == 1: _b("nos",R-204,s.y-60,42,36,"nos")
	elif B.has("nos"): _b("nos",62,472,46,37,"nos")
	_m("horn",150,246); _m("lite",150,306); _m("eng",150,366); _m("jump",150 if cm != 1 else 208,424 if cm != 1 else 306); for q in ["horn","lite","eng","jump"]: if B.has(q): B[q][1] = 25.0
	if B.has("door"): _b("door",R-64,512,64,27,"door")
	for q in ["shop","fuel","assist","site"]: if B.has(q): B[q][0].y = s.y-214
	_m("inv",s.x*0.5,s.y-310); B.erase("gup"); B.erase("gdn")
	match mode():
		1:
			for g in int(EngineSnd.T[P.eng.ty][2])+1: var q := gpos(g); _b("g%d"%g,q.x,q.y,20,24)
			_b("box",cx,s.y-156,98,20)
		2: if P.man: _b("gdn",cx-62,s.y-82,28,38,"down"); _b("gup",cx+62,s.y-82,28,38,"up")
func hit(k: String, p: Vector2) -> float: # under 1 = inside, like the round buttons
	var d: Vector2 = (p-H.B[k][0]).abs(); var h: Vector2 = (X[k] as Vector2)*float(_sc(k))+Vector2(5,5); return maxf(d.x/h.x,d.y/h.y)
func _sc(k: String) -> float: return float(G.s.hud2[k][2]) if G.s.hud2.has(k) else 1.0
func tap(k: String) -> bool:
	if k == "setup": H.setup.emit(); return true
	if k == "pin": H.mapreq.emit(); return true
	if k == "chat" and not Net.active: H.phone.emit(); return true
	if k.length() == 2 and k[0] == "g" and k != "g0":
		var n := k[1].to_int(); if not P.man: G.s.man = true; P.man = true; P.eng.man = true; H.toasts.append([G.t("mangear"),Time.get_ticks_msec()])
		if n != P.eng.gear and not P.eng.set_gear(n-P.eng.gear,P.vel.length()): G.snd("buzz",0.35)
		return true
	if k == "box": # the lever itself: automatic <-> manual
		P.man = not P.man; G.s.man = P.man; P.eng.man = P.man; G.snd("click"); H.toasts.append([G.t("mangear") if P.man else Play.tr3x("ناقل أوتوماتيكي","Boîte automatique","Automatic gearbox"),Time.get_ticks_msec()]); return true
	return false
const CAP := {"brake":["فرامل","Frein","Brake"],"gas":["بنزين","Gaz","Gas"],"drift":["درفت","Drift","Drift"],"hand":["فرامل اليد","Frein à main","Handbrake"],"park":["التوقف","Parking","Parking"],"phone":["هاتف","Téléphone","Phone"],"chat":["محادثة","Chat","Chat"],"haz":["الخطر","Détresse","Hazard"],"whe":["رفع العجلة","Wheeling","Wheelie"],"door":["نزول","Sortir","Get out"]}
func draw(k: String, b: Array, on: bool) -> bool: # true: painted here
	if not X.has(k): return false
	var o := H.over; var f := _sc(k); var h: Vector2 = X[k]*f; var c: Vector2 = b[0]; var r := Rect2(c-h,h*2); var t := k in H.touch.values()
	if k.length() == 2 and k[0] == "g" and k != "": return _gate(k[1].to_int(),c,t)
	if k == "box": return true
	if k == "mis": _card(r,t); return true
	var st: StyleBoxFlat
	match k:
		"brake": st = glass("br%d"%int(t),22,NR,4,Color(0.30,0.03,0.05,0.88) if t else Color(0.11,0.05,0.07,0.84),11 if t else 7)
		"gas": st = glass("ga%d"%int(t),22,NG,4,Color(0.05,0.28,0.08,0.88) if t else Color(0.04,0.10,0.07,0.84),11 if t else 7)
		"drift","whe": st = glass("dr%d"%int(t),28,NP,4,Color(0.38,0.10,0.66,0.92) if t else Color(0.20,0.06,0.38,0.86),11 if t else 8)
		"bdoor","hook": st = glass("bd%d"%int(on),28,NG,4,Color(0.05,0.24,0.10,0.88),7)
		"phone": st = glass("ph",18,NG,3,Color(0.03,0.24,0.08,0.84),7)
		"chat": st = glass("ch",18,NB,3,Color(0.03,0.13,0.30,0.84),7)
		"nos": st = glass("no%d"%int(P.nos_on),20,NB,3,Color(0.05,0.26,0.55,0.92) if P.nos_on else INK,12 if P.nos_on else 4)
		"left","right": st = glass("lr%d"%int(t),38,Color(0.85,0.92,1.0,0.9) if t else RIM,3,Color(0.17,0.25,0.42,0.9) if t else INK)
		"door": st = glass("do",14,NG,2,Color(0.04,0.30,0.12,0.84))
		_: st = glass("st%d"%int(on),16,Color(1.0,0.76,0.15,0.95) if on else RIM,2,Color(0.30,0.20,0.03,0.88) if on else INK)
	o.draw_style_box(st,r); o.draw_style_box(glass("shine",14,Color(0,0,0,0),0,Color(1,1,1,0.055)),Rect2(r.position+Vector2(6,5),Vector2(h.x*2-12,h.y*0.72)))
	var cap: String = G.tr3(CAP[k]) if CAP.has(k) else ""; var col := Color.WHITE; if k in ["inl","inr"]: col = Color(1,0.74,0.08) if on else Color(0.85,0.60,0.12,0.75)
	elif k == "haz": col = Color(1,0.28,0.25) if on else Color(0.95,0.25,0.22,0.8)
	elif k == "pin": col = Color(0.35,0.72,1.0)
	match k:
		"left","right": var g := -1.0 if k == "left" else 1.0; var z := h.y*0.62; o.draw_colored_polygon(PackedVector2Array([c+Vector2(g*z*1.05,0),c+Vector2(-g*z*0.8,-z),c+Vector2(-g*z*0.8,z)]),Color(0.93,0.96,1.0)); o.draw_colored_polygon(PackedVector2Array([c+Vector2(g*z*1.05,0),c+Vector2(-g*z*0.8,0),c+Vector2(-g*z*0.8,z)]),Color(0.68,0.75,0.88))
		"door","haz": UI.ico(o,b[2],c+Vector2(-h.x*0.60,0),h.y*0.58,col); H._txt(cap,c+Vector2(h.x*0.24,7),17,Color.WHITE,1,h.x*1.5)
		"nos": _bottle(c,h.y*0.86)
		_:
			if cap == "": UI.ico(o,b[2],c,minf(h.x,h.y)*0.60,col)
			else: _icon(k,b[2],c+Vector2(0,-h.y*0.24),h.y*0.50,col); H._txt(cap,c+Vector2(0,h.y*0.72),int(clampf(h.y*0.40,15,22)),Color.WHITE,1,h.x*2)
	return true
func _icon(k: String, n: String, c: Vector2, s: float, col: Color) -> void:
	var o := H.over
	if k == "brake": # a ventilated disc with its caliper
		o.draw_circle(c,s,Color(0.78,0.81,0.86)); o.draw_arc(c,s*0.98,0,TAU,30,Color(0.45,0.48,0.54),s*0.08,true); o.draw_circle(c,s*0.46,Color(0.30,0.32,0.37)); o.draw_circle(c,s*0.16,Color(0.80,0.83,0.88))
		for q in 10: o.draw_circle(c+Vector2.from_angle(q*TAU/10)*s*0.72,s*0.07,Color(0.30,0.32,0.37))
		o.draw_arc(c,s*0.84,-0.9,0.5,10,NR,s*0.42,true)
	elif k == "gas": for q in 3: var y := c.y+(q-1)*s*0.62+s*0.2; o.draw_polyline(PackedVector2Array([Vector2(c.x-s*0.85,y+s*0.30),Vector2(c.x,y-s*0.34),Vector2(c.x+s*0.85,y+s*0.30)]),Color(1,1,1,1.0-q*0.18),s*0.30,true)
	elif k in ["drift","hand"]: # a car going sideways with its tracks
		var a := -0.30; var T := func(x: float, y: float) -> Vector2: return c+Vector2(x,y).rotated(a)*s
		o.draw_colored_polygon(PackedVector2Array([T.call(-1.05,0.25),T.call(-1.0,-0.10),T.call(-0.62,-0.18),T.call(-0.32,-0.60),T.call(0.42,-0.60),T.call(0.72,-0.16),T.call(1.08,-0.06),T.call(1.08,0.28)]),col); o.draw_colored_polygon(PackedVector2Array([T.call(-0.42,-0.18),T.call(-0.22,-0.47),T.call(0.34,-0.47),T.call(0.54,-0.18)]),Color(0.10,0.10,0.16))
		for x in [-0.60,0.64]: o.draw_circle(T.call(x,0.30),s*0.25,Color(0.10,0.10,0.16)); o.draw_circle(T.call(x,0.30),s*0.16,col)
		for q in 2: o.draw_arc(c+Vector2(-0.1,-0.5+q*0.16)*s,s*(1.45+q*0.22),0.55+q*0.1,1.75,12,Color(col,0.75),s*0.10,true)
	else: UI.ico(o,n,c,s,col)
func _bottle(c: Vector2, s: float) -> void:
	var o := H.over; var x := Vector2(0.5,-0.866); var y := Vector2(0.866,0.5); var col := Color(0.35,0.78,1.0) if P.nos > 0.08 else Color(0.45,0.52,0.62); var a := c-x*s*0.72; var e := c+x*s*0.30
	o.draw_line(a,e,col,s*0.62,true); o.draw_circle(a,s*0.31,col); o.draw_circle(e,s*0.31,col); o.draw_line(e,e+x*s*0.44,col,s*0.22); o.draw_line(e+x*s*0.46-y*s*0.16,e+x*s*0.46+y*s*0.30,Color(0.9,0.95,1),s*0.14,true); o.draw_line(a+y*s*0.02,e,Color(1,1,1,0.25),s*0.14,true); H._txt("N₂O",c+Vector2(-s*0.10,s*0.18),int(s*0.50),Color(0.02,0.10,0.25),1,90)
	var k: Vector2 = X.nos; var w := 112.0 if int(G.s.cm) != 1 else 84.0; var q := Rect2(c.x+k.x+2,c.y-13,w,26) if int(G.s.cm) != 1 else Rect2(c.x-w*0.5,c.y-k.y-28,w,20); o.draw_style_box(glass("nbar",10,RIM,2),q); var n := 10; var z := (q.size.x-12.0)/n
	for g in n: if P.nos*n > g+0.05: o.draw_rect(Rect2(q.position+Vector2(6+g*z+1,5),Vector2(z-2,q.size.y-10)),Color(0.20,0.62+0.03*g,1.0,0.95))
func _gate(g: int, c: Vector2, t: bool) -> bool:
	var v := P.vel.dot(P.fwd(P.yaw)); var cur := 0 if v < -0.4 else P.eng.gear; var on := P.eon and g == cur; if on or t: H.over.draw_style_box(glass("gt",9,NB,2,Color(0.05,0.34,0.78,0.95),7),Rect2(c-Vector2(16,17),Vector2(32,34)))
	H._txt("R" if g == 0 else str(g),c+Vector2(0,9),25,Color.WHITE if g > 0 or not on else Color(1,0.5,0.45),1,40); return true
func _card(r: Rect2, t: bool) -> void: # the mission in hand, or the way to the list
	var o := H.over; o.draw_style_box(glass("cd%d"%int(t),18,RIM,2),r); var w := r.size.x; var busy: bool = P.ms != "" or P.nav; UI.ico(o,"trophy",r.position+Vector2(30,40),17,UI.YEL)
	var a: String = (P.mission_text() if P.ms != "" else P.navn) if busy else Play.tr3x("المهمات","Missions","Missions"); var s := Play.tr3x("اختر مهمة أو وجهة","Choisissez une mission","Pick a mission or a place")
	if busy: s = P.fmt(P.telap) if P.ms == "race" else P.fmt(maxf(0,P.tleft)) if P.ms == "drift" else P.jobs.sub() if P.ms in ["cargo","bus"] else P.dist_text(); if P.ms == "rush" or P.ms in ["delivery","taxi"] and P.stage == 1: s = P.fmt(maxf(0,P.tleft))+"   "+s
	var mx := r.position.x+w*0.5+12; var tw := w-92; _fit(a,Vector2(mx,r.position.y+33),19,Color.WHITE,tw); _fit(s,Vector2(mx,r.position.y+63),17,UI.RED.lightened(0.35) if P.tleft < 8 and P.tleft > 0 and busy else (UI.YEL if busy else Color(0.78,0.85,0.95)),tw)
	var q := r.position+Vector2(w-26,40); var hh := H.hint
	if busy and P.ms not in ["race","drift"]:
		if hh.size() == 2 and hh[1] < 260: var g: float = signf(hh[0]); o.draw_polyline(PackedVector2Array([q+Vector2(-7*g,15),q+Vector2(-7*g,-6),q+Vector2(7*g,-6)]),NG,5,true); UI.ico(o,"right" if g > 0 else "left",q+Vector2(11*g,-6),8,NG)
		else: o.draw_line(q+Vector2(0,15),q+Vector2(0,-9),NG,5,true); UI.ico(o,"up",q+Vector2(0,-8),9,NG)
	else: UI.ico(o,"pin",q,14,UI.YEL)
func _fit(t: String, p: Vector2, fs: int, c: Color, w: float) -> void: # shrinks a long text until it fits
	var z := fs; while z > 11 and UI.font().get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,z).x > w: z -= 1
	H._txt(t,p,z,c,1,w)
func back() -> void: # glass plates under the buttons
	var o := H.over; var s := H.size; var R := s.x-14.0
	o.draw_style_box(glass("chip",16,RIM,2),Rect2(212,12,164,64)); UI.ico(o,"pin",Vector2(234,44),15,UI.YEL); var city := G.tr3(G.REG[G.region].n); _fit(city,Vector2(310,40),20,Color.WHITE,120); _fit(H.street if H.street != "" and H.street != city else ("" if P.sky == null else P.sky.clock()),Vector2(310,65),16,Color(0.86,0.91,1.0),122)
	o.draw_style_box(glass("coin",18,RIM,2),Rect2(R-310,12,170,56)); UI.ico(o,"coin",Vector2(R-283,40),18,UI.YEL); _fit(G.num(int(G.s.coins)),Vector2(R-212,49),25,Color.WHITE,112)
	# who plays, and whether the phone of the game is on the network
	o.draw_style_box(glass("prof",18,RIM,2),Rect2(R-280,162,280,72)); var c := Vector2(R-242,198); o.draw_circle(c,27,NR.darkened(0.25)); o.draw_circle(c,24.5,Color(0.10,0.14,0.24)); UI.ico(o,"person",c,16,Color(0.92,0.95,1)); _fit(str(G.s.name),Vector2(R-112,192),20,Color.WHITE,190)
	var on: bool = Net.active or Phone.up; var w := Play.tr3x("متصل","En ligne","Online") if on else Play.tr3x("غير متصل","Hors ligne","Offline"); if Net.active: w += "  ·  %d"%(Net.peers.size()+1)
	o.draw_circle(Vector2(R-196,214),5,NG if on else Color(0.55,0.60,0.68)); _fit(w,Vector2(R-112,221),16,NG.lightened(0.2) if on else Color(0.72,0.78,0.86),150)
	if P.out > 0 or P.seat >= 0 or not P.driving: return
	o.draw_style_box(glass("cons",34,Color(0.35,0.55,0.95,0.75),3,Color(0.05,0.07,0.12,0.72),6),Rect2(cx-246,s.y-142,492,128)); o.draw_style_box(glass("gbox",20,Color(0.50,0.60,0.75,0.5),2,Color(0.02,0.03,0.05,0.75)),Rect2(cx-100,s.y-132,200,104))
	var m := mode(); var ln := Color(0.80,0.86,0.95,0.55)
	if m == 1:
		var n := int(EngineSnd.T[P.eng.ty][2]); var ym := s.y-80.5; var l := gpos(0); o.draw_line(Vector2(l.x,ym),Vector2(gpos(n).x,ym),ln,3)
		for g in n+1: var q := gpos(g); o.draw_line(Vector2(q.x,ym),Vector2(q.x,q.y+(17 if q.y < ym else -17)),ln,3)
func front() -> void: # dials and the lever, above the buttons
	var o := H.over; var s := H.size
	if P.driving and P.seat < 0 and P.out <= 0:
		var v := int(absf(P.vel.dot(P.fwd(P.yaw)))*3.6); var x := s.x*0.5; H._txt(str(v),Vector2(x-112,70),62,Color.WHITE if v < P.spec.v*1.02 else Color(0.45,0.80,1.0),1,190); H._txt(G.t("kmh"),Vector2(x-112,98),20,UI.YEL,1,160)
		var c := Vector2(x+98,112); var red: float = EngineSnd.T[P.eng.ty][1] if EngineSnd.T.has(P.eng.ty) else 7000.0; var f := clampf(P.eng.rpm/(ceil(red/1000.0+0.6)*1000.0),0,1) if P.eon else 0.0; var a := Vector2.from_angle(PI+f*PI); var n := Vector2(-a.y,a.x)
		o.draw_colored_polygon(PackedVector2Array([c+n*5,c+a*76,c-n*5,c-a*8]),Color(1.0,0.13,0.13)); o.draw_circle(c,8,Color(0.75,0.08,0.10)); o.draw_circle(c,4,Color(0.08,0.08,0.10))
		if G.s.fuelon: var fr := Rect2(x-182,107,140,6); o.draw_rect(fr,Color(0,0,0,0.6)); o.draw_rect(Rect2(fr.position,Vector2(140*P.tank/100.0,6)),Color(0.35,0.75,1.0) if P.tank > 12 else UI.RED); UI.ico(o,"fuel",Vector2(x-195,109),9,Color(0.75,0.88,1.0) if P.tank > 12 else UI.RED)
		if mode() == 1: # the lever stands where the gear is
			var q := gpos(0 if P.vel.dot(P.fwd(P.yaw)) < -0.4 else P.eng.gear); lev = lev.lerp(Vector2(q.x,s.y-160+(0.0 if q.y < s.y-82 else 8.0)),0.25) if lev != Vector2.ZERO else Vector2(q.x,s.y-160)
			o.draw_colored_polygon(PackedVector2Array([lev+Vector2(-7,14),lev+Vector2(7,14),lev+Vector2(4,28),lev+Vector2(-4,28)]),Color(0.16,0.17,0.20)); o.draw_circle(lev,19,Color(0.10,0.11,0.13)); o.draw_circle(lev+Vector2(0,-1.5),16.5,Color(0.74,0.78,0.84)); o.draw_circle(lev+Vector2(-4,-6),7,Color(1,1,1,0.55)); H._txt("M" if P.man else "A",lev+Vector2(0,6),16,Color(0.10,0.12,0.18),1,30)
		else: H._txt("D" if P.eon and mode() == 0 and P.vel.dot(P.fwd(P.yaw)) > -0.4 else P.gear_text(),Vector2(cx,s.y-66),46,Color(0.45,0.80,1.0),1,70)
	var hx := Vector2(214,86); o.draw_style_box(glass("hb",5,Color(0,0,0,0),0,Color(0,0,0,0.6)),Rect2(hx,Vector2(160,10))); o.draw_rect(Rect2(hx+Vector2(2,2),Vector2(156*P.life/100.0,6)),NG if P.life > 35 else NR); if P.sky and H.street != "": H._txt(P.sky.clock()+("  "+G.t("w_rain") if P.sky.rain > 0.3 else ""),hx+Vector2(80,30),15,Color(0.85,0.92,1),1,160)
var lev := Vector2.ZERO
func dial() -> void: # the printed part of the speed panel: drawn once per size and engine, kept as it is
	if face == null: face = Control.new(); face.mouse_filter = Control.MOUSE_FILTER_IGNORE; face.set_anchors_preset(Control.PRESET_FULL_RECT); H.add_child(face); H.move_child(face,H.over.get_index()); face.draw.connect(_face)
	var on: bool = H.nw and P.driving and P.seat < 0 and P.out <= 0 and not (H.blocked and not H.edit); face.visible = on; var k := "%d %s"%[int(H.size.x),P.eng.ty]; if on and k != fk: fk = k; face.queue_redraw()
func _face() -> void:
	var x := H.size.x*0.5; var c := Vector2(x+98,112); var o := face; var red: float = EngineSnd.T[P.eng.ty][1] if EngineSnd.T.has(P.eng.ty) else 7000.0; var mx := int(ceil(red/1000.0+0.6)); var st := 1 if mx <= 9 else 2
	o.draw_style_box(glass("sp",24,Color(0.45,0.58,0.80,0.35),2,Color(0.05,0.065,0.10,0.78)),Rect2(x-212,10,424,112)); var pg := PackedVector2Array(); for k in 41: pg.append(c+Vector2.from_angle(PI+PI*k/40.0)*100)
	pg.append(c+Vector2(100,10)); pg.append(c+Vector2(-100,10)); o.draw_colored_polygon(pg,Color(0.03,0.04,0.065,0.96)); var ra := PI+PI*red/1000.0/mx*0.90; o.draw_arc(c,96,PI,ra,40,Color(0.88,0.93,1.0),5,true); o.draw_arc(c,96,ra,TAU,20,NR,7,true)
	for k in range(0,mx*2+1): var a := Vector2.from_angle(PI+PI*k/(mx*2.0)); var big := k%2 == 0; o.draw_line(c+a*(82 if big else 87),c+a*93,Color.WHITE if PI+PI*k/(mx*2.0) < ra else NR.lightened(0.2),2.5 if big else 1.5,true); if big and (k/2)%st == 0: var q := c+a*68; o.draw_string(UI.font(),q+Vector2(-15,6),str(k/2),HORIZONTAL_ALIGNMENT_CENTER,30,16,Color.WHITE)
	o.draw_string(UI.font(),c+Vector2(-60,-20),"RPM ×1000",HORIZONTAL_ALIGNMENT_CENTER,120,11,Color(0.80,0.86,0.95))
