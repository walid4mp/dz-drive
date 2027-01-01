class_name Hud extends Control
# Adaptive controls: the buttons follow the state (car, bike, on foot, passenger) and can be moved and resized
var play: Play; var inp := {"gas":0.0,"brake":0.0,"steer":0.0,"hand":0.0,"drift":0.0,"whe":0.0,"nos":0.0,"jx":0.0,"jy":0.0,"run":0.0}; var touch := {}; var B := {}; var stick := Vector2.ZERO; var mm: ColorRect; var over: Control
var msgs := []; var chatopen := false; var runlock := false; var bag := false; var blocked := false; var edit := false; var esel := ""; var eg := Vector2.INF; var wa := 0.0; var wl := {}; var pop := ["",0.0]; var zpop := ["",0.0]; var whel := 0.0; var lines := []; var flash := 0.0; var black := 0.0; var toasts := []; var gate := []; var depot := {}; var ped := {}; var ct := 0.0; var street := ""; var hint := []; var tilt := 0.0; var tsrc := Callable(); var rev := false
signal site; signal pause; signal mapreq; signal jobs; signal phone; signal edited; signal invreq; signal dances; signal setup
var neo: HudNeo; var nw := true # the glass look
func _init(p: Play) -> void: play = p; set_anchors_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; layout_direction = Control.LAYOUT_DIRECTION_LTR
func _ready() -> void:
	neo = HudNeo.new(self); mm = ColorRect.new(); mm.mouse_filter = MOUSE_FILTER_IGNORE; var m := ShaderMaterial.new(); m.shader = load("res://shaders/minimap.gdshader"); mm.material = m; add_child(mm); mir = TextureRect.new(); mir.mouse_filter = MOUSE_FILTER_IGNORE; mir.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; mir.flip_h = true; mir.visible = false; add_child(mir); over = Control.new(); over.set_anchors_preset(PRESET_FULL_RECT); over.mouse_filter = MOUSE_FILTER_IGNORE; add_child(over); over.draw.connect(_paint); Net.said.connect(_said); play.note.connect(func(t): toasts.append([t,Time.get_ticks_msec()]))
