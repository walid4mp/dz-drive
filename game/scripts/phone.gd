extends Node
# The player's phone: number, contacts, calls for two or more, messages and groups, over its own connection to the game server (tools/relay/phone.js).
# It belongs to no room and no scene: a call goes on while driving, changing region or opening any screen. Voice here is never mixed with the nearby voice of voice.gd.
signal changed; signal note(k: String, t: String, a: Dictionary); signal rang(on: bool); signal tick
const DIR := "user://ph_img"; const RATE := 12000.0; const N := 480; const VOX := 247
var d := {}; var num := 0; var up := false; var why := "wait"; var ring := {}; var call := {}; var since := 0; var timed := false; var lost := 0; var pres := {}; var pics := {}; var glive := {}; var found := []; var sock: WebSocketPeer; var http: HTTPRequest; var who := ""
var mic := true; var deaf := false; var hold := false; var talk := {}; var out := {}; var got := 0; var sent := 0; var tap = null; var _back := 1.0; var _wait := 2.5; var _rx := 0; var _tx := 0; var _acc := PackedFloat32Array(); var _step := 0.0; var _seq := 0; var _pr := 0; var _ix := 0; var _hang := 0; var _heard := 0; var _bell := 0.0; var _dirty := false; var _sv := 0.0; var _prt := 0.0; var _cid := 0; var _fails := 0; var level := 0.0
# ------------------------------------------------------------ what is kept on this phone
func blank() -> Dictionary: return {"card":"","con":{},"block":{},"log":[],"chats":{},"grps":{},"ginv":[],"asks":[],"notes":[],"pic":"","wall":0,"wallf":"","shots":[],"set":{"on":true,"who":0,"grp":0,"dnd":false,"busy":false,"hide":false,"seen":true,"snd":true,"vib":true,"ban":true,"ptt":false,"ear":false,"vol":1.0}}
func file() -> String: return "user://phone.json" if who == "" else "user://phone_%s.json"%who.md5_text().left(12)
func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(DIR); _build(); who = Cloud.nick if Cloud.has() else ""; _load(); Cloud.changed.connect(_account); get_tree().on_request_permissions_result.connect(func(_p,_g): changed.emit())
	var b := AudioServer.bus_count; AudioServer.add_bus(b); AudioServer.set_bus_name(b,"Phone"); volume(float(d.set.vol))
func _load() -> void:
	d = blank(); num = 0; if FileAccess.file_exists(file()):
		var q = JSON.parse_string(FileAccess.get_file_as_string(file())); if q is Dictionary:
			for k in q: if d.has(k) and typeof(d[k]) == typeof(q[k]): if k != "set": d[k] = q[k]
			if q.get("set") is Dictionary: for k in q.set: if d.set.has(k): d.set[k] = q.set[k]
	num = str(d.card).get_slice(".",0).to_int()
func save() -> void: _dirty = true
func _flush() -> void: _dirty = false; var f := FileAccess.open(file(),FileAccess.WRITE); if f: f.store_string(JSON.stringify(d))
func _account() -> void: # signed in or out: each account has its own phone
	var n: String = Cloud.nick if Cloud.has() else ""; if n == who: return
	bye(); _flush(); var guest := d; var was := who; who = n
	if n != "" and was == "" and not FileAccess.file_exists(file()): d = guest; _flush(); DirAccess.remove_absolute("user://phone.json") # the number and its messages move into the account
	else: _load()
	num = str(d.card).get_slice(".",0).to_int(); _drop(); _wait = 0.3; changed.emit()
func _notification(w: int) -> void:
	if w == NOTIFICATION_APPLICATION_PAUSED or w == NOTIFICATION_WM_CLOSE_REQUEST or w == NOTIFICATION_EXIT_TREE:
		if _dirty: _flush()
		if w != NOTIFICATION_APPLICATION_PAUSED and up and not call.is_empty(): if send({"t":"bye"}): sock.poll()
	elif w == NOTIFICATION_APPLICATION_RESUMED: _rx = Time.get_ticks_msec(); _wait = minf(_wait,0.2)
# ------------------------------------------------------------ connection
func base() -> String: return Net.relay().trim_suffix("/") if d.set.on and (not OS.has_environment("AUTOTEST") or OS.has_environment("DZ_RELAY")) else ""
func on(v: bool) -> void:
	if not v: bye(); why = "off"
	d.set.on = v; save(); _drop(); _wait = 0.1; _back = 1.0; changed.emit()
