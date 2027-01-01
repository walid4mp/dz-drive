extends Node
# Rooms: on the same Wi-Fi (ENet, UDP broadcast for discovery) or over the internet with a code (RelayPeer).
const PORT := 27015; const DPORT := 27016; const VER := 12
var peers := {}   # id -> {info:Array, st:Array, t:msec}
var active := false; var hosting := false; var rooms := {}; var udp: PacketPeerUDP; var tick := 0.0
signal joined(region: int); signal failed; signal ended; signal said(name: String, idx: int); signal event(id: int, k: String, v); signal paid(a: Array); signal contract(id: int, c: Dictionary); signal comm(a: Array)
var rec := {}; var way := {}; var cv := 0 # host: signed contracts and driven metres per player; cv: leader of my convoy
func _ready() -> void:
	multiplayer.peer_connected.connect(_greet)
	multiplayer.peer_disconnected.connect(func(id): peers.erase(id); rec.erase(id); way.erase(id); if cv == id: leave_convoy())
	multiplayer.connection_failed.connect(func(): leave(); failed.emit())
	multiplayer.server_disconnected.connect(func(): leave(); ended.emit())
func _greet(id: int) -> void:
	_info.rpc_id(id,my_info())
	if last.size() > 0: _rig.rpc_id(id,last)
	if cv != 0: _cv.rpc_id(id,cv)
	if hosting: _room.rpc_id(id,G.region,VER)
func my_info() -> Array: var o: Dictionary = G.s.own[G.s.car]; return [str(G.s.name).left(16),G.s.car,int(o.c),int(o.w),int(o.s),int(o.p),G.s.look.duplicate(),o.get("t",[0,0,0,0,0,0,0,0,0,0]),Gear.ids().map(func(k): return int(G.s.icol.get(k,Gear.ITEMS[k].col))),[uid(),str(G.s.co.get("name","")).left(24),int(G.s.co.get("logo",0)),int(G.s.co.get("col",0))]]
func host() -> bool:
	leave(); var p := ENetMultiplayerPeer.new(); if p.create_server(PORT,7) != OK: return false
	multiplayer.multiplayer_peer = p; active = true; hosting = true; udp = PacketPeerUDP.new(); udp.set_broadcast_enabled(true); return true
func join(ip: String) -> bool:
	leave(); var p := ENetMultiplayerPeer.new(); if p.create_client(ip,PORT) != OK: return false
	multiplayer.multiplayer_peer = p; active = true; return true
# the address of the relay is in data/online.json; empty = online rooms are not offered
var base := ""; var far := {}; var lst := []
func online() -> RelayPeer: return multiplayer.multiplayer_peer as RelayPeer
func relay() -> String:
	if base == "": var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/online.json")); base = OS.get_environment("DZ_RELAY") if OS.has_environment("DZ_RELAY") else str(d.get("relay","")) if d is Dictionary else ""
	return base
func net_host() -> bool: return _net("")
func net_join(c: String) -> bool: return _net(c.strip_edges().to_upper())
func _net(c: String) -> bool:
	leave(); if relay() == "" or c != "" and c.length() != 6: return false
	var p := RelayPeer.new(); if not p.start(relay(),VER,c): return false
	multiplayer.multiplayer_peer = p; active = true; hosting = c == ""; why = ""; return true
static func pack(a: Array) -> PackedByteArray: # one position in 60 bytes: free servers count every megabyte
	var b := PackedByteArray(); b.resize(60); for k in 3: b.encode_float(k*4,a[0][k]); b.encode_float(12+k*4,a[5][k])
	b.encode_float(24,a[1]); b.encode_float(28,a[3]); b.encode_float(32,a[6]); b.encode_float(36,a[10]); b.encode_float(40,a[13]); b.encode_s32(44,int(a[7])); b.encode_s32(48,int(a[14])); b.encode_u16(52,int(a[9])); b[54] = int(a[4])&255; b[55] = int(a[8])&255; b[56] = int(a[11])&255; b[57] = int(a[12])&255; b[58] = 1 if a[2] else 0; return b
