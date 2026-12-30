extends Node
var W: World; var P: Play; var hud: Hud; var ui: Control; var cur: Control; var L: CanvasLayer; var scr := ""; var busy := false; var room: Node3D; var stage: Node3D; var showcar: CarVis; var showme: Human; var sel := 0; var tab := 0; var spin := 0.0; var toastl: PanelContainer
func _ready() -> void:
	L = CanvasLayer.new(); L.layer = 5; add_child(L); ui = Control.new(); ui.set_anchors_preset(Control.PRESET_FULL_RECT); ui.theme = UI.theme(); ui.mouse_filter = Control.MOUSE_FILTER_IGNORE; L.add_child(ui); get_tree().quit_on_go_back = false
	Net.event.connect(func(id,k,v): if P: P.on_net(id,k,v)); Net.joined.connect(func(r): _join_region(r)); Net.failed.connect(func(): toast(G.t("connfail"))); Net.ended.connect(func(): toast(G.t("lost"))); await _load(G.region); splash()
func dirn() -> int: return Control.LAYOUT_DIRECTION_RTL if G.rtl() else Control.LAYOUT_DIRECTION_LTR
func clear() -> Control:
	if cur: cur.queue_free()
	cur = Control.new(); cur.set_anchors_preset(Control.PRESET_FULL_RECT); cur.layout_direction = dirn(); cur.mouse_filter = Control.MOUSE_FILTER_IGNORE; ui.add_child(cur); return cur
func toast(t: String) -> void:
	if toastl and is_instance_valid(toastl): toastl.queue_free()
	toastl = UI.panel(Color(0.05,0.08,0.16,0.95),12,UI.YEL); toastl.add_child(UI.label(t,24,true)); UI.put(ui,toastl,[0.5,0.14,0.5,0.14],[0,0,0,0]); var q := toastl; await get_tree().create_timer(2.6).timeout; if is_instance_valid(q): q.queue_free()
# ------------------------------------------------------------ loading
func _load(r: int) -> void:
	busy = true; scr = "loading"; var c := clear(); var bg := ColorRect.new(); bg.color = Color(0.03,0.08,0.19); UI.put(c,bg,[0,0,1,1],[0,0,0,0]); var g := TextureRect.new(); var gt := GradientTexture2D.new(); var gr := Gradient.new(); gr.set_color(0,Color(0.10,0.36,0.72)); gr.set_color(1,Color(0.02,0.05,0.13)); gt.gradient = gr; gt.fill_to = Vector2(0,1); g.texture = gt; g.stretch_mode = TextureRect.STRETCH_SCALE; UI.put(c,g,[0,0,1,1],[0,0,0,0])
	var lg := _logo(); UI.put(c,lg,[0.5,0.08,0.5,0.62],[-330,0,330,0]); var v := UI.vb(8); var n := UI.label(G.tr3(G.REG[r].n),40,true); n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(n); var d := UI.label(G.tr3(G.REG[r].d),22,false,Color(0.8,0.88,1)); d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(d); var b := UI.bar(0,UI.YEL,620,16); v.add_child(b); var pl := UI.label(G.t("loading"),18,false,Color(0.8,0.88,1)); pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(pl); UI.put(c,v,[0.5,1,0.5,1],[-310,-230,310,-40]); _whsto(c)
	for q in 3: await get_tree().process_frame
	if P: P.active = false; hud.queue_free(); P.queue_free(); W.queue_free(); P = null; await get_tree().process_frame
	if G.region != r: G.from = G.region
	G.region = r; G.s.region = r; W = GeoWorld.new() if G.REG[r].id in GeoWorld.DIR else World.new(); var pr := func(f): b.value = f; pl.text = "%s  %d%%"%[G.t("loading"),int(f*100)]
	W.progress.connect(pr); add_child(W); await W.build(G.REG[r].id); W.progress.disconnect(pr); P = Play.new(); hud = Hud.new(P); P.hud = hud; add_child(P); P.setup(W); ui.add_child(hud); ui.move_child(hud,0); hud.pause.connect(pause); hud.mapreq.connect(func(): citymap()); hud.jobs.connect(func(): missions(true)); hud.phone.connect(phone); P.ask.connect(ask); P.talkto.connect(dialog); P.gate.connect(func(q): _ingame = true; _travel(q)); Voice.P = P; P.finished.connect(result); P.pose_menu(); await get_tree().process_frame; await get_tree().process_frame; busy = false
func _logo() -> TextureRect: var t := TextureRect.new(); t.texture = load("res://tex/logo.png"); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; t.mouse_filter = Control.MOUSE_FILTER_IGNORE; return t
func _whsto(c: Control) -> void: var t := TextureRect.new(); t.texture = load("res://tex/whsto.png"); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; t.mouse_filter = Control.MOUSE_FILTER_IGNORE; t.layout_direction = Control.LAYOUT_DIRECTION_LTR; UI.put(c,t,[0,0,0,0],[24,14,144,84])
func splash() -> void:
	scr = "splash"; var c := clear(); unstage(); P.pose_menu(); P.me.visible = false; P.look_menu(Vector3(2.4,1.25,-7.4),Vector3(-0.2,2.1,0)); UI.put(c,_logo(),[0,0,0,0],[30,60,640,340]); _whsto(c)
	var l := UI.label(G.t("welcome"),24,true); l.add_theme_constant_override("outline_size",8); l.add_theme_color_override("font_outline_color",Color(0,0,0,0.6)); UI.put(c,l,[0,1,0,1],[40,-80,500,-30]); var b := UI.btn(G.t("tap"),UI.YEL,home,"play",Vector2(380,66),28); UI.put(c,b,[1,1,1,1],[-430,-100,-50,-34]); var full := Button.new(); full.flat = true; full.focus_mode = Control.FOCUS_NONE; full.add_theme_stylebox_override("hover",StyleBoxEmpty.new()); full.add_theme_stylebox_override("pressed",StyleBoxEmpty.new()); full.pressed.connect(home); UI.put(c,full,[0,0,1,1],[0,0,0,0])
func chip(ic: String, t: String) -> PanelContainer: var p := UI.panel(UI.PAN,10); var s: StyleBoxFlat = p.get_theme_stylebox("panel"); s.content_margin_top = 4; s.content_margin_bottom = 4; var h := UI.hb(8); var i := UI.Ico.new(ic,26); i.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(i); h.add_child(UI.label(t,21,true)); p.add_child(h); return p
func home() -> void:
	scr = "home"; var c := clear(); unstage(); P.pose_menu(); hud.release(); _whsto(c)
	var v := UI.vb(9); var bw := 330.0
	for e in [["play",UI.YEL,"play",play,72,32],["cars",UI.BLU,"car",func(): garage(),52,24],["map",UI.GRN,"pin",func(): algeria(),52,24],["missions",UI.RED,"flag",func(): missions(false),52,24],["multi",UI.PUR,"users",multi,52,24],["character",Color(0.02,0.47,0.55),"person",character,52,24],["settings",UI.SLT,"gear",func(): settings(),52,24]]: v.add_child(UI.btn(G.t(e[0]),e[1],e[3],e[2],Vector2(bw,e[4]),e[5]))
	UI.put(c,v,[1,0,1,0],[-bw-50,96,-50,560]); var h := UI.hb(10); h.add_child(chip("coin",G.money(G.s.coins))); h.add_child(chip("star","%s %d"%[G.t("level"),G.level()])); UI.put(c,h,[1,0,1,0],[-400,22,-50,66]); h.alignment = BoxContainer.ALIGNMENT_END
	var pb := UI.btn(str(G.s.name),Color(0.05,0.10,0.20,0.9),profile,"person",Vector2(230,50),21,0.0); UI.put(c,pb,[0,0,0,0],[164,22,394,72]); var db := UI.btn(G.t("daily"),Color(0.55,0.30,0.02),daily,"star",Vector2(290,48),20); UI.put(c,db,[0,1,0,1],[40,-74,330,-26]); var ci := chip("pin",G.tr3(G.REG[G.region].n)); UI.put(c,ci,[0,1,0,1],[350,-74,620,-26])
