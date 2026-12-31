class_name Account extends RefCounted
# Screens of the player account: sign in, friends, cloud progress
var M; var mode := 0; var say := ""; var busy := false; var sure := ""; var code := ""
func _init(m) -> void: M = m; Cloud.invited.connect(func(n): G.snd("coin"); M.toast(n+A(" يدعوك إلى غرفته. افتح الأصدقاء"," vous invite. Ouvrez Amis"," invites you. Open Friends"))); Cloud.kicked.connect(func(): M.toast(A("انتهت جلستك، سجّل الدخول من جديد","Session terminée, reconnectez-vous","Signed out, please sign in again")); if M.scr == "account": open())
func A(a: String, b: String, c: String) -> String: return [a,b,c][int(G.s.lang)]
func err(k: String) -> String:
	match k:
		"name": return A("الاسم من 3 إلى 16: حروف وأرقام و _ دون فراغ","Nom : 3 à 16 lettres, chiffres ou _, sans espace","Name: 3 to 16 letters, digits or _, no space")
		"pass": return A("كلمة السر 8 خانات على الأقل","Mot de passe : 8 caractères au moins","Password: at least 8 characters")
		"taken": return A("هذا الاسم مستعمل، اختر غيره","Ce nom est pris","This name is taken")
		"bad": return A("الاسم أو كلمة السر غير صحيحة","Nom ou mot de passe incorrect","Wrong name or password")
		"code": return A("الاسم أو رمز الاسترجاع غير صحيح","Nom ou code de secours incorrect","Wrong name or recovery code")
		"slow": return A("محاولات كثيرة، انتظر قليلا","Trop d'essais, patientez","Too many tries, wait a little")
		"nobody": return A("لا يوجد لاعب بهذا الاسم","Aucun joueur de ce nom","No player with this name")
		"self": return A("هذا اسمك أنت","C'est votre propre nom","That is your own name")
		"already": return A("هو صديقك بالفعل","Déjà votre ami","Already your friend")
		"many": return A("وصلت إلى 100 صديق","Limite de 100 amis","Limit of 100 friends")
	return A("تعذر الوصول إلى الخادم. تحقق من الإنترنت","Serveur injoignable","Cannot reach the server")
func txt(par: Control, s: String, z := 18, b := false, col := Color(0.82,0.9,1)) -> Label: var l := UI.label(s,z,b,col); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; par.add_child(l); return l
func open() -> void:
	M.scr = "account"; sure = ""; var c: Control = M.frame(A("الأصدقاء","Amis","Friends") if Cloud.has() else A("حساب اللاعب","Compte joueur","Player account"),"users",M.home,0.6)
	if code != "": _code(c)
	elif not Cloud.has(): _sign(c)
	elif not Cloud.clash.is_empty(): _clash(c)
	elif mode == 9: _erase(c)
	else: _main(c)
func _box(c: Control, w: float, h: float) -> VBoxContainer: var p := UI.panel(); var v := UI.vb(10); p.add_child(v); UI.put(c,p,[0.5,0,0.5,0],[-w/2,88,w/2,88+h]); return v
func _sign(c: Control) -> void: # the fields are at the top: the keyboard covers the lower half
	mode = clampi(mode,0,2); var v := _box(c,860,330); M.opts(v,[A("دخول","Connexion","Sign in"),A("حساب جديد","Nouveau compte","New account"),A("نسيت كلمة السر","Mot de passe oublié","Forgot password")],mode,func(i): mode = i; say = ""; open(),3,266)
	var h := UI.hb(10); v.add_child(h); var n: LineEdit = M._edit(h,A("اسم اللاعب","Nom du joueur","Player name"),410); n.max_length = 16; var k: LineEdit = null
	if mode == 2: k = M._edit(h,A("رمز الاسترجاع","Code de secours","Recovery code"),410); k.max_length = 16
	var p: LineEdit = M._edit(h if mode != 2 else v,A("كلمة سر جديدة","Nouveau mot de passe","New password") if mode > 0 else A("كلمة السر","Mot de passe","Password"),410); p.secret = true; p.max_length = 64; p.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_PASSWORD
	var go := func():
		if busy: return
		busy = true; M.toast(A("لحظة...","Un instant...","One moment...")); var r: Dictionary = await ([Cloud.login.bind(n.text,p.text),Cloud.signup.bind(n.text,p.text),Cloud.reset.bind(n.text,k.text if k else "",p.text)][mode] as Callable).call(); busy = false
		if r.has("err"): say = err(str(r.err)); M.toast(say)
		else: say = ""; mode = 0; code = str(r.get("code","")); await _apply(); if M.scr == "account" or code != "": open()
	v.add_child(UI.btn([A("دخول","Se connecter","Sign in"),A("إنشاء الحساب","Créer le compte","Create the account"),A("تغيير كلمة السر","Changer le mot de passe","Change the password")][mode],UI.GRN,go,"check",Vector2(830,54),24))
	txt(v,A("الحساب مجاني ولا يحتاج بريدا أو رقم هاتف. يحفظ تقدمك ويجمعك بأصدقائك. لا تستعمل كلمة سر تستعملها في مكان آخر.","Compte gratuit, sans e-mail ni téléphone. Il garde votre progression et vos amis. N'utilisez pas un mot de passe déjà utilisé ailleurs.","Free account, no e-mail or phone number. It keeps your progress and friends. Do not reuse a password from elsewhere."))