func _drop() -> void: up = false; if sock: sock.close(); sock = null
func _dial() -> void: # the long secret goes in an HTTPS body; the socket gets a ticket good for one use within a minute
	if base() == "": why = "off"; _wait = 2.0; return
	_wait = 1e9; http = HTTPRequest.new(); http.timeout = 75.0; add_child(http); var h := http; var a := {}; if str(d.card) != "": a.card = d.card
	if who != "": a.token = Cloud.token
	if h.request(base().replace("wss://","https://").replace("ws://","http://")+"/phone/ticket",["Content-Type: application/json"],HTTPClient.METHOD_POST,JSON.stringify(a)) != OK: h.queue_free(); _again("net"); return
	var r: Array = await h.request_completed; h.queue_free(); var q = JSON.parse_string((r[3] as PackedByteArray).get_string_from_utf8()) if r[0] == HTTPRequest.RESULT_SUCCESS else null
	if r[0] == HTTPRequest.RESULT_SUCCESS and r[1] == 404: _again("none"); return
	if not q is Dictionary: _again("net"); return
	if q.has("err"):
		if q.err == "wait": _wait = 1.0; return
		if q.err == "card" and who == "": d.erase("oldcard"); d.card = ""; num = 0; save(); _wait = 1.0; return # the server no longer knows this number
		_again(str(q.err)); return
	if not q.has("ticket"): _again("net"); return
	if str(q.card) != str(d.card): d.card = str(q.card); save()
	num = int(q.num); if sock: sock.close()
	sock = WebSocketPeer.new(); sock.inbound_buffer_size = 1 << 20; sock.outbound_buffer_size = 1 << 18; _rx = Time.get_ticks_msec(); if sock.connect_to_url(base()+"/phone?t="+str(q.ticket)) != OK: sock = null; _again("net"); return
	_wait = 1e9; _fails = 0; changed.emit()
func _again(w: String) -> void: why = w; _fails += 1; _wait = _back; _back = minf(_back*1.8,20.0 if call.is_empty() else 5.0); changed.emit()
func send(o: Dictionary) -> bool:
	if not sock or sock.get_ready_state() != WebSocketPeer.STATE_OPEN: return false
	_tx = Time.get_ticks_msec(); return sock.send_text(JSON.stringify(o)) == OK
func hello() -> void: send({"t":"me","name":str(G.s.name).left(16),"set":d.set,"block":d.block.keys().map(func(k): return int(k)),"con":d.con.keys().map(func(k): return int(k)),"pic":d.pic,"grps":d.grps.values().map(func(g): return {"g":g.g,"sig":g.sig}),"call":call.get("id",null)})
func push() -> void:
	save(); if up: hello()
	changed.emit()
func _process(dt: float) -> void:
	var t := Time.get_ticks_msec(); _wait -= dt; _sv -= dt; if _dirty and _sv < 0: _sv = 1.5; _flush()
	if _wait <= 0.0: _dial()
	if sock:
		sock.poll(); var st := sock.get_ready_state()
		if st == WebSocketPeer.STATE_OPEN:
			if not up and why != "hi": why = "hi"; hello()
			while sock and sock.get_available_packet_count() > 0:
				var p := sock.get_packet(); _rx = t; if not sock.was_string_packet(): _voice(p); continue
				var o = JSON.parse_string(p.get_string_from_utf8()); if o is Dictionary: _on(o)
			if not sock: return
			var live := not call.is_empty(); if up and t-_tx > (4000 if live else 20000): send({"t":"p"})
			if t-_rx > (9000 if live else 45000): _cut("net")
		elif st == WebSocketPeer.STATE_CLOSED: var c := sock.get_close_code(); _cut("other" if c == 4002 else "net"); if c == 4002: call = {}; lost = 0; _wait = 1e9
		elif t-_rx > 20000: _cut("net")
	if not call.is_empty() and lost > 0 and t-lost > 60000: _over("lost")
	if not ring.is_empty():
		_bell -= dt
		if _bell <= 0.0:
			_bell = 1.9; if d.set.vib: Input.vibrate_handheld(500)
			if d.set.snd: G.snd("ring",0.9)
	if not call.is_empty(): tick.emit()
func _cut(w: String) -> void:
	var was := up; _drop(); why = w; _wait = _back; _back = minf(_back*1.8,20.0 if call.is_empty() else 5.0); if not ring.is_empty(): ring = {}; rang.emit(false)
	if not call.is_empty() and lost == 0: lost = Time.get_ticks_msec(); _note("lost",T("انقطع الاتصال، جارٍ إعادة الاتصال...","Connexion perdue, reconnexion...","Connection lost, reconnecting..."))
	if was: changed.emit()
