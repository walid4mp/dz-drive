extends Node
# Live voice between players in the same room (no paid service): 8 kHz mu-law over the game connection.
# This is the voice inside the world; telephone calls are in phone.gd, which borrows the microphone from here while a call lasts.
# mode 0 off, 1 push to talk, 2 open microphone. chan 0 nearby (45 m, fades), 1 whole room, 2 same car
var mode := 0; var chan := 0; var ptt := false; var muted := {}; var vol := 1.0; var P: Play; var out := {}; var cap: AudioEffectCapture; var mic: AudioStreamPlayer; var acc := PackedFloat32Array(); var step := 0.0; var level := 0.0; var talking := 0.0; var got := 0; var sent := 0
func allowed() -> bool: return not OS.has_feature("android") or OS.get_granted_permissions().has("android.permission.RECORD_AUDIO")
func set_mode(m: int) -> void:
	mode = m
	if m > 0 and not allowed(): OS.request_permission("android.permission.RECORD_AUDIO")
	if m == 0:
		if mic and not Phone.incall(): mic.stop()
	else: _open()
func _open() -> void:
	if cap == null:
		var b := AudioServer.bus_count; AudioServer.add_bus(b); AudioServer.set_bus_name(b,"Mic"); AudioServer.set_bus_mute(b,true); cap = AudioEffectCapture.new(); cap.buffer_length = 0.3; AudioServer.add_bus_effect(b,cap); mic = AudioStreamPlayer.new(); mic.stream = AudioStreamMicrophone.new(); mic.bus = "Mic"; add_child(mic)
	if allowed() and not mic.playing: mic.play()
func live() -> bool: return Net.ok() and (mode == 2 or mode == 1 and ptt)
func _process(dt: float) -> void:
	talking = maxf(0,talking-dt); if Phone.incall() and allowed(): _open()
	elif mode == 0 and mic and mic.playing: mic.stop()
	if cap and (mode > 0 or Phone.incall()):
		if not mic.playing and allowed(): mic.play()
		var n := cap.get_frames_available(); if n > 0:
			var b := cap.get_buffer(n)
			if Phone.incall(): Phone.feed(b,AudioServer.get_mix_rate()) # one microphone, one listener: in a call the world does not hear it
			elif live(): feed(b,AudioServer.get_mix_rate())
	for id in out.keys():
		if not Net.peers.has(id): out[id].queue_free(); out.erase(id); continue
static func enc(x: float) -> int: var s := 128 if x < 0 else 0; return s|int(clampf(log(1.0+255.0*minf(absf(x),1.0))/log(256.0),0,1)*127.0)
static func dec(b: int) -> float: var v := (pow(256.0,(b&127)/127.0)-1.0)/255.0; return -v if b&128 else v
func feed(b: PackedVector2Array, rate: float) -> void: # resample to 8 kHz and send 40 ms packets
	var r := rate/8000.0; var i := step
	while i < b.size():
		var s := 0.0; var c := 0; for k in range(maxi(0,int(i-r*0.5)),mini(b.size(),int(i+r*0.5)+1)): s += (b[k].x+b[k].y)*0.5; c += 1
		acc.append(s/maxi(1,c)); i += r
	step = i-b.size()
	while acc.size() >= 320:
		var p := PackedByteArray(); p.resize(320); var m := 0.0; for k in 320: p[k] = enc(acc[k]*1.6); m = maxf(m,absf(acc[k]))
		acc = acc.slice(320); level = m; if mode == 2 and m < 0.012: continue
		talking = 0.25; sent += 1; if Net.ok(): _voice.rpc(p,chan)
@rpc("any_peer","unreliable_ordered","call_remote",2) func _voice(p: PackedByteArray, ch: int) -> void:
	var id := multiplayer.get_remote_sender_id(); if p.size() != 320 or not Net.peers.has(id) or muted.has(id) or P == null or not is_instance_valid(P): return
	var g := vol
	if P.remotes.has(id):
		var same: bool = P.seat >= 0 and P.ride_id == id or P.seats.any(func(s): return s != null and s.k == "peer" and s.id == id)
		if ch == 2 and not same: return
		if ch == 0 and not same: var d: float = P.remotes[id].tag.position.distance_to(P.me_pos()); if d > 45: return
		if ch == 0 and not same: g *= clampf(1.15-P.remotes[id].tag.position.distance_to(P.me_pos())/45.0,0,1)
	got += 1; Net.peers[id].talk = Time.get_ticks_msec(); play(id,p,g)
func play(id: int, p: PackedByteArray, g: float) -> void:
	if not out.has(id): var o := AudioStreamPlayer.new(); var s := AudioStreamGenerator.new(); s.mix_rate = 8000; s.buffer_length = 0.5; o.stream = s; add_child(o); o.play(); out[id] = o
	var pb: AudioStreamGeneratorPlayback = out[id].get_stream_playback(); if pb and pb.get_frames_available() >= 320: var f := PackedVector2Array(); f.resize(320); for k in 320: f[k] = Vector2.ONE*dec(p[k])*g; if k == 319: pb.push_buffer(f)
func speakers() -> Array: return Net.peers.keys().filter(func(id): return Time.get_ticks_msec()-Net.peers[id].get("talk",-9999) < 400)