func play() -> void:
	clear(); unstage(); scr = "game"; hud.blocked = false; if W is GeoWorld: await W.warm(W.spawn)
	P.start()
func resume() -> void: clear(); scr = "game"; hud.release(); hud.blocked = false; P.active = true
func freeze() -> void: hud.blocked = true; hud.release(); P.active = false; P.eng.mute(); P.skid.volume_db = -80
func dim(c: Control, a := 0.55) -> void: var r := ColorRect.new(); r.color = Color(0.01,0.03,0.08,a); UI.put(c,r,[0,0,1,1],[0,0,0,0])
func frame(title: String, ic: String, back: Callable, a := 0.0) -> Control:
	var c := clear(); if a > 0: dim(c,a)
	var p := UI.panel(UI.PAN,10); var s: StyleBoxFlat = p.get_theme_stylebox("panel"); s.content_margin_top = 4; s.content_margin_bottom = 4; var h := UI.hb(12); var i := UI.Ico.new(ic,30,UI.YEL); i.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(i); h.add_child(UI.label(title,28,true)); p.add_child(h); var b := UI.btn("",UI.SLT,back,"right" if G.rtl() else "left",Vector2(64,54),24,0.0); var row := UI.hb(12); row.add_child(b); row.add_child(p); row.add_child(UI.spacer()); row.add_child(chip("coin",G.money(G.s.coins))); UI.put(c,row,[0,0,1,0],[36,20,-36,74]); return c
# ------------------------------------------------------------ studio
func studio() -> void:
	if stage: return
	CarVis.set_studio(true)
	stage = Node3D.new(); stage.position = Vector3(0,-400,0); add_child(stage); var b := ML.MB.new(); b.loft(Transform3D(),[[0,3.4,3.4],[0.14,3.4,3.4],[0.14,0.1,0.1]],48,Color(0.10,0.12,0.17)); b.loft(Transform3D(),[[-0.02,40,40],[-0.02,0.1,0.1]],40,Color(0.055,0.075,0.12)); stage.add_child(_m(b.commit(ArrayMesh.new(),ML.std("floor",Color.WHITE,0.25,0.35))))
	var e := ML.MB.new(); e.loft(Transform3D(),[[0.15,3.32,3.32],[0.15,3.22,3.22]],64,Color(0.35,0.75,1.0)); e.loft(Transform3D(),[[0.0,4.6,4.6],[0.0,4.52,4.52]],64,Color(1,0.75,0.15)); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.vertex_color_use_as_albedo = true; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.disable_fog = true
	for k in 14: var a := TAU*k/14; var o := Vector3(cos(a)*13,2.6,sin(a)*13); e.box(Transform3D(Basis(Vector3.UP,-a),o),Vector3(0.08,5.2,0.10),Color(0.20,0.55,1.0) if k%2 else Color(1,0.72,0.12))
	stage.add_child(_m(e.commit(ArrayMesh.new(),m))); var w := ML.MB.new(); var R := []
	for y in 2:
		var row := PackedVector3Array()
		for k in 41: row.append(Vector3(cos(TAU*k/40)*14,y*9.0-0.1,sin(TAU*k/40)*14))
		R.append(row)
	w.grid(R,-1.0,Color.WHITE,[],[Color(0.10,0.17,0.30),Color(0.02,0.04,0.09)]); var wm := StandardMaterial3D.new(); wm.vertex_color_use_as_albedo = true; wm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; wm.cull_mode = BaseMaterial3D.CULL_DISABLED; wm.disable_fog = true; stage.add_child(_m(w.commit(ArrayMesh.new(),wm)))
	for k in [[Vector3(4,5,6),Color(1,0.95,0.88),6.5],[Vector3(-5,4,4),Color(0.7,0.85,1),4.8],[Vector3(0,6,-3),Color(1,1,1),3.0]]: var l := OmniLight3D.new(); l.position = k[0]; l.light_color = k[1]; l.light_energy = k[2]; l.omni_range = 16; stage.add_child(l)
func _m(m: Mesh) -> MeshInstance3D: var n := MeshInstance3D.new(); n.mesh = m; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; return n
func unstage() -> void:
	P.cam.h_offset = 0
	if stage: CarVis.set_studio(false); stage.queue_free(); stage = null; showcar = null; showme = null; W.sun.shadow_enabled = int(G.s.q) > 0; W.env.fog_enabled = true
func show_car(id: String, o: Dictionary) -> void:
	studio(); W.env.fog_enabled = false; if showme: showme.visible = false
	if showcar == null: showcar = CarVis.new(); stage.add_child(showcar); showcar.position.y = 0.14
	showcar.visible = true; showcar.setup(id,G.PAINT[int(o.c)],int(o.w),int(o.s),int(o.p)); showcar.tune(o.get("t",[0,0,0,0])); P.cam.fov = 21 if showcar.bike else (32 if id in ["sahra","djurdjura","bahdja"] else 28); P.cam.look_at_from_position(stage.position+Vector3(0,2.1,10.2),stage.position+Vector3(0,0.55 if scr == "garage" else 0.75,0)); P.cam.h_offset = 0.75 if scr == "garage" else 1.25
var _ft := 0.0; var _fn := 0
func _process(dt: float) -> void:
	# drop quality one step when the phone cannot keep up
	if scr == "game" and int(G.s.q) > 0 and OS.has_feature("mobile"):
		_ft += dt; _fn += 1
		if _ft > 6.0:
			if _fn/_ft < 27.0: G.s.q = int(G.s.q)-1; G.apply_q(); W.sun.shadow_enabled = int(G.s.q) > 0; G.save()
			_ft = 0.0; _fn = 0
	else: _ft = 0.0; _fn = 0
	if showcar and showcar.visible: spin += dt*0.35; showcar.rotation.y = spin
	if showme and showme.visible: showme.animate(dt,0,0)
# ------------------------------------------------------------ garage
func garage() -> void:
	scr = "garage"; for k in G.CARS.size(): if G.CARS[k].id == G.s.car: sel = k
	spin = 2.6; _garage()