func T(a: String, b: String, c: String) -> String: return [a,b,c][int(G.s.lang)]
# ------------------------------------------------------------ what the server tells
func key(o: Dictionary) -> String: return "g"+str(o.g) if str(o.get("g","")) != "" else str(int(o.num))
func name_of(n: int, given := "") -> String: var k := str(n); return str(d.con[k].n) if d.con.has(k) else given if given != "" else fmt(n)
static func fmt(n: int) -> String: var s := str(n); return "%s-%s-%s"%[s.left(3),s.substr(3,3),s.substr(6)] if s.length() == 9 else "---"
func _on(o: Dictionary) -> void:
	if o.has("q"):
		send({"t":"ack","q":[o.q]}); if d.notes.any(func(x): return x.get("q","") == o.q): return
	match str(o.t):
		"p": return
		"hi":
			up = true; why = ""; _back = 1.0; num = int(o.num); if lost > 0: _note("back",T("عاد الاتصال","Connexion rétablie","Connection is back"))
			lost = 0; for k in d.chats: for m in d.chats[k].m: if int(m.s) == 0: _post(k,m)
			if not call.is_empty(): _state()
		"ring": ring = o; _bell = 0.0; rang.emit(true)
		"stop": if ring.get("id","") == o.id: ring = {}; rang.emit(false)
		"call":
			var first: bool = call.get("id","") != o.id; if first: mic = true; deaf = false; talk.clear(); _acc.clear(); _logstart(o); ask_mic()
			if ring.get("id","") == o.id: ring = {}; rang.emit(false)
			o.lx = {}; for m in o.m: o.lx[int(m.ix)] = int(m.n); if m.h != "" and not pics.has(m.h): send({"t":"pic","num":int(m.n)})
			call = o; since = Time.get_ticks_msec()-int(o.sec)*1000; timed = int(o.sec) > 0 or o.m.filter(func(m): return m.s == "in").size() > 1; lost = 0; if first: _state()
		"end":
			if call.get("id","") == o.id: _over(str(o.why),int(o.sec))
			if ring.get("id","") == o.id: ring = {}; rang.emit(false)
		"ev": _event(o)
		"res": _res(o)
		"miss": _log({"k":2,"num":int(o.num),"n":str(o.name),"at":int(o.at)/1000,"sec":0,"grp":o.grp,"title":o.title,"g":o.g,"new":true}); _note("miss",T("مكالمة فائتة من ","Appel manqué de ","Missed call from ")+name_of(int(o.num),str(o.name)),o)
		"pr": for k in o.o: pres[k] = o.o[k]; if o.o[k].h != "" and not pics.has(o.o[k].h): send({"t":"pic","num":int(k)})
		"pic": var im := Image.new(); if im.load_jpg_from_buffer(Marshalls.base64_to_raw(str(o.pic))) == OK and im.get_width() <= 256 and im.get_height() <= 256: pics[o.h] = ImageTexture.create_from_image(im)
		"fi": found = o.L; for x in found: if x.h != "" and not pics.has(x.h): send({"t":"pic","num":int(x.num)})
		"fr":
			if d.con.get(str(int(o.num)),{}).get("fr",false): accept(int(o.num),str(d.con[str(int(o.num))].n),true)
			elif not d.block.has(str(int(o.num))) and not d.asks.any(func(x): return int(x.num) == int(o.num)): d.asks.append({"num":int(o.num),"n":str(o.name)}); _note("fr",str(o.name)+T(" يريد إضافتك"," veut vous ajouter"," wants to add you"),o)
		"fy": add(int(o.num),str(o.name),true); _note("fy",str(o.name)+T(" قبل صداقتك"," a accepté"," accepted"),o)
		"msg": _msg(o)
		"sent":
			for k in d.chats: for m in d.chats[k].m: if str(m.get("c","")) == str(o.c): m.erase("c"); m.s = 1 if o.ok else -1; m.id = o.get("id",""); m.at = int(o.get("at",m.at*1000))/1000
			if not o.ok: _res({"why":o.why,"num":0})
		"rc": var c: Dictionary = d.chats.get(str(int(o.num)),{}); if not c.is_empty(): for m in c.m: if m.me and m.id in o.ids: m.s = maxi(int(m.s),int(o.s)+1)
		"grp":
			var id: String = o.g.id; var old: Dictionary = d.grps.get(id,{}); if not old.is_empty() and int(old.g.rev) > int(o.g.rev): return
			d.grps[id] = {"g":o.g,"sig":o.sig}; d.ginv = d.ginv.filter(func(x): return x.g != id); chat("g"+id); if not old.is_empty(): for n in o.g.m: if not old.g.m.has(n): _note("join",str(o.g.nm.get(str(int(n)),""))+T(" انضم إلى "," a rejoint "," joined ")+str(o.g.name))
		"gout":
			if d.grps.has(o.g) and int(d.grps[o.g].g.rev) <= int(o.rev): _note("gout",T("لم تعد في مجموعة ","Vous n'êtes plus dans ","You are no longer in ")+str(d.grps[o.g].g.name)); d.grps.erase(o.g); glive.erase(o.g)
		"ginv": if not d.ginv.any(func(x): return x.g == o.g): d.ginv.append({"g":o.g,"title":o.title,"num":int(o.num),"n":str(o.name)}); _note("ginv",name_of(int(o.num),str(o.name))+T(" يدعوك إلى مجموعة "," vous invite dans "," invites you to the group ")+str(o.title),o)
		"glive":
			if int(o.n) > 0: glive[o.g] = {"id":o.id,"n":int(o.n)}
			else: glive.erase(o.g)
		"rep": _note("ok",T("وصل البلاغ. شكرا لك","Signalement envoyé","Report sent, thank you"))
	save(); changed.emit()