static func unpack(b: PackedByteArray) -> Array:
	if b.size() != 60: return []
	return [Vector3(b.decode_float(0),b.decode_float(4),b.decode_float(8)),b.decode_float(24),b[58] == 1,b.decode_float(28),int(b[54]),Vector3(b.decode_float(12),b.decode_float(16),b.decode_float(20)),b.decode_float(32),b.decode_s32(44),int(b[55]),b.decode_u16(52),b.decode_float(36),int(b[56]),int(b[57]),b.decode_float(40),b.decode_s32(48)]
@rpc("any_peer","unreliable_ordered") func _zip(b: PackedByteArray) -> void: _take(multiplayer.get_remote_sender_id(),unpack(b))
var why := "" # reason of the last failure: none, full, version, busy, slow, server, lost, end
func leave() -> void:
	if online(): why = online().why; online().close()
	if multiplayer.multiplayer_peer is ENetMultiplayerPeer: multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = null; active = false; hosting = false; peers.clear(); rec.clear(); way.clear(); far.clear(); cv = 0; last = []; stop_search()
func search() -> void: stop_search(); rooms.clear(); udp = PacketPeerUDP.new(); if udp.bind(DPORT) != OK: udp = null
func stop_search() -> void: if udp: udp.close(); udp = null
func ip() -> String:
	for a in IP.get_local_addresses(): if a.begins_with("192.168.") or a.begins_with("10.") or (a.begins_with("172.") and a.get_slice(".",1).to_int() in range(16,32)): return a
	return "127.0.0.1"
func _process(dt: float) -> void:
	if udp == null: return
	if hosting:
		tick += dt
		if tick > 1.0: tick = 0; udp.set_dest_address("255.255.255.255",DPORT); udp.put_packet(JSON.stringify({"g":"dzdrive","n":str(G.s.name).left(16),"r":G.region,"p":peers.size()+1}).to_utf8_buffer())
	else:
		while udp.get_available_packet_count() > 0:
			var d = JSON.parse_string(udp.get_packet().get_string_from_utf8()); var a := udp.get_packet_ip()
			if d is Dictionary and d.get("g") == "dzdrive": rooms[a] = {"n":str(d.get("n","?")).left(16),"r":clampi(int(d.get("r",0)),0,G.REG.size()-1),"p":int(d.get("p",1)),"t":Time.get_ticks_msec()}
		for a in rooms.keys(): if Time.get_ticks_msec()-rooms[a].t > 4000: rooms.erase(a)
func ok() -> bool: return active and multiplayer.multiplayer_peer != null and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED
func send_state(st: Array) -> void: if ok() and peers.size() > 0: _send(st)
func _send(st: Array) -> void:
	if online() == null: _state.rpc(st); return
	var b := PackedByteArray(); var still: bool = lst.size() == 15 and lst[0].distance_to(st[0]) < 0.02 and absf(lst[1]-st[1]) < 0.01 and lst.slice(7,10) == st.slice(7,10) and lst[4] == st[4] and lst[2] == st[2] and lst.slice(11,13) == st.slice(11,13) and lst[14] == st[14]; lst = st
	var n := Time.get_ticks_msec() # over the internet: ten a second to friends close by, two a second to the others
	for id in peers:
		var o: Array = peers[id].st; var cl: bool = o.size() == 15 and int(o[12]) == int(st[12]) and o[0].distance_to(st[0]) < 900.0
		if n-int(far.get(id,0)) < (950 if still else 95 if cl else 480): continue
		far[id] = n; if b.is_empty(): b = pack(st)
		_zip.rpc_id(id,b)