func _garage() -> void:
	var c := frame(G.t("garage"),"car",home); var d: Dictionary = G.CARS[sel]; var own: bool = G.s.own.has(d.id); show_car(d.id,G.s.own[d.id] if own else {"c":d.col,"w":int(d.get("w",sel%4)),"s":0,"p":0})
	var p := UI.panel(); var v := UI.vb(6); p.add_child(v); v.add_child(UI.label(G.tr3(d.n),36,true)); v.add_child(UI.label(G.tr3(d.cls),20,false,UI.YEL))
	for s in [["speed",d.v/330.0,"%d %s"%[d.v,G.t("kmh")]],["accel",d.a/15.0,""],["brake",d.b/28.0,""],["grip",d.g/10.5,""]]:
		var h := UI.hb(8); var l := UI.label(G.t(s[0]),19); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(l); if s[2] != "": h.add_child(UI.label(s[2],17,false,Color(0.8,0.88,1)))
		v.add_child(h); v.add_child(UI.bar(s[1],UI.YEL,280,10))
	UI.put(c,p,[1,0,1,0],[-350,100,-36,440])
	var row := UI.hb(12); row.alignment = BoxContainer.ALIGNMENT_CENTER
	if d.price > 0: row.add_child(oldprice(d.price))
	if own: row.add_child(UI.btn(G.t("custom"),UI.BLU,custom,"gear",Vector2(230,58),24)); var sb := UI.btn(G.t("selected") if G.s.car == d.id else G.t("select"),UI.GRN if G.s.car == d.id else UI.YEL,func(): G.s.car = d.id; G.save(); P.refresh(); _garage(),"check",Vector2(290,58),24); row.add_child(sb)
	UI.put(c,row,[0,1,1,1],[40,-190,-40,-130]); var st := UI.hb(10); st.alignment = BoxContainer.ALIGNMENT_CENTER
	for k in G.CARS.size(): var q: Dictionary = G.CARS[k]; var o: bool = G.s.own.has(q.id); var bb := UI.btn(G.tr3(q.n),UI.BLU if k == sel else Color(0.07,0.13,0.25),func(): sel = k; _garage(),("moto" if CarVis.SPEC[q.id].has("bike") else "car") if o else "lock",Vector2(168,62),17,0.08); st.add_child(bb)
	var sc := ScrollContainer.new(); sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER; sc.layout_direction = Control.LAYOUT_DIRECTION_LTR; st.layout_direction = Control.LAYOUT_DIRECTION_LTR; sc.add_child(st); UI.put(c,sc,[0,1,1,1],[20,-100,-20,-30]); (func(): if is_instance_valid(sc): sc.scroll_horizontal = int(sel*178+84-sc.size.x/2)).call_deferred()
	for e in [[-1,0.0,"left"],[1,1.0,"right"]]: var b := UI.btn("",Color(0.07,0.13,0.25,0.8),func(): sel = posmod(sel+e[0],G.CARS.size()); _garage(),e[2],Vector2(64,84),24,0.0); b.layout_direction = Control.LAYOUT_DIRECTION_LTR; var hold := Control.new(); hold.layout_direction = Control.LAYOUT_DIRECTION_LTR; hold.mouse_filter = Control.MOUSE_FILTER_IGNORE; UI.put(c,hold,[0,0,1,1],[0,0,0,0]); UI.put(hold,b,[0.42+0.27*e[0],0.45,0.42+0.27*e[0],0.45],[-32,-42,32,42])
func oldprice(n: int, big := true) -> PanelContainer: # former price struck through, then "free"
	var p := UI.panel(Color(0.02,0.30,0.14,0.92),10,UI.GRN); var st: StyleBoxFlat = p.get_theme_stylebox("panel"); st.content_margin_top = 4; st.content_margin_bottom = 4; var h := UI.hb(10); h.add_child(UI.Ico.new("coin",24 if big else 18)); var l := UI.label(G.money(n),22 if big else 16,false,Color(1,1,1,0.72)); h.add_child(l); l.draw.connect(func(): l.draw_line(Vector2(-3,l.size.y*0.54),Vector2(l.size.x+3,l.size.y*0.54),Color(1,0.35,0.3),2.5 if big else 2.0)); h.add_child(UI.label(G.t("nowfree"),24 if big else 17,true,Color(0.55,1,0.65))); p.add_child(h); return p
func head(v: Control, k: String, n: int) -> void:
	var h := UI.hb(8); var l := UI.label(G.t(k),20,true,UI.YEL); h.add_child(l); h.add_child(UI.spacer()); if n > 0: h.add_child(oldprice(n,false))
	v.add_child(h)
func swatches(par: Control, cols: Array, curv: int, cb: Callable, n := 5) -> void:
	var g := GridContainer.new(); g.columns = n; g.add_theme_constant_override("h_separation",10); g.add_theme_constant_override("v_separation",10); par.add_child(g)
	for k in cols.size():
		var b := Button.new(); b.custom_minimum_size = Vector2(50,50) if n < 7 else Vector2(42,42); b.focus_mode = Control.FOCUS_NONE; for s in ["normal","hover","pressed"]: b.add_theme_stylebox_override(s,UI.box(cols[k],10,0,UI.YEL if k == curv else Color(1,1,1,0.35),4 if k == curv else 1))
		b.pressed.connect(func(): G.snd("click"); cb.call(k)); g.add_child(b)
func opts(par: Control, names: Array, curv: int, cb: Callable, n := 4, w := 70.0) -> void:
	var g := GridContainer.new(); g.columns = n; g.add_theme_constant_override("h_separation",8); g.add_theme_constant_override("v_separation",8); par.add_child(g)
	for k in names.size(): g.add_child(UI.btn(str(names[k]),UI.BLU if k == curv else Color(0.10,0.16,0.29),func(): cb.call(k),"",Vector2(w,46),19,0.0))
func custom() -> void:
	scr = "custom"; var id: String = G.CARS[sel].id; var o: Dictionary = G.s.own[id]; var c := frame(G.t("custom"),"gear",func(): G.save(); P.refresh(); garage() if G.s.car == id else _garage()); show_car(id,o); var set1 := func(k: String, i: int): o[k] = i; custom()
	if not o.has("t"): o.t = [0,0,0,0]
	var tn := func(k: int, i: int): o.t[k] = i; custom()
	P.cam.h_offset = 1.5; var p := UI.panel(); var v := UI.vb(7); p.add_child(v); head(v,"paint",800); swatches(v,G.PAINT,int(o.c),func(i): set1.call("c",i)); var S := G.t("stock")
	if not CarVis.SPEC[id].has("bike"):
		head(v,"wheels",2500); opts(v,["1","2","3","4","5"],int(o.w),func(i): set1.call("w",i),5,56); head(v,"wing",1800); opts(v,[S,"1","2","3"],int(o.t[3]),func(i): tn.call(3,i)); head(v,"susp",2200); opts(v,[S,"-2","-4","-6"],int(o.t[2]),func(i): tn.call(2,i)); head(v,"stripes",600); opts(v,["0","1","2","3"],int(o.s),func(i): set1.call("s",i))
	head(v,"engine",6000); opts(v,[S,"+1","+2","+3"],int(o.t[0]),func(i): tn.call(0,i)); head(v,"brake",3000); opts(v,[S,"+1","+2","+3"],int(o.t[1]),func(i): tn.call(1,i))
	if not CarVis.SPEC[id].has("bike"): head(v,"plate",300); opts(v,["001","213","016","031","025","047","023","777"],int(o.p),func(i): set1.call("p",i))
	_rightp(c,p,90,-14,-400)
