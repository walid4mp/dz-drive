class_name RelayPeer extends MultiplayerPeerExtension
# Rooms over the internet: the same game messages as on Wi-Fi, carried through a small WebSocket relay. The player who opened the room is number 1.
var ws := WebSocketPeer.new(); var id := 0; var code := ""; var why := ""; var stt := CONNECTION_CONNECTING; var q := []; var to := 0; var ch := 0; var md := TRANSFER_MODE_RELIABLE; var shut := false; var t0 := Time.get_ticks_msec(); var url := ""; var tries := 0; var inb := 0; var outb := 0
func start(base: String, ver: int, c := "") -> bool:
	url = "%s/room?v=%d"%[base,ver]+("&code="+c.uri_encode() if c != "" else ""); return _dial()
func _dial() -> bool: ws = WebSocketPeer.new(); ws.inbound_buffer_size = 1 << 19; ws.outbound_buffer_size = 1 << 19; ws.max_queued_packets = 4096; tries += 1; return ws.connect_to_url(url) == OK
func _poll() -> void:
	if stt == CONNECTION_DISCONNECTED: return
	ws.poll()
	while ws.get_available_packet_count() > 0:
		var b := ws.get_packet(); inb += b.size()
		if ws.was_string_packet(): _ctl(JSON.parse_string(b.get_string_from_utf8()))
		elif b.size() > 6 and id != 0: q.append(b)
		if stt == CONNECTION_DISCONNECTED: return
	if id == 0 and Time.get_ticks_msec()-t0 > 100000: why = "server"; ws.close(); stt = CONNECTION_DISCONNECTED; return
	if ws.get_ready_state() == WebSocketPeer.STATE_CLOSED:
		if why == "" and ws.get_close_code() in [4000,4001]: why = ws.get_close_reason() # the reason also comes with the closing itself
		if id == 0 and why == "" and Time.get_ticks_msec()-t0 < 90000 and tries < 8: # a sleeping free server needs about a minute to wake up
			if Time.get_ticks_msec()-t0 > tries*4000: _dial()
			return
		if why == "": why = "lost" if id != 0 else "server"
		stt = CONNECTION_DISCONNECTED
func _ctl(d) -> void:
	if not d is Dictionary: return
	match str(d.get("t","")):
		"ok":
			id = int(d.id); code = str(d.code); stt = CONNECTION_CONNECTED; for k in d.ids: peer_connected.emit(int(k))
		"in": peer_connected.emit(int(d.id))
		"out": peer_disconnected.emit(int(d.id))
		"err": why = str(d.get("m","")); stt = CONNECTION_DISCONNECTED; ws.close()
		"end": why = "end"; stt = CONNECTION_DISCONNECTED; ws.close()
func _put_packet_script(p: PackedByteArray) -> Error:
	if stt != CONNECTION_CONNECTED: return ERR_UNCONFIGURED
	if md != TRANSFER_MODE_RELIABLE and ws.get_current_outbound_buffered_amount() > 32000: return OK # a slow line: skip positions instead of falling behind
	var b := PackedByteArray(); b.resize(6); b.encode_s32(0,to); b[4] = ch; b[5] = md; b.append_array(p); outb += b.size(); return ws.put_packet(b)
func _get_packet_script() -> PackedByteArray: return PackedByteArray() if q.is_empty() else q.pop_front().slice(6)
func _get_available_packet_count() -> int: return q.size()
func _get_max_packet_size() -> int: return 60000
func _get_packet_peer() -> int: return 0 if q.is_empty() else q[0].decode_s32(0)
func _get_packet_channel() -> int: return 0 if q.is_empty() else q[0][4]
func _get_packet_mode() -> TransferMode: return TRANSFER_MODE_RELIABLE if q.is_empty() else clampi(q[0][5],0,2) as TransferMode
func _set_transfer_channel(c: int) -> void: ch = c
func _get_transfer_channel() -> int: return ch
func _set_transfer_mode(m: TransferMode) -> void: md = m
func _get_transfer_mode() -> TransferMode: return md
func _set_target_peer(p: int) -> void: to = p
func _get_unique_id() -> int: return id
func _is_server() -> bool: return id == 1
func _is_server_relay_supported() -> bool: return false
func _get_connection_status() -> ConnectionStatus: return stt
func _set_refuse_new_connections(v: bool) -> void: shut = v
func _is_refusing_new_connections() -> bool: return shut
func _disconnect_peer(_p: int, _f: bool) -> void: pass
func _close() -> void: ws.close(); ws.poll(); stt = CONNECTION_DISCONNECTED; q.clear()