func _code(c: Control) -> void:
	var v := _box(c,860,380); txt(v,A("رمز الاسترجاع","Code de secours","Recovery code"),26,true,UI.YEL); var l := txt(v,code.substr(0,4)+"-"+code.substr(4,4)+"-"+code.substr(8,4),46,true,Color.WHITE); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.text_direction = Control.TEXT_DIRECTION_LTR
	txt(v,A("اكتبه أو صوّره الآن. هو الطريقة الوحيدة لاسترجاع الحساب إذا نسيت كلمة السر، ولن يظهر مرة أخرى.","Notez-le maintenant. C'est le seul moyen de récupérer le compte si vous oubliez le mot de passe. Il ne sera plus affiché.","Write it down now. It is the only way back if you forget the password, and it is not shown again."),20)
	v.add_child(UI.btn(A("نسخ","Copier","Copy"),UI.BLU,func(): DisplayServer.clipboard_set(code); M.toast("✓"),"",Vector2(830,50),21)); v.add_child(UI.btn(A("حفظته","C'est noté","I have saved it"),UI.GRN,func(): code = ""; open(),"check",Vector2(830,54),24))
func _clash(c: Control) -> void:
	var v := _box(c,860,360); txt(v,A("تقدمان مختلفان، أيهما تريد؟","Deux progressions différentes","Two different progresses"),26,true,UI.YEL); var q: Dictionary = Cloud.clash
	var d := func(co, km) -> String: return "%s  ·  %.1f km"%[G.money(int(co)),float(km)]
	txt(v,A("في السحابة: ","Dans le cloud : ","In the cloud: ")+d.call(q.get("coins",0),q.get("km",0))+"  ·  "+Time.get_datetime_string_from_unix_time(int(q.get("at",0))+int(Time.get_time_zone_from_system().bias)*60,true).left(16),21); txt(v,A("على هذا الهاتف: ","Sur ce téléphone : ","On this phone: ")+d.call(G.s.coins,G.s.km),21)
	txt(v,A("ما لا تختاره يُستبدل نهائيا.","L'autre sera remplacée définitivement.","The other one is replaced for good."),18)
	v.add_child(UI.btn(A("استعمل تقدم السحابة","Prendre celle du cloud","Use the cloud one"),UI.BLU,_cloud,"",Vector2(830,54),22))
	v.add_child(UI.btn(A("احتفظ بتقدم هذا الهاتف","Garder celle du téléphone","Keep this phone's"),UI.GRN,_phone,"",Vector2(830,54),22))
func _apply() -> void: # the progress has changed: city, car and clothes too
	if int(G.s.region) != G.region: M.unstage(); await M._load(clampi(int(G.s.region),0,G.REG.size()-1)); M.scr = "account"
	else: M.P.refresh(); M.P.pose_menu()
func _erase(c: Control) -> void:
	var v := _box(c,860,280); txt(v,A("حذف الحساب نهائيا","Supprimer le compte","Delete the account"),26,true,UI.RED.lightened(0.3)); txt(v,A("يُحذف الاسم والأصدقاء ونسخة السحابة. يبقى تقدمك على هذا الهاتف.","Nom, amis et copie cloud supprimés. La progression reste sur ce téléphone.","Name, friends and cloud copy are removed. Progress stays on this phone."),20)
	var h := UI.hb(10); v.add_child(h); var p: LineEdit = M._edit(h,A("كلمة السر","Mot de passe","Password"),410); p.secret = true; h.add_child(UI.btn(A("حذف","Supprimer","Delete"),UI.RED,func(): _del(p.text),"x",Vector2(410,50),21)); v.add_child(UI.btn(A("رجوع","Retour","Back"),UI.SLT,func(): mode = 0; open(),"",Vector2(830,50),21))