func _said(n: String, i: int) -> void: msgs.append([n+": "+G.t("q%d"%(i+1)),Time.get_ticks_msec()])
func layout() -> void:
	var s := size; var ins := 26.0; B = {}; B.pause = [Vector2(s.x-52,44),27.0,"pause"]; B.cam = [Vector2(s.x-52,108),24.0,"cam"]; B.mis = [Vector2(s.x-52,166),24.0,"flag"]; B.phone = [Vector2(s.x-52,224),24.0,"phone"]; B.map = [Vector2(ins+88,96),74.0,""]
	if Net.active: B.chat = [Vector2(s.x-52,282),24.0,"chat"]
	if chatopen and Net.active: for k in 4: B["q%d"%k] = [Vector2(s.x-250,258+k*50),24.0,""]
	if Net.active and Voice.mode == 1 or Phone.incall() and Phone.d.set.ptt: B.ptt = [Vector2(ins+218,150),28.0,"mic"]
	var cm := int(G.s.cm); var bike := play.car != null and play.car.bike
	if play.out > 0: return
	if play.seat >= 0: B.door = [Vector2(s.x-92,s.y-110),50.0,"door"]
	elif play.driving:
		if cm == 1: B.wheel = [Vector2(ins+150*G.s.wsize,s.y-24-138*G.s.wsize),128.0*G.s.wsize,""]
		elif cm != 2: B.left = [Vector2(ins+74,s.y-92),62.0,"left"]; B.right = [Vector2(ins+222,s.y-92),62.0,"right"]
		B.gas = [Vector2(s.x-86,s.y-122),66.0,"pedal"]; B.brake = [Vector2(s.x-222,s.y-88),54.0,"pedal"]; B.horn = [Vector2(s.x-236,s.y-196),30.0,"horn"]; B.hand = [Vector2(s.x-330,s.y-60),34.0,"hand"]; B.eng = [Vector2(s.x-420,s.y-50),27.0,"key"]; B.jump = [Vector2(s.x-312,s.y-222),27.0,"jump"]; B.lite = [Vector2(s.x-168,s.y-250),25.0,"light"]
		if play.car.heavy: B.erase("jump"); B.erase("hand"); B.inl = [Vector2(ins+74 if cm != 1 else ins+330*G.s.wsize,s.y-192 if cm != 1 else s.y-60),26.0,"left"]; B.inr = [Vector2(ins+222 if cm != 1 else ins+394*G.s.wsize,s.y-192 if cm != 1 else s.y-60),26.0,"right"]; B.haz = [Vector2(ins+148 if cm != 1 else ins+362*G.s.wsize,s.y-192 if cm != 1 else s.y-122),24.0,"haz"]; B.park = [Vector2(s.x-330,s.y-60),36.0,"parkb"]
		if play.car.heavy and play.rig.tl and play.vel.length() < 1.0: B.hook = [Vector2(s.x-330,s.y-144),34.0,"unhook"]
		elif play.car.heavy and play.rig.candidate() != null: B.hook = [Vector2(s.x-330,s.y-144),38.0,"hook"]
		if play.car.heavy and play.car.spec.kind == "bus": B.bdoor = [Vector2(s.x-330,s.y-144),38.0,"door"]
		if play.jobs.can_help(): B.assist = [Vector2(s.x*0.5,s.y-96),36.0,"parkb"]
		if play.car.heavy: pass
		elif bike: B.whe = [Vector2(s.x-330,s.y-144),38.0,"wheelie"]
		else: B.drift = [Vector2(s.x-330,s.y-144),38.0,"drift"]
		if play.man: B.gup = [Vector2(s.x-86,s.y-222),28.0,"up"]; B.gdn = [Vector2(s.x-152,s.y-206),26.0,"down"]; B.lite[0] = Vector2(s.x-222,s.y-262)
		if play.pumpat: B.fuel = [Vector2(s.x*0.5+96,s.y-96),36.0,"fuel"]
		if not play.shopat.is_empty() and play.vel.length() < 3 and play.ms != "race": B.shop = [Vector2(s.x*0.5,s.y-96),36.0,"coin"]
		if play.vel.length() < 3 and play.ms != "race": B.door = [Vector2(s.x-420,s.y-122),32.0,"door"]
		if play.vel.length() < 3 and not ped.is_empty() and play.free_seat() > 0: B.inv = [Vector2(s.x*0.5,s.y-180),34.0,"seat"]
	else:
		B.stick = [Vector2(ins+130,s.y-140),104.0,""]; B.run = [Vector2(s.x-92,s.y-100),52.0,"run"]; B.wave = [Vector2(s.x-206,s.y-60),32.0,"wave"]; B.sit = [Vector2(s.x-284,s.y-50),29.0,"sit"]; B.dance = [Vector2(s.x-356,s.y-50),29.0,"dance"]; B.bag = [Vector2(s.x-206,s.y-140),30.0,"box"]; if not play.shopat.is_empty(): B.shop = [Vector2(s.x*0.5,s.y-96),36.0,"coin"]
		if play.can_enter(): B.door = [Vector2(s.x-92,s.y-222),46.0,"door"]
		if play.lid() > 0: B.lid = [Vector2(s.x-92,s.y-312),34.0,"hood" if play.lid() == 5 else "boot"]
		if play.hp.distance_to(play.pos) < 30: B.lock = [Vector2(s.x-206,s.y-214),29.0,"lock"]
		if play.item != "" and Gear.ITEMS[play.item].get("act",false): B.fire = [Vector2(s.x-296,s.y-130),42.0,Gear.ITEMS[play.item].ic]
		if play.item == "rifle": B.scope = [Vector2(s.x-392,s.y-132),30.0,"aim"]
		if bag: for k in G.s.eq.size(): B["i_"+G.s.eq[k]] = [Vector2(s.x-440+k*68,s.y-300),28.0,Gear.ITEMS[G.s.eq[k]].ic]
		if bag: B.inv2 = [Vector2(s.x-508,s.y-300),28.0,"gear"]
		if not ped.is_empty(): B.talk = [Vector2(s.x*0.5,s.y-180),36.0,"chat"]
		if play.near_friend() > 0: B.ride = [Vector2(s.x*0.5-92,s.y-180),36.0,"seat"]
		if play.near_down() > 0: B.help = [Vector2(s.x*0.5+92,s.y-180),36.0,"cross"]
	if play.seat < 0 and play.vel.length() < 2.0 and not depot.is_empty() and play.jobs.wk.is_empty() and play.jobs.bus.phase == 0 and not B.has("assist") and (not play.driving or not play.jobs.in_yard()): B.site = [Vector2(s.x*0.5+(0.0 if not B.has("talk") else 110.0),s.y-96),38.0,{"bus":"bus","rest":"clock"}.get(depot.k,"box")]
	if not gate.is_empty() and play.ms != "race": B.gate = [Vector2(ins+88,292),36.0,"road"]
	if play.driving and play.can_nos(): B.nos = [Vector2(s.x-420,s.y-196),30.0,"nos"]
	nw = int(G.s.skin) == 1; if nw: neo.place()
	neo.dial(); var hm := hd(); for k in B: if hm.has(k): var o: Array = hm[k]; B[k][0] = Vector2(clampf(B[k][0].x+o[0],30,s.x-30),clampf(B[k][0].y+o[1],30,s.y-30)); B[k][1] *= o[2]
func hd() -> Dictionary: return G.s.hud2 if nw else G.s.hud # where the player moved the buttons, per look
func _hit(p: Vector2) -> String:
	var best := ""; var bd := 1e9
	for k in B:
		var d: float = B[k][0].distance_to(p); var r: float = B[k][1]*1.22
		if k.length() == 2 and k[0] == "q": if absf(p.x-B[k][0].x) < 150 and absf(p.y-B[k][0].y) < 25: return k
		if nw and neo.X.has(k): d = neo.hit(k,p); r = 1.0
		if d < r and d/r < bd: bd = d/r; best = k
	return best