func _res(o: Dictionary) -> void:
	var n := name_of(int(o.num),str(o.get("name",""))) if int(o.get("num",0)) > 0 else ""; var w := str(o.why); var s := why_text(w); _note("res",(n+": " if n != "" else "")+s,o); if int(o.get("num",0)) > 0 and not o.has("soft") and w in ["off","busy","dnd","priv","none"]: _log({"k":1,"num":int(o.num),"n":str(o.get("name","")),"at":int(Time.get_unix_time_from_system()),"sec":0,"grp":false,"title":"","g":"","why":w})
func why_text(w: String) -> String:
	match w:
		"off": return T("غير متصل الآن","n'est pas joignable","cannot be reached now")
		"busy": return T("في مكالمة أخرى","est déjà en appel","is in another call")
		"dnd": return T("مفعّل عدم الإزعاج","ne veut pas être dérangé","does not want to be disturbed")
		"priv": return T("لا يستقبل إلا من جهات اتصاله","n'accepte que ses contacts","only accepts their contacts")
		"none": return T("لا يوجد هذا الرقم","ce numéro n'existe pas","there is no such number")
		"no": return T("رفض المكالمة","a refusé","declined")
		"late": return T("لم يرد","pas de réponse","no answer")
		"full": return T("المكالمة ممتلئة","complet","is full")
		"right": return T("هذا للمسؤول فقط","réservé à l'administrateur","only an admin can do that")
		"slow": return T("محاولات كثيرة، انتظر قليلا","trop d'essais, patientez","too many tries, wait a little")
		"over": return T("انتهت المكالمة أو الدعوة","c'est terminé","it is over")
		"incall": return T("أنت في مكالمة بالفعل","vous êtes déjà en appel","you are already in a call")
		"bad": return T("تعذر الإرسال","envoi impossible","could not be sent")
	return w
func _event(o: Dictionary) -> void:
	var n := name_of(int(o.num),str(o.name)); var k := str(o.k); var m := {"join":[" انضم إلى المكالمة"," a rejoint l'appel"," joined the call"],"left":[" غادر المكالمة"," a quitté l'appel"," left the call"],"no":[" رفض الدعوة"," a refusé"," declined"],"late":[" لم يرد"," n'a pas répondu"," did not answer"],"lost":[" انقطع اتصاله"," a perdu la connexion"," lost the connection"],"back":[" عاد إلى المكالمة"," est de retour"," is back"],"gone":[" خرج بعد انقطاع طويل"," est parti"," is gone"],"kick":[" أزاله المسؤول"," a été retiré"," was removed"],"bye":[" ألغى"," a annulé"," cancelled"],"muted":[" كتم ميكروفونك"," a coupé votre micro"," muted you"],"unmuted":[" أعاد لك الكلام"," vous rend la parole"," unmuted you"]}
	if m.has(k): _note("ev",n+T(m[k][0],m[k][1],m[k][2]),o)
