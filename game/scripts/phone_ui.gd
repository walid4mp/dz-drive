class_name PhoneUI extends Node
# The phone in the player's hand: a home screen with apps, the small call window over the game, the ringing card and the banners. All data is in phone.gd.
var M; var app := "home"; var arg = null; var stack := []; var dev: Control; var scr: Control; var box: Control; var dyn := Callable(); var lay: CanvasLayer; var mini: Control; var bell: Control; var bans: VBoxContainer; var out := Callable(); var _re := false; var _t := 0.0; var draft := {}; var pick := {}; var digits := ""; var more := false; var tabs := {"phone":0,"set":0}; var kb := 0.0; var _tick := Callable()
const BG := Color(0.965,0.970,0.985); const INK := Color(0.09,0.11,0.16); const SUB := Color(0.42,0.46,0.54); const CARD := Color(1,1,1); const ACC := Color(0.05,0.47,0.36); const LINE := Color(0.88,0.90,0.94)
const WALLS := [[Color(0.02,0.36,0.30),Color(0.01,0.09,0.14)],[Color(0.95,0.56,0.24),Color(0.45,0.12,0.30)],[Color(0.13,0.42,0.86),Color(0.04,0.08,0.28)],[Color(0.42,0.20,0.72),Color(0.08,0.04,0.22)],[Color(0.80,0.62,0.40),Color(0.38,0.20,0.12)],[Color(0.16,0.18,0.23),Color(0.03,0.03,0.05)]]
func _init(m) -> void: M = m
func T(a: String, b: String, c: String) -> String: return [a,b,c][int(G.s.lang)]
func _ready() -> void:
	lay = CanvasLayer.new(); lay.layer = 8; add_child(lay); bans = UI.vb(6); bans.theme = UI.theme(); bans.mouse_filter = Control.MOUSE_FILTER_IGNORE; UI.put(lay_root(),bans,[0.5,0,0.5,0],[-250,74,250,300])
	Phone.changed.connect(redraw); Phone.changed.connect(_minis); Phone.rang.connect(func(_on): _bell()); Phone.note.connect(_banner)
var _root: Control
func lay_root() -> Control:
	if not _root: _root = Control.new(); _root.set_anchors_preset(Control.PRESET_FULL_RECT); _root.theme = UI.theme(); _root.mouse_filter = Control.MOUSE_FILTER_IGNORE; lay.add_child(_root)
	return _root
# ------------------------------------------------------------ pieces
class Face extends Control:
	var n := 0; var nm := ""; var h := ""; var me := false; var st := ""; var spk := false; var ic := ""; var col := Color(0.2,0.5,0.8)
	func _init(num: int, name: String, hh := "", s := 46.0) -> void: n = num; nm = name; h = hh; custom_minimum_size = Vector2(s,s); mouse_filter = MOUSE_FILTER_IGNORE; size_flags_vertical = SIZE_SHRINK_CENTER; me = num == Phone.num and num > 0
	func _draw() -> void:
		var r := minf(size.x,size.y)/2; var c := size/2; if spk: draw_circle(c,r,Color(0.10,0.80,0.40)); r -= 4.0
		var t: Texture2D = Phone.my_face() if me else Phone.face(h); if t and ic == "":
			var p := PackedVector2Array(); var u := PackedVector2Array(); for k in 40: var v := Vector2.from_angle(TAU*k/40); p.append(c+v*r); u.append(Vector2(0.5,0.5)+v*0.5)
			draw_polygon(p,PackedColorArray([Color.WHITE]),u,t)
		else:
			draw_circle(c,r,col if ic != "" else Color.from_hsv(fmod(n*0.61803,1.0),0.55,0.62)); if ic != "": UI.ico(self,ic,c,r*0.55,Color.WHITE)
			else: var f := UI.font(true); var s := nm.left(1).to_upper() if nm != "" else "?"; var z := int(r); draw_string(f,c+Vector2(-f.get_string_size(s,0,-1,z).x/2,z*0.36),s,HORIZONTAL_ALIGNMENT_LEFT,-1,z,Color.WHITE)
		if st != "": var q := c+Vector2(r*0.72,r*0.72); draw_circle(q,r*0.30,Color.WHITE); draw_circle(q,r*0.22,{"on":Color(0.10,0.72,0.32),"busy":Color(0.95,0.55,0.05),"dnd":Color(0.85,0.15,0.20)}.get(st,Color(0.6,0.63,0.7)))
func lab(par: Control, s: String, z := 17, bold := false, col := INK, wrap := false) -> Label:
	var l := UI.label(s,z,bold,col); if wrap: l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	else: l.clip_text = false; l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; par.add_child(l); return l
func num_lab(par: Control, s: String, z := 16, col := SUB, bold := false) -> Label: var l := lab(par,s,z,bold,col); l.text_direction = Control.TEXT_DIRECTION_LTR; return l
func fb(par: Control, t: String, c: Color, cb: Callable, ic := "", sz := Vector2(150,46), fs := 17, r := 14) -> Button: # flat, as on a real phone
	var b := Button.new(); b.custom_minimum_size = sz; b.focus_mode = Control.FOCUS_NONE; b.set_meta("t",t); var fc := INK if c.get_luminance() > 0.62 and c.a > 0.5 else Color.WHITE; for k in [["normal",c],["hover",c],["pressed",c.darkened(0.15)],["disabled",c]]: b.add_theme_stylebox_override(k[0],UI.box(k[1],r))
	var h := UI.hb(7); h.set_anchors_preset(Control.PRESET_FULL_RECT); h.alignment = BoxContainer.ALIGNMENT_CENTER; h.mouse_filter = Control.MOUSE_FILTER_IGNORE; if ic != "": var i := UI.Ico.new(ic,minf(sz.y*0.5,30),fc); i.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(i)
	if t != "": h.add_child(UI.label(t,fs,true,fc))
	b.add_child(h); b.pressed.connect(func(): G.snd("click"); cb.call()); par.add_child(b); return b
func ib(par: Control, ic: String, c: Color, cb: Callable, s := 46.0) -> Button: var b := fb(par,"",c,cb,ic,Vector2(s,s),16,int(s/2)); b.size_flags_vertical = Control.SIZE_SHRINK_CENTER; b.set_meta("ic",ic); return b
func card(par: Control, c := CARD, r := 16, m := 10) -> VBoxContainer: var p := PanelContainer.new(); var s := UI.box(c,r); s.set_content_margin_all(m); p.add_theme_stylebox_override("panel",s); p.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.size_flags_horizontal = Control.SIZE_EXPAND_FILL; par.add_child(p); var v := UI.vb(6); v.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_child(v); return v
func row(par: Control, f: Control, a: String, b: String, cb := Callable(), bold := true) -> HBoxContainer: # a line with a picture, two texts and room for buttons
	var p := PanelContainer.new(); var s := UI.box(CARD,14); s.set_content_margin_all(8); p.add_theme_stylebox_override("panel",s); p.size_flags_horizontal = Control.SIZE_EXPAND_FILL; par.add_child(p); if cb.is_valid(): var hit := Button.new(); hit.flat = true; hit.focus_mode = Control.FOCUS_NONE; hit.set_meta("t",a); hit.pressed.connect(func(): G.snd("click"); cb.call()); p.add_child(hit)
	p.mouse_filter = Control.MOUSE_FILTER_PASS; var h := UI.hb(10); h.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_child(h); if f: h.add_child(f)
	var v := UI.vb(0); v.mouse_filter = Control.MOUSE_FILTER_IGNORE; v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_child(v); lab(v,a,17,bold); if b != "": lab(v,b,14,false,SUB)
	return h
func icf(ic: String, c: Color, s := 46.0) -> Face: var f := Face.new(0,"","",s); f.ic = ic; f.col = c; return f
func cap(par: Control, t: String) -> void: lab(par,t,14,true,ACC)
func edit(par: Control, ph: String, k: String, n := 24, w := 200.0) -> LineEdit: # what was typed survives a redraw
	var e := LineEdit.new(); e.placeholder_text = ph; e.text = str(draft.get(k,"")); e.max_length = n; e.custom_minimum_size = Vector2(w,46); e.size_flags_horizontal = Control.SIZE_EXPAND_FILL; e.add_theme_font_size_override("font_size",18); e.add_theme_color_override("font_color",INK); e.add_theme_color_override("caret_color",ACC); e.add_theme_color_override("font_placeholder_color",Color(0.55,0.58,0.65)); var s := UI.box(CARD,14,0,LINE,2); e.add_theme_stylebox_override("normal",s); e.add_theme_stylebox_override("focus",UI.box(CARD,14,0,ACC,2)); e.text_changed.connect(func(t): draft[k] = t); par.add_child(e); return e
func seg(par: Control, names: Array, cur: int, cb: Callable) -> void:
	var h := UI.hb(6); par.add_child(h); for k in names.size(): var b := fb(h,str(names[k]),ACC if k == cur else Color(0.88,0.91,0.95),func(): cb.call(k),"",Vector2(60,40),15,12); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
func flip(par: Control, t: String, sub: String, v: bool, cb: Callable) -> void: var h := row(par,null,t,sub,func(): cb.call(not v),false); var b := fb(h,T("نعم","Oui","On") if v else T("لا","Non","Off"),ACC if v else Color(0.84,0.87,0.92),func(): cb.call(not v),"",Vector2(58,36),14,18); b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
func ago(t: int) -> String:
	var z := int(Time.get_time_zone_from_system().bias)*60; var d := Time.get_datetime_dict_from_unix_time(t+z); var n := Time.get_datetime_dict_from_unix_time(int(Time.get_unix_time_from_system())+z); return "%02d:%02d"%[d.hour,d.minute] if d.day == n.day and d.month == n.month else "%02d/%02d %02d:%02d"%[d.day,d.month,d.hour,d.minute]