func _input(e: InputEvent) -> void:
	if not visible: return
	if edit: _edit(e); return
	if blocked or not play.active: return
	if e is InputEventScreenTouch:
		var p: Vector2 = e.position
		if e.pressed:
			var k := _hit(p); touch[e.index] = k; if k != "": _tap(k)
			if k == "stick": _stk(p)
			if k == "wheel": wl[e.index] = (p-B.wheel[0]).angle()
		else:
			if touch.get(e.index,"") == "stick": stick = Vector2.ZERO
			touch.erase(e.index); wl.erase(e.index)
	elif e is InputEventScreenDrag and touch.has(e.index):
		var k: String = touch[e.index]
		if k == "stick": _stk(e.position)
		elif k == "wheel" and B.has("wheel"): var a: float = (e.position-B.wheel[0]).angle(); wa = clampf(wa+wrapf(a-wl.get(e.index,a),-PI,PI),-2.6,2.6); wl[e.index] = a
		elif k == "": play.drag(e.relative)
		elif k in ["left","right"]: var q := _hit(e.position); if q in ["left","right"]: touch[e.index] = q
	elif e is InputEventKey and e.pressed and not e.echo:
		var m := {KEY_E:"door",KEY_C:"cam",KEY_ESCAPE:"pause",KEY_H:"horn",KEY_J:"jump",KEY_L:"lite",KEY_K:"eng",KEY_M:"map",KEY_P:"phone",KEY_T:"talk",KEY_F:"fire",KEY_B:"bag",KEY_G:"shop",KEY_R:"fuel",KEY_X:"gup",KEY_Z:"gdn",KEY_COMMA:"inl",KEY_PERIOD:"inr",KEY_N:"haz",KEY_SPACE:"park",KEY_Y:"hook",KEY_O:"bdoor"}; if m.has(e.keycode): _tap(m[e.keycode])
func _edit(e: InputEvent) -> void:
	if e is InputEventScreenTouch and e.pressed:
		var k := _hit(e.position); eg = Vector2.INF; if k != "" and k != "map": esel = k; eg = e.position; edited.emit()
	elif e is InputEventScreenTouch: eg = Vector2.INF
	elif e is InputEventScreenDrag and esel != "" and eg != Vector2.INF: var o: Array = hd().get(esel,[0.0,0.0,1.0]); var m: Vector2 = e.position-eg; eg = e.position; hd()[esel] = [o[0]+m.x,o[1]+m.y,o[2]]
func resize(d: float) -> void: if esel != "": var o: Array = hd().get(esel,[0.0,0.0,1.0]); hd()[esel] = [o[0],o[1],clampf(o[2]+d,0.6,1.8)]
func _stk(p: Vector2) -> void: stick = ((p-B.stick[0])/B.stick[1]).limit_length(1.0)
func _tap(k: String) -> void:
	if nw and neo.tap(k): return
	match k:
		"pause": pause.emit()
		"cam": play.cammode = (play.cammode+1)%6 if play.driving and not play.car.bike else (play.cammode+1)%3; play.look = Vector2(play.yaw if play.cammode == 5 else 0.0,0.0) if play.driving else play.look; G.snd("click"); if play.driving: toasts.append([G.t("cam%d"%play.cammode),Time.get_ticks_msec()])
		"inl": play.rig.turn(1)
		"inr": play.rig.turn(2)
		"haz": play.rig.turn(3)
		"park": play.rig.brake(not play.rig.park)
		"hook":
			if play.rig.tl: play.jobs.unhook()
			elif play.rig.candidate(): play.rig.couple(play.rig.candidate())
		"bdoor": play.jobs.doors()
		"assist": play.jobs.help_park()
		"site":
			if depot.get("k","") == "rest": play.jobs.road.rest()
			else: site.emit()
		"map": mapreq.emit()
		"mis": jobs.emit()
		"phone": phone.emit()
		"door": play.toggle_car()
		"horn": if play.driving: play.horn()
		"jump": play.jump()
		"eng": if play.driving: play.engine()
		"lid": play.use_lid()
		"lite": play.lit = (play.lit+1)%3; G.snd("click"); toasts.append([G.t("torch")+": "+G.t(["off","on","t_auto"][play.lit]),Time.get_ticks_msec()])
		"lock": play.key()
		"wave": play.do_emote(2)
		"sit": play.do_emote(1)
		"dance": dances.emit()
		"scope": play.gear.zoom = not play.gear.zoom; G.snd("click")
		"run": runlock = not runlock
		"bag": bag = not bag; G.snd("click")
		"fire": play.gear.act()
		"inv2": invreq.emit()
		"shop": if not play.shopat.is_empty(): play.shop.emit(play.shopat.k)
		"fuel": play.refuel()
		"gup": if play.driving: play.eng.set_gear(1,play.vel.length())
		"gdn": if play.driving: play.eng.set_gear(-1,play.vel.length())
		"talk": if not play.driving and not ped.is_empty(): play.talkto.emit(ped)
		"inv": ask_ride(ped)
		"ride": Net.send(play.near_friend(),"ask"); toasts.append([G.t("sent"),Time.get_ticks_msec()])
		"help": var id := play.near_down(); play.do_emote(4); Net.send(id,"help")
		"gate": play.gate.emit(gate[1])
		"chat": chatopen = not chatopen
		_:
			if k.begins_with("i_"): play.use(k.substr(2))
			elif k.length() == 2 and k[0] == "q": Net.say(k[1].to_int()); chatopen = false