func _rightp(c: Control, p: Control, top: float, bot: float, w: float) -> void: var h := Control.new(); h.layout_direction = Control.LAYOUT_DIRECTION_LTR; h.mouse_filter = Control.MOUSE_FILTER_IGNORE; UI.put(c,h,[0,0,1,1],[0,0,0,0]); var s := ScrollContainer.new(); s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; s.layout_direction = dirn(); UI.put(h,s,[1,0,1,1],[w-20,top,-24,bot]); p.size_flags_horizontal = Control.SIZE_EXPAND_FILL; s.add_child(p)
# ------------------------------------------------------------ character
func character() -> void:
	scr = "character"; studio(); W.env.fog_enabled = false; if showcar: showcar.visible = false
	if showme == null: showme = Human.new(); stage.add_child(showme); showme.position.y = 0.14
	showme.visible = true; showme.setup(G.look(G.s.look)); showme.rotation.y = PI+[0.35,PI-0.5][int(tab >= 2 and G.s.look.top == 0)]*1.0; P.cam.fov = 34; P.cam.h_offset = 0.62; P.cam.look_at_from_position(stage.position+Vector3(0,1.35,3.9),stage.position+Vector3(0,1.10,0))
	var c := frame(G.t("character"),"person",func(): G.save(); P.refresh(); home()); var l: Dictionary = G.s.look; var set1 := func(k: String, i: int): _setlook(k,i)
	var p := UI.panel(); var v := UI.vb(7); p.add_child(v); var f := int(l.f);
	var A := func(a,b,cc): return [a,b,cc][int(G.s.lang)]
	var H := func(t): v.add_child(UI.label(G.t(t),19,true,UI.YEL))
	opts(v,[A.call("رجل","Homme","Man"),A.call("امرأة","Femme","Woman")],f,func(i): set1.call("f",i),2,150)
	H.call("skin"); swatches(v,G.SKIN,int(l.skin),func(i): set1.call("skin",i),7); H.call("hair"); var hs := [0,1] if f == 0 else [2,3,4]; opts(v,[A.call("قصير","Court","Short"),A.call("قبعة","Casquette","Cap")] if f == 0 else [A.call("طويل","Long","Long"),A.call("حجاب","Hijab","Hijab"),A.call("كعكة","Chignon","Bun")],hs.find(int(l.hair)),func(i): set1.call("hair",hs[i]),3,104); swatches(v,G.HAIRC,int(l.hc),func(i): set1.call("hc",i),7)
	H.call("top"); opts(v,[A.call("هودي DZ","Hoodie DZ","DZ hoodie"),A.call("قميص","T-shirt","T-shirt"),A.call("بولو","Polo","Polo"),A.call("سترة","Veste","Jacket") if f == 0 else A.call("تنورة","Jupe","Skirt")],int(l.top),func(i): set1.call("top",i),4,82); swatches(v,G.CLOTH,int(l.tc),func(i): set1.call("tc",i),8); H.call("pants"); swatches(v,G.PANT,int(l.pants),func(i): set1.call("pants",i),7); H.call("extras")
	var h := UI.hb(8); v.add_child(h); h.add_child(UI.btn(A.call("نظارات","Lunettes","Glasses"),UI.BLU if l.glasses else Color(0.10,0.16,0.29),func(): set1.call("glasses",1-int(l.glasses)),"",Vector2(150,46),19,0.0)); if f == 0: h.add_child(UI.btn(A.call("لحية","Barbe","Beard"),UI.BLU if l.beard else Color(0.10,0.16,0.29),func(): set1.call("beard",1-int(l.beard)),"",Vector2(150,46),19,0.0))
	_rightp(c,p,90,-16,-450)
func _setlook(k: String, i: int) -> void:
	var l: Dictionary = G.s.look; l[k] = i
	if k == "f": l.hair = 2 if i == 1 else 0; l.top = 1 if i == 1 else 0
	character()
# ------------------------------------------------------------ maps
func algeria(back := Callable()) -> void:
	scr = "algeria"; tab = G.region if tab > 7 or not back.is_valid() and scr != "algeria" else tab; var bk := back if back.is_valid() else home; var c := frame(G.t("algmap"),"pin",bk); var bg := TextureRect.new(); var gt := GradientTexture2D.new(); var gr := Gradient.new(); gr.set_color(0,Color(0.06,0.32,0.56)); gr.set_color(1,Color(0.02,0.10,0.22)); gt.gradient = gr; gt.fill_to = Vector2(0.3,1); bg.texture = gt; UI.put(c,bg,[0,0,1,1],[0,0,0,0]); c.move_child(bg,0); _alg(c,bk,G.region)
func _alg(c: Control, bk: Callable, s: int) -> void:
	for n in c.get_children(): if n.has_meta("alg"): n.queue_free()
	var h := Control.new(); h.set_meta("alg",1); h.layout_direction = Control.LAYOUT_DIRECTION_LTR; h.mouse_filter = Control.MOUSE_FILTER_IGNORE; UI.put(c,h,[0,0,1,1],[0,0,0,0]); var sc := 0.80; var t := TextureRect.new(); t.texture = load("res://tex/algeria.png"); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.size = Vector2(1240,1000)*sc; t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# scrollable map: northern cities first
	var sl := ScrollContainer.new(); sl.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER; sl.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER; UI.put(h,sl,[0,0,1,1],[10,84,-400,0]); var inner := Control.new(); inner.custom_minimum_size = Vector2(1000,850); sl.add_child(inner); t.position = Vector2(-60,20); inner.add_child(t)
	var off := [Vector2(0,-36),Vector2(-52,-22),Vector2(18,34),Vector2(50,-34),Vector2(-52,30),Vector2(0,38),Vector2(0,38),Vector2(0,30)]
	for k in 8:
		var ll: Array = G.REG[k].ll; var p := Vector2((ll[0]+10.2)*50*0.87+40,(37.9-ll[1])*50+14)*sc+t.position; var b := Button.new(); b.flat = true; b.focus_mode = Control.FOCUS_NONE; b.position = p-Vector2(30,40); b.size = Vector2(60,60); var ic := UI.Ico.new("pin",44 if k == s else 32,UI.YEL if k == s else (UI.GRN.lightened(0.2) if k == G.region else UI.RED)); ic.position = p-(Vector2(22,40) if k == s else Vector2(16,29)); inner.add_child(ic); inner.add_child(b); b.pressed.connect(func(): G.snd("click"); _alg(c,bk,k))
		var l := UI.label(G.tr3(G.REG[k].n).split(" و")[0].split(",")[0],18,true); l.add_theme_constant_override("outline_size",8); l.add_theme_color_override("font_outline_color",Color(0.02,0.05,0.1)); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.size = Vector2(180,28); l.position = p+off[k]-Vector2(90,18); inner.add_child(l)
	if s == 6: sl.set_deferred("scroll_vertical",260)
	var pn := UI.panel(); pn.layout_direction = dirn(); var v := UI.vb(7); pn.add_child(v); for k in [7,1,0,2,3,4,5,6]: v.add_child(UI.btn(G.tr3(G.REG[k].n),UI.GRN if k == s else (Color(0.45,0.26,0.02) if k == 7 else Color(0.08,0.15,0.28)),func(): _alg(c,bk,k),"road" if k == 7 else ("check" if G.s.cities.has(G.REG[k].id) else "pin"),Vector2(320,42),17,0.08))
	var d := UI.label(G.tr3(G.REG[s].d),18,false,Color(0.82,0.9,1)); d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(d); v.add_child(UI.btn(G.t("here") if s == G.region else G.t("travel"),UI.SLT if s == G.region else UI.YEL,func(): if s != G.region: _travel(s),"car",Vector2(320,60),25)); UI.put(h,pn,[1,0,1,0],[-390,84,-30,560])