func dur(s: int) -> String: return "%d:%02d:%02d"%[s/3600,s/60%60,s%60] if s >= 3600 else "%02d:%02d"%[s/60,s%60]
# ------------------------------------------------------------ opening, closing, moving between apps
func ingame() -> bool: return M.scr == "game" or M._ingame
func open(a := "home", x = null) -> void:
	if M.scr == "phone" and is_instance_valid(dev): go(a,x); return
	if not M.scr in ["game","home","pause","multi"]: return
	var g: bool = ingame(); M.freeze(); M._ingame = g; M.scr = "phone"; out = (func(): M._ingame = false; M.resume()) if g else M.home; var c: Control = M.clear(); M.dim(c,0.42); stack = []; draft = {}; pick = {}; more = false
	var shut := Button.new(); shut.flat = true; shut.focus_mode = Control.FOCUS_NONE; UI.put(c,shut,[0,0,1,1],[0,0,0,0]); shut.pressed.connect(close)
	dev = Panel.new(); var s := UI.box(Color(0.03,0.03,0.045),46,0,Color(0.36,0.38,0.43),3); s.shadow_color = Color(0,0,0,0.5); s.shadow_size = 18; dev.add_theme_stylebox_override("panel",s); UI.put(c,dev,[0.5,0,0.5,0],[-201,4,201,716]); kb = 0.0
	dev.modulate.a = 0.0; dev.pivot_offset = Vector2(201,356); dev.scale = Vector2(0.94,0.94); var w: Tween = dev.create_tween().set_parallel(); w.tween_property(dev,"modulate:a",1.0,0.14); w.tween_property(dev,"scale",Vector2.ONE,0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	app = a; arg = x; page()
func close() -> void: if M.scr == "phone": dyn = Callable(); dev = null; out.call()
func go(a: String, x = null) -> void: stack.append([app,arg]); app = a; arg = x; more = false; page()
func back() -> void:
	more = false; if stack.size() > 0: var q: Array = stack.pop_back(); app = q[0]; arg = q[1]; page()
	elif app != "home": app = "home"; arg = null; page()
	else: close()
func home() -> void: stack = []; app = "home"; arg = null; page()
func page() -> void:
	if not is_instance_valid(dev): return
	if scr and is_instance_valid(scr): scr.queue_free()
	dyn = Callable(); _tick = Callable(); scr = Panel.new(); scr.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW; var dark := app in ["home","call"]; scr.add_theme_stylebox_override("panel",UI.box(Color.WHITE if dark else BG,38)); scr.layout_direction = M.dirn(); UI.put(dev,scr,[0,0,1,1],[10,10,-10,-10])
	if dark: _wall(scr,app == "call")
	var fc := Color.WHITE if dark else INK; var bar := UI.hb(7); bar.layout_direction = Control.LAYOUT_DIRECTION_LTR; bar.mouse_filter = Control.MOUSE_FILTER_IGNORE; UI.put(scr,bar,[0,0,1,0],[26,7,-24,29]); var tl := UI.label("",15,true,fc); tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL; bar.add_child(tl); bar.add_child(UI.label("" if not Phone.d.set.dnd else "DND",12,true,Color(0.95,0.35,0.35))); var sg := Sig.new(); sg.c = fc; bar.add_child(sg); tl.text = Time.get_time_string_from_system().left(5); tl.name = "clk"
	var nav := UI.hb(0); nav.layout_direction = Control.LAYOUT_DIRECTION_LTR; nav.alignment = BoxContainer.ALIGNMENT_CENTER; UI.put(scr,nav,[0,1,1,1],[30,-44,-30,-2]); for e in [["left",back],["circle",home],["x",close]]:
		var b := Button.new(); b.flat = true; b.focus_mode = Control.FOCUS_NONE; b.custom_minimum_size = Vector2(107,42); b.set_meta("ic","nav_"+str(e[0])); b.pressed.connect(func(): G.snd("click"); e[1].call()); nav.add_child(b); var i := UI.Ico.new("" if e[0] == "circle" else e[0],18,fc); if e[0] == "circle": i.draw.connect(func(): i.draw_arc(i.size/2,8,0,TAU,24,fc,2.5,true))
		i.position = Vector2(44,10); i.size = Vector2(18,18); b.add_child(i)
	var v := UI.vb(8); v.mouse_filter = Control.MOUSE_FILTER_IGNORE; UI.put(scr,v,[0,0,1,1],[14,34,-14,-48]); call("p_"+app,v); if dyn.is_valid(): dyn.call()
	if app != "home": v.modulate.a = 0.0; v.create_tween().tween_property(v,"modulate:a",1.0,0.13)
class Sig extends Control: # four bars: is the phone connected
	var c := Color.WHITE
	func _init() -> void: custom_minimum_size = Vector2(24,16); size_flags_vertical = SIZE_SHRINK_CENTER; mouse_filter = MOUSE_FILTER_IGNORE
	func _process(_d: float) -> void: queue_redraw()
	func _draw() -> void: for k in 4: draw_rect(Rect2(k*6,12-k*3,4,4+k*3),c if Phone.up else Color(c,0.28 if (Time.get_ticks_msec()/300)%4 != k else 0.8))
func _wall(par: Control, dark := false) -> void:
	var t: Texture2D = Phone.picture(str(Phone.d.wallf)) if str(Phone.d.wallf) != "" else null; var r := TextureRect.new(); r.mouse_filter = Control.MOUSE_FILTER_IGNORE; r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	if t: r.texture = t; r.modulate = Color(0.45,0.45,0.5) if dark else Color(0.86,0.86,0.9)
	else: var g := GradientTexture2D.new(); var q := Gradient.new(); var w: Array = WALLS[clampi(int(Phone.d.wall),0,WALLS.size()-1)]; q.set_color(0,w[0].darkened(0.45) if dark else w[0]); q.set_color(1,w[1]); g.gradient = q; g.fill_from = Vector2(0.2,0); g.fill_to = Vector2(0.7,1); r.texture = g; r.stretch_mode = TextureRect.STRETCH_SCALE
	UI.put(par,r,[0,0,1,1],[0,0,0,0])
func head(v: Control, t: String) -> HBoxContainer: var h := UI.hb(8); h.custom_minimum_size.y = 46; v.add_child(h); ib(h,"right" if G.rtl() else "left",Color(0.90,0.92,0.96),back,42); lab(h,t,22,true); return h
func scroll(v: Control) -> VBoxContainer: # the part that is drawn again when something changes
	var s := ScrollContainer.new(); s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; s.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER; s.size_flags_vertical = Control.SIZE_EXPAND_FILL; v.add_child(s); var w := UI.vb(7); w.size_flags_horizontal = Control.SIZE_EXPAND_FILL; s.add_child(w); box = w; return w
func live(v: Control, f: Callable) -> void: var w := scroll(v); dyn = func(): f.call(w)
func redraw() -> void:
	if _re or M.scr != "phone" or not is_instance_valid(dev): return
	_re = true; await get_tree().process_frame; _re = false; if M.scr != "phone" or not is_instance_valid(dev) or not dyn.is_valid(): return
	if app == "call" and not Phone.incall(): back(); return
	if is_instance_valid(box): for n in box.get_children(): box.remove_child(n); n.queue_free()
	dyn.call()
func _process(dt: float) -> void:
	_t += dt; if _t > 0.25: _t = 0.0; _mini_tick(); if M.scr == "phone" and is_instance_valid(scr): var c := scr.find_child("clk",true,false) as Label; if c: c.text = Time.get_time_string_from_system().left(5)
	if M.scr != "phone" or not is_instance_valid(dev): return
	if _tick.is_valid(): _tick.call()
	var e := get_viewport().gui_get_focus_owner() as LineEdit; var k := DisplayServer.virtual_keyboard_get_height()*720.0/maxf(1,DisplayServer.window_get_size().y) if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD) else 0.0
	var want := maxf(0.0,e.get_global_rect().end.y+kb+10-(720-k)) if e and k > 0 and dev.is_ancestor_of(e) else 0.0; if absf(want-kb) > 0.5: var n := lerpf(kb,want,minf(1,dt*14)); dev.offset_top -= n-kb; dev.offset_bottom -= n-kb; kb = n
# ------------------------------------------------------------ home screen
func apps() -> Array:
	return [["phone","call",Color(0.10,0.66,0.32),T("الهاتف","Téléphone","Phone"),Phone.missed()],["contacts","person",Color(0.16,0.45,0.88),T("جهات الاتصال","Contacts","Contacts"),Phone.d.asks.size()],["messages","chat",Color(0.13,0.62,0.86),T("الرسائل","Messages","Messages"),Phone.unread()],["groups","users",Color(0.05,0.55,0.50),T("مكالمة جماعية","Groupes","Group calls"),Phone.d.ginv.size()],
	["social","star",Color(0.84,0.22,0.44),T("المجتمع","Social","Social"),0],["maps","pin",Color(0.90,0.36,0.20),T("الخرائط","Cartes","Maps"),0],["garage","car",Color(0.24,0.28,0.36),T("المرآب","Garage","Garage"),0],["missions","flag",Color(0.55,0.26,0.80),T("المهام","Missions","Missions"),0],["books","school",Color(0.137,0.251,0.612),T("مكتبتي","Mes livres","My books"),0],["wallet","coin",Color(0.98,0.93,0.78),T("المحفظة","Portefeuille","Wallet"),0],["camera","cam",Color(0.10,0.12,0.17),T("الكاميرا","Appareil photo","Camera"),0],["notes","horn",Color(0.95,0.62,0.10),T("الإشعارات","Notifications","Notifications"),0],["settings","gear",Color(0.45,0.50,0.58),T("الإعدادات","Réglages","Settings"),0]]