func push_info() -> void: if ok(): _info.rpc(my_info())
func say(i: int) -> void: if ok(): _say.rpc(i); said.emit(G.s.name,i)
func set_region(_r: int) -> void: pass # everyone may be in another city now; newcomers are told the host's in _greet, passengers and the convoy follow by the event "go"
@rpc("any_peer","reliable") func _info(a: Array) -> void:
	var id := multiplayer.get_remote_sender_id(); if a.size() != 10 or not a[9] is Array or a[9].size() != 4 or not a[9][2] is int or not a[9][3] is int or not a[7] is Array or a[7].size() < 5 or a[7].size() > 10 or not a[8] is Array or a[8].size() != Gear.ITEMS.size() or not a[6] is Dictionary or not CarVis.SPEC.has(str(a[1])): return
	var lk := Wear.clean(a[6])
	var e: Dictionary = peers.get(id,{"st":[],"t":0}); e["info"] = [str(a[0]).left(16),str(a[1]),clampi(int(a[2]),0,G.PAINT.size()-1),clampi(int(a[3]),0,7),clampi(int(a[4]),0,3),clampi(int(a[5]),0,7),lk,range(10).map(func(k): return clampi(int(a[7][k]),0,3 if k < 5 else 10 if k < 7 else 16) if k < a[7].size() and (a[7][k] is int or a[7][k] is float) else 0),a[8].map(func(x): return clampi(int(x),0,15) if x is int or x is float else 0),[str(a[9][0]).left(24),str(a[9][1]).left(24),clampi(a[9][2],0,Company.LOGOS.size()-1),clampi(a[9][3],0,G.PAINT.size()-1)]]; e["dirty"] = true; peers[id] = e
@rpc("any_peer","unreliable_ordered") func _state(a: Array) -> void: _take(multiplayer.get_remote_sender_id(),a)
func _take(id: int, a: Array) -> void:
	if a.size() != 15 or not a[0] is Vector3 or not a[0].is_finite() or not a[5] is Vector3 or not a[5].is_finite() or not peers.has(id): return
	for k in [1,3,4,6,7,8,9,10,11,12,13,14]: if not (a[k] is float or a[k] is int) or not is_finite(a[k]): return
	if not a[2] is bool: return
	a[4] = clampi(int(a[4]),0,19+Human.MOVES.size()); peers[id].st = a; if hosting: _odo(id,a)
	peers[id].t = Time.get_ticks_msec()
@rpc("any_peer","reliable") func _say(i: int) -> void:
	var id := multiplayer.get_remote_sender_id(); if peers.has(id) and peers[id].has("info"): said.emit(peers[id].info[0],clampi(i,0,3))
@rpc("authority","reliable") func _room(r: int, v: int) -> void: if v == VER: joined.emit(clampi(r,0,G.REG.size()-1))

# seat requests, help, shared destinations: checked by the receiver, never about money
const EV := ["ask","inv","want","seat","no","left","off","help","dest","call","hang","smoke","ball","splat","conv","cyes","hire","hyes","go","back","meet","shot","nit"]
func send(id: int, k: String, v = 0) -> void: if ok() and peers.has(id): _ev.rpc_id(id,k,v)
@rpc("any_peer","reliable") func _ev(k: String, v) -> void:
	var id := multiplayer.get_remote_sender_id(); if not k in EV or not peers.has(id) or not (v is int or v is Vector3 or v is Array and v.size() <= 7 and v.all(func(x): return x is float and is_finite(x))): return
	event.emit(id,k,v)
