class_name Books extends RefCounted
# The Kawn library of Rana and Melissa (Guelma): stories, novels and books that are bought, kept in the save file and really read.
# Texts and covers: books/books.json, written for the game (docs/ASSET_LICENSES). The shelf of the app shows the player's way to the real Kawn app.
const CAT := [["story",["قصص","Contes","Stories"],"star"],["novel",["روايات","Romans","Novels"],"flag"],["book",["كتب","Livres","Books"],"school"],["mine",["مكتبتي","Mes livres","My books"],"home"]]
const BLUE := Color(0.137,0.251,0.612); const PAPER := Color(0.985,0.965,0.915); const INK := Color(0.13,0.11,0.10); const APP := "https://whsto.com/apps/kawn-library/"
static var L: Array = JSON.parse_string(FileAccess.get_file_as_string("res://books/books.json")) if FileAccess.file_exists("res://books/books.json") else []
var M; var tab := 0; var sel := ""; var pg := 0; var out := Callable(); var shop := true
func _init(m) -> void: M = m
static func A(a: String, f: String, e: String) -> String: return [a,f,e][int(G.s.lang)]
static func get_book(id: String) -> Dictionary:
	for b in L: if b.id == id: return b
	return {}
static func owned(id: String) -> bool: return G.s.books.has(id)
static func buy(id: String) -> bool: # once bought it stays in the save file
	var b := get_book(id); if b.is_empty(): return false
	if owned(id): return true
	if not G.pay(int(b.price)): return false
	G.s.books[id] = [0,0]; G.save(); return true
static func at_page(id: String, k: int) -> void: # the page where the reader stopped; the end counts once
	if not owned(id): return
	var b := get_book(id); var e: Array = G.s.books[id]; k = clampi(k,0,b.p.size()-1); var last: bool = k == b.p.size()-1 and int(e[1]) == 0; G.s.books[id] = [k,1 if last else int(e[1])]
	if last: G.earn(0,25)
	else: G.save()
static func cover(id: String) -> Texture2D: return load("res://books/%s.webp"%id)
func open(inshop: bool, back: Callable) -> void: shop = inshop; out = back; tab = 0 if inshop else 3; sel = ""; draw()
func list() -> Array: return L.filter(func(b): return owned(b.id) if CAT[tab][0] == "mine" else b.cat == CAT[tab][0])
func draw() -> void:
	M.scr = "books"; var c: Control = M.frame(A("مكتبة كون · رنا ومليسا","Librairie Kawn · Rana et Melissa","Kawn library · Rana and Melissa") if shop else A("مكتبتي","Mes livres","My books"),"school",out,0.78); var h := UI.hb(8); UI.put(c,h,[0,0,1,0],[36,86,-36,132])
	if shop: for k in CAT.size(): var t: String = G.tr3(CAT[k][1])+("  %d"%G.s.books.size() if k == 3 else ""); h.add_child(UI.btn(t,UI.YEL if tab == k else BLUE.darkened(0.35),func(): tab = k; sel = ""; draw(),CAT[k][2],Vector2(200,46),19,0.0))
	var B := list(); if sel == "" or not B.any(func(b): return b.id == sel): sel = B[0].id if B.size() > 0 else ""
	var s := ScrollContainer.new(); s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; UI.put(c,s,[0,0,0.55,1],[36,144,-8,-20]); var g := GridContainer.new(); g.columns = 4; g.add_theme_constant_override("h_separation",14); g.add_theme_constant_override("v_separation",12); s.add_child(g)
	if B.is_empty(): g.columns = 1; var e := UI.label(A("لا كتب لديك بعد. اشترِ أول كتاب من مكتبة كون في قالمة.","Pas encore de livre. Achetez le premier à la librairie Kawn de Guelma.","No books yet. Buy your first one at the Kawn library in Guelma."),21); e.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; e.custom_minimum_size = Vector2(560,90); g.add_child(e)
	for b in B: g.add_child(_card(b))
	var p := UI.panel(Color(0.05,0.08,0.20,0.95),14,BLUE.lightened(0.3)); UI.put(c,p,[0.55,0,1,1],[8,144,-36,-20]); var v := UI.vb(9); p.add_child(v); var d := get_book(sel)
	if not d.is_empty(): _detail(v,d)
	if shop:
		v.add_child(UI.spacer()); var q := UI.hb(10); v.add_child(q); var ic := TextureRect.new(); ic.texture = load("res://books/kawn.png"); ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; ic.custom_minimum_size = Vector2(52,52); q.add_child(ic); var l := UI.label(A("قصص وروايات أكثر في تطبيق مكتبة الكون","D'autres histoires dans l'application Kawn","More stories in the Kawn app"),16,false,Color(0.82,0.88,1)); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; q.add_child(l); q.add_child(UI.btn(A("افتح صفحته","Ouvrir","Open page"),BLUE,func(): OS.shell_open(APP),"right",Vector2(170,46),17,0.0))
func _card(b: Dictionary) -> Control:
	var v := UI.vb(3); v.custom_minimum_size = Vector2(142,0); var n := Button.new(); n.focus_mode = Control.FOCUS_NONE; n.custom_minimum_size = Vector2(142,213); var on: bool = b.id == sel
	for k in ["normal","hover","pressed"]: n.add_theme_stylebox_override(k,UI.box(Color(0,0,0,0.3),6,0,UI.YEL if on else Color(1,1,1,0.18),4 if on else 2))
	n.set_meta("book",b.id); n.pressed.connect(func(): G.snd("click"); sel = b.id; draw()); var t := TextureRect.new(); t.texture = cover(b.id); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.mouse_filter = Control.MOUSE_FILTER_IGNORE; t.set_anchors_preset(Control.PRESET_FULL_RECT); for o in ["offset_left","offset_top"]: t.set(o,4)
	t.offset_right = -4; t.offset_bottom = -4; n.add_child(t); v.add_child(n); var l := UI.label(A("في مكتبتك","Acheté","Yours") if owned(b.id) else G.t("nowfree") if G.FREE else G.money(int(b.price)),15,true,UI.GRN.lightened(0.35) if owned(b.id) else UI.YEL); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(l); return v
