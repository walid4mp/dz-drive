extends Node
# Player account over the internet: name and password, friends, a copy of the progress. The address is in data/online.json; empty = not offered.
const FILE := "user://account.json"; const DEV := ["lang","music","sfx","q","sens","hud","tsens","tinv","tcal","wsize","cm","qa"] # these stay on the phone
signal changed; signal invited(nick: String); signal kicked
var base := ""; var key := ""; var token := ""; var nick := ""; var rev := 0; var st := {"friends":[],"asks":[],"sent":[]}; var clash := {}; var at := 0; var tb := 0.0; var tp := 0.0; var work := false; var live := false; var inv := []
func _ready() -> void:
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/online.json")); if d is Dictionary: base = str(d.get("cloud","")); key = str(d.get("key",""))
	if OS.has_environment("DZ_CLOUD"): base = OS.get_environment("DZ_CLOUD"); key = OS.get_environment("DZ_KEY")
	if FileAccess.file_exists(FILE):
		var a = JSON.parse_string(FileAccess.get_file_as_string(FILE)); if a is Dictionary: token = str(a.get("token","")); nick = str(a.get("nick","")); rev = int(a.get("rev",-1))
	tb = 2.0; tp = 20.0
func on() -> bool: return base != ""
func has() -> bool: return base != "" and token != ""
func keep() -> void:
	var f := FileAccess.open(FILE,FileAccess.WRITE); if f: f.store_string(JSON.stringify({"token":token,"nick":nick,"rev":rev}))
func rpc_(fn: String, a: Dictionary) -> Dictionary: # {"err":"net"} when the server cannot be reached; a sleeping free server needs about a minute
	var h := HTTPRequest.new(); h.timeout = 80.0; add_child(h); var hd := ["Content-Type: application/json"]; if key != "": hd.append("apikey: "+key)
	if h.request(base+"/rpc/"+fn,hd,HTTPClient.METHOD_POST,JSON.stringify(a)) != OK: h.queue_free(); return {"err":"net"}
	var r: Array = await h.request_completed; h.queue_free(); if r[0] != HTTPRequest.RESULT_SUCCESS or r[1] != 200: return {"err":"net"}
	var d = JSON.parse_string((r[3] as PackedByteArray).get_string_from_utf8()); return d if d is Dictionary else {"err":"net"}
func me(fn: String, a := {}) -> Dictionary: # a call in my name
	var t := token; var b := a.duplicate(); b.token = t; var r: Dictionary = await rpc_(fn,b)
	if str(r.get("err","")) == "token" and t == token and t != "": forget(); kicked.emit()
	return r
func forget() -> void: token = ""; nick = ""; rev = 0; clash = {}; inv = []; live = false; st = {"friends":[],"asks":[],"sent":[]}; keep(); changed.emit()
# ------------------------------------------------------------ account
func signup(n: String, p: String) -> Dictionary:
	var r: Dictionary = await rpc_("dz_signup",{"name":n,"pass":p})
	if r.has("token"): _in(r); rev = 0; keep(); await push()
	return r
func login(n: String, p: String) -> Dictionary:
	var r: Dictionary = await rpc_("dz_login",{"name":n,"pass":p})
	if r.has("token"): _in(r); await _first()
	return r
func reset(n: String, c: String, p: String) -> Dictionary:
	var r: Dictionary = await rpc_("dz_reset",{"name":n,"code":c,"pass":p})
	if r.has("token"): _in(r); await _first()
	return r
func _in(r: Dictionary) -> void: token = r.token; nick = r.name; rev = -1; clash = {}; keep(); G.s.name = nick; G.save(); beat()
func _first() -> void: # what is in the cloud against what is on this phone
	var g: Dictionary = await me("dz_get"); if g.has("err"): return
	if g.data == null: rev = 0; keep(); await push(); return
	clash = {"rev":int(g.rev),"at":int(g.at),"coins":g.data.get("coins",0),"km":g.data.get("km",0.0)}; if float(G.s.km) < 0.5 and int(G.s.mdone) == 0: await use_cloud()
func logout() -> void:
	await push()
	if token != "": await rpc_("dz_out",{"token":token})
	forget()
func erase(p: String) -> Dictionary:
	var r: Dictionary = await me("dz_delete",{"pass":p})
	if r.has("ok"): forget()
	return r
# ------------------------------------------------------------ progress
func push() -> String: # "" = stored
	if not has() or work: return "busy"
	if not clash.is_empty(): return "old"
	work = true; G.dirty = false; var d: Dictionary = G.s.duplicate(true); for k in DEV: d.erase(k)
	var r: Dictionary = await me("dz_put",{"data":d,"rev":rev}); work = false; tp = 90.0
	if r.has("rev") and not r.has("err"): rev = int(r.rev); at = int(Time.get_unix_time_from_system()); keep(); changed.emit(); return ""
	if str(r.err) == "old": clash = r; changed.emit()
	else: G.dirty = true
	return str(r.err)
func use_cloud() -> bool:
	var g: Dictionary = await me("dz_get"); if g.has("err") or not g.data is Dictionary: return false
	for k in DEV: g.data.erase(k)
	G.take(g.data); G.save(); rev = int(g.rev); at = int(g.at); clash = {}; G.dirty = false; keep(); changed.emit(); return true
func use_phone() -> String: rev = int(clash.get("rev",rev)); clash = {}; keep(); return await push()
# ------------------------------------------------------------ friends
func room() -> Variant: return Net.online().code if Net.active and Net.online() and Net.ok() else null
func beat() -> void:
	tb = 30.0; if not has(): return
	var r: Dictionary = await me("dz_beat",{"region":G.region,"room":room()}); live = not r.has("err"); if r.has("err"): changed.emit(); return
	var was := inv; inv = []; for f in r.friends: if f.inv and f.room != null: inv.append(f.id); if not f.id in was: invited.emit(str(f.name))
	st = r; changed.emit()
func _process(dt: float) -> void:
	if not has(): return
	tb -= dt; tp -= dt
	if tb <= 0.0: beat()
	if tp <= 0.0 and G.dirty and not work and clash.is_empty(): tp = 90.0; push()