func p_home(v: Control) -> void:
	box = UI.vb(6); box.size_flags_vertical = Control.SIZE_EXPAND_FILL; box.mouse_filter = Control.MOUSE_FILTER_IGNORE; v.add_child(box); var w := box; dyn = func():
		var W2 := Color(1,1,1,0.85); var cl := lab(w,Time.get_time_string_from_system().left(5),52,true,Color.WHITE); cl.name = "clk"; cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; cl.text_direction = Control.TEXT_DIRECTION_LTR; var dd := Time.get_date_dict_from_system(); var wd: Array = [["الأحد","Dimanche","Sunday"],["الإثنين","Lundi","Monday"],["الثلاثاء","Mardi","Tuesday"],["الأربعاء","Mercredi","Wednesday"],["الخميس","Jeudi","Thursday"],["الجمعة","Vendredi","Friday"],["السبت","Samedi","Saturday"]][dd.weekday]; var mo: Array = [["جانفي","janvier","January"],["فيفري","février","February"],["مارس","mars","March"],["أفريل","avril","April"],["ماي","mai","May"],["جوان","juin","June"],["جويلية","juillet","July"],["أوت","août","August"],["سبتمبر","septembre","September"],["أكتوبر","octobre","October"],["نوفمبر","novembre","November"],["ديسمبر","décembre","December"]][dd.month-1]
		var dl := lab(w,"%s %d %s"%[G.tr3(wd),dd.day,G.tr3(mo)],18,false,W2); dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; var nc := card(w,Color(1,1,1,0.16),18,9); var h := UI.hb(9); h.mouse_filter = Control.MOUSE_FILTER_IGNORE; nc.add_child(h); h.add_child(Face.new(Phone.num,str(G.s.name),"",44)); var q := UI.vb(0); q.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(q); num_lab(q,Phone.fmt(Phone.num) if Phone.num else "---------",20,Color.WHITE,true).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT; lab(q,Phone.state_text() if not Phone.up else str(G.s.name)+"  ·  "+my_state(),14,false,W2,not Phone.up)
		if Phone.incall(): fb(w,T("العودة إلى المكالمة","Retour à l'appel","Back to the call"),Color(0.08,0.66,0.32),func(): go("call"),"call",Vector2(200,46),17,18)
		w.add_child(UI.spacer()); var g := GridContainer.new(); g.columns = 4; g.add_theme_constant_override("h_separation",2); g.add_theme_constant_override("v_separation",-3); w.add_child(g); for a in apps():
			var b := Button.new(); b.flat = true; b.focus_mode = Control.FOCUS_NONE; b.custom_minimum_size = Vector2(87,92); b.set_meta("app",a[0]); b.pressed.connect(func(): G.snd("click"); go(a[0])); g.add_child(b); var pn := Panel.new(); var sb := UI.box(a[2],19); sb.shadow_color = Color(0,0,0,0.25); sb.shadow_size = 4; pn.add_theme_stylebox_override("panel",sb); pn.mouse_filter = Control.MOUSE_FILTER_IGNORE; pn.position = Vector2(12,2); pn.size = Vector2(62,62); b.add_child(pn); var i := UI.Ico.new(a[1],38,Color.WHITE); i.position = Vector2(12,12); i.size = Vector2(38,38); pn.add_child(i)
			var l := UI.label(a[3],13,true,Color.WHITE); l.position = Vector2(-4,66); l.size = Vector2(95,24); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.clip_text = true; l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS; b.add_child(l)
			if int(a[4]) > 0: var bd := Panel.new(); bd.add_theme_stylebox_override("panel",UI.box(Color(0.90,0.14,0.18),12)); bd.position = Vector2(56,-3); bd.size = Vector2(24,24); bd.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(bd); var bl := UI.label(str(mini(99,int(a[4]))),14,true); bl.set_anchors_preset(Control.PRESET_FULL_RECT); bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; bd.add_child(bl)
func my_state() -> String: return T("عدم الإزعاج","Ne pas déranger","Do not disturb") if Phone.d.set.dnd else T("مشغول","Occupé","Busy") if Phone.d.set.busy or Phone.incall() else T("متاح","Disponible","Available")
func st_text(n: int) -> String: return {"on":T("متاح","Disponible","Available"),"busy":T("مشغول","Occupé","Busy"),"dnd":T("عدم الإزعاج","Ne pas déranger","Do not disturb")}.get(Phone.pres.get(str(n),{}).get("s","off"),T("غير متصل","Hors ligne","Offline"))
func who(n: int, nm := "", s := 46.0) -> Face: var p: Dictionary = Phone.pres.get(str(n),{}); var f := Face.new(n,Phone.name_of(n,nm),str(p.get("h","")),s); f.st = str(p.get("s","off")); return f
# ------------------------------------------------------------ phone
func p_phone(v: Control) -> void:
	head(v,T("الهاتف","Téléphone","Phone")); seg(v,[T("لوحة الأرقام","Clavier","Keypad"),T("السجل","Journal","Recent")],tabs.phone,func(k): tabs.phone = k; page())
	if tabs.phone == 1:
		for e in Phone.d.log: e.erase("new")
		Phone.save(); live(v,_recent); return
	v.add_child(UI.spacer()); var l := num_lab(v,"",34,INK,true); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.custom_minimum_size.y = 48; var nm := lab(v,"",16,false,SUB); nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; var show := func(): l.text = digits.left(3)+("-" if digits.length() > 3 else "")+digits.substr(3,3)+("-" if digits.length() > 6 else "")+digits.substr(6); nm.text = str(Phone.d.con[digits].n) if Phone.d.con.has(digits) else T("رقم داخل اللعبة من 9 أرقام","Numéro du jeu à 9 chiffres","A 9-digit number of the game")
	show.call(); var g := GridContainer.new(); g.columns = 3; g.layout_direction = Control.LAYOUT_DIRECTION_LTR; g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; g.add_theme_constant_override("h_separation",14); g.add_theme_constant_override("v_separation",9); v.add_child(g)
	for k in ["1","2","3","4","5","6","7","8","9","+","0","<"]: fb(g,{"+":"","<":""}.get(k,k),Color(0.90,0.93,0.97),func(): _digit(k,show),{"+":"plus","<":"left"}.get(k,""),Vector2(88,64),28,32)
	fb(v,T("اتصال","Appeler","Call"),Color(0.08,0.64,0.30),func():
		if digits.length() != 9: M.toast(T("الرقم من 9 أرقام","Le numéro a 9 chiffres","The number has 9 digits"))
		else: Phone.dial([digits.to_int()]),"call",Vector2(220,58),21,29).size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(UI.spacer())
func _digit(k: String, show: Callable) -> void:
	if k == "+":
		if digits.length() == 9: go("person",digits.to_int())
		return
	digits = digits.left(-1) if k == "<" else (digits+k).left(9); show.call()
func _recent(w: Control) -> void:
	if Phone.d.log.is_empty(): lab(w,T("لا مكالمات بعد","Aucun appel","No calls yet"),17,false,SUB)
	for e in Phone.d.log:
		var n := int(e.num); var k := int(e.k); var bad: bool = k == 2 or e.has("why"); var nm: String = str(e.title) if e.grp and str(e.title) != "" else Phone.name_of(n,str(e.n)) if n else T("مكالمة جماعية","Appel de groupe","Group call"); var s: String = [T("واردة","Entrant","Incoming"),T("صادرة","Sortant","Outgoing"),T("فائتة","Manqué","Missed")][k]+(T(" جماعية"," de groupe"," group") if e.grp else "")+"  ·  "+ago(int(e.at))+("  ·  "+dur(int(e.sec)) if int(e.sec) > 0 else "")
		var h := row(w,icf("users" if e.grp else ["down","up","x"][k],Color(0.84,0.20,0.22) if bad else Color(0.10,0.60,0.34) if k == 0 else Color(0.16,0.45,0.88),42),nm,s,(func(): go("person",n)) if n else Callable()); if n or str(e.g) != "": ib(h,"call",Color(0.86,0.95,0.89),func(): Phone.dial([] if str(e.g) != "" else [n],"",str(e.g)),42)
	if Phone.d.log.size() > 0: fb(w,T("مسح السجل","Effacer le journal","Clear the list"),Color(0.90,0.92,0.96),func(): Phone.d.log = []; Phone.save(); redraw(),"x",Vector2(200,42),15)
# ------------------------------------------------------------ contacts
func p_contacts(v: Control) -> void:
	var h := head(v,T("جهات الاتصال","Contacts","Contacts")); ib(h,"reset",Color(0.90,0.92,0.96),func(): Phone.look(Phone.d.con.keys()),42); var h2 := UI.hb(6); v.add_child(h2); var e := edit(h2,T("رقم أو اسم لاعب","Numéro ou nom","Number or player name"),"find"); var find := func(_t := ""): if e.text.strip_edges().length() > 1: Phone.found = []; draft.asked = e.text; Phone.send({"t":"fi","q":e.text}); e.release_focus()
	e.text_submitted.connect(find); ib(h2,"search",ACC,find,46).set_meta("t","find"); Phone.look(Phone.d.con.keys()); live(v,_contacts)
func _contacts(w: Control) -> void:
	if draft.has("asked"):
		cap(w,T("نتيجة البحث","Résultat","Search result")); if Phone.found.is_empty(): lab(w,T("لا أحد بهذا الاسم متصل الآن. جرّب رقمه.","Personne de ce nom en ligne. Essayez son numéro.","Nobody of that name is online. Try the number."),15,false,SUB,true)
		for x in Phone.found: var n := int(x.num); if n != Phone.num: var h := row(w,Face.new(n,Phone.name_of(n,str(x.name)),str(x.h),44),Phone.name_of(n,str(x.name)),Phone.fmt(n),func(): go("person",n)); if not Phone.d.con.has(str(n)): ib(h,"plus",Color(0.86,0.95,0.89),func(): Phone.befriend(n,str(x.name)),42)
	for x in Phone.d.asks: var n := int(x.num); var h := row(w,Face.new(n,str(x.n),"",44),str(x.n),T("طلب صداقة  ","Demande d'ami  ","Friend request  ")+Phone.fmt(n)); ib(h,"check",Color(0.08,0.64,0.30),func(): Phone.accept(n,str(x.n),true),40); ib(h,"x",Color(0.84,0.20,0.22),func(): Phone.accept(n,str(x.n),false),40)
	var L: Array = Phone.d.con.keys(); var rank := func(k) -> int: return ["on","busy","dnd","off"].find(str(Phone.pres.get(k,{}).get("s","off")))
	L.sort_custom(func(a,b): return str(Phone.d.con[a].n).naturalnocasecmp_to(str(Phone.d.con[b].n)) < 0 if rank.call(a) == rank.call(b) else rank.call(a) < rank.call(b)); if L.is_empty(): lab(w,T("أضف أصدقاءك برقم هاتفهم داخل اللعبة. رقمك هو ","Ajoutez vos amis avec leur numéro du jeu. Le vôtre : ","Add friends by their number in the game. Yours is ")+Phone.fmt(Phone.num),16,false,SUB,true)
	for k in L: var n := int(k); var h := row(w,who(n),str(Phone.d.con[k].n),st_text(n)+(T("  ·  صديق","  ·  Ami","  ·  Friend") if Phone.d.con[k].fr else ""),func(): go("person",n)); ib(h,"chat",Color(0.88,0.93,0.99),func(): go("chat",k),42); ib(h,"call",Color(0.86,0.95,0.89),func(): Phone.dial([n]),42)