func _note(k: String, t: String, a := {}) -> void:
	if not k in ["ev","res","ok"]: d.notes.push_front({"k":k,"t":t,"at":int(Time.get_unix_time_from_system()),"q":a.get("q",""),"key":key(a) if k == "msg" else ""}); d.notes = d.notes.slice(0,40); save()
	if d.set.snd and k in ["msg","fr","ginv","miss"] and not d.set.dnd: G.snd("ding",0.6)
	if d.set.vib and k in ["msg","fr","ginv","miss","lost"] and not d.set.dnd: Input.vibrate_handheld(120)
	note.emit(k,t,a)
func _log(e: Dictionary) -> void: d.log.push_front(e); d.log = d.log.slice(0,100); save()
func missed() -> int: return d.log.filter(func(e): return e.get("new",false)).size()
# ------------------------------------------------------------ calls
var _me_out := false
func _logstart(o: Dictionary) -> void:
	var others: Array = o.m.filter(func(m): return int(m.n) != num); var n := int(others[0].n) if others.size() > 0 else 0; _log({"k":1 if _me_out else 0,"num":n,"n":str(others[0].name) if n else "","at":int(Time.get_unix_time_from_system()),"sec":0,"grp":o.grp,"title":o.name,"g":o.g,"id":o.id}); _me_out = false
func _over(w: String, sec := -1) -> void:
	for e in d.log: if e.get("id","") == call.get("id","?"): e.sec = sec if sec >= 0 else secs(); if w in ["no","late"]: e.why = w
	_play_end(); var one: bool = not call.get("grp",false); call = {}; lost = 0; talk.clear(); if w == "kick": _note("ev",T("أزالك المسؤول من المكالمة","Retiré de l'appel","You were removed from the call"))
	elif w == "lost": _note("ev",T("انتهت المكالمة بسبب انقطاع الاتصال","Appel terminé : connexion perdue","Call ended: connection lost"))
	elif one and w in ["no","late"]: _note("ev",why_text(w))
	elif one: _note("ev",T("انتهت المكالمة","Appel terminé","Call ended"))
	save(); changed.emit()
func _play_end() -> void:
	for k in out: out[k].p.queue_free()
	out.clear(); if d.set.snd: G.snd("beep",0.4)
func secs() -> int: return (Time.get_ticks_msec()-since)/1000 if timed else 0
func incall() -> bool: return not call.is_empty()
func me_in() -> Dictionary:
	for m in call.get("m",[]): if int(m.n) == num: return m
	return {}
func boss() -> bool: return incall() and (int(call.host) == num or d.grps.has(call.g) and d.grps[call.g].g.adm.any(func(x): return int(x) == num))
func dial(to: Array, title := "", g := "", grp := false) -> void:
	if not up: _note("res",state_text()); return
	if incall(): _note("res",why_text("incall")); return
	_me_out = true; send({"t":"call","to":to,"name":title,"g":g if g != "" else null,"grp":grp})
func answer() -> void: if not ring.is_empty(): send({"t":"yes","id":ring.id})
func refuse() -> void: if not ring.is_empty(): send({"t":"no","id":ring.id}); _log({"k":0,"num":int(ring.num),"n":str(ring.name),"at":int(Time.get_unix_time_from_system()),"sec":0,"grp":ring.grp,"title":ring.title,"g":ring.g,"why":"me"}); ring = {}; rang.emit(false); changed.emit()
func bye() -> void: if incall(): send({"t":"bye"}); if not up: _over("bye")
func join(id: String) -> void:
	if incall(): _note("res",why_text("incall"))
	else: send({"t":"join","id":id})
func _state() -> void: send({"t":"mic","on":mic,"deaf":deaf})
func set_mic(v: bool) -> void:
	mic = v; if v: ask_mic()
	_state(); changed.emit()
func set_deaf(v: bool) -> void: deaf = v; _state(); changed.emit()
func volume(v: float) -> void: d.set.vol = v; AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Phone"),linear_to_db(maxf(0.0001,v*1.6))); save()
func ask_mic() -> void: if not Voice.allowed(): OS.request_permission("android.permission.RECORD_AUDIO")
func state_text() -> String:
	if up: return T("متصل","En ligne","Online")
	match why:
		"off": return T("الهاتف مطفأ","Téléphone éteint","Phone is off")
		"other": return T("هاتفك مفتوح على جهاز آخر","Ouvert sur un autre appareil","In use on another device")
		"account": return T("هذا الرقم مرتبط بحساب، سجّل الدخول","Numéro lié à un compte : connectez-vous","This number belongs to an account: sign in")
		"none": return T("خدمة الهاتف غير متوفرة الآن","Service indisponible","Phone service is not available")
		"slow": return T("محاولات كثيرة، انتظر قليلا","Trop d'essais","Too many tries")
	return T("جارٍ الاتصال بالشبكة، قد يستغرق دقيقة","Connexion au réseau, jusqu'à une minute","Looking for the network, up to a minute")