func _travel(r: int) -> void:
	if busy: return
	if Net.active and not Net.hosting: Net.leave()
	var ing: bool = P.hud.visible and scr != "home"; var was := _ingame; unstage(); await _load(r); Net.set_region(r); if was: play()
	else: home()
var _ingame := false
func _join_region(r: int) -> void:
	if r != G.region: unstage(); await _load(r)
	play(); toast(G.t("multi"))
func citymap() -> void:
	freeze(); _ingame = true; scr = "citymap"; var c := frame(G.t("map")+" · "+G.tr3(G.REG[G.region].n),"pin",func(): _ingame = false; resume(),0.72); var h := Control.new(); h.layout_direction = Control.LAYOUT_DIRECTION_LTR; h.mouse_filter = Control.MOUSE_FILTER_IGNORE; UI.put(c,h,[0,0,1,1],[0,0,0,0]); var o := MapView.new(P,func(p,n): P.go_to(p,n); _ingame = false; resume()); UI.put(h,o,[0,0,1,1],[24,88,-352,-20])
	var v := UI.vb(9); v.layout_direction = dirn(); v.add_child(UI.btn(G.t("algmap"),UI.GRN,func(): algeria(citymap),"pin",Vector2(300,50),20)); v.add_child(UI.btn(G.t("missions"),UI.RED,func(): missions(true),"flag",Vector2(300,50),20)); v.add_child(UI.btn(G.t("resetcar"),UI.SLT,func(): P.unstuck(); _ingame = false; resume(),"reset",Vector2(300,50),17)); v.add_child(UI.label(G.t("places"),20,true,UI.YEL))
	var sc := ScrollContainer.new(); sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; sc.size_flags_vertical = Control.SIZE_EXPAND_FILL; var w := UI.vb(6); sc.add_child(w); v.add_child(sc); var me := P.me_pos(); var L: Array = W.dests().duplicate(); L.sort_custom(func(a,b): return a[1].distance_squared_to(me) < b[1].distance_squared_to(me))
	for d in L: w.add_child(UI.btn("%s  ·  %.1f"%[G.tr3(d[0]),d[1].distance_to(me)*W.scale_km/1000],Color(0.08,0.15,0.28),func(): P.go_to(d[1],G.tr3(d[0])); _ingame = false; resume(),"",Vector2(288,42),16,0.0))
	UI.put(h,v,[1,0,1,1],[-332,88,-20,-20])
# ------------------------------------------------------------ missions, daily, results
func missions(ing: bool) -> void:
	if ing: freeze(); _ingame = true
	scr = "missions"; var c := frame(G.t("missions"),"flag",(func(): _ingame = false; resume()) if ing else home,0.6); var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation",18); g.add_theme_constant_override("v_separation",12)
	for m in [["delivery","box",UI.BLU,"+600"],["taxi","car",UI.YEL,"+600"],["rush","clock",UI.PUR,"+1,200"],["race","trophy",UI.RED,"+2,500"],["drift","drift",Color(0.85,0.40,0.05),"+1,500"],["inter","road",UI.GRN,"+9,000"]]:
		var p := UI.panel(UI.PAN,14,m[2]); p.custom_minimum_size = Vector2(540,150); var h := UI.hb(18); p.add_child(h); var i := UI.Ico.new(m[1],64,m[2].lightened(0.15)); i.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(i); var v := UI.vb(4); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(v); v.add_child(UI.label(G.t(m[0]),24,true)); var d := UI.label(G.t("d_"+m[0]),18,false,Color(0.82,0.9,1)); d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(d); var r := UI.hb(12); r.add_child(UI.Ico.new("coin",26)); r.add_child(UI.label(m[3],22,true,UI.YEL)); r.add_child(UI.spacer()); r.add_child(UI.btn(G.t("start"),UI.GRN,func(): _begin(m[0],ing),"play",Vector2(200,44),19)); v.add_child(UI.spacer()); v.add_child(r); g.add_child(p)
	UI.put(c,g,[0.5,0,0.5,0],[-549,92,549,570]); if ing and P.ms != "": var b := UI.btn(G.t("cancelm"),UI.SLT,func(): P.clear_mission(); _ingame = false; resume(),"x",Vector2(300,54),22); UI.put(c,b,[0.5,1,0.5,1],[-150,-90,150,-36])
func _begin(k: String, ing: bool) -> void:
	if ing:
		if P.seat >= 0: toast(G.t("wrongcar")); return
		if not P.driving: toast(G.t("wrongcar")); return
		_ingame = false; resume()
	else: await play()
	P.begin(k)
func result(ok: bool, t: String, lines: Array, coins: int) -> void:
	freeze(); scr = "result"; var c := clear(); dim(c,0.5); var p := UI.panel(UI.PAN,18,UI.YEL if ok else UI.RED); var v := UI.vb(12); v.alignment = BoxContainer.ALIGNMENT_CENTER; p.add_child(v); var i := UI.Ico.new("trophy" if ok else "clock",110,UI.YEL if ok else UI.RED); i.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; v.add_child(i); var l := UI.label(t,38,true,UI.YEL if ok else Color.WHITE); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(l)
	for q in lines: var h := UI.hb(); h.add_child(UI.label(q[0],24)); h.add_child(UI.spacer()); h.add_child(UI.label(q[1],26,true)); v.add_child(h)
	if coins > 0: var h := UI.hb(); h.add_child(UI.label(G.t("reward"),24)); h.add_child(UI.spacer()); h.add_child(UI.Ico.new("coin",30)); h.add_child(UI.label("+"+G.money(coins),28,true,UI.YEL)); v.add_child(h)
	v.add_child(UI.btn(G.t("cont"),UI.YEL,resume,"play",Vector2(420,60),26)); UI.put(c,p,[0.5,0.5,0.5,0.5],[-260,-230,260,230]); p.grow_vertical = Control.GROW_DIRECTION_BOTH