func p_person(v: Control) -> void: head(v,""); Phone.tell(int(arg)); live(v,_person)
func _person(w: Control) -> void:
	var n := int(arg); var k := str(n); var c: Dictionary = Phone.d.con.get(k,{}); var given := str(Phone.pres.get(k,{}).get("name","")); if given == "": for x in Phone.d.log+Phone.found: if int(x.num) == n: given = str(x.get("n",x.get("name",""))); break
	var nm := Phone.name_of(n,given); var f := who(n,nm,104); f.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; w.add_child(f); for q in [[nm,26,INK],[st_text(n),16,SUB]]: lab(w,q[0],q[1],q[1] > 20,q[2]).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	num_lab(w,Phone.fmt(n),20,INK,true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; var h := UI.hb(8); w.add_child(h); for e in [["call",T("اتصال","Appeler","Call"),Color(0.08,0.64,0.30),func(): Phone.dial([n])],["chat",T("رسالة","Message","Message"),Color(0.16,0.45,0.88),func(): go("chat",k)]]: fb(h,e[1],e[2],e[3],e[0],Vector2(150,52)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if Phone.incall(): fb(w,T("أضف إلى المكالمة الحالية","Ajouter à l'appel","Add to this call"),ACC,func(): Phone.send({"t":"add","num":n}),"plus",Vector2(200,48))
	if draft.get("nickof","") != k: draft.nickof = k; draft.nick = str(c.get("n",""))
	if not c.is_empty(): var h3 := UI.hb(6); w.add_child(h3); var e2 := edit(h3,T("الاسم عندك","Nom","Name"),"nick",20); ib(h3,"check",ACC,func(): Phone.add(n,e2.text); M.toast(T("حُفظ","Enregistré","Saved")),46)
	else: fb(w,T("إضافة وطلب صداقة","Ajouter en ami","Add as a friend"),ACC,func(): Phone.befriend(n,given),"plus",Vector2(200,48))
	if not c.is_empty() and not c.fr: fb(w,T("إرسال طلب صداقة","Demander en ami","Send a friend request"),Color(0.86,0.95,0.89),func(): Phone.befriend(n,str(c.n)),"star",Vector2(200,46))
	var bl: bool = Phone.d.block.has(k); fb(w,T("إلغاء الحظر","Débloquer","Unblock") if bl else T("حظر: لا اتصال ولا رسائل","Bloquer : ni appels ni messages","Block: no calls, no messages"),Color(0.90,0.92,0.96) if bl else Color(0.99,0.90,0.90),func(): Phone.block(n,nm,not bl),"lock",Vector2(200,46),16); cap(w,T("إبلاغ عن إساءة","Signaler","Report abuse")); var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation",6); g.add_theme_constant_override("v_separation",6); w.add_child(g)
	for r in [["insult",T("شتائم","Insultes","Insults")],["threat",T("تهديد","Menaces","Threats")],["spam",T("إزعاج","Harcèlement","Spam")],["other",T("شيء آخر","Autre","Other")]]: fb(g,r[1],Color(0.93,0.94,0.97),func(): Phone.report(n,r[0]),"",Vector2(168,40),15)
	if not c.is_empty(): fb(w,T("حذف جهة الاتصال","Supprimer le contact","Delete contact"),Color(0.93,0.94,0.97),func(): Phone.forget(n); back(),"x",Vector2(200,42),15)
# ------------------------------------------------------------ messages
func p_messages(v: Control) -> void: var h := head(v,T("الرسائل","Messages","Messages")); ib(h,"plus",ACC,func(): go("contacts"),42); live(v,_messages)
func _messages(w: Control) -> void:
	var L: Array = Phone.d.chats.keys().filter(func(k): return not Phone.d.chats[k].m.is_empty() or str(k).begins_with("g") and Phone.d.grps.has(str(k).substr(1))); L.sort_custom(func(a,b): return int(Phone.d.chats[a].at) > int(Phone.d.chats[b].at)); if L.is_empty(): lab(w,T("لا رسائل. افتح جهة اتصال واكتب لها.","Aucun message. Ouvrez un contact.","No messages. Open a contact and write."),16,false,SUB,true)
	for k in L: var c: Dictionary = Phone.d.chats[k]; var gr := str(k).begins_with("g"); var h := row(w,icf("users",ACC) if gr else who(int(k),str(c.get("n",""))),Phone.title(k),(ago(int(c.at))+"  ·  "+Phone.preview(c.m[-1])) if c.m.size() > 0 else T("مجموعة جديدة","Nouveau groupe","New group"),func(): go("chat",k)); if int(c.un) > 0: ib(h,"",Color(0.90,0.14,0.18),func(): go("chat",k),30).add_child(_mid(str(int(c.un))))
func _mid(t: String) -> Label: var l := UI.label(t,15,true); l.set_anchors_preset(Control.PRESET_FULL_RECT); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; return l
func p_chat(v: Control) -> void:
	var k := str(arg); var gr := k.begins_with("g"); var h := head(v,Phone.title(k)); if gr: ib(h,"users",Color(0.90,0.92,0.96),func(): go("group",k.substr(1)),42)
	else: ib(h,"person",Color(0.90,0.92,0.96),func(): go("person",int(k)),42)
	ib(h,"call",Color(0.08,0.64,0.30),func(): Phone.dial([] if gr else [int(k)],"",k.substr(1) if gr else ""),42); var w := scroll(v); var sc: ScrollContainer = w.get_parent(); dyn = func(): _chat(w,k); await get_tree().process_frame; if is_instance_valid(sc): sc.scroll_vertical = 1 << 20
	if more:
		var g := GridContainer.new(); g.columns = 3; g.add_theme_constant_override("h_separation",6); g.add_theme_constant_override("v_separation",6); v.add_child(g); for e in [["cam",T("صورة","Photo","Photo"),func(): go("camera",k)],["pin",T("موقعي","Ma position","My location"),func(): _loc(k)],["flag",T("لقاء","Rendez-vous","Meet"),func(): go("meet",k)],["call",T("دعوة للمكالمة","Inviter à l'appel","Invite to call"),func(): _callinv(k)],["x",T("حذف المحادثة","Effacer","Delete chat"),func(): Phone.wipe(k); back()]]: fb(g,e[1],Color(0.90,0.93,0.97),e[2],e[0],Vector2(110,44),13)
	var h2 := UI.hb(6); v.add_child(h2); ib(h2,"minus" if more else "plus",Color(0.88,0.91,0.95),func(): more = not more; page(),46); var e2 := edit(h2,T("اكتب رسالة","Message","Message"),"c"+k,500); var snd := func(_t := ""): var t := e2.text.strip_edges(); if t != "": e2.text = ""; draft.erase("c"+k); Phone.say(k,"txt",t)
	e2.text_submitted.connect(snd); ib(h2,"left" if G.rtl() else "right",ACC,snd,46).set_meta("t","send")
func _chat(w: Control, k: String) -> void:
	Phone.seen(k); var c: Dictionary = Phone.d.chats.get(k,{"m":[]}); var gr := k.begins_with("g"); if gr and not Phone.d.grps.has(k.substr(1)): lab(w,T("لم تعد في هذه المجموعة","Vous n'êtes plus dans ce groupe","You are no longer in this group"),15,false,SUB,true)
	for m in c.m:
		var h := UI.hb(0); w.add_child(h); if m.me: h.add_child(UI.spacer())
		var p := PanelContainer.new(); var s := UI.box(Color(0.82,0.94,0.87) if m.me else CARD,14); s.set_content_margin_all(9); p.add_theme_stylebox_override("panel",s); p.mouse_filter = Control.MOUSE_FILTER_IGNORE; h.add_child(p); if not m.me: h.add_child(UI.spacer())
		var v := UI.vb(3); p.add_child(v); if gr and not m.me: lab(v,Phone.name_of(int(m.num),str(m.n)),13,true,ACC)
		match str(m.k):
			"txt": var t := str(m.b); var l := lab(v,t,17,false,INK,true); l.custom_minimum_size.x = clampf(UI.font(false).get_string_size(t,0,-1,17).x+4,40,250)
			"img": var x := TextureRect.new(); x.texture = Phone.picture(str(m.f)); x.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; x.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; x.custom_minimum_size = Vector2(250,142); v.add_child(x)
			"loc","meet":
				lab(v,(T("نلتقي في ","Rendez-vous : ","Meet at ") if m.k == "meet" else "")+str(m.b.n),17,true,INK,true).custom_minimum_size.x = 236; var rg := clampi(int(m.b.r),0,G.REG.size()-1); lab(v,G.tr3(G.REG[rg].n)+("  ·  "+str(m.b.at) if str(m.b.get("at","")) != "" else ""),14,false,SUB); fb(v,T("اذهب إليه","Y aller","Go there"),ACC,func(): _goto(m.b),"pin",Vector2(236,42),15)
			"call": lab(v,T("دعوة إلى مكالمة ","Invitation à l'appel ","Invitation to the call ")+str(m.b.n if m.b is Dictionary else ""),17,true,INK,true).custom_minimum_size.x = 220; if not m.me: fb(v,T("انضم","Rejoindre","Join"),Color(0.08,0.64,0.30),func(): Phone.join(str(m.b.id)),"call",Vector2(220,42),15)
		var st: String = "" if not m.me else {-1:T("  لم تُرسل","  non envoyé","  not sent"),0:"  ...",1:"  ✓",2:"  ✓✓",3:T("  قُرئت","  lu","  read")}.get(int(m.s),""); lab(v,ago(int(m.at))+st,12,int(m.s) == 3 and m.me,Color(0.80,0.18,0.20) if int(m.s) < 0 else ACC if int(m.s) == 3 and m.me else SUB)
func here() -> Dictionary: # where I am, with the name of the nearest place
	var p: Vector3 = M.P.me_pos(); var n := G.tr3(G.REG[G.region].n); var b := 1e9; for q in M.W.dests(): var e: float = q[1].distance_to(p); if e < b and e < 1500: b = e; n = G.tr3(q[0])
	return {"r":G.region,"x":p.x,"y":p.y,"z":p.z,"n":n.left(48),"at":""}
func _loc(k: String) -> void: more = false; Phone.say(k,"loc",here()); page()
func _callinv(k: String) -> void:
	more = false; if not Phone.incall(): M.toast(T("ابدأ مكالمة أولا","Commencez un appel d'abord","Start a call first"))
	else: Phone.say(k,"call",{"n":str(Phone.call.name)})
	page()
func _goto(b: Dictionary) -> void:
	var r := clampi(int(b.r),0,G.REG.size()-1); if r != G.region: Phone.note.emit("res",T("هذا المكان في ","Ce lieu est à ","That place is in ")+G.tr3(G.REG[r].n)+T(". انتقل إليها من خريطة الجزائر",". Allez-y par la carte d'Algérie",". Travel there from the map of Algeria"),{}); return
	if not ingame(): M.toast(T("ابدأ اللعب أولا","Lancez la partie d'abord","Start playing first")); return
	close(); M.P.go_to(Vector3(float(b.x),float(b.get("y",0)),float(b.z)),str(b.n))
func p_meet(v: Control) -> void: # a real place of this city and a time
	head(v,T("أين نلتقي؟","Où se retrouver ?","Where to meet?")); var e := edit(v,T("متى؟ مثلا: بعد 10 دقائق","Quand ? ex. dans 10 min","When? e.g. in 10 minutes"),"when",24); var w := scroll(v); var me: Vector3 = M.P.me_pos(); var L: Array = M.W.dests().duplicate(); L.sort_custom(func(a,b): return a[1].distance_squared_to(me) < b[1].distance_squared_to(me))
	var hr := here(); var pickp := func(b: Dictionary): b.at = e.text.strip_edges(); Phone.say(str(arg),"meet",b); draft.erase("when"); back()
	row(w,icf("pin",Color(0.90,0.36,0.20),40),T("هنا عندي","Ici, chez moi","Here, where I am"),str(hr.n),func(): pickp.call(hr)); for q in L.slice(0,30): row(w,icf("flag",Color(0.55,0.26,0.80),40),G.tr3(q[0]),"%.1f km"%[q[1].distance_to(me)*M.W.scale_km/1000],func(): pickp.call({"r":G.region,"x":q[1].x,"y":q[1].y,"z":q[1].z,"n":G.tr3(q[0]).left(48)}))
# ------------------------------------------------------------ groups
func p_groups(v: Control) -> void: head(v,T("المكالمات الجماعية","Appels de groupe","Group calls")); fb(v,T("مكالمة أو مجموعة جديدة","Nouvel appel ou groupe","New call or group"),ACC,func(): pick = {}; go("gnew"),"plus",Vector2(200,50),18); live(v,_groups)
func _groups(w: Control) -> void:
	if Phone.incall(): fb(w,T("العودة إلى المكالمة","Retour à l'appel","Back to the call"),Color(0.08,0.64,0.30),func(): go("call"),"call",Vector2(200,48))
	for x in Phone.d.ginv: var h := row(w,icf("users",Color(0.95,0.62,0.10)),str(x.title),T("دعوة من ","Invitation de ","Invited by ")+Phone.name_of(int(x.num),str(x.n))); ib(h,"check",Color(0.08,0.64,0.30),func(): Phone.gyes(str(x.g),true),40); ib(h,"x",Color(0.84,0.20,0.22),func(): Phone.gyes(str(x.g),false),40)
	if Phone.d.grps.is_empty(): lab(w,T("المجموعة تبقى محفوظة، وتتصلون ببعضكم مهما كانت مدنكم.","Un groupe reste enregistré. Appelez-vous d'une ville à l'autre.","A group is kept. Call each other from any city."),16,false,SUB,true)
	for id in Phone.d.grps: var g: Dictionary = Phone.d.grps[id].g; var on: Dictionary = Phone.glive.get(id,{}); var h := row(w,icf("users",ACC),str(g.name),(T("مكالمة جارية: ","Appel en cours : ","Call going on: ")+str(on.n)) if not on.is_empty() else T("%d أعضاء","%d membres","%d members")%g.m.size(),func(): go("group",id)); ib(h,"chat",Color(0.88,0.93,0.99),func(): go("chat","g"+str(id)),42); ib(h,"call",Color(0.08,0.64,0.30) if not on.is_empty() else Color(0.86,0.95,0.89),func(): Phone.dial([],"",str(id)),42)
func p_gnew(v: Control) -> void: # arg = a group: add people to it; "call": add to the call
	var add: bool = arg != null; head(v,T("اختر الأصدقاء","Choisir des amis","Choose friends")); if not add: edit(v,T("اسم المجموعة","Nom du groupe","Group name"),"gname",28)
	Phone.look(Phone.d.con.keys()); live(v,func(w):
		if Phone.d.con.is_empty(): lab(w,T("أضف جهات اتصال أولا","Ajoutez d'abord des contacts","Add contacts first"),16,false,SUB,true)
		for k in Phone.d.con: var on: bool = pick.has(k); var h := row(w,who(int(k)),str(Phone.d.con[k].n),st_text(int(k)),func(): (pick.erase(k) if on else pick.set(k,1)); redraw()); ib(h,"check" if on else "plus",ACC if on else Color(0.90,0.92,0.96),func(): (pick.erase(k) if on else pick.set(k,1)); redraw(),40))
	if add: fb(v,T("إضافة المختارين","Ajouter","Add them"),ACC,_addpicked,"plus",Vector2(200,50)); return
	var L := func() -> Array: return pick.keys().map(func(k): return int(k))
	fb(v,T("ابدأ المكالمة الآن","Appeler maintenant","Start the call now"),Color(0.08,0.64,0.30),func():
		if pick.is_empty(): M.toast(T("اختر صديقا واحدا على الأقل","Choisissez au moins un ami","Choose at least one friend")); return
		Phone.dial(L.call(),str(draft.get("gname","")),"",true),"call",Vector2(200,50))
	fb(v,T("إنشاء مجموعة محفوظة","Créer un groupe","Create a kept group"),Color(0.86,0.95,0.89),func():
		if pick.is_empty() or str(draft.get("gname","")).strip_edges() == "": M.toast(T("اكتب اسم المجموعة واختر الأصدقاء","Nom du groupe et amis","Write a name and choose friends")); return
		if not Phone.send({"t":"gnew","name":draft.gname,"nums":L.call()}): M.toast(Phone.state_text()); return
		pick = {}; draft.erase("gname"); back(),"users",Vector2(200,46),16)
func _addpicked() -> void:
	for k in pick: if str(arg) == "call": Phone.send({"t":"add","num":int(k)})
	if str(arg) != "call": for k in pick: Phone.gset(str(arg),"add",{"num":int(k)})
	pick = {}; back()
func p_group(v: Control) -> void: head(v,str(Phone.d.grps[arg].g.name) if Phone.d.grps.has(arg) else ""); Phone.look(Phone.d.grps[arg].g.m if Phone.d.grps.has(arg) else []); live(v,_group)
func _group(w: Control) -> void:
	if not Phone.d.grps.has(arg): lab(w,T("لم تعد في هذه المجموعة","Vous n'êtes plus dans ce groupe","You are no longer in this group"),16,false,SUB,true); return
	var g: Dictionary = Phone.d.grps[arg].g; var id := str(arg); var isa := func(n: int) -> bool: return g.adm.any(func(x): return int(x) == n)
	var ad: bool = isa.call(Phone.num); var h := UI.hb(8); w.add_child(h); for e in [["call",T("اتصال","Appeler","Call"),Color(0.08,0.64,0.30),func(): Phone.dial([],"",id)],["chat",T("محادثة","Discussion","Chat"),Color(0.16,0.45,0.88),func(): go("chat","g"+id)]]: fb(h,e[1],e[2],e[3],e[0],Vector2(150,50)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if ad or g.any: fb(w,T("إضافة أعضاء","Ajouter des membres","Add members"),Color(0.86,0.95,0.89),func(): pick = {}; go("gnew",id),"plus",Vector2(200,44),16)
	cap(w,T("الأعضاء","Membres","Members")); for q in g.m+g.inv:
		var n := int(q); var inv: bool = g.inv.has(q); var nm: String = T("أنت","Vous","You") if n == Phone.num else Phone.name_of(n,str(g.nm.get(str(n),""))); var hh := row(w,Face.new(n,nm) if n == Phone.num else who(n,nm,42),nm,T("لم يرد على الدعوة بعد","Invitation en attente","Has not answered yet") if inv else T("مسؤول","Administrateur","Admin") if isa.call(n) else st_text(n),(func(): go("person",n)) if n != Phone.num else Callable())
		if ad and n != Phone.num and n != int(g.own): ib(hh,"x",Color(0.99,0.90,0.90),func(): Phone.gset(id,"del",{"num":n}),38)
		if int(g.own) == Phone.num and n != Phone.num and not inv: var a: bool = isa.call(n); ib(hh,"star",Color(0.98,0.80,0.25) if a else Color(0.92,0.93,0.96),func(): Phone.gset(id,"adm",{"num":n,"v":not a}),38)
	if ad: flip(w,T("كل عضو يمكنه الإضافة","Tous peuvent ajouter","Any member may add"),"",g.any,func(x): Phone.gset(id,"any",{"v":x})); var h2 := UI.hb(6); w.add_child(h2); if not draft.has("gn"+id): draft["gn"+id] = str(g.name)
	if ad: var h4 := UI.hb(6); w.add_child(h4); var e2 := edit(h4,T("اسم المجموعة","Nom","Name"),"gn"+id,28); ib(h4,"check",ACC,func(): Phone.gset(id,"name",{"v":e2.text}),46)
	fb(w,T("مغادرة المجموعة","Quitter le groupe","Leave the group"),Color(0.99,0.90,0.90),func(): Phone.gset(id,"out"); back(),"x",Vector2(200,44),16)
# ------------------------------------------------------------ the call itself
func p_call(v: Control) -> void:
	var W2 := Color(1,1,1,0.8); var tl := lab(v,"",26,true,Color.WHITE); tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; var tm := num_lab(v,"",18,W2); tm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; var sp := lab(v,"",15,false,Color(0.45,0.95,0.62)); sp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; live(v,_call); var warn := lab(v,"",14,true,Color(1.0,0.78,0.35),true); warn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var ph := UI.hb(8); v.add_child(ph); ph.add_child(UI.Ico.new("horn",24,Color.WHITE)); var sl := HSlider.new(); sl.max_value = 1.0; sl.step = 0.05; sl.value = float(Phone.d.set.vol); sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER; sl.custom_minimum_size.y = 34; sl.focus_mode = Control.FOCUS_NONE; sl.value_changed.connect(Phone.volume); ph.add_child(sl)
	if Phone.d.set.ptt: var b := fb(v,T("اضغط باستمرار لتتكلم","Maintenir pour parler","Hold to talk"),Color(0.95,0.62,0.10),func(): pass,"mic",Vector2(200,50)); b.button_down.connect(func(): Phone.hold = true); b.button_up.connect(func(): Phone.hold = false); b.tree_exiting.connect(func(): Phone.hold = false)
	var h := UI.hb(8); h.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(h); var cc := func(on: bool) -> Color: return Color(1,1,1,0.18) if on else Color(0.92,0.93,0.97)
	ib(h,"mic",cc.call(Phone.mic),func(): Phone.set_mic(not Phone.mic); page(),60).set_meta("t","mic"); ib(h,"horn",cc.call(not Phone.deaf),func(): Phone.set_deaf(not Phone.deaf); page(),60).set_meta("t","deaf"); ib(h,"plus",Color(1,1,1,0.18),func(): pick = {}; go("gnew","call"),60); ib(h,"down",Color(1,1,1,0.18),close,60).set_meta("t","hide"); ib(h,"x",Color(0.90,0.16,0.18),func(): Phone.bye(),60).set_meta("t","end")
	_tick = func():
		if not Phone.incall() or not is_instance_valid(tm): return
		tl.text = _calltitle(); tm.text = dur(Phone.secs()) if Phone.timed and Phone.lost == 0 else T("انقطع الاتصال، إعادة المحاولة...","Reconnexion...","Reconnecting...") if Phone.lost > 0 else _wait_text(); sp.text = _speakers()
		warn.text = T("الميكروفون غير مسموح به: تسمعهم ولا يسمعونك. اسمح به من إعدادات الهاتف.","Micro non autorisé : vous entendez mais n'êtes pas entendu.","Microphone not allowed: you hear them, they do not hear you.") if not Voice.allowed() else T("كتمك المسؤول","L'administrateur a coupé votre micro","The admin muted you") if Phone.me_in().get("mut",false) else T("ميكروفونك مغلق","Micro coupé","Your microphone is off") if not Phone.mic else ""
		for f in scr.find_children("*","Control",true,false): if f is Face: var s := Phone.talking(f.n); if s != f.spk: f.spk = s; f.queue_redraw()
func _wait_text() -> String: return T("يرن...","Ça sonne...","Ringing...") if Phone.call.get("m",[]).any(func(m): return m.s == "ring") else T("بانتظار الآخرين","En attente des autres","Waiting for the others")
func _calltitle() -> String:
	var c: Dictionary = Phone.call; if str(c.get("name","")) != "": return str(c.name)
	var L: Array = c.get("m",[]).filter(func(m): return int(m.n) != Phone.num); return T("مكالمة جماعية","Appel de groupe","Group call") if L.size() != 1 or c.grp else Phone.name_of(int(L[0].n),str(L[0].name))
func _speakers() -> String: var L: Array = Phone.call.get("m",[]).filter(func(m): return Phone.talking(int(m.n))).map(func(m): return T("أنت","Vous","You") if int(m.n) == Phone.num else Phone.name_of(int(m.n),str(m.name))); return T("يتحدث: ","Parle : ","Speaking: ")+", ".join(L) if L.size() > 0 else ""
func _call(w: Control) -> void:
	if not Phone.incall(): return
	var c: Dictionary = Phone.call; var boss := Phone.boss(); for m in c.m:
		var n := int(m.n); var me := n == Phone.num; var nm: String = str(G.s.name)+T(" (أنت)"," (vous)"," (you)") if me else Phone.name_of(n,str(m.name)); var p := card(w,Color(1,1,1,0.13),16,8); var h := UI.hb(10); h.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_child(h); h.add_child(Face.new(n,nm,str(m.h),50)); var v := UI.vb(0); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_child(v); lab(v,nm,17,true,Color.WHITE)
		var st: String = T("يرن...","Ça sonne...","Ringing...") if m.s == "ring" else T("انقطع اتصاله، ننتظره","Connexion perdue","Connection lost, waiting") if m.s == "lost" else T("كتمه المسؤول","Coupé par l'admin","Muted by the admin") if m.mut else T("ميكروفونه مغلق","Micro coupé","Microphone off") if not m.mic else T("في المكالمة","Dans l'appel","In the call"); lab(v,st+(T("  ·  المسؤول","  ·  Admin","  ·  Host") if int(c.host) == n and c.grp else ""),14,false,Color(1,0.75,0.4) if m.s == "lost" else Color(1,1,1,0.75))
		if boss and not me and c.grp and m.s != "ring": ib(h,"mic",Color(0.95,0.35,0.30) if m.mut else Color(1,1,1,0.18),func(): Phone.send({"t":"mute","num":n,"on":not m.mut}),42).set_meta("t","mute_%d"%n); ib(h,"x",Color(1,1,1,0.18),func(): Phone.send({"t":"kick","num":n}),42).set_meta("t","kick_%d"%n)
		elif m.s == "in" and (m.mut or not m.mic): var i := UI.Ico.new("mic",26,Color(0.95,0.35,0.30)); i.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(i)
	if boss and c.grp: fb(w,T("الجميع يمكنهم الإضافة: نعم","Tous peuvent ajouter : oui","Anyone may add: yes") if c.open else T("الجميع يمكنهم الإضافة: لا","Tous peuvent ajouter : non","Anyone may add: no"),Color(1,1,1,0.16),func(): Phone.send({"t":"open","on":not c.open}),"lock",Vector2(200,40),14)
# ------------------------------------------------------------ social: friends, the players of my room and what can be done with them
func p_social(v: Control) -> void: head(v,"DZ DRIVE Social"); Phone.look(Phone.d.con.keys()); live(v,_social)
func _social(w: Control) -> void:
	var on: Array = Phone.d.con.keys().filter(func(k): return Phone.d.con[k].fr and Phone.pres.get(k,{}).get("s","off") != "off"); cap(w,T("أصدقاء متصلون الآن","Amis en ligne","Friends online")); if on.is_empty(): lab(w,T("لا أحد الآن","Personne","Nobody now"),15,false,SUB)
	for k in on: var h := row(w,who(int(k)),str(Phone.d.con[k].n),st_text(int(k)),func(): go("person",int(k))); ib(h,"call",Color(0.86,0.95,0.89),func(): Phone.dial([int(k)]),42)
	if Cloud.on(): row(w,icf("users",Color(0.84,0.22,0.44)),T("حساب اللاعب والأصدقاء","Compte et amis","Account and friends"),Cloud.nick if Cloud.has() else T("سجّل الدخول لتحفظ رقمك","Connectez-vous pour garder votre numéro","Sign in to keep your number"),_acct)
	cap(w,T("لاعبون في غرفتك","Joueurs du salon","Players in your room")); if not Net.active: lab(w,T("لست في غرفة. المكالمات والرسائل تعمل من دون غرفة.","Vous n'êtes dans aucun salon. Appels et messages marchent sans salon.","You are in no room. Calls and messages work without one."),15,false,SUB,true); return
	if Net.online() and Net.ok(): lab(w,T("رمز الغرفة: ","Code du salon : ","Room code: ")+Net.online().code,17,true)
	var P: Play = M.P; var S := func(): M.toast(G.t("sent"))
	for id in Net.peers.keys().filter(func(i): return Net.peers[i].has("info")):
		var nm: String = Net.peers[id].info[0]; var ds := 0.0; if P.remotes.has(id): ds = P.remotes[id].tag.position.distance_to(P.me_pos())
		row(w,Face.new(id,nm),nm,"%d %s"%[int(ds*M.W.scale_km),G.t("m")]); var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation",6); g.add_theme_constant_override("v_separation",6); w.add_child(g); var B := func(t: String, col: Color, cb: Callable): fb(g,t,col,cb,"",Vector2(168,40),14)
		B.call(G.t("invite"),Color(0.08,0.64,0.30),func(): P.asked[id] = Time.get_ticks_msec(); Net.send(id,"inv"); S.call()); B.call(G.t("askride"),Color(0.16,0.45,0.88),func(): P.asked[id] = Time.get_ticks_msec(); Net.send(id,"ask"); S.call()); B.call(G.t("showmap"),Color(0.55,0.26,0.80),func(): if P.remotes.has(id): var tp: Vector3 = P.remotes[id].tag.position; close(); P.go_to(tp,nm))
		B.call(G.t("shareloc"),Color(0.90,0.92,0.96),func(): Net.send(id,"dest",P.me_pos()); S.call()); B.call(G.t("sharedest"),Color(0.90,0.92,0.96),func(): if P.beacon.visible: Net.send(id,"dest",P.target); S.call()); B.call(T("القافلة","Convoi","Convoy"),Color(0.90,0.92,0.96),func(): M._convoy(id); S.call()); if Company.has(): B.call(T("توظيف سائقاً","Embaucher","Hire as driver"),Color(0.98,0.80,0.25),func(): Net.send(id,"hire",0); S.call())
		B.call(G.t("unmute") if Voice.muted.has(id) else G.t("mute"),Color(0.99,0.90,0.90),func(): (Voice.muted.erase(id) if Voice.muted.has(id) else Voice.muted.set(id,true)); redraw())
	cap(w,T("عبارات سريعة","Phrases rapides","Quick phrases")); for k in 4: fb(w,G.t("q%d"%(k+1)),Color(0.90,0.93,0.97),func(): Net.say(k); S.call(),"chat",Vector2(200,42),15)
func _acct() -> void:
	if ingame(): M.toast(T("من القائمة الرئيسية","Depuis le menu principal","From the main menu"))
	else: dev = null; dyn = Callable(); M.acc.open()
# ------------------------------------------------------------ maps, garage, missions, wallet, camera
func p_maps(v: Control) -> void:
	head(v,T("الخرائط","Cartes","Maps")); if ingame(): fb(v,T("افتح خريطة المدينة","Ouvrir la carte","Open the city map"),ACC,func(): dyn = Callable(); dev = null; M.citymap(),"pin",Vector2(200,50),18)
	else: fb(v,T("خريطة الجزائر","Carte de l'Algérie","Map of Algeria"),ACC,func(): dyn = Callable(); dev = null; M.algeria(),"pin",Vector2(200,50),18)
	var w := scroll(v); var W: World = M.W; var me: Vector3 = M.P.me_pos(); var L: Array = W.dests().duplicate(); if W is GeoWorld: for q in W.places: if q[2] in ["fuel","pharm","hosp","mall","stadium","viewpoint","beach"] and (q[0] != "" or q[1] != ""): L.append([[q[0] if q[0] != "" else q[1],q[1] if q[1] != "" else q[0],q[1] if q[1] != "" else q[0]],Vector3(q[3],0,q[4])])
	L.sort_custom(func(a,b): return a[1].distance_squared_to(me) < b[1].distance_squared_to(me)); for d in L.slice(0,40): row(w,icf("pin",Color(0.90,0.36,0.20),40),G.tr3(d[0]),"%.1f km"%[d[1].distance_to(me)*W.scale_km/1000],(func(): close(); M.P.go_to(d[1],G.tr3(d[0]))) if ingame() else Callable())
func p_garage(v: Control) -> void:
	head(v,T("المرآب","Garage","Garage")); var w := scroll(v); var c: Dictionary = G.car(G.s.car); var P: Play = M.P; row(w,icf("car",Color(0.24,0.28,0.36)),G.cname(c),G.tr3(c.cls)+"  ·  %d %s"%[int(c.hp),G.t("hp")]); row(w,icf("fuel",Color(0.90,0.36,0.20)),T("الوقود","Carburant","Fuel"),"%d%%"%int(P.tank)); row(w,icf("tools",Color(0.16,0.45,0.88)),T("المركبات التي تملكها","Véhicules possédés","Vehicles you own"),str(G.s.own.size()))
	if ingame() and not P.driving: fb(w,T("أين سيارتي؟","Où est ma voiture ?","Where is my car?"),Color(0.16,0.45,0.88),func(): close(); P.go_to(P.pos,G.cname(c)),"pin",Vector2(200,50))
	fb(w,T("افتح المرآب والتعديل","Ouvrir le garage","Open the garage"),ACC,_garage,"car",Vector2(200,54),18)
func _garage() -> void:
	if not ingame(): dyn = Callable(); dev = null; M.garage(); return
	var why := Teleport.block(M.P); if why.size() > 0: M.toast(G.tr3(why)); return
	if M.P.vel.length() > 1.5: M.toast(T("توقف أولا","Arrêtez-vous d'abord","Stop first")); return
	dyn = Callable(); dev = null; M.openshop("show")
func p_books(v: Control) -> void: # what was bought at the Kawn library, to be read anywhere
	head(v,T("مكتبتي","Mes livres","My books")); var w := scroll(v); for id in G.s.books: var b := Books.get_book(id); if not b.is_empty(): var e: Array = G.s.books[id]; row(w,icf("school",Color(str(b.bg)),40),b.t,T("قرأته كاملاً","Lu en entier","Finished") if int(e[1]) else T("الصفحة %d من %d","Page %d sur %d","Page %d of %d")%[int(e[0])+1,b.p.size()],func(): _book(id))
	if G.s.books.is_empty(): lab(w,T("لا كتب بعد. تجدها في مكتبة كون (رنا ومليسا) وسط قالمة.","Pas encore de livre. Ils sont à la librairie Kawn, au centre de Guelma.","No books yet. Find them at the Kawn library in the centre of Guelma."),16,false,SUB,true)
func _book(id: String) -> void:
	if ingame() and M.P.vel.length() > 1.5: M.toast(T("توقف أولا","Arrêtez-vous d'abord","Stop first")); return
	var o := out; dyn = Callable(); dev = null; M.books.shop = false; M.books.tab = 3; M.books.out = o; M.books.read(id)
func p_missions(v: Control) -> void:
	head(v,T("المهام","Missions","Missions")); var w := scroll(v); var P: Play = M.P; if P.ms != "": row(w,icf("flag",Color(0.90,0.36,0.20)),T("مهمة جارية","Mission en cours","Running mission"),G.t(P.ms)); fb(w,G.t("cancelm"),Color(0.99,0.90,0.90),func(): P.clear_mission(); page(),"x",Vector2(200,44),16)
	row(w,icf("trophy",Color(0.98,0.70,0.10)),T("مهام منجزة","Missions réussies","Missions done"),str(int(G.s.mdone))); var g := ingame(); fb(w,T("كل المهام","Toutes les missions","All missions"),ACC,func(): dyn = Callable(); dev = null; M.missions(g),"flag",Vector2(200,54),18); fb(w,T("النقل المهني والشركات","Transport et société","Transport and company"),Color(0.98,0.80,0.25),func(): dyn = Callable(); dev = null; M.work.desk(g),"truck",Vector2(200,54),17)
func p_wallet(v: Control) -> void:
	head(v,T("المحفظة","Portefeuille","Wallet")); var w := scroll(v); var c := card(w,Color(0.05,0.30,0.25),20,18); lab(c,T("الرصيد","Solde","Balance"),15,false,Color(1,1,1,0.8)); var h := UI.hb(10); c.add_child(h); h.add_child(UI.Ico.new("coin",38)); num_lab(h,G.money(int(G.s.coins)),34,Color.WHITE,true); lab(c,str(G.s.name),16,true,Color(1,1,1,0.9)); if Company.has(): row(w,icf("truck",Color(0.90,0.36,0.20)),str(G.s.co.get("name","")),T("خزينة الشركة: ","Caisse : ","Company funds: ")+G.money(int(G.s.co.get("cash",0))))
	for e in [["star",T("الخبرة","Expérience","Experience"),str(int(G.s.xp))],["road",T("المسافة المقطوعة","Distance","Distance driven"),"%.1f km"%float(G.s.km)],["flag",T("مهام منجزة","Missions","Missions done"),str(int(G.s.mdone))],["trophy",T("سباقات مربوحة","Courses gagnées","Races won"),str(int(G.s.wins))]]: row(w,icf(e[0],ACC,42),e[1],e[2])
	if G.s.jlog.size() > 0: cap(w,T("آخر الأعمال","Derniers contrats","Last jobs")); for j in G.s.jlog.slice(0,8): row(w,null,"%s ← %s"%[j.get("b",""),j.get("a","")],"+"+G.money(int(j.get("pay",0)))+"  ·  "+str(j.get("d","")),Callable(),false)
var _shoot := false
func p_camera(v: Control) -> void: # arg = chat that waits for a picture
	head(v,T("الكاميرا","Appareil photo","Camera")); fb(v,T("صوّر المشهد أمامك","Photographier la scène","Take a picture of the scene"),ACC,snap,"cam",Vector2(200,52),18); lab(v,T("المس صورة لإرسالها أو استعمالها","Touchez une photo","Tap a picture to use it"),14,false,SUB); live(v,func(w):
		if Phone.d.shots.is_empty(): lab(w,T("لا صور بعد","Aucune photo","No pictures yet"),16,false,SUB)
		var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation",8); g.add_theme_constant_override("v_separation",8); w.add_child(g); for f in Phone.d.shots: var b := TextureButton.new(); b.texture_normal = Phone.picture(str(f)); b.ignore_texture_size = true; b.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_COVERED; b.custom_minimum_size = Vector2(166,96); b.focus_mode = Control.FOCUS_NONE; b.set_meta("t","shot"); b.pressed.connect(_shot.bind(str(f))); g.add_child(b))
func _shot(f: String) -> void:
	if arg == null: go("photo",f)
	else: Phone.say(str(arg),"img",f); back()
func snap() -> void: # the game picture without the phone and the buttons
	if _shoot: return
	_shoot = true; M.L.visible = false; lay.visible = false; await RenderingServer.frame_post_draw; await RenderingServer.frame_post_draw; var im := get_viewport().get_texture().get_image(); M.L.visible = true; lay.visible = true; _shoot = false; if im and not im.is_empty(): Phone.store_shot(im); G.snd("tick")
func p_photo(v: Control) -> void:
	head(v,T("الصورة","Photo","Photo")); var x := TextureRect.new(); x.texture = Phone.picture(str(arg)); x.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; x.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; x.custom_minimum_size = Vector2(340,196); v.add_child(x); var f := str(arg)
	fb(v,T("إرسال إلى...","Envoyer à...","Send to..."),ACC,func(): go("sendto",f),"chat",Vector2(200,48)); fb(v,T("صورتي الشخصية","Ma photo de profil","My profile picture"),Color(0.86,0.95,0.89),func(): Phone.set_face(f); M.toast("✓"),"person",Vector2(200,48)); fb(v,T("خلفية الهاتف","Fond d'écran","Wallpaper"),Color(0.88,0.93,0.99),func(): Phone.d.wallf = f; Phone.save(); M.toast("✓"),"phone",Vector2(200,48))
func p_sendto(v: Control) -> void:
	head(v,T("إلى من؟","À qui ?","To whom?")); var w := scroll(v); var L: Array = Phone.d.con.keys(); L.append_array(Phone.d.grps.keys().map(func(g): return "g"+str(g))); if L.is_empty(): lab(w,T("أضف جهات اتصال أولا","Ajoutez d'abord des contacts","Add contacts first"),16,false,SUB,true)
	for k in L: row(w,icf("users",ACC,42) if str(k).begins_with("g") else who(int(k),"",42),Phone.title(str(k)),"",func(): Phone.say(str(k),"img",str(arg)); stack.clear(); app = "home"; go("chat",str(k)))
func p_notes(v: Control) -> void:
	head(v,T("الإشعارات","Notifications","Notifications")); live(v,func(w):
		if Phone.d.notes.is_empty(): lab(w,T("لا إشعارات","Aucune notification","Nothing new"),16,false,SUB)
		for x in Phone.d.notes: var tg := {"msg":["messages","chat"],"miss":["phone","call"],"fr":["contacts","person"],"fy":["contacts","person"],"ginv":["groups","users"],"join":["groups","users"],"gout":["groups","users"]}.get(str(x.k),["","horn"]) as Array; row(w,icf(tg[1],Color(0.95,0.62,0.10),38),str(x.t),ago(int(x.at)),_open_note.bind(x,tg[0]) if tg[0] != "" else Callable(),false)
		if Phone.d.notes.size() > 0: fb(w,T("مسح الكل","Tout effacer","Clear all"),Color(0.90,0.92,0.96),func(): Phone.d.notes = []; Phone.save(); redraw(),"x",Vector2(200,42),15))
func _open_note(x: Dictionary, a: String) -> void:
	if x.k == "miss": tabs.phone = 1
	if str(x.get("key","")) != "": go("chat",str(x.key))
	else: go(a)
# ------------------------------------------------------------ settings
func p_settings(v: Control) -> void: head(v,T("الإعدادات","Réglages","Settings")); seg(v,[T("الخصوصية","Vie privée","Privacy"),T("الصوت","Son","Sound"),T("الشكل","Aspect","Look")],tabs.set,func(k): tabs.set = k; page()); live(v,_settings)
func _settings(w: Control) -> void:
	var s: Dictionary = Phone.d.set; var F := func(k: String, t: String, sub := ""): flip(w,t,sub,s[k],func(x): s[k] = x; Phone.push())
	var three := func(k: String): seg(w,[T("الجميع","Tous","Everyone"),T("جهات اتصالي","Contacts","Contacts"),T("لا أحد","Personne","Nobody")],int(s[k]),func(i): s[k] = i; Phone.push())
	if tabs.set == 0:
		var c := card(w); lab(c,T("رقمك في اللعبة","Votre numéro du jeu","Your number in the game"),14,false,SUB); num_lab(c,Phone.fmt(Phone.num),26,INK,true); lab(c,T("رقم خاص باللعبة، وليس رقم هاتف حقيقيا.","Numéro du jeu, pas un vrai téléphone.","A number of the game, not a real phone number."),13,false,SUB,true); fb(c,T("نسخ","Copier","Copy"),Color(0.90,0.93,0.97),func(): DisplayServer.clipboard_set(str(Phone.num)); M.toast("✓"),"",Vector2(150,38),15)
		cap(w,T("من يستطيع الاتصال بي ومراسلتي","Qui peut m'appeler et m'écrire","Who can call and message me")); three.call("who"); cap(w,T("من يدعوني إلى مجموعات ومكالمات جماعية","Qui peut m'inviter en groupe","Who can invite me to groups")); three.call("grp"); F.call("dnd",T("عدم الإزعاج","Ne pas déranger","Do not disturb"),T("لا يرن هاتفك","Le téléphone ne sonne pas","The phone does not ring")); F.call("busy",T("إظهاري مشغولا","M'afficher occupé","Show me as busy")); F.call("hide",T("إخفاء أنني متصل","Masquer ma présence","Hide that I am online")); F.call("seen",T("إظهار أنني قرأت الرسائل","Confirmer la lecture","Tell when I read messages"))
		flip(w,T("تشغيل الهاتف","Téléphone allumé","Phone on"),Phone.state_text(),s.on,func(x): Phone.on(x)); if Phone.d.block.size() > 0: cap(w,T("المحظورون","Bloqués","Blocked"))
		for k in Phone.d.block: var h := row(w,Face.new(int(k),str(Phone.d.block[k])),str(Phone.d.block[k]),Phone.fmt(int(k))); fb(h,T("إلغاء","Débloquer","Unblock"),Color(0.90,0.92,0.96),func(): Phone.block(int(k),"",false),"",Vector2(84,38),14)
		lab(w,T("المكالمات لا تُسجَّل ولا يُحفظ صوتها. لا يرى اللاعبون عنوانك على الإنترنت.","Les appels ne sont jamais enregistrés. Les joueurs ne voient pas votre adresse IP.","Calls are never recorded. Players cannot see your internet address."),14,false,SUB,true)
	elif tabs.set == 1:
		cap(w,T("ميكروفون المكالمات","Micro des appels","Microphone in calls")); seg(w,[T("مفتوح","Ouvert","Open"),T("اضغط لتتكلم","Appuyer pour parler","Push to talk")],1 if s.ptt else 0,func(i): s.ptt = i == 1; Phone.push()); F.call("ear",T("أستعمل سماعات","J'utilise un casque","I use headphones"),T("من دونها نقلل الصدى","Sinon on réduit l'écho","Without them echo is reduced")); F.call("snd",T("صوت الرنين والإشعارات","Sonnerie et notifications","Ringtone and sounds")); F.call("vib",T("الاهتزاز","Vibration","Vibration")); F.call("ban",T("ظهور الإشعارات أثناء اللعب","Bannières en jeu","Banners while playing"))
		if not Voice.allowed(): fb(w,T("السماح بالميكروفون","Autoriser le micro","Allow the microphone"),Color(0.95,0.62,0.10),Phone.ask_mic,"mic",Vector2(200,46))
		cap(w,T("الصوت القريب داخل العالم (منفصل عن المكالمات)","Voix de proximité (séparée des appels)","Nearby voice in the world (separate from calls)")); seg(w,[G.t("v_off"),G.t("v_ptt"),G.t("v_open")],Voice.mode,func(i): Voice.set_mode(i); redraw()); seg(w,[G.t("c_near"),G.t("c_all"),G.t("c_car")],Voice.chan,func(i): Voice.chan = i; redraw()); lab(w,T("أثناء المكالمة يسمعك من في المكالمة فقط، لا من بجانبك.","Pendant un appel, seuls les participants vous entendent.","During a call only its members hear you, not the players nearby."),14,false,SUB,true)
	else:
		cap(w,T("الخلفية","Fond d'écran","Wallpaper")); var g := GridContainer.new(); g.columns = 3; g.add_theme_constant_override("h_separation",8); g.add_theme_constant_override("v_separation",8); w.add_child(g); for k in WALLS.size(): fb(g,"",WALLS[k][0],func(): Phone.d.wall = k; Phone.d.wallf = ""; Phone.save(); redraw(),"check" if int(Phone.d.wall) == k and str(Phone.d.wallf) == "" else "",Vector2(108,90),16,16)
		fb(w,T("استعمل صورة من الكاميرا","Utiliser une photo","Use one of my pictures"),Color(0.88,0.93,0.99),func(): go("camera"),"cam",Vector2(200,46),16); cap(w,T("صورتي الشخصية","Ma photo","My picture")); var h := row(w,Face.new(Phone.num,str(G.s.name),"",60),str(G.s.name),Phone.fmt(Phone.num)); if str(Phone.d.pic) != "": ib(h,"x",Color(0.99,0.90,0.90),func(): Phone.set_face(""),40)
		cap(w,T("اللغة","Langue","Language")); seg(w,["العربية","Français","English"],int(G.s.lang),func(i): G.s.lang = i; G.save(); page())
# ------------------------------------------------------------ over the game: small call window, ringing, banners
func _minis() -> void:
	var want: bool = Phone.incall() and not (M.scr == "phone" and app == "call" and is_instance_valid(dev)); if not want:
		if is_instance_valid(mini): mini.queue_free(); mini = null
		return
	if is_instance_valid(mini): return
	mini = Control.new(); mini.layout_direction = Control.LAYOUT_DIRECTION_LTR; UI.put(lay_root(),mini,[0,0,0,0],[212,12,532,66]); var p := PanelContainer.new(); var s := UI.box(Color(0.04,0.20,0.15,0.94),27,0,Color(0.20,0.85,0.50,0.8),2); s.set_content_margin_all(4); s.content_margin_left = 14; p.add_theme_stylebox_override("panel",s); p.set_anchors_preset(Control.PRESET_FULL_RECT); mini.add_child(p)
	var hit := Button.new(); hit.flat = true; hit.focus_mode = Control.FOCUS_NONE; hit.set_meta("t","mini"); hit.pressed.connect(func(): open("call")); p.add_child(hit); var h := UI.hb(8); h.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_child(h); var v := UI.vb(-4); v.mouse_filter = Control.MOUSE_FILTER_IGNORE; v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_child(v); lab(v,"",16,true,Color.WHITE).name = "a"; lab(v,"",13,false,Color(0.60,0.98,0.75)).name = "b"
	var mk := ib(h,"mic",Color(1,1,1,0.18),func(): Phone.set_mic(not Phone.mic); _mini_tick(),44); mk.name = "mk"; ib(h,"x",Color(0.90,0.16,0.18),func(): Phone.bye(),44).set_meta("t","mini_end"); _mini_tick()
func _mini_tick() -> void:
	var bx := -622.0 if M.scr == "phone" else -250.0; bans.offset_left = bx; bans.offset_right = bx+(400.0 if M.scr == "phone" else 500.0)
	_minis(); if not is_instance_valid(mini): return
	var x := 212.0 if M.scr == "game" else 480.0; mini.offset_left = x; mini.offset_right = x+320; (mini.find_child("a",true,false) as Label).text = _calltitle(); var s := _speakers(); (mini.find_child("b",true,false) as Label).text = T("إعادة الاتصال...","Reconnexion...","Reconnecting...") if Phone.lost > 0 else (dur(Phone.secs())+("   "+s if s != "" else "") if Phone.timed else _wait_text())
	var c := Color(1,1,1,0.18) if Phone.mic else Color(0.95,0.62,0.10); var b := mini.find_child("mk",true,false) as Button; for k in ["normal","hover"]: b.add_theme_stylebox_override(k,UI.box(c,22))
func _bell() -> void:
	if is_instance_valid(bell): bell.queue_free(); bell = null
	if Phone.ring.is_empty(): return
	var r: Dictionary = Phone.ring; var n := int(r.num); bell = PanelContainer.new(); bell.layout_direction = M.dirn(); var s := UI.box(Color(0.03,0.08,0.10,0.96),26,0,Color(0.20,0.85,0.50),2); s.set_content_margin_all(14); s.shadow_color = Color(0,0,0,0.5); s.shadow_size = 12; bell.add_theme_stylebox_override("panel",s); var h := UI.hb(14); bell.add_child(h); h.add_child(Face.new(n,Phone.name_of(n,str(r.name)),str(r.h),70)); var v := UI.vb(0); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_child(v)
	lab(v,Phone.name_of(n,str(r.name)),23,true,Color.WHITE); num_lab(v,Phone.fmt(n),15,Color(0.75,0.85,0.95)).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT; lab(v,(T("مكالمة جماعية: ","Appel de groupe : ","Group call: ")+str(r.title)+"  (%d)"%int(r.n)) if r.grp else T("مكالمة واردة","Appel entrant","Incoming call"),16,false,Color(0.55,0.95,0.70)); ib(h,"call",Color(0.08,0.66,0.30),Phone.answer,66).set_meta("t","answer"); ib(h,"x",Color(0.90,0.16,0.18),Phone.refuse,66).set_meta("t","refuse"); UI.put(lay_root(),bell,[0.5,0,0.5,0],[-275,76,275,176])
	bell.modulate.a = 0; bell.create_tween().tween_property(bell,"modulate:a",1.0,0.15); if str(r.h) != "": Phone.send({"t":"pic","num":n})
func _banner(k: String, t: String, a: Dictionary) -> void:
	if not Phone.d.set.ban and not k in ["res","ok","ev","lost","back"]: return
	if Phone.d.set.dnd and k in ["msg","fr","ginv"]: return
	if k == "msg" and M.scr == "phone" and app == "chat" and str(arg) == Phone.key(a): return
	var ic: String = {"msg":"chat","miss":"call","fr":"person","fy":"person","ginv":"users","join":"users","ev":"users","lost":"haz","back":"check","ok":"check"}.get(k,"phone"); var p := PanelContainer.new(); p.layout_direction = M.dirn(); var s := UI.box(Color(0.97,0.98,1.0,0.97),20); s.set_content_margin_all(9); s.shadow_color = Color(0,0,0,0.35); s.shadow_size = 8; p.add_theme_stylebox_override("panel",s); p.size_flags_horizontal = Control.SIZE_FILL; bans.add_child(p); while bans.get_child_count() > 3: var o := bans.get_child(0); bans.remove_child(o); o.queue_free()
	var hit := Button.new(); hit.flat = true; hit.focus_mode = Control.FOCUS_NONE; hit.pressed.connect(func(): p.queue_free(); _tap(k,a)); p.add_child(hit); var h := UI.hb(10); h.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_child(h); h.add_child(icf(ic,Color(0.85,0.25,0.22) if k in ["miss","lost"] else ACC,34)); lab(h,t.left(90),16,true,INK,true); p.modulate.a = 0; p.create_tween().tween_property(p,"modulate:a",1.0,0.15)
	await get_tree().create_timer(3.6).timeout; if is_instance_valid(p): p.queue_free()
func _tap(k: String, a: Dictionary) -> void:
	match k:
		"msg": open("chat",Phone.key(a))
		"miss": tabs.phone = 1; open("phone")
		"fr","fy": open("contacts")
		"ginv","join": open("groups")