func ask_ride(q: Dictionary) -> bool:
	if q.is_empty() or play.free_seat() < 1: return false
	if q.st == "hitch" or randf() < 0.65+0.1*q.like: q.st = "come"; q.t = 14.0; play.say(q,"accept",1.95); return true
	play.say(q,"refuse",1.95); q.like += 1; return false
func release() -> void: touch.clear(); wl.clear(); stick = Vector2.ZERO; wa = 0.0; for k in inp: inp[k] = 0.0
func tilt_now() -> float: # -1..1 from the phone's lean in landscape
	var g: Vector3 = tsrc.call() if tsrc.is_valid() else Input.get_gravity(); if g.length() < 1.0: g = Input.get_accelerometer()
	if g.length() < 1.0: return 0.0
	var a: float = atan2(g.x,Vector2(g.y,g.z).length())-G.s.tcal; if G.s.tinv: a = -a
	a = signf(a)*maxf(0.0,absf(a)-0.035); return clampf(a*2.1*G.s.tsens,-1,1)
func calibrate() -> void:
	var g: Vector3 = tsrc.call() if tsrc.is_valid() else Input.get_gravity(); if g.length() < 1.0: g = Input.get_accelerometer()
	G.s.tcal = atan2(g.x,Vector2(g.y,g.z).length()) if g.length() > 1.0 else 0.0
func _process(d: float) -> void:
	if not visible: return
	ct -= d; zpop[1] -= d; ttl[2] -= d
	if ct < 0 and play.active: ct = 0.3; play.shopat = play.shops.at(play.me_pos()) if play.shops and play.seat < 0 else {}; play.pumpat = play.at_pump(); gate = play.at_gate(); depot = play.jobs.at_site(); street = play.W.street(play.me_pos()); hint = play.turn_hint(); ped = play.crowd.nearest(play.me_pos(),3.0 if not play.driving else 7.0) if play.seat < 0 else {}
	layout(); var h := touch.values(); var K := func(a: int) -> float: return 1.0 if Input.is_key_pressed(a) else 0.0
	if not "wheel" in h: wa = move_toward(wa,0.0,d*7.5)
	if OS.get_environment("AUTOTEST") == "" and not edit:
		var on := func(k: String, a: int) -> float: return maxf(1.0 if k in h else 0.0,K.call(a))
		inp.gas = on.call("gas",KEY_UP); inp.brake = on.call("brake",KEY_DOWN); inp.hand = on.call("hand",KEY_SPACE); inp.drift = on.call("drift",KEY_SHIFT); inp.whe = on.call("whe",KEY_SHIFT); inp.nos = on.call("nos",KEY_Q); if "g0" in h and inp.gas < 0.5: inp.brake = 1.0
		var s: float = (1.0 if "right" in h else 0.0)-(1.0 if "left" in h else 0.0)+K.call(KEY_RIGHT)-K.call(KEY_LEFT)
		var cm := int(G.s.cm); if cm == 1: s += wa/1.9
		if cm >= 2: tilt = lerpf(tilt,tilt_now(),1-exp(-18*d)); s += tilt if cm == 2 or s == 0.0 else 0.0
		inp.steer = clampf(s,-1,1); inp.jx = clampf(stick.x+K.call(KEY_RIGHT)-K.call(KEY_LEFT),-1,1); inp.jy = clampf(stick.y+K.call(KEY_DOWN)-K.call(KEY_UP),-1,1); inp.run = 1.0 if runlock or Input.is_key_pressed(KEY_SHIFT) else 0.0; Voice.ptt = "ptt" in h or Input.is_key_pressed(KEY_V)
	flash = maxf(0,flash-d*1.5); black = maxf(0,black-d*0.8); pop[1] = maxf(0,pop[1]-d)
	var mt: Texture2D = play.rig.mirror() if play.rig and not edit and not blocked else null; mt = mt if play.driving or play.seat >= 0 else null; mir.visible = mt != null; if mt: mir.texture = mt; var mr := mirror_rect(); mir.position = mr.position; mir.size = mr.size
	var m: Array = B.map; mm.position = m[0]-Vector2.ONE*m[1]; mm.size = Vector2.ONE*m[1]*2; var p := play.me_pos(); mm.material.set_shader_parameter("map",play.W.map_tex); mm.material.set_shader_parameter("center",play.W.m2p(p.x,p.z)); mm.material.set_shader_parameter("ang",-_ang()); mm.material.set_shader_parameter("zoom",_zm()/play.W.map_span()); if int(G.s.q) > 0 or not nw or Engine.get_process_frames()%2 == 0 or not touch.is_empty(): over.queue_redraw()