# instant travel: the host of the room decides whether a guest may jump, from its own records
signal tpr(why: int); var tpt := {}
const TPW := [["","",""],["رفض الخادم: لديك عقد نقل جارٍ","Refusé : contrat en cours","Refused: a contract is running"],["رفض الخادم: الشرطة تلاحقك","Refusé : la police vous poursuit","Refused: police are after you"],["رفض الخادم: المكان خارج الخريطة","Refusé : lieu hors de la carte","Refused: place outside the map"],["رفض الخادم: انتظر قليلاً","Refusé : patientez","Refused: wait a moment"],["الخادم لا يرد","Le serveur ne répond pas","The host does not answer"]]
func tp_judge(id: int, r: int, p: Vector3) -> int:
	if rec.has(id): return 1
	if peers.has(id) and peers[id].st.size() == 15 and int(peers[id].st[9])&4: return 2
	if not Claims.inside(r,p): return 3
	if gm and gm.P and r == G.region and gm.W is GeoWorld: var e: Dictionary = gm.W.near_edge(p,1100.0); if e.is_empty() or e.d > 1150.0: return 3
	if Time.get_ticks_msec()-int(tpt.get(id,-99999)) < 3000: return 4
	tpt[id] = Time.get_ticks_msec(); return 0
func tp_ask(r: int, p: Vector3) -> String: # "" when the host agrees
	if not ok(): return ""
	var box := [-1]; var f := func(w): box[0] = w
	tpr.connect(f); _tp.rpc_id(1,r,p); var t := Time.get_ticks_msec(); while box[0] < 0 and ok() and Time.get_ticks_msec()-t < 5000: await get_tree().process_frame
	tpr.disconnect(f); return G.tr3(TPW[clampi(box[0] if box[0] >= 0 else 5,0,5)])
@rpc("any_peer","reliable") func _tp(r: int, p: Vector3) -> void: if hosting: var id := multiplayer.get_remote_sender_id(); _tpr.rpc_id(id,tp_judge(id,r,p))
@rpc("authority","reliable") func _tpr(why: int) -> void: tpr.emit(why)
# ------------------------------------------------------------ vehicles, contracts and convoys
var gm: Node; var last := []; var pas := [] # friends sitting in my vehicle while the world changes
static func uid() -> String:
	if str(G.s.get("uid","")) == "": G.s.uid = "%08x%08x"%[randi(),randi()]
	return G.s.uid
func by_uid(u: String) -> int:
	for id in peers: if u != "" and peers[id].has("info") and peers[id].info[9][0] == u: return id
	return 0
func push_rig(a: Array) -> void: if a != last: last = a; if ok(): _rig.rpc(a)
@rpc("any_peer","reliable") func _rig(a: Array) -> void: var id := multiplayer.get_remote_sender_id(); var c := RigNet.clean(a); if peers.has(id) and c.size() > 0: peers[id].rig = c; peers[id].rdirty = true
func _odo(id: int, a: Array) -> void: # metres really driven, as the host sees them; jumps do not count
	var w: Dictionary = way.get(id,{"odo":0.0,"pos":a[5],"reg":int(a[12]),"t":Time.get_ticks_msec()}); var t := Time.get_ticks_msec(); var d: float = Vector2(a[5].x-w.pos.x,a[5].z-w.pos.z).length(); if int(w.reg) == int(a[12]) and a[2] and d < maxf(6.0,(t-int(w.t))/1000.0*90.0) and d < 90.0: w.odo += d
	w.pos = a[5]; w.reg = int(a[12]); w.t = t; way[id] = w
func register(j: Dictionary) -> void: # a contract was signed (or brought along into the room)
	if ok() and not hosting: _sign.rpc_id(1,j)
@rpc("any_peer","reliable") func _sign(j: Dictionary) -> void:
	if not hosting: return
	var id := multiplayer.get_remote_sender_id(); var c := Claims.clean(j); rec.erase(id); if c.is_empty(): return
	if not way.has(id): way[id] = {"odo":0.0,"pos":Vector3.ZERO,"reg":-1,"t":Time.get_ticks_msec()}
	rec[id] = {"j":c,"t":Time.get_ticks_msec(),"odo":way[id].odo,"need":Claims.need(c,way[id].pos,int(way[id].reg))}