func tell(n: int) -> void: send({"t":"pr","nums":[n]})
func look(L: Array) -> void: if up and L.size() > 0: send({"t":"pr","nums":L.map(func(x): return int(x))})
# ------------------------------------------------------------ contacts, blocking, groups
func add(n: int, nm: String, fr := false) -> void:
	var k := str(n); if n == num or n < 100000000: return
	d.con[k] = {"n":nm.strip_edges().left(20) if nm.strip_edges() != "" else fmt(n),"fr":fr or bool(d.con.get(k,{}).get("fr",false))}; d.asks = d.asks.filter(func(x): return int(x.num) != n); push()
func befriend(n: int, nm: String) -> void: add(n,nm); send({"t":"fr","num":n}); _note("ok",T("أُرسل طلب الصداقة","Demande envoyée","Friend request sent"))
func accept(n: int, nm: String, yes: bool) -> void:
	if yes: add(n,nm,true); send({"t":"fr","num":n,"yes":true})
	else: d.asks = d.asks.filter(func(x): return int(x.num) != n); push()
func forget(n: int) -> void: d.con.erase(str(n)); push()
func block(n: int, nm: String, yes: bool) -> void:
	if yes: d.block[str(n)] = nm; d.asks = d.asks.filter(func(x): return int(x.num) != n)
	else: d.block.erase(str(n))
	push()
func report(n: int, w: String) -> void: send({"t":"rep","num":n,"why":w})
func gset(g: String, k: String, more := {}) -> void: var o := {"t":"gset","g":g,"k":k}; o.merge(more); send(o)
func gyes(g: String, yes: bool) -> void: send({"t":"gyes","g":g,"yes":yes}); d.ginv = d.ginv.filter(func(x): return x.g != g); save(); changed.emit()
# ------------------------------------------------------------ messages; s: -1 refused, 0 waiting, 1 sent, 2 arrived, 3 read
func chat(k: String) -> Dictionary:
	if not d.chats.has(k): d.chats[k] = {"m":[],"un":0,"at":int(Time.get_unix_time_from_system())}
	return d.chats[k]
func title(k: String) -> String: return str(d.grps[k.substr(1)].g.name) if k.begins_with("g") and d.grps.has(k.substr(1)) else T("مجموعة","Groupe","Group") if k.begins_with("g") else name_of(k.to_int(),str(d.chats.get(k,{}).get("n","")))
func unread() -> int:
	var n := 0; for k in d.chats: n += int(d.chats[k].un)
	return n
func say(k: String, kind: String, b) -> void: # b: words, a picture file, or a place
	_cid += 1; var m := {"me":true,"id":"","c":"%d-%d"%[Time.get_ticks_msec(),_cid],"k":kind,"at":int(Time.get_unix_time_from_system()),"s":0}; if kind == "img": m.f = b
	else: m.b = b
	var c := chat(k); c.m.append(m); c.at = m.at; _trim(c); _post(k,m); save(); changed.emit()
func _post(k: String, m: Dictionary) -> void:
	var o := {"t":"msg","k":m.k,"c":m.c}; if k.begins_with("g"): o.g = k.substr(1)
	else: o.to = k.to_int()
	o.b = Marshalls.raw_to_base64(FileAccess.get_file_as_bytes(DIR+"/"+str(m.f))) if m.k == "img" else m.get("b"); if up: send(o)
func _trim(c: Dictionary) -> void: while c.m.size() > 150: var x: Dictionary = c.m.pop_front(); if x.has("f") and not x.f in d.shots: DirAccess.remove_absolute(DIR+"/"+str(x.f))
func _msg(o: Dictionary) -> void:
	var k := key(o); if d.block.has(str(int(o.num))) or k.begins_with("g") and not d.grps.has(k.substr(1)): return
	var c := chat(k); if c.m.any(func(x): return x.id == o.id): return
	var m := {"me":false,"id":str(o.id),"num":int(o.num),"n":str(o.name),"k":str(o.k),"at":int(o.at)/1000,"s":2}; if o.k == "img":
		var raw := Marshalls.base64_to_raw(str(o.b)); var im := Image.new(); if im.load_jpg_from_buffer(raw) != OK or im.get_width() > 1024 or im.get_height() > 1024: return
		m.f = "in_%s.jpg"%str(o.id).validate_filename(); var f := FileAccess.open(DIR+"/"+m.f,FileAccess.WRITE); if f: f.store_buffer(raw); f.close()
	else: m.b = o.b
	c.m.append(m); c.at = m.at; c.un = int(c.un)+1; if not k.begins_with("g"): c.n = str(o.name)
	_trim(c); _note("msg",name_of(int(o.num),str(o.name))+": "+preview(m),o)