func daily() -> void:
	G.day_check(); scr = "daily"; var c := frame(G.t("daily"),"star",home,0.6); var v := UI.vb(16)
	for q in [["dc_km",G.s.dk/5.0,800],["dc_m",G.s.dm/2.0,1000],["dc_c",G.s.dc.size()/2.0,1000]]:
		var p := UI.panel(); var h := UI.hb(20); p.add_child(h); var a := UI.vb(8); a.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(a); a.add_child(UI.label(G.t(q[0]),27,true)); a.add_child(UI.bar(minf(1,q[1]),UI.GRN,460,16)); h.add_child(chip("coin","+"+G.money(q[2]))); var done: bool = G.s.dcl.has(q[0]); var b := UI.btn(G.t("claimed") if done else G.t("claim"),UI.GRN,func(): G.s.dcl.append(q[0]); G.earn(q[2],40); G.snd("coin"); daily(),"check",Vector2(230,58),22); b.disabled = done or q[1] < 1.0; h.add_child(b); v.add_child(p)
	UI.put(c,v,[0.5,0,0.5,0],[-480,120,480,480])
func profile() -> void:
	scr = "profile"; var c := frame(G.t("profile"),"person",home,0.6); var row := UI.hb(20); var p := UI.panel(); p.custom_minimum_size = Vector2(520,0); var v := UI.vb(9); p.add_child(v); var ne := LineEdit.new(); ne.text = str(G.s.name); ne.max_length = 16; ne.add_theme_font_size_override("font_size",28); ne.add_theme_stylebox_override("normal",UI.box(Color(1,1,1,0.10),8)); ne.custom_minimum_size.y = 54; ne.text_changed.connect(func(t): if t.strip_edges() != "": G.s.name = t.strip_edges(); Net.push_info()); v.add_child(ne); v.add_child(UI.label("%s %d"%[G.t("level"),G.level()],26,true,UI.YEL)); var lv := G.level()-1; var a := 120.0*lv*lv; var b2 := 120.0*(lv+1)*(lv+1); v.add_child(UI.bar((G.s.xp-a)/(b2-a),UI.YEL,460,14))
	for q in [["dist","%.1f km"%G.s.km],["mdone",str(int(G.s.mdone))],["races",str(int(G.s.races))],["wins",str(int(G.s.wins))],["speed","%d %s"%[int(G.s.vmax),G.t("kmh")]],["cities","%d / 7"%G.s.cities.size()]]: var h := UI.hb(); h.add_child(UI.label(G.t(q[0]),22,false,Color(0.82,0.9,1))); h.add_child(UI.spacer()); h.add_child(UI.label(q[1],24,true)); v.add_child(h)
	row.add_child(p); var p2 := UI.panel(); p2.custom_minimum_size = Vector2(520,0); var w := UI.vb(10); p2.add_child(w); w.add_child(UI.label(G.t("ach"),26,true,UI.YEL)); for q in G.achievements(): var h := UI.hb(14); h.add_child(UI.Ico.new("trophy" if q[1] else "lock",42,UI.YEL if q[1] else Color(0.45,0.5,0.6))); h.add_child(UI.label(G.t(q[0]),23,q[1],Color.WHITE if q[1] else Color(0.65,0.7,0.8))); w.add_child(h)
	row.add_child(p2); UI.put(c,row,[0.5,0,0.5,0],[-530,100,530,500])
var stab := 0
func settings(ing := false) -> void:
	scr = "settings"; var c := frame(G.t("settings"),"gear",(func(): G.save(); pause()) if ing else (func(): G.save(); home()),0.6); var p := UI.panel(); var v := UI.vb(9); p.add_child(v); var W2 := 520.0
	var tb := UI.hb(12); tb.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(tb); for k in 3: tb.add_child(UI.btn(G.t(["t_drive","t_game","voice"][k]),UI.YEL if stab == k else Color(0.10,0.16,0.29),func(): stab = k; settings(ing),["car","gear","mic"][k],Vector2(250,46),20))
	var R := func(k: String) -> HBoxContainer: var h := UI.hb(16); var l := UI.label(G.t(k),20,true); l.custom_minimum_size.x = 270; h.add_child(l); v.add_child(h); return h
	var sl := func(k: String, a: float, b: float): var s := HSlider.new(); s.min_value = a; s.max_value = b; s.step = 0.05; s.value = G.s[k]; s.custom_minimum_size = Vector2(W2,34); s.size_flags_vertical = Control.SIZE_SHRINK_CENTER; s.value_changed.connect(func(x): G.s[k] = x; G.vol()); R.call(k).add_child(s)
	var op := func(k: String, n: Array, key: String): opts(R.call(k),n.map(func(q): return G.t(q)),int(G.s[key]),func(i): G.s[key] = (i == 1) if G.s[key] is bool else i; _applyset(key); settings(ing),n.size(),(W2-8.0*(n.size()-1))/n.size())
	match stab:
		0:
			op.call("control",["m_btn","m_whl","m_tilt","m_hyb"],"cm"); sl.call("sens",0.5,1.6)
			if int(G.s.cm) == 1: sl.call("wsize",0.7,1.4)
			if int(G.s.cm) >= 2: sl.call("tsens",0.4,2.2); op.call("tinv",["off","on"],"tinv"); R.call("calib").add_child(UI.btn(G.t("calib"),UI.BLU,func(): hud.calibrate(); toast(G.t("calib")+" ✓"),"check",Vector2(W2,46),19))
			op.call("autogas",["off","on"],"auto"); op.call("assist",["off","on"],"assist"); op.call("autoeng",["off","on"],"autoeng"); v.add_child(UI.btn(G.t("hudedit"),UI.GRN,func(): hudedit(ing),"gear",Vector2(806,50),21))
		1:
			opts(R.call("language"),["العربية","Français","English"],int(G.s.lang),func(i): G.s.lang = i; settings(ing),3,168); sl.call("music",0.0,1.0); sl.call("sfx",0.0,1.0); op.call("quality",["low","med","high"],"q"); op.call("tod",["t_auto","t_day","t_night"],"tod"); op.call("wx",["t_auto","w_sun","w_rain"],"wx"); op.call("hurtfx",["off","on"],"splat")
		2:
			opts(R.call("voice"),["v_off","v_ptt","v_open"].map(func(q): return G.t(q)),Voice.mode,func(i): Voice.set_mode(i); settings(ing),3,168); opts(R.call("chan"),["c_near","c_all","c_car"].map(func(q): return G.t(q)),Voice.chan,func(i): Voice.chan = i; settings(ing),3,168); var s := HSlider.new(); s.max_value = 2.0; s.step = 0.05; s.value = Voice.vol; s.custom_minimum_size = Vector2(W2,34); s.value_changed.connect(func(x): Voice.vol = x); R.call("vvol").add_child(s); var n := UI.label(G.t("online_note"),17,false,Color(0.75,0.82,0.95)); n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; n.custom_minimum_size.x = 800; v.add_child(n)
	UI.put(c,p,[0.5,0,0.5,0],[-440,92,440,540])