func _detail(v: VBoxContainer, d: Dictionary) -> void:
	var h := UI.hb(16); v.add_child(h); var t := TextureRect.new(); t.texture = cover(d.id); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.custom_minimum_size = Vector2(150,225); h.add_child(t); var q := UI.vb(6); q.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(q)
	var a := UI.label(d.t,27,true); a.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; q.add_child(a); var s := UI.label(d.s,17,false,Color(0.82,0.88,1)); s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; q.add_child(s)
	q.add_child(UI.label(A("%d صفحات · بالعربية","%d pages · en arabe","%d pages · in Arabic")%d.p.size(),16,false,Color(0.82,0.88,1))); if owned(d.id): var e: Array = G.s.books[d.id]; q.add_child(UI.label(A("قرأته كاملاً","Lu en entier","Finished") if int(e[1]) else A("وصلت إلى الصفحة %d","Page %d","You are on page %d")%(int(e[0])+1),16,true,UI.GRN.lightened(0.35)))
	else: q.add_child(M.oldprice(int(d.price)) if G.FREE else M.chip("coin",G.money(int(d.price))))
	var x := UI.label("«"+str(d.p[0]).split("\n\n")[0 if d.cat == "story" else 1].left(150)+"…»",17,false,Color(0.93,0.91,0.84)); x.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; x.text_direction = Control.TEXT_DIRECTION_RTL; v.add_child(x)
	if owned(d.id): v.add_child(UI.btn(A("اقرأ","Lire","Read"),UI.GRN,func(): read(d.id),"play",Vector2(260,56),24,0.0))
	elif shop: v.add_child(UI.btn(A("اشترِ الكتاب","Acheter","Buy the book"),UI.GRN,func(): _buy(d.id),"cart",Vector2(260,56),24,0.0))
func _buy(id: String) -> void:
	if buy(id): G.snd("coin"); M.toast(A("رنا: قراءة ممتعة! الكتاب في مكتبتك","Rana : bonne lecture !","Rana: enjoy your book!") if hash(id)%2 else A("مليسا: اختيار جميل! الكتاب في مكتبتك","Melissa : bon choix !","Melissa: lovely choice!"))
	else: M.toast(G.t("nomoney"))
	draw()
func read(id: String) -> void: sel = id; pg = int(G.s.books[id][0]) if int(G.s.books[id][1]) == 0 else 0; _page()
func _page() -> void:
	var d := get_book(sel); at_page(sel,pg); M.scr = "reader"; var c: Control = M.frame(d.t,"school",draw,0.88); var p := PanelContainer.new(); var sb := UI.box(PAPER,10); sb.set_content_margin_all(26); p.add_theme_stylebox_override("panel",sb); p.layout_direction = Control.LAYOUT_DIRECTION_RTL; UI.put(c,p,[0.5,0,0.5,1],[-430,86,430,-84]); var s := ScrollContainer.new(); s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; p.add_child(s)
	var l := UI.label(str(d.p[pg]),int(G.s.bsz),false,INK); l.vertical_alignment = VERTICAL_ALIGNMENT_TOP; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.text_direction = Control.TEXT_DIRECTION_RTL; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_FILL; l.justification_flags = TextServer.JUSTIFICATION_WORD_BOUND|TextServer.JUSTIFICATION_SKIP_LAST_LINE; l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; l.add_theme_constant_override("line_spacing",6); var mg := MarginContainer.new(); mg.size_flags_horizontal = Control.SIZE_EXPAND_FILL; mg.add_theme_constant_override("margin_left",18); mg.add_theme_constant_override("margin_right",6); mg.add_child(l); s.add_child(mg)
	var h := UI.hb(12); h.alignment = BoxContainer.ALIGNMENT_CENTER; h.layout_direction = Control.LAYOUT_DIRECTION_RTL; UI.put(c,h,[0,1,1,1],[36,-72,-36,-18]); var n: int = d.p.size()
	var b0 := UI.btn(A("السابقة","Précédente","Previous"),BLUE,func(): pg -= 1; _page(),"",Vector2(190,50),20,0.0); b0.disabled = pg == 0; h.add_child(b0); h.add_child(UI.btn("A-",UI.SLT,_size.bind(-2),"",Vector2(70,50),20,0.0)); var k := UI.label("%d / %d"%[pg+1,n],22,true); k.custom_minimum_size.x = 110; k.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; k.text_direction = Control.TEXT_DIRECTION_LTR; h.add_child(k); h.add_child(UI.btn("A+",UI.SLT,_size.bind(2),"",Vector2(70,50),20,0.0))
	h.add_child(UI.btn(A("التالية","Suivante","Next") if pg < n-1 else A("إغلاق الكتاب","Fermer","Close the book"),BLUE if pg < n-1 else UI.GRN,(func(): pg += 1; _page()) if pg < n-1 else draw,"",Vector2(190,50),20,0.0))
func _size(k: int) -> void: G.s.bsz = clampi(int(G.s.bsz)+k,16,38); G.save(); _page()