func preview(m: Dictionary) -> String:
	match str(m.k):
		"img": return T("صورة","Photo","Photo")
		"loc": return T("موقع: ","Position : ","Location: ")+str(m.b.n)
		"meet": return T("لقاء: ","Rendez-vous : ","Meeting: ")+str(m.b.n)
		"call": return T("دعوة إلى مكالمة","Invitation à un appel","Invitation to a call")
	return str(m.get("b",""))
func seen(k: String) -> void:
	var c := chat(k); if int(c.un) == 0: return
	if not k.begins_with("g"): send({"t":"read","to":k.to_int(),"ids":c.m.filter(func(m): return not m.me).slice(-int(c.un)).map(func(m): return m.id)})
	c.un = 0; save()
func wipe(k: String) -> void: # only on this phone
	var c := chat(k); for m in c.m: if m.has("f") and not m.f in d.shots: DirAccess.remove_absolute(DIR+"/"+str(m.f))
	d.chats.erase(k); save(); changed.emit()
var _tex := {}
func picture(f: String) -> Texture2D:
	if not _tex.has(f): var im := Image.new(); _tex[f] = ImageTexture.create_from_image(im) if FileAccess.file_exists(DIR+"/"+f) and im.load_jpg_from_buffer(FileAccess.get_file_as_bytes(DIR+"/"+f)) == OK else null; if _tex.size() > 60: _tex.erase(_tex.keys()[0])
	return _tex.get(f)
func face(h: String) -> Texture2D: return pics.get(h)
func my_face() -> Texture2D:
	if d.pic == "": return null
	var h := "me"+str(d.pic).md5_text(); if not pics.has(h): var im := Image.new(); if im.load_jpg_from_buffer(Marshalls.base64_to_raw(d.pic)) == OK: pics[h] = ImageTexture.create_from_image(im)
	return pics.get(h)
func set_face(f: String) -> void: # the middle of a picture, 96 dots
	if f == "": d.pic = ""; push(); return
	var im := Image.new(); if im.load_jpg_from_buffer(FileAccess.get_file_as_bytes(DIR+"/"+f)) != OK: return
	var s := mini(im.get_width(),im.get_height()); im = im.get_region(Rect2i((im.get_width()-s)/2,(im.get_height()-s)/2,s,s)); im.resize(96,96,Image.INTERPOLATE_LANCZOS); var q := 0.8; var b := im.save_jpg_to_buffer(q); while b.size() > 6500 and q > 0.2: q -= 0.15; b = im.save_jpg_to_buffer(q)
	d.pic = Marshalls.raw_to_base64(b); push()
func store_shot(im: Image) -> String:
	im.convert(Image.FORMAT_RGB8); var w := 560; im.resize(w,int(w*float(im.get_height())/im.get_width()),Image.INTERPOLATE_LANCZOS); var q := 0.8; var b := im.save_jpg_to_buffer(q); while b.size() > 56000 and q > 0.2: q -= 0.12; b = im.save_jpg_to_buffer(q)
	var n := "cap_%d_%d.jpg"%[int(Time.get_unix_time_from_system()),Time.get_ticks_msec()%1000]; var f := FileAccess.open(DIR+"/"+n,FileAccess.WRITE); if not f: return ""
	f.store_buffer(b); f.close(); d.shots.push_front(n)
	while d.shots.size() > 30: var x: String = d.shots.pop_back(); if x != d.wallf and not d.chats.values().any(func(c): return c.m.any(func(m): return m.get("f","") == x)): DirAccess.remove_absolute(DIR+"/"+x)
	save(); changed.emit(); return n