func _applyset(k: String) -> void:
	if k == "q": G.apply_q(); W.sun.shadow_enabled = int(G.s.q) > 0
	if k in ["tod","wx"] and P.sky: P.sky.reset(); P.sky.tick(0.0)
func hudedit(ing: bool) -> void: # drag any button, resize it, reset
	scr = "hudedit"; var c := clear(); hud.edit = true; hud.esel = ""; hud.visible = true; P.driving = true; var done := func(): hud.edit = false; hud.visible = ing; G.save(); settings(ing)
	var v := UI.vb(8); var l := UI.label(G.t("hudhint"),22,true); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.add_theme_constant_override("outline_size",8); l.add_theme_color_override("font_outline_color",Color(0,0,0,0.7)); v.add_child(l); var h := UI.hb(10); h.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_child(UI.btn("+",UI.BLU,func(): hud.resize(0.1),"",Vector2(70,54),30)); h.add_child(UI.btn("−",UI.BLU,func(): hud.resize(-0.1),"",Vector2(70,54),30)); h.add_child(UI.btn(G.t("resetb"),UI.RED,func(): G.s.hud = {},"reset",Vector2(210,54),20)); h.add_child(UI.btn(G.t("save"),UI.YEL,done,"check",Vector2(190,54),22)); v.add_child(h); UI.put(c,v,[0.5,0.30,0.5,0.30],[-320,0,320,110])
# ------------------------------------------------------------ phone, requests, talking to people
var ptab := 0
func phone() -> void:
	freeze(); _ingame = true; scr = "phone"; var c := frame(G.t("phone"),"phone",func(): _ingame = false; resume(),0.55); var p := UI.panel(Color(0.03,0.05,0.10,0.97),26,Color(0.5,0.6,0.8,0.5)); var v := UI.vb(9); p.add_child(v); var tb := UI.hb(8); tb.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(tb)
	for k in 3: tb.add_child(UI.btn(G.t(["contacts","places","voice"][k]),UI.YEL if ptab == k else Color(0.10,0.16,0.29),func(): ptab = k; phone(),["users","pin","mic"][k],Vector2(196,46),17,0.0))
	var sc := ScrollContainer.new(); sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; sc.size_flags_vertical = Control.SIZE_EXPAND_FILL; var w := UI.vb(8); w.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sc.add_child(w); v.add_child(sc); var B2 := func(t: String, col: Color, cb: Callable, ic := "") -> Button: return UI.btn(t,col,cb,ic,Vector2(196,44),15,0.0)
	if ptab == 0:
		var ids := Net.peers.keys().filter(func(i): return Net.peers[i].has("info"))
		if ids.is_empty(): var l := UI.label(G.t("nofriends"),19,false,Color(0.8,0.88,1)); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = 560; w.add_child(l)
		for id in ids:
			var d := 0.0; if P.remotes.has(id): d = P.remotes[id].tag.position.distance_to(P.me_pos())
			var h := UI.hb(10); h.add_child(UI.Ico.new("person",34,UI.GRN.lightened(0.3))); h.add_child(UI.label(str(Net.peers[id].info[0]),22,true)); h.add_child(UI.spacer()); h.add_child(UI.label("%d %s"%[int(d*W.scale_km),G.t("m")],18,false,Color(0.8,0.88,1))); w.add_child(h); var g := GridContainer.new(); g.columns = 3; g.add_theme_constant_override("h_separation",8); g.add_theme_constant_override("v_separation",8); w.add_child(g); var nm: String = Net.peers[id].info[0]; var snt := func(): toast(G.t("sent"))
			g.add_child(B2.call(G.t("invite"),UI.GRN,func(): P.asked[id] = Time.get_ticks_msec(); Net.send(id,"inv"); snt.call())); g.add_child(B2.call(G.t("askride"),UI.BLU,func(): P.asked[id] = Time.get_ticks_msec(); Net.send(id,"ask"); snt.call())); g.add_child(B2.call(G.t("showmap"),UI.PUR,func(): if P.remotes.has(id): P.go_to(P.remotes[id].tag.position,nm); _ingame = false; resume()))
			g.add_child(B2.call(G.t("shareloc"),UI.SLT,func(): Net.send(id,"dest",P.me_pos()); snt.call())); g.add_child(B2.call(G.t("sharedest"),UI.SLT,func(): if P.beacon.visible: Net.send(id,"dest",P.target); snt.call())); g.add_child(B2.call(G.t("unmute") if Voice.muted.has(id) else G.t("mute"),UI.RED,_mute.bind(id)))
		if Net.active: var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation",8); g.add_theme_constant_override("v_separation",8); w.add_child(g); for k in 4: g.add_child(UI.btn(G.t("q%d"%(k+1)),Color(0.16,0.12,0.34),func(): Net.say(k); toast(G.t("sent")),"chat",Vector2(298,44),16,0.0))
	elif ptab == 1:
		var me := P.me_pos(); var L: Array = W.dests().duplicate(); if W is GeoWorld: for q in W.places: if q[2] in ["fuel","pharm","hosp","mall","stadium","viewpoint","beach"] and (q[0] != "" or q[1] != ""): L.append([[q[0] if q[0] != "" else q[1],q[1] if q[1] != "" else q[0],q[1] if q[1] != "" else q[0]],Vector3(q[3],0,q[4])])
		L.sort_custom(func(a,b): return a[1].distance_squared_to(me) < b[1].distance_squared_to(me)); for d in L.slice(0,40): w.add_child(UI.btn("%s  ·  %.1f km"%[G.tr3(d[0]).left(38),d[1].distance_to(me)*W.scale_km/1000],Color(0.08,0.15,0.28),func(): P.go_to(d[1],G.tr3(d[0])); _ingame = false; resume(),"pin",Vector2(590,46),17,0.0))
	else:
		opts(w,["v_off","v_ptt","v_open"].map(func(q): return G.t(q)),Voice.mode,func(i): Voice.set_mode(i); phone(),3,192); opts(w,["c_near","c_all","c_car"].map(func(q): return G.t(q)),Voice.chan,func(i): Voice.chan = i; phone(),3,192); var l := UI.label(G.t("online_note"),17,false,Color(0.8,0.88,1)); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = 560; w.add_child(l)
	UI.put(c,p,[0.5,0,0.5,1],[-325,84,325,-14])
func ask(kind: String, id: int, t: String) -> void: # a friend's request, answered without stopping the game
	var p := UI.panel(Color(0.05,0.08,0.18,0.96),14,UI.GRN); var v := UI.vb(8); p.add_child(v); v.add_child(UI.label(t,21,true)); var h := UI.hb(10); v.add_child(h); G.snd("ring",0.5)
	h.add_child(UI.btn(G.t("accept"),UI.GRN,_yes.bind(p,kind,id),"check",Vector2(190,50),20)); h.add_child(UI.btn(G.t("refuse"),UI.RED,func(): p.queue_free(); P.asked.erase(id); Net.send(id,"no"),"x",Vector2(190,50),20)); UI.put(ui,p,[0.5,0,0.5,0],[-215,96,215,210]); await get_tree().create_timer(14.0).timeout; if is_instance_valid(p): p.queue_free()