func _ang() -> float: return play.look.x if not play.driving and play.seat < 0 else (play.yaw if play.driving else play.hyaw)
func _zm() -> float: return (430.0 if play.driving or play.seat >= 0 else 235.0)*(1.6 if play.W.scale_km > 1 else 1.0)
func _txt(t: String, p: Vector2, fs: int, c := Color.WHITE, al := 1, w := 400.0) -> void:
	var f := UI.font(); var o := Vector2(p.x-(w/2 if al == 1 else (w if al == 2 else 0.0)),p.y); var A: int = [HORIZONTAL_ALIGNMENT_LEFT,HORIZONTAL_ALIGNMENT_CENTER,HORIZONTAL_ALIGNMENT_RIGHT][al]; over.draw_string_outline(f,o,t,A,w,fs,6,Color(0,0,0,0.55)); over.draw_string(f,o,t,A,w,fs,c)
var ttl := ["","",0.0]; var mir: TextureRect
const MW := 330.0; const MH := 92.0
func mirror_rect() -> Rect2: return Rect2(size.x*0.5-132,132,264,74) if nw and play.driving else Rect2(size.x*0.5-MW*0.5,7,MW,MH)
func card() -> bool: return play.clando != null and play.driving and play.ms == "" and not play.nav and play.clando.waiting()
func top() -> float: return ((MH if not nw else 74.0)+8.0 if mir.visible else 0.0)+(122.0 if nw and play.driving else 0.0) # what stands at the top moves below the mirror
func _paint() -> void:
	if not B.has("map"): return
	var h := touch.values(); var o := over; if black > 0: o.draw_rect(Rect2(Vector2.ZERO,size),Color(0,0,0,minf(1,black)))
	if play.gear.zoom: o.draw_arc(size/2,size.y*0.78,0,TAU,64,Color(0,0,0,0.96),size.y*0.66,true)
	if flash > 0 and G.s.splat: for k in 4: var e := 26.0*(k+1); o.draw_rect(Rect2(Vector2(e,e)*0.5,size-Vector2(e,e)),Color(0.8,0.05,0.05,flash*0.35*(1.0-k*0.22)),false,26)
	if mir.visible: var mr := mirror_rect(); o.draw_style_box(UI.box(Color(0,0,0,0),12,0.0,Color(0.02,0.02,0.03),6),mr.grow(5))
	if nw and (not blocked or edit): neo.back()
	for k in B:
		var b: Array = B[k]; if edit and k == esel: o.draw_arc(b[0],b[1]*1.2,0,TAU,40,UI.YEL,4,true)
		if k == "map" or blocked and not edit: continue
		if k == "stick": o.draw_circle(b[0],b[1],Color(0.03,0.06,0.12,0.42)); o.draw_arc(b[0],b[1],0,TAU,48,Color(1,1,1,0.45),3,true); o.draw_circle(b[0]+stick*b[1]*0.62,b[1]*0.42,Color(1,1,1,0.75)); continue
		if k == "wheel": _wheel(b[0],b[1]); continue
		if k.length() == 2 and k[0] == "q": o.draw_style_box(UI.box(Color(0.10,0.12,0.24,0.92),10,0.1,UI.PUR,2),Rect2(b[0]-Vector2(150,22),Vector2(300,44))); _txt(G.t("q%d"%(k[1].to_int()+1)),b[0]+Vector2(0,8),21,Color.WHITE,1,280); continue
		var on: bool = k in h or (k == "run" and runlock) or k == "eng" and play.eon or k == "lite" and play.lights() or k == "bag" and bag or k == "i_"+play.item or k == "lock" and play.locked or k == "park" and play.rig.park or k in ["inl","inr","haz"] and play.rig.lamp_on() and (play.rig.blink == 3 or play.rig.blink == (1 if k == "inl" else 2)) or k == "bdoor" and play.car.op and play.car.op.any_open()
		if nw and neo.draw(k,b,on): continue
		if b[2] == "pedal": UI.ico(o,"pedal",b[0],b[1],Color(1,1,1,0.92) if on else Color(0.82,0.85,0.9,0.62)); continue
		var bg := Color(0.03,0.06,0.12,0.55); if k in ["door","talk","inv","ride","help","gate","lid","shop","fuel","hook","assist","site"]: bg = Color(0.05,0.55,0.25,0.85)
		if on: bg = Color(1,0.76,0.1,0.8) if k in h else Color(0.70,0.50,0.05,0.75)
		o.draw_circle(b[0],b[1],bg); o.draw_arc(b[0],b[1],0,TAU,40,Color(1,1,1,0.5),2,true); UI.ico(o,b[2],b[0],b[1]*0.56,Color.WHITE); if k == "nos": o.draw_arc(b[0],b[1]+4,-PI/2,-PI/2+TAU*play.nos,32,Color(0.3,0.7,1.0),5,true)
		var cap: String = {"inv":G.t("dg_ride"),"talk":G.t("talk"),"ride":G.t("askride"),"help":G.t("help"),"lid":G.t("hood" if play.lid() == 5 else "boot"),"gate":G.tr3(gate[2]) if k == "gate" else "","shop":G.tr3(play.shopat.n) if k == "shop" else "","fuel":G.t("refuel"),"assist":G.t("j_help"),"site":G.t("r_rest" if depot.get("k","") == "rest" else "j_office"),"hook":G.t("unhook" if play.rig.tl else "hook"),"i_kit":str(int(G.s.items.kit)),"i_paint":str(int(G.s.items.paint)),"i_smoke":str(int(G.s.items.smoke)),"i_cone":str(int(G.s.items.cone))}.get(k,""); if cap != "": _txt(cap,b[0]+Vector2(0,b[1]+20),17,Color.WHITE,1,360)
	if card(): # somebody waits on the hard shoulder: where to, how far, how much
		var C := play.clando; var cw := 400.0; var cr := Rect2(size.x*0.5-cw*0.5,10+top(),cw,62); o.draw_style_box(UI.box(Color(0.045,0.075,0.125,0.93),14),cr); _txt(G.t("clando")+" "+G.tr3(C.q.dest[0]),cr.position+Vector2(cw*0.5,29),23,Color(1.0,0.83,0.42),1,cw-20); _txt(G.t("clando2")%[C.dist(),G.num(C.q.fee)],cr.position+Vector2(cw*0.5,52),16,Color(0.93,0.95,1),1,cw-20)
	if zpop[1] > 0.0: _txt(zpop[0],Vector2(size.x*0.5,size.y*0.335+top()*0.5-24.0*maxf(0.0,zpop[1]-1.2)),34,Color(1.0,0.80,0.15,clampf(zpop[1]*2.0,0,1)),1,700)
	if ttl[2] > 0.0: var al := clampf(minf(ttl[2],4.0-ttl[2])*1.6,0,1); _txt(ttl[0],Vector2(size.x*0.5,size.y*0.42),92,Color(1,1,1,al),1,1100); _txt(ttl[1],Vector2(size.x*0.5,size.y*0.42+46),34,Color(1.0,0.82,0.25,al),1,900)
	# minimap overlay
	var c: Vector2 = B.map[0]; var R: float = B.map[1]; var p := play.me_pos(); var a := _ang(); var sc := 2*R/_zm(); var X := func(q: Vector2) -> Vector2: return c+((q-Vector2(p.x,p.z)).rotated(a))*sc
	if play.route.size() > 1:
		var r := PackedVector2Array(); for q in play.route.slice(0,120): r.append(X.call(q))
		var ci := PackedVector2Array(); for k in 28: ci.append(c+Vector2.from_angle(TAU*k/28)*R*0.92)
		for s in Geometry2D.intersect_polyline_with_polygon(r,ci): if s.size() > 1: o.draw_polyline(s,Color(0.16,0.55,1.0),5,true)
	var dot := func(w: Vector3, col: Color, rad: float): var q: Vector2 = X.call(Vector2(w.x,w.z)); q = c+(q-c).limit_length(R*0.88); o.draw_circle(q,rad+1.5,Color(0,0,0,0.6)); o.draw_circle(q,rad,col)
	for v in play.rivals: dot.call(v.p,UI.RED,4)
	for v in play.police.cars: if v.on and v.p.distance_to(p) < 260: dot.call(v.p,Color(0.25,0.45,1) if fmod(Time.get_ticks_msec()/300.0,2) < 1 or v.mode != "hunt" else Color(1,0.2,0.2),4.5)
	for k in play.remotes: if play.remotes[k].tag.visible: dot.call(play.remotes[k].tag.position,Color(0.75,0.45,1),5)
	if not play.driving: dot.call(play.pos,Color(0.2,0.6,1),5)
	if play.beacon.visible: dot.call(play.target,UI.YEL,6)
	elif card(): dot.call(play.clando.q.p,UI.YEL,6)
	o.draw_colored_polygon(PackedVector2Array([c+Vector2(0,-10),c+Vector2(8,8),c+Vector2(0,4),c+Vector2(-8,8)]),Color(0.15,0.95,0.4)); var nn := c+Vector2(0,-1).rotated(a)*R*0.93; o.draw_circle(nn,9,Color(0.03,0.07,0.14)); _txt("N",nn+Vector2(0,5),13,UI.YEL,1,30)
	if nw and (not blocked or edit): neo.front()
	if not nw: _txt(street if street != "" else G.tr3(G.REG[G.region].n),c+Vector2(0,R+22),17,Color.WHITE,1,210)
	# health, clock, weather, chase level
	var hx := Vector2(c.x-R,c.y+R+34); if not nw: o.draw_rect(Rect2(hx,Vector2(R*2,9)),Color(0,0,0,0.55)); o.draw_rect(Rect2(hx,Vector2(R*2*play.life/100.0,9)),UI.GRN.lightened(0.25) if play.life > 35 else UI.RED); if play.sky: _txt(play.sky.clock()+("  "+G.t("w_rain") if play.sky.rain > 0.3 else ""),hx+Vector2(R,30),16,Color(0.85,0.92,1),1,200)
	var l := play.police.level(); if l > 0: for k in 4: UI.ico(o,"star",Vector2(size.x/2-54+k*36,(104 if not nw or not play.driving else 24)+top()),14,(Color(1,0.25,0.25) if fmod(Time.get_ticks_msec()/350.0,2) < 1 else Color(0.35,0.55,1)) if k < l else Color(0.2,0.24,0.32,0.8))
	if play.driving and not nw:
		var v := int(absf(play.vel.dot(play.fwd(play.yaw)))*3.6); _txt(str(v),Vector2(size.x-162,72),56,Color.WHITE,2,200); _txt(G.t("kmh"),Vector2(size.x-154,72),18,Color(0.85,0.9,1),0,64); o.draw_rect(Rect2(size.x-316,86,216,7),Color(0,0,0,0.5)); o.draw_rect(Rect2(size.x-316,86,216*clampf(v/float(play.spec.v),0,1),7),UI.YEL if v < play.spec.v*0.85 else UI.RED)
		_txt(play.gear_text(),Vector2(size.x-300,72),26,UI.YEL,1,40)
	if play.driving and G.s.fuelon and not nw: var fr := Rect2(size.x-316,98,216,5); o.draw_rect(fr,Color(0,0,0,0.5)); o.draw_rect(Rect2(fr.position,Vector2(216*play.tank/100.0,5)),Color(0.35,0.75,1.0) if play.tank > 12 else UI.RED); UI.ico(o,"fuel",Vector2(size.x-332,98),10,Color(0.75,0.88,1.0) if play.tank > 12 else UI.RED)
	if not play.driving and play.seat < 0 and play.item in ["paint","pistol","rifle"] and not blocked: # where the shot goes
		var q := size*0.5; var w := Color(1,1,1,0.9); var dk := Color(0,0,0,0.5); for k in 4: var v := Vector2.from_angle(k*PI/2); o.draw_line(q+v*6,q+v*(17 if not play.gear.zoom else 190),dk,4.0); o.draw_line(q+v*7,q+v*(16 if not play.gear.zoom else 190),w if not play.gear.zoom else Color(0,0,0,0.85),2.0)
		o.draw_circle(q,2.2,Color(1,0.25,0.2)); var am := "%d"%int(G.s.items[play.item]); var F := UI.font(); var bt: Vector2 = B.fire[0] if B.has("fire") else q; o.draw_string_outline(F,bt+Vector2(-40,-50),am,HORIZONTAL_ALIGNMENT_CENTER,80,20,6,Color(0,0,0,0.7)); o.draw_string(F,bt+Vector2(-40,-50),am,HORIZONTAL_ALIGNMENT_CENTER,80,20,UI.YEL)
	if play.dscore > 40: _txt(G.t("driftpts")+"  %d"%int(play.dscore),Vector2(size.x/2,168+top()*0.75),30,UI.YEL,1,600)
	elif play.wh > 0.35: _txt(G.t("wheelie")+"  %d "%int(whel)+G.t("m"),Vector2(size.x/2,168+top()*0.75),30,UI.YEL,1,600); o.draw_rect(Rect2(size.x/2-110,184+top()*0.75,220,8),Color(0,0,0,0.5)); o.draw_rect(Rect2(size.x/2-110+220*clampf(play.wh/1.22,0,1)-5,180+top()*0.75,10,16),UI.RED if play.wh > 1.0 else UI.GRN)
	elif play.wh < -0.18: _txt(G.t("stoppie")+"  %d "%int(whel)+G.t("m"),Vector2(size.x/2,168+top()*0.75),30,UI.YEL,1,600); o.draw_rect(Rect2(size.x/2-110,184+top()*0.75,220,8),Color(0,0,0,0.5)); o.draw_rect(Rect2(size.x/2-110+220*clampf(-play.wh/1.0,0,1)-5,180+top()*0.75,10,16),UI.RED if play.wh < -0.8 else UI.GRN)
	elif pop[1] > 0: _txt(pop[0],Vector2(size.x/2,168+top()*0.75),32,UI.GRN.lightened(0.4),1,700)
	if play.out > 0: _txt(G.t("fainted")+"   %d"%int(ceil(play.out)),Vector2(size.x/2,size.y/2),44,Color.WHITE,1,800)
	if play.ms != "" or play.nav:
		var w := 500.0; var ty := top() if not nw else -900.0; var r := Rect2(size.x/2-w/2-10,14+ty,w,66); o.draw_style_box(UI.box(UI.PAN,12,0.12,UI.YEL,2),r); _txt(play.mission_text() if play.ms != "" else play.navn,Vector2(size.x/2+14,42+ty),21,Color.WHITE,1,w-80); var s := ""
		if play.ms == "race": s = play.fmt(play.telap)
		elif play.ms == "drift": s = play.fmt(maxf(0,play.tleft))
		elif play.ms in ["cargo","bus"]: s = play.jobs.sub()
		else: s = play.dist_text(); if play.ms == "rush" or play.ms in ["delivery","taxi"] and play.stage == 1: s = play.fmt(maxf(0,play.tleft))+"     "+s
		_txt(s,Vector2(size.x/2+14,70+ty),20,UI.RED.lightened(0.3) if play.tleft < 8 and play.tleft > 0 else UI.YEL,1,w-80)
		if play.ms not in ["race","drift"]:
			var q := Vector2(size.x/2-w/2+22,48+ty)
			if hint.size() == 2 and hint[1] < 260: var g: float = signf(hint[0]); o.draw_polyline(PackedVector2Array([q+Vector2(-8*g,16),q+Vector2(-8*g,-6),q+Vector2(8*g,-6)]),UI.GRN.lightened(0.35),5,true); UI.ico(o,"right" if g > 0 else "left",q+Vector2(12*g,-6),9,UI.GRN.lightened(0.35))
			else: o.draw_line(q+Vector2(0,16),q+Vector2(0,-12),UI.GRN.lightened(0.35),5,true)
		if play.count > 0: var n := int(play.count); _txt(str(n) if n > 0 else G.t("go"),Vector2(size.x/2,size.y/2-40),130,UI.YEL,1,800)
		elif play.ms == "race" and play.telap < 1.2: _txt(G.t("go"),Vector2(size.x/2,size.y/2-40),110,UI.GRN.lightened(0.3),1,800)
	var now := Time.get_ticks_msec(); msgs = msgs.filter(func(q): return now-q[1] < 7000); toasts = toasts.filter(func(q): return now-q[1] < 3200).slice(-3); lines = lines.filter(func(q): return now-q[1] < 4200).slice(-2); var y := 120.0 if not nw else 156.0
	for q in msgs: o.draw_style_box(UI.box(UI.PAN,8),Rect2(230,y-24,330,36)); _txt(q[0],Vector2(395,y+2),18,Color.WHITE,1,310); y += 42
	y = 222.0+top()*0.7; for q in toasts: _txt(q[0],Vector2(size.x/2,y),25,Color.WHITE,1,800); y += 34
	y = size.y-26.0; for q in lines: o.draw_rect(Rect2(size.x/2-260,y-24,520,32),Color(0.02,0.05,0.12,0.55)); _txt(q[0],Vector2(size.x/2,y),20,Color.WHITE,1,500); y -= 36
	var lx := 44.0 if not nw else 196.0
	if Net.cv != 0: var cy := 264.0; UI.ico(o,"truck",Vector2(lx,cy-6),12,UI.YEL); _txt(G.t("n_cv")+"  %d"%(Net.convoy().size()+1),Vector2(lx+20,cy),17,UI.YEL,0,240); for id in Net.convoy(): cy += 24; var st: Array = Net.peers[id].st; _txt(str(Net.peers[id].info[0])+"  "+("" if st.size() < 15 else (G.tr3(G.REG[clampi(int(st[12]),0,G.REG.size()-1)].n) if int(st[12]) != G.region else "%.1f km"%(st[0].distance_to(play.me_pos())*play.W.scale_km/1000.0))),Vector2(lx+20,cy),16,Color.WHITE,0,260)
	if Net.active: y = 372.0; for id in Voice.speakers(): UI.ico(o,"mic",Vector2(lx,y),12,UI.GRN.lightened(0.4)); _txt(str(Net.peers[id].info[0]),Vector2(lx+20,y+6),17,Color.WHITE,0,200); y += 26
func _wheel(c: Vector2, r: float) -> void:
	var o := over; o.draw_circle(c,r,Color(0.03,0.06,0.12,0.30)); o.draw_arc(c,r*0.88,0,TAU,56,Color(0.06,0.07,0.09,0.92),r*0.20,true); o.draw_arc(c,r*0.97,0,TAU,56,Color(1,1,1,0.35),2,true); for a in [0.0,PI,PI/2]: o.draw_line(c,c+Vector2.from_angle(a+wa)*r*0.84,Color(0.10,0.11,0.14,0.95),r*0.17,true)
	o.draw_circle(c,r*0.27,Color(0.10,0.11,0.14,0.95)); o.draw_arc(c,r*0.88,wa-PI/2-0.12,wa-PI/2+0.12,8,UI.YEL,r*0.20,true); _txt("DZ",c+Vector2(0,r*0.09),int(r*0.26),UI.YEL,1,r)