# ------------------------------------------------------------ voice: 12 kHz, 4 bits a sample (IMA ADPCM), 40 ms packets, about 6 kB a second while speaking
const ST := [7,8,9,10,11,12,13,14,16,17,19,21,23,25,28,31,34,37,41,45,50,55,60,66,73,80,88,97,107,118,130,143,157,173,190,209,230,253,279,307,337,371,408,449,494,544,598,658,724,796,876,963,1060,1166,1282,1411,1552,1707,1878,2066,2272,2499,2749,3024,3327,3660,4026,4428,4871,5358,5894,6484,7132,7845,8630,9493,10442,11487,12635,13899,15289,16818,18500,20350,22385,24623,27086,29794,32767]
var _D := PackedInt32Array(); var _N := PackedInt32Array(); var _T := PackedInt32Array(ST)
func _build() -> void: var J := [-1,-1,-1,-1,2,4,6,8]; for i in 89: for n in 16: var s: int = ST[i]; var v := (s>>3)+(s if n&4 else 0)+((s>>1) if n&2 else 0)+((s>>2) if n&1 else 0); _D.append(-v if n&8 else v); _N.append(clampi(i+int(J[n&7]),0,88))
func pack(x: PackedFloat32Array, g: float) -> PackedByteArray:
	var b := PackedByteArray(); b.resize(VOX); b[0] = 1; b.encode_u16(2,_seq); b.encode_s16(4,_pr); b[6] = _ix; _seq = (_seq+1)&65535; var pr := _pr; var ix := _ix
	for k in N:
		var e := clampi(int(x[k]*g*32000.0),-32000,32000)-pr; var n := 0; if e < 0: n = 8; e = -e
		n |= mini(7,(e<<2)/_T[ix]); var q := ix*16+n; pr = clampi(pr+_D[q],-32768,32767); ix = _N[q]; if k&1: b[7+(k>>1)] |= n<<4
		else: b[7+(k>>1)] = n
	_pr = pr; _ix = ix; return b
func unpack(b: PackedByteArray) -> PackedVector2Array:
	var pr := b.decode_s16(4); var ix := mini(b[6],88); var o := PackedVector2Array(); o.resize(N)
	for k in N: var v := b[7+(k>>1)]; var q := ix*16+((v>>4) if k&1 else (v&15)); pr = clampi(pr+_D[q],-32768,32767); ix = _N[q]; var f := pr/32768.0; o[k] = Vector2(f,f)
	return o
func open_mic() -> bool: return incall() and up and mic and not bool(me_in().get("mut",false)) and (not d.set.ptt or Voice.ptt or hold)
func feed(b: PackedVector2Array, rate: float) -> void: # from the microphone of voice.gd
	if not open_mic(): _acc.clear(); level = 0.0; return
	var r := rate/RATE; var i := _step; var h := r*0.5; var z := b.size()
	while i < z:
		var s := 0.0; var a := maxi(0,int(i-h)); var e := mini(z,int(i+h)+1); for k in range(a,e): s += b[k].x+b[k].y
		_acc.append(s*0.5/maxi(1,e-a)); i += r
	_step = i-z
	while _acc.size() >= N:
		var x := _acc.slice(0,N); _acc = _acc.slice(N); var m := 0.0; for v in x: m = maxf(m,absf(v))
		level = m; var t := Time.get_ticks_msec(); var gate := 0.012 if d.set.ear or t-_heard > 250 else 0.06 # loudspeaker: what the others say must not go back to them
		if m > gate: _hang = t+320
		if t > _hang and not d.set.ptt: continue
		talk[num] = t; if sock and sock.get_current_outbound_buffered_amount() < 12000: sock.send(pack(x,1.5)); sent += 1; _tx = t
func _voice(p: PackedByteArray) -> void:
	if p.size() != VOX or p[0] != 1 or not incall() or deaf: return
	var n: int = call.lx.get(p[1],0); if n == 0 or n == num: return
	var f := unpack(p); var t := Time.get_ticks_msec(); talk[n] = t; got += 1; _heard = t; if tap is Dictionary: tap[n] = tap.get(n,[]); tap[n].append_array(f)
	if not out.has(n): var o := AudioStreamPlayer.new(); var s := AudioStreamGenerator.new(); s.mix_rate = RATE; s.buffer_length = 0.6; o.stream = s; o.bus = "Phone"; add_child(o); o.play(); out[n] = {"p":o,"cap":(o.get_stream_playback() as AudioStreamGeneratorPlayback).get_frames_available()}
	var pb: AudioStreamGeneratorPlayback = out[n].p.get_stream_playback(); if pb == null: return
	var q: int = out[n].cap-pb.get_frames_available(); if q <= 8: var z := PackedVector2Array(); z.resize(1440); pb.push_buffer(z) # a little reserve against uneven arrival
	if q < 5400 and pb.can_push_buffer(N): pb.push_buffer(f)
func talking(n: int) -> bool: return Time.get_ticks_msec()-int(talk.get(n,-9999)) < 350