func dialog(q: Dictionary) -> void: # five choices with a passer-by
	hud.blocked = true; hud.release(); q.st = "talk"; q.t = 25.0; var d: Vector3 = P.hp-q.p; d.y = 0; q.f = d.normalized(); P.hyaw = atan2(d.x,d.z); scr = "dialog"; var c := clear(); P.say(q,"greet",1.95); var v := UI.vb(8); var bye := func(): q.t = 2.0; clear(); scr = "game"; hud.release(); hud.blocked = false
	for e in [["dg_hi","wave",UI.BLU],["dg_dir","pin",UI.GRN],["dg_ride","seat",UI.YEL],["dg_joke","chat",UI.PUR],["dg_bye","x",UI.SLT]]: v.add_child(UI.btn(G.t(e[0]),e[2],_dlg.bind(e[0],q,bye),e[1],Vector2(330,50),20))
	UI.put(c,v,[1,0.5,1,0.5],[-370,-150,-40,150])
func _dlg(k: String, q: Dictionary, bye: Callable) -> void:
	q.t = 25.0
	match k:
		"dg_hi": q.like += 1; P.do_emote(2); P.say(q,"greet",1.95)
		"dg_dir": _way(q)
		"dg_joke": q.like += 1; P.say(q,"joke",1.95)
		"dg_ride": if hud.ask_ride(q): bye.call()
		"dg_bye": P.say(q,"bye",1.95); bye.call()
func _mute(id: int) -> void:
	if Voice.muted.has(id): Voice.muted.erase(id)
	else: Voice.muted[id] = true
	phone()
func _yes(p: Control, kind: String, id: int) -> void:
	p.queue_free(); if kind == "ride": P.accept(id)
	else: Net.send(id,"want")
func _way(q: Dictionary) -> void: # directions computed from the real road network
	var L: Array = W.dests().duplicate(); var me := P.me_pos(); L.sort_custom(func(a,b): return a[1].distance_squared_to(me) < b[1].distance_squared_to(me)); L = L.filter(func(x): return x[1].distance_to(me) > 250); if L.is_empty(): return
	var d: Array = L[randi()%mini(4,L.size())]; P.go_to(d[1],G.tr3(d[0])); P.route = W.route(me,P.target); var t := P.turn_hint(); var s: String = "روح طول" if t.is_empty() else ("دور على اليمين" if t[0] > 0 else "دور على اليسار")+" من بعد %d متر"%(int(t[1]/10)*10); P.speak(q,"%s؟ %s، ومن بعد %s"%[d[0][0],s,"تبع الطريق"],1.95)
func pause() -> void:
	freeze(); _ingame = true; scr = "pause"; var c := clear(); dim(c,0.55); var p := UI.panel(UI.PAN,18); var v := UI.vb(12); p.add_child(v); var l := UI.label(G.t("pause"),34,true,UI.YEL); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(l)
	for e in [["resume",UI.YEL,"play",func(): _ingame = false; resume()],["map",UI.GRN,"pin",citymap],["missions",UI.RED,"flag",func(): missions(true)],["resetcar",UI.BLU,"reset",func(): P.unstuck(); _ingame = false; resume()],["settings",UI.SLT,"gear",func(): settings(true)],["phone",UI.PUR,"phone",phone],["quit",Color(0.35,0.10,0.14),"x",func(): _ingame = false; P.clear_mission(); Net.leave(); G.save(); home()]]: v.add_child(UI.btn(G.t(e[0]),e[1],e[3],e[2],Vector2(400,50),21))
	UI.put(c,p,[0.5,0.5,0.5,0.5],[-216,-260,216,260]); p.grow_vertical = Control.GROW_DIRECTION_BOTH
# ------------------------------------------------------------ LAN multiplayer
func multi() -> void:
	scr = "multi"; Net.leave(); Net.search(); var c := frame(G.t("multi"),"users",func(): Net.stop_search(); home(),0.6); var row := UI.hb(20); var p := UI.panel(); p.custom_minimum_size = Vector2(480,420); var v := UI.vb(14); p.add_child(v); var t := UI.label(G.t("lan"),22,false,Color(0.85,0.92,1)); t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(t); v.add_child(UI.btn(G.t("host"),UI.PUR,func(): if Net.host(): play(); toast(G.t("youraddr")+": "+Net.ip()),"users",Vector2(440,66),27)); v.add_child(UI.label(G.t("ip"),19,false,Color(0.85,0.92,1)))
	var h := UI.hb(10); var ne := LineEdit.new(); ne.placeholder_text = "192.168.1.5"; ne.layout_direction = Control.LAYOUT_DIRECTION_LTR; ne.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER_DECIMAL; ne.custom_minimum_size = Vector2(260,54); ne.add_theme_font_size_override("font_size",24); ne.add_theme_stylebox_override("normal",UI.box(Color(1,1,1,0.10),8)); h.add_child(ne); h.add_child(UI.btn(G.t("join"),UI.BLU,func(): _join(ne.text.strip_edges()),"",Vector2(165,54),21)); v.add_child(h); v.add_child(UI.label(G.t("youraddr")+": "+Net.ip(),20,true,UI.YEL)); v.add_child(UI.spacer()); var nt := UI.label(G.t("online_note"),16,false,Color(0.7,0.76,0.88)); nt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(nt); row.add_child(p)
	var p2 := UI.panel(); p2.custom_minimum_size = Vector2(560,420); var w := UI.vb(10); p2.add_child(w); w.add_child(UI.label(G.t("rooms"),26,true,UI.YEL)); var list := UI.vb(10); w.add_child(list); row.add_child(p2); UI.put(c,row,[0.5,0,0.5,0],[-530,104,530,530]); var sig := "?"
	while is_instance_valid(list) and scr == "multi":
		var ns := str(Net.rooms.keys())+str(Net.rooms.values().map(func(r): return r.p)); if ns != sig:
			sig = ns; for n in list.get_children(): n.queue_free()
			if Net.rooms.is_empty(): list.add_child(UI.label(G.t("search"),20,false,Color(0.75,0.82,0.95)))
			for a in Net.rooms: var r: Dictionary = Net.rooms[a]; list.add_child(UI.btn("%s · %s · %d/8"%[r.n,G.tr3(G.REG[r.r].n),r.p],Color(0.10,0.16,0.32),func(): _join(a),"users",Vector2(520,58),20,0.0))
		await get_tree().create_timer(0.5).timeout
func _join(a: String) -> void:
	if not a.is_valid_ip_address() or not Net.join(a): toast(G.t("connfail")); return
	toast(G.t("loading")+"...")
func _notification(w: int) -> void:
	if w == NOTIFICATION_WM_GO_BACK_REQUEST and not busy:
		match scr:
			"game": pause()
			"pause","citymap","phone": _ingame = false; resume()
			"home": G.save(); get_tree().quit()
			"splash","result","loading","hudedit","dialog": pass
			_: pause() if _ingame else home()
	elif w == NOTIFICATION_APPLICATION_PAUSED and scr == "game": pause()