func _near(id: int, pos: Vector3, reg: int) -> bool: # another member of the same convoy is here
	var c: int = cv if id == 1 else int(peers[id].get("cv",0)) if peers.has(id) else 0; if c == 0: return false
	if id != 1 and cv == c and gm and gm.P and G.region == reg and gm.P.me_pos().distance_to(pos) < 600: return true
	for k in peers: if k != id and int(peers[k].get("cv",0)) == c and peers[k].st.size() == 15 and int(peers[k].st[12]) == reg and peers[k].st[0].distance_to(pos) < 600: return true
	return false
func claim(j: Dictionary, pay: int) -> Array: # [money for the driver, convoy bonus, share of the company, checked by the host?, reason]
	if not ok(): return [pay,0,0,false,""]
	if hosting: return _split(1,j,pay,int(pay*0.10) if _near(1,gm.P.me_pos(),G.region) else 0)
	_claim.rpc_id(1,j); var box := [[]]; var f := func(a): box[0] = a
	paid.connect(f,CONNECT_ONE_SHOT); var t := Time.get_ticks_msec(); while box[0].is_empty() and ok() and Time.get_ticks_msec()-t < 15000: await get_tree().process_frame
	if box[0].is_empty(): if paid.is_connected(f): paid.disconnect(f)
	return box[0] if box[0].size() == 5 else [0,0,0,true,"timeout"]
func _split(id: int, j: Dictionary, pay: int, bonus: int) -> Array: # a quarter goes to the friend whose contract or company it is
	var b := str(j.get("boss","")); var to := 0; if b != "": to = 1 if b == uid() and id != 1 else by_uid(b)
	var sh := int(pay*0.25) if to != 0 and to != id else 0; if sh == 0: return [pay,bonus,0,true,""]
	var nm: String = str(G.s.name) if id == 1 else str(peers[id].info[0]); var a := [sh,nm,uid() if id == 1 else str(peers[id].info[9][0]),str(Jobs.site_name(j.to.w,j.to.id)[0])]
	if to == 1: comm.emit(a)
	else: _comm.rpc_id(to,a)
	return [pay-sh,bonus,sh,true,""]
@rpc("any_peer","reliable") func _claim(j: Dictionary) -> void:
	if not hosting: return
	var id := multiplayer.get_remote_sender_id(); if not peers.has(id) or not peers[id].has("info"): return
	var r := Claims.judge(rec.get(id,{}),j,way.get(id,{"odo":0.0,"pos":Vector3.ZERO,"reg":-1})); rec.erase(id); print("claim of ",id,": ",r); if r[0] <= 0: _paid.rpc_id(id,[0,0,0,true,r[1]]); return
	_paid.rpc_id(id,_split(id,Claims.clean(j),r[0],int(r[0]*0.10) if _near(id,way[id].pos,int(way[id].reg)) else 0))
@rpc("authority","reliable") func _paid(a: Array) -> void: if a.size() == 5: paid.emit(a)
@rpc("authority","reliable") func _comm(a: Array) -> void: if a.size() == 4: comm.emit(a)
func offer(id: int, c: Dictionary) -> void: if ok() and peers.has(id): c = c.duplicate(true); _offer.rpc_id(id,c)
@rpc("any_peer","reliable") func _offer(c: Dictionary) -> void: # a friend hands over a contract; everything in it is checked and priced again here
	var id := multiplayer.get_remote_sender_id(); if not peers.has(id) or not peers[id].has("info"): return
	var k := Claims.clean(c); if k.is_empty() or k.t != "cargo": return
	contract.emit(id,k)
func set_convoy(l: int) -> void: cv = l; if ok(): _cv.rpc(l)
func leave_convoy() -> void: set_convoy(0)
@rpc("any_peer","reliable") func _cv(l: int) -> void: var id := multiplayer.get_remote_sender_id(); if peers.has(id): peers[id].cv = l
func convoy() -> Array: return [] if cv == 0 else peers.keys().filter(func(k): return int(peers[k].get("cv",0)) == cv and peers[k].has("info"))