func _main(c: Control) -> void:
	var row := UI.hb(20); var p := UI.panel(); p.custom_minimum_size = Vector2(440,560); var v := UI.vb(9); p.add_child(v); row.add_child(p)
	txt(v,A("أضف صديقا باسمه","Ajouter un ami","Add a friend by name"),23,true,UI.YEL); var h := UI.hb(10); v.add_child(h); var n: LineEdit = M._edit(h,A("اسم اللاعب","Nom du joueur","Player name"),255); n.max_length = 16
	h.add_child(UI.btn(A("إضافة","Ajouter","Add"),UI.GRN,func(): _add(n),"",Vector2(140,50),19))
	var sc := ScrollContainer.new(); sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; sc.size_flags_vertical = Control.SIZE_EXPAND_FILL; var asks := UI.vb(8); asks.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sc.add_child(asks); v.add_child(sc)
	v.add_child(UI.label(A("حسابك: ","Votre compte : ","Your account: ")+Cloud.nick,20,true)); var sv := txt(v,"",16); v.add_child(UI.btn(A("احفظ التقدم الآن","Sauvegarder","Save progress now"),UI.BLU,_save,"check",Vector2(405,46),19))
	var h2 := UI.hb(9); v.add_child(h2); h2.add_child(UI.btn(A("خروج","Déconnexion","Sign out"),UI.SLT,_out,"",Vector2(198,42),17)); h2.add_child(UI.btn(A("حذف الحساب","Supprimer","Delete account"),Color(0.35,0.10,0.14),func(): mode = 9; open(),"",Vector2(198,42),17))
	var p2 := UI.panel(); p2.custom_minimum_size = Vector2(680,560); var w := UI.vb(9); p2.add_child(w); var s2 := ScrollContainer.new(); s2.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; s2.size_flags_vertical = Control.SIZE_EXPAND_FILL; var list := UI.vb(9); list.size_flags_horizontal = Control.SIZE_EXPAND_FILL; s2.add_child(list); w.add_child(s2); row.add_child(p2); UI.put(c,row,[0.5,0,0.5,0],[-570,88,570,648])
	var sig := "?"; Cloud.beat()
	while is_instance_valid(list) and M.scr == "account":
		if is_instance_valid(sv): sv.text = A("آخر حفظ في السحابة: ","Dernière sauvegarde : ","Last cloud save: ")+("—" if Cloud.at == 0 else Time.get_datetime_string_from_unix_time(Cloud.at+int(Time.get_time_zone_from_system().bias)*60,true).left(16))
		var ns := str(Cloud.st)+sure+str(Cloud.live); if ns != sig: sig = ns; _lists(asks,list)
		await M.get_tree().create_timer(0.3).timeout
func _lists(asks: Control, list: Control) -> void:
	for q in asks.get_children()+list.get_children(): q.queue_free()
	for q in Cloud.st.asks:
		var h := UI.hb(8); h.add_child(UI.label(str(q.name),20,true)); h.add_child(UI.spacer()); h.add_child(UI.btn("",UI.GRN,_answer.bind(q.id,true),"check",Vector2(62,44),18)); h.add_child(UI.btn("",UI.RED,_answer.bind(q.id,false),"x",Vector2(62,44),18)); asks.add_child(UI.label(A("يريد صداقتك:","Demande d'ami :","Wants to be friends:"),17)); asks.add_child(h)
	for q in Cloud.st.sent: var h := UI.hb(8); h.add_child(UI.label(str(q.name),18)); h.add_child(UI.spacer()); h.add_child(UI.label(A("في انتظار الرد","En attente","Waiting"),16,false,Color(0.7,0.76,0.88))); h.add_child(UI.btn("",UI.SLT,_drop.bind(q.id),"x",Vector2(50,38),16)); asks.add_child(h)
	if not Cloud.live and Cloud.st.friends.is_empty(): txt(list,A("جارٍ الاتصال...","Connexion...","Connecting..."),20); return
	if Cloud.st.friends.is_empty(): txt(list,A("لا أصدقاء بعد. أعط صديقك اسمك «%s» أو أضفه باسمه.","Pas encore d'amis. Donnez votre nom « %s » ou ajoutez le leur.","No friends yet. Give your name \"%s\" or add theirs.")%Cloud.nick,20)
	for f in Cloud.st.friends: list.add_child(card(f,false))
