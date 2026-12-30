extends Node
# LAN rooms: ENet for state, UDP broadcast for discovery.
const PORT := 27015; const DPORT := 27016; const VER := 5
var peers := {}   # id -> {info:Array, st:Array, t:msec}
var active := false; var hosting := false; var rooms := {}; var udp: PacketPeerUDP; var tick := 0.0
signal joined(region: int); signal failed; signal ended; signal said(name: String, idx: int); signal event(id: int, k: String, v)
func _ready() -> void:
	multiplayer.peer_connected.connect(func(id): _info.rpc_id(id,my_info()); if hosting: _room.rpc_id(id,G.region,VER))
	multiplayer.peer_disconnected.connect(func(id): peers.erase(id))
	multiplayer.connection_failed.connect(func(): leave(); failed.emit())
	multiplayer.server_disconnected.connect(func(): leave(); ended.emit())
func my_info() -> Array: var o: Dictionary = G.s.own[G.s.car]; return [str(G.s.name).left(16),G.s.car,int(o.c),int(o.w),int(o.s),int(o.p),G.s.look.duplicate(),o.get("t",[0,0,0,0,0]),Gear.ids().map(func(k): return int(G.s.icol.get(k,Gear.ITEMS[k].col)))]
func host() -> bool:
	leave(); var p := ENetMultiplayerPeer.new(); if p.create_server(PORT,7) != OK: return false
	multiplayer.multiplayer_peer = p; active = true; hosting = true; udp = PacketPeerUDP.new(); udp.set_broadcast_enabled(true); return true
func join(ip: String) -> bool:
	leave(); var p := ENetMultiplayerPeer.new(); if p.create_client(ip,PORT) != OK: return false
	multiplayer.multiplayer_peer = p; active = true; return true
func leave() -> void:
	if multiplayer.multiplayer_peer is ENetMultiplayerPeer: multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = null; active = false; hosting = false; peers.clear(); stop_search()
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
			if d is Dictionary and d.get("g") == "dzdrive": rooms[a] = {"n":str(d.get("n","?")).left(16),"r":clampi(int(d.get("r",0)),0,7),"p":int(d.get("p",1)),"t":Time.get_ticks_msec()}
		for a in rooms.keys(): if Time.get_ticks_msec()-rooms[a].t > 4000: rooms.erase(a)
func ok() -> bool: return active and multiplayer.multiplayer_peer != null and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED
func send_state(st: Array) -> void: if ok() and peers.size() > 0: _state.rpc(st)
func push_info() -> void: if ok(): _info.rpc(my_info())
func say(i: int) -> void: if ok(): _say.rpc(i); said.emit(G.s.name,i)
func set_region(r: int) -> void: if hosting and ok(): _room.rpc(r,VER)
@rpc("any_peer","reliable") func _info(a: Array) -> void:
	var id := multiplayer.get_remote_sender_id(); if a.size() != 9 or not a[7] is Array or a[7].size() != 5 or not a[8] is Array or a[8].size() != Gear.ITEMS.size() or not a[6] is Dictionary or not CarVis.SPEC.has(str(a[1])): return
	var lk := Wear.clean(a[6])
	var e: Dictionary = peers.get(id,{"st":[],"t":0}); e["info"] = [str(a[0]).left(16),str(a[1]),clampi(int(a[2]),0,9),clampi(int(a[3]),0,7),clampi(int(a[4]),0,3),clampi(int(a[5]),0,7),lk,a[7].map(func(x): return clampi(int(x),0,3) if x is int or x is float else 0),a[8].map(func(x): return clampi(int(x),0,15) if x is int or x is float else 0)]; e["dirty"] = true; peers[id] = e
@rpc("any_peer","unreliable_ordered") func _state(a: Array) -> void:
	var id := multiplayer.get_remote_sender_id(); if a.size() != 12 or not a[0] is Vector3 or not a[0].is_finite() or not a[5] is Vector3 or not a[5].is_finite() or not peers.has(id): return
	for k in [1,3,4,6,7,8,9,10,11]: if not (a[k] is float or a[k] is int) or not is_finite(a[k]): return
	if not a[2] is bool: return
	peers[id].st = a; peers[id].t = Time.get_ticks_msec()
@rpc("any_peer","reliable") func _say(i: int) -> void:
	var id := multiplayer.get_remote_sender_id(); if peers.has(id) and peers[id].has("info"): said.emit(peers[id].info[0],clampi(i,0,3))
@rpc("authority","reliable") func _room(r: int, v: int) -> void: if v == VER: joined.emit(clampi(r,0,7))

# seat requests, help, shared destinations: checked by the receiver, never about money
const EV := ["ask","inv","want","seat","no","left","off","help","dest","call","hang","smoke","ball","splat"]
func send(id: int, k: String, v = 0) -> void: if ok() and peers.has(id): _ev.rpc_id(id,k,v)
@rpc("any_peer","reliable") func _ev(k: String, v) -> void:
	var id := multiplayer.get_remote_sender_id(); if not k in EV or not peers.has(id) or not (v is int or v is Vector3 or v is Array and v.size() <= 7 and v.all(func(x): return x is float and is_finite(x))): return
	event.emit(id,k,v)
func claim(_j: Dictionary) -> void: pass

func offer(_id: int, _c: Dictionary) -> void: pass