func card(f: Dictionary, ing: bool) -> Control: # one friend: where they are, join their room, invite them
	var p := UI.panel(Color(0.08,0.15,0.28,0.9),12); var h := UI.hb(9); p.add_child(h); var on: bool = f.on; var v := UI.vb(1); h.add_child(UI.Ico.new("person",34,UI.GRN.lightened(0.3) if on else Color(0.5,0.55,0.65))); h.add_child(v); v.add_child(UI.label(str(f.name),20,true))
	var m := int(f.ago)/60; v.add_child(UI.label((G.tr3(G.REG[clampi(int(f.region),0,G.REG.size()-1)].n)+(A(" · في غرفة"," · en salon"," · in a room") if f.room != null else "")) if on else A("غير متصل","Hors ligne","Offline")+(" · %d "%m+A("د","min","min") if m < 60 else " · %d "%(m/60)+A("س","h","h") if m < 1440 else " · %d "%(m/1440)+A("يوم","j","d")),15,false,Color(0.75,0.84,1))); h.add_child(UI.spacer())
	if on and f.room != null and f.room != Cloud.room(): h.add_child(UI.btn(A("انضم","Rejoindre","Join"),UI.YEL if f.inv else UI.GRN,_go.bind(str(f.room),ing),"",Vector2(130,44),17,0.0))
	elif on and f.room == null: h.add_child(UI.btn(A("ادعُه","Inviter","Invite"),UI.PUR,_invite.bind(f.id,ing),"",Vector2(130,44),17,0.0))
	if not ing: h.add_child(UI.btn(A("تأكيد؟","Sûr ?","Sure?") if sure == str(f.id) else "",UI.RED if sure == str(f.id) else UI.SLT,_rem.bind(str(f.id)),"" if sure == str(f.id) else "x",Vector2(100 if sure == str(f.id) else 50,44),16,0.0))
	return p
func _answer(id: String, yes: bool) -> void: await Cloud.me("dz_answer",{"id":id,"yes":yes}); Cloud.beat()
func _drop(id: String) -> void: await Cloud.me("dz_drop",{"id":id}); Cloud.beat()
func _invite(id: String, ing: bool) -> void: # opens a room first when there is none
	if busy: return
	busy = true
	if Cloud.room() == null and not ing: M.scr = "multi"; await M._nethost()
	if Cloud.room() == null: busy = false; M.toast(A("افتح غرفة عبر الإنترنت أولا","Ouvrez d'abord un salon en ligne","Open an online room first")); return
	await Cloud.beat(); var r: Dictionary = await Cloud.me("dz_invite",{"id":id}); busy = false; M.toast(err("slow" if str(r.err) == "slow" else "net") if r.has("err") else A("أُرسلت الدعوة","Invitation envoyée","Invitation sent"))
func _cloud() -> void:
	if busy: return
	busy = true; var g: bool = await Cloud.use_cloud(); busy = false
	if g: await _apply()
	else: M.toast(err("net"))
	open()
func _phone() -> void:
	if busy: return
	busy = true; await Cloud.use_phone(); busy = false; open()
func _del(p: String) -> void:
	if busy: return
	busy = true; var r: Dictionary = await Cloud.erase(p); busy = false
	if r.has("err"): M.toast(err(str(r.err)))
	else: mode = 0; M.toast("✓"); open()
func _add(n: LineEdit) -> void:
	if busy or n.text.strip_edges() == "": return
	busy = true; var r: Dictionary = await Cloud.me("dz_ask",{"name":n.text}); busy = false
	if r.has("err"): M.toast(err(str(r.err))); return
	M.toast(A("أصبحتما صديقين","Vous êtes amis","You are friends now") if str(r.ok) == "friends" else A("أُرسل الطلب","Demande envoyée","Request sent"))
	if is_instance_valid(n): n.text = ""
	Cloud.beat()
func _save() -> void:
	G.save(); var e: String = await Cloud.push()
	if e == "old": open()
	else: M.toast(A("حُفظ في السحابة","Sauvegardé","Saved in the cloud") if e == "" else err(e))
func _out() -> void: # signing out with unsaved progress must not lose it silently: it stays on this phone
	if busy: return
	busy = true; await Cloud.logout(); busy = false
	if M.scr == "account": open()
func _go(c: String, ing: bool) -> void:
	if ing: M._ingame = false; M.P.clear_mission(); Net.leave(); G.save(); M.home()
	M._netjoin(c)
func _rem(id: String) -> void:
	if sure != id: sure = id; return
	sure = ""; _drop(id)
